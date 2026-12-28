extends SceneTree
# godot --headless --script res://test_grimmaw_voice.gd
const Voice=preload("res://grimmaw_voice.gd")

func _initialize():
 run.call_deferred()

func run():
 var g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.mode="play"
 g.set_player_pos(g.world.ground(0.,-3.))
 g.update_camera()
 var h=g.creatures
 var c=h.spawn("grimmaw",g.world.ground(0.,-8.))
 var v=c.calls
 await physics_frame
 await physics_frame
 assert(Voice.CLIPS.size()==10 and h.distant_call.stream==Voice.CLIPS.night)
 assert(is_equal_approx(Voice.CLIPS.crouch.get_length(),h.CROUCH))
 for clip in Voice.CLIPS.values():
  assert(clip.mix_rate==48000 and not clip.stereo and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED)
 c.state="circle"
 c.t=.01
 h.run_grimmaw(c,.02,true)
 assert(c.state=="crouch" and v.stream==Voice.CLIPS.crouch and v.pitch_scale==1.)
 h.hurt(c,1.,"spear")
 await physics_frame
 await physics_frame
 assert(v.playing and v.stream==Voice.CLIPS.crouch and v.pain.playing and v.pain.stream==Voice.CLIPS.hurt)
 h.run_grimmaw(c,h.CROUCH,true)
 assert(c.state=="lunge" and v.stream==Voice.CLIPS.lunge and v.bass.stream==Voice.CLIPS.undertone)
 var other=h.spawn("grimmaw",g.world.ground(2.,-6.))
 other.calls.call_out("growl")
 assert(other.calls.stream==Voice.CLIPS.growl and other.calls!=v and v.stream==Voice.CLIPS.lunge)
 h.wear(c,100.)
 assert(v.stream==Voice.CLIPS.winded and not v.bass.playing)
 h.hurt(c,1000.)
 assert(c.state=="dead" and v.stream==Voice.CLIPS.death and not v.pain.playing)
 var fleet=h.spawn("fleetling",g.world.ground(-3.,-7.))
 h.wear(fleet,100.)
 h.kill(fleet)
 assert(fleet.calls!=v and fleet.calls.stream==h.AnimalVoice.CLIPS.fleetling.death[0])
 assert(v.stream==Voice.CLIPS.death)
 var pet=h.spawn("grimmaw",g.world.ground(0.,-5.))
 pet.pet=true
 pet.state="follow"
 h.companion=pet
 h.pet_name="Fern"
 var friend=pet.calls
 assert(h.interact(pet))
 assert(friend.stream==Voice.CLIPS.greeting)
 friend.stop()
 friend.tick(pet,3.3,g.pos)
 assert(friend.stream==Voice.CLIPS.purr and friend.breaths>0)
 await physics_frame
 await physics_frame
 assert(friend.playing)
 pet.state="guard"
 friend.tick(pet,.1,g.pos)
 assert(not friend.playing and friend.breaths==0)
 pet.state="sleep"
 friend.tick(pet,5.,g.pos+Vector3.RIGHT*9.)
 assert(not friend.playing)
 friend.tick(pet,4.,g.pos)
 assert(friend.playing)
 h.deserialize(null)
 await process_frame
 await process_frame
 assert(not is_instance_valid(friend) and not is_instance_valid(v))
 print("PASS Grimmaw voices: timing, overlap, combat, pets, species isolation and cleanup")
 g.queue_free()
 await process_frame
 quit()
