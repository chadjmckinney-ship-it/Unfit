extends Node3D
# What Old Mother Cap sounds like: old wood, wet gills and one enormous pair of lungs. Her breath, her limbs, the ground and
# the chips off her plates each have players of their own, so eleven roots at once can't swallow the breath you have to hide from.
# Her slam, the boom in her blast and the one in her pods are Chad's downloads.
const CLIPS={
 "wake":preload("res://audio/mothercap/wake.res"),
 "fold":preload("res://audio/mothercap/fold.res"),
 "last":preload("res://audio/mothercap/last.res"),
 "sigh":preload("res://audio/mothercap/sigh.res"),
 "heave":preload("res://audio/mothercap/heave.res"),
 "sweep":preload("res://audio/mothercap/sweep.res"),
 "roots":preload("res://audio/mothercap/roots.res"),
 "slam":preload("res://audio/mothercap/slam.res"),
 "burst":preload("res://audio/mothercap/burst.res"),
 "pop":preload("res://audio/mothercap/pop.res"),
 "tink":preload("res://audio/mothercap/tink.res"),
 "crack":preload("res://audio/mothercap/crack.res"),
 "roar":preload("res://audio/mothercap/roar.res"),
 "draw":preload("res://audio/mothercap/draw.res"),
 "blast":preload("res://audio/mothercap/blast.res")
}
# Loudness beside her, and how far off it carries in metres
const MIX={"wake":[.8,90.],"fold":[.8,90.],"last":[.95,110.],"sigh":[.7,60.],"crack":[.9,90.],"roar":[.84,120.],"draw":[1.,90.],"blast":[1.15,130.],
 "heave":[.85,55.],"sweep":[.85,55.],"slam":[1.05,80.],"roots":[.75,50.],"burst":[.55,48.],"pop":[.68,48.],"tink":[.6,40.]}
const LIMBS=["heave","sweep"]
const GROUND=["roots","burst"]
var lungs=AudioStreamPlayer3D.new()
var limbs=[AudioStreamPlayer3D.new(),AudioStreamPlayer3D.new()]
var hits=AudioStreamPlayer3D.new()
var chips=AudioStreamPlayer3D.new()
# A cap breaking, so the groan right behind it doesn't cut it off
var breaks=AudioStreamPlayer3D.new()
var earth=[]
# Five pods can come down inside half a second, and each boom outlasts a ring of roots
var pods=[]
var limb_i=0
var earth_i=0
var pod_i=0
var rng=RandomNumberGenerator.new()

func _init():
 for i in 6: earth.append(AudioStreamPlayer3D.new())
 for i in 5: pods.append(AudioStreamPlayer3D.new())
 hits.max_polyphony=2
 for player in players():
  player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
  add_child(player)

# pace: how much quicker than usual she is moving. A warning has to end when the blow lands
func say(id,at,pace=1.):
 var player=lungs
 if id in LIMBS:
  limb_i=1-limb_i
  player=limbs[limb_i]
 elif id in GROUND:
  earth_i=(earth_i+1)%earth.size()
  player=earth[earth_i]
 elif id=="pop":
  pod_i=(pod_i+1)%pods.size()
  player=pods[pod_i]
 elif id=="slam": player=hits
 elif id=="tink": player=chips
 elif id=="crack": player=breaks
 player.position=at
 if player.stream!=CLIPS[id]: player.stream=CLIPS[id]
 player.pitch_scale=pace*(1. if id in ["draw","blast"] else rng.randf_range(.94,1.05))
 player.volume_db=linear_to_db(MIX[id][0])
 player.max_distance=MIX[id][1]
 player.play()
func players(): return [lungs,hits,chips,breaks]+limbs+earth+pods
func hush():
 for player in players(): player.stop()
