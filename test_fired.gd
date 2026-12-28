extends RefCounted
# The Glass Flats brick set in the game: Eve's first home built piece by piece, then its piers, roof edges,
# solid shapes and gaps, shelter, the brick stack, costs, and a save and reload.

static func ray(g,from,to):
 var b=g.builder
 var hit=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(b.to_global(from),b.to_global(to),2))
 return not hit.is_empty()

static func joints(b,kind=-1):
 var n=0
 for rec in b.pieces:
  for key in ["JointL","JointR"]:
   var node=rec.node.get_node_or_null(key)
   if node and node.has_meta("pier") and (kind<0 or node.get_meta("pier")==kind): n+=1
 return n

static func house(b,o):
 var top=o+Vector3.UP*2.5
 var made={}
 for x in [-2.,0.,2.]:
  b.place_piece("fired_wall",o+Vector3(x,0,-3),PI)
  b.place_piece("fired_arch",o+Vector3(x,0,3),0.)
 b.place_piece("fired_window",o+Vector3(-2,0,1),0.)
 made.door=b.place_piece("fired_doorway",o+Vector3(0,0,1),0.)
 b.place_piece("fired_window",o+Vector3(2,0,1),0.)
 for z in [-2.,0.]:
  b.place_piece("fired_wall",o+Vector3(3,0,z),PI*.5)
  b.place_piece("fired_wall",o+Vector3(-3,0,z),-PI*.5)
 for x in [-3.,3.]: b.place_piece("fired_arch",o+Vector3(x,0,2),PI*.5 if x>0. else -PI*.5)
 made.roofs=[]
 made.ridges=[]
 for z in [-2.,0.,2.]:
  for x in [-2.,2.]: made.roofs.append(b.place_piece("fired_roof",top+Vector3(x,0,z),PI*.5 if x>0. else -PI*.5))
  made.ridges.append(b.place_piece("fired_roof_ridge",top+Vector3(0,1.25,z),PI*.5))
 b.place_piece("fired_slope_r",top+Vector3(-2,0,3),0.)
 b.place_piece("fired_half_up",top+Vector3(0,0,3),0.)
 b.place_piece("fired_slope_l",top+Vector3(2,0,3),0.)
 b.place_piece("fired_gable_fan",top+Vector3(0,1.25,3),0.)
 b.place_piece("fired_slope_l",top+Vector3(-2,0,-3),PI)
 b.place_piece("fired_half_up",top+Vector3(0,0,-3),PI)
 b.place_piece("fired_slope_r",top+Vector3(2,0,-3),PI)
 b.place_piece("fired_gable",top+Vector3(0,1.25,-3),PI)
 return made

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var b=g.builder
 var f=b.fired
 var Core=preload("res://settlement.gd")
 var Inventory=preload("res://inventory.gd")
 var before=b.serialize()
 var was={"pos":g.pos,"yaw":g.yaw,"pitch":g.pitch,"mode":g.mode,"building":g.building,"selected":b.selected,"turn":b.free_rot,"bag":g.bag.duplicate(),"slots":g.inventory.slots.duplicate(true),"cam":g.cam.global_transform}
 b.clear_all()
 g.inventory.slots.fill(null)
 g.inventory.publish()
 await g.get_tree().physics_frame
 # Every piece has a model, a stored shape and somewhere to snap
 for id in f.FILE:
  assert(b.piece_def(id).id==id,id+" is not in the catalog")
  var one=b.place_piece(id,Vector3(40,30,40),0.)
  assert(one.body.get_child_count()>0 and one.node.get_node("Fired").mesh!=null,id)
  assert(b.remove_piece(one)!=null and not b.pieces.has(one))
 assert(b.pieces.is_empty())
 var o=Vector3(roundf(g.pos.x)+12.,g.pos.y+20.,roundf(g.pos.z))
 var made=house(b,o)
 var count=b.pieces.size()
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 # One pier where pieces meet: fourteen joints, six of them under an arch and so in iron shoes
 assert(joints(b)==14,"piers: %d"%joints(b))
 assert(joints(b,2)==6 and joints(b,1)==8)
 # Take a wall away and its neighbours keep the piers it held
 var back=b.pieces.filter(func(r): return r.id=="fired_wall" and r.pos.distance_to(o+Vector3(0,0,-3))<.01)[0]
 assert(b.remove_piece(back)!=null and joints(b)==14)
 b.place_piece("fired_wall",o+Vector3(0,0,-3),PI)
 assert(joints(b)==14 and b.pieces.size()==count)
 # An eave shows where no roof carries on below, a capped top edge where none carries on above
 for rec in made.roofs:
  assert(rec.node.get_node("Eave").visible and not rec.body.get_node("Eave").disabled)
  assert(not rec.node.get_node("Top").visible and rec.body.get_node("Top").disabled)
 for rec in made.ridges: assert(not rec.node.get_node("EaveA").visible and not rec.node.get_node("EaveB").visible)
 var mid=made.ridges[1]
 var at=mid.pos
 assert(b.remove_piece(mid)!=null)
 assert(made.roofs[2].node.get_node("Top").visible and made.roofs[3].node.get_node("Top").visible and not made.roofs[0].node.get_node("Top").visible)
 made.ridges[1]=b.place_piece("fired_roof_ridge",at,PI*.5)
 assert(not made.roofs[2].node.get_node("Top").visible)
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 # Solid where it looks solid, open where it looks open
 assert(ray(g,o+Vector3(0,1.,2.5),o+Vector3(0,1.,-.5))==false,"the doorway is blocked")
 assert(ray(g,o+Vector3(2,1.5,2.5),o+Vector3(2,1.5,.5)),"the window lets a shot through")
 assert(ray(g,o+Vector3(0,1.,4.),o+Vector3(0,1.,2.))==false,"the porch arch is blocked")
 assert(ray(g,o+Vector3(1,1.,4.),o+Vector3(1,1.,2.)),"the porch pier is not solid")
 assert(ray(g,o+Vector3(0,1.2,-4.),o+Vector3(0,1.2,-2.)),"the back wall is not solid")
 assert(ray(g,o+Vector3(2,8,0),o+Vector3(2,2.6,0)) and ray(g,o+Vector3(0,8,0),o+Vector3(0,3.8,0)),"the roof is not solid")
 assert(ray(g,o+Vector3(-2.5,2.,-2.5),o+Vector3(2.5,2.,.5))==false,"something hangs in the room")
 assert(ray(g,o+Vector3(0,3.2,-2.5),o+Vector3(0,3.2,2.5))==false,"something hangs under the ridge")
 assert(ray(g,o+Vector3(3.15,3.4,0),o+Vector3(3.15,2.3,0)),"no eave over the side wall")
 assert(ray(g,o+Vector3(3.6,3.4,0),o+Vector3(3.6,2.3,0))==false,"the eave reaches too far")
 # A roofed brick room is a house; an arcade alone is not
 assert(Core.covered(b,o+Vector3(0,0,-1)))
 assert(Core.encloses(b,made.door)=="wall" and Core.encloses(b,made.roofs[0])=="roof" and Core.encloses(b,made.ridges[0])=="roof")
 assert(Core.encloses(b,b.pieces.filter(func(r): return r.id=="fired_arch")[0])=="")
 # What it costs: nothing is affordable empty-handed, and the right materials pay for it
 var wall=b.piece_def("fired_wall")
 var roof=b.piece_def("fired_roof")
 assert(not b.affordable(wall,g.bag) and not b.affordable(roof,g.bag))
 g.inventory.give("brick",4)
 assert(b.affordable(wall,g.bag) and not b.affordable(roof,g.bag))
 g.inventory.give("roof_tile",3)
 g.inventory.give("cinderwood",1)
 assert(b.affordable(roof,g.bag) and b.cost_text(wall.cost,wall.parts)=="4 brick")
 for id in Inventory.FIRED:
  g.inventory.give(id,1)
  assert(g.inventory.stash(id)>=1,id)
 assert(Inventory.valid_slots(g.inventory.slots,g.inventory.slots.size(),"pack"))
 # The brick stack takes clay, brick and tile and nothing else, and shows what it holds
 var stack=b.place_piece("fired_stack",o+Vector3(-6,0,0),0.)
 assert(stack.has("stock") and stack.stock.size()==36)
 for id in ["clay","brick","roof_tile"]: assert(g.inventory.accepts("fired_stack",id) and not g.inventory.accepts("chest",id))
 for id in ["timber","stone","iron","stormglass_pane","haunch"]: assert(not g.inventory.accepts("fired_stack",id),id)
 assert(g.inventory.accepts("chest","iron") and g.inventory.accepts("chest","stormglass_pane"))
 assert(not stack.node.get_node("LoadBrick").visible and stack.body.get_node("LoadBrick").disabled)
 stack.stock[0]=["brick",50]
 b.Storage.update_fill(g.world,stack)
 assert(stack.node.get_node("LoadBrick").visible and not stack.body.get_node("LoadBrick").disabled and not stack.node.get_node("LoadTile").visible)
 assert(Inventory.valid_slots(stack.stock,36,"fired_stack") and not Inventory.valid_slots([["timber",5]]+Inventory.empty(35),36,"fired_stack"))
 assert(b.remove_piece(stack)==null,"a stack with bricks in it came apart")
 # Save and load: the same pieces, piers, roof edges and stock
 var saved=b.serialize()
 b.deserialize(saved)
 assert(b.pieces.size()==count+1 and joints(b)==14 and joints(b,2)==6)
 for rec in b.pieces:
  if rec.id=="fired_roof": assert(rec.node.get_node("Eave").visible and not rec.node.get_node("Top").visible)
  if rec.id=="fired_roof_ridge": assert(not rec.node.get_node("EaveA").visible)
  if rec.id=="fired_stack": assert(rec.stock[0]==["brick",50] and rec.node.get_node("LoadBrick").visible)
 var total=b.pieces.size()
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
 print("PASS brick set: ",f.FILE.size()," pieces, a house of ",total-1,", 14 piers, roof edges, shapes and gaps, shelter, costs, the stack, save and reload")

# Pictures from the game itself: the same house on stone foundations by the wreck, in the game's own light
static func render(g):
 g.begin()
 g.hud.hide()
 g.combat.view.hide()
 g.world.apply_lighting(3,false)
 var b=g.builder
 # The nearest patch with no tree or rock within eleven metres, so nothing stands in the way of the pictures
 var c=Vector3(roundf(g.pos.x)+16.,0,roundf(g.pos.z)+8.)
 var found=false
 for ring in range(14,90,4):
  for k in 20:
   var q=Vector3(roundf(g.pos.x+cos(k*TAU/20.)*ring),0,roundf(g.pos.z+sin(k*TAU/20.)*ring))
   if g.world.clear_for_build(q,11.) and absf(g.world.ground(q.x+3.,q.z).y-g.world.ground(q.x-3.,q.z).y)<.5:
    c=q
    found=true
    break
  if found: break
 print("BRICK HOME AT ",c," clear ",found)
 var o=Vector3(c.x,g.world.ground(c.x,c.z).y+.5,c.z)
 for x in [-2.,0.,2.]:
  for z in [-2.,0.,2.]: b.place_piece("foundation",o+Vector3(x,0,z),0.)
 house(b,o)
 b.place_piece("fired_chimney",o+Vector3(2.2,3.3,-2),0.)
 var beside=g.world.ground(o.x-5.6,o.z+2.4)
 var stack=b.place_piece("fired_stack",beside,.5)
 stack.stock[0]=["brick",50]
 stack.stock[1]=["roof_tile",50]
 stack.stock[2]=["clay",50]
 b.Storage.update_fill(g.world,stack)
 g.set_player_pos(g.world.ground(o.x-8.,o.z+10.))
 g.elapsed=290.
 g.day=g.Clock.sunlight(g.elapsed)
 for j in 12:
  g.world.set_day(g.day)
  g.weather.tick(.033)
  await g.get_tree().process_frame
 for view in [["Game - home",Vector3(-8.4,2.1,10.2),Vector3(0,1.9,.6),52.],["Game - front",Vector3(.6,1.7,12.5),Vector3(0,2.2,3.),46.],
  ["Game - porch",Vector3(-2.75,1.62,2.05),Vector3(2.5,1.55,2.3),75.],["Game - inside",Vector3(2.3,1.55,-2.3),Vector3(-1.2,2.1,1.),80.],
  ["Game - roof",Vector3(8.,8.5,-9.),Vector3(0,2.6,0),52.]]:
  g.cam.global_position=b.to_global(o+view[1])
  g.cam.look_at(b.to_global(o+view[2]))
  g.cam.fov=view[3]
  for j in 4: await g.get_tree().process_frame
  await g.shot(view[0])

