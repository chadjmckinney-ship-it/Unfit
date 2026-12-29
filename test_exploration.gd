extends RefCounted

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var t=g.trip
 var w=g.world
 var time=g.elapsed
 var stamina=g.stamina
 var weight=g.inventory.weight
 var limit=g.inventory.max_kg()
 var scanner=g.scanner
 var held=g.combat.held
 var saved=t.serialize()
 var code=t.Wilds.code(w.wilds.first_cell)
 var old={"visited":[code],"known":[code],"relay":code,"pin":[w.layout.station.x,w.layout.station.y]}
 assert(t.had_network(old))
 t.restore(old)
 assert(t.known.is_empty() and t.visited.is_empty() and t.pins.is_empty())
 assert(not t.can_jump() and t.stations().is_empty() and not t.travel("Home"))
 t.restore({"pin":[321.,-450.]})
 assert(t.pins.size()==1 and t.pins[0].p==Vector2(321,-450))
 t.restore(null)
 assert(not t.powered())
 t.toggle_drive()
 assert(not t.driving)
 g.strider.relay=true
 g.combat.blocking=false
 g.combat.swing=0.
 g.combat.dodging=0.
 g.combat.cooldown=0.
 g.combat.cancel_draw()
 t.toggle_drive()
 assert(t.driving and t.active_until==time+180. and g.inventory.max_kg()==limit)
 g.stamina=35.
 g.inventory.weight=limit+1.
 g.move_player(.05,Vector3.RIGHT,true)
 assert(is_equal_approx(g.player.velocity.x,10.5*.65) and g.stamina==35.)
 g.inventory.weight=limit-1.
 g.move_player(.05,Vector3.RIGHT,true)
 assert(is_equal_approx(g.player.velocity.x,10.5) and g.stamina==35.)
 g.inventory.weight=weight
 g.elapsed=time+63.
 assert(g.save_game())
 t.restore(g.records.read_slot(g.save_path).journey)
 assert(t.driving and is_equal_approx(t.active_until-g.elapsed,117.))
 g.elapsed=time+180.
 assert(not t.driving and is_equal_approx(t.charge_left(),1800.))
 g.inventory.weight=limit+1.
 g.move_player(.05,Vector3.RIGHT,true)
 assert(is_equal_approx(g.player.velocity.x,4.5*.65))
 g.inventory.weight=0.
 g.stamina=35.
 g.move_player(.1,Vector3.RIGHT,true)
 assert(is_equal_approx(g.stamina,33.8))
 g.inventory.weight=weight
 var cooldown=JSON.parse_string(JSON.stringify(t.serialize()))
 g.elapsed+=1799.
 t.restore(cooldown)
 t.toggle_drive()
 assert(not t.driving and is_equal_approx(t.charge_left(),1.))
 g.elapsed+=1.
 t.toggle_drive()
 assert(t.driving)
 g.combat.blocking=true
 g.combat.guard(.01)
 assert(not t.driving and t.charge_left()==g.Clock.DAY)
 g.combat.blocking=false
 g.combat.guard(.01)
 g.elapsed+=g.Clock.DAY
 t.toggle_drive()
 g.combat.held=1
 assert(t.driving and g.combat.attack() and not t.driving)
 g.combat.held=held
 g.combat.swing=0.
 g.combat.cooldown=0.
 g.combat.strike=-1.
 g.stamina=stamina
 g.elapsed=time
 t.restore(null)
 g.scanner=0.
 t.discover(Vector2.ZERO)
 assert(t.discoveries.has(0) and not t.discoveries.has(1) and t.local_names.is_empty())
 for name in w.land.places:
  t.discover(w.land.places[name])
  assert(t.local_names.has(name))
 assert(t.local_names.size()>0)
 var cave=w.layout.landmarks.values()[2]
 var key=t.Wilds.code(t.Wilds.cell(cave.p))
 t.survey(cave.p+Vector2.RIGHT*400.)
 assert(not t.known.has(key) and not t.signals.has(key))
 g.scanner=8.
 t.survey(cave.p+Vector2.RIGHT*400.)
 assert(not t.known.has(key) and t.signals.has(key))
 t.restore(JSON.parse_string(JSON.stringify(t.serialize())))
 assert(t.signals.has(key) and not t.discoveries.has(1) and t.local_names.size()==w.land.places.size())
 t.discover(cave.p)
 assert(t.discoveries.has(1))
 t.restore(JSON.parse_string(JSON.stringify(t.serialize())))
 assert(t.discoveries.has(1) and t.discoveries.has(0))
 t.survey(cave.p+Vector2.RIGHT*55.)
 assert(t.known.has(key) and not t.signals.has(key) and t.prompt()=="")
 t.survey(cave.p)
 assert(t.prompt().contains("cave"))
 g.scanner=scanner
 t.recover()
 assert(g.pos.distance_to(g.SPAWN)<14. and not t.can_jump())
 assert(not g.player.test_move(Transform3D(Basis.IDENTITY,g.player.position),Vector3.UP*.01,null,.001,true))
 verify_fog(g)
 verify_pins(g)
 t.restore(saved)
 assert(g.save_game())
 print("PASS exploratory signals, station migration, pins, 180 s overdrive, encumbrance, combat and cooldown")

static func verify_fog(g):
 var t=g.trip
 var chart=g.rescue.chart
 var saved=t.serialize()
 t.restore(null)
 var far=Vector2(-9200.,7300.)
 var id=Vector2i((far/t.ATLAS_CELL).floor())
 var px=chart.pixel_origin(t,id)+Vector2i.ONE*4
 t.add_pin(far,"Test pin",2,true)
 t.radio.received=1
 t.radio.bearing="NORTHWEST"
 t.radio.listening=g.elapsed+8.
 assert(chart.sos_direction(t).is_equal_approx(Vector2(-1,-1).normalized()))
 chart.advance(t,100000)
 while not chart.backlog.is_empty(): chart.advance(t,100000)
 var map=chart.surface
 assert(map.get_pixelv(px).to_html()==chart.FOG.to_html())
 assert(map.get_pixelv(chart.pixel_origin(t,Vector2i.ZERO)).to_html()!=chart.FOG.to_html())
 for i in 5:
  chart.zoom=i
  chart.view=far
  chart.advance(t,100)
  assert(chart.surface==map and chart.backlog.is_empty())
  assert(chart.BOUNDS.has_point(chart.screen(t.pins[0].p)))
  assert(chart.ground_at(chart.screen(far)).is_equal_approx(far))
  if i==4:
   assert(chart.view==Vector2.ZERO)
   assert(chart.screen(Vector2.ONE*15000).is_equal_approx(chart.BOUNDS.end))
   assert(chart.screen(Vector2.ONE*-15000).is_equal_approx(chart.BOUNDS.position))
 t.radio.listening=g.elapsed
 assert(chart.sos_direction(t)==Vector2.ZERO)
 t.reveal(far,370.)
 while not chart.backlog.is_empty(): chart.advance(t,100000)
 assert(chart.surface==map and map.get_pixelv(px).to_html()!=chart.FOG.to_html())
 assert(map.get_pixelv(px+Vector2i(80,0)).to_html()==chart.FOG.to_html())
 t.reveal(Vector2(14999.,-14999.),370.)
 while not chart.backlog.is_empty(): chart.advance(t,100000)
 assert(map.get_pixel(map.get_width()-2,1).to_html()!=chart.FOG.to_html())
 t.restore(saved)
 assert(chart.surface==null and chart.texture==null)
 print("PASS Fog hides unsurveyed land, leaves pins and compass bearings independent, reuses the image at all five scales and resets on restore")

static func verify_pins(g):
 var t=g.trip
 var chart=g.rescue.chart
 g.show_map()
 g.hud.map_layout()
 var mouse=func(p,pressed=true):
  var e=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT
  e.pressed=pressed
  e.position=p*g.hud.factor+g.hud.offset_hud
  chart.handle(g,e)
 var key=func(code,letter=""):
  var e=InputEventKey.new()
  e.keycode=code
  e.pressed=true
  if letter!="": e.unicode=letter.unicode_at(0)
  chart.handle(g,e)
 for n in 2:
  var at=chart.BOUNDS.position+Vector2(106+n*200,170)
  mouse.call(at)
  mouse.call(at,false)
  for letter in ["Mine","Camp"][n]: key.call(KEY_M,letter)
  mouse.call(chart.editor_offset()+chart.marks.icon_box(1-n).get_center())
  mouse.call(chart.editor_offset()+chart.marks.SAVE.get_center())
 assert(g.mode=="map" and t.pins.size()==2 and t.pins[0].title=="Mine" and t.pins[0].icon==1)
 mouse.call(chart.BUTTONS[3].get_center())
 assert(chart.panel=="pins")
 mouse.call(chart.pin_box(t).position+Vector2(303,53))
 t.restore(g.records.read_slot(g.save_path).journey)
 assert(not t.pins[0].show and t.pins[1].show)
 mouse.call(chart.pin_box(t).position+Vector2(58,53))
 key.call(KEY_A,"A")
 key.call(KEY_ENTER)
 assert(t.pins[0].title=="A" and not t.pins[0].show)
 mouse.call(chart.BUTTONS[3].get_center())
 mouse.call(chart.pin_box(t).position+Vector2(58,53))
 mouse.call(chart.editor_offset()+chart.marks.DELETE.get_center())
 assert(t.pins.size()==2)
 mouse.call(chart.editor_offset()+chart.marks.DELETE.get_center())
 assert(t.pins.size()==1 and t.pins[0].title=="Camp")
 mouse.call(chart.BUTTONS[4].get_center())
 assert(chart.panel=="legend")
 key.call(KEY_ESCAPE)
 assert(chart.panel=="" and g.mode=="map")
 # Clusters must expose even exactly coincident pins on the last scroll row.
 var location=Vector2(8350,-5700)
 for i in 9: t.add_pin(location,"Shared "+str(i),i%5,true)
 for i in 4: mouse.call(chart.BUTTONS[0].get_center())
 var point=chart.screen(location)
 # Check filtering without writing the player's interface preferences.
 var legend=chart.legend
 var event=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=true
 var prefs=ConfigFile.new()
 prefs.set_value(legend.SECTION,"pin",false)
 prefs.set_value(legend.SECTION,"signal","invalid")
 legend.read(prefs)
 assert(not legend.visible("pin") and legend.visible("signal"))
 chart.markers.collect(chart,g)
 assert(chart.markers.hit(point)==null)
 assert(legend.handle(null,event,legend.action(false).get_center()))
 chart.markers.collect(chart,g)
 assert(chart.markers.groups.is_empty() and chart.markers.player==chart.screen(t.here()))
 var pin_row=legend.TYPES.keys().find("pin")
 assert(legend.handle(null,event,legend.row(pin_row).get_center()))
 chart.markers.collect(chart,g)
 assert(chart.markers.hit(point).items.size()==9 and legend.hidden.size()==legend.TYPES.size()-1)
 assert(legend.handle(null,event,legend.action(true).get_center()))
 assert(legend.hidden.is_empty() and t.pins.size()==10)
 print("PASS hidden pins, empty map, cluster counts and restored marker types")
 mouse.call(point)
 mouse.call(point,false)
 assert(chart.panel=="cluster" and chart.markers.choices.size()==9)
 var wheel=InputEventMouseButton.new()
 wheel.pressed=true
 wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
 wheel.position=chart.markers.box.get_center()*g.hud.factor+g.hud.offset_hud
 for i in 4: chart.handle(g,wheel)
 assert(chart.zoom==4 and chart.markers.top==3)
 mouse.call(chart.markers.box.end-Vector2(35,21))
 assert(chart.marks.draft.title=="Shared 8")
 key.call(KEY_ESCAPE)
 t.pins.resize(1)
 mouse.call(chart.PIVOT)
 mouse.call(chart.PIVOT+Vector2(50,80),false)
 assert(chart.view==Vector2.ZERO and not chart.marks.draft)
 chart.change_zoom(-1,point)
 assert(chart.ground_at(point).is_equal_approx(location))
 chart.view=Vector2(-1,1)*30000
 assert(chart.view==Vector2(-7000,7000))
 key.call(KEY_ESCAPE)
 assert(g.mode=="play")

static func verify_sites(wild,i):
 var sites=wild.distress
 sites.generate(wild)
 assert(sites.cells.size()==8)
 for r in range(1,5):
  var a=sites.pods[r].p
  var b=sites.dens[r].p
  assert(a.distance_to(b)>=320.)
  for p in [a,b]:
   assert(sites.suitable(wild,p,r) and not wild.site(wild.cell(p)))
  var area=sites.area(r)
  assert(area.center!=b and area.center.distance_to(b)<area.radius)
 if i<3:
  var data=sites.serialize()
  var p=sites.pods[1].p
  var harvested=wild.cell(sites.dens[1].p)
  sites.generate(wild,[],[{"p":[p.x,0.,p.y]}],{"picked":[wild.code(harvested)+"/ore1"]})
  assert(not sites.cells.has(harvested))
  assert(not sites.cells.has(wild.cell(p)))
  sites.generate(wild)
  assert(sites.serialize()==data)
  sites.generate(wild,JSON.parse_string(JSON.stringify(data)))
  assert(sites.serialize()==data)

static func verify_radio(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var radio=g.trip.radio
 var sites=radio.layout()
 var saved=sites.serialize()
 g.strider.relay=false
 radio.listen()
 assert(radio.listening==0.)
 g.strider.relay=true
 radio.select(1)
 radio.listen()
 assert(radio.bearing==sites.bearing(sites.pods[1].p-g.trip.here()).to_upper())
 for id in [1,2]:
  for keeper in ([false,true] if id==1 else [true,false]):
   var p=sites.dens[id].p if keeper else sites.pods[id].p
   g.set_player_pos(g.world.ground(p.x,p.y+(10. if keeper else 3.85)))
   g.trip.tick()
   var tile=g.world.wilds.tiles[g.world.wilds.cell(p)]
   assert(tile.has("encounter"))
   assert(tile.has("bodd")==(id==1 and not keeper))
   if tile.has("bodd"):
    var cook=tile.bodd
    assert(cook.player.current_animation==cook.IDLE and radio.prompt()=="E    Talk to Bodd")
    var rig=cook.actor.get_node("Armature/Skeleton3D")
    var head=rig.find_bone("mixamorig_Head")
    var start=rig.get_bone_global_pose(head)
    assert(cook.remaining>=6. and cook.remaining<=15.)
    var until=cook.remaining
    radio.tick(0.)
    assert(cook.remaining==until)
    for i in ceili(until*30.)+38: radio.tick(1./30.)
    assert(cook.player.current_animation==cook.LOOK)
    assert(not rig.get_bone_global_pose(head).is_equal_approx(start))
    for i in 165:
     radio.tick(1./30.)
     assert(cook.player.is_playing())
    assert(cook.player.current_animation==cook.IDLE and cook.remaining>17. and cook.remaining<=42.)
    assert(g.world.wilds.clear(g.pos,.35))
    print("PASS Bodd at his shelter, direct talk, random idle, dumbfounded and return")
   assert(radio.near().keeper==keeper and radio.interact())
   if keeper: assert(radio.found.has(id))
   else: assert(radio.contacted.has(id) and sites.SIGNS[id] in radio.clue(id))
 assert(g.load_game())
 assert(g.trip.radio.layout().serialize()==saved)
 var pod=g.trip.radio.layout().pods[1].p
 var spot=pod+preload("res://bodd.gd").OFFSET
 g.set_player_pos(g.world.ground(spot.x,spot.y+2.45))
 assert(g.trip.radio.prompt()=="E    Talk to Bodd")
 assert(g.world.wilds.tiles[g.world.wilds.cell(pod)].bodd.player.current_animation=="Idle_11")
 for id in [1,2]:
  assert(g.trip.radio.found.has(id) and g.trip.radio.contacted.has(id))
 print("PASS directional SOS, both discovery orders and persistent shelter contacts")
