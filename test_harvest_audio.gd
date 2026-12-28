extends SceneTree
# Run with --headless --script res://test_harvest_audio.gd
var g
var sound

func _initialize():
 run.call_deferred()

func last_id():
 return sound.voices[sound.next_voice-1].stream.resource_name

func hold(on):
 var key=InputEventKey.new()
 key.physical_keycode=KEY_E
 key.keycode=KEY_E
 key.pressed=on
 Input.parse_input_event(key)
 Input.flush_buffered_events()

func wait_for_release():
 # On a slow startup frame SceneTree timers run before that frame's
 # tweens. Observe the 60 ms fade after the tween has had its turn.
 await create_timer(.15).timeout
 await process_frame

func run():
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 var w=g.world
 var audio=g.weather.Audio.new()
 g.weather.audio=audio
 g.weather.add_child(audio)
 sound=audio.harvesting
 assert(sound.WIRE.resource_name=="Cutter-B" and sound.WIRE.loop_mode==AudioStreamWAV.LOOP_FORWARD)
 assert(sound.CLIPS.size()==14)
 for clip in sound.CLIPS.values():
  assert(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and clip.mix_rate==48000 and not clip.stereo)
 var args=OS.get_cmdline_user_args()
 if not args.is_empty():
  await record_demo(args[0])
  return
 var rock=w.harvestables.filter(func(h):return h.kind=="rock")[0]
 g.set_player_pos(rock.pos+Vector3.BACK*2.)
 g.update_camera()
 g.harvest_target=rock
 g.harvest_hit=rock.pos
 hold(true)
 g.update_harvest(.1)
 assert(sound.wire.playing and g.beam.visible)
 hold(false)
 g.update_harvest(.1)
 await wait_for_release()
 assert(not sound.wire.playing and sound.next_voice==0)
 hold(true)
 for i in 28:
  g.update_harvest(.05)
  await create_timer(.054).timeout
  if i<26: assert(sound.wire.playing)
 hold(false)
 await wait_for_release()
 assert(rock.taken and last_id()=="Stone-C" and not sound.wire.playing,str([rock.taken,g.harvest_progress,sound.wire.playing]))
 g.complete_harvest(rock)
 assert(sound.next_voice==1)
 print("PASS Hot Wire loop, interruption, release and single stone break")
 var tree=w.harvestables.filter(func(h):return h.kind=="tree")[0]
 g.set_player_pos(tree.pos+Vector3.BACK*2.)
 g.complete_harvest(tree)
 assert(last_id()=="Trunk-A" and w.timber.falls.size()==1)
 for i in 150:
  if w.timber.falls.is_empty(): break
  await physics_frame
 assert(last_id()=="Impact-C" and sound.next_voice==3)
 var piece=w.timber.logs[0]
 g.complete_harvest(piece)
 assert(last_id()=="Log-C")
 g.complete_harvest(w.timber.stumps[tree.id])
 assert(last_id()=="Stump-C")
 print("PASS separate trunk, contact, log and stump cues")
 var fruit=g.food.plants.filter(func(p): return not p.taken and p.type==3)[0]
 g.set_player_pos(fruit.root.position)
 g.update_camera()
 g.interact()
 assert(fruit.taken and last_id()=="Plant-C")
 for kind in [1,0,2]:
  var node=w.nodes.filter(func(n):return n.type==kind)[0]
  g.set_player_pos(node.root.position)
  g.update_camera()
  var mark=sound.next_voice
  g.interact()
  assert(node.taken)
  assert(sound.next_voice==(mark+int(kind==1))%sound.voices.size())
 var c=g.creatures.spawn("fleetling",g.pos+Vector3.FORWARD)
 c.state="dead"
 g.carcass=c
 g.work_on_target(.25,true)
 assert(last_id()=="Plant-C")
 g.work_on_target(3.,true)
 assert(last_id()=="Hide-C")
 g.work_on_target(3.,true)
 assert(last_id()=="Butcher-B")
 c=g.creatures.spawn("shardback",g.pos+Vector3.FORWARD)
 c.state="dead"
 g.carcass=c
 g.work_on_target(4.,true)
 assert(last_id()=="Shell-A")
 g.carcass=null
 g.strider.state="dead"
 g.strider.p=g.pos+g.aim*2.
 g.strider.relay=true
 g.work_on_target(6.1,true)
 assert(last_id()=="Hide-C")
 g.work_on_target(6.1,true)
 assert(last_id()=="Butcher-B")
 print("PASS plant gathering, interrupted work, hide, shell, meat and Strider stages")
 w.rescued=true
 g.set_player_pos(w.ground(822.,28.))
 var wild=w.wilds
 var tile=wild.tiles[wild.cell(Vector2(822.,28.))]
 var inv=g.inventory
 for item in [tile.blackstone[0],tile.deposits[0]]:
  var before=sound.next_voice
  inv.slots.fill(["stone",50])
  inv.publish()
  g.complete_harvest(item)
  assert(not item.taken and before==sound.next_voice)
  inv.slots.fill(null)
  inv.publish()
  g.complete_harvest(item)
  assert(last_id()==("Ore-C" if item.kind=="ore" else "Blackstone-A"))
  assert(sound.voices[sound.next_voice-1].global_position.is_equal_approx(g.to_global(item.pos)))
  g.complete_harvest(item)
  assert(item.taken and sound.next_voice==(before+1)%sound.voices.size())
 var expected={"mycelium_fiber":"Fiber-B","glowcap":"Glowcap-C","spore_powder":"Powder-C",
  "resin":"Shell-A","hardcap":"Shell-A","spore_leather":"Hide-C"}
 for id in expected:
  var sample={"id":id,"key":"test/"+id,"pos":g.pos,"amount":1,"group":null,"taken":false}
  var before=sound.next_voice
  inv.slots.fill(["stone",50])
  inv.publish()
  wild.cap.collect(g,sample)
  assert(not sample.taken and sound.next_voice==before)
  inv.slots.fill(null)
  inv.publish()
  wild.cap.collect(g,sample)
  wild.cap.collect(g,sample)
  assert(last_id()==expected[id] and sound.next_voice==(before+1)%sound.voices.size())
 print("PASS Blackstone, alloy, fiber, glowcap, spores, origin shift, full packs and duplicate pickups")
 var cinder=tile.trees[0]
 g.complete_harvest(cinder)
 assert(last_id()=="Trunk-A")
 for i in 185:
  if w.timber.falls.is_empty(): break
  await physics_frame
 assert(last_id()=="Impact-C")
 var stump=w.timber.stumps[cinder.key]
 inv.slots.fill(["stone",50])
 inv.publish()
 g.complete_harvest(stump)
 assert(not stump.taken and last_id()=="Impact-C")
 inv.slots.fill(null)
 inv.publish()
 g.complete_harvest(stump)
 assert(stump.taken and last_id()=="Stump-C")
 print("PASS Cinderwood contact, full pack and stump")
 sound.cutting(true,.72)
 sound.cutting(false,.72)
 sound.cutting(true,.72)
 await create_timer(.15).timeout
 assert(sound.wire.playing)
 g.weather.restore(0.)
 assert(not sound.wire.playing)
 sound.cutting(true,.72)
 audio.quiet(true)
 assert(not sound.wire.playing)
 for v in sound.voices: assert(not v.playing)
 audio.quiet(false)
 audio.volume=0.
 sound.cutting(true,0.)
 sound.strike("impact",g.pos)
 assert(not sound.wire.playing)
 for v in sound.voices: assert(not v.playing)
 print("PASS harvesting pause and mute")
 g.queue_free()
 await process_frame
 await create_timer(.25).timeout
 quit()

# Optional argument after -- is an output WAV. Route only the harvesting
# players to the recorder, leaving the game's ambience and score out.
func record_demo(path):
 var bus=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"Harvest review")
 var capture=AudioEffectRecord.new()
 AudioServer.add_bus_effect(bus,capture)
 for v in sound.voices+[sound.wire]: v.bus="Harvest review"
 var w=g.world
 var tree=w.harvestables.filter(func(h):return h.kind=="tree")[0]
 var rock=w.harvestables.filter(func(h):return h.kind=="rock")[0]
 g.set_player_pos(tree.pos+Vector3.BACK*2.)
 g.update_camera()
 await physics_frame
 capture.set_recording_active(true)
 await cut_demo(tree,tree.pos)
 while not w.timber.falls.is_empty(): await physics_frame
 await create_timer(1.35).timeout
 var log_piece=w.timber.logs[0]
 await cut_demo(log_piece,log_piece.body.position)
 await create_timer(.9).timeout
 await cut_demo(w.timber.stumps[tree.id],tree.pos)
 await create_timer(1.1).timeout
 await cut_demo(rock,rock.pos)
 await create_timer(1.25).timeout
 w.rescued=true
 g.set_player_pos(w.ground(822.,28.))
 var ore=w.wilds.tiles[w.wilds.cell(Vector2(822.,28.))].deposits[0]
 await cut_demo(ore,ore.pos)
 await create_timer(1.15).timeout
 capture.set_recording_active(false)
 var recording=capture.get_recording()
 assert(recording.save_to_wav(path)==OK)
 print("PASS Godot harvesting mix ",recording.get_length()," s")
 AudioServer.remove_bus(bus)
 g.queue_free()
 await process_frame
 await create_timer(.25).timeout
 quit()

func cut_demo(item,point):
 g.set_player_pos(point+Vector3.BACK*2.)
 g.update_camera()
 g.harvest_target=item
 g.harvest_hit=point
 var e=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.pressed=true
 Input.parse_input_event(e)
 Input.flush_buffered_events()
 for i in 240:
  await physics_frame
  g.update_harvest(1./60.)
  if item.taken: break
 assert(item.taken)
 e=e.duplicate()
 e.pressed=false
 Input.parse_input_event(e)
 Input.flush_buffered_events()
