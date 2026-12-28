extends SceneTree
# --headless --script res://test_combat_audio.gd [-- output.wav]
var g
var f
var sound
var target
var capture

func _initialize():
 run.call_deferred()

func run():
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.creatures.clear_wild()
 f=g.combat
 sound=g.creatures.weapon_voice
 g.weather.audio=g.weather.Audio.new()
 g.weather.add_child(g.weather.audio)
 g.set_player_pos(g.world.ground(0.,0.))
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 target=g.creatures.spawn("grimmaw",g.pos+Vector3.FORWARD*1.85)
 target.hp=2000.
 await physics_frame
 await physics_frame
 var args=OS.get_cmdline_user_args()
 var bus=AudioServer.bus_count
 if not args.is_empty():
  AudioServer.add_bus()
  AudioServer.set_bus_name(bus,"Combat review")
  capture=AudioEffectRecord.new()
  AudioServer.add_bus_effect(bus,capture)
  for player in sound.get_children(): player.bus="Combat review"
  await physics_frame
  capture.set_recording_active(true)
  await gap(.3)
 await exercise()
 if capture:
  capture.set_recording_active(false)
  var recording=capture.get_recording()
  assert(recording.save_to_wav(args[0])==OK)
  print("PASS Godot combat mix ",recording.get_length()," s")
  AudioServer.remove_bus(bus)
 else:
  check_origin()
  await check_silence()
 g.queue_free()
 await process_frame
 await create_timer(.4).timeout
 quit()

func gap(seconds):
 if capture: await create_timer(seconds).timeout

func expect_local(id,pick):
 var p=sound.local[id]
 assert(p.playing and p.stream.resource_name==pick,pick)

func expect_hit(index,pick,pos):
 var p=sound.impacts[index]
 assert(sound.next_hit==(index+1)%sound.impacts.size() and p.stream.resource_name==pick,pick)
 assert(p.position.distance_to(pos)<1.5,str([p.position,pos]))

func exercise():
 for clip in sound.CLIPS.values():
  assert(clip.mix_rate==48000 and not clip.stereo and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED)
 for i in [f.HATCHET,f.MAUL,1,f.ALLOY_SPEAR]:
  f.held=i
  f.cooldown=0.
  g.stamina=0.
  assert(not f.attack())
  g.stamina=75.
  var old=sound.next_hit
  var hp=target.hp
  assert(f.attack())
  if i==f.HATCHET: expect_local("hatchet_swing","HatchetSwing-A")
  elif i==f.MAUL: expect_local("maul_swing","MaulSwing-B")
  else: expect_local("thrust","Thrust-B")
  var t=f.MELEE[i].hit
  await gap(t)
  f.tick(t-.01)
  assert(target.hp==hp and sound.next_hit==old)
  f.tick(.02)
  assert(target.hp<hp)
  if i==f.HATCHET: expect_hit(old,"HatchetHit-B",target.position)
  elif i==f.MAUL: expect_hit(old,"MaulHit-C",target.position)
  else: assert(sound.hit.stream==sound.CLIPS.stab and not sound.local.miss.playing)
  await gap(1.3)
 target.position=g.pos+Vector3.BACK*6.
 f.cooldown=0.
 g.stamina=75.
 assert(f.attack())
 await gap(f.STRIKE)
 f.tick(f.STRIKE+.01)
 expect_local("miss","Miss-B")
 await gap(1.15)
 print("PASS Hatchet, maul, both spears, contact timing and spear miss")
 target.position=g.pos+Vector3.FORWARD*6.
 f.kick=Vector3.ZERO
 var mid=target.position+Vector3.UP*g.creatures.MIDDLE[target.kind][1]
 g.pitch=(mid-g.cam.global_position+g.position).normalized().y
 g.update_camera()
 g.inventory.give("arrow",12)
 assert(g.inventory.select_arrow("arrow"))
 g.bag[1]=2
 for shot in ["arrow","stone","ground"]:
  var old=sound.next_hit
  var hp=target.hp
  if shot=="ground":
   g.pitch=-1.2
   g.update_camera()
  f.cooldown=0.
  f.held=f.BOW if shot=="arrow" else 2
  assert(f.attack())
  if shot=="arrow":
   f.tension=1.
   assert(f.loose() and sound.release.stream==sound.CLIPS.bow)
  else: assert(sound.release.stream==sound.CLIPS.sling)
  f.held=1
  for j in 20:
   if capture: await physics_frame
   f.fly(1./60.)
  assert(f.shots.is_empty() and (target.hp==hp)==(shot=="ground"),shot)
  expect_hit(old,"Arrow-A" if shot=="arrow" else "Stone-B",g.pos if shot=="ground" else target.position)
  await gap(1.)
 print("PASS Projectile impacts on targets and terrain after switching weapons")
 var front=g.pos+g.aim*2.
 f.blocking=true
 g.stamina=75.
 f.guard_age=9.
 assert(f.take(5.,front)=="blocked")
 expect_local("block","Block-A")
 assert(not sound.local.damage.playing and not sound.local.parry.playing)
 await gap(1.1)
 f.guard_age=0.
 assert(f.take(5.,front)=="parried")
 expect_local("parry","Parry-C")
 f.blocking=false
 await gap(1.65)
 assert(f.dodge(Vector3.LEFT) and not f.dodge(Vector3.LEFT))
 expect_local("dodge","Dodge-B")
 assert(f.take(5.,front)=="dodged" and not sound.local.damage.playing)
 await gap(1.)
 f.dodging=0.
 assert(f.take(5.,front)=="hit")
 expect_local("damage","Damage-C")
 await gap(1.4)
 print("PASS Guard, parry, dodge and unguarded hit")

func check_origin():
 # A spatial voice must follow the shifted world even far from the crash site.
 var origin=g.position
 var at=Vector3(1025.,1.,-510.)
 g.position=Vector3(-1024.,0.,512.)
 var index=sound.next_hit
 f.impact("arrow",at)
 f.impact("spear",at)
 assert(sound.hit.global_position==at+g.position)
 assert(sound.impacts[index].global_position==at+g.position)
 g.position=origin
 assert(sound.impacts[index].global_position==at+origin)
 print("PASS Positional hits after a world origin shift")

func check_silence():
 g.weather.audio.volume=0.
 await process_frame
 await process_frame
 sound.play("damage")
 for player in sound.get_children(): assert(not player.playing)
 g.weather.audio.volume=.5
 sound.play("block")
 assert(is_equal_approx(db_to_linear(sound.local.block.volume_db),sound.MIX.block*.5))
 g.open_screen("pack")
 await process_frame
 await process_frame
 assert(not sound.local.block.playing)
 g.resume_play()
 sound.play("parry")
 assert(sound.local.parry.playing)
 f.deserialize({})
 assert(not sound.local.parry.playing)
 print("PASS Combat volume, mute, menu and reload")
