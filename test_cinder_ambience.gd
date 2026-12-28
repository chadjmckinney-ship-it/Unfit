extends RefCounted

const Forest=preload("res://cinder_ambience.gd")

static func verify(g):
 var s=g.weather
 var b=s.bloom
 var cap=g.world.wilds.cap
 var body={"awake":1.,"spent":0.,"heart":1.,"caps":Vector3.ONE,"lungs":-1.}
 var forest=Forest.new()
 var root=Node3D.new()
 s.add_child(root)
 forest.setup(root)
 for id in Forest.TRACKS:
  var track=forest.beds[id].stream
  assert(track.loop and track.loop_offset==0.)
  assert(is_equal_approx(track.get_length(),148. if id=="canopy" else 21.55))
 assert(not forest.voices.has("bubbles") and not forest.voices.has("glass"))
 assert(not "drips" in s.Audio.CHANNELS)
 for id in forest.EVENTS:
  var sample=forest.voices[id].stream
  assert(sample==Forest.Sounds.sample_for(id) and sample.get_length()>1.)
  var pcm=sample.data
  var level=0
  for i in range(0,pcm.size(),2): level=maxi(level,absi(pcm.decode_s16(i)))
  assert(level>3000 and level<32500)
 var normal=forest.mix(s,.05,1.,.72)
 assert(normal==1. and is_equal_approx(forest.mix(s,.05,.24,.72),.24))
 var saved=cap.garden
 cap.garden=0.
 for id in forest.waits: forest.waits[id]=0.
 forest.mix(s,.01,1.,1.)
 assert(forest.waits.flex>0. and forest.waits.trill==0.)
 forest.pause(true)
 assert(forest.muted) # 3D streams start at the next physics frame.
 var hold=forest.waits.flex
 forest.mix(s,1.,1.,1.)
 assert(forest.waits.flex==hold)
 forest.pause(false)
 cap.garden=1.
 forest.mix(s,.01,1.,1.)
 assert(forest.waits.trill>0.)
 # Cross the boundary with both sides audible, then leave the biome.
 for i in 21:
  cap.garden=i/20.
  var levels=Forest.levels(cap.garden)/Vector2(Forest.CANOPY_GAIN,Forest.GARDEN_GAIN)
  assert(is_equal_approx(levels.length_squared(),1.))
  assert(is_equal_approx(levels.y*levels.y,cap.garden))
  forest.mix(s,.05,1.,.72)
 cap.garden=saved
 forest.reset()
 forest.mix(s,.05,1.,0.)
 var delay=forest.waits.duplicate()
 forest.mix(s,2.,1.,0.)
 assert(forest.waits==delay)
 for p in forest.beds.values(): assert(not p.playing)
 var prev=1.
 for i in 90:
  s.veil.update(.05,9.,body)
  b.tick(s,cap,.05)
  assert(b.storm_front==1.)
  assert(b.strength<=prev and prev-b.strength<.045 and b.storm_dose==0.)
  prev=b.strength
 assert(b.strength==0. and b.night==0. and forest.mix(s,.05,1.,1.)==0.)
 var t=g.elapsed
 g.elapsed=b.start+b.duration+6.
 b.tick(s,cap,.05)
 assert(b.storm_front==0. and b.depth_fog and b.strength==0.)
 g.elapsed=t
 b.tick(s,cap,.05)
 body.spent=1.
 for i in 145:
  s.veil.update(.05,9.,body)
  b.tick(s,cap,.05)
  assert(b.strength>=prev and b.strength-prev<.035)
  if s.veil.progress>0.: assert(b.strength==0.)
  prev=b.strength
 assert(b.strength==1. and b.night==1. and forest.mix(s,.05,1.,1.)==1.)
 s.veil.reset()
 cap.density=0.
 assert(forest.mix(s,.05,1.,1.)==0. and forest.waits.is_empty())
 for p in forest.beds.values(): assert(not p.playing)
 root.free()
 s.tick(0.)
 print("PASS Canopy and quiet Garden loops, crossfade, shelter, pause, night, smooth storm handoff and return")

# Optional local playback captures. Record only the game's own output on a
# dummy audio driver. The diagnostic world never touches a player slot.
static func listen(g,forecast):
 g.select_world("ASH",g.world.Layout.VERSION,true)
 g.begin()
 g.hud.hide()
 g.combat.view.hide()
 var s=g.weather
 var w=g.world
 var cap=w.wilds.cap
 var out=OS.get_environment("LANDING_CAPTURES")
 assert(g.diagnostic and s.audio and not out.is_empty())
 var storm=forecast.call(s)[0]
 var den=w.wilds.distress.dens[1].p
 var effect=AudioEffectRecord.new()
 AudioServer.add_bus_effect(0,effect)
 var place=Vector2(804.38,161.32)
 for x in range(660,1150,5):
  var p=Vector2(x,161.)
  var f=cap.field(w.wilds,p)
  if f.x>.96 and f.y<.01:
   place=p
   break
 if "--crossfade" in OS.get_cmdline_user_args():
  await crossing(g,place,effect,out)
  AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
  return
 var film="--arena-film" in OS.get_cmdline_user_args()
 var frames=out+"/Frames"
 if film: DirAccess.make_dir_recursive_absolute(frames)
 var labels=[] if film else ["Canopy","Gardens","Night"]
 if is_instance_valid(g.get("mother")):
  labels.append("Mother")
 elif film:
  push_warning("Arena footage needs the animated Old Mother Cap encounter")
 for label in labels:
  var t0=380.
  var length=12.
  if label=="Gardens" or label=="Night":
   place=Vector2(377.,468.)
   if label=="Night": t0=1450.
  if label=="Mother":
   place=den+Vector2(0,-9.)
   t0=storm
   length=21. if film else 17.
  g.set_player_pos(w.ground(place.x,place.y))
  g.yaw=PI if label=="Mother" else 0.
  if film:
   g.pitch=.46
   g.cam.fov=89.
  g.update_camera()
  while not w.wilds.pending.is_empty(): await g.get_tree().process_frame
  g.elapsed=t0
  g.day=g.Clock.sunlight(t0)
  w.set_day(g.day)
  s.audio.forest.reset()
  s.tick(0.)
  if label=="Mother":
   assert(s.bloom.strength>.5 and s.bloom.hush==0.)
   g.mother.tick(.03)
   assert(is_instance_valid(g.mother.body))
  print("LISTEN ",label," at ",g.pos," density ",cap.density," garden ",cap.garden," storm ",s.bloom.strength)
  for i in 25: await g.get_tree().process_frame
  if label=="Canopy":
   var forest=s.audio.forest
   forest.waits.flex=0.
   s.tick(.01)
   await g.get_tree().physics_frame
   await g.get_tree().physics_frame
   assert(forest.voices.flex.playing)
   s.audio.quiet(true)
   assert(forest.voices.flex.stream_paused and forest.beds.canopy.stream_paused)
   s.audio.quiet(false)
   assert(not forest.voices.flex.stream_paused and not forest.beds.canopy.stream_paused)
   print("PASS spatial pause and resume during playback")
  var stamps=FileAccess.open(frames+"/time.txt",FileAccess.WRITE) if film else null
  var frame=0
  var began=Time.get_ticks_msec()
  var elapsed=0.
  var called=false
  var returned=false
  var step=0
  effect.set_recording_active(true)
  while elapsed<length:
   await g.get_tree().process_frame
   var next=(Time.get_ticks_msec()-began)*.001
   var dt=next-elapsed
   elapsed=next
   g.elapsed=t0+elapsed
   w.set_day(g.day)
   if label=="Mother":
    if elapsed>3. and not called:
     g.mother.wake()
     called=true
    if elapsed>9. and not returned:
     if film: g.mother.fold()
     else: g.mother.calm()
     returned=true
    g.mother.tick(dt)
    if film:
     s.veil.slam.tick(g,g.mother.body,dt)
     g.update_camera()
   s.tick(dt)
   if film:
    assert(w.env.fog_mode==Environment.FOG_MODE_DEPTH and w.env.fog_density>.85)
    await RenderingServer.frame_post_draw
    var img=g.get_viewport().get_texture().get_image()
    assert(img.save_jpg(frames+"/%04d.jpg"%frame,.94)==OK)
    stamps.store_line(str(elapsed))
    frame+=1
   if elapsed>=step:
    print(label," ",step," wind ",snappedf(s.bloom.wind,.01)," hush ",snappedf(s.bloom.hush,.01)," veil ",snappedf(s.veil.strength,.01))
    step+=1
  if stamps: stamps.close()
  effect.set_recording_active(false)
  var wave=effect.get_recording()
  assert(wave and wave.get_length()>1.)
  var name="Arena" if film else label
  assert(wave.save_to_wav(out+"/"+name+".wav")==OK)
  print("RECORDED ",label," ",wave.get_length())
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)

# Short field recording on a real habitat boundary. Let each recording
# wrap once during playback, including the previously silent Canopy tail.
static func crossing(g,place,effect,out):
 var w=g.world
 var s=g.weather
 var cap=w.wilds.cap
 var forest=s.audio.forest
 var start=Vector2.ZERO
 var finish=Vector2.ZERO
 for j in 90:
  if finish!=Vector2.ZERO: break
  var last_wood=Vector2.ZERO
  for i in 120:
   var p=place+Vector2(i*3.-180.,j*4.)
   var f=cap.field(w.wilds,p)
   if f.x<.97: last_wood=Vector2.ZERO
   elif f.y<.001: last_wood=p
   elif f.y>.999 and last_wood!=Vector2.ZERO and p.distance_to(last_wood)<42.:
    start=last_wood
    finish=p
    break
 assert(finish!=Vector2.ZERO)
 print("CROSSING ",start," to ",finish)
 g.set_player_pos(w.ground(start.x,start.y))
 g.update_camera()
 while not w.wilds.pending.is_empty(): await g.get_tree().process_frame
 g.elapsed=61.
 g.day=g.Clock.sunlight(g.elapsed)
 w.set_day(g.day)
 s.tick(0.)
 for i in 10: await g.get_tree().process_frame
 var player=forest.beds.canopy
 # Verify the other seam using a short preroll, then cue the canopy clicks.
 player.seek(player.stream.get_length()-.35)
 await g.get_tree().create_timer(.72).timeout
 assert(player.playing and player.get_playback_position()<1.)
 s.audio.quiet(true)
 assert(player.stream_paused)
 s.audio.quiet(false)
 assert(not player.stream_paused)
 player.seek(g.elapsed)
 var began=Time.get_ticks_msec()
 var elapsed=0.
 var blend=false
 var wrapped=false
 var previous=0.
 var step=0
 effect.set_recording_active(true)
 while elapsed<29.:
  await g.get_tree().process_frame
  var current=(Time.get_ticks_msec()-began)*.001
  var dt=current-elapsed
  elapsed=current
  g.elapsed=61.+elapsed
  var p=start.lerp(finish,clampf((elapsed-9.)/8.,0.,1.))
  g.set_player_pos(w.ground(p.x,p.y))
  g.update_camera()
  w.set_day(g.day)
  s.tick(dt)
  var garden=forest.beds.garden
  if garden.playing and player.playing: blend=true
  if garden.playing:
   var at=garden.get_playback_position()
   if previous>20. and at<1.: wrapped=true
   previous=at
  if elapsed>=step:
   print(step," garden ",cap.garden," gains ",player.volume_db," ",garden.volume_db," vent ",cap.discoveries.hiss)
   step+=1
 effect.set_recording_active(false)
 var wave=effect.get_recording()
 assert(wave and wave.get_length()>28.)
 assert(wave.save_to_wav(out+"/Transition.wav")==OK)
 assert(blend and wrapped and not player.playing and forest.beds.garden.playing)
 print("PASS both loop seams, pause, resume and crossing in ASH")
