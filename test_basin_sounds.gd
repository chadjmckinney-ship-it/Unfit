extends SceneTree
# --headless --script res://test_basin_sounds.gd
# Optionally pass a WAV path after -- for an accelerated listening tour.
var g
var s
var audio
var basin

func _initialize():
 run.call_deferred()

func run():
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 s=g.weather
 audio=s.Audio.new()
 s.add_child(audio)
 s.audio=audio
 basin=audio.basin
 await physics_frame
 var args=OS.get_cmdline_user_args()
 if args.is_empty(): await verify()
 else: await listen(args[0])
 g.queue_free()
 await process_frame
 await create_timer(.5).timeout
 quit()

func place(index):
 var land=g.world.land
 var p=land.places[land.LABELS[index]]
 assert(land.dominant(land.weights(p))==index)
 g.set_player_pos(g.world.ground(p.x,p.y))
 g.update_camera()
 g.shelter=g.builder.shelter_state(g.pos)
 s.sample(g.elapsed)
 assert(s.zone>.99)
 audio.mix(s,0.)

func advance(seconds):
 for i in roundi(seconds*20.):
  g.elapsed+=.05
  audio.mix(s,.05)

func verify():
 var picks=["Breeze-C","Canopy-B","Ridge-C","Insects-C","Air-C","Chorus-C",
  "Grass-A","Creak-A","Call-B","Scree-A","Echo-B","Thunder-B"]
 for id in picks:
  var key=id.get_slice("-",0).to_lower()
  var player=basin.beds.get(key,basin.voices.get(key,audio.players.thunder))
  var clip=player.stream
  assert(clip.resource_name==id and clip.mix_rate==48000 and not clip.stereo)
  assert(clip.format==AudioStreamWAV.FORMAT_16_BITS)
  if key in basin.beds:
   assert(clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and clip.loop_begin==0)
   assert(clip.loop_end==clip.data.size()/2 and clip.get_length()==16.)
  else: assert(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED)
 g.elapsed=300.
 g.day=1.
 place(0)
 advance(3.)
 var wind=basin.beds.breeze
 assert(wind.playing and basin.beds.insects.playing and not basin.beds.chorus.playing)
 var gain=db_to_linear(wind.volume_db)
 assert(gain>.05 and gain<.2 and audio.targets.wind==0.)
 wind.seek(15.8)
 await create_timer(.55).timeout
 assert(wind.playing and wind.get_playback_position()<1.)
 s.sheltered=true
 advance(3.)
 assert(absf(db_to_linear(wind.volume_db)/gain-.24)<.01)
 s.sheltered=false
 basin.waits.grass=0.
 audio.mix(s,.05)
 await physics_frame
 await physics_frame
 assert(basin.voices.grass.playing)
 audio.quiet(true)
 assert(wind.stream_paused and basin.voices.grass.stream_paused)
 var delay=basin.waits.duplicate()
 audio.mix(s,.1)
 assert(delay==basin.waits)
 audio.quiet(false)
 assert(not wind.stream_paused and not basin.voices.grass.stream_paused)
 place(1)
 advance(2.)
 assert(basin.beds.canopy.playing and basin.beds.canopy.volume_db>wind.volume_db)
 basin.waits.call=0.
 basin.waits.creak=0.
 s.rain=1.
 advance(3.)
 assert(basin.waits.call==0. and basin.waits.creak>0. and not basin.beds.insects.playing)
 s.rain=0.
 advance(.1)
 assert(basin.waits.call>0.)
 g.day=.5
 advance(1.)
 assert(basin.beds.air.playing and basin.beds.canopy.playing)
 g.day=0.
 basin.waits.echo=0.
 advance(3.)
 assert(basin.waits.echo>0. and basin.beds.chorus.playing and not basin.beds.insects.playing)
 place(2)
 basin.waits.scree=0.
 advance(2.)
 assert(basin.beds.ridge.playing and basin.waits.scree>0.)
 s.storm=1.
 s.update_lightning(170.)
 var bolt=171.+s.roll(10,21)*10.
 s.update_lightning(bolt+.01)
 assert(s.thunder_at>bolt and not audio.players.thunder.playing)
 s.update_lightning(s.thunder_at+.01)
 assert(audio.players.thunder.playing)
 s.zone=0.
 audio.mix(s,.05)
 assert(not audio.players.thunder.playing and basin.waits.is_empty())
 for p in basin.beds.values()+basin.voices.values(): assert(not p.playing)
 place(0)
 advance(1.)
 audio.volume=0.
 audio.mix(s,.05)
 assert(basin.waits.is_empty() and not basin.beds.air.playing)
 audio.volume=.72
 advance(.1)
 audio.thunder(false)
 s.restore(0.)
 assert(basin.waits.is_empty() and not audio.players.thunder.playing)
 print("PASS all 12 Basin picks, seeded terrain, loop, shelter, pause, rain, dusk, night, lightning, exit, mute and restore")

func listen(path):
 var recorder=AudioEffectRecord.new()
 AudioServer.add_bus_effect(0,recorder)
 g.elapsed=310.
 g.day=1.
 place(0)
 var previous=0.
 var start=Time.get_ticks_msec()
 var stage=0
 recorder.set_recording_active(true)
 while previous<47.:
  await process_frame
  var t=(Time.get_ticks_msec()-start)*.001
  var dt=t-previous
  previous=t
  g.elapsed+=dt
  # Skip quiet waits for review. The game spaces these sounds much farther apart.
  if stage==0 and t>2.:
   basin.waits.grass=0.
   stage+=1
  if stage==1 and t>8.:
   place(1)
   basin.waits.creak=1.6
   basin.waits.call=4.8
   stage+=1
  if stage==2 and t>18.:
   place(2)
   basin.waits.scree=1.7
   stage+=1
  if stage==3 and t>24.:
   audio.thunder(false)
   stage+=1
  s.rain=smoothstep(21.,24.,t)*(1.-smoothstep(31.,35.,t))
  s.flurry=.1+.7*s.rain
  g.day=1.-smoothstep(33.,37.,t)
  if stage==4 and t>36.:
   place(0)
   basin.waits.echo=2.5
   stage+=1
  audio.mix(s,dt)
 recorder.set_recording_active(false)
 var recording=recorder.get_recording()
 assert(recording.save_to_wav(path)==OK)
 print("PASS Godot Basin recording ",recording.get_length()," s")
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
