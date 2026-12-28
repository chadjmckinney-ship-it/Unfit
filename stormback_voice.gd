extends Node
# What the Stormback sounds like, until he has clips of his own: every one of these is worked out in code the first time you
# come near his ground, on another thread, so nothing waits for it. Stand-ins. No download and no credits were spent on them.
const RATE=16000
# Loudness beside him, and how far off it carries in metres
const MIX={"bellow":[.9,130.],"down":[.9,130.],"whine":[.55,110.],"thunder":[1.,220.],"ground":[.9,120.],"crackle":[.35,60.],"zap":[.7,60.],
 "stomp":[.95,100.],"step":[.45,70.],"sweep":[.6,50.],"tink":[.55,40.],"shatter":[.9,110.],"break":[.75,70.]}
# Worked out once, whoever asks, and kept: a new world does not do it again
static var clips={}
static var raw={}
static var task=-1
var players=[]
var turn=0
var arcs=[]
var arc_turn=0
var rng=RandomNumberGenerator.new()

func _init():
 for i in 8:
  var a=AudioStreamPlayer.new()
  add_child(a)
  players.append(a)
 for i in 4:
  var a=AudioStreamPlayer.new()
  add_child(a)
  arcs.append(a)
# Starts the working out, if it has not been done
func ready_up():
 if task>=0 or not clips.is_empty(): return
 task=WorkerThreadPool.add_task(build)
func gather():
 if task<0 or not WorkerThreadPool.is_task_completed(task): return
 WorkerThreadPool.wait_for_task_completion(task)
 task=-1
 for id in raw:
  var a=AudioStreamWAV.new()
  a.format=AudioStreamWAV.FORMAT_16_BITS
  a.mix_rate=RATE
  a.data=raw[id]
  clips[id]=a
 raw.clear()

# near: 1 beside you, 0 at the far end of how far it carries
func say(id,far,pace=1.):
 gather()
 if not clips.has(id): return
 var loud=MIX[id][0]*pow(clampf(1.-far/MIX[id][1],0.,1.),1.4)
 if loud<.004: return
 var a
 if id=="crackle":
  arc_turn=(arc_turn+1)%arcs.size()
  a=arcs[arc_turn]
 else:
  turn=(turn+1)%players.size()
  a=players[turn]
 a.stream=clips[id]
 a.pitch_scale=pace*(1. if id in ["whine","thunder"] else rng.randf_range(.93,1.06))
 a.volume_db=linear_to_db(loud)
 a.play()
func hush():
 for a in players+arcs: a.stop()

# ---- the working out ----

static func wave(secs,f:Callable):
 var n=int(secs*RATE)
 var data=PackedByteArray()
 data.resize(n*2)
 for i in n: data.encode_s16(i*2,int(clampf(f.call(float(i)/RATE,float(i)/n),-1.,1.)*30000.))
 return data
static func build():
 var r=RandomNumberGenerator.new()
 r.seed=7717
 var s={"a":0.,"b":0.,"c":0.,"p":0.,"q":0.}
 # Smoothed hiss: how much of the last value it keeps says how dull it is
 var hiss=func(keep):
  s.a=s.a*keep+r.randf_range(-1.,1.)*(1.-keep)
  return s.a
 var low=func(keep):
  s.b=s.b*keep+r.randf_range(-1.,1.)*(1.-keep)
  return s.b
 var out={}
 # A chest the size of a room: a rough low note that sags, with breath over it
 out.bellow=wave(1.7,func(t,u):
  s.p+=TAU*lerpf(74.,49.,u)/RATE
  var buzz=sin(s.p)+.5*sin(s.p*2.)+.33*sin(s.p*3.02)+.2*sin(s.p*4.97)
  var env=smoothstep(0.,.12,u)*(1.-smoothstep(.62,1.,u))
  return (buzz*.36*(1.+.25*sin(t*31.))+hiss.call(.82)*.9)*env*.8)
 s.p=0.
 out.down=wave(2.6,func(t,u):
  s.p+=TAU*lerpf(66.,31.,u*u)/RATE
  var buzz=sin(s.p)+.5*sin(s.p*2.)+.3*sin(s.p*3.03)
  var env=smoothstep(0.,.08,u)*(1.-smoothstep(.5,1.,u))
  return (buzz*.4*(1.+.3*sin(t*17.))+hiss.call(.9)*1.1)*env*.75)
 s.p=0.
 # It builds: a thin rising note, and more and more spitting over it
 out.whine=wave(3.,func(t,u):
  s.p+=TAU*lerpf(190.,1150.,u*u)/RATE
  var spit=hiss.call(.2)*float(r.randf()>1.-.5*u)
  return (sin(s.p)*.18*(.6+.4*sin(t*lerpf(9.,38.,u)))+spit*.6)*smoothstep(0.,.25,u)*lerpf(.35,1.,u))
 s.p=0.
 # The crack first, then it rolls away
 out.thunder=wave(2.6,func(t,u):
  var crack=r.randf_range(-1.,1.)*exp(-t*42.)
  var tear=hiss.call(.55)*exp(-t*7.)*.8
  var roll=low.call(.985)*7.*exp(-t*1.5)*(.7+.3*sin(t*11.))
  return crack+tear+roll)
 # Into iron and down the strap: a thump, and a hum that dies
 out.ground=wave(1.,func(t,u):
  s.p+=TAU*118./RATE
  var hum=(sin(s.p)+.6*sign(sin(s.p*2.)))*.3*exp(-t*4.5)
  return r.randf_range(-1.,1.)*exp(-t*55.)*.9+hum+hiss.call(.6)*exp(-t*9.)*.5)
 s.p=0.
 out.crackle=wave(.11,func(t,u): return hiss.call(.15)*exp(-t*60.)*float(r.randf()>.35))
 out.zap=wave(.4,func(t,u):
  s.p+=TAU*132./RATE
  return (sign(sin(s.p))*.3+hiss.call(.25)*.8*float(r.randf()>.3))*exp(-t*8.))
 s.p=0.
 out.stomp=wave(.8,func(t,u):
  s.p+=TAU*lerpf(62.,27.,u)/RATE
  return sin(s.p)*.95*exp(-t*5.5)+low.call(.9)*2.2*exp(-t*14.))
 s.p=0.
 out.step=wave(.4,func(t,u):
  s.p+=TAU*lerpf(58.,30.,u)/RATE
  return sin(s.p)*.8*exp(-t*10.)+low.call(.93)*1.6*exp(-t*22.))
 s.p=0.
 out.sweep=wave(.55,func(t,u): return hiss.call(lerpf(.93,.6,sin(PI*u)))*2.2*pow(sin(PI*u),2.))
 # Off a plate with a charge in it: a ring, and a spit
 out.tink=wave(.22,func(t,u): return (sin(TAU*1930.*t)*.4+sin(TAU*2890.*t)*.25)*exp(-t*26.)+hiss.call(.1)*exp(-t*70.)*.5)
 # Amber the size of a door going to pieces
 var pings=[]
 for i in 14: pings.append([r.randf_range(0.,.45),r.randf_range(2100.,5200.),r.randf_range(.3,1.)])
 out.shatter=wave(1.2,func(t,u):
  var v=hiss.call(.1)*exp(-t*13.)*.8+low.call(.95)*2.*exp(-t*9.)
  for q in pings:
   if t>q[0]: v+=sin(TAU*q[1]*(t-q[0]))*.11*q[2]*exp(-(t-q[0])*16.)
  return v)
 out["break"]=wave(.65,func(t,u):
  return (sin(TAU*410.*t)*.3+sin(TAU*655.*t)*.22+sin(TAU*1213.*t)*.14)*exp(-t*9.)+hiss.call(.4)*exp(-t*24.)*.8)
 raw=out
