extends Node
# Pairs are walk, sprint. Each resource shuffles four individual strikes.
const BANK={
 "grass":[preload("res://audio/footsteps/grass_walk.res"),preload("res://audio/footsteps/grass_sprint.res")],
 "dirt":[preload("res://audio/footsteps/dirt_walk.res"),preload("res://audio/footsteps/dirt_sprint.res")],
 "stone":[preload("res://audio/footsteps/stone_walk.res"),preload("res://audio/footsteps/stone_sprint.res")],
 "timber":[preload("res://audio/footsteps/timber_walk.res"),preload("res://audio/footsteps/timber_sprint.res")],
 "mud":[preload("res://audio/footsteps/mud_walk.res"),preload("res://audio/footsteps/mud_sprint.res")],
 "water":[preload("res://audio/footsteps/water_walk.res"),preload("res://audio/footsteps/water_sprint.res")]
}
const GAIN_DB=-8.
var voices=[AudioStreamPlayer.new(),AudioStreamPlayer.new(),AudioStreamPlayer.new()]
var next_voice=0
var phase=-1.
var last_surface=""

func _init():
 for voice in voices: add_child(voice)

func silence():
 for voice in voices: voice.stop()
 phase=-1.
 last_surface=""

func advance(g,distance,running,speed,volume):
 if volume<=0. or g.mode!="play":
  silence()
  return
 if distance<.0001 or not g.player.is_on_floor() or g.combat.dodging>0.:
  phase=-1.
  return
 # Use travel, not key repeat or camera bob. Preserve the audition cadence
 # at 4.5 and 7.6 m/s, with shorter strides for slow, encumbered movement.
 var stride=clampf(speed*.51,1.55,2.295) if not running else clampf(speed*.318,1.95,2.65)
 if last_surface=="water": stride*=1.1
 if phase<0.: phase=.82
 phase+=distance/stride
 if phase<1.: return
 phase-=1.
 last_surface=surface(g)
 var voice=voices[next_voice]
 next_voice=(next_voice+1)%voices.size()
 voice.stream=BANK[last_surface][int(running)]
 voice.volume_db=linear_to_db(volume)+GAIN_DB
 voice.play()

# A single short probe on a footfall uses the local physics frame. Biome
# samples below use crash-relative coordinates, even after an origin shift.
func surface(g):
 var foot=g.player.global_position
 var ray=PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.24,foot-Vector3.UP*.48,3)
 var hit=g.player.get_world_3d().direct_space_state.intersect_ray(ray)
 if hit:
  var body=hit.collider
  if body.has_meta("piece"):
   var id=body.get_meta("piece").id
   if id in ["foundation","stone_steps","wide_stone_steps","waystone_pad","waystone_field","transit_pad","transit_hub"]: return "stone"
   return "timber"
  if body.has_meta("harvestable"):
   return "timber" if body.get_meta("harvestable").kind in ["tree","log","stump"] else "stone"
 return terrain(g.world,g.pos,g.weather.wet)

func terrain(world,pos,wet):
 var p=Vector2(pos.x,pos.z)
 var wild=world.wilds
 var cell=wild.cell(p)
 var tile=wild.tiles.get(cell)
 if tile:
  # Interpolate the same three vertices as Wilds.tile_height. The tile
  # water mask includes garden pools and the dry areas around camps.
  var uv=(p-Vector2(cell)*wild.TILE+Vector2.ONE*wild.HALF)/wild.STEP
  var base=uv.floor().clamp(Vector2.ZERO,Vector2.ONE*(wild.CELLS-1))
  var f=uv-base
  var k=int(base.y)*(wild.CELLS+1)+int(base.x)
  var side=k+(1 if f.x>f.y else wild.CELLS+1)
  var water=tile.water[k]*(1.-maxf(f.x,f.y))+tile.water[k+wild.CELLS+2]*minf(f.x,f.y)+tile.water[side]*absf(f.x-f.y)
  if water>=.53: return "water"
  if water>.16 or wild.cap.discoveries.traction(wild,pos)<1.: return "mud"
  if wild.index_at(p)==2: return "stone" if wild.flats.pan(p)>.5 else "dirt"
  var cover=tile.cover[roundi(uv.y)*(wild.CELLS+1)+roundi(uv.x)]
  return "grass" if cover.y>.55 else "dirt"
 var weights=world.land.weights(p)
 if weights.y>.52: return "stone"
 if wet>.18: return "mud"
 # Same curved track and graded ground as basin_ground.gdshader.
 var track=absf(p.x+.4*p.y-1.4*sin(.38*p.y))
 if p.length()<16. and track<1.6: return "dirt"
 if absf(world.edit_offset(p.x,p.y))>.1 or weights.x>.53: return "dirt"
 return "grass"
