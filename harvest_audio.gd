extends Node3D

const WIRE=preload("res://audio/harvesting/cutter.res")
const CLIPS={
 "trunk":preload("res://audio/harvesting/trunk.res"),
 "impact":preload("res://audio/harvesting/impact.res"),
 "log":preload("res://audio/harvesting/log.res"),
 "stump":preload("res://audio/harvesting/stump.res"),
 "rock":preload("res://audio/harvesting/stone.res"),
 "blackstone":preload("res://audio/harvesting/blackstone.res"),
 "ore":preload("res://audio/harvesting/ore.res"),
 "plant":preload("res://audio/harvesting/plant.res"),
 "mycelium_fiber":preload("res://audio/harvesting/fiber.res"),
 "glowcap":preload("res://audio/harvesting/glowcap.res"),
 "spore_powder":preload("res://audio/harvesting/powder.res"),
 "hide":preload("res://audio/harvesting/hide.res"),
 "shell":preload("res://audio/harvesting/shell.res"),
 "butcher":preload("res://audio/harvesting/butcher.res")
}
const FORAGE={"resin":"shell","hardcap":"shell","spore_leather":"hide"}
var wire=AudioStreamPlayer.new()
var voices=[]
var next_voice=0
var release:Tween

func _init():
 wire.stream=WIRE
 add_child(wire)
 # Voices live with the world, independent of scenery removed on harvest.
 for i in 6:
  var player=AudioStreamPlayer3D.new()
  player.unit_size=4.
  player.max_distance=48.
  player.max_db=0.
  add_child(player)
  voices.append(player)

func cutting(active,volume):
 if volume<=0.:
  silence()
  return
 if active:
  if release:
   release.kill()
   release=null
  wire.volume_db=linear_to_db(volume*.73)
  if not wire.playing: wire.play()
 elif wire.playing and not release:
  release=create_tween()
  release.tween_property(wire,"volume_db",-60.,.06)
  release.tween_callback(wire.stop)
  release.tween_callback(func(): release=null)

func strike(kind,point):
 var volume=get_parent().volume
 if volume<=0.: return
 var player=voices[next_voice]
 next_voice=(next_voice+1)%voices.size()
 player.position=point
 player.stream=CLIPS[FORAGE.get(kind,kind)]
 player.volume_db=linear_to_db(volume)
 player.play()

func dress(kind,previous_cuts,point):
 if kind=="hushcap" or (previous_cuts==0 and kind in ["shardback","cinderling","ambermaw"]):
  strike("shell",point)
 else:
  strike("hide" if previous_cuts==0 else "butcher",point)

func silence():
 if release:
  release.kill()
  release=null
 wire.stop()
 for voice in voices: voice.stop()
