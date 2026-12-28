extends Node
# What your weapons sound like: Chad's three downloads. They have players of their own, so a cry or a clang
# on the same frame can't swallow the hit.
const CLIPS={
 "bow":preload("res://audio/weapons/bow.res"),
 "sling":preload("res://audio/weapons/sling.res"),
 "stab":preload("res://audio/weapons/spear.res")
}
const MIX={"bow":.8,"sling":.8,"stab":1.}
# How far off a hit is still heard
const REACH=38.
var release=AudioStreamPlayer.new()
var hit=AudioStreamPlayer3D.new()
var rng=RandomNumberGenerator.new()

func _init():
 release.max_polyphony=2
 hit.max_polyphony=3
 hit.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
 hit.max_distance=REACH
 add_child(release)
 add_child(hit)

func play(id,at=null):
 var player=release if at==null else hit
 if at!=null: hit.position=at+Vector3.UP
 if player.stream!=CLIPS[id]: player.stream=CLIPS[id]
 # Never quite the same twice in a row
 player.pitch_scale=rng.randf_range(.95,1.06)
 player.volume_db=linear_to_db(MIX[id])
 player.play()
