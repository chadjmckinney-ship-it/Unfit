extends RefCounted

# The six beds have baked seams. Slightly different playback rates keep
# simultaneous 16 s recordings from repeating in lockstep.
const BEDS={
 "breeze":[preload("res://audio/basin/breeze.res"),1.],
 "canopy":[preload("res://audio/basin/canopy.res"),.978],
 "ridge":[preload("res://audio/basin/ridge.res"),1.015],
 "insects":[preload("res://audio/basin/insects.res"),1.034],
 "air":[preload("res://audio/basin/air.res"),.987],
 "chorus":[preload("res://audio/basin/chorus.res"),1.021]
}
# Clip, min/max seconds, gain, distance and height above the ground.
const EVENTS={
 "grass":[preload("res://audio/basin/grass.res"),15.,38.,.093,5.,.6],
 "creak":[preload("res://audio/basin/creak.res"),28.,71.,.108,10.,6.],
 "call":[preload("res://audio/basin/call.res"),35.,86.,.062,27.,9.],
 "scree":[preload("res://audio/basin/scree.res"),28.,69.,.097,13.,2.],
 "echo":[preload("res://audio/basin/echo.res"),47.,106.,.064,34.,7.]
}
var beds={}
var voices={}
var waits={}
var rng=RandomNumberGenerator.new()
var last=Vector3.INF
var muted=false

func setup(parent):
 for id in BEDS:
  var p=AudioStreamPlayer.new()
  p.name="Basin_"+id
  p.stream=BEDS[id][0]
  p.pitch_scale=BEDS[id][1]
  p.volume_db=-80.
  parent.add_child(p)
  beds[id]=p
 for id in EVENTS:
  var p=AudioStreamPlayer3D.new()
  p.name="Basin_"+id
  p.stream=EVENTS[id][0]
  p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
  p.panning_strength=.84
  p.volume_db=-80.
  parent.add_child(p)
  voices[id]=p

func reset():
 last=Vector3.INF
 waits.clear()
 for p in beds.values()+voices.values():
  p.stop()
  p.volume_db=-80.

func pause(value):
 muted=value
 for p in beds.values()+voices.values(): p.stream_paused=value

func bed(id,level,dt,time):
 var p=beds[id]
 if not p.playing:
  if level<.0001: return
  p.play(fposmod(time*p.pitch_scale,p.stream.get_length()))
 var gain=lerpf(db_to_linear(p.volume_db),level,1.-exp(-dt*2.6))
 p.volume_db=linear_to_db(maxf(.0001,gain))
 if level<.0001 and gain<.0002: p.stop()

func mix(s,dt,damp,volume):
 var g=s.g
 if s.zone<=0. or volume<=0.:
  if last.is_finite(): reset()
  return
 if muted: return
 if not last.is_finite() or last.distance_squared_to(g.pos)>55.*55.:
  reset()
  rng.seed=hash(Vector3i(s.key,floori(g.elapsed),4729))
  for id in EVENTS:
   waits[id]=rng.randf_range(.32,1.)*EVENTS[id][1]
 last=g.pos
 # Follow the actual seed's tree stands and spires, including their edges.
 var cover=g.world.land.weights(Vector2(g.pos.x,g.pos.z))
 var woods=cover.x
 var rock=cover.y
 var meadow=maxf(0.,1.-woods-rock)
 var day=g.day
 var dark=1.-day
 var calm=1.-s.rain
 var gain=s.zone*damp*volume
 var wind=gain*(.16+.24*s.flurry)*(1.-.36*s.rain)
 # Leave a little of the local wind under the shared night sky.
 var local=wind*sqrt(1.-.81*dark*calm)
 bed("breeze",local*sqrt(meadow),dt,g.elapsed)
 bed("canopy",local*sqrt(woods),dt,g.elapsed)
 bed("ridge",local*sqrt(rock),dt,g.elapsed)
 bed("air",wind*.75*sqrt(dark*calm),dt,g.elapsed)
 bed("insects",gain*.073*day*calm*meadow,dt,g.elapsed)
 bed("chorus",gain*.117*dark*calm*(1.-.72*rock),dt,g.elapsed)
 var activity={
  "grass":meadow*(.73+.27*s.flurry)*(1.-.68*s.rain),
  "creak":woods*(.77+.23*s.flurry),
  "call":woods*calm*day,
  "scree":rock*(1.-.53*s.rain),
  "echo":dark*calm
 }
 for id in EVENTS:
  var spec=EVENTS[id]
  var p=voices[id]
  var weight=activity[id]
  var level=gain*weight*spec[3]
  if p.playing:
   var distance=p.position.distance_to(g.pos)
   level*=1.-smoothstep(spec[4]+6.,spec[4]+20.,distance)
   var fade=lerpf(db_to_linear(p.volume_db),level,1.-exp(-dt*8.))
   p.volume_db=linear_to_db(maxf(.0001,fade))
  if dt<=0. or s.zone*weight<.12: continue
  waits[id]-=dt
  if waits[id]>0. or p.playing: continue
  waits[id]=rng.randf_range(spec[1],spec[2])
  var offset=Vector2.from_angle(rng.randf()*TAU)*spec[4]*rng.randf_range(.76,1.13)
  # Survey coordinates stay fixed if the player turns or moves away.
  p.position=g.world.ground(g.pos.x+offset.x,g.pos.z+offset.y)+Vector3.UP*spec[5]
  p.pitch_scale=rng.randf_range(.91,1.09)
  p.volume_db=linear_to_db(maxf(.0001,level))
  p.play()
