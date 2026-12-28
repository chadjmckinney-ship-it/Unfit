extends Node3D
# What the Strider sounds like. Three voices, so its own feet can never cut a warning short: the throat (calls, warnings,
# bellows), the ground (slams and kicks) and the feet. It rides at chest height and fades with distance as either of you moves.
# From the ElevenLabs free library: the growls, grunts and thumps among Eve's downloads, slowed until they fit fifteen
# tonnes. No horn calls. An elephant is what you get if you use those.
const CLIPS={
 "call_1":preload("res://audio/strider/call_1.res"),
 "call_2":preload("res://audio/strider/call_2.res"),
 "call_3":preload("res://audio/strider/call_3.res"),
 "charge_1":preload("res://audio/strider/charge_1.res"),
 "charge_2":preload("res://audio/strider/charge_2.res"),
 "charge_3":preload("res://audio/strider/charge_3.res"),
 "sweep_1":preload("res://audio/strider/sweep_1.res"),
 "sweep_2":preload("res://audio/strider/sweep_2.res"),
 "sweep_3":preload("res://audio/strider/sweep_3.res"),
 "stomp":preload("res://audio/strider/stomp.res"),
 "stomp_2":preload("res://audio/strider/stomp_2.res"),
 "snort":preload("res://audio/strider/snort.res"),
 "huff":preload("res://audio/strider/huff.res"),
 "roar":preload("res://audio/strider/roar.res"),
 "shove":preload("res://audio/strider/shove.res"),
 "down":preload("res://audio/strider/down.res"),
 "die":preload("res://audio/strider/die.res"),
 "slam_1":preload("res://audio/strider/slam_1.res"),
 "slam_2":preload("res://audio/strider/slam_2.res"),
 "fall":preload("res://audio/strider/fall.res"),
 "kick":preload("res://audio/strider/kick.res"),
 "step":preload("res://audio/strider/step.res")
}
# Loudness beside it, and how far off it can still be heard in metres
const MIX={"call":[.8,200.],"charge":[.9,130.],"sweep":[.95,130.],"stomp":[.9,130.],"stomp_2":[.9,130.],"snort":[.9,130.],
 "huff":[.95,110.],"roar":[1.05,230.],"shove":[1.,230.],"down":[.85,200.],"die":[.9,200.],"slam":[1.05,175.],"fall":[1.22,400.],"kick":[.95,130.],"step":[.42,140.]}
const GROUND=["slam","kick","fall"]
var throat=AudioStreamPlayer3D.new()
var ground=AudioStreamPlayer3D.new()
var feet=AudioStreamPlayer3D.new()
var rng=RandomNumberGenerator.new()
var slams=0

func _init():
 feet.max_polyphony=4
 ground.max_polyphony=2
 for player in [throat,ground,feet]:
  player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
  add_child(player)

# A warning lasts as long as the wind-up it warns of: the clip cut nearest to it, nudged to fit
func warn(id,secs):
 var best=CLIPS[id] if CLIPS.has(id) else CLIPS[id+"_1"]
 for i in [1,2,3]:
  var clip=CLIPS.get("%s_%d"%[id,i]) if not CLIPS.has(id) else null
  if clip and absf(clip.get_length()-secs)<absf(best.get_length()-secs): best=clip
 emit(throat,best,id,clampf(best.get_length()/secs,.9,1.3))

func say(id,which=0):
 match id:
  # Each chase has its own call
  "call": emit(throat,CLIPS["call_%d"%(which+1)],id,rng.randf_range(.97,1.03))
  "slam":
   slams+=1
   emit(ground,CLIPS["slam_%d"%(1+slams%2)],id,rng.randf_range(.95,1.04))
  "step": emit(feet,CLIPS.step,id,rng.randf_range(.9,1.08))
  "fall": emit(ground,CLIPS.fall,id,1.)
  _: emit(ground if id in GROUND else throat,CLIPS[id],id,rng.randf_range(.97,1.03))

func emit(player,clip,id,pitch):
 # The next warning often starts as a foot lands. The slam gives way, so you hear what is coming
 if player==throat and ground.playing and ground.get_playback_position()<.1: ground.volume_db-=4.
 # Setting it again would cut off a step still ringing
 if player.stream!=clip: player.stream=clip
 player.pitch_scale=pitch
 player.volume_db=linear_to_db(MIX[id][0])
 player.max_distance=MIX[id][1]
 player.play()
func hush():
 for player in [throat,ground,feet]: player.stop()
