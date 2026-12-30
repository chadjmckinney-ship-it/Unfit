extends RefCounted
# The Weatherjack: sixty centimetres tall, a third of it ears. It hears what lies under the sand and what the sky is about
# to do, and it points at both. Come at it and it is gone. Stand still and it comes to find out what you are.
# flats_life.gd (land) runs the wild ones, pets.gd the one that is yours; h is creatures.gd, g is landing.gd.

const Body=preload("res://weatherjack_body.gd")
const HP=22.
const BANDS=2
const APART=40.
const AGAIN=420.
# Walk this close, or run, and they go
const SHY=10.
const RUNS=20.
const FAST=10.4
const FLEES=2.2
# Stand still this long and one of them comes over. It stops here, and it waits this long
const CALM=1.5
const SEES=30.
const COMES=2.
const WAITS=16.
# How far off it hears something under the sand
const HEARS=48.
# And how much sooner than the storm it feels the storm
const FEELS=100.
# Yours tells you about what is within this, a Sicklefin or anything else
const TELLS=34.
const TELLS_FED=60.
# Ears go down this long before each strike, and come up this long after
const DUCKS=1.2
const UP_AGAIN=.8

class Band:
 var at=Vector3.ZERO
 var t=0.
 # Frightened, and not about to come near you: seconds
 var shy=0.
 # Whoever has gone to look at you
 var brave=null

var land:
 get: return h.flats
var h
var g
var rng
var wait=0.
var still=0.
# What yours has already told you about, and when: [what, elapsed]
var said={}

func setup(flats):
 h=flats.h
 g=flats.g
 rng=flats.rng
func reset(): said.clear()
func jacks(): return h.all.filter(func(c): return c.kind=="weatherjack" and not c.pet and not c.state in ["dead","gone"])
func mates(band): return jacks().filter(func(c): return is_same(c.lot,band))
func bands():
 var out=[]
 for c in jacks(): if c.lot!=null and not c.lot in out: out.append(c.lot)
 return out

func tick(dt,_night):
 still=still+dt if h.life.drifting.length()<.5 and g.combat.dodging<=0. else 0.
 wait-=dt
 for band in bands():
  band.shy-=dt
  if band.brave!=null and (not is_instance_valid(band.brave) or not band.brave.state in ["creep","near","munch"]): band.brave=null
 if land.ready() and wait<=0.:
  wait=2.
  if bands().size()<BANDS and arrive(): land.breath=.25

func arrive():
 for i in 14:
  var off=Vector3(rng.randf_range(38.,95.),0,0).rotated(Vector3.UP,rng.randf()*TAU)
  var p=g.pos+off
  if not h.life.unseen(off) or not fits(p) or not land.vacant(p,"weatherjack",APART) or land.built_on(p,8.): continue
  var band=Band.new()
  band.at=land.ground(p)
  for k in rng.randi_range(2,3):
   var q=p+Vector3(1.6,0,0).rotated(Vector3.UP,k*TAU/3.+rng.randf())
   if not h.clear_at(q,.5): q=p
   var c=land.spawn("weatherjack",q)
   c.lot=band
   c.slot=k
   c.state="roam"
   c.t=rng.randf()*3.
   h.pets.again(c)
  return true
 return false
# Dune, and not on top of a Sicklefin. They know where every one of them is
func fits(p):
 if land.amount(p)<.55 or land.flats().pan(Vector2(p.x,p.z))>.6 or not h.clear_at(p,.7) or not land.allowed(p,"weatherjack") or land.steep(p,1.)>.6: return false
 return not land.fin.fins().any(func(c): return c.position.distance_to(p)<15.)

# ---- what it can hear ----

# Whatever is nearest and up to no good
func threat(c,reach):
 var best=null
 var least=reach
 for o in h.all:
  if o.pet or o.state in ["dead","gone"] or not (o.kind=="sicklefin" or h.hunting(o) or h.menacing(o)): continue
  var far=o.position.distance_to(c.position)
  if far<least:
   least=far
   best=o
 return best
# Seconds until the next dry storm out here, or none if one is overhead or there is none worth knowing about
func storm_in():
 var sky=land.flats().weather
 var span=2.5*sky.DAY
 var n=floori(g.elapsed/span)
 var start=sky.start(n)
 return start-g.elapsed if start>g.elapsed else sky.start(n+1)-g.elapsed
# How near the next strike is, as ears down: 0 up, 1 flat
func ducks():
 var sky=land.flats().weather
 if sky.storm<.32: return 0.
 var age=g.elapsed-sky.start(floori(g.elapsed/(2.5*sky.DAY)))-28.
 if age<-DUCKS: return 0.
 var u=fposmod(age,11.)
 return 1. if u>11.-DUCKS or u<UP_AGAIN else 0.

# ---- wild ----

func run(c,dt,night):
 var band=c.lot
 if band==null:
  c.state="gone"
  return
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 var way=h.flat(to)
 if d>h.life.FAR_OFF or (c.state in ["roam","sleep"] and h.life.left_behind(c.position)):
  c.state="gone"
  return
 var pace=h.life.drifting.length()
 if c.state!="bolt" and c.state!="munch" and pace>1.1 and d<(RUNS if pace>5.5 else SHY):
  # The one at your feet hops back first, to see whether you meant it
  scare(band,c)
  return
 match c.state:
  "roam","sleep":
   if night and d>16.:
    c.state="sleep"
    return
   c.state="roam"
   if band.shy<=0. and band.brave==null and still>CALM and d<SEES and d>COMES+.5 and h.can_reach(c,g.pos) and not h.barred(c.position,g.pos) and closest(c,band) and land.brawl()==false:
    band.brave=c
    c.state="creep"
    c.t=0.
    c.rest=0.
    return
   # Something under there. It stands up and points itself at it
   var o=threat(c,24.)
   if o!=null and c.rest>-2.6 and c.rest<=0.:
    h.turn(c,h.flat(o.position-c.position),dt,8.)
    c.goal=Vector3.ZERO
    return
   if c.rest<=-2.6: c.rest=rng.randf_range(4.,8.)
   forage(c,band,dt)
  "creep":
   # A few hops, and a good look, and a few more
   if d<=COMES:
    c.state="near"
    c.t=WAITS
    c.since=0.
    c.calls.call_out("chirp")
    h.life.say("weatherjack","It has come to look at you. You are the largest thing that has ever held still for it. If you brought any emberroot, now would do.")
   elif c.t<=0.:
    if c.rest<=0.:
     c.t=rng.randf_range(.7,1.5)
     c.rest=c.t+rng.randf_range(.5,1.1)
    h.turn(c,way,dt,8.)
   else:
    var by=h.track(c,g.pos,dt)
    h.turn(c,by,dt,10.)
    h.go(c,by,2.3 if d<8. else 4.4,dt)
   if d>SEES+4.: c.state="roam"
  "near":
   h.turn(c,way,dt,6.)
   if c.t<=0. or d>COMES+2.:
    band.shy=25.
    c.state="roam"
    c.t=0.
    band.at=land.ground(c.position-way*7.)
  "munch":
   if c.t<=0.:
    c.state="roam"
    band.shy=30.
  "bolt":
   var by=h.steer(c,c.goal,3.)
   h.turn(c,by,dt,12.)
   h.go(c,by,FAST,dt)
   if c.t>0.: return
   if d<RUNS+6. and pace>1.1: away(c)
   else:
    c.state="roam"
    c.t=1.
    c.goal=Vector3.ZERO
    band.at=c.position
func closest(c,band): return mates(band).all(func(o): return o==c or o.position.distance_to(g.pos)>=c.position.distance_to(g.pos))
func forage(c,band,dt):
 band.t-=dt/3.
 if band.t<=0.:
  band.t=rng.randf_range(9.,18.)
  for i in 8:
   var p=band.at+Vector3(rng.randf_range(4.,11.),0,0).rotated(Vector3.UP,rng.randf()*TAU)
   if fits(p):
    band.at=land.ground(p)
    break
 if c.t<=0.:
  c.t=rng.randf_range(1.4,4.6)
  c.goal=Vector3.ZERO
  var off=band.at-c.position
  off.y=0.
  if off.length()>4. or rng.randf()<.45: c.goal=h.flat(off+Vector3(rng.randf_range(-2.5,2.5),0,rng.randf_range(-2.5,2.5)))
  if c.goal!=Vector3.ZERO: c.t=minf(c.t,1.6)
 if c.goal!=Vector3.ZERO:
  var by=h.steer(c,c.goal,1.8)
  h.turn(c,by,dt,9.)
  h.go(c,by,2.2,dt)
func scare(band,c):
 band.shy=maxf(band.shy,8.)
 band.brave=null
 if h.alarm_wait<=0.:
  h.alarm_wait=2.
  c.calls.call_out("thump")
 for o in mates(band):
  if o.state!="munch" or o==c: away(o)
func away(c):
 c.state="bolt"
 c.t=FLEES*rng.randf_range(.85,1.15)
 var out=h.flat(c.position-g.pos)
 if out==Vector3.ZERO: out=c.dir
 var best=-99.
 for i in 16:
  var way=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/16.)
  var end=c.position+way*16.
  var worth=way.dot(out)*2.+rng.randf()*.5
  if not h.open_way(c.position,way,3.): worth-=2.
  if land.amount(end)<.55: worth-=1.
  if land.fin.fins().any(func(o): return Geometry3D.get_closest_point_to_segment(o.position,c.position,end).distance_to(o.position)<9.): worth-=1.6
  if h.warded(end,"fleetling"): worth-=1.5
  if worth>best:
   best=worth
   c.goal=way
func struck(c):
 if c.lot==null: return
 c.lot.shy=300.
 scare(c.lot,c)
func died(c):
 if c.lot!=null:
  c.lot.shy=INF
  scare(c.lot,c)
 land.clear_out(c,AGAIN)
 g.say("Weatherjack down. Hold E to skin it, if you feel you must.",4.,"SUIT   /   MOTION")
 g.save_game()
func prompt(_c): return "HOLD E    Skin the Weatherjack"
func reward(c):
 g.bag[5]+=1
 # There is nothing on it worth the knife
 c.cuts=2
 c.life=60.
 h.dress(c)
 g.say("Hide +1    /    No meat on it",3.,"SUIT   /   PACK")

# ---- yours ----

# Behind your legs, which is the safest place it knows
func cowers(c,o,dt):
 c.state="guard"
 c.spot=null
 c.nap=0.
 var from=h.flat(g.pos-o.position)
 var place=g.pos+from*1.3 if not c.stays else c.position
 var off=place-c.position
 off.y=0.
 if off.length()>.5:
  var by=h.track(c,place,dt)
  h.turn(c,by,dt,12.)
  h.go(c,by,minf(9.,2.5+off.length()*2.),dt)
 else: h.turn(c,h.flat(o.position-c.position),dt,8.)
# What it can hear that you can't. Once each, and then again if you are still there a good while later
func warns(c):
 if c.position.distance_to(g.pos)>TELLS: return
 var reach=TELLS_FED if g.yard.well(c) else TELLS
 var o=threat(c,reach)
 var name=h.pets.title(c)
 if o!=null and told(o.get_instance_id(),70.):
  c.woken=maxf(c.woken,5.)
  c.calls.call_out("thump")
  # Nobody else need mention it
  h.growl_wait=25.
  g.say(name+(" is staring at the sand, " if o.kind=="sicklefin" and o.state=="lurk" else " has heard something, ")+h.bearing(o.position)+".",4.,"SUIT   /   MOTION")
  return
 if land.amount(c.position)<.3: return
 var left=storm_in()
 if left<FEELS and left>8. and told("storm",600.):
  c.calls.call_out("thump")
  g.say(name+"’s fur is standing on end. There will be lightning in a minute or two.",5.,"SUIT   /   WEATHER")
func told(what,again):
 if said.has(what) and g.elapsed-said[what]<again and g.elapsed>=said[what]: return false
 said[what]=g.elapsed
 return true

# ---- the look of it ----

func pose(c,dt):
 var b=c.beast
 var d=c.position.distance_to(g.pos)
 var o=threat(c,HEARS)
 var near=c.position.distance_squared_to(g.pos)<900.
 # Both ears at whatever it doesn't like, one each if there is only you
 var a=ear_to(c,o.position) if o!=null else 0.
 if o!=null: b.hear=[Vector2(a+.12,.1),Vector2(a-.12,.1)]
 elif near:
  a=ear_to(c,g.pos)
  b.hear=[Vector2(a,.05),Vector2(-.75,.1)] if a>0. else [Vector2(.75,.1),Vector2(a,.05)]
 else: b.hear=[Vector2(.75,.1),Vector2(-.75,.1)]
 b.flat=ducks()
 var out=smoothstep(.2,.6,land.amount(c.position)) if land.inside else 0.
 var sky=land.flats().weather
 var left=storm_in()
 b.charge=out*maxf(smoothstep(.1,.5,sky.storm),.55*smoothstep(FEELS,20.,left) if left<FEELS else 0.)
 b.forage=0.
 b.nibble=0.
 b.tall=0.
 b.doze=false
 b.gaze_=Vector2.ZERO
 b.slope=b.slope.lerp(land.lean(c,.3),1.-exp(-dt*12.)) if land.inside else Vector2.ZERO
 var look=h.life.watching(c,1.1)
 match c.state:
  "roam":
   if o!=null and o.position.distance_to(c.position)<24. and c.rest<=0. and c.rest>-2.6: b.tall=1.
   elif c.pace<.1: b.forage=1. if c.goal==Vector3.ZERO and fposmod(c.t*.7+c.slot,2.)>.7 else 0.
  "creep":
   b.tall=.9 if c.pace<.1 else 0.
   b.gaze_=Vector2(look,.1)
  "near":
   b.tall=.5+.5*sin(g.world.world_time*.9)
   b.gaze_=Vector2(look,.42)
   if fposmod(c.since,5.)>3.6: b.nibble=1.
  "munch","eat": b.nibble=1.
  "guard":
   b.tall=-1.
   b.flat=maxf(b.flat,.65)
  "sleep":
   b.tall=-1.
   b.doze=true
   b.flat=1.
  "follow","warn":
   # Up on its toes at something it has just told you about, and at you if you come close
   if o!=null and c.woken>0.: b.tall=1.
   elif c.pace<.1 and d<5.: b.gaze_=Vector2(look,.4)
   if c.pace<.1 and c.quiet>5. and fposmod(c.quiet,11.)<5.: b.forage=1.
 if c.get_meta("happy",0.)>0.:
  c.set_meta("happy",maxf(0.,c.get_meta("happy")-dt))
  b.tall=sin(g.world.world_time*11.)
 c.rig.position=Vector3(sin(c.knock*22.)*.05*c.knock,0,0)
 c.rig.rotation.z=sin(c.knock*15.)*.2*c.knock
 b.follow(c,dt,.02)
func ear_to(c,at):
 var way=h.flat(at-c.position)
 return c.dir.signed_angle_to(way,Vector3.UP) if way!=Vector3.ZERO else 0.
