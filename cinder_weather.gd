extends RefCounted

const Clock=preload("res://planet_clock.gd")
const WARNING=30.
const RESIDUE=65.
var event_day=-1
var start=0.
var duration=0.
var strength=0.
var wind=0.
var shimmer=0.
var night=0.
var reply_at=-1.
var field=preload("res://cinder_drift.gd").new()

# Each five-day block has two storms, with the shorter interval first
# or last. Direct lookup also works after sleep, fast travel and loading.
func forecast(s,day:int):
 event_day=day
 var block=floori(day/5.)
 var index=posmod(day,5)
 if index!=1 and index!=(3 if s.roll(block,618)<.5 else 4):
  duration=0.
  return
 var dark=s.roll(day,619)<.20
 duration=180.+120.*s.roll(day,620)
 var first=Clock.SUNSET+95. if dark else 120.
 var last=(Clock.DAY-70. if dark else Clock.SUNSET-100.)-duration
 start=day*Clock.DAY+lerpf(first,last,s.roll(day,621))

func reset():
 event_day=-1
 reply_at=-1.
 field.reset()

func tick(s,cap,dt):
 var g=s.g
 var t=g.elapsed
 var day=floori(t/Clock.DAY)
 if event_day!=day: forecast(s,day)
 var age=t-start
 var veil=s.veil
 var quiet=veil.engaged or veil.progress>0. or (is_instance_valid(veil.actor) and veil.actor.awake>.05 and veil.actor.heart>0. and veil.actor.spent<.05)
 var zone=0. if quiet else cap.density
 var active=zone if duration>0. else 0.
 strength=active*smoothstep(0.,18.,age)*(1.-smoothstep(duration-24.,duration,age))
 wind=active*smoothstep(-WARNING,0.,age)*(1.-smoothstep(duration-19.,duration+5.,age))
 shimmer=active*smoothstep(duration-25.,duration,age)*(1.-smoothstep(duration,duration+RESIDUE,age))
 night=zone*(1.-g.day)
 if dt<=0. or g.message_time>0. or g.shelter.sheltered or night*strength<.4: return
 if cap.remark==0:
  g.say("I should remind you that virtually everything currently glowing is a respiratory hazard.",6.)
  cap.remark=1
  reply_at=t+7.25
 elif cap.remark==1 and t>=reply_at:
  g.say("Yes. It is beautiful.",4.)
  cap.remark=2

func apply(s):
 var w=s.w
 var env=w.env
 var cap=w.wilds.cap
 var t=s.g.elapsed
 var dark=1.-s.g.day
 var gold=Color("ffb859")
 var haze=Color("a67b56").lerp(Color("438cbc"),dark)
 env.fog_light_color=env.fog_light_color.lerp(Color("16315d"),night).lerp(haze,strength)
 env.fog_light_energy=lerpf(env.fog_light_energy,.267-.022*dark,strength)
 # The first few metres remain clear even at peak density.
 if strength>0.:
  env.fog_depth_begin=3.*strength
  env.fog_depth_end=lerpf(3.2/maxf(.01,env.fog_density),40.,strength)
  env.fog_depth_curve=lerpf(.54,1.48+.16*dark,strength)
  env.fog_density=lerpf(.98,.90,strength)
 env.fog_sky_affect=lerpf(env.fog_sky_affect,.93,strength)
 env.ambient_light_color=Color("c4d7fa" if w.inside_basin else "aec9ff").lerp(Color("6a87e1"),night).lerp(Color("b3bdce"),strength*s.g.day)
 env.ambient_light_energy*=1.-.34*strength*s.g.day
 w.sun.light_color=w.sun.light_color.lerp(Color("83b7ff"),night).lerp(gold,strength*s.g.day)
 if env.volumetric_fog_enabled:
  env.volumetric_fog_albedo=env.volumetric_fog_albedo.lerp(Color("477cc8"),night).lerp(haze,strength)
  w.sun.light_volumetric_fog_energy+=strength*.58
  env.volumetric_fog_density*=1.-.62*strength*s.g.day
 var state=Vector4(night,strength,shimmer,t)
 for mat in [cap.material,cap.paint,w.wilds.surface]:
  mat.set_shader_parameter("bloom_state",state)
 for mat in w.grass:
  mat.set_shader_parameter("bloom_state",state)
  if s.zone==0.: mat.set_shader_parameter("gust",wind*(.68+.25*sin(t*1.94)))
 field.draw(s,self)
