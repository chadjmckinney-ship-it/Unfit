extends RefCounted

static func cabin(b,p,title):
 var c=b.place_piece("core",p+Vector3.BACK*5.,0.)
 c.title=title
 var bed=b.place_piece("outpost_bed" if title=="East Ridge" else "bed",p,0.)
 var heat=b.place_piece("heater",p+Vector3(1.5,0,1.4),0.)
 var bench=b.place_piece("workbench",p+Vector3(-4,0,0),0.)
 for x in [-1,1]:
  for z in [-1,1]:
   b.place_piece("floor" if title=="East Ridge" else "roof",p+Vector3(x,2.5,z),0.)
   b.place_piece("wall",p+Vector3(2*x,0,z),PI*.5)
   b.place_piece("doorway" if x==1 and z==1 else "wall",p+Vector3(x,0,2*z),0.)
 return [c,bed,heat,bench]

static func click(menu,title):
 for child in menu.pane.get_children():
  if child is Button and child.text==title and not child.disabled:
   child.pressed.emit()
   return
 assert(false,"Missing button "+title)

static func check_clearance(g,recipe):
 # Use an isolated deck above a buildable patch. Rotate the bed to prove
 # the additional space follows the foot, including in the placement ghost.
 var b=g.builder
 var p=Vector3(0,74.,0)
 for x in range(5,35):
  var spot=Vector3(x,74.,7.)
  if g.world.build_limit(Vector2(x,7.))=="" and g.world.clear_for_build(spot,.65):
   p=spot
   break
 assert(p.x>0.)
 var angle=PI*.5
 var forward=Vector3.BACK.rotated(Vector3.UP,angle)
 var floor_piece=b.place_piece("floor",p,0.)
 var supply=g.inventory.stock()
 var eye=p+Vector3.BACK*3.
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 assert(b.validate_placement(recipe,p,angle,eye,supply),b.preview_reason)
 assert(not b.validate_placement(recipe,p,angle,p+forward*1.72,supply))
 assert(b.preview_reason=="Too close to you")
 var chair=b.place_piece("chair",p+forward*1.55,angle)
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 assert(not b.validate_placement(recipe,p,angle,eye,supply))
 assert(b.preview_reason=="Leave space for the bed")
 b.remove_piece(chair)
 b.remove_piece(floor_piece)
 print("PASS rotated bed placement, deck, extended footboard, player and furniture clearance")

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 var b=g.builder
 b.clear_all()
 var inv=g.inventory
 var recipe=b.piece_def("outpost_bed")
 var prior=inv.slots.duplicate(true)
 inv.slots=inv.empty(inv.capacity())
 for pair in [["hide",3],["cinderwood",6],["mycelium_fiber",2]]:
  assert(inv.insert(inv.slots,pair[0],pair[1])==0)
 inv.publish()
 assert(not b.affordable(recipe,inv.stock()) and not inv.spend(recipe.cost,recipe.parts))
 assert(inv.insert(inv.slots,"mycelium_fiber",1)==0)
 inv.publish()
 await check_clearance(g,recipe)
 assert(b.affordable(recipe,inv.stock()) and inv.spend(recipe.cost,recipe.parts))
 assert(inv.used(inv.slots)==0)
 inv.slots=prior
 inv.publish()
 var r=g.rescue.residents
 var p=g.world.ground(16.,12.)
 var a=cabin(b,p,"Hearthside")
 var other=cabin(b,g.world.ground(180.,20.),"East Ridge")
 var rack=b.place_piece("log_rack",p+Vector3.RIGHT*5.,0.)
 var chest=b.place_piece("chest",p+Vector3.RIGHT*7.,0.)
 b.place_piece("bed",p+Vector3.LEFT*14.,0.)
 inv.insert(rack.stock,"timber",60)
 g.rescue.restore(null)
 assert(r.assign(a[0],a[1])!="")
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 assert(not r.bed)
 var menu=preload("res://flight_menu.gd").new()
 g.menu=menu
 g.add_child(menu)
 menu.setup(g,true)
 g.set_player_pos(a[0].pos+Vector3.BACK*1.7)
 g.yaw=0.
 g.pitch=-.31
 g.update_camera()
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 g.interact()
 assert(g.mode=="core",g.prompt)
 assert(a[0].active and r.room(a[0],a[1]).score==4)
 click(menu,"Housing")
 click(menu,"Assign Issa")
 assert(r.at_home(a[0]) and g.rescue.issa.position.distance_to(p)<1.65,menu.notice.text)
 await g.shot("Housing")
 click(menu,"Residents")
 click(menu,"Engineer")
 assert(r.engineer)
 await g.shot("Residents")
 click(menu,"Production")
 click(menu,"+ 12")
 click(menu,"+ 12")
 assert(r.target==24)
 await g.shot("Production")
 click(menu,"Overview")
 await g.shot("Overview")
 click(menu,"Relocation")
 await g.shot("Relocation")
 click(menu,"Close")
 assert(g.mode=="play")
 g.set_player_pos(g.rescue.home+Vector3.BACK*1.4)
 g.yaw=0.
 g.pitch=-.21
 g.update_camera()
 assert(g.rescue.interaction().contains("Talk to Issa"))
 var pack=inv.slots.duplicate(true)
 g.set_player_pos(other[0].pos)
 r.tick(60.)
 assert(inv.total(chest.stock,"wooden_arrow")==12 and inv.total(rack.stock,"timber")==50 and inv.slots==pack)
 r.tick(62.)
 r.tick(60.)
 assert(inv.total(chest.stock,"wooden_arrow")==24 and inv.total(rack.stock,"timber")==40)
 chest.stock.fill(["hide",20])
 assert(r.batch(true).contains("room") and inv.total(rack.stock,"timber")==40)
 chest.stock.fill(null)
 r.product="arrow"
 # Alloy arrows are Capwood work, whichever bench in reach is the better one
 assert(a[3].level==1 and r.batch(true)=="Alloy Arrows need a Capwood bench within 12 m.",r.batch())
 b.set_bench(a[3],2)
 var spare=b.place_piece("workbench",p+Vector3(-2.4,0,-3.4),0.)
 assert(b.nearest_piece(a[1].pos,"workbench")!=null and b.best_bench(a[1].pos,r.WALK)==a[3])
 b.remove_piece(spare)
 assert(r.batch(true).contains("Store") and inv.total(rack.stock,"timber")==40)
 inv.insert(rack.stock,"cinderwood",12)
 inv.insert(chest.stock,"mycelium_fiber",5)
 inv.insert(chest.stock,"hull_alloy",3)
 assert(r.batch(true)=="" and inv.total(chest.stock,"arrow")==12 and inv.total(rack.stock,"timber")==40 and inv.total(rack.stock,"cinderwood")==2)
 b.remove_piece(a[2])
 r.tick(60.)
 assert(r.problem!="" and inv.total(chest.stock,"arrow")==12)
 var distant=b.place_piece("heater",p+Vector3.RIGHT*8.13,0.)
 var cool=r.room(a[0],a[1])
 assert(not cool.heat and absf(cool.distance-8.13)<.001)
 b.remove_piece(distant)
 b.place_piece("heater",a[2].pos,0.)
 r.sync()
 assert(r.problem=="")
 var wall=b.nearest_piece(p,"wall")
 b.remove_piece(wall)
 r.sync()
 assert(r.problem.contains("walls") and a[0].active)
 b.place_piece("wall",wall.pos,wall.rot_y)
 r.sync()
 assert(r.problem=="")
 a[0].title="New name"
 r.tick(14.)
 assert(g.save_game())
 g.menu=null
 menu.free()
 assert(g.load_game())
 b=g.builder
 r=g.rescue.residents
 assert(r.core.title=="New name" and r.engineer and r.product=="arrow" and r.target==24 and r.progress==14.)
 assert(g.rescue.home==g.rescue.issa.position and r.bed==b.beds[0])
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 # A pre-resize save could leave her standing just beyond the old footboard.
 var earlier=g.rescue.serialize()
 var previous=r.bed.pos+Vector3.BACK.rotated(Vector3.UP,r.bed.rot_y)*1.48
 earlier.home=[previous.x,previous.y,previous.z]
 g.rescue.restore(earlier)
 assert(r.refit_on_load)
 r.tick(0.)
 assert(not r.refit_on_load and g.rescue.home.distance_to(previous)>.5)
 assert(r.engineer and r.target==24 and r.bed==b.beds[0])
 var old=r.bed
 assert(old.id=="bed" and b.beds[1].id=="outpost_bed")
 for it in [old,b.beds[1]]:
  g.set_player_pos(it.pos+Vector3.BACK*2.15)
  g.yaw=0.
  g.update_camera()
  assert(g.near_fixture()=="bed" and g.can_rest())
  var model=it.node.get_child(0)
  var bounds=model.transform*model.mesh.get_aabb()
  assert(absf(bounds.size.x-1.15)<.001 and absf(bounds.size.z-2.54)<.001)
  assert(absf(bounds.position.z+.93)<.001 and absf(bounds.end.z-1.61)<.001)
  assert(it.body.get_child(0).shape==b.fitted_shapes[it.id])
  g.elapsed=floor(g.elapsed/g.Clock.DAY)*g.Clock.DAY+g.Clock.SUNSET+1.
  var before=g.elapsed
  g.rest()
  assert(g.elapsed>before and fmod(g.elapsed,g.Clock.DAY)==0.)
 print("PASS Frontier and Outpost beds, mixed cost, placement size, fitted collision, both sleep prompts and dawn")
 assert(b.refund_parts(b.beds[1])=={"cinderwood":6,"mycelium_fiber":3})
 assert(r.assign(b.cores[1],b.beds[2])!="")
 assert(r.bed==old)
 assert(r.assign(b.cores[1],b.beds[1])=="")
 assert(not r.engineer and r.target==0 and g.rescue.issa.position.distance_to(b.beds[1].pos)<1.65)
 assert(b.remove_piece(b.beds[1])==[0,0,0,0,0,3])
 var after=g.rescue.serialize()
 assert(after.home==[-7.,0.,-3.] and after.residency.is_empty())
 r.tick(.1)
 assert(not r.bed and g.rescue.issa.position==Vector3(-7.,0.,-3.) and g.world.rescued)
 assert(r.assign(b.cores[0],old)=="")
 b.remove_piece(b.cores[0])
 r.sync()
 assert(not r.bed and r.serialize().is_empty())
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Core UI, housing, duty, remote production, blocked output, heat, walls, relocation, removal and slot reload")
