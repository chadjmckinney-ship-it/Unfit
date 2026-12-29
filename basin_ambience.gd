extends Node3D

# Share the rain, thunder and remaining generated textures across worlds.
const RATE=16000
const CHANNELS=["wind","rain","roof","heater","wreck","thunder","creak","hiss"]
static var bank={
 "thunder":preload("res://audio/basin/thunder.res"),
 "rain":preload("res://audio/rain_outdoor.res"),
 "roof":preload("res://audio/rain_cabin.res")
}
var rain_cover=0.
var players={}
var targets={}
var volume=.72
var was_quiet=false
var basin=preload("res://basin_sounds.gd").new()
var forest=preload("res://cinder_ambience.gd").new()
var footsteps=preload("res://footsteps.gd").new()
var harvesting=preload("res://harvest_audio.gd").new()
var construction=preload("res://construction_audio.gd").new()
var workshop=preload("res://workshop_audio.gd").new()
var score=preload("res://mother_score.gd").new()
var chase=preload("res://strider_score.gd").new()
var radio=preload("res://wreck_radio.gd").new()

static func texture(kind):
 var stream=AudioStreamWAV.new()
 stream.mix_rate=RATE
 stream.format=AudioStreamWAV.FORMAT_16_BITS
 var rng=RandomNumberGenerator.new()
 rng.seed=kind.hash()
 var duration=5.+rng.randf()*3.
 var samples=int(duration*RATE)
 var data=PackedByteArray()
 data.resize(samples*2)
 var slow=0.
 var mid=0.
 var soft=0.
 var hit=0.
 var phase=0.
 for i in samples:
  var t=float(i)/RATE
  var n=rng.randf_range(-1.,1.)
  slow+=(n-slow)*.017
  mid+=(n-mid)*.15
  soft+=(slow-soft)*.023
  var x=0.
  match kind:
   "hiss":
    x=(mid-slow)*.37+(n-mid)*.135
   "creak":
    # Slow trunk flex, then a short rasp as the gills open.
    var load=sin(t*1.38+.62*sin(t*3.9))
    phase+=.055+.019*load+.003*n
    x=(.28*sin(phase)+.1*sin(phase*2.13)+mid*.33+slow)*pow(maxf(0.,load),5.)
   "wind":
    x=(slow-soft)*3.4*(.78+.19*sin(t*2.3)+.08*sin(t*5.7))+.08*mid
   "heater":
    if rng.randf()<.00085:
     hit=rng.randf_range(.12,.6)
     rng.randf() # Preserve the original seeded crackle timing.
    hit*=.974
    x=.96*slow+hit*n
   "wreck":
    x=.147*sin((TAU*3.)*t*31.+.47*sin(t*3.))+.053*sin((TAU*3.)*t*63.)+slow*.64
  x*=smoothstep(0.,.045,t)*smoothstep(0.,.045,duration-t)
  data.encode_s16(i*2,int(clampf(x,-.98,.98)*32760.))
 stream.data=data
 stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 stream.loop_end=samples
 return stream

func _ready():
 add_child(footsteps)
 add_child(harvesting)
 add_child(construction)
 add_child(workshop)
 add_child(score)
 add_child(chase)
 add_child(radio)
 basin.setup(self)
 forest.setup(self)
 for kind in CHANNELS:
  if not bank.has(kind): bank[kind]=texture(kind)
  var player=AudioStreamPlayer.new()
  player.stream=bank[kind]
  player.volume_db=-80.
  add_child(player)
  players[kind]=player
  targets[kind]=0.
  if kind!="thunder": player.play()

func thunder(indoors):
 if volume<=0. or was_quiet: return
 targets.thunder=.23 if indoors else .47
 players.thunder.volume_db=linear_to_db(maxf(.0001,targets.thunder*volume))
 players.thunder.play()

func mix(s,dt):
 var g=s.g
 var inside=s.sheltered
 var damp=.24 if inside else (.65 if g.shelter.roof else 1.)
 var storm=s.rain
 var heat=g.builder.nearest_heat(g.pos,13.)
 var wreck=g.pos.distance_to(g.WRECK_POS)
 var cap=g.world.wilds.cap
 basin.mix(s,dt,damp,volume)
 forest.mix(s,dt,damp,volume)
 # A live vent is a hazard cue, independent of the forest hush.
 var pressure=cap.discoveries.hiss
 targets.hiss=damp*pressure*(.22+.28*pressure)
 targets.creak=damp*(s.bloom.wind-.74*s.bloom.strength)*.53
 # The original storm wind still belongs to Cindercap.
 var flats=g.world.wilds.flats.weather
 targets.wind=damp*(s.bloom.wind*(.52+.14*sin(g.elapsed*1.71))+flats.strength*(.17+flats.storm*.53))
 # Keep both recordings running. Crossfade through the porch mix without
 # restarting the drops or doubling their level. Allow a little rain through walls.
 var cover=1. if inside else (.57 if g.shelter.roof else 0.)
 rain_cover=cover if dt<=0. or storm<=0. else move_toward(rain_cover,cover,dt*.6)
 var angle=rain_cover*1.46
 targets.rain=s.zone*storm*cos(angle)
 targets.roof=s.zone*storm*sin(angle)
 targets.heater=s.zone*.54*(1.-smoothstep(1.,13.,g.pos.distance_to(heat.pos))) if heat else 0.
 targets.wreck=s.zone*damp*.55*(1.-smoothstep(3.,21.,wreck))
 if players.thunder.playing:
  var audible=maxf(s.zone,flats.strength)
  if audible<=0. or volume<=0.: players.thunder.stop()
  targets.thunder=audible*(.23 if inside else .47)
 else: targets.thunder=0.

func quiet(muted):
 if was_quiet!=muted:
  if muted:
   footsteps.silence()
   harvesting.silence()
   construction.silence()
  for p in players.values(): p.stream_paused=muted
  basin.pause(muted)
  forest.pause(muted)
  score.stream_paused=muted
  chase.stream_paused=muted
  radio.stream_paused=muted
  was_quiet=muted
 if muted: return
 var blend=1.-exp(-get_process_delta_time()*4.)
 for kind in players:
  var p=players[kind]
  var level=lerpf(db_to_linear(p.volume_db),targets[kind]*volume,blend)
  p.volume_db=linear_to_db(maxf(level,.0001))
