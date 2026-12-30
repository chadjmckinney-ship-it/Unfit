extends RefCounted
# The Saltbill: two metres and more of wading bird with nothing left to wade in. A herd of them walks the mirror fields,
# combing salt out of the cracks, and you can hear the rasp of it a long way off. When a Glarewing comes over, the rasping
# stops, every neck goes up and all of them look the same way. Look where they are looking.
# flats_life.gd (land) runs these; h is creatures.gd, g is landing.gd.

const Body=preload("res://saltbill_body.gd")
const HP=130.
const HERDS=1
const APART=95.
const AGAIN=540.
# Walk this close, or run, and they go. With their eyes on the sky you get a good deal nearer
const SHY=13.
const RUNS=26.
const RAPT=6.
# They have seen you, and haven't made up their minds
const WARY=24.
const FAST=9.
const BOLT=3.2
const TIRES=34.
const SPENT=5.
# How far off they notice a Glarewing, how near it has to come down before they scatter, and how long they go on looking
const WATCHES=95.
const SCATTERS=24.
const LOOKS=2.6
const CALM=["comb","walk","look","sleep"]

class Herd:
 var at=Vector3.ZERO
 var t=0.
 # Which way it is working across the salt
 var way=Vector3.FORWARD
 # The hunter it is watching, and how long since there was one
 var watch=null
 var over=9.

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
func bills(): return h.all.filter(func(c): return c.kind=="saltbill" and not c.state in ["dead","gone"])
func mates(herd): return bills().filter(func(c): return is_same(c.lot,herd))
func herds():
 var out=[]
 for c in bills(): if c.lot!=null and not c.lot in out: out.append(c.lot)
 return out

func tick(dt,_night):
 wait-=dt
 for herd in herds(): lead(herd,dt)
 if land.ready() and wait<=0.:
  wait=2.
  if herds().size()<HERDS and arrive(): land.breath=.25
 # Standing, sitting or lying, you go round it
 var close=h.all.filter(func(c): return c.kind=="saltbill" and c.state!="gone" and c.cuts<2 and c.position.distance_to(g.pos)<3.4)
 if close.is_empty(): return
 close.sort_custom(func(a,b): return a.position.distance_squared_to(g.pos)<b.position.distance_squared_to(g.pos))
 var parts=[]
 for c in close.slice(0,3): parts.append_array(solid(c))
 skin.press(g,parts,close[0].position,close[0].dir,close[0].pace,dt)

# ---- its shape, for running into and for hitting ----

# Capsules along the bones, in the drawing's own metres: a bone and a spot on it, another, and how thick
const PARTS=[["chest",Vector3(0,.04,-.22),"body",Vector3(0,.03,.26),.31],["body",Vector3(0,.04,.40),"tail2",Vector3(0,0,.1),.12],
 ["n1",Vector3.ZERO,"n3",Vector3.ZERO,.16],["n3",Vector3.ZERO,"n5",Vector3.ZERO,.13],["n5",Vector3.ZERO,"head",Vector3(0,.03,0),.12],["head",Vector3(0,-.08,-.06),"head",Vector3(0,-.62,-.36),.11],
 ["hl1",Vector3.ZERO,"hl2",Vector3.ZERO,.15],["hl2",Vector3.ZERO,"hl3",Vector3.ZERO,.08],["hl3",Vector3.ZERO,"hl4",Vector3.ZERO,.06],
 ["hr1",Vector3.ZERO,"hr2",Vector3.ZERO,.15],["hr2",Vector3.ZERO,"hr3",Vector3.ZERO,.08],["hr3",Vector3.ZERO,"hr4",Vector3.ZERO,.06]]
func solid(c):
 var b=c.beast
 var to=c.transform*c.rig.transform*b.transform*b.bones.transform
 var out=[]
 for p in PARTS: out.append([to*(b.bones.get_bone_global_pose(b.index[p[0]])*p[1]),to*(b.bones.get_bone_global_pose(b.index[p[2]])*p[3]),p[4]])
 return out
func met(c,a,b): return solid(c).any(func(p):
 var q=Geometry3D.get_closest_points_between_segments(a,b,p[0],p[1])
 return q[0].distance_to(q[1])<p[2]+.05)

# ---- turning up ----

func arrive():
 for i in 16:
  var p=g.pos+Vector3(rng.randf_range(45.,105.),0,0).rotated(Vector3.UP,rng.randf()*TAU)
  if not h.life.unseen(p-g.pos) or not fits(p) or not land.vacant(p,"saltbill",APART) or land.built_on(p,14.): continue
  gather(p,rng.randi_range(4,5))
  return true
 return false
func gather(p,many):
 var herd=Herd.new()
 herd.at=land.ground(p)
 herd.t=rng.randf_range(20.,40.)
 herd.way=Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)
 for k in many:
  var c=land.spawn("saltbill",place(herd,k))
  c.lot=herd
  c.slot=k
  c.state="comb"
  c.t=rng.randf_range(3.,14.)
  c.rest=rng.randf_range(2.,8.)
 return herd
# Salt pan, and open
func fits(p): return land.flats().pan(Vector2(p.x,p.z))>.72 and land.amount(p)>.6 and h.clear_at(p,1.2) and land.allowed(p,"saltbill") and land.steep(p)<.3
# Each keeps its own few metres of the herd's ground, so no two of them want the same crack
func place(herd,k):
 for i in 7:
  var p=herd.at+herd.way.rotated(Vector3.UP,k*TAU/5.+i*.37)*(4.6+1.3*(k%2)+.5*i)
  if h.clear_at(p,1.) and not h.barred(herd.at,p): return p
 return herd.at

# ---- the herd ----

func lead(herd,dt):
 var all=mates(herd)
 var hunter=null
 var least=WATCHES
 for w in land.wing.wings():
  var far=Vector2(w.position.x-herd.at.x,w.position.z-herd.at.z).length()
  if far<least and w.state in land.wing.ALOFT:
   least=far
   hunter=w
 if hunter!=null:
  herd.over=0.
  if herd.watch==null:
   herd.watch=hunter
   freeze(all)
  herd.watch=hunter
  if hunter.state in ["stoop","pull"] and least<SCATTERS: scare(herd,hunter.position)
  return
 herd.watch=null
 herd.over+=dt
 herd.t-=dt
 if herd.t>0. or all.any(func(c): return not c.state in ["comb","walk"]): return
 herd.t=rng.randf_range(30.,55.)
 # On along the salt, the way it was going if it can
 for i in 10:
  var way=herd.way.rotated(Vector3.UP,rng.randf_range(-.25,.25)*(i+1))
  var p=herd.at+way*rng.randf_range(11.,19.)
  if not fits(p) or not h.open_way(herd.at,way,6.,1.): continue
  herd.at=land.ground(p)
  herd.way=way
  for c in all: c.t=minf(c.t,rng.randf_range(0.,5.))
  return
# All at once, in the middle of whatever they were doing. The quiet is the warning
func freeze(all):
 for c in all:
  if not c.state in CALM: continue
  c.state="alarm"
  c.t=0.
  c.calls.slate.stop()
 for c in all:
  if c.position.distance_to(g.pos)<60. and land.inside and h.life.say("hush","The scraping stopped. They are all staring at something above you, and none of them look happy for you."): return

# ---- one of them ----

func run(c,dt,night):
 var herd=c.lot
 if herd==null:
  c.state="gone"
  return
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 if d>h.life.FAR_OFF or (c.state in CALM and h.life.left_behind(c.position)):
  c.state="gone"
  return
 if c.state in CALM or c.state=="alarm":
  var pace=h.life.drifting.length()
  if d<(RAPT if c.state=="alarm" else RUNS if pace>5.5 else SHY if pace>1. else RAPT) and h.can_reach(c,g.pos):
   scare(herd,g.pos)
   return
  if d>20.: c.wind=minf(100.,c.wind+dt*3.)
 match c.state:
  "comb","walk","look","sleep":
   if d<40. and g.message_time<=0. and g.aim.dot(to/-maxf(d,.1))>.8 and h.can_reach(c,g.pos): h.life.say("saltbill","Saltbills. They spend all day with their faces in a crack. I have worked with worse.")
   if night:
    c.state="sleep"
    return
   if c.state=="sleep": c.state="comb"
   if c.state=="look":
    if c.t<=0. or d>WARY+8.:
     c.state="comb"
     c.t=rng.randf_range(5.,12.)
     c.rest=rng.randf_range(5.,11.)
    return
   if d<WARY and c.rest<=0. and h.can_reach(c,g.pos):
    c.state="look"
    c.t=rng.randf_range(1.8,3.4)
    return
   feed(c,herd,dt)
  "alarm":
   var w=herd.watch
   if w!=null and is_instance_valid(w): h.turn(c,h.flat(w.position-c.position),dt,1.4)
   elif herd.over>LOOKS+.35*c.slot:
    c.state="comb"
    c.t=rng.randf_range(4.,10.)
  "bolt":
   var way=h.steer(c,c.goal,4.2)
   h.turn(c,way,dt,6.)
   h.go(c,way,FAST-(100.-c.wind)*.018,dt)
   if c.t>0.: return
   c.wind-=TIRES
   if c.wind<=0.:
    c.wind=0.
    c.state="winded"
    c.t=SPENT
    c.calls.call_out("winded")
    g.say("Saltbill is winded.",2.5,"SUIT   /   MOTION")
   elif d<SHY+6. and h.life.drifting.length()>1.: flee(c,herd,g.pos)
   else: calm(c,herd)
  "winded":
   if c.t<=0.:
    c.wind=TIRES*1.5
    calm(c,herd)
func calm(c,herd):
 c.state="look"
 c.t=rng.randf_range(1.6,3.)
 # Wherever the run ended is where it feeds next
 if fits(c.position) and c.position.distance_to(herd.at)>14.: herd.at=c.position
 herd.t=maxf(herd.t,25.)
func feed(c,herd,dt):
 if c.state=="walk":
  var way=c.goal-c.position
  way.y=0.
  if way.length()<.6 or c.t<=0.:
   c.state="comb"
   c.t=rng.randf_range(7.,16.)
   return
  way=h.steer(c,h.flat(way),minf(3.,way.length()+.4))
  h.turn(c,way,dt,2.2)
  # It goes the way it is facing, so its feet never slide out sideways
  h.go(c,c.dir,1.25*clampf(c.dir.dot(way),.15,1.),dt)
  return
 if c.t>0.: return
 c.goal=place(herd,c.slot)+Vector3(rng.randf_range(-1.6,1.6),0,rng.randf_range(-1.6,1.6))
 if not h.clear_at(c.goal,1.): c.goal=c.position+c.dir*1.8
 c.state="walk"
 c.t=9.+c.position.distance_to(c.goal)
func scare(herd,from):
 var all=mates(herd).filter(func(c): return not c.state in ["bolt","winded"])
 if all.is_empty(): return
 if h.alarm_wait<=0.:
  h.alarm_wait=2.5
  all[0].calls.call_out("honk")
 for c in all: flee(c,herd,from)
# Away from it, and together: all of them weigh the same ground, from where the herd is
func flee(c,_herd,from):
 c.state="bolt"
 c.t=BOLT*rng.randf_range(.9,1.1)
 c.calls.slate.stop()
 var out=h.flat(c.position-from)
 if out==Vector3.ZERO: out=c.dir
 var best=-99.
 for i in 16:
  var way=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/16.)
  var end=c.position+way*22.
  var worth=way.dot(out)*2.
  if way.dot(out)<-.2: worth-=2.
  if not h.open_way(c.position,way,4.,.7): worth-=2.
  if land.flats().pan(Vector2(end.x,end.z))<.5: worth-=.7
  if land.amount(end)<.5 or h.warded(end,"fleetling"): worth-=1.5
  if worth>best:
   best=worth
   c.goal=way
func struck(c): if c.lot!=null and c.state!="winded": scare(c.lot,g.pos)
func died(c):
 if c.lot!=null: scare(c.lot,g.pos)
 land.clear_out(c,AGAIN)
 g.say("Saltbill down. Hold E to skin it.",4.,"SUIT   /   MOTION")
 g.save_game()
func prompt(c): return "HOLD E    "+("Skin" if c.cuts==0 else "Butcher")+" the Saltbill"
func reward(c):
 if c.cuts==1:
  var n=2 if c.ragged else 3
  g.bag[5]+=n
  g.say("Hide +%d"%n+("    /    Torn up by stones" if c.ragged else ""),3.,"SUIT   /   PACK")
  return
 c.life=60.
 # It carries what it has combed up in that pouch
 g.inventory.give("salt",2)
 g.say("%s    /    Salt +2"%g.food.butchered("saltbill",3),3.,"SUIT   /   PACK")

# ---- the look of it ----

func draw(c):
 c.beast.ground=func(at):
  var p=h.to_local(at)
  return at.y+land.height(p.x,p.z)-p.y if land.inside else at.y+g.world.height(p.x,p.z)-p.y
func slump(c,amount):
 c.rig.rotation=Vector3.ZERO
 c.rig.position=Vector3.ZERO
 # Out of a save, it has been lying there a while
 if amount>1.: c.beast.fallen=1.
func pose(c,dt):
 var b=c.beast
 var open=0.
 b.graze=0.
 b.alarm=0.
 b.sit=0.
 b.sight=null
 b.gaze_=Vector2.ZERO
 match c.state:
  "comb": b.graze=1.
  "look":
   b.alarm=.5
   b.sight=h.to_global(g.pos+Vector3.UP*1.6)
  "alarm":
   b.alarm=1.
   var w=c.lot.watch if c.lot!=null else null
   if w!=null and is_instance_valid(w): b.sight=h.to_global(Vector3(w.position.x,w.high,w.position.z))
  "sleep": b.sit=1.
  "bolt": open=.3
  "winded": open=.55+.15*sin(g.world.world_time*8.)
 c.rig.position=Vector3(sin(c.knock*22.)*.06*c.knock,0,0)
 b.slope=b.slope.lerp(land.lean(c,.5),1.-exp(-dt*10.)) if land.inside else Vector2.ZERO
 b.follow(c,dt,open)
 # A rasp to every stroke of the comb
 if c.state=="comb" and b.down>.8 and b.stroke<c.left: c.calls.call_out("rasp")
 c.left=b.stroke
