extends Node3D
# Follow the world origin when the player crosses a 512 m boundary.
# Keep the release, the player's movement, and the impact independent.
# A parry can ring under a counterattack without cutting off animal calls.
const CLIPS={
 "bow":preload("res://audio/weapons/bow.res"),
 "bolt":preload("res://audio/weapons/bow.res"),
 # The claw locking the string back
 "latch":preload("res://audio/construction/ironclose.res"),
 "sling":preload("res://audio/weapons/sling.res"),
 "stab":preload("res://audio/weapons/spear.res"),
 "hatchet_swing":preload("res://audio/combat/hatchetswing.res"),
 "hatchet_hit":preload("res://audio/combat/hatchethit.res"),
 "maul_swing":preload("res://audio/combat/maulswing.res"),
 "maul_hit":preload("res://audio/combat/maulhit.res"),
 "thrust":preload("res://audio/combat/thrust.res"),
 "miss":preload("res://audio/combat/miss.res"),
 "arrow_hit":preload("res://audio/combat/arrow.res"),
 "stone_hit":preload("res://audio/combat/stone.res"),
 "block":preload("res://audio/combat/block.res"),
 "parry":preload("res://audio/combat/parry.res"),
 "damage":preload("res://audio/combat/damage.res"),
 "dodge":preload("res://audio/combat/dodge.res")
}
# A heavier string is a deeper one
const PITCH={"bolt":.74}
const MIX={"bow":.8,"bolt":.95,"latch":.5,"sling":.8,"stab":1.,
 "hatchet_swing":.61,"hatchet_hit":.88,"maul_swing":.68,"maul_hit":.88,
 "thrust":.59,"miss":.59,"arrow_hit":.92,"stone_hit":.92,
 "block":.76,"parry":.68,"damage":.72,"dodge":.64}
const SWINGS={"spear":"thrust","hatchet":"hatchet_swing","maul":"maul_swing","thorn":"maul_swing"}
const IMPACTS={"spear":"stab","hatchet":"hatchet_hit","maul":"maul_hit","thorn":"hatchet_hit","arrow":"arrow_hit","sling":"stone_hit"}
const REACH=38.
var release=AudioStreamPlayer.new()
var hit=AudioStreamPlayer3D.new()
var local={}
var impacts=[]
var next_hit=0
var rng=RandomNumberGenerator.new()

func _init():
 set_process(false)
 release.max_polyphony=2
 add_child(release)
 for id in ["hatchet_swing","maul_swing","thrust","miss","block","parry","damage","dodge"]:
  var p=AudioStreamPlayer.new()
  p.stream=CLIPS[id]
  local[id]=p
  add_child(p)
 # Keep the spear's dedicated player. Ranged impacts can overlap in space.
 hit.max_polyphony=3
 for p in [hit,AudioStreamPlayer3D.new(),AudioStreamPlayer3D.new(),AudioStreamPlayer3D.new()]:
  p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
  p.max_distance=REACH
  if p!=hit: impacts.append(p)
  add_child(p)

func silence():
 set_process(false)
 for p in get_children(): p.stop()

func _process(_dt):
 var g=get_parent().g
 if g.mode!="play" or (g.weather.audio and g.weather.audio.volume<=0.):
  silence()
  return
 for p in get_children():
  if p.playing: return
 set_process(false)

func play(id,at=null):
 var g=get_parent().g
 var volume=g.weather.audio.volume if g.weather.audio else 1.
 if volume<=0. or g.mode!="play": return
 var player=local.get(id,release)
 if at!=null:
  if id=="stab": player=hit
  else:
   player=impacts[next_hit]
   next_hit=(next_hit+1)%impacts.size()
  player.position=at
 # One exhale is enough when several attackers land blows together.
 if id=="damage" and player.playing: return
 if player.stream!=CLIPS[id]: player.stream=CLIPS[id]
 player.pitch_scale=rng.randf_range(.95,1.06)*PITCH.get(id,1.)
 player.volume_db=linear_to_db(MIX[id]*volume)
 player.play()
 set_process(true)
