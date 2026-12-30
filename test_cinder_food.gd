extends RefCounted

# This runs only with the diagnostic save, never with a player's slot.
static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.builder.clear_all()
 g.gear={}
 var f=g.food
 var inv=g.inventory
 var p=g.world.ground(17.,9.)
 g.builder.place_piece("outpost_range",p,0.)
 g.set_player_pos(p+Vector3(0,.05,1.5))
 g.yaw=0.
 g.pitch=-.28
 g.update_camera()
 f.active=[]
 f.drinks={}
 f.seen={}
 inv.slots=inv.empty(inv.capacity())
 inv.publish()
 var goals=[[65,10],[55,20],[15,55],[10,60],[40,40],[0,50],[0,25],[0,35]]
 for i in f.CINDERCAP.size():
  var id=f.CINDERCAP[i]
  var d=f.def(id)
  assert([d.get("health",0),d.stamina]==goals[i] and d.secs==(1500. if i<5 else 900.))
  assert(f.is_drink(id)==(i>=5) and inv.accepts("cupboard",id))
  assert(f.need_text(d)!="" and f.effect_text(d).contains("health recovery")== (i<5))
  for missing in d.need:
   inv.slots.fill(null)
   for key in d.need: inv.insert(inv.slots,key,d.need[key]-(1 if key==missing else 0))
   inv.publish()
   var before=inv.slots.duplicate(true)
   assert(not f.cook(d,"outpost_range") and inv.slots==before)
 inv.slots.fill(null)
 inv.publish()
 # Each of these dishes is one animal and no other
 assert(f.def("cinder_steak").need.has("ambermaw_meat") and f.def("spore_ribs").need.has("lanternback_meat") and f.def("hunter_stew").need.has("cinderling_meat") and f.def("ribs").need.has("haunch"))
 for id in ["ambermaw_meat","lanternback_meat","cinderling_meat","capfruit","glowcap","spore_powder","reed_heart","emberroot"]: inv.give(id,16)
 # In a full pack none of these stacks empties, so there is no room for the result.
 for i in inv.slots.size():
  if inv.slots[i]==null: inv.slots[i]=["hide",20]
 inv.publish()
 var full=inv.slots.duplicate(true)
 assert(not f.cook(f.def("spore_ribs"),"outpost_range") and inv.slots==full and f.seen.is_empty())
 for i in inv.slots.size():
  if inv.slots[i][0]=="hide": inv.slots[i]=null
 inv.publish()
 g.open_screen("cook")
 var ui=g.provisions
 assert(ui.station=="outpost_range" and ui.bar.visible)
 var down=InputEventMouseButton.new()
 down.pressed=true
 down.button_index=MOUSE_BUTTON_WHEEL_DOWN
 ui.select(0)
 assert(ui.scroll_input(down) and ui.bar.value>0 and ui.selected==0)
 ui.select(14)
 assert(ui.cards[14].get_rect().end.y+ui.sheet.position.y<=ui.grid.size.y)
 g.message_time=0.
 await g.shot("Ember-Rush")
 ui.select(8)
 for i in f.CINDERCAP.size():
  var id=f.CINDERCAP[i]
  var d=f.def(id)
  var before=inv.counts(inv.slots)
  assert(not f.cook(d,"heater") and not f.cook(d,"outpost_hearth"))
  ui.cards[i+7].pressed.emit()
  assert(ui.selected==i+7 and not ui.action.disabled)
  ui.action.pressed.emit()
  assert(f.pantry[id]==1)
  for k in d.need: assert(f.available(k)==before[k]-d.need[k])
  if id=="spore_ribs":
   assert(g.message==f.SEASONING)
   ui.bar.value=350
   await g.shot("Spore-Ribs")
  if id=="hunter_stew":
   assert(g.message!=f.SEASONING)
   await g.shot("Hunters-Stew")
  if id=="spore_tonic":
   g.message_time=0.
   await g.shot("Spore-Tonic")
 ui.select(12)
 var batches=f.servings(f.def("glowcap_nectar"),"outpost_range")
 assert(batches>0)
 ui.batch.pressed.emit()
 assert(f.pantry.glowcap_nectar==1+batches and ui.batch.disabled)
 # Leave two caps in the chest and one in the pack. A batch must consume both sources.
 var home=p+Vector3.RIGHT*10.
 var b=g.builder
 b.place_piece("core",home,0.)
 var bed=home+Vector3.RIGHT*2.
 b.place_piece("bed",bed,0.)
 b.place_piece("roof",bed+Vector3.UP*2.5,0.)
 b.place_piece("wall",bed+Vector3.FORWARD,0.)
 b.place_piece("wall",bed+Vector3.LEFT,PI*.5)
 b.place_piece("heater",bed+Vector3.RIGHT*2.,0.)
 b.place_piece("workbench",bed+Vector3.RIGHT*4.,0.)
 var chest=b.place_piece("chest",home+Vector3.LEFT*3.,0.)
 assert(inv.network().has(chest) and inv.ingredient("glowcap")==0)
 inv.give("glowcap",1)
 inv.insert(chest.stock,"glowcap",2)
 assert(f.servings(f.def("glowcap_nectar"),"outpost_range")==1)
 ui.refresh()
 ui.action.pressed.emit()
 assert(inv.stash("glowcap")==0 and f.pantry.glowcap_nectar==2+batches)
 g.resume_play()
 assert(inv.use("cinder_steak") and is_equal_approx(f.health_recovery(),1.1))
 assert(inv.use("spore_ribs") and is_equal_approx(f.health_recovery(),1.2))
 assert(g.combat.max_health()==180 and f.max_stamina()==105)
 assert(inv.use("glowcap_nectar") and is_equal_approx(f.stamina_recovery(),1.3))
 assert(inv.use("ember_rush") and is_equal_approx(f.stamina_recovery(),1.6))
 assert(is_equal_approx(f.health_recovery(),1.2))
 g.combat.health=40.
 g.combat.since_hit=7.5
 g.combat.tick(.5)
 assert(g.combat.health==40.)
 g.combat.tick(.5)
 assert(is_equal_approx(g.combat.health,40.45))
 assert(inv.assign_key(9,"spore_tonic") and inv.use(inv.hotbar[9]))
 g.open_screen("pack")
 g.pack.tab=1
 await g.shot("Meal-Bonuses")
 g.resume_play()
 var cap=g.world.wilds.cap
 assert(is_equal_approx(cap.spore_resistance(),.40) and f.stamina_recovery()==1.)
 for id in ["scout_hood","scout_vest","scout_legs","scout_boots"]: g.gear[id]=true
 assert(is_equal_approx(cap.spore_resistance(),.70))
 cap.exposure=0.
 cap.exposure+=.5
 assert(is_equal_approx(cap.exposure,.15))
 cap.exposure-=.05
 assert(is_equal_approx(cap.exposure,.10))
 f.tick(10.)
 assert(g.save_game() and g.load_game())
 f=g.food
 assert(f.first_line("spore_tonic")=="" and f.cooking_line(f.def("hunter_stew"))=="")
 assert(f.serving(0).left==1490. and f.serving(2).left==890. and g.inventory.hotbar[9]=="spore_tonic")
 cap=g.world.wilds.cap
 assert(is_equal_approx(cap.spore_resistance(),.70) and is_equal_approx(cap.exposure,.10))
 f.tick(890.)
 assert(f.drinks.is_empty() and is_equal_approx(cap.spore_resistance(),.50))
 f.tick(600.)
 assert(f.active.is_empty() and f.health_recovery()==1.)
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Cindercap stove, 8 recipes, shortages, batches, scrolling, MARA, healing, drinks, Scout stacking and save timers")

static func patches(g,samples):
 var day=int(g.elapsed/g.Clock.DAY)
 var cap=g.world.wilds.cap
 var legacy=cap.serialize()
 legacy.erase("regrow_on")
 var glow=samples.glowcap
 g.set_player_pos(glow.pos)
 g.elapsed=(day+1)*g.Clock.DAY
 g.refresh_daily()
 for id in cap.Forage.ITEMS: assert(cap.picked.has(samples[id].key))
 g.elapsed+=g.Clock.DAY
 g.refresh_daily()
 var wild=g.world.wilds
 var tile=wild.tiles[wild.cell(Vector2(glow.pos.x,glow.pos.z))]
 var patch=tile.crops.filter(func(c):return c.key==glow.key)[0]
 assert(not patch.taken and not cap.picked.has(glow.key))
 cap.collect(g,patch)
 assert(patch.taken and cap.regrow_on[glow.key]==day+4)
 for id in ["spore_powder","mycelium_fiber"]: assert(cap.picked.has(samples[id].key))
 g.set_player_pos(g.world.ground(-3500.,-1450.))
 g.elapsed+=g.Clock.DAY
 assert(g.save_game() and g.load_game())
 wild=g.world.wilds
 cap=wild.cap
 assert(cap.picked.has(glow.key))
 for id in ["spore_powder","mycelium_fiber"]:
  var sample=samples[id]
  g.set_player_pos(sample.pos)
  tile=wild.tiles[wild.cell(Vector2(sample.pos.x,sample.pos.z))]
  assert(tile.crops.any(func(c):return c.key==sample.key and not c.taken))
 g.set_player_pos(glow.pos)
 var floor_piece=g.builder.place_piece("floor",glow.pos,0.)
 g.elapsed+=g.Clock.DAY
 g.refresh_daily()
 tile=wild.tiles[wild.cell(Vector2(glow.pos.x,glow.pos.z))]
 patch=tile.crops.filter(func(c):return c.key==glow.key)[0]
 assert(patch.taken and not cap.picked.has(glow.key))
 g.builder.remove_piece(floor_piece)
 cap.restore(wild,legacy,day+4)
 assert(not patch.taken)
 for id in cap.ORIGINAL: assert(cap.picked.has(samples[id].key))
 print("PASS 2/3-day regrowth, reharvest, unloaded patches, skipped days, structures and legacy saves")
