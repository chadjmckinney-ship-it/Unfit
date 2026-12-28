extends AudioStreamPlayer3D
# One voice per animal. Impacts and other hunters must never steal a lunge warning.
const CLIPS={
 "night":preload("res://audio/grimmaw/night.res"),
 "growl":preload("res://audio/grimmaw/growl.res"),
 "crouch":preload("res://audio/grimmaw/crouch.res"),
 "lunge":preload("res://audio/grimmaw/lunge.res"),
 "hurt":preload("res://audio/grimmaw/hurt.res"),
 "winded":preload("res://audio/grimmaw/winded.res"),
 "death":preload("res://audio/grimmaw/death.res"),
 "greeting":preload("res://audio/grimmaw/greeting.res"),
 "purr":preload("res://audio/grimmaw/purr.res"),
 "undertone":preload("res://audio/grimmaw/undertone.res")
}
# Gain at the source and audible range in metres. Godot fades linearly to max_distance.
const MIX={"night":[.86,105.],"growl":[.84,42.],"crouch":[1.,40.],"lunge":[.81,36.],
 "hurt":[.57,29.],"winded":[.95,23.],"death":[.79,45.],"greeting":[.79,14.],
 "purr":[.63,8.],"undertone":[.28,32.]}
var bass=AudioStreamPlayer3D.new()
var pain=AudioStreamPlayer3D.new()
var rng=RandomNumberGenerator.new()
var rest=3.
var breaths=0
var hurt_wait=0.
var greeting_wait=0.

func _init():
 position.y=.9
 add_child(bass)
 add_child(pain)
 for player in [self,bass,pain]:
  player.attenuation_model=ATTENUATION_DISABLED

func emit(player,id,pitch,gain=1.):
 player.stream=CLIPS[id]
 player.pitch_scale=pitch
 player.volume_db=linear_to_db(MIX[id][0]*gain)
 player.max_distance=MIX[id][1]
 player.play()

func call_out(id):
 if id=="hurt":
  if hurt_wait<=0.:
   hurt_wait=.65
   emit(pain,id,rng.randf_range(.94,1.05))
  return
 if id=="greeting":
  if greeting_wait>0. or (playing and stream not in [CLIPS.purr,CLIPS.greeting]): return
  greeting_wait=5.
  breaths=3
  rest=3.15
 else:
  breaths=0
  rest=4.
 bass.stop()
 if id=="death": pain.stop()
 # Leave the 1.2 s tell locked to the eye flare and the leap.
 var pitch=1. if id=="crouch" else rng.randf_range(.965,1.035)
 emit(self,id,pitch)
 if id in ["growl","lunge"]:
  emit(bass,"undertone",pitch,.7 if id=="lunge" else 1.)

func tick(c,dt,listener):
 hurt_wait=maxf(0.,hurt_wait-dt)
 greeting_wait=maxf(0.,greeting_wait-dt)
 if stream==CLIPS.crouch and c.state!="crouch" and playing: stop()
 if not c.pet: return
 var relaxed=c.state=="sleep" or (c.state=="follow" and c.pace<.25)
 if not relaxed or c.position.distance_squared_to(listener)>36.:
  if playing and stream in [CLIPS.purr,CLIPS.greeting]: stop()
  breaths=0
  rest=3.
  return
 rest-=dt
 if rest>0. or playing: return
 # Finite phrases leave quiet stretches and never loop through a pause or a fight.
 if breaths==0: breaths=rng.randi_range(2,4)
 var pitch=rng.randf_range(.91,1.01)
 emit(self,"purr",pitch,rng.randf_range(.78,1.))
 breaths-=1
 rest=CLIPS.purr.get_length()/pitch+rng.randf_range(.18,.56) if breaths else rng.randf_range(12.,23.)
