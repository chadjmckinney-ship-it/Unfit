extends RefCounted
# The Sicklefin: nearly seven metres of it, lying under a dune with only its sail out, and a glass sail among glass sails is
# hard to pick out. It feels your feet through the sand. The sail shivers, and then all of it comes out at you at once. If it
# misses it lies there, winded, on top of the sand, and that is the time to hit it. It can't dig in salt.
# flats_life.gd (land) runs this; h is creatures.gd, g is landing.gd.

const Body=preload("res://sicklefin_body.gd")
const HP=620.
# Out of the sand at you, and a snap once it is lying there. With no armor and nothing in you, the first is the end of it.
const LUNGE=95.
const BITE=58.
# How much of a lunge gets through a block, and how fast it throws you back
const LEAK=.35
const SHOVED=11.
# How far off it feels you standing, walking and running
const STILL=4.
const WALKING=11.
const RUNNING=18.
# The warning. It stops following you this long before it comes
const SHIVER=.62
const SET=.13
const AIR=1.1
# How many seconds ahead of you it aims
const LEADS=.5
const NEAR=2.6
const REACH=8.4
const BITES=3.35
const BITE_TELL=.6
const DIVE=1.8
# On its side of a miss: how long it lies there, and how long when it came down on something it can't dig in
const BEACHED=3.6
const GROUNDED=6.
const STUNNED=3.5
const SWIMS=8.4
const HAULS=2.3
# Radians a second it can come round on top of the sand, and under it
const TURNS=1.35
const VEERS=3.
const RING=10.
# It goes back down when it has had this many bites at you, or been up this long for nothing, or has taken this much
const TWICE=2
const STAYS=6.5
const SORE=105.
const LOST=36.
const PATIENCE=16.
const COUNT=2
const APART=48.
const AGAIN=600.
# How much of a hit the sand over it takes
const COVERED=.65
const FIGHTING=["shiver","lunge","swim","dive","surface","bite","recover","winded","stagger"]
const UNDER=["lurk","swim","shiver","leave"]

var land:
 get: return h.flats
var life:
 get: return h.life
var h
var g
var rng
var wait=0.
var skin=preload("res://solid_animal.gd").new()
var spray=preload("res://flats_spray.gd").new()

func setup(flats):
 h=flats.h
 g=flats.g
 rng=flats.rng
 spray.begin(h)

func fins(): return h.all.filter(func(c): return c.kind=="sicklefin" and not c.state in ["dead","gone"])
func up(but=null): return h.all.any(func(c): return c.kind=="sicklefin" and not is_same(c,but) and c.state in FIGHTING)
func reset(): spray.clear_all()

func tick(dt):
 wait-=dt
 spray.settle(dt)
 if land.ready() and wait<=0.:
  wait=2.
  if fins().size()<COUNT and arrive(): land.breath=.25
 for c in h.all:
  if c.kind!="sicklefin" or c.state=="gone" or c.cuts>=2 or c.position.distance_to(g.pos)>8.: continue
  # In the air it goes through you rather than round you; the hit is what moves you
  if c.state!="lunge": skin.press(g,solid(c),c.position,c.dir,c.pace,dt)

# ---- its shape, for running into and for hitting ----

# Capsules along the bones, in the drawing's own metres: a bone and a spot on it, another, and how thick
const PARTS=[["chest",Vector3(0,.10,-.72),"chest",Vector3(0,.10,.05),.36],["neck",Vector3(0,.02,.05),"head",Vector3(0,-.03,-.42),.29],["head",Vector3(0,-.10,-.42),"head",Vector3(0,-.12,-.66),.17],
 ["body",Vector3(0,.04,-.15),"tail1",Vector3.ZERO,.30],["tail1",Vector3.ZERO,"tail2",Vector3(0,.02,0),.24],["tail2",Vector3(0,.02,0),"tail3",Vector3(0,.03,0),.18],["tail3",Vector3(0,.03,0),"tail4",Vector3(0,.02,0),.13],["tail4",Vector3(0,.02,0),"tail5",Vector3(0,0,.4),.09],
 ["fl1",Vector3.ZERO,"fl2",Vector3.ZERO,.12],["fl2",Vector3.ZERO,"fl3",Vector3.ZERO,.10],["fr1",Vector3.ZERO,"fr2",Vector3.ZERO,.12],["fr2",Vector3.ZERO,"fr3",Vector3.ZERO,.10],
 ["fin",Vector3(0,.05,-.25),"fint",Vector3(0,.18,.40),.07],["fin",Vector3(0,.05,.25),"fint",Vector3(0,-.02,.30),.07]]
const TRUNK=6
# Where the sail starts in that list
const SAIL=12
func solid(c,few=99):
 var b=c.beast
 var to=c.transform*c.rig.transform*b.transform*b.bones.transform
 var out=[]
 for p in PARTS.slice(0,few):
  out.append([to*(b.bones.get_bone_global_pose(b.index[p[0]])*p[1]),to*(b.bones.get_bone_global_pose(b.index[p[2]])*p[3]),p[4]*b.SIZE])
 return out
# The part of its body closest to you, along the ground
func nearest(c,from):
 if c.state in UNDER or c.position.distance_to(from)>16.: return c.position
 var best=c.position
 var least=INF
 for p in solid(c,TRUNK):
  var at=Geometry3D.get_closest_point_to_segment(Vector3(from.x,0,from.z),Vector3(p[0].x,0,p[0].z),Vector3(p[1].x,0,p[1].z))
  var far=Vector2(at.x-from.x,at.z-from.z).length()-p[2]*.5
  if far<least:
   least=far
   best=at
 return Vector3(best.x,c.position.y,best.z)
func met(c,a,b): return solid(c).slice(SAIL if c.state in UNDER else 0).any(func(p):
 var q=Geometry3D.get_closest_points_between_segments(a,b,p[0],p[1])
 return q[0].distance_to(q[1])<p[2]+.05)
func mouth(c): return c.position+c.dir*1.75

# ---- turning up ----

# In open sand a little way off a stand of glass, where one more fan of it is nothing to look at
func arrive():
 var found=[]
 for tile in g.world.wilds.tiles.values():
  for sail in tile.get("sails",[]):
   var off=sail.pos-g.pos
   off.y=0.
   if off.length()>42. and off.length()<118. and life.handy(off): found.append(sail.pos)
 for i in mini(8,found.size()):
  var p=found[rng.randi()%found.size()]
  p+=Vector3(rng.randf_range(6.,12.),0,0).rotated(Vector3.UP,rng.randf()*TAU)
  if not fits(p): continue
  var c=land.spawn("sicklefin",p)
  c.state="lurk"
  return true
 return false
func fits(p):
 if not land.sand(p) or not h.clear_at(p,1.4) or not land.allowed(p,"sicklefin") or not land.vacant(p,"sicklefin",APART) or land.steep(p)>.42 or land.built_on(p,14.): return false
 # Room to come out of it, most ways round
 var open=0
 for k in 8:
  var q=p+Vector3(6.,0,0).rotated(Vector3.UP,k*TAU/8.)
  if h.clear_at(q,1.) and land.sand(q): open+=1
 return open>=6

# ---- what it does ----

func run(c,dt):
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 var way=h.flat(to)
 if d>life.FAR_OFF or (c.state=="lurk" and life.left_behind(c.position)):
  c.state="gone"
  return
 if c.state in ["swim","surface","shiver"] and (land.haven() or d>LOST): give_up(c)
 match c.state:
  "lurk":
   # It keeps its nose toward you, slowly enough that you could miss it
   if d<24.: swing(c,way,dt*.22)
   if d<30. and g.message_time<=0. and g.aim.dot(-way)>.94 and h.ray(g.pos+Vector3.UP*1.6,c.position+Vector3.UP*.8,3).is_empty(): life.say("sicklefin","I count one more pane of glass here than I did a moment ago. Mind where you put your feet.")
   if d<feels() and fair(c) and not land.haven() and not land.brawl(c): rouse(c,d)
  "shiver":
   if c.t>SET: swing(c,h.flat(to+life.drifting.limit_length(7.6)*.3),dt*1.3)
   if c.t<=0.: leap(c,to)
  "lunge": fly(c,to,dt)
  "swim": swim(c,way,d,dt)
  "leave":
   # Off somewhere you aren't, and down again
   if c.t<=0. or d>30.: lie(c)
   else: under(c,c.position-way*9.,SWIMS*.7,dt)
  "winded","stagger","recover":
   if c.t<=0.: rise(c)
  "surface": crawl(c,way,d,dt)
  "bite":
   if c.t>SET: swing(c,way,dt*1.2)
   if c.t<=0.: snap(c,way,d)
  "dive":
   var u=1.-c.t/DIVE
   if u>.4: h.go(c,c.dir,lerpf(0.,5.,smoothstep(.4,1.,u)),dt)
   if not c.struck and u>.42:
    c.struck=true
    spray.burst(c.position+c.dir*1.4,1.1,c.dir*.4)
    c.calls.call_out("dig")
   if c.t<=0.:
    c.state="leave" if c.sure else "swim"
    c.t=9.
    c.left=rng.randf_range(1.6,3.)
    c.bored=0.

func feels():
 var pace=life.drifting.length()
 return STILL if pace<.6 else WALKING if pace<5.5 else RUNNING
# Not up on a rock, and nothing solid between you
func fair(c): return absf(g.pos.y-c.position.y)<3.2 and h.can_reach(c,g.pos)
func rouse(c,d):
 c.sure=false
 c.bored=0.
 c.noise=0.
 if not g.combat.taught:
  g.combat.taught=true
  g.say("There is something under the sand. When the sail shivers, it is coming out. Hold right mouse to block. With it held, Space dodges the way you’re moving.",7.)
 if d>NEAR and d<REACH-.8 and lane(c): shiver(c)
 else:
  c.state="swim"
  c.left=0.
  c.calls.call_out("hiss")
func shiver(c):
 c.state="shiver"
 c.t=SHIVER
 c.since=0.
 c.calls.call_out("rattle")
# Nothing solid in the way of all that
func lane(c):
 var step=g.pos-c.position
 step.y=0.
 var far=step.length()
 step=h.flat(step)
 if h.barred(c.position,g.pos) or not h.can_reach(c,g.pos): return false
 for i in range(1,int((far-.6)/.8)+1):
  if not h.clear_at(c.position+step*i*.8,.55): return false
 return true

# ---- out of the sand ----

func leap(c,to):
 c.state="lunge"
 c.t=AIR
 c.since=0.
 c.struck=false
 # Down again yet?
 c.flared=false
 c.rounds=0
 # At where you are going to be. Turn, dodge or stand and block
 var ahead=to+life.drifting.limit_length(7.6)*LEADS
 c.goal=h.flat(ahead)
 if c.goal==Vector3.ZERO or c.goal.dot(c.dir)<.5: c.goal=c.dir
 c.left=clampf(ahead.length()-.3,3.2,REACH)
 face(c,c.goal)
 c.calls.call_out("burst")
 c.calls.call_out("roar")
 spray.burst(c.position+c.goal*1.2,1.7,c.goal*.35)
# How far along its jump it is, for how far through the time
static func flight(u): return clampf((u-.12)/.62,0.,1.)
func fly(c,to,dt):
 var u=1.-clampf(c.t/AIR,0.,1.)
 var step=(flight(u)-flight(1.-minf(1.,(c.t+dt)/AIR)))*c.left
 var from=c.position
 if step>0.:
  h.go(c,c.goal,step/dt,dt)
  # Into a rock, a wall or a stand of glass. That is worse for it than missing
  if (c.position-from).dot(c.goal)<step*.35 and u>.2 and u<.7:
   drop(c,"stagger",STUNNED)
   c.push=-c.goal*3.
   c.calls.call_out("crash")
   spray.burst(c.position+c.goal*1.6,1.1)
   if not life.say("glass","It has hit something harder than it is. It is a short list. Now."): g.say("Sicklefin is stunned. Now.",2.5,"SUIT   /   MOTION")
   return
 if not c.struck and u>.2 and u<.78 and caught(c): strike(c)
 if c.state!="lunge": return
 if u>.66 and not c.flared:
  c.flared=true
  c.calls.call_out("land")
  spray.burst(c.position,1.9)
  var near=clampf(1.-c.position.distance_to(g.pos)/16.,0.,1.)
  g.combat.kick+=Vector3(-.045,0,.03)*near
 if c.t<=0.:
  if c.struck: drop(c,"recover",.9)
  else:
   var stuck=not land.sand(c.position)
   drop(c,"winded",GROUNDED if stuck else BEACHED)
   if stuck and life.say("salt","It can’t dig in that. It is as surprised as you are. Take your time."): return
   if not life.say("beached","It is out of its depth, and its breath. Now."): g.say("Sicklefin is beached. Now.",2.,"SUIT   /   MOTION")
func caught(c):
 var from=c.position
 var near=Geometry3D.get_closest_point_to_segment(Vector3(g.pos.x,0,g.pos.z),Vector3(from.x,0,from.z),Vector3(from.x,0,from.z)+c.goal*1.95)
 return Vector2(near.x-g.pos.x,near.z-g.pos.z).length()<1.12 and absf(g.pos.y-from.y)<2.1 and h.can_reach(c,g.pos)
func strike(c):
 c.struck=true
 var today=int(g.elapsed/h.Clock.DAY)
 var clean=g.combat.blocking and g.combat.guard_age<=g.combat.parry_window()
 var got=g.combat.take(LUNGE,c.position-c.goal,not clean,LEAK)
 if int(g.elapsed/h.Clock.DAY)!=today or c.state!="lunge": return # you went down, and the day was cleared
 match got:
  "dodged": c.struck=false
  "parried":
   drop(c,"stagger",STUNNED+g.combat.dazzle())
   c.push=-c.goal*2.5
   c.calls.call_out("snap")
  "hit":
   c.calls.call_out("snap")
   var side=c.goal.cross(Vector3.UP)
   g.combat.shove=h.flat(c.goal+side*(.7 if side.dot(g.pos-c.position)>=0. else -.7))*13.
  "blocked":
   c.calls.call_out("snap")
   g.combat.shove=c.goal*SHOVED
# On top of the sand, and not about to do anything for a while
func drop(c,state,secs):
 c.state=state
 c.t=secs
 c.since=0.
 c.noise=0.
func rise(c):
 if land.haven() or c.position.distance_to(g.pos)>LOST: c.sure=true
 c.state="surface"
 c.left=STAYS if not c.sure else 0.
 c.rest=.35

# ---- on top of it ----

func crawl(c,way,d,dt):
 c.left-=dt
 var deep=land.sand(c.position)
 if deep and (c.left<=0. or d>7.5 or c.noise>=SORE or c.rounds>=TWICE):
  c.state="dive"
  c.t=DIVE
  c.struck=false
  return
 if d<BITES and c.dir.dot(way)>.62 and c.rest<=0. and fair(c):
  c.state="bite"
  c.t=BITE_TELL
  c.since=0.
  c.calls.call_out("hiss")
  return
 var want=way
 # On salt or rock it wants to be back in the sand more than it wants you
 if not deep and (c.home==null or c.rest<-3.): c.home=shore(c)
 if not deep and c.home!=null and d>BITES: want=h.flat(c.home.at-c.position)
 elif deep: c.home=null
 swing(c,want,dt)
 if d>2.5 or want!=way: h.go(c,c.dir,HAULS*clampf(c.dir.dot(want),.1,1.),dt)
func shore(c):
 c.rest=0.
 var best=null
 var least=INF
 for i in 40:
  var p=c.position+Vector3(2.+i*.5,0,0).rotated(Vector3.UP,i*2.4)
  var far=p.distance_to(c.position)
  if far<least and land.sand(p) and h.clear_at(p,1.):
   least=far
   best={"at":p}
 return best
func snap(c,way,d):
 drop(c,"recover",.85)
 c.rounds+=1
 c.rest=1.7
 c.calls.call_out("snap")
 if d>BITES+.35 or c.dir.dot(way)<.45 or not fair(c): return
 match g.combat.take(BITE,c.position):
  "hit": g.combat.shove=way*8.
  "blocked": g.combat.shove=way*5.
  "parried": drop(c,"stagger",2.3+g.combat.dazzle())

# ---- under it ----

func swim(c,way,d,dt):
 c.left-=dt
 if c.left<=0. and d>NEAR and d<REACH-.6 and c.dir.dot(way)>.86 and fair(c) and lane(c):
  shiver(c)
  return
 # Up on salt or stone, or behind a wall, you are out of its reach. It goes round for a while and then it goes
 c.bored+=dt
 if c.bored>PATIENCE:
  give_up(c)
  return
 var place=g.pos
 if c.left>0. or d<NEAR+1.: place=g.pos-way.rotated(Vector3.UP,.75*c.side)*RING
 elif d<REACH: place=g.pos+life.drifting*.3
 under(c,place,SWIMS*(1. if c.left>0. or d>REACH else .55),dt)
# Toward a place, keeping to sand it can swim in. If there is none that way it goes along the edge
func under(c,place,speed,dt):
 var off=place-c.position
 off.y=0.
 if off.length()<.7: return
 var want=h.track(c,place,dt)
 if want==Vector3.ZERO: want=h.flat(off)
 var best=null
 for a in [0.,.35,-.35,.7,-.7,1.1,-1.1,1.6,-1.6,2.2,-2.2,2.9]:
  var way=want.rotated(Vector3.UP,a*c.side)
  if h.clear_at(c.position+way*2.2,1.) and land.sand(c.position+way*2.4) and land.sand(c.position+way*1.2) and not h.barred(c.position,c.position+way*2.4):
   best=way
   if absf(a)>1.5: c.side*=-1.
   break
 if best==null:
  swing(c,want,dt*VEERS/TURNS)
  return
 swing(c,best,dt*VEERS/TURNS)
 # It goes where it points, and not off the edge of the sand while it is still coming round
 if land.sand(c.position+c.dir*1.3): h.go(c,c.dir,speed*clampf(c.dir.dot(best),.25,1.),dt)
 if c.pace>3.: spray.wake(c.position-c.dir*.4,c.dir,dt)
 c.stare-=dt
 if c.stare<=0. and c.pace>2.:
  c.stare=.75
  c.calls.call_out("swim")
func give_up(c):
 if c.state=="surface":
  c.sure=true
  c.left=0.
  return
 c.state="leave"
 c.sure=true
 c.t=9.
func lie(c):
 c.state="lurk"
 c.sure=false
 c.noise=0.
 c.bored=0.

func face(c,d):
 if d==Vector3.ZERO: return
 c.dir=d
 c.rotation.y=atan2(-d.x,-d.z)
func swing(c,want,dt):
 if want==Vector3.ZERO: return
 var most=TURNS*dt
 face(c,h.flat(c.dir.rotated(Vector3.UP,clampf(c.dir.signed_angle_to(want,Vector3.UP),-most,most))))

# ---- hits and what is left ----

func soak(c,amount,_by):
 if c.state in UNDER:
  amount*=1.-COVERED
  if amount>0.: life.say("sail","You hit the part of it that is glass. The rest of it is underneath, and it knows where you are now.")
 c.noise+=amount
 return amount
func struck(c):
 if not c.state in ["lurk","leave"]: return
 if land.haven():
  give_up(c)
  return
 rouse(c,c.position.distance_to(g.pos))
func died(c):
 c.beast.under=0.
 land.clear_out(c,AGAIN)
 g.say("Sicklefin down. Hold E to skin it.",4.,"SUIT   /   MOTION")
 g.save_game()
func prompt(c): return "HOLD E    "+("Skin the Sicklefin" if c.cuts==0 else "Butcher the Sicklefin and cut out its sail")
func reward(c):
 if c.cuts==1:
  var n=4 if c.ragged else 6
  g.bag[5]+=n
  g.say("Hide +%d"%n+("    /    Torn up by stones" if c.ragged else ""),3.,"SUIT   /   PACK")
  return
 c.life=60.
 g.inventory.give("stormglass",3)
 g.say("%s    /    Stormglass +3"%g.food.butchered("sicklefin",4),3.,"SUIT   /   PACK")

# ---- the look of it ----

func hand(at,c):
 if not c.state in ["surface","bite","recover"]: return
 spray.burst(h.to_local(at),.22)
 c.calls.call_out("tread")
# It just lies where it stopped
func slump(c,_amount):
 var b=c.beast
 b.under=0.
 b.lunge=-1.
 b.dive=-1.
 b.rear=0.
 b.spent=0.
 b.gaze_=Vector2.ZERO
 b.slope=land.lean(c,1.6)
 c.rig.rotation=Vector3.ZERO
 c.rig.position=Vector3.ZERO
func pose(c,dt):
 var b=c.beast
 var clock=g.world.world_time
 var open=.03
 var shake=c.knock*.05
 b.lunge=-1.
 b.dive=-1.
 b.rear=0.
 b.spent=0.
 b.gaze_=Vector2.ZERO
 b.under=1. if c.state in UNDER else 0.
 b.slope=b.slope.lerp(land.lean(c,1.6),1.-exp(-dt*10.))
 match c.state:
  "shiver":
   # The sail comes up a hand's breadth, and it trembles
   b.under=.82
   shake=.075*smoothstep(0.,.14,c.since)
  "lunge":
   var u=1.-clampf(c.t/AIR,0.,1.)
   b.lunge=u
   open=1.*smoothstep(.12,.30,u)*(1.-smoothstep(.66,.76,u)) if not c.struck else .05
  "dive": b.dive=1.-clampf(c.t/DIVE,0.,1.)
  "winded":
   b.spent=1.-smoothstep(.7,0.,c.t)
   open=.35
  "stagger":
   b.spent=.8
   open=.5+.3*sin(clock*13.)
   shake=.04
  "surface":
   b.gaze_=Vector2(life.watching(c,.8),.05)
   b.rear=.25
   open=.12+.05*sin(clock*3.)
  "bite":
   # Up on its hands, and then its whole front comes down on you
   var u=1.-clampf(c.t/BITE_TELL,0.,1.)
   b.gaze_=Vector2(life.watching(c,.8),.18*smoothstep(0.,.5,u))
   b.rear=smoothstep(0.,.45,u)
   open=smoothstep(.1,.6,u)
  "recover":
   b.gaze_=Vector2(life.watching(c,.5),-.2*(1.-smoothstep(0.,.4,c.since)))
   open=.02
 c.rig.rotation.z=sin(clock*61.)*shake
 c.rig.position.x=sin(c.knock*22.)*.07*c.knock
 b.follow(c,dt,open)
