extends SceneTree
# Run with --headless --script res://test_basin_rain.gd. Normal headless
# weather tests skip sound, so explicitly attach the live ambience mixer.
func _initialize():
 run.call_deferred()

func run():
 var g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 var s=g.weather
 var audio=s.Audio.new()
 s.add_child(audio)
 var a=audio.players.rain
 var b=audio.players.roof
 for p in [a,b]:
  var clip=p.stream
  assert(clip.stereo and clip.mix_rate==48000 and clip.format==AudioStreamWAV.FORMAT_16_BITS)
  assert(clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and clip.loop_begin==0)
  assert(clip.loop_end==clip.data.size()/4 and p.playing)
 assert(is_equal_approx(a.stream.get_length(),28.3))
 assert(is_equal_approx(b.stream.get_length(),27.35))
 var base=g.world.ground(0.,35.)
 g.set_player_pos(base)
 g.builder.place_piece("floor",base+Vector3.UP*2.5,0.)
 await physics_frame
 await physics_frame
 s.released=0.
 var slot=1
 while s.front(slot)!=5: slot+=1
 var when=slot*s.SLOT+88.
 g.shelter=g.builder.shelter_state(base+Vector3.RIGHT*5.)
 s.sample(when)
 audio.mix(s,0.)
 assert(not g.shelter.roof and s.rain==1. and audio.targets.rain==1. and audio.targets.roof==0.)
 g.shelter=g.builder.shelter_state(base)
 assert(g.shelter.roof and not g.shelter.sheltered)
 s.sample(when)
 transition(audio,s,.57)
 assert(audio.targets.rain>.6 and audio.targets.roof>.7)
 g.builder.place_piece("wall",base+Vector3.FORWARD,0.)
 g.builder.place_piece("wall",base+Vector3.BACK,PI)
 await physics_frame
 await physics_frame
 g.shelter=g.builder.shelter_state(base)
 assert(g.shelter.sheltered)
 s.sample(when)
 transition(audio,s,1.)
 assert(audio.targets.rain<.12 and audio.targets.roof>.99)
 audio.thunder(true)
 assert(audio.players.thunder.playing and a.playing and b.playing)
 audio.quiet(true)
 assert(a.stream_paused and b.stream_paused)
 audio.quiet(false)
 assert(not a.stream_paused and not b.stream_paused)
 g.shelter=g.builder.shelter_state(base+Vector3.RIGHT*9.)
 s.sample(when)
 transition(audio,s,0.)
 for intensity in [.39,.85,0.]:
  s.rain=intensity
  audio.mix(s,.05)
  assert(is_equal_approx(audio.targets.rain,intensity) and audio.targets.roof==0.)
 s.zone=0.
 s.rain=1.
 audio.mix(s,.05)
 assert(audio.targets.rain==0. and audio.targets.roof==0.)
 for p in [a,b]: p.seek(p.stream.get_length()-.1)
 await create_timer(.55).timeout
 for p in [a,b]: assert(p.playing and p.get_playback_position()<1.)
 print("PASS stereo rain: open ground, overhang, enclosed cabin, exit, thunder, pause, intensity and biome boundary")
 g.queue_free()
 await process_frame
 await create_timer(.2).timeout
 quit()

func transition(audio,s,destination):
 var start=audio.rain_cover
 for i in 40:
  var previous=audio.rain_cover
  audio.mix(s,.05)
  assert(absf(audio.rain_cover-previous)<=.03001)
  assert(is_equal_approx(Vector2(audio.targets.rain,audio.targets.roof).length(),1.))
  if i==0: assert(audio.rain_cover!=start and audio.rain_cover!=destination)
 assert(is_equal_approx(audio.rain_cover,destination))
