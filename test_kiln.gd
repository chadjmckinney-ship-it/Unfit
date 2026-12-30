extends RefCounted

const Homes=preload("res://test_residency.gd")
const Kiln=preload("res://kiln.gd")
var g
var r

func settle():
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame

func step(n,dt=1./30.):
 for i in n:
  g.elapsed+=dt
  g.message_time-=dt
  g.comfort.tick(dt)
  g.kiln.tick(g,dt)
  r.tick(dt)

func see(p):
 g.cam.look_at_from_position(g.to_global(g.pos+Vector3.UP*1.6),g.to_global(p))
 var d=p-g.pos
 g.aim=Vector3(d.x,0,d.z).normalized()

func bare():
 g.inventory.slots=g.inventory.empty(g.inventory.capacity())
 g.inventory.publish()

func count(id): return g.inventory.total(g.inventory.slots,id)

# Level open ground, clear of rocks, for the Kiln and a player in front of it
func site():
 for z in range(8,60,3):
  for x in range(4,60,3):
   var q=g.world.ground(x,z)
   if g.world.build_limit(Vector2(x,z))!="" or not g.world.clear_for_build(q,2.6): continue
   if [Vector3(1,0,0),Vector3(-1,0,0),Vector3(0,0,3.4),Vector3(0,0,-1)].all(func(o): return absf(g.world.ground(x+o.x,z+o.z).y-q.y)<.15): return q
 assert(false,"No open ground")

func run(game):
 g=game
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 r=g.rescue.seven
 r.restore(null)
 var b=g.builder
 b.clear_all()
 g.creatures.clear_wild()
 g.elapsed=g.Clock.DAY*4.+200.
 var inv=g.inventory
 bare()
 # Locked until she has a home, and the price
 var d=b.piece_def("kiln")
 assert(d.cost==[0,0,0,0,0,0] and d.parts=={"clay":12,"ironstone":8,"blackstone":4} and d.parts.size()<=3)
 assert(b.locked(d)=="Give Seven a home")
 r.told.housed=true
 assert(b.locked(d)=="")
 var p=site()
 for item in d.parts: inv.give(item,d.parts[item])
 g.set_player_pos(p+Vector3(-.38,.02,3.4))
 await settle()
 assert(b.validate_placement(d,p,0.,g.pos,inv.stock()),b.preview_reason)
 assert(not b.validate_placement(d,p,0.,p+Vector3(0,0,1.1),inv.stock()) and b.preview_reason=="Too close to you")
 var crate=b.place_piece("chest",p+Vector3(.8,0,.3),0.)
 await settle()
 assert(not b.validate_placement(d,p,0.,g.pos,inv.stock()) and b.preview_reason=="Leave space for the kiln",b.preview_reason)
 b.remove_piece(crate)
 await settle()
 assert(inv.spend(d.cost,d.parts) and count("clay")==0)
 var rec=b.place_piece("kiln",p,0.)
 await settle()
 assert(b.kilns==[rec] and not b.validate_placement(b.piece_def("core"),p+Vector3(1.4,0,0),0.,g.pos,[99,99,99,99,99,99]))
 # Fitted collision: brick stops you, the mouth, the stoke hole and the space round it stay open
 var ray=func(a,c): return g.creatures.ray(p+a,p+c,2)
 assert(not ray.call(Vector3(.0,.9,3),Vector3(.0,.9,-3)).is_empty())
 var inside=ray.call(Vector3(-.38,.86,3),Vector3(-.38,.86,-3))
 assert(inside and inside.position.z-g.global_position.z-p.z<-.1,"Mouth is closed: %s"%str(inside))
 inside=ray.call(Vector3(-.38,.30,3),Vector3(-.38,.30,-3))
 assert(inside and inside.position.z-g.global_position.z-p.z<.4,"Stoke hole is closed")
 assert(ray.call(Vector3(.75,1.2,3),Vector3(.75,1.2,-3)).is_empty(),"Something over the empty ledge")
 assert(ray.call(Vector3(.4,2.1,3),Vector3(.4,2.1,-3)).is_empty() and ray.call(Vector3(-1.05,1.7,3),Vector3(-1.05,1.7,-3)).is_empty())
 var top=ray.call(Vector3(.75,2.,.1),Vector3(.75,0,.1))
 assert(absf(top.position.y-g.global_position.y-p.y-.62)<.03)
 # The screen: a mixed queue, cancelling, and the clock
 see(p+Vector3(-.38,.7,.6))
 g.find_target()
 assert(is_same(g.kiln_target,rec) and g.prompt=="E    Kiln",g.prompt)
 inv.give("clay",40)
 inv.give("timber",40)
 inv.give("salt",3)
 inv.give("stormglass",5)
 g.interact()
 var k=g.kiln
 assert(g.mode=="forge" and k.visible and k.station==rec)
 k.one.pressed.emit()
 k.picks.roof_tile.pressed.emit()
 k.one.pressed.emit()
 k.picks.stormglass_pane.pressed.emit()
 assert(k.available==2)
 k.all.pressed.emit()
 assert(rec.queue==["brick","roof_tile","stormglass_pane","stormglass_pane"])
 assert([count("clay"),count("salt"),count("stormglass"),g.bag[0]]==[36,2,1,36])
 k.cancel.pressed.emit()
 assert(rec.queue.is_empty() and [count("clay"),count("salt"),count("stormglass"),g.bag[0]]==[40,3,5,40])
 k.one.pressed.emit()
 k.picks.roof_tile.pressed.emit()
 k.one.pressed.emit()
 k.picks.brick.pressed.emit()
 k.all.pressed.emit()
 assert(rec.queue.size()==20 and k.available==0 and rec.queue.slice(0,3)==["stormglass_pane","roof_tile","brick"])
 assert(b.remove_piece(rec)==null)
 k.tick(g,20.,20.)
 g.resume_play()
 assert(not k.visible and not k.station)
 g.elapsed+=39.
 k.tick(g,.03)
 assert(rec.ready.is_empty())
 assert(g.save_game() and g.load_game())
 b=g.builder
 inv=g.inventory
 rec=b.kilns[0]
 assert(rec.queue.size()==20 and is_equal_approx(rec.due-g.elapsed,1.))
 g.elapsed+=121.5
 k.tick(g,.03)
 assert(rec.queue.size()==17 and rec.ready=={"stormglass_pane":1,"roof_tile":2,"brick":4},str(rec.ready))
 assert(rec.node.get_node("brick").visible and rec.node.get_node("brick/Solid").collision_layer==2 and rec.fire.visible)
 await settle()
 assert(not g.creatures.ray(p+Vector3(.45,.75,3),p+Vector3(.45,.75,-3),2).is_empty())
 g.elapsed+=3000.
 k.tick(g,.03)
 assert(rec.queue.is_empty() and rec.ready=={"stormglass_pane":1,"roof_tile":2,"brick":72} and not rec.fire.visible)
 assert(g.save_game() and g.load_game())
 b=g.builder
 inv=g.inventory
 rec=b.kilns[0]
 assert(rec.ready=={"stormglass_pane":1,"roof_tile":2,"brick":72} and b.remove_piece(rec)==null)
 g.building=true
 b.aim_dismantle=rec
 g.dismantle_aimed()
 assert(b.kilns.size()==1)
 g.building=false
 # A full pack takes what fits and leaves the rest
 g.open_screen("forge")
 k.open(rec)
 inv.slots.fill(["stone",50])
 inv.publish()
 k.take.pressed.emit()
 assert(rec.ready.size()==3 and "room" in k.notice)
 inv.slots[0]=null
 inv.publish()
 k.take.pressed.emit()
 assert(rec.ready=={"stormglass_pane":1,"roof_tile":2,"brick":24} and count("brick")==48,str(rec.ready))
 bare()
 k.take.pressed.emit()
 assert(rec.ready.is_empty() and count("brick")==24 and count("roof_tile")==2 and count("stormglass_pane")==1 and k.first_load)
 assert(not rec.node.get_node("brick").visible and rec.node.get_node("brick/Solid").collision_layer==0)
 g.resume_play()
 var data=g.records.read_slot(g.save_path)
 var at=data.pieces.find_custom(func(o): return o.id=="kiln")
 for junk in [{"queue":["gold"]},{"queue":"x"},{"ready":{"brick":3}},{"ready":{"brick":-4}},{"ready":{"brick":84}},{"due":-1},{"due":"soon"},{"ready":[]}]:
  var bad=data.duplicate(true)
  bad.pieces[at].merge(junk,true)
  assert(not g.records.readable(bad),str(junk))
 bare()
 g.building=true
 b.aim_dismantle=rec
 g.dismantle_aimed()
 g.building=false
 assert(b.kilns.is_empty() and count("clay")==12 and count("ironstone")==8 and count("blackstone")==4)
 print("PASS Kiln lock, price, placement, fitted collision, mixed queue, refunds, clock, reloads, full pack and damaged saves")
 await orders()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())

func orders():
 var b=g.builder
 var inv=g.inventory
 b.clear_all()
 bare()
 var day=g.Clock.DAY
 g.elapsed=day*6.+120.
 r=g.rescue.seven
 var home=g.world.ground(16.,12.)
 var a=Homes.cabin(b,home,"Hearthside")
 var c=a[0]
 var close=Homes.cabin(b,g.world.ground(21.5,13.),"Annex")
 var stack=b.place_piece("fired_stack",g.world.ground(8.,20.),0.)
 var chest=b.place_piece("large_chest",g.world.ground(8.,17.),0.)
 var rack=b.place_piece("log_rack",g.world.ground(5.,12.),0.)
 g.set_player_pos(c.pos+Vector3.BACK*1.7)
 r.stage=r.ESCORT
 r.told={}
 r.spawn(c.pos+Vector3(1.2,0,1.7))
 await settle()
 assert(g.rescue.residents.assign(c,close[1])=="",g.rescue.residents.room(c,close[1]).reason)
 assert(b.locked(b.piece_def("kiln"))!="" and r.assign(c,a[1])=="" and b.locked(b.piece_def("kiln"))=="")
 var said=[g.message]
 while r.lines:
  r.go_on()
  said.append(g.message)
 assert("kiln near my bed" in said[-1])
 assert(r.batch()=="Build a Kiln within 12 m of her bed.")
 var rec=b.place_piece("kiln",g.world.ground(14.5,21.6),0.)
 await settle()
 assert(r.kiln()==rec and r.batch()=="Nothing on order." and not r.firing(rec))
 # The Core's Production page
 var menu=preload("res://flight_menu.gd").new()
 g.menu=menu
 g.add_child(menu)
 menu.setup(g,true)
 g.open_screen("core")
 menu.manage_core(c)
 Homes.click(menu,"Residents")
 Homes.click(menu,"Seven")
 Homes.click(menu,"Production")
 await g.shot("Kiln-Orders-Empty")
 Homes.click(menu,"+ 20")
 assert(r.targets=={"brick":20} and r.on_duty and "Store" in r.batch())
 # Fill the stores
 for row in [["clay",60]]: assert(inv.insert(stack.stock,row[0],row[1])==0)
 for row in [["salt",10],["stormglass",8]]: assert(inv.insert(chest.stock,row[0],row[1])==0)
 assert(inv.insert(rack.stock,"timber",40)==0)
 assert(r.batch()=="")
 r.set_target("roof_tile",10)
 r.set_target("stormglass_pane",3)
 assert(r.batch()=="" and r.target==20)
 await g.shot("Kiln-Orders")
 Homes.click(menu,"Residents")
 Homes.click(menu,"Kiln orders")
 Homes.click(menu,"Close")
 g.menu=null
 menu.free()
 g.mode="play"
 # She keeps all three topped up together, a load a minute, then lets it go cold
 var boxes=inv.network(c.pos)
 var have=func(id):
  var n=0
  for box in boxes: n+=inv.total(box.stock,id)
  return n
 step(60)
 assert(r.firing(rec) and g.kiln.burning(rec) and rec.fire.visible)
 for i in 6: step(61,1.)
 assert(have.call("brick")>0 and have.call("roof_tile")>0 and have.call("stormglass_pane")>0,"%d %d %d"%[have.call("brick"),have.call("roof_tile"),have.call("stormglass_pane")])
 for i in 10: step(61,1.)
 assert([have.call("brick"),have.call("roof_tile"),have.call("stormglass_pane")]==[20,10,3],"%d %d %d"%[have.call("brick"),have.call("roof_tile"),have.call("stormglass_pane")])
 assert(have.call("clay")==60-5*2-5*2 and have.call("salt")==5 and have.call("stormglass")==2 and have.call("timber")==40-13)
 assert(inv.total(stack.stock,"brick")==20 and inv.total(chest.stock,"stormglass_pane")==3)
 step(90)
 assert(r.batch()=="Everything you asked for is in store." and not r.firing(rec) and not rec.fire.visible)
 print("PASS Seven keeps brick, tile and panes at what you asked for, from linked storage")
 # Days at the Kiln, evenings by her bed, and never moved while you watch
 r.set_target("brick",60)
 g.elapsed=day*7.+60.
 r.seen=g.elapsed
 g.set_player_pos(rec.pos+Vector3(6.,.1,7.))
 see(g.pos+Vector3(5,1,5))
 await settle()
 step(120)
 assert(r.at_kiln(),"%s %s"%[r.actor.position,r.post])
 assert(r.actor.player.current_animation=="Work" and r.fits(r.post) and r.actor.position.distance_to(rec.pos+Vector3(-.38,0,1.36))<.8)
 var forward=Vector3.BACK.rotated(Vector3.UP,r.actor.rotation.y)
 assert(forward.dot((rec.pos+Vector3(-.38,0,.76)-r.actor.position).slide(Vector3.UP).normalized())>.98)
 # Aim at her to talk, at the brick to use it
 g.set_player_pos(r.actor.position+Vector3(1.2,.02,.9))
 r.lines=[]
 g.message_time=0.
 see(r.actor.position+Vector3.UP*1.2)
 assert(r.speaks())
 g.find_target()
 assert(g.prompt.begins_with("E    Talk to Seven"),g.prompt)
 g.interact()
 assert(g.message in r.AT_WORK)
 r.lines=[]
 r.speaking=0.
 see(rec.pos+Vector3(.75,.6,.3))
 g.find_target()
 assert(is_same(g.kiln_target,rec),g.prompt)
 # Evening comes while you stand there. She stays put or walks, and never jumps.
 g.elapsed=day*7.+990.
 var last=r.actor.position
 for i in 700:
  see(r.actor.position+Vector3.UP)
  step(1)
  assert(r.actor.position.distance_to(last)<.2,"She jumped %.2f m in plain sight"%r.actor.position.distance_to(last))
  last=r.actor.position
 # Look away and she goes in
 g.set_player_pos(rec.pos+Vector3(6.,.1,9.))
 see(g.pos+Vector3(5,1,5))
 step(150)
 assert(r.errands.there and r.errands.spot.key in ["home","fire"] and not r.at_kiln() and r.firing(rec),"%s %s"%[r.errands.spot,r.errands.there])
 assert(g.save_game() and g.load_game())
 b=g.builder
 r=g.rescue.seven
 rec=b.kilns[0]
 assert(r.stage==r.HOME and r.targets=={"brick":60,"roof_tile":10,"stormglass_pane":3} and r.on_duty and r.target==60)
 # Without the Kiln the order waits
 g.kiln.cancel_queue()
 rec.queue.clear()
 rec.ready.clear()
 assert(b.remove_piece(rec)!=null)
 step(90)
 assert("Build a Kiln" in r.batch() and r.on_duty and not r.at_kiln())
 r.set_target("brick",0)
 r.set_target("roof_tile",0)
 r.set_target("stormglass_pane",0)
 assert(not r.on_duty and r.target==0)
 for junk in [[],"x",{"brick":"many","gold":5},{"brick":9999}]:
  var state=r.serialize()
  state.targets=junk
  r.restore(state)
  assert(r.stage==r.HOME and r.targets.keys().all(func(id): return r.Kiln.ITEMS.has(id) and r.targets[id]<=r.LIMIT))
 r.stop_order()
 r.release()
 assert(r.targets.is_empty() and r.settled() and b.locked(b.piece_def("kiln"))=="")
 print("PASS Seven works days at the Kiln and evenings at home, talks there, reloads, and waits if it is taken down")
