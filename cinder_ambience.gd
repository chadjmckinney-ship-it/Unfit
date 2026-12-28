extends RefCounted

const Sounds=preload("res://cinder_sounds.gd")
# Loop resources include their own seam. Both play on the same local
# timeline so doubling back across a stand never restarts either track.
const TRACKS={
 "canopy":preload("res://audio/cinder_canopy.res"),
 "garden":preload("res://audio/cinder_garden.res")
}
# Relative to the quieter Canopy master, the Garden is 3.7 LU louder.
const CANOPY_GAIN=.245
const GARDEN_GAIN=.16
var beds={}
# Sparse, directional accents. The clicks are already in the recording.
# Min / max seconds between starts, gain, horizontal range, height.
const EVENTS={
 "flex":[30.,90.,.058,11.,6.],
 "fronds":[15.,42.,.075,7.,7.],
 "call":[45.,120.,.029,32.,8.],
 "trill":[13.,34.,.048,9.,3.]
}
var voices={}
var waits={}
var rng=RandomNumberGenerator.new()
var last=Vector3.INF
var muted=false

func setup(parent):
 for id in TRACKS:
  var p=AudioStreamPlayer.new()
  p.name="Cinder_"+id
  p.stream=TRACKS[id]
  p.volume_db=-80.
  parent.add_child(p)
  beds[id]=p
 for id in EVENTS:
  var p=AudioStreamPlayer3D.new()
  p.name="Forest_"+id
  p.stream=Sounds.sample_for(id)
  p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
  p.attenuation_filter_cutoff_hz=6400. if id=="call" else 12000.
  p.panning_strength=.84
  p.volume_db=-80.
  parent.add_child(p)
  voices[id]=p

func reset():
 last=Vector3.INF
 waits.clear()
 for p in beds.values():
  p.stop()
  p.volume_db=-80.
 for p in voices.values():
  p.stop()
  p.volume_db=-80.

func pause(value):
 muted=value
 for p in beds.values(): p.stream_paused=value
 for p in voices.values(): p.stream_paused=value

func start_region(s):
 rng.seed=hash(Vector2i(s.key,floori(s.g.elapsed)))
 for id in EVENTS:
  waits[id]=rng.randf_range(EVENTS[id][0]*.33,EVENTS[id][0])

# Equal-power crossfade between the two independent stereo recordings.
static func levels(garden):
 return Vector2(CANOPY_GAIN*sqrt(1.-garden),GARDEN_GAIN*sqrt(garden))

func bed_level(id,level,dt,time):
 var p=beds[id]
 if muted: return
 if not p.playing:
  if level<=.0001: return
  p.play(fposmod(time,p.stream.get_length()))
 var gain=lerpf(db_to_linear(p.volume_db),level,1.-exp(-dt*3.2))
 p.volume_db=linear_to_db(maxf(.0001,gain))
 if level<=.0001 and gain<.0002: p.stop()

func mix(s,dt,damp,volume):
 var g=s.g
 var cap=g.world.wilds.cap
 if cap.density<=0.:
  if last.is_finite(): reset()
  return 0.
 if not last.is_finite() or dt<=0. or last.distance_squared_to(g.pos)>55.*55.:
  reset()
  start_region(s)
 last=g.pos
 var hush=s.bloom.hush
 var air=damp*cap.density*(1.-smoothstep(.0,1.,hush))
 var garden=cap.garden
 var woods=1.-garden
 var dark=1.-g.day
 var storm=s.bloom.wind
 var gains=levels(garden)*air*volume*(1.-.64*storm)*(1.-.45*cap.discoveries.hiss)
 bed_level("canopy",gains.x,dt,g.elapsed)
 bed_level("garden",gains.y,dt,g.elapsed)
 var weights={
  "flex":woods*(.81+.19*storm),
  "fronds":woods*(.8+.2*storm),
  "call":woods*(1.-storm)*(.74+.26*dark),
  "trill":garden*(1.-.83*storm)*dark
 }
 for id in EVENTS:
  var p=voices[id]
  var spec=EVENTS[id]
  var gain=weights[id]*air*spec[2]*volume
  gain*=1.-.62*cap.discoveries.hiss
  if p.playing:
   var falloff=1.-smoothstep(spec[3]+9.,spec[3]+24.,p.position.distance_to(g.pos))
   var level=lerpf(db_to_linear(p.volume_db),gain*falloff,1.-exp(-dt*9.))
   p.volume_db=linear_to_db(maxf(.0001,level))
  if muted or dt<=0. or air*weights[id]<.035 or volume<=0.: continue
  waits[id]-=dt
  if waits[id]>0. or p.playing: continue
  waits[id]=rng.randf_range(spec[0],spec[1])
  var a=rng.randf_range(0.,TAU)
  var offset=Vector3(cos(a),0,sin(a))*spec[3]*rng.randf_range(.72,1.19)
  # The parent lives below the world origin shift. Store survey positions
  # like the boss voices so a sound stays put as the player turns or walks.
  p.position=g.pos+offset+Vector3.UP*spec[4]
  p.pitch_scale=rng.randf_range(.81,1.17)
  p.volume_db=linear_to_db(maxf(.0001,gain))
  p.play()
 return air
