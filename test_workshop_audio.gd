extends SceneTree
# Run with --headless --script res://test_workshop_audio.gd
# Pass an optional output WAV after -- for a station-only listening reel.
var g
var audio
var sound
var p
var mark=0

func _initialize():
 run.call_deferred()

func expect(id):
 mark=(mark+1)%sound.voices.size()
 assert(sound.next_voice==mark,id)
 var voice=sound.voices[mark-1]
 assert(voice.stream.resource_name==id,voice.stream.resource_name+" instead of "+id)

func run():
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 audio=g.weather.Audio.new()
 g.weather.audio=audio
 g.weather.add_child(audio)
 sound=audio.workshop
 p=g.world.ground(17.,9.)
 g.set_player_pos(p+Vector3(0,.05,1.75))
 g.yaw=0.
 g.pitch=-.28
 g.update_camera()
 await physics_frame
 var args=OS.get_cmdline_user_args()
 if args.is_empty():
  await test_storage()
  await test_craft()
  await test_cooking()
  await test_fire()
  await test_residents()
 else:
  await record_demo(args[0])
 g.queue_free()
 await process_frame
 await create_timer(.3).timeout
 quit()

func test_storage():
 for id in ["ChestOpen-B","ChestClose-C","StrongOpen-A","StrongClose-B","PantryOpen-C","PantryClose-C",
  "Timber-C","Stone-A","Hammer-B","Saw-B","Finish-B","Ignition-A","Coals-A","Bellows-B","Anvil-A",
  "Alloy-B","Chop-B","Sear-B","Simmer-F","Press-C"]:
  var clip=sound.CLIPS[id.get_slice("-",0)]
  assert(clip.resource_name==id and clip.mix_rate==48000 and not clip.stereo)
  assert((clip.loop_mode==AudioStreamWAV.LOOP_FORWARD)==(id=="Coals-A"))
 g.open_screen("pack")
 g.pack.close()
 assert(sound.next_voice==0)
 var inv=g.inventory
 inv.slots.fill(null)
 inv.publish()
 for id in inv.STORAGE:
  var box=g.builder.place_piece(id,p,0.)
  g.open_screen("pack",box)
  await process_frame
  await process_frame
  assert(audio.was_quiet)
  if id in inv.BULK:
   assert(sound.next_voice==mark)
   var timber=inv.BULK[id]=="timber"
   var cue="Timber-C" if timber else "Stone-A"
   inv.give(inv.BULK[id],1)
   g.pack.transfer(["pack",0])
   expect(cue)
   g.pack.transfer(["box",0])
   assert(sound.next_voice==mark)
   inv.give("cinderwood" if timber else "blackstone",4)
   g.pack.click(["bulk","store"],false)
   expect(cue)
   g.pack.click(["bulk","store"],false)
   assert(sound.next_voice==mark and inv.used(box.stock)==2)
   g.pack.close()
   assert(sound.next_voice==mark)
  elif id not in sound.LIDS:
   # An open stack has no lid to creak, only what lands on it
   assert(sound.next_voice==mark)
   for item in inv.STACKED:
    inv.give(item,1)
    g.pack.transfer(["pack",inv.slots.find_custom(func(s): return s and s[0]==item)])
    expect("Stone-A")
   g.pack.close()
   assert(sound.next_voice==mark)
  else:
   var names={"chest":["ChestOpen-B","ChestClose-C"],"large_chest":["StrongOpen-A","StrongClose-B"]}
   var pair=names.get(id,["PantryOpen-C","PantryClose-C"])
   expect(pair[0])
   assert(sound.voices[mark-1].playing)
   g.pack.close()
   expect(pair[1])
  g.builder.clear_all()
  await process_frame
 print("PASS every storage piece, pack, lids, an open stack, single and bulk deposit, empty and take")

func test_craft():
 g.builder.place_piece("workbench",p,0.)
 g.open_bench()
 await process_frame
 assert(g.mode=="bench" and audio.was_quiet)
 var index=g.RECIPES.find_custom(func(r): return r.id=="wooden_arrow")
 assert(not g.craft_recipe(index) and sound.next_voice==mark)
 g.inventory.give("timber",10)
 assert(g.craft_recipe(index))
 expect("Saw-B")
 await create_timer(1.55).timeout
 expect("Finish-B")
 g.inventory.give("hull_alloy",2)
 g.inventory.give("flux_crystal",1)
 assert(g.craft_recipe(0))
 expect("Hammer-B")
 assert(not g.craft_recipe(0))
 await create_timer(1.05).timeout
 expect("Finish-B")
 # Bandages are cloth: no hammer, and no second sound after it
 g.inventory.give("silk_reed",4)
 g.inventory.give("hide",2)
 index=g.RECIPES.find_custom(func(r): return r.id=="bandage")
 assert(g.craft_recipe(index),"Bandage: "+g.need_text(g.RECIPES[index]))
 expect("Finish-B")
 await create_timer(1.6).timeout
 assert(sound.next_voice==mark)
 g.resume_play()
 g.builder.clear_all()
 await process_frame
 print("PASS bench tools, bandages, wooden arrows, one finish per craft, duplicate and shortage")

func test_cooking():
 g.builder.place_piece("outpost_range",p,0.)
 g.open_screen("cook")
 await process_frame
 assert(g.mode=="cook" and audio.was_quiet)
 g.cook_food(g.food.def("seared"))
 assert(sound.next_voice==mark)
 g.inventory.give("haunch",2)
 g.cook_food(g.food.def("seared"),2)
 expect("Sear-B")
 g.inventory.give("emberroot",2)
 g.cook_food(g.food.def("mash"))
 expect("Chop-B")
 g.inventory.give("reed_heart",2)
 g.cook_food(g.food.def("broth"))
 expect("Simmer-F")
 var brew=g.food.def("health_drink")
 for item in brew.need: g.inventory.give(item,brew.need[item])
 g.cook_food(brew)
 expect("Simmer-F")
 # Nothing on any menu cooks in silence, antivenom included, though that is not on it until you have met a Drape
 for station in g.food.RECIPES:
  for id in g.food.RECIPES[station]:
   var before=sound.next_voice
   sound.cook(id,p)
   assert(sound.next_voice!=before,id+" cooks in silence")
   mark=sound.next_voice
 g.resume_play()
 var piece=g.builder.place_piece("juice_press",p+Vector3.RIGHT,0.)
 g.inventory.give("capfruit",2)
 g.press_fruit(piece)
 assert(sound.press.playing and sound.press.stream.resource_name=="Press-C")
 sound.press.stop()
 g.press_fruit(piece)
 assert(not sound.press.playing)
 g.builder.clear_all()
 await process_frame
 print("PASS cooking, batch, press and missing ingredients")

func test_fire():
 var f=g.forge
 var forge=g.builder.place_piece("forge",p,0.)
 g.open_screen("forge")
 f.open(forge)
 await process_frame
 f.enqueue(false)
 assert(sound.next_voice==mark and not sound.coals.playing)
 g.inventory.give("alloy_ore",6)
 g.inventory.give("timber",4)
 f.enqueue(false)
 expect("Ignition-A")
 f.enqueue(false)
 sound.update(g)
 assert(sound.coals.playing and sound.next_voice==mark and forge.queued==2)
 f.cancel_queue()
 sound.update(g)
 assert(not sound.coals.playing and not sound.breath.playing)
 f.enqueue(true)
 expect("Ignition-A")
 sound.update(g)
 var pulse=(PI*.5+34*TAU)/f.PULSE_RATE
 f.tick(g,60.-pulse-.04)
 sound.update(g)
 f.tick(g,.08)
 sound.update(g)
 assert(sound.breath.playing)
 f.tick(g,forge.due-g.elapsed-1.45)
 sound.update(g)
 f.tick(g,.15)
 sound.update(g)
 expect("Anvil-A")
 f.tick(g,1.4)
 sound.update(g)
 expect("Alloy-B")
 assert(forge.queued==1 and forge.ready==1 and sound.coals.playing)
 f.tick(g)
 sound.update(g)
 assert(mark==sound.next_voice)
 g.resume_play()
 g.set_player_pos(p+Vector3.BACK*41.)
 sound.update(g)
 assert(not sound.coals.playing)
 g.set_player_pos(p+Vector3.BACK*2.)
 sound.update(g)
 assert(sound.coals.playing and sound.next_voice==mark)
 g.mode="pause"
 sound.update(g)
 assert(not sound.coals.playing)
 for voice in sound.voices: assert(not voice.playing)
 g.mode="play"
 audio.volume=0.
 sound.update(g)
 f.tick(g,65.)
 assert(forge.ready==2 and not sound.coals.playing and sound.next_voice==mark)
 audio.volume=.35
 sound.craft(g.RECIPES[0],p)
 expect("Hammer-B")
 assert(is_equal_approx(db_to_linear(sound.voices[mark-1].volume_db),.35))
 g.weather.restore(0.)
 await create_timer(1.1).timeout
 assert(mark==sound.next_voice and not sound.coals.playing)
 print("PASS forge ignition, queue, cancellation, coals, bellows, anvil, alloy, range, mute, pause and restore")

func test_residents():
 var b=g.builder
 b.clear_all()
 await process_frame
 var homes=preload("res://test_residency.gd")
 var home=homes.cabin(b,g.world.ground(16.,12.),"Hearthside")
 var other=homes.cabin(b,g.world.ground(6.,12.),"Workshop")
 var core=home[0]
 var rack=b.place_piece("log_rack",home[1].pos+Vector3.RIGHT*5.,0.)
 var chest=b.place_piece("chest",home[1].pos+Vector3.RIGHT*7.,0.)
 var stove=b.place_piece("outpost_range",g.world.ground(19.,12.),0.)
 g.inventory.insert(rack.stock,"timber",40)
 g.inventory.insert(chest.stock,"capfruit",4)
 g.set_player_pos(core.pos+Vector3.BACK*1.7)
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 var engineer=g.rescue.residents
 var cook=g.rescue.cook
 cook.restore({"stage":cook.ESCORT})
 await physics_frame
 await physics_frame
 assert(engineer.assign(core,other[1])=="")
 engineer.engineer=true
 engineer.target=24
 engineer.tick(60.)
 expect("Saw-B")
 assert(cook.assign(core,home[1])=="")
 assert(cook.set_stove(stove))
 cook.product="roast"
 cook.target=1
 cook.tick(60.)
 expect("Sear-B")
 cook.tick(60.)
 assert(sound.next_voice==mark)
 g.set_player_pos(core.pos+Vector3.RIGHT*50.)
 engineer.tick(60.)
 assert(sound.next_voice==mark and g.inventory.total(chest.stock,"wooden_arrow")==24)
 print("PASS nearby resident work, stock target and silent remote production")

func record_demo(path):
 var bus=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"Workshop review")
 var capture=AudioEffectRecord.new()
 AudioServer.add_bus_effect(bus,capture)
 for v in sound.voices+[sound.coals,sound.breath,sound.press]: v.bus="Workshop review"
 await physics_frame
 capture.set_recording_active(true)
 for id in ["chest","large_chest","cupboard"]:
  var box={"id":id,"pos":p}
  sound.lid(box,true)
  await create_timer(.99).timeout
  sound.lid(box,false)
  await create_timer(1.1).timeout
 for id in ["log_rack","stone_pile"]:
  sound.deposit({"id":id,"pos":p})
  await create_timer(1.1).timeout
 sound.craft(g.RECIPES[2],p+Vector3.UP)
 await create_timer(2.).timeout
 sound.craft(g.RECIPES[0],p+Vector3.UP)
 await create_timer(1.55).timeout
 var rec=g.builder.place_piece("forge",p,0.)
 g.open_screen("forge")
 g.forge.open(rec)
 g.inventory.give("alloy_ore",3)
 g.inventory.give("timber",2)
 g.forge.enqueue(false)
 g.forge.tick(g,53.5)
 for i in 600:
  await physics_frame
  g.forge.tick(g,1./60.)
  if not rec.queued: break
 await create_timer(1.35).timeout
 g.resume_play()
 sound.cook("mash",p+Vector3.UP)
 await create_timer(1.2).timeout
 sound.cook("seared",p+Vector3.UP)
 await create_timer(1.95).timeout
 sound.cook("stew",p+Vector3.UP)
 await create_timer(4.05).timeout
 sound.squeeze(p+Vector3.UP*.7)
 await create_timer(3.).timeout
 capture.set_recording_active(false)
 var recording=capture.get_recording()
 assert(recording.save_to_wav(path)==OK)
 print("PASS Godot workshop mix ",recording.get_length()," s")
 AudioServer.remove_bus(bus)
