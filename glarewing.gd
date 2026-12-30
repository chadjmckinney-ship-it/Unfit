extends RefCounted
# The Glarewing: four metres across, with mirrors under both wings. It hunts the salt by daylight and it comes at you out of
# the sun, so the first you know of it is the herd going quiet, and the second is its shadow lying down on top of you. It
# stops following you just before it arrives: step across the shadow, not along it. Then it needs a lot of sky to come
# round in, low and slow with its belly to you, and that is the shot. Bring it down and it is only a big thing on the ground.
# flats_life.gd (land) runs this; h is creatures.gd, g is landing.gd. c.position is the ground under it, and c.high is how
# high its breastbone is on the same scale.

const Body=preload("res://glarewing_body.gd")
const HP=300.
# Its feet, at that speed, and how much of it gets through a block
const RAKE=56.
const LEAK=.35
const SHOVED=9.
# Its ring over the salt, and the closer one it flies round you: how wide, how high, how fast
const SOARS=[36.,31.,11.]
const STALKS=[27.,21.,13.]
# And the turn after a miss, as tight as it can make it
const WHEELS=[13.,6.,11.]
const SEES=95.
# Where a dive starts: this far out along the ground. How steep comes from the sun
const OUT=34.
const POISE=.85
const DIVES=23.
# How far out it starts to level off, and how far out it stops following you
const LEVELS=10.
const SET=10.5
# It hardly leads you. Run across it and it is past you; walk, or run along its line, and it isn’t
const LEADS=.2
# Height above your boots as it goes through
const PASS=1.25
const WIDE=1.2
const PULL=.65
const WHEEL=3.6
# In that turn a hit counts for more, and this much of it brings it down. More than that anywhere else
const OPEN=1.6
const DROPS=24.
const DROPS_DIVING=40.
const DROPS_ALOFT=85.
const DOWN=4.6
const CRASHED=5.6
const RISES=1.5
const MISSES=5
const PATIENCE=16.
const REST=45.
const COUNT=1
const AGAIN=600.
const NEXT=200.
# It needs the glare: not the first of the light, nor the last of it
const UP=70.
const HOME=80.
const ALOFT=["soar","stalk","line","poise","stoop","pull","wheel"]
const FIGHTING=["line","poise","stoop","pull","wheel","fall","stagger","rise"]

class Flight:
 # The middle of its ring
 var at=Vector3.ZERO
 var vel=Vector3.ZERO
 # The way a dive comes from, flat, and how steeply
 var from=Vector3.FORWARD
 var steep=.62
 # Fixed once it has made up its mind
 var line=Vector3.FORWARD
 var mark=Vector3.ZERO
 var locked=false
 var passes=0
 var jolt=0.
 # How long you have been somewhere it can't come
 var lost=0.
 var hit=false

var land:
 get: return h.flats
var h
var g
var rng
var wait=0.
var skin=preload("res://solid_animal.gd").new()

func setup(flats):
 h=flats.h
 g=flats.g
 rng=flats.rng
func reset(): pass
func wings(): return h.all.filter(func(c): return c.kind=="glarewing" and not c.state in ["dead","gone"])
func up(but=null): return h.all.any(func(c): return c.kind=="glarewing" and not is_same(c,but) and c.state in FIGHTING)

# The hours it hunts, out of the storms
func light():
 var clock=fposmod(g.elapsed,h.Clock.DAY)
 return clock>UP and clock<h.DUSK-HOME and land.flats().weather.storm<.25
func tick(dt,_night):
 wait-=dt
 # The herd gets to be out there for a while first
 if not land.inside or land.flats().pan(Vector2(g.pos.x,g.pos.z))<.5: wait=maxf(wait,14.)
 elif land.ready() and wait<=0.:
  wait=2.
  if light() and wings().size()<COUNT and arrive(): land.breath=.25
 for c in h.all:
  if c.kind=="glarewing" and (c.state=="stagger" or (c.state=="dead" and grounded(c))) and c.cuts<2 and c.position.distance_to(g.pos)<3.4: skin.press(g,solid(c).slice(0,2),c.position,c.dir,0.,dt)
 var near=wings()
 if not near.is_empty(): shine(near[0])
# The sun lying in the plates under it, which is what the mirrors throw back at you
func shine(c):
 var sky=land.flats()
 var sun=g.world.sun.global_basis.z
 var skin_=Body.own()
 skin_.set_shader_parameter("below",Vector3(sun.x,-sun.y,sun.z))
 skin_.set_shader_parameter("dazzle",smoothstep(.3,.75,sky.pan(Vector2(c.position.x,c.position.z)))*g.day*(1.-sky.weather.storm) if land.inside else 0.)

# ---- its shape ----

const PARTS=[["rump",Vector3(0,0,.25),"chest",Vector3(0,0,-.1),.20],["neck",Vector3.ZERO,"head",Vector3(0,0,-.2),.13],
 ["wl1",Vector3.ZERO,"wl3",Vector3.ZERO,.15],["wl3",Vector3(0,0,.12),"wl6",Vector3(0,0,.12),.14],["wr1",Vector3.ZERO,"wr3",Vector3.ZERO,.15],["wr3",Vector3(0,0,.12),"wr6",Vector3(0,0,.12),.14]]
func solid(c):
 var b=c.beast
 var to=c.transform*c.rig.transform*b.transform*b.bones.transform
 var out=[]
 for p in PARTS: out.append([to*(b.bones.get_bone_global_pose(b.index[p[0]])*p[1]),to*(b.bones.get_bone_global_pose(b.index[p[2]])*p[3]),p[4]])
 return out
# Moving fast and a long way off, it gets the benefit of a hand's breadth
func met(c,a,b): return solid(c).any(func(p):
 var q=Geometry3D.get_closest_points_between_segments(a,b,p[0],p[1])
 return q[0].distance_to(q[1])<p[2]+.12)
func floor_(c): return land.height(c.position.x,c.position.z) if land.inside else c.position.y
func grounded(c): return c.high<floor_(c)+.3

# ---- turning up ----

func arrive():
 var herd=land.bill.herds()
 for i in 12:
  var p=g.pos+Vector3(rng.randf_range(80.,120.),0,0).rotated(Vector3.UP,rng.randf()*TAU)
  if not h.life.unseen(p-g.pos) or land.amount(p)<.6 or not land.vacant(p,"glarewing",0.) or g.world.margin(Vector2(p.x,p.z))<30.: continue
  var c=land.spawn("glarewing",p)
  c.high=c.position.y+SOARS[1]+12.
  c.state="soar"
  c.rest=rng.randf_range(4.,9.)
  # Over the herd, if there is one. That is what it is really here for
  c.lot.at=herd[0].at if not herd.is_empty() else middle()
  c.lot.vel=h.flat(c.lot.at-c.position)*SOARS[2]
  return true
 return false
func launch(c):
 c.lot=Flight.new()
 c.lot.at=c.position
 c.high=c.position.y
# The nearest wide stretch of salt to you
func middle():
 var best=g.pos
 var most=-1.
 for i in 14:
  var p=g.pos+Vector3(4.*i,0,0).rotated(Vector3.UP,i*2.4)
  var worth=land.flats().pan(Vector2(p.x,p.z))+rng.randf()*.1
  if worth>most:
   most=worth
   best=p
 return best

# ---- flying ----

# Bend its way toward the one it wants, no tighter than it can turn, and go. It turns flat: up and down are their own thing
func glide(c,want,turn,push,dt):
 var f=c.lot
 var way=h.flat(f.vel)
 if way==Vector3.ZERO: way=c.dir
 var to=h.flat(want)
 if to!=Vector3.ZERO: way=way.rotated(Vector3.UP,clampf(way.signed_angle_to(to,Vector3.UP),-turn*dt,turn*dt))
 f.vel=way*move_toward(Vector2(f.vel.x,f.vel.z).length(),Vector2(want.x,want.z).length(),push*dt)+Vector3.UP*move_toward(f.vel.y,want.y,push*1.4*dt)
 move(c,f.vel*dt)
 face(c,way)
func move(c,step):
 c.position.x+=step.x
 c.position.z+=step.z
 c.high=maxf(c.high+step.y,floor_(c)+.5)
 c.pace=step.length()/maxf(.001,h.get_physics_process_delta_time())
func face(c,d):
 c.dir=d
 c.rotation.y=atan2(-d.x,-d.z)
# Round and round a place: [how wide, how high, how fast]
func ring(c,at,how,dt,turn=1.):
 var off=h.flat(c.position-at)
 if off==Vector3.ZERO: off=c.dir
 var to=at+off.rotated(Vector3.UP,c.side*.6)*how[0]-c.position
 to.y=0.
 var want=to.normalized()*how[2]
 want.y=clampf((at.y+how[1]-c.high)*.7,-5.,5.)
 glide(c,want,turn,6. if c.state!="wheel" else 11.,dt)

# ---- what it does ----

# Somebody out on the salt, under nothing, with nobody to run to
func fair():
 if not light() or not land.inside or g.shelter.roof or g.stormback.busy(): return false
 return land.flats().pan(Vector2(g.pos.x,g.pos.z))>.35 and not land.haven() and land.allowed(g.pos,"glarewing")
func run(c,dt,_night):
 var f=c.lot
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 if d>h.life.FAR_OFF+20. or (c.state in ["soar","leave"] and h.life.left_behind(c.position)):
  c.state="gone"
  return
 var ok=fair()
 f.lost=0. if ok else f.lost+dt
 if c.state in ["soar","stalk","line"] and (not light() or g.stormback.busy()): c.state="leave"
 match c.state:
  "soar":
   ring(c,f.at,SOARS,dt)
   if ok and c.rest<=0. and d<SEES: stalk(c,rng.randf_range(4.5,7.))
  "stalk":
   ring(c,g.pos,STALKS,dt,1.3)
   if f.lost>3.: soar(c,8.)
   elif c.t<=0.:
    if ok and not land.brawl(c) and choose(c):
     c.state="line"
     c.t=7.
     c.bored=0.
    else:
     # You are in among the glass, or busy with something else. It has all day, up to a point
     c.t=1.5
     c.bored+=1.5
     if c.bored>PATIENCE: soar(c,REST)
  "line":
   # Round to where the sun is behind it
   var at=start(f)
   var way=at-Vector3(c.position.x,c.high,c.position.z)
   glide(c,way.normalized()*clampf(way.length()*1.6,7.,17.),2.1,12.,dt)
   if f.lost>1.5: stalk(c,3.)
   elif way.length()<4.5:
    if not clear_lane(f.from,f.steep): stalk(c,1.)
    else:
     c.state="poise"
     c.t=POISE
     c.since=0.
     c.calls.call_out("cry")
     teach(c)
   elif c.t<=0.: stalk(c,1.)
  "poise":
   # Hangs there, wings up, its shadow lying on you
   var at=start(f)
   f.vel=f.vel.move_toward(((at-Vector3(c.position.x,c.high,c.position.z))*2.5).limit_length(8.5),30.*dt)
   move(c,f.vel*dt)
   turn_to(c,-f.from,dt*5.)
   if c.t<=0.: stoop(c)
  "stoop": dive(c,dt)
  "pull":
   glide(c,h.flat(f.line)*12.+Vector3.UP*3.2,1.6,17.,dt)
   if smack(c): return
   if c.t<=0.:
    c.state="wheel"
    c.t=WHEEL
    # Round whichever side you are on
    c.side=-1. if c.dir.cross(Vector3.UP).dot(to)>0. else 1.
    if not f.hit and d<45.: h.life.say("wheel","It turns like a freight barge. Shoot the bastard while it’s busy.")
  "wheel":
   ring(c,g.pos,WHEELS,dt,1.3)
   if c.t<=0.:
    f.passes+=1
    if f.passes>=MISSES: soar(c,REST)
    else: stalk(c,rng.randf_range(2.2,4.4))
  "fall": tumble(c,dt)
  "stagger":
   if c.t<=0.:
    c.state="rise"
    c.t=RISES
    f.vel=c.dir*3.
    c.calls.call_out("stroke")
  "rise":
   glide(c,c.dir*8.+Vector3.UP*6.,1.,9.,dt)
   if c.t<=0.: stalk(c,rng.randf_range(2.5,4.))
  "leave":
   glide(c,h.flat(-to)*15.+Vector3.UP*2.5,1.2,6.,dt)
   if d>115.: c.state="gone"
func stalk(c,secs):
 if c.state=="soar":
  c.calls.call_out("call")
  c.lot.passes=0
 c.state="stalk"
 c.t=secs
 c.lot.jolt=0.
 c.lot.hit=false
func soar(c,secs):
 c.state="soar"
 c.rest=secs
 c.bored=0.
 c.lot.jolt=0.
 var herd=land.bill.herds()
 if not herd.is_empty(): c.lot.at=herd[0].at
func teach(_c):
 if not g.combat.taught:
  g.combat.taught=true
  g.say("Something is coming down at you out of the sun. Hold right mouse to block. With it held, Space dodges the way you’re moving.",7.)
 else: h.life.say("glarewing","That shadow has no cloud, and it just picked you. It can’t steer at the end. Get your ass across the shadow, not along it.")
func turn_to(c,way,most):
 var off=c.dir.signed_angle_to(way,Vector3.UP)
 face(c,h.flat(c.dir.rotated(Vector3.UP,clampf(off,-most,most))))

# ---- the dive ----

# Out of the sun if it can. It gets less particular after the first
func choose(c):
 var f=c.lot
 var sun=g.world.sun.global_basis.z
 var steep=clampf(sun.y/maxf(.1,Vector2(sun.x,sun.z).length()),.35,.9)
 var ways=[]
 if f.passes==0 or rng.randf()<.55: ways.append([h.flat(sun),steep])
 var from=rng.randf()*TAU
 for i in 10: ways.append([Vector3.FORWARD.rotated(Vector3.UP,from+i*TAU/10.),rng.randf_range(.38,.62)])
 for w in ways:
  if not clear_lane(w[0],w[1]): continue
  f.from=w[0]
  f.steep=w[1]
  return true
 return false
# How high it is with this far still to go: straight down the slope of the light, levelling off at the last
func drop_at(steep,left):
 left=maxf(0.,left)
 var curve=steep/(2.*LEVELS)
 return PASS+(curve*left*left if left<LEVELS else curve*LEVELS*LEVELS+steep*(left-LEVELS))
func start(f): return g.pos+f.from*OUT+Vector3.UP*drop_at(f.steep,OUT)
# Nothing standing in the last of it, nor just the other side of you
func clear_lane(from,steep):
 for i in range(-5,8):
  var p=g.pos+from*(i*1.5)
  if not h.clear_at(p,1.2) or (land.inside and land.height(p.x,p.z)>g.pos.y+maxf(.7,drop_at(steep,i*1.5)-.8)): return false
 return h.ray(g.pos+Vector3.UP*1.5,g.pos+from*OUT+Vector3.UP*drop_at(steep,OUT),3).is_empty()
func stoop(c):
 var f=c.lot
 c.state="stoop"
 c.t=5.
 c.since=0.
 f.locked=false
 f.hit=false
 f.line=-f.from
 f.vel=-f.from*6.
 c.stare=0.
func dive(c,dt):
 var f=c.lot
 if not f.locked:
  f.mark=g.pos+h.life.drifting.limit_length(7.6)*LEADS
  var off=f.mark-c.position
  off.y=0.
  var most=1.5*dt
  if off.length()>1.: f.line=h.flat(f.line.rotated(Vector3.UP,clampf(f.line.signed_angle_to(h.flat(off),Vector3.UP),-most,most)))
  if off.length()<SET: f.locked=true
 var left=(f.mark-c.position).dot(f.line)
 var fast=minf(DIVES,Vector2(f.vel.x,f.vel.z).length()+30.*dt)
 var want=f.mark.y+drop_at(f.steep,left-fast*dt)
 var rise=clampf((want-c.high)/dt,-30.,12.)
 f.vel=f.line*fast+Vector3.UP*rise
 move(c,f.vel*dt)
 face(c,f.line)
 left-=fast*dt
 if left<13. and c.stare==0.:
  c.stare=1.
  c.calls.call_out("whoosh")
 if smack(c): return
 if not f.hit and caught(c): strike(c)
 if c.state!="stoop": return
 if left<-2.2 or c.t<=0.: pull(c)
func pull(c):
 c.state="pull"
 c.t=PULL
 c.since=0.
func caught(c):
 var f=c.lot
 var off=g.pos-c.position
 off.y=0.
 var along=off.dot(f.line)
 return along>-.9 and along<1.4 and absf(off.dot(f.line.cross(Vector3.UP)))<WIDE and absf(c.high-g.pos.y-PASS)<1.6 and h.ray(Vector3(c.position.x,c.high,c.position.z),g.pos+Vector3.UP*1.1,2).is_empty()
func strike(c):
 var f=c.lot
 f.hit=true
 var today=int(g.elapsed/h.Clock.DAY)
 var clean=g.combat.blocking and g.combat.guard_age<=g.combat.parry_window()
 var got=g.combat.take(RAKE,g.pos-f.line*4.,not clean,LEAK)
 if int(g.elapsed/h.Clock.DAY)!=today or c.state!="stoop": return # you went down, and the day was cleared
 match got:
  "dodged": f.hit=false
  "parried":
   # Turned over by its own feet
   c.calls.call_out("snap")
   knock(c,DOWN+g.combat.dazzle())
  "hit":
   c.calls.call_out("snap")
   g.combat.shove=f.line*12.
  "blocked":
   c.calls.call_out("snap")
   g.combat.shove=f.line*SHOVED
# It sees a clear way through a pane of glass, the same as any bird
func smack(c):
 if c.high-floor_(c)>4.: return false
 var f=c.lot
 var ahead=c.position+h.flat(f.vel)*1.2
 if h.clear_at(ahead,.55) and h.ray(Vector3(c.position.x,c.high,c.position.z),Vector3(ahead.x,c.high,ahead.z),2).is_empty(): return false
 c.calls.call_out("crash")
 f.vel=-h.flat(f.vel)*2.5
 knock(c,CRASHED)
 if not h.life.say("pane","It just flew face first into a window. Go stab it before it remembers you."): g.say("Glarewing is down. Now.",2.5,"SUIT   /   MOTION")
 return true

# ---- out of the air ----

func knock(c,secs):
 c.state="fall"
 c.left=secs
 c.since=0.
 c.lot.jolt=0.
 c.lot.vel.y=minf(c.lot.vel.y,1.5)
 var over=Vector2(c.lot.vel.x,c.lot.vel.z).limit_length(9.)
 c.lot.vel.x=over.x
 c.lot.vel.z=over.y
# Drops, still going the way it was going, and turning over. True once it is down
func sinks(c,dt):
 var f=c.lot
 f.vel.y=maxf(f.vel.y-17.*dt,-20.)
 var slow=exp(-dt*.9)
 var step=Vector3(f.vel.x*slow,f.vel.y,f.vel.z*slow)*dt
 f.vel.x*=slow
 f.vel.z*=slow
 # Not into the middle of a stand of glass
 var ahead=c.position+Vector3(step.x,0,step.z)
 if h.clear_at(ahead,.8) and g.world.margin(Vector2(ahead.x,ahead.z))>3.:
  c.position.x=ahead.x
  c.position.z=ahead.z
 c.high+=step.y
 var ground=floor_(c)+.2
 if c.high>ground: return false
 c.high=ground
 return true
func tumble(c,dt):
 c.rotation.y+=c.side*1.6*dt
 c.dir=-c.global_basis.z
 if not sinks(c,dt): return
 c.state="stagger"
 c.t=c.left
 c.since=0.
 c.lot.vel=Vector3.ZERO
 thud(c)
 if not h.life.say("down","On the ground it’s an angry umbrella. Go stab it."): g.say("Glarewing is down. Now.",2.,"SUIT   /   MOTION")
func thud(c):
 c.calls.call_out("land")
 (land.salt if land.flats().pan(Vector2(c.position.x,c.position.z))>.5 else land.fin.spray).burst(c.position,1.3)

# ---- hits and what is left ----

func soak(c,amount,_by):
 var f=c.lot
 if c.state in ["wheel","pull"]: amount*=OPEN
 f.jolt+=amount
 return amount
func struck(c):
 var f=c.lot
 var enough={"wheel":DROPS,"pull":DROPS,"poise":DROPS_DIVING,"stoop":DROPS_DIVING,"rise":DROPS}.get(c.state,DROPS_ALOFT)
 if c.state in ["fall","stagger"]: return
 if f.jolt>=enough: knock(c,DOWN)
 elif c.state in ["soar","leave"] and fair(): stalk(c,1.5)
func died(c):
 c.calls.position.y=c.high-c.position.y
 c.lot.vel=c.lot.vel.limit_length(9.)
 wait=NEXT
 land.clear_out(c,AGAIN)
 g.say("Glarewing down. Hold E to skin it.",4.,"SUIT   /   MOTION")
 g.save_game()
func prompt(c): return "HOLD E    "+("Skin" if c.cuts==0 else "Butcher")+" the Glarewing"
func reward(c):
 if c.cuts==1:
  var n=2 if c.ragged else 3
  g.bag[5]+=n
  g.say("Hide +%d"%n+("    /    Torn up by stones" if c.ragged else ""),3.,"SUIT   /   PACK")
  return
 c.life=60.
 g.say(g.food.butchered("glarewing",2),3.,"SUIT   /   PACK")

# ---- the look of it ----

func draw(c): c.beast.stroke=func(hard):
 if hard>.35 and c.position.distance_to(g.pos)<45.: c.calls.call_out("stroke")
func slump(c,amount):
 var b=c.beast
 c.rig.rotation=Vector3.ZERO
 b.shot=1.
 if amount>1.:
  # Out of a save, it came down a while ago
  c.high=floor_(c)+.2
  b.laid=1.
  b.slack=1.
 elif c.high>floor_(c)+.21 and sinks(c,amount*.2): thud(c)
 if c.high<floor_(c)+.21:
  c.high=floor_(c)+.2
  b.flat=1.
  b.slope=land.lean(c,1.) if land.inside else Vector2.ZERO
 c.rig.position=Vector3(0,c.high-c.position.y,0)
func pose(c,dt):
 var b=c.beast
 var f=c.lot
 var open=0.
 b.effort=-1.
 b.stoop=0.
 b.flare=0.
 b.talons=0.
 b.grip=0.
 b.shot=0.
 b.flat=0.
 b.gaze_=Vector2.ZERO
 var to=g.pos+Vector3.UP-Vector3(c.position.x,c.high,c.position.z)
 var down=clampf(atan2(to.y,Vector2(to.x,to.z).length()),-1.,.3)
 match c.state:
  "soar","leave": b.effort=-1.
  "stalk","wheel","line":
   b.gaze_=Vector2(h.life.watching(c,1.2),down*.7)
   if c.state=="line": b.effort=.5
  "poise":
   b.flare=.85
   b.effort=.7
   b.gaze_=Vector2(h.life.watching(c,1.),down)
   open=1. if c.since<.5 else .2
  "stoop":
   var left=(f.mark-c.position).dot(f.line)
   b.stoop=1.-smoothstep(9.,5.,left)
   b.talons=smoothstep(12.,6.,left)
   b.flare=.35*smoothstep(8.,3.,left)
   b.grip=1. if left<.6 or f.hit else 0.
   open=.5
  "pull":
   b.effort=.55
   b.grip=1. if c.since<.5 else 0.
   b.talons=1. if c.since<.35 else 0.
  "fall":
   b.shot=1.
   open=.6
  "stagger":
   # Beats at the ground with whatever will move
   b.flat=1. if c.t>.5 else 0.
   b.shot=.0
   b.slope=land.lean(c,1.) if land.inside else Vector2.ZERO
   open=.4+.3*sin(g.world.world_time*11.)
  "rise":
   b.effort=1.
   b.slope=Vector2.ZERO
 c.rig.position=Vector3(0,c.high-c.position.y+(.05*sin(c.since*13.) if c.state=="stagger" else 0.),0)
 c.rig.rotation=Vector3(0,0,sin(c.knock*15.)*.10*c.knock+(sin(c.since*9.)*.05 if c.state=="stagger" else 0.))
 c.calls.position.y=c.rig.position.y
 b.follow(c,dt,open)
