extends Node3D

const CLIPS={
 "Stone":preload("res://audio/construction/stone.res"),
 "Log":preload("res://audio/construction/log.res"),
 "Plank":preload("res://audio/construction/plank.res"),
 "Bark":preload("res://audio/construction/bark.res"),
 "Brace":preload("res://audio/construction/brace.res"),
 "Sheet":preload("res://audio/construction/sheet.res"),
 "Furniture":preload("res://audio/construction/furniture.res"),
 "Station":preload("res://audio/construction/station.res"),
 "WoodOpen":preload("res://audio/construction/woodopen.res"),
 "WoodClose":preload("res://audio/construction/woodclose.res"),
 "IronOpen":preload("res://audio/construction/ironopen.res"),
 "IronClose":preload("res://audio/construction/ironclose.res"),
 "PullWood":preload("res://audio/construction/pullwood.res"),
 "PullStone":preload("res://audio/construction/pullstone.res"),
 "PullIron":preload("res://audio/construction/pulliron.res"),
 "Blocked":preload("res://audio/construction/blocked.res")
}
var voices=[]
var next_voice=0
var knock=AudioStreamPlayer.new()

func _init():
 # Keep the tails of successive placements alive even if a piece is removed.
 for i in 5:
  var voice=AudioStreamPlayer3D.new()
  voice.unit_size=4.
  voice.max_distance=32.
  voice.max_db=0.
  add_child(voice)
  voices.append(voice)
 knock.stream=CLIPS.Blocked
 add_child(knock)

static func placement(d):
 var id=d.id
 if d.cat=="structure":
  if id in ["foundation","stone_steps","wide_stone_steps"] or id.begins_with("fired_"): return "Stone"
  if d.subcategory=="Roofs": return "Sheet" if id.begins_with("outpost_") else "Bark"
  if id.begins_with("outpost_") or id.begins_with("pen_outpost_"): return "Brace"
  if id in ["stairs","floor","plank_wall","plank_half_wall","gable","slope_wall","slope_wall_r"]: return "Plank"
  return "Log"
 if id in ["kiln","brick_forge"]: return "Stone"
 if d.cat=="station" and id not in ["bed","outpost_bed","workbench","juice_press"]: return "Station"
 return "Furniture"

static func removal(d):
 if d.id in ["waystone_field","waystone_pad","outpost_hearth","forge","kiln","brick_forge"]: return "PullStone"
 if d.id in ["large_chest","outpost_cabinet","outpost_rack","outpost_bin"]: return "PullIron"
 match placement(d):
  "Stone": return "PullStone"
  "Brace","Sheet","Station": return "PullIron"
  _: return "PullWood"

func play_at(kind,point):
 var audio=get_parent()
 if audio.volume<=0. or audio.was_quiet: return
 var voice=voices[next_voice]
 next_voice=(next_voice+1)%voices.size()
 voice.position=point
 voice.stream=CLIPS[kind]
 voice.volume_db=linear_to_db(audio.volume)
 voice.play()

func gate(rec):
 # Each recording contains one full swing, including the catch at 0.48 s.
 var iron=rec.id.begins_with("pen_outpost_")
 var kind=("Iron" if iron else "Wood")+("Open" if rec.swing else "Close")
 play_at(kind,rec.pos+Vector3.UP*.8)

func blocked():
 # A rejected placement may have no target in the world.
 var audio=get_parent()
 if audio.volume<=0. or audio.was_quiet or knock.playing: return
 knock.volume_db=linear_to_db(audio.volume)
 knock.play()

func silence():
 knock.stop()
 for voice in voices: voice.stop()
