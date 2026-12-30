extends RefCounted

static func ray(g,origin,delta,mask=2):
 var q=PhysicsRayQueryParameters3D.create(origin,origin+delta,mask)
 return g.get_world_3d().direct_space_state.intersect_ray(q)

static func across(g,rec,x,y,from=1.5):
 return ray(g,rec.node.to_global(Vector3(x,y,from)),rec.node.global_basis*Vector3.FORWARD*3.)

static func verify_outpost_frame(g):
 var b=g.builder
 var angle=.37
 var axis=Basis(Vector3.UP,angle)
 var joint=Vector3(12.,75.,-15.)
 var wall=b.place_piece("outpost_wall",joint-axis.x,angle)
 var door=b.place_piece("outpost_doorway",joint+axis.x,angle+PI)
 var window=b.place_piece("outpost_window",joint+axis.z,angle+PI*.5)
 await g.get_tree().physics_frame
 assert(wall.node.has_node("JointR") and wall.body.has_node("JointR"))
 for other in [door,window]:
  assert(not other.node.has_node("JointR") and not other.body.has_node("JointR"))
  assert(other.node.has_node("JointL") and other.body.has_node("JointL"))
 assert(across(g,door,0.,1.7).is_empty())
 # Start past the frame of the window wall that meets this joint
 var hit=across(g,wall,1.,1.2,.35)
 assert(hit.collider==wall.body and absf(wall.node.to_local(hit.position).z-.145)<.002)
 for rec in [wall,door,window]:
  for key in ["BraceL","BraceR"]:
   var arm=rec.node.get_node(key)
   var run=.69 if rec==wall else .42
   assert(absf(arm.scale.y-Vector2(run,.69).length())<.001)
   var brace=across(g,rec,arm.position.x,2.035)
   assert(brace.collider==rec.body and absf(rec.node.to_local(brace.position).z-.119)<.002)
 var collar=across(g,wall,1.,1.61,.35)
 assert(collar.collider==wall.body and absf(wall.node.to_local(collar.position).z-.157)<.002)
 var support=b.place_piece("outpost_post",joint,angle)
 assert(not wall.node.has_node("JointR") and not wall.body.has_node("JointR"))
 b.remove_piece(support)
 assert(wall.node.has_node("JointR") and wall.body.has_node("JointR"))
 b.remove_piece(wall)
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 assert(door.node.has_node("JointR") and across(g,door,1.,1.2).collider==door.body)
 b.remove_piece(door)
 assert(window.node.has_node("JointR") and window.body.has_node("JointR"))
 b.remove_piece(window)

static func verify_outpost_roof(g):
 var b=g.builder
 var angle=.58
 var axis=Basis(Vector3.UP,angle)
 var p=Vector3(-16.3333,75.,-12.6667)
 var roof=b.place_piece("outpost_roof",p,angle)
 var valley=b.place_piece("outpost_roof_inner",p-axis.x*2.,angle)
 var hip=b.place_piece("outpost_roof_outer",p+axis.x*2.,angle)
 await g.get_tree().physics_frame
 var timber=hip.node.find_child("HipTimber",true,false)
 assert(timber and timber.mesh.surface_get_material(0)==roof.node.get_node("RidgePole").mesh.surface_get_material(0))
 assert(not valley.node.find_child("HipTimber",true,false))
 # The hip timber's top runs from 1.49 m at the peak, plumb over the cut between the slopes
 for x in [-.8,.2,1.2]:
  var point=hip.node.to_global(Vector3(x,1.49-b.HULL_PITCH*(x+1.),x))
  var hit=ray(g,point+Vector3.UP*.4,Vector3.DOWN*.6)
  assert(hit and hit.collider==hip.body and hit.position.distance_to(point)<.002)
 for side in [-1.,1.]:
  for z in [-.5,0.,.5]:
   for x in [.91,.99,1.,1.01,1.09]:
    var start=roof.node.to_global(Vector3(x*side,2.,z))
    var hit=ray(g,start,Vector3.DOWN*3.)
    assert(hit,"Hole at salvaged roof joint")
    var height=hit.position.y-p.y
    var deck=b.HULL_DECK+b.HULL_PITCH*(1.-z)
    assert(height>deck+.02 and height<deck+.11,"Misaligned roof sheet")
 for rec in [valley,roof,hip]:
  var p2=Vector3(snappedf(rec.pos.x,.001),snappedf(rec.pos.y,.001),snappedf(rec.pos.z,.001))
  assert(b._finish_seed(rec.pos)==b._finish_seed(p2))
  # The plain shapes under the carving stay close to what is seen, part for part
  var parts=rec.node.get_children().filter(func(m): return m is MeshInstance3D)
  assert(rec.body.get_child_count()==parts.size())
  for i in parts.size():
   var solid=rec.body.get_child(i)
   assert(solid.position==parts[i].position)
   var lay=ArrayMesh.new()
   var faces=[]
   faces.resize(Mesh.ARRAY_MAX)
   faces[Mesh.ARRAY_VERTEX]=solid.shape.get_faces()
   lay.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,faces)
   var seen=parts[i].mesh.get_aabb()
   assert(seen.grow(.035).encloses(lay.get_aabb()) and lay.get_aabb().grow(.06).encloses(seen),str(parts[i].name)+str(seen)+str(lay.get_aabb()))
  b.remove_piece(rec)

static func verify_foundations(g):
 var b=g.builder
 var d=b.piece_def("foundation")
 assert(not b.affordable(d,[0,3,0,0,0,0]) and b.affordable(d,[0,4,0,0,0,0]))
 var p=Vector3(0,1.3,7.)
 var angle=.37
 var first=b.place_piece("foundation",p,angle)
 var alone=first.node.get_node("Masonry").mesh.get_faces()
 var bounds=first.node.get_node("Masonry").mesh.get_aabb()
 assert(absf(bounds.size.x-2.4)<.035 and absf(bounds.size.z-2.4)<.035)
 assert(is_equal_approx(first.deck_cover.high.x,1.2))
 b.place_piece("foundation",p+Basis(Vector3.UP,angle).x*2.,angle+PI*.5)
 for reload in [false,true]:
  if reload: b.deserialize(b.serialize())
  await g.get_tree().process_frame
  await g.get_tree().physics_frame
  first=b.pieces[0]
  assert(first.joined==2 and b.pieces[1].joined==8)
  assert(absf(first.deck_cover.high.x-1.)<.002 and absf(first.deck_cover.low.x+1.2)<.002)
  assert(absf(b.pieces[1].deck_cover.low.z+1.)<.002)
  var depth=first.body.get_child(0).shape.size.y
  assert(depth>1. and across(g,first,0.,-.73).collider==first.body)
  assert(across(g,first,-1.18,-.73).collider==first.body)
  assert(across(g,first,-1.22,-.73).is_empty() and across(g,first,0.,-depth-.05).is_empty())
  for x in [.99,1.,1.01]:
   var hit=ray(g,first.node.to_global(Vector3(x,.2,0.)),Vector3.DOWN*.5)
   assert(hit and absf(hit.position.y-p.y)<.001 and hit.normal.y>.999)
 var refund=b.remove_piece(b.pieces[1])
 assert(refund==[0,4,0,0,0,0] and first.joined==0)
 assert(first.node.get_node("Masonry").mesh.get_faces()==alone)
 assert(is_equal_approx(first.deck_cover.high.x,1.2))
 var courses=first.courses
 var spot=Vector2i(0,7)
 assert(not g.world.terrain_edits.has(spot))
 g.world.terrain_edits[spot]=-1.5
 g.world.refresh_terrain_area(-1.,1.,6.,8.)
 var dug=first.courses
 g.world.terrain_edits.erase(spot)
 g.world.refresh_terrain_area(-1.,1.,6.,8.)
 assert(dug>courses and first.courses==courses)
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 print("PASS stone cost, rotated foundation joints, solid sides, grading, refund and reload")

static func verify_border(g):
 var b=g.builder
 var center=Vector3(0.,.75,7.)
 var angle=-.98
 var axes=Basis(Vector3.UP,angle)
 var middle=b.place_piece("foundation",center,angle)
 for x in [-1,0,1]:
  for z in [-1,0,1]:
   if x==0 and z==0: continue
   b.place_piece("foundation",center+axes*Vector3(x*2.,0,z*2.),angle+(x-z)*PI*.5)
 assert(middle.joined==15)
 var col=middle.body.get_child(0)
 assert(absf(col.shape.size.x-2.)<.003 and absf(col.shape.size.z-2.)<.003)
 b.deserialize(b.serialize())
 middle=b.pieces.front()
 assert(middle.joined==15)
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 for dir in b.masonry.EDGES:
  for r in [3.18,3.22]:
   var at=middle.node.to_global(dir*r+Vector3.UP*.2)
   assert(ray(g,at,Vector3.DOWN*.4).is_empty()==(r>3.2))
 b.remove_piece(middle)
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 for dir in b.masonry.EDGES:
  for r in [.78,.82]:
   var at=b.to_global(center+axes*dir*r+Vector3.UP*.2)
   assert(ray(g,at,Vector3.DOWN*.4).is_empty()==(r<.8))
 var restored=b.place_piece("foundation",center,angle)
 assert(restored.joined==15)
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 print("PASS 6.4 m exterior on a rotated 3 by 3 grid, open center, rejoin and reload")

static func verify_steps(g):
 var b=g.builder
 var camera=g.cam.global_transform
 var prev=g.pos
 var selection=b.selected
 var angle=.37
 var axis=Basis(Vector3.UP,angle)
 var p=Vector3(0.,.85,7.)
 var origin=p+axis.z*1.2
 var supply=[0,4,0,0,0,0]
 for id in ["stone_steps","wide_stone_steps"]:
  var d=b.piece_def(id)
  var width=1. if id=="stone_steps" else 2.
  assert(d.cost==[0,int(2*width),0,0,0,0] and d.subcategory=="Stairs")
  b.place_piece("foundation",p,angle)
  b.place_piece("doorway",p+axis.z,angle+PI)
  b.select_piece(b.PIECES.find(d))
  await g.get_tree().process_frame
  await g.get_tree().physics_frame
  var eye=origin+axis.z*3.+Vector3.UP*.6
  g.cam.look_at_from_position(g.to_global(eye),g.to_global(origin-Vector3.UP*.23))
  var ok=b.update_preview(g.cam,eye,supply)
  assert(ok and b.preview_snapped,b.preview_reason)
  assert(b.preview_pos.distance_to(origin)<.002 and Basis(Vector3.UP,b.preview_rot).z.dot(axis.z)>.999)
  assert(not b.validate_placement(d,origin,angle,eye,[0,1,0,0,0,0]))
  assert(not b.validate_placement(d,origin,angle,origin+axis.z*.4-Vector3.UP*.3,supply))
  var flight=b.place_piece(id,b.preview_pos,b.preview_rot)
  var faces=flight.node.get_node("StoneSteps").mesh.get_faces()
  assert(faces==b.ghost_piece.get_node("StoneSteps").mesh.get_faces())
  assert(not b.validate_placement(d,origin,angle,eye,supply))
  for reload in [false,true]:
   if reload: b.deserialize(b.serialize())
   await g.get_tree().process_frame
   await g.get_tree().physics_frame
   flight=b.pieces.back()
   assert(flight.id==id and flight.run>1.)
   assert(flight.node.get_node("StoneSteps").mesh.get_faces()==faces)
   var z=flight.run-.18
   var from=flight.node.to_global(Vector3(width*.5-.05,.1,z))
   var low=ray(g,from,Vector3.DOWN*2.)
   assert(low and low.collider==flight.body and low.position.y<p.y-.45 and low.normal.y>.8)
   assert(ray(g,from+axis.x*.1,Vector3.DOWN*2.).is_empty())
   assert(ray(g,from+axis.z*.25,Vector3.DOWN*2.).is_empty())
   var side=flight.node.to_global(Vector3(-width,-.59,.22))
   assert(ray(g,side,axis.x*width).collider==flight.body)
   assert(ray(g,side+axis.z*(z-.22)+Vector3.UP*.3,axis.x*width).is_empty())
  var start=origin+axis.z*(flight.run+.6)
  g.set_player_pos(g.world.ground(start.x,start.z)+Vector3.UP*.035)
  for i in 12: g.move_player(1./60.,Vector3.ZERO,false)
  for i in 75:
   g.move_player(1./60.,-axis.z,false)
   if (g.pos-origin).dot(axis.z)<-.55: break
  assert((g.pos-origin).dot(axis.z)<-.5 and absf(g.pos.y-p.y)<.045,"Stone steps ascent "+str(g.pos))
  for i in 75:
   g.move_player(1./60.,axis.z,false)
   if (g.pos-origin).dot(axis.z)>flight.run+.46: break
  assert((g.pos-origin).dot(axis.z)>flight.run+.4 and g.pos.y<p.y-.6,"Stone steps descent "+str(g.pos))
  var refund=b.remove_piece(flight)
  assert(refund==d.cost)
  var old=p+axis.z
  b.place_piece(id,old,angle)
  var saved=b.serialize()
  saved.reverse()
  b.deserialize(saved)
  assert(b.pieces.front().pos.distance_to(origin)<.002)
  b.deserialize(b.serialize())
  assert(b.pieces.front().pos.distance_to(origin)<.002)
  b.clear_all()
  await g.get_tree().process_frame
  await g.get_tree().physics_frame
 b.select_piece(selection)
 b.set_ghost_visible(false)
 g.set_player_pos(prev)
 g.cam.global_transform=camera
 print("PASS both stone entrances, preview, costs, low ends, rotated doorway walk, reload and refund")

static func verify_headers(g):
 var b=g.builder
 var prev=g.pos
 var cam=g.cam.global_transform
 var selection=b.selected
 var angle=.37
 var axes=Basis(Vector3.UP,angle)
 var at=Vector3(0.,8.,7.)
 var crown=at+Vector3.UP*b.WALL_H
 var h=b.LOG_PITCH
 var top=crown-Vector3.UP*h
 var beam=b.place_piece("beam",top,angle)
 var left=b.place_piece("pillar",at-axes.x,angle)
 var right=b.place_piece("pillar",at+axes.x,angle)
 b.place_piece("floor",at-axes.z,angle)
 b.place_piece("floor",at+axes.z,angle)
 b.place_piece("floor",crown-axes.z,angle)
 var rail=b.place_piece("beam_half",top+axes.x*3.5-Vector3.UP*1.25,angle+PI)
 var short_post=b.place_piece("pillar_half",at+axes.x*3.,angle)
 var outpost=b.place_piece("outpost_post",at-axes.x*5.,angle)
 var old=b.serialize()
 for i in [0,6]:
  old[i].erase("beam_depth")
  old[i].p[1]+=h-.256
 for reload in 3:
  if reload: b.deserialize(old if reload==1 else b.serialize())
  await g.get_tree().process_frame
  await g.get_tree().physics_frame
  beam=b.pieces[0]
  left=b.pieces[1]
  right=b.pieces[2]
  rail=b.pieces[6]
  short_post=b.pieces[7]
  outpost=b.pieces[8]
  assert(beam.pos.distance_to(top)<.002 and beam.node.get_meta("seat")==3)
  assert(rail.node.get_meta("seat")==2 and absf(rail.pos.y-top.y+1.25)<.002)
  assert(beam.sockets.any(func(s):return s.kind=="wall_edge" and s.world_pos.distance_to(crown)<.002))
  assert(beam.body.get_child(0).shape.get_faces()==b.SurfaceCollision.from_model(beam.node).get_faces())
  for post in [left,short_post]:
   assert(across(g,post,.21,.56).get("collider")==post.body)
   assert(across(g,post,.25,.56).is_empty())
  assert(across(g,beam,0.,.2).get("collider")==beam.body)
  assert(across(g,beam,0.,-.03).is_empty())
  assert(across(g,rail,.26,.19).get("collider")==rail.body)
  assert(across(g,rail,-.6,.19).is_empty())
  var ceiling=ray(g,g.to_global(at+Vector3.UP*1.8),Vector3.UP*.5)
  assert(ceiling.collider==beam.body and absf(g.to_local(ceiling.position).y-top.y)<.002)
  assert(outpost.sockets.any(func(s): return s.kind=="beam_2m" and absf(s.world_pos.y-crown.y+.256)<.002))
  assert(left.sockets.any(func(s): return s.kind=="beam_2m" and s.world_pos.distance_to(top)<.002))
 # A snapped mixed-style beam seats flush on either post type.
 for post in [outpost,right]:
  for id in ["beam","outpost_beam"]:
   b.select_piece(b.PIECES.find(b.piece_def(id)))
   var eye=post.pos+axes.x*1.8+Vector3.UP*2.22
   g.cam.look_at_from_position(g.to_global(eye),g.to_global(post.pos+Vector3.UP*2.22))
   b.update_preview(g.cam,eye,[50,50,50,50,50,50])
   assert(b.preview_snapped and absf(b.preview_pos.y-crown.y+(h if id=="beam" else .256))<.002)
   if id=="beam" and post==right: assert(b.ghost_piece.get_meta("seat")!=0)
 b.select_piece(selection)
 b.set_ghost_visible(false)
 g.cam.global_transform=cam
 g.set_player_pos(at+axes.z*.95+Vector3.UP*.04)
 for i in 12: g.move_player(1./60.,Vector3.ZERO,false)
 for i in 60:
  g.move_player(1./60.,-axes.z,false)
  if (g.pos-at).dot(axes.z)<-.65: break
 assert((g.pos-at).dot(axes.z)<-.65 and absf(g.pos.y-at.y)<.05,"Walk below the balcony")
 g.set_player_pos(prev)
 b.remove_piece(left)
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 assert(beam.node.get_meta("seat")==2 and not beam.node.get_node("PegL").visible)
 assert(across(g,beam,-.98,.19).get("collider")==beam.body)
 assert(across(g,beam,-1.08,.19).is_empty())
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 print("PASS Frontier posts, saddle joints, mixed sockets, balcony headroom, removal and old beam saves")

static func verify_frontier(g):
 var b=g.builder
 var yaw=-.82
 var p=Vector3(2.5,48.,5.)
 var axes=Basis(Vector3.UP,yaw)
 var wall=b.place_piece("wall",p,yaw)
 var window=b.place_piece("window",p+axes.x*4.,yaw)
 var door=b.place_piece("doorway",p-axes.x*4.,yaw)
 var roofs=[]
 for id in ["roof","roof_ridge","roof_eave","roof_outer","roof_inner"]:
  roofs.append(b.place_piece(id,p+axes.z*5.+axes.x*4.*roofs.size(),yaw))
 var grain=wall.node.get_node("Log2").get_instance_shader_parameter("timber_seed")
 for reload in [false,true]:
  if reload:
   b.deserialize(b.serialize())
   wall=b.pieces[0]
   window=b.pieces[1]
   door=b.pieces[2]
   roofs=b.pieces.slice(3)
  await g.get_tree().process_frame
  await g.get_tree().physics_frame
  assert(wall.node.get_node("Log2").get_instance_shader_parameter("timber_seed")==grain)
  var frame=across(g,door,.565,1.58)
  assert(frame.collider==door.body and absf(door.node.to_local(frame.position).z-.239)<.002)
  for x in [-.45,0.,.45]:
   assert(across(g,door,x,2.11).is_empty())
   assert(across(g,door,x,2.14).collider==door.body)
  assert(absf(door.node.get_node("Log5").get_aabb().position.x+door.node.get_node("Log5").position.y-2.25)<.001)
  var glass=across(g,window,.21,1.34)
  assert(glass.collider==window.body and absf(window.node.to_local(glass.position).z-.009)<.002)
  var sill=across(g,window,0.,.98)
  assert(sill.collider==window.body and absf(window.node.to_local(sill.position).z-.243)<.002)
  for y in [1.08,1.91]:
   var pane=across(g,window,-.21,y)
   assert(pane.collider==window.body and absf(window.node.to_local(pane.position).z-.009)<.002)
  assert(wall.node.get_node("EndR").get_child_count()==6)
  for i in 6:
   var at=(i+.5)*b.LOG_PITCH
   var exposed=wall.node.get_node("EndR").get_child(i).visible
   var hit=across(g,wall,0.,at)
   assert(hit.collider==wall.body and absf(wall.node.to_local(hit.position).z-.227)<.005)
   assert(across(g,wall,1.31,at).is_empty()!=exposed)
   assert(across(g,wall,1.33,at).is_empty())
  for roof in roofs:
   assert(roof.body.get_child(0).shape.get_faces()==b.SurfaceCollision.from_model(roof.node).get_faces())
   var z=.91 if roof.id=="roof_inner" else 1.59
   var low=ray(g,roof.node.to_global(Vector3(.32,2.,z)),Vector3.DOWN*3.)
   assert(low and low.collider==roof.body and roof.node.to_local(low.position).y<.7)
   assert(ray(g,roof.node.to_global(Vector3(.32,2.,1.79)),Vector3.DOWN*3.).is_empty())
   if roof.id=="roof_eave":
    assert(across(g,roof,.82,-.56,1.4).get("collider")==roof.body)
    assert(across(g,roof,.45,-.68,1.4).is_empty())
   if roof.id=="roof_outer":
    assert(ray(g,roof.node.to_global(Vector3(1.59,2.,1.55)),Vector3.DOWN*3.).get("collider")==roof.body)
  var next=b.place_piece("half_wall",p+axes.x*2.,yaw+PI)
  await g.get_tree().physics_frame
  for i in 3:
   var y=(i+.5)*b.LOG_PITCH
   assert(not wall.node.get_node("EndR").get_child(i).visible)
   assert(across(g,wall,1.15,y).collider==next.body)
  b.remove_piece(next)
  await g.get_tree().process_frame
  await g.get_tree().physics_frame
  for i in 3:
   var y=(i+.5)*b.LOG_PITCH
   assert(across(g,wall,1.31,y).is_empty()!=wall.node.get_node("EndR").get_child(i).visible)
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 print("PASS Frontier glass, frame clearance, corner tail removal, roof slopes and saved finishes")

static func verify_loft(g):
 var b=g.builder
 var prev=g.pos
 var camera=g.cam.global_transform
 var yaw=.43
 var axes=Basis(Vector3.UP,yaw)
 var p=Vector3(0.,6.,7.)
 var landing=p-axes.z*b.GRID+Vector3.UP*b.WALL_H
 b.place_piece("floor",p+axes.z*b.GRID,yaw)
 b.place_piece("floor",p,yaw+PI)
 var upper=b.place_piece("floor",landing,yaw+PI*.5)
 var stairs=b.place_piece("stairs",p,yaw)
 var deck_mesh=upper.node.get_node("Floorboards").mesh
 var stair_mesh=stairs.node.get_node("Treads").mesh
 assert(stair_mesh.get_aabb().end.y<b.WALL_H and stair_mesh.get_aabb().position.y>=-.001)
 assert(b.pieces[0].node.get_node("Floorboards").global_basis.x.dot(b.pieces[1].node.get_node("Floorboards").global_basis.x)>.999)
 for reload in [false,true]:
  if reload: b.deserialize(b.serialize())
  await g.get_tree().process_frame
  await g.get_tree().physics_frame
  upper=b.pieces[2]
  stairs=b.pieces[3]
  assert(upper.node.get_node("Floorboards").mesh==deck_mesh and stairs.node.get_node("Treads").mesh==stair_mesh)
  var under=upper.node.to_global(Vector3(0,-.5,0))
  var up=ray(g,under,Vector3.UP)
  assert(up.collider==upper.body and absf(up.position.y-landing.y+.072)<.003)
  var joist=ray(g,under+upper.node.global_basis.x*.34,Vector3.UP)
  assert(joist.collider==upper.body and absf(joist.position.y-landing.y+.24)<.003)
  assert(ray(g,under+Vector3.UP*.34,axes.z*.23).is_empty())
  for z in [.8,0.,-.8]:
   var centre=stairs.node.to_global(Vector3(0,(1.-z)*b.WALL_H*.5, z))
   var ramp=ray(g,centre+Vector3.UP*.3,Vector3.DOWN*.6)
   assert(ramp.collider==stairs.body and ramp.normal.y>.61)
   assert(ray(g,centre+Vector3.UP*.68-axes.x*1.1,axes.x*2.2).is_empty())
   if z==0.: assert(ray(g,centre-Vector3.UP*.65-axes.x*1.1,axes.x*2.2).is_empty())
 g.set_player_pos(p+axes.z*1.68+Vector3.UP*.04)
 for i in 12: g.move_player(1./60.,Vector3.ZERO,false)
 for i in 110:
  g.move_player(1./60.,-axes.z,false)
  if (g.pos-p).dot(axes.z)<-1.65: break
 assert((g.pos-p).dot(axes.z)<-1.6 and absf(g.pos.y-landing.y)<.04,"Timber ascent "+str(g.pos))
 for i in 110:
  g.move_player(1./60.,axes.z,false)
  if (g.pos-p).dot(axes.z)>1.65: break
 assert((g.pos-p).dot(axes.z)>1.6 and absf(g.pos.y-p.y)<.04,"Timber descent "+str(g.pos))
 assert(b.remove_piece(stairs)==b.piece_def("stairs").cost)
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 g.set_player_pos(prev)
 g.cam.global_transform=camera
 print("PASS timber loft, open joist bays, rotated stairs, ascent, descent, reload and refund")

static func verify_log_walls(g):
 var b=g.builder
 var yaw=PI*.25
 var axes=Basis(Vector3.UP,yaw)
 var p=Vector3(0.,.9,7.)
 var edge=p+axes.z
 var up=Vector3.UP*b.WALL_H
 var door=b.place_piece("doorway",edge,yaw)
 assert(not door.node.get_node("Sill").visible)
 var stone=b.place_piece("foundation",p,yaw)
 assert(door.node.get_node("Sill").visible and door.node.has_node("Threshold"))
 b.place_piece("floor",p+up,yaw)
 var full=b.place_piece("wall",edge+up,yaw+PI)
 var next=edge+axes.x*2.
 var low=b.place_piece("half_wall",next+up,yaw)
 var high=b.place_piece("half_wall",next+up*1.5,yaw+PI)
 var side=b.place_piece("window",p+axes.x,yaw+PI*.5)
 assert(side.node.get_node("Sill").visible)
 assert(b._log_axis_is_z(axes.x)!=b._log_axis_is_z(axes.z))
 assert(not full.node.get_node("EndL").visible and not low.node.get_node("EndL").visible and not high.node.get_node("EndR").visible)
 assert(low.node.get_node("EndR").get_child(0).visible!=high.node.get_node("EndL").get_child(0).visible)
 for rec in [full,low,high]: assert(not rec.node.get_node("Sill").visible)
 assert(not full.node.has_node("Log6") and not low.node.has_node("Log3") and not high.node.has_node("Log3"))
 for i in 6:
  var log_mesh=full.node.get_node("Log%d"%i)
  var half=low if i<3 else high
  var same=half.node.get_node("Log%d"%(i%3))
  assert(absf(log_mesh.global_position.y-same.global_position.y)<.001)
  assert(log_mesh.material_override==same.material_override and log_mesh.mesh==same.mesh)
  assert(log_mesh.get_instance_shader_parameter("timber_seed")==same.get_instance_shader_parameter("timber_seed"))
 assert(is_equal_approx(full.node.get_node("Log0").global_position.y-door.node.get_node("Log5").global_position.y,b.LOG_PITCH))
 b.remove_piece(stone)
 assert(not door.node.get_node("Sill").visible and not side.node.get_node("Sill").visible)
 b.place_piece("foundation",p,yaw+PI*.5)
 b.deserialize(b.serialize())
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 door=b.pieces[0]
 assert(door.node.get_node("Sill").visible and not b.pieces[2].node.get_node("Sill").visible)
 assert(across(g,door,.73,.075).collider==door.body and across(g,door,0.,.08).is_empty())
 var upper=b.pieces[2]
 assert(across(g,upper,0.,.04).collider==upper.body)
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 # Old mounts can precede the wall in a save. Both sides, including a
 # counter at a window, should move exactly once. Keep free placements.
 b.place_piece("kitchen_rack",p+axes.z*.145,yaw)
 b.place_piece("prep_counter",next-axes.z*.152,yaw+PI)
 var free=p-axes.z*.145+axes.x*.08
 b.place_piece("prep_counter",free,yaw+PI)
 b.place_piece("wall",p,yaw+PI)
 b.place_piece("window",next,yaw)
 for reload in 2:
  b.deserialize(b.serialize())
  assert(b.pieces[0].pos.distance_to(p+axes.z*b.LOG_FACE)<.002)
  assert(b.pieces[1].pos.distance_to(next-axes.z*b.LOG_SILL)<.002)
  assert(b.pieces[2].pos.distance_to(free)<.002)
  for i in 3: assert(b.pieces[i].node.position.is_equal_approx(b.pieces[i].pos))
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 print("PASS six-log walls, reversed three-log halves, timber sills, corner tails, doorway and saved mounts")

static func verify_pads(g):
 var b=g.builder
 var angle=PI/4.
 var p=Vector3(24.,75.,-15.)
 var pad=b.place_piece("waystone_pad",p,angle)
 await g.get_tree().physics_frame
 var down=func(rec,x,z): return ray(g,rec.node.to_global(Vector3(x,1.4,z)),Vector3.DOWN*1.4)
 # Flat to walk on, with a low step below it, and nothing past its eight sides
 for spot in [Vector3(0,.185,0),Vector3(.3,.185,.3),Vector3(-.5,.185,.2),Vector3(0,.085,.85),Vector3(.6,.085,.6)]:
  var hit=down.call(pad,spot.x,spot.z)
  assert(hit.collider==pad.body and absf(pad.node.to_local(hit.position).y-spot.y)<.002)
 assert(down.call(pad,.88,.88).is_empty())
 # Three crystals stand clear of each other, with open air over the seal
 for turn in [PI/2.,PI,-PI/4.]:
  var way=Vector3(sin(turn),0,cos(turn))
  var top=down.call(pad,way.x*.65,way.z*.65)
  assert(top.collider==pad.body and pad.node.to_local(top.position).y>.6)
 assert(ray(g,pad.node.to_global(Vector3(-1.4,.5,0)),pad.node.global_basis.x*1.9).is_empty())
 assert(g.trip.pad_height("pad:%d"%b.transit_pads.find(pad))>p.y+.185)
 b.remove_piece(pad)
 # The disk: a flat deck, a slope you can walk up, clamps on three sides, room to stand by the cell
 p.x+=6.
 var disk=b.place_piece("transit_pad",p,angle)
 await g.get_tree().physics_frame
 for spot in [Vector3(0,.12,0),Vector3(.3,.12,0),Vector3(.544,.08,0)]:
  var hit=down.call(disk,spot.x,spot.z)
  assert(hit.collider==disk.body and absf(disk.node.to_local(hit.position).y-spot.y)<.004)
 assert(down.call(disk,.36,-.36).position.y>p.y+.4)
 for way in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT]: assert(down.call(disk,way.x*.65,way.z*.65).collider==disk.body)
 assert(down.call(disk,.65,0.).is_empty())
 var stand=PhysicsShapeQueryParameters3D.new()
 stand.shape=CapsuleShape3D.new()
 stand.shape.radius=.3
 stand.shape.height=1.8
 stand.transform.origin=p+Vector3.UP*(b.transit_model.PADS.transit_pad.stand+.9)
 stand.collision_mask=2
 assert(g.get_world_3d().direct_space_state.intersect_shape(stand).is_empty())
 b.remove_piece(disk)

static func verify_ribway(g):
 var rib=preload("res://ribway.gd")
 var row=Node3D.new()
 g.world.add_child(row)
 row.global_position=Vector3(0,520,0)
 var bodies=[]
 for i in 2:
  var basis=Basis(Vector3.UP,.59+1.7*i).scaled(Vector3.ONE*(.79+.36*i))
  bodies.append(rib.solid(g.world,row,Transform3D(basis,Vector3(i*105.,.3,0.))))
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 var probes=[]
 for body in bodies:
  var b=body.global_basis
  var hit=func(pt,delta):return ray(g,body.to_global(pt),b*delta,1)
  assert(hit.call(Vector3(0,9.,-23.),Vector3.DOWN*10.).get("collider")==body)
  assert(hit.call(Vector3(0,13.,-7.),Vector3.DOWN*9.).get("collider")==body)
  # An unbroken rib at shoulder height and a neighbouring open doorway.
  assert(hit.call(Vector3(0,1.25,-9.9),Vector3.RIGHT*10.).get("collider")==body)
  assert(hit.call(Vector3(0,1.25,-8.45),Vector3.RIGHT*11.).is_empty())
  for side in [-1.,1.]:
   var cheek=Vector3(side*4.,.26,-22.45)
   assert(hit.call(cheek,Vector3.UP*3.).get("collider")==body)
   assert(hit.call(cheek,Vector3.RIGHT*side*3.5).is_empty())
   assert(hit.call(Vector3(side,1.72,-15.8),Vector3.BACK*25.).is_empty())
   for eye in [Vector3(1.62,2.33,-25.85),Vector3(1.76,3.58,-23.17),Vector3(1.62,4.64,-20.67)]:
    eye.x*=side
    var normal=Vector3(.674*side,.738,0.)
    var hollow=hit.call(eye+normal*2.6,-normal*5.)
    assert(hollow.get("collider")==body and (body.to_local(hollow.position)-eye).dot(normal)<-.45,str(eye,hollow))
  probes.append([body.to_global(Vector3(0,9.,-23.)),b*Vector3.DOWN*10.])
 row.free()
 await g.get_tree().physics_frame
 for probe in probes: assert(ray(g,probe[0],probe[1],1).is_empty())
 print("PASS Ribway skull and all six cavities, cheek overhangs, spine, rib, side door, two open lanes, rotation, scale and removal")

static func verify_flats(g):
 await verify_ribway(g)
 var forms=load("res://flats_forms.gd").new()
 forms.setup()
 var row=Node3D.new()
 g.world.add_child(row)
 row.global_position=Vector3(0,500,0)
 var keys=[0,1,2,3,"ironstone","iron_ore","clay","salt","seam0","seam1","seam2","seam3"]
 for i in keys.size():
  var body=StaticBody3D.new()
  row.add_child(body)
  body.transform=Transform3D(Basis(Vector3.UP,.29*i).scaled(Vector3.ONE*(.82+.045*i)),Vector3(i*13.,0.,0.))
  g.world.SurfaceCollision.attach(body,g.world.surface_shape(forms.meshes[keys[i]]))
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 for i in keys.size():
  var body=row.get_child(i)
  var from=Vector3(0,2.,3.)
  var miss=Vector3(2.2,2.2,3.)
  var delta=Vector3.FORWARD*6.
  if i<4:
   # Both shoulders have solid tops. The lens sits in front of the hollow.
   for x in [-2.68,2.68]:
    var ground=Vector3(x,2.,0.)
    var down=body.global_basis*Vector3.DOWN*4.
    assert(ray(g,body.to_global(ground),down,1).get("collider")==body)
    assert(ray(g,body.to_global(Vector3(x*1.78,2.,0.)),down,1).is_empty())
   var mouth=body.to_global(Vector3(0,.76,3.))
   var aim=body.global_basis*Vector3.FORWARD*6.
   var stone_hit=ray(g,mouth,aim,1)
   assert(stone_hit.get("collider")==body)
   var lens=row.get_child(8+i)
   var gem=ray(g,lens.to_global(Vector3(0,.76,3.)),lens.global_basis*Vector3.FORWARD*6.,1)
   assert(gem.get("collider")==lens)
   assert(lens.to_local(gem.position).z>body.to_local(stone_hit.position).z+.24)
   var tip=forms.tip[i]
   var high=Vector3(.39*tip.x,lerpf(1.21,tip.y,.83),3.)
   var below=Vector3(tip.x,lerpf(1.21,tip.y,.54),3.)
   assert(ray(g,body.to_global(high),body.global_basis*delta,1).get("collider")==body,str(i))
   assert(ray(g,body.to_global(below),body.global_basis*delta,1).is_empty(),str(i))
  if i>=8:
   from.y=.72
   miss=Vector3(0,1.5,3.)
  elif i>=4:
   from=Vector3(0,3,0)
   miss=Vector3(2.9,3,0)
   delta=Vector3.DOWN*5.
  var hit=ray(g,body.to_global(from),body.global_basis*delta,1)
  assert(hit.get("collider")==body,str(keys[i]))
  assert(ray(g,body.to_global(miss),body.global_basis*delta,1).is_empty(),str(keys[i]))
 row.queue_free()
 await g.get_tree().physics_frame
 print("PASS Glass Flats rotated swept blades, clear air below tips, four seams and ore, ironstone, clay and salt surfaces")

# Seven's shelter is not a solid box. Check the low edge, daylight, and a moving drop.
static func lantern_probes(g,site):
 var unit=site.get_node("SevenLantern")
 var body=site.get_child(0)
 assert(body is StaticBody3D and body.collision_layer==1 and body.get_child_count()==7)
 for col in body.get_children():
  assert(col.shape is ConcavePolygonShape3D and col.shape.backface_collision)
 var fwd=site.global_basis*Vector3.FORWARD
 var hit=ray(g,site.to_global(Vector3(0,1.35,3.5)),fwd*3.,1)
 assert(hit.get("collider")==body and absf(site.to_local(hit.position).z-1.5)<.12,"Sealed viewport")
 var foot=ray(g,site.to_global(Vector3(0,.55,2.01)),site.global_basis*Vector3.DOWN*.65,1)
 assert(foot.get("collider")==body and absf(site.to_local(foot.position).y-.16)<.022,"Step")
 var arch=ray(g,site.to_global(Vector3(-3.,1.,.1)),site.global_basis*Vector3.UP*8.,1)
 assert(arch.get("collider")==body and site.to_local(arch.position).y>4.8,"Swept underside")
 assert(ray(g,site.to_global(Vector3(-3.5,2.2,3.)),fwd*6.,1).is_empty(),"Open air under the hook")
 var bank=ray(g,site.to_global(Vector3(2.5,3.,1.7)),site.global_basis*Vector3.DOWN*3.,1)
 assert(bank.get("collider")==body and site.to_local(bank.position).y>.55,"Drift follows the slope")
 for i in 6:
  var bell=unit.model.get_node("Stormglass_%02d"%(i+1))
  var center=Vector3(.013,bell.get_aabb().position.y*.62,0)
  var glass=ray(g,bell.to_global(center+Vector3.BACK*.22),bell.global_basis*Vector3.FORWARD*.44,1)
  assert(glass.get("collider")==bell.get_node("Swing"),"Missing animated glass %d"%i)
  var clear=bell.to_global(Vector3(.057,-.069,.15))
  assert(ray(g,clear,bell.global_basis*Vector3.FORWARD*.30,1).is_empty(),"Space next to the cord")
 print("PASS Lantern shell, step, drift, arch, six moving blades and gaps")

static func verify_lantern(g):
 var row=g.world.group(g.world,Vector3(0,88,0))
 var data={"node":row,"blocks":[]}
 preload("res://distress_sites.gd").build(g.world.wilds,data,Vector2.ZERO,{"p":Vector2.ZERO,"region":2,"keeper":false})
 var site=data.encounter
 site.rotation.y=.71
 site.scale=Vector3.ONE*1.13
 var unit=site.get_node("SevenLantern")
 unit.tick(.32,.48,.67,0.)
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 lantern_probes(g,site)
 var start=site.to_global(Vector3(0,1.35,3.5))
 var dir=site.global_basis*Vector3.FORWARD*3.
 row.free()
 await g.get_tree().physics_frame
 assert(ray(g,start,dir,1).is_empty(),"Leftover Lantern collision")
 print("PASS Rotated and scaled Lantern and removal")

static func verify_encounters(g):
 var row=g.world.group(g.world,Vector3(0,80,0))
 var fixtures=[]
 for r in 5:
  var data={"node":row,"blocks":[]}
  preload("res://distress_sites.gd").build(g.world.wilds,data,Vector2.ZERO,{"p":Vector2.ZERO,"region":maxi(1,r),"keeper":r>0})
  if r==0: data.bodd.position.y=0.
  data.encounter.position=Vector3(r*25.,0,0)
  fixtures.append(data.encounter)
 await g.get_tree().physics_frame
 var cook=fixtures[0].get_node("Bodd")
 var chest=ray(g,cook.to_global(Vector3(0,.72,1)),Vector3.FORWARD*1.4,1)
 assert(chest and chest.collider.get_parent()==cook)
 for y in [1.35,.72]:
  var x=0. if y>1. else .53
  assert(ray(g,cook.to_global(Vector3(x,y,1)),Vector3.FORWARD*1.4,1).is_empty())
 # The post, pot and bench stop a ray, the open serving space does not.
 var camp=fixtures[0]
 for at in [Vector3(1.61,1.52,1.69),Vector3(2.56,.69,1.69),Vector3(3.62,.84,1.69)]:
  var h=ray(g,camp.to_global(at),Vector3.FORWARD*1.2,1)
  assert(h and h.collider.get_parent()==camp)
 for at in [Vector3(2.28,1.33,1.69),Vector3(3.96,1.37,1.69),Vector3(3.99,.28,1.69)]:
  assert(ray(g,camp.to_global(at),Vector3.FORWARD*1.4,1).is_empty())
 # Beside the antenna, between roots, between blades, through coral and between fins.
 var gaps=[Vector3(.58,4.5,3),Vector3(2.4,1.2,6),Vector3(0,5.2,9),Vector3(0,6,9),Vector3(0,15,9)]
 for i in 5:
  var root=fixtures[i]
  var hit=ray(g,root.to_global(Vector3(0,1.75,10)),Vector3.FORWARD*20.,1)
  assert(hit and hit.collider.get_parent()==root,"Missing encounter collision %d"%i)
  assert(ray(g,root.to_global(gaps[i]),Vector3.FORWARD*(4.9 if i==1 else 18.),1).is_empty(),"Blocked encounter gap %d"%i)
 row.free()
 print("PASS shelter and all four Keeper surfaces and open gaps")

# Issa's pod is solid where it is drawn, and open where the hatch tore away.
static func verify_escape_pod(g):
 var ship=g.rescue.ship
 var drawn=ship.mesh.generate_triangle_mesh()
 var matched=0
 for i in 72:
  var from=Vector3(0,.35+(i%6)*.55,0)+Vector3.FORWARD.rotated(Vector3.UP,i*TAU/72.)*3.6
  var way=(Vector3(0,from.y,0)-from).normalized()
  var seen=drawn.intersect_ray(from,way)
  if seen.is_empty() or seen.position.distance_to(from)>3.9: continue
  # Looking in past the torn hatch, the lit works are only for show.
  if Vector2(seen.position.x,seen.position.z).length()<1.05 and from.y<2.6: continue
  var hit=ray(g,ship.to_global(from),ship.global_basis*way*4.,1)
  assert(hit and hit.position.distance_to(ship.to_global(seen.position))<.045,"Escape pod surface %d"%i)
  matched+=1
 assert(matched>55)
 var gap=ray(g,ship.to_global(Vector3(.6,.8,3.2)),ship.global_basis*Vector3(0,0,-6.),1)
 assert(gap and ship.to_local(gap.position).z< -1.)
 var hatch=ray(g,ship.to_global(Vector3(-.25,1.3,3.2)),ship.global_basis*Vector3(0,0,-6.),1)
 assert(hatch and ship.to_local(hatch.position).z>1.2)
 # Under the bent leg, and beside the aerial.
 for clear in [[Vector3(-3.2,.08,.2),Vector3(1.2,0,0)],[Vector3(1.4,3.7,3.),Vector3(0,0,-6.)]]:
  assert(ray(g,ship.to_global(clear[0]),ship.global_basis*clear[1],1).is_empty())
 print("PASS escape pod surfaces, torn hatch and clear air")
static func verify_pens(g):
 var b=g.builder
 var f=b.fences
 var camera=g.cam.global_transform
 var yaw=.37
 var axes=Basis(Vector3.UP,yaw)
 var p=Vector3(1,70,6)
 var count=0
 for d in b.PIECES:
  if not f.has(d.id): continue
  assert(d.subcategory=="Fences" and d.cat=="structure")
  var item=f.kind(d.id)
  var r=b.place_piece(d.id,p,yaw)
  count+=1
  await g.get_tree().physics_frame
  var slope=f.profile(b,d.id,p,yaw)
  var dy=(slope.x+slope.y)*.5
  if f.gate(d.id):
   var height=maxf(0.,maxf(slope.x,slope.y))
   var at= -f.width(d.id)*.5+.52
   assert(across(g,r,at,1.11+height).collider.get_meta("piece")==r)
   assert(across(g,r,at,.886+height).is_empty())
   g.cam.look_at_from_position(r.node.to_global(Vector3(at,.886+height,2.)),r.node.to_global(Vector3(at,.886+height,0)))
   assert(f.aimed(g)==r)
   assert(f.toggle(b,r,p+axes.z*2.)=="")
   for i in 35: await g.get_tree().physics_frame
   assert(across(g,r,at,1.11+height).is_empty())
   assert(absf(r.leaves[0].rotation.y-PI*.5)<.001)
   assert(ray(g,r.node.to_global(Vector3(0,1.11+height,-.78)),-axes.x*2.3).collider.get_meta("piece")==r)
   b.deserialize(b.serialize())
   r=b.pieces[0]
   await g.get_tree().process_frame
   await g.get_tree().physics_frame
   assert(r.swing==1 and across(g,r,at,1.11+height).is_empty())
   assert(f.toggle(b,r,p-axes.z*2.)=="")
   for i in 35: await g.get_tree().physics_frame
   assert(r.swing==0 and across(g,r,at,1.11+height).collider.get_meta("piece")==r)
  elif item=="stakes":
   assert(across(g,r,0,1.1+dy).collider==r.body)
   assert(across(g,r,0,2.49+dy).is_empty())
  else:
   assert(across(g,r,0,1.1+dy).collider==r.body)
   assert(across(g,r,0,.865+dy).is_empty())
  assert(b.remove_piece(r)==d.cost)
  await g.get_tree().process_frame
  await g.get_tree().physics_frame
  assert(ray(g,b.to_global(p+axes.z+Vector3.UP*1.1),-axes.z*2.).is_empty())
 assert(count==10 and f.runs.is_empty() and not f.gate_count)
 var prev=b.selected
 var d=b.piece_def("pen_frontier_rail")
 var a=b.place_piece(d.id,b.world.ground(2,6),0.)
 var end=a.ends[1]
 b.select_piece(b.PIECES.find(d))
 g.cam.look_at_from_position(b.to_global(end+Vector3(0,1.,2.4)),b.to_global(end+Vector3.UP))
 await g.get_tree().physics_frame
 var bag=[18,0,0,0,0,0]
 var player=end+Vector3.BACK*2.4
 assert(b.update_preview(g.cam,player,bag,false) and b.preview_snapped,b.preview_reason)
 assert(absf(b.preview_pos.x-4.)<.01)
 for i in 6: b.rotate_piece(1)
 assert(b.update_preview(g.cam,player,bag,false) and b.preview_snapped,b.preview_reason)
 var turn=b.place_piece(d.id,b.preview_pos,b.preview_rot)
 assert(turn.ends[0].distance_to(end)<.01 and not turn.node.get_node("Post0").visible and turn.posts[0].disabled)
 assert(not b.validate_placement(d,a.pos,0.,player,bag))
 assert(not b.validate_placement(d,a.pos,PI*.5,player,bag))
 b.remove_piece(a)
 assert(turn.node.get_node("Post0").visible and not turn.posts[0].disabled)
 b.clear_all()
 b.select_piece(prev)
 b.set_ghost_visible(false)
 g.cam.global_transform=camera
 await g.get_tree().process_frame
 await g.get_tree().physics_frame

 var who=g.creatures
 var origin=b.world.ground(3.,4.)
 var gate_at=b.world.ground(3.,6.)
 var door=b.place_piece("pen_frontier_single",gate_at,0.)
 for side in [-1.,1.]:
  b.place_piece("pen_frontier_short",b.world.ground(3.+side*1.5,6.),0.)
  b.place_piece("pen_frontier_rail",b.world.ground(3.+side,2.),0.)
  for z in [3.,5.]: b.place_piece("pen_frontier_rail",b.world.ground(3.+side*2.,z),PI*.5)
 var c=who.spawn("grimmaw",origin)
 await g.get_tree().physics_frame
 for i in 58: who.shift(c,Vector3.BACK*.06)
 assert(c.position.z>5. and c.position.z<5.75)
 c.position=origin
 await g.get_tree().physics_frame
 var result=f.toggle(b,door,origin)
 assert(result=="")
 for i in 36: await g.get_tree().physics_frame
 var goal=b.world.ground(3.,8.)
 for i in 40:
  var dir=who.track(c,goal,.033) if who.has_method("track") else Vector3.BACK
  who.go(c,dir,3.,.033)
 assert(c.position.z>6.8)
 c.position=gate_at
 await g.get_tree().physics_frame
 assert(f.toggle(b,door,origin)=="Clear the gate swing first")
 who.all.erase(c)
 c.free()
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 print("PASS ten fence modules, rail gaps, hinged gates, aim, reload, post handoff, corner snap, removal and Grimmaw pen")

static func verify(g):
 assert(g.diagnostic and g.builder.pieces.is_empty())
 var w=g.world
 var b=g.builder
 await verify_flats(g)
 await verify_encounters(g)
 await verify_lantern(g)
 # Old wreck cylinders stopped the log at 5.58 m, above the right wing.
 var wing=ray(g,w.to_global(Vector3(-2.0674,8.,-5.00347)),Vector3.DOWN*10.,1)
 assert(wing and wing.position.y>.7 and wing.position.y<1.1)
 verify_escape_pod(g)
 for tree in w.harvestables+w.timber.grove:
  if tree.kind!="tree": continue
  var shape=tree.body.get_child(0).shape
  if tree.has("slices"):
   var stem=tree.slices[0]
   assert(shape==w.surface_shape(stem[0].multimesh.mesh) and tree.body.transform.is_equal_approx(stem[2]))
  else:
   assert(shape==w.surface_shape(tree.root.get_child(0).mesh) and tree.body.transform.is_equal_approx(tree.root.transform))
 var crags={}
 for body in w.get_children():
  if body is StaticBody3D and body.basis.get_scale().y>8.:
   crags[Vector2(body.position.x,body.position.z)]=body
 for p in w.land.spires:
  assert(crags.has(p))
  var mesh=w.land.crag_meshes[posmod(hash(p),7)]
  assert(crags[p].get_child(0).shape==w.surface_shape(mesh))

 # A disposable elevated row keeps the tests away from terrain and other props.
 var row={}
 for d in b.PIECES:
  var rec=b.place_piece(d.id,Vector3(-110.+row.size()*4.,75.,20.),.34)
  assert(rec.body.get_child_count()>0,d.id+" has no physical surface")
  row[d.id]=rec
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 for id in ["gable","outpost_gable","slope_wall","outpost_slope_l","slope_wall_r","outpost_slope_r"]:
  if not row.has(id): continue
  var rec=row[id]
  var centered=id.ends_with("gable")
  var side=-1. if id.ends_with("_r") else 1.
  assert(across(g,rec,0.,.25).get("collider")==rec.body)
  assert(across(g,rec,.77 if centered else .25*side,.49 if centered else .9).is_empty())
 for id in ["roof_inner","outpost_roof_inner"]:
  if not row.has(id): continue
  var rec=row[id]
  var valley=ray(g,rec.node.to_global(Vector3(.1,2.,0.)),Vector3.DOWN*3.)
  assert(valley and valley.position.y-rec.pos.y<.8)
 for id in ["chair","table","log_rack","stone_pile","outpost_rack","outpost_bin","heater","beacon","core","workbench"]:
  var rec=row[id]
  var probe={"chair":[0.,.23],"table":[.24,.39],"log_rack":[0.,.8],"stone_pile":[0.,.58],
   "outpost_rack":[0.,.8],"outpost_bin":[0.,.93],
   "heater":[.30,1.28],"beacon":[.48,1.61],"core":[.41,1.46],"workbench":[0.,.63]}[id]
  assert(across(g,rec,probe[0],probe[1]).is_empty(),id+" blocks empty space")
 for id in b.BED_IDS:
  var rec=row[id]
  var top_hit=ray(g,rec.node.to_global(Vector3(0,1.,0)),Vector3.DOWN)
  assert(top_hit.get("collider")==rec.body and absf(top_hit.position.y-rec.pos.y-.59)<.08)
  assert(across(g,rec,0.,.08).is_empty(),id+" blocks the gap under the frame")
  assert(across(g,rec,.49,.08,1.9).get("collider")==rec.body)
  var foot=ray(g,rec.node.to_global(Vector3(.49,1.4,1.515)),Vector3.DOWN*1.6)
  assert(foot.get("collider")==rec.body)
  assert(ray(g,rec.node.to_global(Vector3(0,1.4,1.64)),Vector3.DOWN*1.6).is_empty())
  assert(ray(g,rec.node.to_global(Vector3(0,1.4,-.96)),Vector3.DOWN*1.6).is_empty())
  assert(across(g,rec,0.,.73).get("collider")==rec.body)
 assert(across(g,row.forge,.33,.864).get("collider")==row.forge.body)
 assert(across(g,row.forge,-.6,.14).is_empty(),"Forge blocks space beneath the bellows")
 var table=row.table
 var top=ray(g,table.node.to_global(Vector3(0,2.,0)),Vector3.DOWN*3.)
 assert(top and absf(top.position.y-table.pos.y-.78)<.002)
 var camera=g.cam.global_transform
 for id in g.inventory.BULK:
  var rack=row[id]
  var point=rack.node.to_global(Vector3(0,.52,0))
  g.cam.look_at_from_position(point+rack.node.global_basis.z*2.,point)
  assert(b.Storage.aimed(g)==rack)
  rack.stock[0]=[g.inventory.BULK[id],50]
  b.Storage.update_fill(w,rack)
  await g.get_tree().physics_frame
  var x={"log_rack":0.,"stone_pile":-.47,"outpost_rack":-.668,"outpost_bin":-.556}[id]
  var z=-.357 if id=="outpost_bin" else -.28
  var stored=ray(g,rack.node.to_global(Vector3(x,2.,z)),Vector3.DOWN*2.)
  assert(stored and stored.position.y-rack.pos.y>.3 and stored.collider.get_meta("piece")==rack)
  rack.stock[0]=null
  b.Storage.update_fill(w,rack)
  await g.get_tree().physics_frame
  var empty=ray(g,rack.node.to_global(Vector3(x,2.,z)),Vector3.DOWN*2.)
  assert(empty and empty.position.y-rack.pos.y<.23)
  if id in ["log_rack","outpost_rack","stone_pile"]:
   var capacity=g.inventory.bulk_capacity(id)
   var full={"log_rack":20,"outpost_rack":30,"stone_pile":32}[id]
   for level in [1,2,1,0]:
    rack.stock.fill(null)
    assert(g.inventory.insert(rack.stock,g.inventory.BULK[id],capacity*level/2)==0)
    b.Storage.update_fill(w,rack)
    await g.get_tree().physics_frame
    var pile=rack.node.get_node_or_null("Contents")
    assert(rack.shown_count==full*level/2)
    if level==0:
     assert(not pile)
     continue
    var collider=pile.get_child(-1)
    assert(collider.get_child(0).shape.get_faces()==b.SurfaceCollision.from_model(pile).get_faces())
    var gap_y={"log_rack":.84,"outpost_rack":1.14,"stone_pile":.64}[id]
    var gap=ray(g,rack.node.to_global(Vector3(0,gap_y,0)),rack.node.global_basis.z*.32)
    if level==1: assert(gap.is_empty())
    var hit=ray(g,rack.node.to_global(Vector3(0,2.,0)),Vector3.DOWN*2.)
    assert(hit and hit.collider==collider)
    if id=="stone_pile":
     assert((hit.position.y-rack.pos.y>gap_y)==(level==2))
     assert(pile.get_child(0).get_aabb().size.x<=b.Storage.SIZES[id].x)
 g.cam.global_transform=camera
 if row.has("outpost_wall"): await verify_outpost_frame(g)
 if row.has("outpost_roof"): await verify_outpost_roof(g)
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 await verify_pens(g)
 await verify_foundations(g)
 await verify_border(g)
 await verify_steps(g)
 await verify_pads(g)
 await verify_log_walls(g)
 await verify_loft(g)
 await verify_frontier(g)
 await verify_headers(g)
 print("PASS wreck, pod, spires, tree forms, ",row.size()," build pieces, roof valleys, storage contents and interaction")
