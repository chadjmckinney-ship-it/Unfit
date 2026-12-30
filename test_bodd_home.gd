extends RefCounted

const Homes=preload("res://test_residency.gd")
const Cook=preload("res://bodd_rescue.gd")

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 var radio=g.trip.radio
 var r=g.rescue.cook
 var den=radio.layout().dens[1].p
 var camp=radio.layout().pods[1].p
 var spot=camp+Cook.Bodd.OFFSET
 var idx=g.RECIPES.find_custom(func(d): return d.id=="respirator")
 var recipe=g.RECIPES[idx]
 g.set_player_pos(g.world.ground(spot.x,spot.y+1.7))
 assert(radio.interact() and not r.depart())
 assert(radio.contacted.has(1) and r.stage==Cook.WAITING and not r.rescued())
 g.set_player_pos(g.world.ground(den.x,den.y-6.))
 assert(radio.interact() and radio.found.has(1) and not r.collect())
 var inv=g.inventory
 inv.slots=inv.empty(inv.capacity())
 inv.insert(inv.slots,"hull_alloy",4)
 inv.insert(inv.slots,"mycelium_fiber",9)
 for i in range(2,inv.slots.size()): inv.slots[i]=["stone",50]
 inv.publish()
 assert(not g.can_craft(recipe) and not g.craft_recipe(idx))
 g.weather.veil.tick(g,.04)
 var mother=g.weather.veil.actor
 if is_instance_valid(mother):
  mother.shut=1.
  mother.awake=0.
  r.tick(.03)
  assert(r.stage==Cook.WAITING)
  mother.shut=0.
  mother.awake=1.
  mother.spent=1.
  r.tick(.03)
  assert(r.stage==Cook.FILTER)
  print("PASS Old Mother Cap animated surrender")
 else: assert(r.mother_defeated())
 assert(not r.mother_defeated())
 assert(g.load_game())
 r=g.rescue.cook
 radio=g.trip.radio
 assert(r.stage==Cook.FILTER)
 g.set_player_pos(g.world.ground(den.x,den.y-11.))
 assert(not r.collect())
 g.set_player_pos(g.world.ground(den.x,den.y-6.))
 assert(radio.prompt().contains("filter organ") and radio.interact())
 assert(r.carried()=="filter_organ" and not r.collect() and not r.mother_defeated())
 assert(g.load_game())
 r=g.rescue.cook
 inv=g.inventory
 assert(inv.stash("filter_organ")==1 and not inv.accepts("chest","filter_organ"))
 inv.subtract(inv.slots,"mycelium_fiber",2)
 inv.publish()
 assert(not g.craft_recipe(idx) and r.stage==Cook.ORGAN and inv.stash("hull_alloy")==4)
 inv.insert(inv.slots,"mycelium_fiber",2)
 inv.publish()
 g.set_player_pos(g.world.ground(7.,4.))
 g.builder.place_piece("workbench",g.pos+Vector3.LEFT*2.,0.)
 g.message_time=0.
 g.open_bench()
 g.workbench.browse("Tools")
 g.workbench.select(idx)
 await g.shot("Orrun-Respirator")
 assert(g.workbench.craft() and not g.workbench.craft())
 assert(inv.stash("filter_organ")==0 and inv.has_item("respirator") and inv.used(inv.slots)==inv.capacity())
 assert(inv.stash("mycelium_fiber")==1 and inv.stash("hull_alloy")==1)
 g.resume_play()
 assert(g.load_game())
 r=g.rescue.cook
 radio=g.trip.radio
 assert(r.carried()=="respirator" and not r.depart())
 assert(r.return_bearing() in g.trip.objective()[1])
 print("PASS Bodd requires victory, range, organ and materials. Unique workbench payment with full pack and reloads")
 g.set_player_pos(g.world.ground(camp.x-1.9,camp.y+2.))
 assert(not r.depart())
 g.set_player_pos(g.world.ground(spot.x,spot.y+1.7))
 var wild=g.world.wilds
 var tile=wild.tiles[wild.cell(camp)]
 var blocker=tile.bodd_block
 assert(blocker in tile.blocks and radio.prompt().contains("respirator") and radio.interact())
 assert(not tile.has("bodd") and blocker not in tile.blocks and radio.prompt()=="")
 assert(r.stage==Cook.ESCORT and r.carried()=="" and not r.depart())
 assert(g.trip.objective()[0]=="Escort Bodd home")
 for i in 100:
  g.set_player_pos(g.world.ground(spot.x,spot.y+1.7+.055*i))
  r.tick(.025)
 assert(r.actor.position.distance_to(g.pos)<4.)
 assert(r.actor.player.current_animation in ["Walking","Running"])
 for i in 50: r.tick(.025)
 assert(r.actor.player.current_animation==r.actor.IDLE)
 if g.test_arg=="--capture":
  g.hud.visible=false
  g.combat.view.visible=false
  g.cam.position=r.actor.global_position+Vector3(.36,1.05,1.5)
  g.cam.look_at(r.actor.global_position+Vector3.UP*.84)
  await g.shot("Bodd-Escort")
  g.hud.visible=true
  g.combat.view.visible=true
 assert(g.save_game() and g.load_game())
 r=g.rescue.cook
 wild=g.world.wilds
 assert(r.stage==Cook.ESCORT and not wild.tiles[wild.cell(camp)].has("bodd"))
 var p=g.world.ground(16.,12.)
 g.trip.arrive(p,null)
 r.tick(.03)
 assert(r.actor.position.distance_to(p)<3.)
 g.set_player_pos(g.world.ground(spot.x,spot.y+1.7))
 assert(not wild.tiles[wild.cell(camp)].has("bodd") and not g.trip.radio.near())
 print("PASS Breakwater departure, animation, escort reload, Waystone arrival and camp restream without duplicate")
 g.builder.clear_all()
 var b=g.builder
 var a=Homes.cabin(b,p,"Hearthside")
 var c=a[0]
 Homes.cabin(b,g.world.ground(215.,20.),"East Ridge")
 var issa=Homes.cabin(b,g.world.ground(6.,12.),"Workshop")
 var box=b.place_piece("chest",p+Vector3.RIGHT*7.,0.)
 var cabinet=b.place_piece("cupboard",p+Vector3.RIGHT*8.,0.)
 assert(not r.assign(c,a[1]).is_empty())
 g.set_player_pos(c.pos+Vector3.BACK*1.7)
 r.tick(.01)
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 assert(g.rescue.residents.assign(c,issa[1])=="")
 assert(r.assign(c,issa[1])!="")
 var menu=preload("res://flight_menu.gd").new()
 g.menu=menu
 g.add_child(menu)
 menu.setup(g,true)
 g.open_screen("core")
 menu.manage_core(c)
 Homes.click(menu,"House Bodd")
 await g.shot("Bodd-Housing")
 Homes.click(menu,"Assign Bodd")
 assert(r.at_home(c) and is_same(r.bed,a[1]),menu.notice.text)
 assert(g.rescue.residents.assign(c,a[1])!="" and not r.set_stove(a[3]))
 var stove=b.place_piece("outpost_range",g.world.ground(19.,12.),0.)
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 Homes.click(menu,"Residents")
 for child in menu.pane.get_children():
  if child is Button and child.text.begins_with("Stove 01"):
   child.pressed.emit()
   break
 assert(r.on_duty and is_same(r.stove,stove))
 # The heater stands in the doorway of this cabin, so he goes while you look the other way
 g.elapsed=g.Clock.DAY*4.+300.
 g.yaw=PI
 g.update_camera()
 for i in 900:
  if r.at_stove: break
  g.elapsed+=1./30.
  r.about(1./30.)
 assert(r.at_stove,str(r.errands.spot))
 assert(r.actor.position.distance_to(stove.pos)<1.6)
 await g.shot("Bodd-Residents")
 Homes.click(menu,"Kitchen orders")
 Homes.click(menu,"Next")
 Homes.click(menu,"Next")
 Homes.click(menu,"Previous")
 Homes.click(menu,"Previous")
 Homes.click(menu,"+ 1")
 assert(r.product==Cook.SPECIAL and r.target==1)
 inv=g.inventory
 for id in r.needs(): inv.insert(box.stock,id,r.needs()[id])
 assert(not g.food.can_cook(r.recipe(),"outpost_range"))
 menu.core_panel.refresh()
 await g.shot("Bodd-Kitchen")
 Homes.click(menu,"Issa")
 Homes.click(menu,"Manage duty")
 Homes.click(menu,"Engineer")
 Homes.click(menu,"Production")
 Homes.click(menu,"+ 12")
 Homes.click(menu,"Bodd")
 assert(r.target==1 and g.rescue.residents.target==12)
 Homes.click(menu,"Close")
 g.menu=null
 menu.free()
 if g.test_arg=="--capture":
  g.hud.visible=false
  g.combat.view.visible=false
  g.cam.position=stove.node.global_position+Vector3(2.34,1.48,2.21)
  g.cam.look_at(stove.node.global_position+Vector3(.18,.82,.8))
  await g.shot("Bodd-Stove")
  g.hud.visible=true
  g.combat.view.visible=true
 var pack=inv.slots.duplicate(true)
 r.tick(17.)
 assert(g.save_game() and g.load_game())
 r=g.rescue.cook
 b=g.builder
 inv=g.inventory
 box=b.containers[0]
 cabinet=b.containers[1]
 assert(r.stage==Cook.HOME and r.core.title=="Hearthside" and r.bed!=g.rescue.residents.bed)
 assert(r.stove and r.on_duty and r.target==1 and r.progress==17.)
 var bill=r.needs()
 var before=box.stock.duplicate(true)
 inv.subtract(box.stock,"glowcap",1)
 assert(r.batch(true).contains("Store") and inv.total(box.stock,"lanternback_meat")==bill.lanternback_meat)
 box.stock.assign(before)
 g.set_player_pos(g.world.ground(420.,110.))
 g.elapsed=g.Clock.DAY*5.+300.
 r.tick(43.)
 r.tick(.1)
 assert(r.at_stove,str(r.errands.spot))
 assert(inv.slots==pack and inv.used(box.stock)==0 and inv.total(cabinet.stock,Cook.SPECIAL)==1)
 assert(r.batch(true).contains("target met"))
 assert(inv.transfer(cabinet,true,0)==false)
 inv.slots=inv.empty(inv.capacity())
 inv.publish()
 assert(inv.transfer(cabinet,true,0))
 assert(g.food.eat(Cook.SPECIAL)=="ok" and g.food.health_recovery()>1.1)
 assert(g.food.first_line(Cook.SPECIAL)!="" and g.food.first_line(Cook.SPECIAL)=="")
 inv.sync()
 assert(g.save_game() and g.load_game() and g.food.serving(0).id==Cook.SPECIAL)
 r=g.rescue.cook
 b=g.builder
 inv=g.inventory
 box=b.containers[0]
 cabinet=b.containers[1]
 cabinet.stock.fill(["coffee",20])
 box.stock.fill(["hide",20])
 var slot=0
 for id in bill:
  box.stock[slot]=[id,bill[id]+1]
  slot+=1
 before=box.stock.duplicate(true)
 assert(r.batch(true).contains("room") and box.stock==before)
 box.stock.fill(null)
 cabinet.stock.fill(null)
 for meal in r.products():
  r.product=meal
  for id in r.needs(): inv.insert(box.stock,id,r.needs()[id])
  assert(r.batch(true)=="" and inv.total(cabinet.stock,meal)==1,meal)
  cabinet.stock.fill(null)
 b.remove_piece(r.stove)
 r.tick(60.)
 assert(not r.stove and not r.on_duty)
 assert(r.assign(b.cores[1],b.beds[1])=="")
 assert(r.core.title=="East Ridge" and r.target==0)
 b.remove_piece(r.bed)
 r.tick(.02)
 assert(r.stage==Cook.ESCORT and not r.bed)
 assert(g.rescue.residents.engineer and g.rescue.residents.target==12)
 g.set_player_pos(g.world.ground(den.x,den.y-6.))
 g.weather.veil.tick(g,.04)
 mother=g.weather.veil.actor
 if is_instance_valid(mother):
  g.rescue.cook.restore(null)
  mother.caps=Vector3.ZERO
  mother.heart=0.
  mother.spent=0.
  mother.shut=0.
  g.rescue.cook.tick(.03)
  assert(g.rescue.cook.stage==Cook.FILTER and g.trip.radio.interact())
  assert(g.rescue.cook.stage==Cook.ORGAN)
  print("PASS Old Mother Cap dead, no duplicate filter")
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 assert(g.rescue.cook.stage==Cook.WAITING and not g.rescue.cook.actor)
 print("PASS Bodd and Issa, separate beds and orders, stove, remote kitchen, 16 dishes, output capacity, relocation, save isolation")
