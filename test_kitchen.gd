extends RefCounted
# The Outpost kitchen: shapes you can walk under and between, setting against walls, warmth, cooking and pressing.

static func through(g,rec,x,y,from=2.2,reach=2.2): # a ray from the front, straight back
 var q=PhysicsRayQueryParameters3D.create(rec.node.to_global(Vector3(x,y,from)),rec.node.to_global(Vector3(x,y,from-reach)),2)
 var hit=g.get_world_3d().direct_space_state.intersect_ray(q)
 return rec.node.to_local(hit.position).z if hit else null

static func down(g,rec,x,z,from=3.):
 var q=PhysicsRayQueryParameters3D.create(rec.node.to_global(Vector3(x,from,z)),rec.node.to_global(Vector3(x,-.02,z)),2)
 var hit=g.get_world_3d().direct_space_state.intersect_ray(q)
 return rec.node.to_local(hit.position).y if hit else null

static func near(v,want,slack): return v!=null and absf(v-want)<slack

static func aim(g,id,eye,look,free=false):
 var b=g.builder
 b.selected=b.PIECES.find(b.piece_def(id))
 g.cam.global_position=b.to_global(eye)
 g.cam.look_at(b.to_global(look))
 var bag=[99,99,99,99,99,99]
 return b.update_preview(g.cam,eye-Vector3.UP*1.6,bag,free)

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var b=g.builder
 var k=b.kitchen
 var before=b.serialize()
 var was={"pos":g.pos,"yaw":g.yaw,"pitch":g.pitch,"mode":g.mode,"building":g.building,"selected":b.selected,"turn":b.free_rot,"bag":g.bag.duplicate(),"slots":g.inventory.slots.duplicate(true),"cam":g.cam.global_transform}
 b.clear_all()
 g.inventory.slots.fill(null)
 g.inventory.publish()
 for mat in ["cinderwood","blackstone"]: g.inventory.give(mat,12)
 await g.get_tree().physics_frame
 # ---- solid where you see it, open where you don't, whichever way it faces
 var p=g.world.ground(0.,30.)+Vector3.UP*40.
 var row={}
 var i=0
 for id in k.ROOM:
  row[id]=b.place_piece(id,p+Vector3(i*4.,0,0),.34+i*1.3)
  assert(row[id].node.find_children("*","MeshInstance3D",true,false).size()>=1)
  i+=1
 await g.get_tree().physics_frame
 var h=row.outpost_hearth
 assert(near(through(g,h,.60,.35),.855,.03) and near(through(g,h,.45,.70),.55,.03) and near(through(g,h,0.,1.2),.71,.02),"Hearth front")
 assert(near(through(g,h,0.,2.3),.315,.02) and through(g,h,-.13,.70)<.45,"Hearth flue or firebox")
 for q in [[.66,.75],[-.66,.75],[.50,1.9],[-.45,2.3],[0.,2.56]]: assert(through(g,h,q[0],q[1])==null,"Hearth blocks open air at %s"%[q])
 var s=row.outpost_range
 assert(near(through(g,s,.40,.60),.665,.03) and near(through(g,s,.42,1.6),.2,.02) and near(down(g,s,0.,.62),.858,.012),"Range front, pipe or top")
 for q in [[0.,.10],[.25,.08],[-.3,1.4],[.2,1.8]]: assert(through(g,s,q[0],q[1])==null,"Range blocks open air at %s"%[q])
 var j=row.juice_press
 assert(near(through(g,j,0.,.64),.205,.03) and near(down(g,j,.149,0.),1.33,.02),"Press tub or wheel")
 for q in [[.2,.30],[-.2,.30],[.13,1.0],[-.13,1.0],[.36,1.0]]: assert(through(g,j,q[0],q[1],2.2,4.4)==null,"Press blocks open air at %s"%[q])
 var c=row.prep_counter
 assert(near(through(g,c,0.,.88),.75,.01) and near(down(g,c,.6,.6),.92,.006) and near(through(g,c,.695,.45),.705,.012),"Counter top or legs")
 for q in [[.55,.55],[-.60,.55],[0.,.08],[.25,.70]]: assert(through(g,c,q[0],q[1])==null,"Counter blocks open air at %s"%[q])
 var r=row.kitchen_rack
 assert(near(down(g,r,.55,.13),1.797,.006) and near(through(g,r,-.42,1.72),.044,.03),"Rack shelf or board")
 for q in [[0.,.8],[-.02,1.35],[.35,1.22],[.6,1.35],[.6,1.95]]: assert(through(g,r,q[0],q[1])==null,"Rack blocks open air at %s"%[q])
 # Its own fire is baked in, and the lamps light everything else
 for rec in [h,s]:
  assert(rec.node.get_node("Kitchen").layers==k.OWN and rec.node.get_node("Glow").light_cull_mask&k.OWN==0 and rec.node.get_node("Glow").light_cull_mask&1)
 # ---- warmth: the hearth and range count as heaters, the rest don't
 for id in row:
  var warm=id in ["outpost_hearth","outpost_range"]
  assert((b.nearest_heat(row[id].pos,1.)==row[id])==warm and b.has_heater_near(row[id].pos,1.)==warm and (g.creatures.heater_near(row[id].pos,1.)!=null)==warm,id)
 # ---- the bed keeps clear of the fire
 assert(k.gap(h,h.pos)==0. and near(k.gap(h,h.node.position+h.node.basis*Vector3(0,0,1.87)),1.,.001) and k.gap(h,h.pos+Vector3.UP*2.5)==INF)
 # ---- taken down, nothing is left behind
 for id in row:
  var node=row[id].node
  assert(b.remove_piece(row[id])==b.piece_def(id).cost)
  await g.get_tree().process_frame
  assert(not is_instance_valid(node))
 assert(b.pieces.is_empty() and b.nearest_heat(p)==null)
 # ---- aimed at a wall they set themselves against it, on whichever side you stand
 p=null
 for n in 900:
  var at=Vector2(6.+n*.55,0).rotated(n*2.4)
  if range(-1,7).all(func(x): return [-2.,0.,2.].all(func(z): return g.world.clear_for_build(Vector3(at.x+x*2.,0,at.y+z),1.1))) and g.world.build_limit(at)=="" and g.world.build_limit(at+Vector2(12.,0))=="":
   p=g.world.ground(at.x,at.y)+Vector3.UP*4.
   break
 assert(p!=null,"No clear ground for the kitchen")
 for x in 6:
  for z in [-1,0,1]: b.place_piece("foundation",p+Vector3(x*2.,0,z*2.),0.)
 var walls=["outpost_wall","wall","plank_wall","outpost_window","outpost_half_wall","outpost_wall"]
 for x in 6: b.place_piece(walls[x],p+Vector3(x*2.,0,-1.),0. if x!=1 else PI)
 await g.get_tree().physics_frame
 for x in 6:
  for id in k.ROOM:
   for side in [1.,-1.]:
    var at=p+Vector3(x*2.,0,-1.)
    b.free_rot=0. if side>0. else PI
    var ok=aim(g,id,at+Vector3(.3,1.6,side*2.2),at+Vector3(.15,.9,0))
    var solid=walls[x] in b.WALL_FACE
    var stands=id=="juice_press" or (id!="prep_counter" and not solid)
    assert(b.preview_snapped!=stands,"%s against %s"%[id,walls[x]])
    if stands:
     assert(ok==(id!="kitchen_rack"),"%s in front of %s: %s"%[id,walls[x],b.preview_reason])
     if id=="kitchen_rack": assert(b.preview_reason=="Aim at a solid wall")
     else: assert(absf(b.preview_pos.y-p.y)<.03,"%s floats %.2f"%[id,b.preview_pos.y-p.y])
     continue
    assert(ok,"%s on %s: %s"%[id,walls[x],b.preview_reason])
    var out=(b.preview_pos-at)*Vector3(1,0,side)
    var face=b.WALL_FACE.get(walls[x],b.WALL_SILL.get(walls[x]))
    assert(out.distance_to(Vector3(0,0,face))<.001 and Basis(Vector3.UP,b.preview_rot).z.dot(Vector3(0,0,side))>.999)
 b.free_rot=0.
 # The bench takes up its bay, the rack hangs over it, and the next bay is free
 var bay=p+Vector3(0,0,-1.)
 assert(aim(g,"prep_counter",bay+Vector3(0,1.6,2.4),bay+Vector3(0,1.2,0)))
 b.place_piece("prep_counter",b.preview_pos,b.preview_rot)
 await g.get_tree().physics_frame
 assert(aim(g,"kitchen_rack",bay+Vector3(0,1.6,2.4),bay+Vector3(0,1.7,0)),b.preview_reason)
 b.place_piece("kitchen_rack",b.preview_pos,b.preview_rot)
 await g.get_tree().physics_frame
 assert(not aim(g,"outpost_range",bay+Vector3(0,1.6,2.4),bay+Vector3(.75,1.3,0)) and b.preview_reason=="Leave space for the range",b.preview_reason)
 var next=bay+Vector3(2.,0,0)
 assert(aim(g,"outpost_range",next+Vector3(0,1.6,2.4),next+Vector3(0,1.2,0)),b.preview_reason)
 var range_at=b.place_piece("outpost_range",b.preview_pos,b.preview_rot)
 var hearth_wall=bay+Vector3(4.,0,0)
 assert(not aim(g,"outpost_hearth",hearth_wall+Vector3(0,1.6,.9),hearth_wall+Vector3(0,1.2,0)) and b.preview_reason=="Too close to you",b.preview_reason)
 # A floor overhead doesn't stop the flue going up through it
 b.place_piece("floor",p+Vector3(4.,2.5,0),0.)
 await g.get_tree().physics_frame
 assert(aim(g,"outpost_hearth",hearth_wall+Vector3(0,1.6,2.4),hearth_wall+Vector3(0,1.2,0)),b.preview_reason)
 b.place_piece("outpost_hearth",b.preview_pos,b.preview_rot)
 assert(aim(g,"juice_press",p+Vector3(8.,1.6,2.2),p+Vector3(8.,0,.6),true),b.preview_reason)
 var press=b.place_piece("juice_press",b.preview_pos,b.preview_rot)
 await g.get_tree().physics_frame
 # ---- E at the range cooks, E at the hearth does nothing, E at the press makes juice
 g.mode="play"
 g.building=false
 b.set_ghost_visible(false)
 var stand=func(rec,off):
  var to=rec.pos+Basis(Vector3.UP,rec.rot_y)*off
  g.set_player_pos(to)
  var way=(rec.pos-to).normalized()
  g.yaw=atan2(-way.x,-way.z)
  g.pitch=0.
  g.update_camera()
  g.find_target()
 stand.call(range_at,Vector3(0,0,1.9))
 assert(g.near_fixture()=="outpost_range" and g.prompt.begins_with("E    Cook"),g.prompt)
 g.interact()
 assert(g.mode=="cook")
 g.resume_play()
 stand.call(press,Vector3(0,0,1.4))
 assert(g.near_fixture()=="juice_press" and g.prompt.begins_with("E    Press juice    /    2 Capfruit"),g.prompt)
 var food=g.food.pantry
 g.inventory.slots.fill(null)
 g.inventory.publish()
 g.inventory.give("capfruit",3)
 g.interact()
 assert(food.capfruit==1 and food.juice==1 and press.node.get_node("Screw").has_meta("turning"),"Press: %s fruit, %s juice"%[food.capfruit,food.juice])
 g.interact()
 assert(food.capfruit==1 and food.juice==1,"Pressed with one fruit")
 # No room for the juice keeps the fruit
 g.inventory.slots.fill(null)
 for n in g.inventory.slots.size(): g.inventory.slots[n]=["stone",1]
 g.inventory.slots[0]=["capfruit",5]
 g.inventory.publish()
 g.interact()
 assert(food.capfruit==5 and food.juice==0,"A full pack lost its fruit")
 # ---- saved and loaded in place
 var kept=b.pieces.filter(func(o): return o.id in k.ROOM).map(func(o): return [o.id,o.pos,o.rot_y])
 assert(kept.size()==5)
 b.deserialize(JSON.parse_string(JSON.stringify(b.serialize())))
 var back=b.pieces.filter(func(o): return o.id in k.ROOM)
 assert(back.size()==5)
 for n in 5: assert(back[n].id==kept[n][0] and back[n].pos.distance_to(kept[n][1])<.01 and absf(wrapf(back[n].rot_y-kept[n][2],-PI,PI))<.01)
 b.deserialize(before)
 b.selected=was.selected
 b.free_rot=was.turn
 g.bag.assign(was.bag)
 g.inventory.slots.assign(was.slots)
 g.inventory.publish()
 g.yaw=was.yaw
 g.pitch=was.pitch
 g.building=was.building
 g.mode=was.mode
 g.set_player_pos(was.pos)
 g.update_camera()
 g.cam.global_transform=was.cam
 g.find_target()
 await g.get_tree().physics_frame
 print("PASS kitchen: shapes and gaps, wall setting both sides, warmth, cooking, juice, save and removal")
