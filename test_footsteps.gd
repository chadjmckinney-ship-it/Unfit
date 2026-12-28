extends SceneTree
# Run with --headless --script res://test_footsteps.gd
func _initialize():
 run.call_deferred()

func run():
 var g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.begin()
 var w=g.world
 var audio=g.weather.Audio.new()
 g.weather.audio=audio
 g.weather.add_child(audio)
 var steps=audio.footsteps
 # Isolate actual step output from the ambient and boss players.
 var bus=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"Test steps")
 var capture=AudioEffectCapture.new()
 capture.buffer_length=5.
 AudioServer.add_bus_effect(bus,capture)
 for v in steps.voices: v.bus="Test steps"
 var chosen={"Grass":"AA","Dirt":"AA","Stone":"CA","Timber":"BA","Mud":"BB","Water":"CC"}
 for key in chosen:
  for fast in [0,1]:
   var bank=steps.BANK[key.to_lower()][fast]
   assert(bank.streams_count==4 and bank.playback_mode==AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS)
   for i in 4:
    var clip=bank.get_stream(i)
    assert(clip.resource_name=="%s-%s-%s-%d"%[key,chosen[key][fast],"Sprint" if fast else "Walk",i+1])
    assert(not clip.stereo and clip.mix_rate==48000 and clip.get_length()>.08)
    assert(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED)
 print("PASS all 48 player footfalls match the soundboard picks")
 assert(steps.terrain(w,Vector3.ZERO,0.)=="dirt")
 assert(steps.terrain(w,Vector3(0,0,35),0.)=="grass")
 assert(steps.terrain(w,Vector3(0,0,35),.39)=="mud")
 var rock=w.land.places["Rocky highlands"]
 assert(steps.terrain(w,w.ground(rock.x,rock.y),1.)=="stone")
 # Force a pool on a streamed tile and check both sides of its shoreline.
 var wild=w.wilds
 var cell=Vector2i(3,0)
 var pool=Vector3(cell.x*wild.TILE,0,0)
 w.rescued=true
 g.set_player_pos(pool)
 var tile=wild.tiles[cell]
 var center=10*(wild.CELLS+1)+10
 var original=tile.water.duplicate()
 tile.water.fill(0.)
 tile.water[center]=1.
 assert(steps.terrain(w,pool,0.)=="water")
 assert(steps.terrain(w,pool+Vector3.RIGHT*6.,0.)=="mud")
 var bridge=pool+Vector3.UP*(tile.verts[center].y+5.)
 g.builder.place_piece("floor",bridge,0.)
 g.set_player_pos(bridge)
 await physics_frame
 await physics_frame
 assert(steps.surface(g)=="timber")
 tile.water=original
 var deck=Vector3(0,8,35)
 g.set_player_pos(deck+Vector3.UP*.03)
 for i in 7:
  g.builder.place_piece("floor" if i<3 else "foundation",deck+Vector3.RIGHT*2.*i,0.)
 g.builder.place_piece("wall",deck+Vector3.RIGHT*12.9,PI/2.)
 await physics_frame
 await physics_frame
 for i in 12:
  await physics_frame
  g.move_player(1./60.,Vector3.ZERO,false)
 assert(g.player.is_on_floor() and steps.next_voice==0)
 var strikes=[]
 for i in 150:
  await physics_frame
  var before=steps.next_voice
  g.move_player(1./60.,Vector3.RIGHT,i>=60)
  if steps.next_voice==before: continue
  var voice=steps.voices[before]
  assert(voice.playing)
  assert(is_equal_approx(voice.volume_db,linear_to_db(.72)-8.))
  assert(voice.stream==steps.BANK[steps.last_surface][int(i>=60)])
  strikes.append([i,steps.last_surface])
 print("Ground contacts ",strikes)
 assert(strikes.size()==6 and strikes[0][1]=="timber" and strikes[-1][1]=="stone")
 assert(abs(strikes[1][0]-strikes[0][0]-31)<=1)
 assert(abs(strikes[-1][0]-strikes[-2][0]-19)<=1)
 if not "--fixed-fps" in OS.get_cmdline_args():
  var peak=0.
  for frame in capture.get_buffer(capture.get_frames_available()):
   peak=maxf(peak,absf(frame.x))
  print("Footstep bus peak ",linear_to_db(peak)," dBFS")
  assert(peak>.02 and peak<.31)
 AudioServer.remove_bus(bus)
 var count=steps.next_voice
 for i in 40:
  await physics_frame
  g.move_player(1./60.,Vector3.RIGHT,true)
  assert(steps.next_voice==count,"Walking into a wall should be quiet")
 g.player.velocity.y=5.9
 for i in 24:
  await physics_frame
  g.move_player(1./60.,Vector3.LEFT,true)
  assert(not g.player.is_on_floor() and steps.next_voice==count)
 for i in 55:
  await physics_frame
  g.move_player(1./60.,Vector3.ZERO,false)
 assert(g.player.is_on_floor())
 g.combat.dodging=.1
 steps.advance(g,1.,true,8.,.72)
 g.combat.dodging=0.
 steps.advance(g,1.,false,4.5,0.)
 assert(steps.next_voice==count)
 steps.advance(g,1.,false,4.5,.72)
 assert(steps.voices[count].playing)
 audio.quiet(true)
 for voice in steps.voices: assert(not voice.playing)
 print("PASS terrain, rain, pools, bridge, origin shift, movement cadence, -8 dB, blocked, airborne, dodge, mute and pause")
 g.queue_free()
 await process_frame
 await create_timer(.2).timeout
 quit()
