extends SceneTree
# Run headless. Supply an optional WAV path after -- for a construction-only mix.
var g
var b
var sound

func _initialize():
 run.call_deferred()

func expect_one(previous,id):
 assert(sound.next_voice==(previous+1)%sound.voices.size())
 assert(sound.voices[sound.next_voice-1].stream.resource_name==id)

func input(button):
 var e
 if button==KEY_E:
  e=InputEventKey.new()
  e.keycode=KEY_E
 else:
  e=InputEventMouseButton.new()
  e.button_index=button
 e.pressed=true
 g.diagnostic=false
 g._input(e)
 g.diagnostic=true

func run():
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 b=g.builder
 var audio=g.weather.Audio.new()
 g.weather.audio=audio
 g.weather.add_child(audio)
 sound=audio.construction
 var args=OS.get_cmdline_user_args()
 if not args.is_empty():
  await record_demo(args[0])
 else:
  await verify(audio)
 g.queue_free()
 await process_frame
 await create_timer(.25).timeout
 quit()

func verify(audio):
 var picks=["Stone-A","Log-C","Plank-A","Bark-C","Brace-C","Sheet-B","Furniture-C","Station-C",
  "WoodOpen-B","WoodClose-B","IronOpen-A","IronClose-A","PullWood-C","PullStone-B","PullIron-A","Blocked-C"]
 assert(sound.CLIPS.size()==picks.size())
 for id in picks:
  var clip=sound.CLIPS[id.get_slice("-",0)]
  assert(clip.resource_name==id and not clip.stereo and clip.mix_rate==48000)
  assert(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and clip.get_length()>.2)
 var examples={"Stone":["foundation","stone_steps","wide_stone_steps"],"Log":["pillar","beam","wall","pen_frontier_pair"],
  "Plank":["stairs","floor","plank_wall","gable"],"Bark":["roof_eave","roof","roof_inner"],
  "Brace":["outpost_window","pen_outpost_single","outpost_beam"],"Sheet":["outpost_roof_outer","outpost_eave"],
  "Furniture":["chair","workbench","bed","large_chest"],"Station":["forge","outpost_range","core"]}
 for kind in examples:
  for id in examples[kind]: assert(sound.placement(b.piece_def(id))==kind,id)
 for d in b.PIECES:
  assert(sound.placement(d) in examples,d.id)
  assert(sound.removal(d) in ["PullWood","PullIron","PullStone"],d.id)
 print("PASS 16 construction picks and ",b.PIECES.size()," build piece mappings")
 var p=g.world.ground(0.,8.)+Vector3.UP*.30
 b.place_piece("foundation",p,0.)
 b.deserialize(b.serialize())
 await physics_frame
 g.set_player_pos(p+Vector3(2.,.1,3.5))
 g.yaw=0.
 g.pitch=-.55
 g.update_camera()
 g.building=true
 b.select_piece(0)
 g.bag[1]=0
 for i in 5: g.find_target()
 assert(not g.valid_site and sound.next_voice==0 and not sound.knock.playing)
 input(KEY_E)
 assert(sound.knock.playing and b.pieces.size()==1 and sound.next_voice==0)
 sound.silence()
 g.bag[1]=4
 g.find_target()
 assert(g.valid_site,b.preview_reason)
 input(MOUSE_BUTTON_LEFT)
 expect_one(0,"Stone-A")
 assert(b.pieces.size()==2 and g.bag[1]==0 and sound.voices[0].position==b.pieces.back().pos)
 b.aim_dismantle=b.pieces.back()
 input(MOUSE_BUTTON_RIGHT)
 expect_one(1,"PullStone-B")
 assert(g.bag[1]==4 and b.pieces.size()==1)
 input(MOUSE_BUTTON_RIGHT)
 assert(sound.next_voice==2)
 await process_frame
 await physics_frame
 input(KEY_E)
 expect_one(2,"Stone-A")
 print("PASS silent previews and reload, rejected build, mouse and E placement, refund and repeated removal")
 var chest=b.place_piece("chest",p,0.)
 b.aim_dismantle=chest
 chest.stock[0]=["hide",1]
 input(MOUSE_BUTTON_RIGHT)
 assert(sound.next_voice==3 and chest in b.pieces)
 chest.stock[0]=null
 input(MOUSE_BUTTON_RIGHT)
 expect_one(3,"PullWood-C")
 b.aim_dismantle=b.place_piece("outpost_wall",p,0.)
 input(MOUSE_BUTTON_RIGHT)
 expect_one(4,"PullIron-A")
 b.clear_all()
 g.building=false
 b.set_ghost_visible(false)
 print("PASS full storage protected, timber and reinforced dismantling")
 for style in ["frontier","outpost"]:
  for size in ["single","pair"]:
   await gate_cycle(style,size)
 print("PASS both gate styles and widths, one sound per swing, silent during motion and restore")
 audio.volume=.33
 sound.play_at("Station",g.pos)
 assert(is_equal_approx(db_to_linear(sound.voices[sound.next_voice-1].volume_db),.33))
 sound.blocked()
 audio.quiet(true)
 var mark=sound.next_voice
 sound.play_at("Log",p)
 assert(sound.next_voice==mark and not sound.knock.playing)
 for v in sound.voices: assert(not v.playing)
 audio.quiet(false)
 sound.play_at("Log",p)
 sound.blocked()
 g.weather.restore(0.)
 assert(not sound.knock.playing)
 for v in sound.voices: assert(not v.playing)
 mark=sound.next_voice
 audio.volume=0.
 sound.blocked()
 sound.play_at("Log",p)
 assert(sound.next_voice==mark and not sound.knock.playing)
 print("PASS ambience volume, pause, world restore and mute")

func gate_cycle(style,size):
 var p=Vector3(1,70,6)
 var gate=b.place_piece("pen_"+style+"_"+size,p,0.)
 var prefix="Iron" if style=="outpost" else "Wood"
 g.set_player_pos(p+Vector3.BACK*2.)
 # Aim at the fixed hinge post so it remains in reach throughout the swing.
 var at=p+Vector3(-b.fences.width(gate.id)*.5,.75,0.)
 g.cam.look_at_from_position(at+Vector3.BACK*2.,at)
 await physics_frame
 assert(b.fences.aimed(g)==gate)
 var mark=sound.next_voice
 input(KEY_E)
 assert(gate.swing!=0)
 expect_one(mark,prefix+"Open-"+("B" if style=="frontier" else "A"))
 input(KEY_E)
 expect_one(mark,prefix+"Open-"+("B" if style=="frontier" else "A"))
 await gate.motion.finished
 mark=sound.next_voice
 input(KEY_E)
 assert(gate.swing==0)
 expect_one(mark,prefix+"Close-"+("B" if style=="frontier" else "A"))
 await gate.motion.finished
 assert(sound.voices[sound.next_voice-1].playing)
 mark=sound.next_voice
 b.deserialize(b.serialize())
 await physics_frame
 assert(sound.next_voice==mark)
 b.clear_all()
 await process_frame

func record_demo(path):
 var bus=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"Construction review")
 var capture=AudioEffectRecord.new()
 AudioServer.add_bus_effect(bus,capture)
 for v in sound.voices+[sound.knock]: v.bus="Construction review"
 var p=g.world.ground(0.,8.)
 g.set_player_pos(p+Vector3.BACK*2.5)
 g.yaw=0.
 g.pitch=-.35
 g.update_camera()
 await physics_frame
 capture.set_recording_active(true)
 for id in ["foundation","wall","stairs","roof","outpost_wall","outpost_roof","chest","forge"]:
  sound.play_at(sound.placement(b.piece_def(id)),p)
  await create_timer(.83).timeout
 for style in ["frontier","outpost"]:
  await gate_cycle(style,"pair")
  await create_timer(.95).timeout
 g.set_player_pos(p+Vector3.BACK*2.5)
 g.update_camera()
 for id in ["wall","foundation","outpost_roof"]:
  sound.play_at(sound.removal(b.piece_def(id)),p)
  await create_timer(.98).timeout
 sound.blocked()
 await create_timer(.7).timeout
 capture.set_recording_active(false)
 var recording=capture.get_recording()
 assert(recording.save_to_wav(path)==OK)
 print("PASS construction review ",recording.get_length()," s")
 AudioServer.remove_bus(bus)
