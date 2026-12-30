extends Node3D

const CLIPS={
 "ChestOpen":preload("res://audio/workshop/chestopen.res"),
 "ChestClose":preload("res://audio/workshop/chestclose.res"),
 "StrongOpen":preload("res://audio/workshop/strongopen.res"),
 "StrongClose":preload("res://audio/workshop/strongclose.res"),
 "PantryOpen":preload("res://audio/workshop/pantryopen.res"),
 "PantryClose":preload("res://audio/workshop/pantryclose.res"),
 "Timber":preload("res://audio/workshop/timber.res"),
 "Stone":preload("res://audio/workshop/stone.res"),
 "Hammer":preload("res://audio/workshop/hammer.res"),
 "Saw":preload("res://audio/workshop/saw.res"),
 "Finish":preload("res://audio/workshop/finish.res"),
 "Ignition":preload("res://audio/workshop/ignition.res"),
 "Coals":preload("res://audio/workshop/coals.res"),
 "Bellows":preload("res://audio/workshop/bellows.res"),
 "Anvil":preload("res://audio/workshop/anvil.res"),
 "Alloy":preload("res://audio/workshop/alloy.res"),
 "Chop":preload("res://audio/workshop/chop.res"),
 "Sear":preload("res://audio/workshop/sear.res"),
 "Simmer":preload("res://audio/workshop/simmer.res"),
 "Press":preload("res://audio/workshop/press.res"),
 "Glass":preload("res://audio/lantern/chime_4.res")
}
const LIDS={"chest":"Chest","large_chest":"Strong","cupboard":"Pantry","outpost_cabinet":"Pantry"}
const DEPOSITS={"log_rack":"Timber","outpost_rack":"Timber","stone_pile":"Stone","outpost_bin":"Stone","fired_stack":"Stone"}
const RANGE=22.
var voices=[]
var next_voice=0
var coals=AudioStreamPlayer3D.new()
var breath=AudioStreamPlayer3D.new()
var press=AudioStreamPlayer3D.new()
var active_forge=null
var last_remaining=0.
var finish:Tween
var muted=false

func _init():
 # Menu actions can finish after the player steps away from the station.
 for i in 6:
  var voice=AudioStreamPlayer3D.new()
  voices.append(voice)
  add_child(voice)
 for player in [coals,breath,press]:
  add_child(player)
 for player in voices+[coals,breath,press]:
  player.unit_size=4.
  player.max_distance=RANGE
  player.max_db=0.
 coals.stream=CLIPS.Coals
 breath.stream=CLIPS.Bellows
 press.stream=CLIPS.Press

func audible(g,point):
 return g.mode in ["play","forge"] and g.pos.distance_squared_to(point)<RANGE*RANGE

func play_at(kind,point):
 var volume=get_parent().volume
 if volume<=0.: return
 var player=voices[next_voice]
 next_voice=(next_voice+1)%voices.size()
 player.position=point
 player.stream=CLIPS[kind]
 player.volume_db=linear_to_db(volume)
 player.play()

func lid(box,opening):
 if box and box.id in LIDS:
  play_at(LIDS[box.id]+("Open" if opening else "Close"),box.pos+Vector3.UP*.7)

func deposit(box):
 if box.id in DEPOSITS: play_at(DEPOSITS[box.id],box.pos)

func craft(recipe,point,player_craft=true):
 if player_craft and finish:
  finish.kill()
  finish=null
 if get_parent().volume<=0.: return
 var wood=recipe.id in ["spear","canopy_bow","wooden_arrow","canopy_buckler"]
 # Cloth and hide are stitched and wrapped, never hammered
 if recipe.group=="Healing" or (not wood and recipe.group=="Armor" and recipe.cost[3]==0):
  play_at("Finish",point)
  return
 var kind="Saw" if wood else "Hammer"
 play_at(kind,point)
 if not player_craft: return
 finish=create_tween()
 finish.tween_interval(CLIPS[kind].get_length()-.1)
 finish.tween_callback(play_at.bind("Finish",point))

func cook(id,point):
 if id.begins_with("seared") or id in ["roast","ribs","salt_sicklefin","salt_ribs","cinder_steak","spore_ribs","glowcap_medley","breakwater_roast"]:
  play_at("Sear",point)
 elif id in ["stew","hunter_stew","broth","ember_tea","spore_tonic","ember_rush","health_drink","antivenom"]:
  play_at("Simmer",point)
 elif id in ["mash","stuffed_capfruit","glowcap_nectar"]:
  play_at("Chop",point)

# A load coming out of the Kiln
func fired(id,point): play_at("Glass" if id=="stormglass_pane" else "Stone",point)

func squeeze(point):
 # The press animation restarts when it is used again.
 press.stop()
 if get_parent().volume<=0.: return
 press.position=point
 press.volume_db=linear_to_db(get_parent().volume)
 press.play()

func stop_forge():
 coals.stop()
 breath.stop()
 active_forge=null

func silence():
 if finish:
  finish.kill()
  finish=null
 stop_forge()
 press.stop()
 for player in voices: player.stop()

func update(g):
 # World ambience pauses in inventories. Keep deliberate interactions audible there.
 var volume=get_parent().volume
 if volume<=0. or g.mode not in ["play","pack","bench","cook","forge"]:
  if not muted: silence()
  muted=true
  return
 muted=false
 if g.mode not in ["play","forge"]:
  if active_forge: stop_forge()
  return
 # One fire bed, even inside a room full of working furnaces.
 var closest=null
 var distance=RANGE*RANGE
 var fires=g.builder.forges.filter(func(rec): return rec.queued>0)+g.builder.kilns.filter(func(rec): return g.kiln.burning(rec))
 for rec in fires:
  var d=rec.pos.distance_squared_to(g.pos)
  if d<distance:
   closest=rec
   distance=d
 if closest==null:
  if active_forge: stop_forge()
  return
 var remaining=closest.due-g.elapsed
 coals.volume_db=linear_to_db(volume*.81)
 breath.volume_db=linear_to_db(volume*.72)
 if not is_same(active_forge,closest):
  stop_forge()
  active_forge=closest
  coals.position=closest.pos+Vector3.UP*.8
  breath.position=coals.position
  coals.play()
 elif g.forge.WORKS.has(closest.id) and remaining<=last_remaining and last_remaining-remaining<.5:
  # The visible bellows compress through the falling half of the sine.
  var phase=remaining*g.forge.PULSE_RATE
  var previous=last_remaining*g.forge.PULSE_RATE
  if floori((previous-PI*.5)/TAU)!=floori((phase-PI*.5)/TAU):
   breath.play()
  if last_remaining>1.35 and remaining<=1.35: play_at("Anvil",coals.position)
 last_remaining=remaining
