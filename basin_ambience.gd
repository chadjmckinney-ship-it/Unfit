extends Node3D

# Share the two stereo rain loops and the generated textures across worlds.
const RATE=16000
const CHANNELS=["wind","leaves","insects","rain","roof","heater","wreck","thunder","creak","hiss"]
static var bank={
 "rain":preload("res://audio/rain_outdoor.res"),
 "roof":preload("res://audio/rain_cabin.res")
}
var rain_cover=0.
var players={}
var targets={}
var volume=.72
var was_quiet=false
var forest=preload("res://cinder_ambience.gd").new()
var score=preload("res://mother_score.gd").new()
var chase=preload("res://strider_score.gd").new()
var radio=preload("res://wreck_radio.gd").new()

static func texture(kind):
 var stream=AudioStreamWAV.new()
 stream.mix_rate=RATE
 stream.format=AudioStreamWAV.FORMAT_16_BITS
 var rng=RandomNumberGenerator.new()
 rng.seed=kind.hash()
 var duration=7. if kind=="thunder" else (5.+rng.randf()*3.)
 if kind in ["split","crash"]: duration=.48 if kind=="split" else 1.18
 var samples=int(duration*RATE)
 var data=PackedByteArray()
 data.resize(samples*2)
 var slow=0.
 var mid=0.
 var soft=0.
 var old=0.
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
   "leaves":
    var a=sin(t*4.+sin(t*7.))*.31+.5+.18*sin(t*21.)
    x=(n-old)*.067*a+mid*.54*a
   "insects":
    var chirp=maxf(0.,sin(11.*t+sin(1.5*t)*3.))
    x=sin(t*18800.+1.2*sin(t*190.))*.105*chirp*chirp*(.55+.45*sin(t*3.))
    x+=sin(t*23600.+sin(t*71.))*.028*(.54+.46*sin(t*34.))
   "heater":
    if rng.randf()<.00085:
     hit=rng.randf_range(.12,.6)
     rng.randf() # Preserve the original seeded crackle timing.
    hit*=.974
    x=.96*slow+hit*n
   "wreck":
    x=.147*sin((TAU*3.)*t*31.+.47*sin(t*3.))+.053*sin((TAU*3.)*t*63.)+slow*.64
   "split":
    for delay in [.0,.07,.094,.21]:
     if t>delay: x+=(n*.65+mid*1.4)*exp(-(t-delay)*44.)
   "crash":
    x=(slow*5.6+mid*.45)*exp(-t*4.)+n*.29*exp(-t*3.)
    x+=sin(t*TAU*(85.-38.*t))*.5*exp(-t*6.)
   "thunder":
    var wave=0.
    for delay in [0.,.28,1.06,2.17]:
     if t>delay: wave+=exp(-(t-delay)*1.55)/(1.+delay)
    x=((slow-soft)*5.6+soft*6.+.22*mid)*wave
    x+=.51*mid*exp(-t*12.)
  var fade=.008 if kind in ["thunder","split","crash"] else .045
  x*=smoothstep(0.,fade,t)*smoothstep(0.,fade,duration-t)
  data.encode_s16(i*2,int(clampf(x,-.98,.98)*32760.))
  old=n
 stream.data=data
 if kind not in ["thunder","split","crash"]:
  stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
  stream.loop_end=samples
 return stream

func _ready():
 add_child(score)
 add_child(chase)
 add_child(radio)
 forest.setup(self)
 for kind in ["split","crash"]:
  if not bank.has(kind): bank[kind]=texture(kind)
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
 targets.thunder=.45 if indoors else .81
 players.thunder.volume_db=linear_to_db(maxf(.0001,targets.thunder*volume))
 players.thunder.play()

func mix(s,dt):
 var g=s.g
 var inside=s.sheltered
 var damp=.24 if inside else (.65 if g.shelter.roof else 1.)
 var bed=s.zone*damp
 var storm=s.rain
 var heat=g.builder.nearest_heat(g.pos,13.)
 var wreck=g.pos.distance_to(g.WRECK_POS)
 var cap=g.world.wilds.cap
 forest.mix(s,dt,damp,volume)
 # A live vent is a hazard cue, independent of the forest hush.
 var pressure=cap.discoveries.hiss
 targets.hiss=damp*pressure*(.22+.28*pressure)
 targets.creak=damp*(s.bloom.wind-.74*s.bloom.strength)*.53
 targets.wind=bed*(.09+.53*s.flurry)+damp*s.bloom.wind*(.52+.14*sin(g.elapsed*1.71))
 targets.leaves=bed*(.055+.36*s.flurry)*(1.-.62*storm)
 targets.insects=bed*(.075+.31*(1.-g.day))*(1.-storm)
 # Keep both recordings running. Crossfade through the porch mix without
 # restarting the drops or doubling their level. Allow a little rain through walls.
 var cover=1. if inside else (.57 if g.shelter.roof else 0.)
 rain_cover=cover if dt<=0. or storm<=0. else move_toward(rain_cover,cover,dt*.6)
 var angle=rain_cover*1.46
 targets.rain=s.zone*storm*cos(angle)
 targets.roof=s.zone*storm*sin(angle)
 targets.heater=s.zone*.54*(1.-smoothstep(1.,13.,g.pos.distance_to(heat.pos))) if heat else 0.
 targets.wreck=s.zone*damp*.55*(1.-smoothstep(3.,21.,wreck))
 if s.zone<=0.: targets.thunder=0.

func quiet(muted):
 if was_quiet!=muted:
  for p in players.values(): p.stream_paused=muted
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
