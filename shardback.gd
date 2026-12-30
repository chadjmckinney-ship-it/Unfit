extends RefCounted
# A boulder with a pulse. Three Shardbacks dig round the wreck, and mining near one annoys it: it stamps,
# and if you carry on it rolls up and comes at you. Slate halves every hit until it is on its back.
# creatures.gd (h) runs these alongside its own; g is landing.gd.

const COUNT=3
const HP=25.
const HEARS=12.
const CLOSE=3.
const STAMP=1.2
# Mining on for this long after the second stamp settles it. The boulder you were on when it looked up is free.
const ENOUGH=.3
# Stop mining this long and it goes back to digging
const CALM=4.
const CURL=.4
const SPEED=9.
const FAR=10.
const HIT=16.
# Four rolls and it has to lie down
const EFFORT=25.
const FLIPPED=4.
const KNOCKED=2.5
const DIZZY=1.5
const LEASH=20.
const PATIENCE=14.
const WRECK=14.
const HEARTH=8.
# How far it keeps from the others while it digs, and how wide it is rolled up
const PATCH=12.
const BODY=.3
# A Settlement Core clears the same ground of these as it does of Fleetlings
const LIKE="fleetling"
const FIGHTING=["stalk","curl","roll","stagger","dizzy","recover","winded"]

var h
var g
var day=-1
var killed=0
var wait=0.
var fresh=true
var warned=false
var flipped=false
var rng=RandomNumberGenerator.new()

func setup(creatures):
 h=creatures
 g=h.g
 rng.seed=g.world.layout.stream(77124)

func herd(): return h.all.filter(func(c): return c.kind=="shardback" and not c.pet and c.state!="dead" and c.state!="gone")
func fighting(): return herd().filter(func(c): return c.state in FIGHTING)
# Until you have made something to fight with, it only complains
func armed():
 for w in g.combat.WEAPONS:
  if g.combat.Gear.STATS.get(w.id,{}).has("Damage") and g.inventory.has_item(w.id): return true
 return false

# ---- where they live ----

func allowed(p):
 return p.distance_to(g.WRECK_POS)>=WRECK and not h.warded(p,LIKE) and not h.heater_near(p,HEARTH+1.) and g.world.margin(Vector2(p.x,p.z))>3.
# Ground that calls a fight off once you are standing on it
func haven(p): return p.distance_to(g.WRECK_POS)<WRECK-3. or h.warded(p,LIKE) or h.heater_near(p,HEARTH)!=null

func tick(dt,day_num):
 if day!=day_num:
  day=day_num
  killed=0
  wait=0.
  fresh=true
 wait-=dt
 if wait>0.: return
 wait=2.
 for i in COUNT-killed-herd().size():
  var home=patch(fresh)
  if home==null: break
  var c=h.spawn("shardback",home.at)
  c.home=home
  c.state="dig"
  c.t=rng.randf_range(2.,6.)
  h.turn(c,h.flat(home.rock-home.at),1.,9.)
  h.pets.again(c)
 fresh=false

# A boulder to dig round, or an emberroot once the boulders are gone. Coming back, never one you can see appear.
func patch(anywhere=false):
 var rocks=[]
 for r in g.world.harvestables:
  if r.kind=="rock" and not r.taken: rocks.append({"rock":r.pos,"of":r})
 var roots=[]
 for p in g.food.plants:
  if p.type==4 and not p.taken: roots.append({"rock":p.root.position,"of":p})
 for list in [rocks,roots]:
  for i in mini(40,list.size()*2):
   var q=list[rng.randi()%list.size()].duplicate()
   var d=q.rock.distance_to(g.pos)
   if d>90. or d<(CLOSE+6. if anywhere else 16.): continue
   if not anywhere and d<45. and g.aim.dot(h.flat(q.rock-g.pos))>.2: continue
   if herd().any(func(c): return c.position.distance_to(q.rock)<PATCH): continue
   q.at=beside(q.rock)
   if q.at!=null and h.life.trails.pen(q.at)==null: return q
 # With a Core on the wreck field they have nothing left but open ground further out
 if h.warded(g.WRECK_POS,LIKE) and g.world.Landscape.distance_left(Vector2(g.pos.x,g.pos.z))>=0.:
  var p=h.spot(LIKE,28.,60.)
  if p!=null and allowed(p) and not herd().any(func(c): return c.position.distance_to(p)<PATCH): return {"rock":p+Vector3(0,0,-.8),"of":null,"at":p}
 return null
func beside(rock):
 var from=rng.randf()*TAU
 for i in 10:
  for far in [1.1,1.6,2.2]:
   var p=rock+Vector3(far,0,0).rotated(Vector3.UP,from+i*TAU/10.)
   if h.clear_at(p,.42) and allowed(p) and not g.builder.pieces.any(func(b): return Vector2(b.pos.x-p.x,b.pos.z-p.z).length()<2.5): return g.world.ground(p.x,p.z)
 return null
func gone(home): return home==null or (home.of!=null and home.of.taken)

# ---- what sets one off ----

# The cutter is on a boulder at this spot
func mined(at):
 for c in herd():
  if c.position.distance_to(at)<HEARS: c.heard=0.
func warn(c,sure):
 c.sure=c.sure or sure
 if c.state=="warn" or c.state in FIGHTING: return
 c.state="warn"
 c.t=STAMP
 c.since=0.
 c.noise=0.
 c.calls.call_out("grumble")
 if not warned:
  warned=true
  g.say("That boulder has a pulse. It would like you to stop hitting its relatives." if c.heard<1. else "That boulder has a pulse. It would also like some room.",7.)
func struck(c):
 c.fed=false
 if c.state in FIGHTING: return
 warn(c,true)
# You fed it today, or you have one of its own along
func friendly(c): return c.fed or h.pets.kin("shardback")
func provoked(c,d,reach):
 if friendly(c): return false
 if c.heard<.25: warn(c,false)
 elif d<reach and absf(g.pos.y-c.position.y)<2.: warn(c,true)
 else: return false
 return true

func run(c,dt,night):
 c.t-=dt
 c.since+=dt
 c.heard+=dt
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 if d>h.LOST:
  c.state="gone"
  return
 match c.state:
  "idle","dig":
   c.state="dig"
   if provoked(c,d,CLOSE): return
   if night: c.state="sleep"
   elif gone(c.home) or not allowed(c.position): leave(c)
   else: potter(c,dt)
  "munch":
   # What you gave it takes some chewing
   if c.t<=0.:
    c.state="dig"
    c.t=3.
    c.sure=false
    if gone(c.home): c.home={"rock":c.position+c.dir*.8,"of":null,"at":c.position}
  "sleep":
   # Curled up it passes for a rock, until you mine beside it or walk into it
   if not provoked(c,d,1.5) and not night:
    c.state="dig"
    c.t=rng.randf_range(2.,5.)
  "walk":
   if provoked(c,d,CLOSE): return
   if c.home==null or c.since>30.:
    c.home=patch(true)
    c.since=0.
    # Nowhere to go for now: dig here if it may, otherwise it slips away
    if c.home==null:
     if allowed(c.position): c.home={"rock":c.position+c.dir*.8,"of":null,"at":c.position}
     elif d>25.: c.state="gone"
     else: go(c,h.steer(c,h.flat(c.position-g.pos)),2.4,dt)
     return
   var way=c.home.at-c.position
   way.y=0.
   if way.length()<.5:
    c.state="dig"
    c.goal=Vector3.ZERO
    c.t=3.
   else: go(c,h.track(c,c.home.at,dt),2.6 if way.length()>6. else 1.3,dt)
  "warn":
   h.turn(c,h.flat(to),dt,5.)
   if c.t>0.: return
   if c.heard<.1: c.noise+=dt
   var fed_up=c.sure or c.noise>=ENOUGH
   if fed_up and armed() and fighting().size()<2 and not haven(g.pos):
    c.state="stalk"
    c.t=0.
    c.bored=0.
    call_another(c)
   elif fed_up and (c.heard<.3 or d<CLOSE):
    # Still at it: stamp again
    c.t=STAMP+.9
    c.since=0.
    c.noise=0.
    c.calls.call_out("grumble")
   elif c.heard>CALM and c.since>CALM:
    c.sure=false
    c.state="dig"
    c.t=3.
    c.goal=Vector3.ZERO
  "stalk": stalk(c,h.flat(to),d,dt)
  "curl":
   h.turn(c,h.flat(to),dt,12.)
   if c.t<=0.:
    c.state="roll"
    c.goal=c.dir
    c.left=FAR
    c.struck=false
    c.wind=maxf(0.,c.wind-EFFORT)
  "roll": roll(c,to,d,dt)
  "stagger","dizzy","recover":
   if c.t<=0.: again(c)
  "winded":
   if c.t<=0.:
    c.wind=100.
    c.state="stalk"
    c.t=.6

func leave(c):
 c.state="walk"
 c.since=0.
 c.sure=false
 c.heard=99.
 if gone(c.home) or not allowed(c.home.at): c.home=null
func go(c,way,speed,dt):
 h.turn(c,way,dt,5.)
 h.go(c,way,speed,dt)
# Digs a while, then shuffles round to another side of its boulder
func potter(c,dt):
 c.wind=minf(100.,c.wind+dt*5.)
 var way=c.home.at-c.position
 way.y=0.
 if way.length()>.35:
  go(c,h.steer(c,h.flat(way),minf(1.2,way.length())),.8,dt)
  if c.t<-8.: c.home.at=c.position
  return
 h.turn(c,h.flat(c.home.rock-c.position),dt,3.)
 if c.t<=0.:
  c.t=rng.randf_range(5.,11.)
  var next=beside(c.home.rock)
  if next!=null and next.distance_to(c.position)<4.: c.home.at=next
func call_another(c):
 for o in herd():
  if o!=c and o.state in ["dig","walk"] and o.position.distance_to(c.position)<HEARS:
   warn(o,true)
   return

# ---- the fight ----

func stalk(c,way,d,dt):
 c.bored+=dt
 if d>LEASH or c.bored>PATIENCE or haven(g.pos):
  leave(c)
  return
 h.turn(c,way,dt,6.)
 var clear=lane(c,d)
 var free=not herd().any(func(o): return o!=c and o.state in ["curl","roll"])
 if clear and free and c.t<=0. and d<FAR-1.5 and (d>2.2 or c.t<-1.5):
  c.state="curl"
  c.t=CURL
  c.bored=0.
  c.calls.call_out("curl")
  if not g.combat.taught:
   g.combat.taught=true
   g.say("It is going to roll at you. Hold right mouse to block. With it held, Space dodges the way you’re moving.",7.)
 elif not clear and d<FAR:
  # Round whatever is in the way of its roll, or round you if you are somewhere it can't get to
  var to=h.track(c,g.pos,dt)
  h.go(c,to if h.arrives(c,g.pos) else h.steer(c,way.rotated(Vector3.UP,1.2*c.side)),2.6,dt)
 elif d>FAR-3.: h.go(c,h.track(c,g.pos,dt),3.6,dt)
 elif d<3.2: h.go(c,h.steer(c,-way),1.7,dt)
# Nothing solid between it and you
func lane(c,d):
 var step=h.flat(g.pos-c.position)
 for i in range(1,int((d-1.)/.6)+1):
  if not h.clear_at(c.position+step*i*.6,BODY): return false
 return h.can_reach(c,g.pos) and not h.barred(c.position,g.pos)

func roll(c,to,d,dt):
 # It can lean a little toward you, but only while you are still in front of it
 var way=h.flat(to)
 if not c.struck and way.dot(c.goal)>.35:
  c.goal=h.flat(c.goal.rotated(Vector3.UP,clampf(c.goal.signed_angle_to(way,Vector3.UP),-.8*dt,.8*dt)))
 var step=c.goal*SPEED*dt
 c.left-=SPEED*dt
 c.pace=SPEED
 c.dir=c.goal
 c.rotation.y=atan2(-c.dir.x,-c.dir.z)
 if solid(c,step):
  c.calls.call_out("crack")
  g.combat.burst(c.position+c.goal*BODY+Vector3.UP*.3,"a89a8a",12)
  flip(c,FLIPPED)
  return
 c.position+=step
 if not c.struck and d<BODY+.5 and absf(g.pos.y-c.position.y)<1.1:
  c.struck=true
  var today=int(g.elapsed/h.Clock.DAY)
  var met=g.combat.take(HIT,c.position)
  if int(g.elapsed/h.Clock.DAY)!=today: return # you went down, and the day was cleared
  match met:
   "parried": flip(c,FLIPPED+g.combat.dazzle())
   "blocked": flip(c,KNOCKED)
   "hit":
    g.combat.shove=c.goal*8.
    c.state="recover"
    c.t=1.1
  if met!="dodged": return
 if c.left<=0.:
  c.state="dizzy"
  c.t=DIZZY
func solid(c,step):
 var p=c.position+step
 if not h.clear_at(p,BODY) or g.world.margin(Vector2(p.x,p.z))<1.2: return true
 if h.floor_at(p)-c.position.y>.5 or h.barred(c.position,p+c.goal*BODY): return true
 return not h.ray(c.position+Vector3.UP*.35,p+c.goal*BODY+Vector3.UP*.35,2).is_empty()
func flip(c,secs):
 c.state="stagger"
 c.t=secs
 c.since=0.
 c.push=-c.goal*3.
 if not flipped:
  flipped=true
  g.say("It is stuck on its back and furious. The survey has no entry for this. It never got one to hold still.",7.)
func again(c):
 c.since=0.
 if c.wind<=.01:
  c.state="winded"
  c.t=h.WINDED
  g.say("Shardback is winded. Now.",2.5,"SUIT   /   MOTION")
 else:
  c.state="stalk"
  c.t=.7

# ---- the look of it ----

func draw(c):
 h.sculpted(c,"shardback")
 c.calls=h.AnimalVoice.new("shardback")
 c.add_child(c.calls)
 var w=g.world
 var skull=BoneAttachment3D.new()
 skull.bone_name="head"
 c.beast.bones.add_child(skull)
 for s in [-1,1]:
  var socket=w.group(skull,Vector3(s*.084,.025,-.137))
  socket.rotation=Vector3(.16,-s*.94,0)
  c.eyes.append(w.orb(socket,Vector3.ZERO,Vector3.ONE*.05,"e8901f"))
  c.eyes[-1].material_override=h.Beast.gaze("shardback")
func animate(c,dt):
 c.knock=maxf(0.,c.knock-dt*4.)
 var clock=g.world.world_time+c.get_instance_id()%17
 var nose=0.
 var yaw=0.
 var low=0.
 var tip=0.
 var open=.03
 var paws=c.beast.paws
 for i in 4: paws[i]=Vector3.ZERO
 match c.state:
  "dig":
   if c.pace<.1:
    # Scrapes with one hand, then the other, nose in the hole, and looks up now and then
    var busy=smoothstep(-.5,-.2,sin(clock*.55))
    # You hear it at it before you see it, if you are listening
    if busy>.9 and fposmod(clock*1.15,1.)<dt*1.15 and c.calls.rng.randf()<.7 and c.position.distance_to(g.pos)<14.: c.calls.call_out("dig")
    nose=-.5*busy+.08*sin(clock*6.5)*busy
    for i in [0,2]:
     var u=fposmod(clock*1.15+(.5 if i else 0.),1.)
     paws[i]=Vector3(0,.075*sin(PI*clampf(u*2.4,0.,1.)),-.06*sin(PI*clampf(u*2.4,0.,1.))+.07*smoothstep(.42,.85,u)*(1.-smoothstep(.85,1.,u)))*busy
  "warn":
   # Head up, then one front foot and the other
   nose=.34
   var u=c.since/STAMP
   if u<1.:
    var i=0 if u<.5 else 2
    var part=fposmod(u*2.,1.)
    paws[i]=Vector3(0,.15*sin(PI*minf(1.,part/.72)),-.03)
    tip=.1*sin(PI*minf(1.,part/.72))
    if int(u*2.-.72)!=int(u*2.-.72-dt*2./STAMP) or (u*2.-.72>=0. and u*2.-.72-dt*2./STAMP<0.):
     c.calls.call_out("stamp")
     var foot=c.global_basis*Vector3(-.2 if i==0 else .2,0,-.25)
     g.combat.burst(c.position+foot+Vector3.UP*.04,"a08a66",5,1.6)
   open=.35
   yaw=.12*sin(clock*3.)
  "stalk":
   nose=.12
   open=.2
  "dizzy":
   nose=-.12
   yaw=.5*sin(clock*5.)
   low=-.03
  "winded":
   low=-.1
   nose=-.35+.08*sin(clock*8.)
   open=.3+.1*sin(clock*8.)
  "stagger": open=.4+.2*sin(clock*13.)
  "munch":
   nose=-.34+.07*sin(clock*9.)
   open=.2+.18*sin(clock*18.)
 # Yours, and pleased about it: it bounces on its front feet and wags all of itself
 var happy=maxf(0.,c.get_meta("happy",0.)-dt) if c.pet else 0.
 if c.pet: c.set_meta("happy",happy)
 var glee=smoothstep(0.,.6,happy) if c.state in ["follow","dig"] and c.pace<.1 else 0.
 if glee>0.:
  nose=lerpf(nose,.3,glee)
  yaw+=.2*sin(clock*9.)*glee
  tip+=.09*absf(sin(clock*9.))*glee
  for i in [0,2]: paws[i]+=Vector3(0,.07*maxf(0.,sin(clock*9.+(PI if i else 0.))),0)*glee
 # Over onto its back, rocking and kicking, and round again when it finds its feet
 var over=c.state=="stagger" and c.t>.35
 c.turned=move_toward(c.turned,PI if over else 0.,dt*(13. if over else 8.))
 var back=(1.-cos(c.turned))*.5
 c.rig.rotation.z=c.turned+(.17*sin(clock*8.5)*back if over else 0.)+sin(c.knock*15.)*.1*c.knock
 c.beast.sag=lerpf(c.beast.sag,low,minf(1.,dt*8.))
 c.rig.position.y=c.beast.sag*(1.-back)+back*(.6+(.16*sin(PI*clampf(c.since/.32,0.,1.)) if over else 0.))
 c.rig.position.x=sin(c.knock*22.)*.06*c.knock
 c.rig.rotation.x=lerpf(c.rig.rotation.x,tip,minf(1.,dt*18.))
 c.head.rotation.x=lerpf(c.head.rotation.x,nose,minf(1.,dt*9.))
 c.head.rotation.y=lerpf(c.head.rotation.y,yaw,minf(1.,dt*9.))
 c.beast.follow(c,dt,open)
 for e in c.eyes: e.visible=not c.beast.ball.visible

# ---- saving ----

func serialize():
 var today=int(g.elapsed/h.Clock.DAY)
 return {"day":today,"killed":mini(killed,COUNT) if day==today else 0,"warned":warned,"flipped":flipped}
func deserialize(d):
 day=-1
 killed=0
 wait=0.
 fresh=true
 warned=false
 flipped=false
 if not d is Dictionary: return
 day=int(d.get("day",-1))
 killed=clampi(int(d.get("killed",0)),0,COUNT)
 warned=d.get("warned",false)==true
 flipped=d.get("flipped",false)==true
