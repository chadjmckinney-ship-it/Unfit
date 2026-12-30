extends RefCounted
# The ones that stay. One of each kind that will have you: a Grimmaw, a Shardback, an Ambermaw, a Weatherjack. Each follows you, or
# holds the place you left it, and that is saved, so a pen is worth building.
# h is creatures.gd, g is landing.gd.

const FEEDS=3
# What each will take from you, and when it will hold still for it
const FOOD={"grimmaw":"haunch","shardback":"emberroot","ambermaw":"resin","weatherjack":"emberroot"}
const HELPLESS={"grimmaw":["winded"],"shardback":["stagger","winded"],"ambermaw":["stagger"],"weatherjack":["near"]}
const NONE={"grimmaw":"No Fleetling meat to offer. It won’t take any other kind.","shardback":"No emberroot to offer. It grows out in the Basin.",
 "ambermaw":"No resin to offer. It pools under Cinder trees.","weatherjack":"No emberroot to offer. It grows out in the Basin."}
const THANKS={"grimmaw":["It took the food and did not take your arm. This is not in the survey.","It waited for you tonight. I’m amending the file. I don’t have a field for this."],
 "shardback":["It stopped kicking long enough to chew. I have marked it, so you can find the same one again.","It remembered you. It still tried to run you over, but its heart wasn’t in it."],
 "ambermaw":["You fed it its own armor. It seems to think that is a fair price. I have marked it, so you can find the same one again.","It knew your smell. It charged you anyway. I believe that is affection."],
 "weatherjack":["It ate out of your hand, and listened to your pulse while it did. I have marked it, so you can find the same one again.","It came straight to you this time. One ear was on you. The other was on everything else."]}
const HOME={"grimmaw":"You have brought the apex predator indoors. You are asking it who’s a good girl. Its tail is destroying the furniture. Welcome aboard, %s.",
 "shardback":"You have adopted a rock. It has a pulse, a name and opinions about being picked up. The survey team would like to know why. So would I. Welcome aboard, %s.",
 "ambermaw":"Four tonnes of livestock has decided it lives with you. It will not fit through the door. It is going to try. Welcome aboard, %s.",
 "weatherjack":"Sixty centimeters tall, and most of that is for listening. It hears lightning before I do. I am trying not to take it personally. Welcome aboard, %s."}
const PATS={"grimmaw":[" leans on you with its full weight."," has decided your arm is a chew toy. Gently."," rolls over. The ground shakes."," sneezes. It is not a small sneeze."],
 "shardback":[" rolls over for you. On purpose, this time."," tucks its nose under your hand and hums."," wriggles. Small stones fall off it."," leans on your boot. It weighs what it looks like it weighs."],
 "ambermaw":[" pushes its head into your chest. You move. It doesn’t."," breathes on you. You are warmer now, and damper."," drools amber on your boots."," shuts its eyes. You can feel it humming through the ground."],
 "weatherjack":[" folds both ears down so you can reach."," bounces on the spot. Twice."," puts one ear in your palm. It is warm, and you can see your fingers through it."," sits on your boot, facing out. You are being guarded."]}
# How close it keeps to you, and to a fire
const KEEP={"grimmaw":[2.8,1.25],"shardback":[2.1,1.],"ambermaw":[4.6,2.9],"weatherjack":[1.6,1.2]}
# Elbow room between them
const WIDE={"grimmaw":.6,"shardback":.35,"ambermaw":1.2,"weatherjack":.22}
# From its middle to the end of its nose, and to its rump
const NOSE={"grimmaw":1.45,"shardback":.78,"ambermaw":1.85,"weatherjack":.3}
const RUMP={"grimmaw":1.1,"shardback":.55,"ambermaw":1.4,"weatherjack":.35}
# Left further behind than this it catches up out of sight, unless you shut it in
const BEHIND=30.
# With no fence round it, one told to stay keeps this close to the spot
const PATCH=2.4
# Out here nobody is watching, so it just waits
const FAR=90.
# One you left at home deals with what comes this close to its spot
const GUARDS=9.
# Further from you than this a Shardback curls up and rolls
const ROLLS=7.
const BUTT=18.

class Bond:
 var feeds=0
 var last=-1
 var name=""
 var who=null
 # The last day a Shardback dug something up for you
 var gift=-1
 # Fed from a trough until then, and how it is getting on with eating
 var fed=0.
 var dish=null
 var dine=0.
 var tries=0.
 var sulk=0.

var h
var g
var bonds={}
# The one you are naming
var meeting=null
var explained=false
var rng=RandomNumberGenerator.new()

func _init():
 for kind in FOOD: bonds[kind]=Bond.new()
func setup(creatures):
 h=creatures
 g=h.g
 rng.seed=g.world.layout.stream(77126)

func all(): return bonds.values().map(func(b): return b.who).filter(func(c): return is_instance_valid(c))
func title(c): return bonds[c.kind].name
# One of that kind is out with you, so its wild cousins let you be
func kin(kind):
 var c=bonds[kind].who
 return is_instance_valid(c) and not c.stays and c.position.distance_to(g.pos)<14.
func today(): return int(g.elapsed/h.Clock.DAY)

# ---- winning one over ----

func can_feed(c): return FOOD.has(c.kind) and not c.pet and bonds[c.kind].who==null and c.state in HELPLESS[c.kind] and bonds[c.kind].last!=today()
func larder(kind): return g.food.pantry[FOOD[kind]] if FOOD[kind] in g.food.pantry else g.inventory.total(g.inventory.slots,FOOD[kind])
func take(kind):
 if FOOD[kind] in g.food.pantry: g.food.pantry[FOOD[kind]]-=1
 else: g.inventory.pay({FOOD[kind]:1},"",0,true)
# The one you have been feeding comes back until it is yours
func again(c):
 var b=bonds[c.kind]
 if b.feeds>0 and b.feeds<FEEDS and b.who==null and b.last!=today() and not h.all.any(func(o): return o!=c and o.kind==c.kind and o.known and o.state!="dead"): h.mark(c)
func lost(c):
 if not bonds.has(c.kind) or not c.known or bonds[c.kind].who!=null: return false
 bonds[c.kind].feeds=0
 g.say("That was the one with the stripe. It had started to recognize you.",7.)
 return true

func prompt(c):
 if c.pet:
  var order="    /    G    "+("Come with me" if c.stays else "Stay here")
  if c.kind=="ambermaw" and c.wind<99. and larder(c.kind)>0: return "E    Feed "+title(c)+" some resin"+order
  return "E    Pat "+title(c)+order
 if not can_feed(c): return ""
 return "E    Offer "+{"haunch":"some Fleetling meat","emberroot":"an emberroot","resin":"some resin"}[FOOD[c.kind]]+"    /    %d in pack"%larder(c.kind) if larder(c.kind)>0 else NONE[c.kind]
func interact(c):
 if c.pet:
  pat(c)
  return true
 if not can_feed(c) or larder(c.kind)<1: return false
 var b=bonds[c.kind]
 take(c.kind)
 b.last=today()
 b.feeds+=1
 c.fed=true
 if not c.known: h.mark(c)
 if b.feeds>=FEEDS:
  bond(c)
  return true
 c.since=0.
 match c.kind:
  "grimmaw":
   c.state="eat"
   c.t=3.5
  "shardback","weatherjack":
   c.state="munch"
   c.t=4.
  "ambermaw":
   c.state="eat"
   c.t=9.
   c.sure=false
   c.home={"at":c.position,"look":c.position+c.dir*3.,"of":null}
 g.say(THANKS[c.kind][b.feeds-1],8.)
 g.save_game()
 return true
func bond(c):
 var b=bonds[c.kind]
 b.who=c
 tame(c)
 meeting=c
 h.naming=""
 g.open_screen("name")
# What changes in one that is yours
func tame(c):
 c.pet=true
 c.fed=false
 c.state="follow"
 c.hp=c.max_hp
 c.hold=0.
 c.push=Vector3.ZERO
 c.home=null
 c.lot=null
 # An Ambermaw's armor is resin, and it has just lost it. That grows back as you feed it
 if c.kind!="ambermaw": c.wind=100.
 else: c.state="roam"
 if c.kind=="grimmaw":
  for e in c.eyes: e.material_override=g.world.paint("70eaff",1.8)
func named(words):
 var c=meeting
 meeting=null
 if c==null: return
 var b=bonds[c.kind]
 b.name=words if words!="" else c.kind.capitalize()
 if c.calls: c.calls.call_out("greeting")
 g.say(HOME[c.kind]%b.name,10.)

func pat(c):
 if h.pat_wait>0.: return
 h.pat_wait=2.
 c.set_meta("happy",3.)
 c.woken=6.
 c.quiet=0.
 c.spot=null
 c.nap=0.
 if c.kind=="ambermaw" and c.wind<99. and larder(c.kind)>0:
  take(c.kind)
  c.wind=minf(100.,c.wind+34.)
  c.calls.call_out("greeting")
  g.say(title(c)+(" is wearing a full coat again." if c.wind>=99. else " eats it, and starts to look armored again."),4.,"SUIT   /   MOTION")
  g.save_game()
  return
 var i=rng.randi()%PATS[c.kind].size()
 # Over onto its back, all four feet going
 if c.kind=="shardback" and i==0:
  c.state="stagger"
  c.t=2.7
  c.since=0.
  c.calls.call_out("greeting")
 elif c.calls: c.calls.call_out("greeting")
 g.say(title(c)+PATS[c.kind][i],4.,"SUIT   /   MOTION")

# ---- stay, or come with me ----

func order(c):
 c.spot=null
 c.nap=0.
 c.quiet=0.
 c.woken=2.
 c.set_meta("happy",1.2)
 if c.stays:
  c.stays=false
  g.say(title(c)+" is with you.",3.,"SUIT   /   MOTION")
 else:
  settle(c)
  if explained: g.say(title(c)+" will stay here.",3.,"SUIT   /   MOTION")
  else: g.say(title(c)+" will hold that spot until you say otherwise. Through weather, nights, and wherever it is you keep disappearing to.",7.)
  explained=true
 g.save_game()
func settle(c):
 c.stays=true
 c.anchor=c.position
 c.moving=false
 h.life.trails.forget(c)

# A way to it, not only a sight of it. You can see through a fence
func beside(c,at): return h.can_reach(c,at) and not h.barred(c.position,at)
func shut(c): return h.life.trails.pen(c.position)!=null

# Returns true when there is nobody near enough for it to be worth moving
func run(c,dt,night):
 c.t-=dt
 c.since+=dt
 c.shoved=maxf(0.,c.shoved-dt)
 c.woken=maxf(0.,c.woken-dt)
 c.rest=maxf(0.,c.rest-dt)
 var d=c.position.distance_to(g.pos)
 if c.stays and d>FAR:
  c.visible=d<FAR+60.
  c.state="sleep" if night else idles(c)
  return true
 c.visible=true
 if c.state=="winded":
  if c.t<=0.:
   c.wind=100.
   c.state="follow"
  return false
 if c.state=="stagger":
  if c.t<=0.: c.state="follow"
  return false
 if c.kind!="ambermaw": c.wind=minf(100.,c.wind+dt*4.)
 if d>BEHIND and not c.stays:
  catch_up(c)
  return false
 var foe=trouble(c)
 if c.kind=="shardback":
  if hides(c,foe,dt): return false
 elif c.kind=="ambermaw":
  if butts(c,foe,dt): return false
 elif c.kind=="weatherjack":
  h.flats.jack.warns(c)
  if foe:
   h.flats.jack.cowers(c,foe,dt)
   return false
 elif foe:
  bites(c,foe,dt)
  return false
 if c.shoved>0.: aside(c,dt)
 elif c.stays: stay(c,d,dt,night)
 else: follow(c,d,dt)
 off_rail(c,dt)
 apart(c,dt)
 return false

func idles(c):
 match c.kind:
  "shardback": return "dig" if c.quiet>4. else "follow"
  "ambermaw": return "eat" if c.quiet>5. and fposmod(c.quiet,22.)<13. else "roam"
 return "follow"

# Left behind by a rest, a fall or a wall: it catches up out of sight. Shut in, it can't, and now you know where it is.
func catch_up(c):
 c.moving=false
 if shut(c):
  settle(c)
  c.state=idles(c)
  g.say(title(c)+" is shut in, so it is staying put.",4.,"SUIT   /   MOTION")
  g.save_game()
  return
 var big=c.kind=="ambermaw"
 for i in 15:
  var way=-g.aim.rotated(Vector3.UP,(i+1)/2*.42*(1. if i%2 else -1.)*c.side)
  var p=g.pos+way*((7. if big else 3.)+(i/5)*(2. if big else 0.))
  p.y=h.floor_at(p)
  if absf(p.y-g.pos.y)>(2.5 if big else 1.2) or g.world.margin(Vector2(p.x,p.z))<2. or not h.clear_at(p,h.girth(c)) or h.barred(g.pos,p): continue
  if big and g.builder.pieces.any(func(b): return Vector2(b.pos.x-p.x,b.pos.z-p.z).length()<3.2): continue
  if not big and not h.ray(g.pos+Vector3.UP*.9,p+Vector3.UP*.9).is_empty(): continue
  c.position=p
  h.life.trails.forget(c)
  return
 # Nowhere for something that size: it waits until there is
 if big: return
 var p=g.pos-g.aim*1.2
 p.y=h.floor_at(p)
 c.position=p
 h.life.trails.forget(c)

# ---- trouble ----

func trouble(c):
 var at=c.anchor if c.stays else g.pos
 var best=null
 for o in h.all:
  if not (h.hunting(o) or h.menacing(o)) or o.position.distance_to(at)>=(13. if not c.stays else GUARDS*2. if g.yard.well(c) else GUARDS): continue
  if best!=null and o.position.distance_to(c.position)>=best.position.distance_to(c.position): continue
  # With a shut gate between them it can only glare
  if h.barred(c.position,o.position) and (shut(c) or h.life.trails.pen(o.position)!=null): continue
  best=o
 return best
func bites(c,o,dt):
 c.state="guard"
 c.spot=null
 c.nap=0.
 if c.position.distance_to(o.position)>(2.7 if o.kind in ["ambermaw","hushcap","sicklefin"] else 1.9):
  var way=h.track(c,o.position,dt)
  h.turn(c,way,dt)
  h.go(c,way,8.,dt)
  return
 h.turn(c,h.flat(o.position-c.position),dt)
 if c.t<=0.:
  c.t=1.5
  c.calls.call_out("lunge")
  h.sound("thud",c.position)
  h.hurt(o,10.)
# Four tonnes, and it is on your side: walks up, swings that head, and lets the weight do it
func butts(c,o,dt):
 var maw=h.life.maw
 if c.state=="recover":
  maw.coast(c,dt)
  if c.t<=0.: c.state="roam"
  return true
 if o==null:
  if c.state in ["swipe","stalk"]: c.state="roam"
  return false
 var to=o.position-c.position
 to.y=0.
 var way=h.flat(to)
 c.spot=null
 c.nap=0.
 if c.state=="swipe":
  if c.t>maw.SET: maw.swing(c,way,dt,.6)
  if c.t>0.: return true
  maw.rest(c,1.1)
  c.rest=2.6
  h.sound("whiff",c.position)
  if to.length()<maw.SWIPE_REACH+.5 and c.dir.dot(way)>.3 and h.can_reach(c,o.position):
   c.calls.call_out("butt")
   h.hurt(o,BUTT)
   if o.kind in ["grimmaw","cinderling"]: o.push=way*7.
  return true
 c.state="stalk"
 if to.length()>maw.SWIPE_REACH-.4: maw.amble(c,way,5.5,dt,o.position)
 elif c.dir.dot(way)<.6 or c.rest>0.: maw.swing(c,way,dt)
 else:
  c.state="swipe"
  c.t=maw.SWIPE_TELL
  c.side=1. if c.dir.cross(Vector3.UP).dot(way)>0. else -1.
  c.calls.call_out("huff")
 return true
# It stamps so you know, and then it is a rock
func hides(c,o,dt):
 if o==null:
  c.heard+=dt
  if c.heard>3. or not c.sure:
   c.sure=false
   return false
  return true
 c.heard=0.
 c.spot=null
 if not c.sure:
  c.sure=true
  c.state="warn"
  c.t=h.shards.STAMP
  c.since=0.
  c.calls.call_out("grumble")
  if h.growl_wait<=0. and c.position.distance_to(g.pos)<20.:
   h.growl_wait=25.
   g.say(title(c)+" is stamping at something out there.",3.5,"SUIT   /   MOTION")
 elif c.state=="warn" and c.t>0.: h.turn(c,h.flat(o.position-c.position),dt,5.)
 else: c.state="sleep"
 return true

# ---- with you ----

func follow(c,d,dt):
 if c.kind=="grimmaw" and leftovers(c,dt): return
 var keep=KEEP[c.kind]
 var bed=h.heater_near(g.pos,h.HEATER_RING)
 var place=g.pos
 var near=keep[0]
 # With a wall in the way it heads for you, which brings it in through the door
 var settled=bed and beside(c,g.pos) and absf(c.position.y-g.pos.y)<(1.2 if c.kind=="ambermaw" else .2)
 if settled:
  place=bed.pos
  near=keep[1]
 elif bed and c.kind!="ambermaw": near=.8
 var off=place-c.position
 off.y=0.
 var far=off.length()
 if settled and far<=near+.4 and c.woken<=0.:
  c.state="sleep"
  c.moving=false
  return
 # Two metres away through a wall isn't with you
 var parted=not beside(c,place)
 # It lets you get a step ahead before it sets off, and then comes all the way up
 if far>near+(.6 if not bed and not c.moving else 0.) or parted: c.moving=true
 elif far<=near: c.moving=false
 if c.moving: walk(c,place,far,dt)
 else: wait(c,d,dt)
func walk(c,place,far,dt):
 c.quiet=0.
 match c.kind:
  "grimmaw":
   c.state="follow"
   var way=h.track(c,place,dt)
   h.turn(c,way,dt)
   h.go(c,way,minf(8.,2.+far),dt)
  "shardback":
   # Legs that short can't keep up with you, so it doesn't use them
   if c.state!="roll" and far>ROLLS:
    c.state="roll"
    c.since=0.
    c.calls.call_out("curl")
   elif c.state=="roll" and far<3.6: c.state="follow"
   elif c.state!="roll": c.state="follow"
   var way=h.track(c,place,dt)
   h.turn(c,way,dt,7.)
   h.go(c,way,lerpf(2.,8.8,smoothstep(.1,.5,c.since)) if c.state=="roll" else minf(3.4,1.+far*.5),dt)
   if way==Vector3.ZERO and c.state=="roll": c.state="follow"
  "weatherjack":
   # Hops, and long ones when you run
   c.state="follow"
   var way=h.track(c,place,dt)
   h.turn(c,way,dt,10.)
   h.go(c,way,minf(9.6,1.2+far*1.5),dt)
  "ambermaw":
   c.state="roam"
   var to=h.flat(place-c.position)
   h.life.maw.amble(c,to,clampf(far*.75-1.6,1.5,7.8),dt,place)
# Nothing to do. It looks at you if you are close, and gets on with being what it is
func wait(c,d,dt):
 c.quiet+=dt
 c.state=idles(c)
 if d<5. and c.quiet<4.: face(c,dt)
 if c.kind=="shardback": digs(c,d)
func face(c,dt):
 var to=h.flat(g.pos-c.position)
 if c.kind=="ambermaw": h.life.maw.swing(c,to,dt,.7)
 else: h.turn(c,to,dt,2.5)
# Once a day it turns something up for you
func digs(c,d):
 var b=bonds.shardback
 if b.gift==today() or c.quiet<9. or d>9.: return
 b.gift=today()
 c.set_meta("happy",2.)
 var root=rng.randf()<.5
 var n=(1 if root else 3)*(2 if g.yard.well(c) else 1)
 g.inventory.give("emberroot" if root else "stone",n)
 g.say(title(c)+" dug something up.    "+("Emberroot" if root else "Stone")+" +%d"%n,4.,"SUIT   /   PACK")
 g.save_game()
func leftovers(c,dt):
 var scraps=null
 for o in h.all:
  if o.state=="dead" and o.cuts>=2 and o.kind!="hushcap" and o.position.distance_to(g.pos)<14. and not h.barred(c.position,o.position): scraps=o
 if scraps==null: return false
 var to=scraps.position-c.position
 to.y=0.
 if to.length()>1.6:
  c.state="follow"
  var way=h.track(c,scraps.position,dt)
  h.turn(c,way,dt)
  h.go(c,way,5.,dt)
  return true
 c.state="eat"
 h.turn(c,h.flat(to),dt)
 c.meal+=dt
 if c.meal>4.:
  c.meal=0.
  scraps.state="gone"
  c.set_meta("happy",3.)
  if not h.scraps_seen:
   h.scraps_seen=true
   g.say(title(c)+" has eaten what you left. The bones as well. There is no evidence anything was ever here.",7.)
 return true

# ---- where you left it ----

func stay(c,d,dt,night):
 var bond_=bonds[c.kind]
 if bond_.dine>0.:
  bond_.dine-=dt
  if bond_.dine<=0.: bond_.dish=null
  else:
   c.moving=false
   c.state="munch" if c.kind in ["shardback","weatherjack"] else "eat"
   var to=h.flat(bond_.dish.pos-c.position)
   if c.kind=="ambermaw": h.life.maw.swing(c,to,dt,.7)
   else: h.turn(c,to,dt,5.)
   return
 # Anywhere in its pen is home. Without one, home is the spot itself
 var pen=h.life.trails.pen(c.position)
 var here=c.position-c.anchor
 here.y=0.
 var home=here.length()<PATCH+.6 or (pen!=null and pen.has(square(c.anchor)))
 if home and night and c.woken<=0.:
  c.state="sleep"
  c.spot=null
  return
 # It stops what it is doing when you come up to it
 if home and d<4.5 and c.nap<=0. and bond_.dish==null:
  c.spot=null
  c.t=maxf(c.t,1.5)
  c.quiet=minf(c.quiet+dt,3.9)
  c.state=idles(c)
  face(c,dt)
  return
 if c.nap>0.:
  c.nap-=dt
  c.state="sleep"
  return
 if c.spot==null:
  c.quiet+=dt
  c.state=idles(c)
  if c.kind=="shardback": digs(c,d)
  if not home: c.spot=c.anchor
  elif c.t<=0.: c.spot=somewhere(c,pen if pen!=null and pen.has(square(c.anchor)) else null)
  if c.spot!=null or c.t<=0.: c.t=14. if c.spot!=null else 3.
  return
 var off=c.spot-c.position
 off.y=0.
 if off.length()<.45 or (c.t<=0. and home):
  c.spot=null
  c.quiet=0.
  c.t=rng.randf_range(5.,13.)
  if c.kind!="shardback" and rng.randf()<.2: c.nap=rng.randf_range(8.,20.)
  return
 c.quiet=0.
 if c.kind=="ambermaw":
  c.state="roam"
  h.life.maw.amble(c,h.flat(off),1.5 if home else 3.,dt,c.spot)
  return
 c.state="follow"
 var way=h.track(c,c.spot,dt)
 if way==Vector3.ZERO: c.t=0.
 h.turn(c,way,dt,3.5)
 h.go(c,way,(1.5 if c.kind in ["grimmaw","weatherjack"] else .9) if home else 4.,dt)
func square(p): return Vector2i((Vector2(p.x,p.z)/h.life.trails.SQUARE).round())
# Somewhere else to stand, clear of the rails, the gates and the others
func somewhere(c,pen):
 var trails=h.life.trails
 # All of it, nose included, unless the pen is a tight fit
 var least=h.BODY.get(c.kind,.32)+.4
 var squares=pen.keys() if pen!=null else []
 for i in 14:
  var p=c.anchor+Vector3(sqrt(rng.randf())*PATCH,0,0).rotated(Vector3.UP,rng.randf()*TAU)
  if pen!=null:
   var q=Vector2(squares[rng.randi()%squares.size()])*trails.SQUARE
   p=Vector3(q.x,c.position.y,q.y)
  if p.distance_to(c.position)<1. or not h.clear_at(p,h.girth(c)*.8) or trails.beside(p)<lerpf(NOSE[c.kind]+.1,least,i/13.): continue
  if g.builder.fences.runs.any(func(r): return r.has("leaves") and r.pos.distance_to(p)<2.3): continue
  if all().any(func(o): return o!=c and o.position.distance_to(p)<WIDE[c.kind]+WIDE[o.kind]+.5): continue
  p.y=h.floor_at(p)
  if absf(p.y-c.position.y)<1.5: return p
 return null

# ---- room for each other, and for you ----

# You walked into it, so it moves over
func aside(c,dt):
 var out=h.flat(c.position-g.pos)
 c.state="roam"
 c.quiet=0.
 for a in [0.,.7,-.7,1.4,-1.4]:
  var way=out.rotated(Vector3.UP,a*c.side)
  if h.open_way(c.position,way,1.6,h.girth(c)):
   h.go(c,way,1.7,dt)
   return
# Nobody stands with their head through the fence
func off_rail(c,dt):
 if c.state=="roll" or h.life.trails.beside(c.position)>NOSE[c.kind]: return
 var ahead=h.barred(c.position,c.position+c.dir*NOSE[c.kind])
 var behind=h.barred(c.position,c.position-c.dir*RUMP[c.kind])
 if ahead!=behind: h.shift(c,c.dir*(-1.1 if ahead else 1.1)*dt)
func apart(c,dt):
 if c.state=="sleep": return
 for o in all():
  # The smaller one gives way
  if o==c or WIDE[o.kind]<WIDE[c.kind]: continue
  var by=o.position
  if o.kind!="shardback": by=Geometry3D.get_closest_point_to_segment(c.position,o.position+o.dir*(NOSE[o.kind]-.15),o.position-o.dir*(RUMP[o.kind]-.1))
  var gap=c.position-by
  gap.y=0.
  if gap.length()>=WIDE[c.kind]+WIDE[o.kind]-.1 or absf(o.position.y-c.position.y)>1.5: continue
  h.shift(c,(h.flat(gap) if gap.length()>.02 else o.dir.cross(Vector3.UP))*1.6*dt)

# ---- saving ----

func serialize():
 var out={"told":explained,"wooed":{},"kept":[]}
 for kind in bonds:
  var b=bonds[kind]
  if kind!="grimmaw" and b.who==null and b.feeds>0: out.wooed[kind]=[b.feeds,b.last]
  var c=b.who
  if not is_instance_valid(c): continue
  out.kept.append({"kind":kind,"name":b.name,"x":snappedf(c.position.x,.01),"y":snappedf(c.position.y,.01),"z":snappedf(c.position.z,.01),"turn":snappedf(c.rotation.y,.01),
   "stays":c.stays,"spot":[snappedf(c.anchor.x,.01),snappedf(c.anchor.y,.01),snappedf(c.anchor.z,.01)],"wind":snappedf(c.wind,.1),"gift":b.gift,"fed":snappedf(b.fed,.1)})
 return out
func deserialize(d,old_friend):
 meeting=null
 explained=false
 var had=bonds.grimmaw.name
 var fed=[bonds.grimmaw.feeds,bonds.grimmaw.last]
 for kind in FOOD: bonds[kind]=Bond.new()
 bonds.grimmaw.name=had
 bonds.grimmaw.feeds=fed[0]
 bonds.grimmaw.last=fed[1]
 if d is Dictionary:
  explained=yes(d.get("told"))
  var wooed=d.get("wooed")
  for kind in wooed if wooed is Dictionary else {}:
   if not bonds.has(kind) or not g.records.numbers(wooed[kind]) or wooed[kind].size()!=2: continue
   bonds[kind].feeds=clampi(int(wooed[kind][0]),0,FEEDS-1)
   bonds[kind].last=int(wooed[kind][1])
  var kept=d.get("kept")
  for r in kept if kept is Array else []:
   if not r is Dictionary or not bonds.has(r.get("kind")) or bonds[r.kind].who!=null: continue
   if not g.records.numbers([r.get("x"),r.get("y"),r.get("z"),r.get("turn"),r.get("wind")]): continue
   var at=Vector3(r.x,r.y,r.z)
   var c=back(r.kind,at,str(r.get("name","")).left(14))
   # Your floors aren't solid yet, so it goes back exactly where it was
   c.position=at
   c.rotation.y=r.turn
   c.dir=Vector3(-sin(r.turn),0,-cos(r.turn))
   c.wind=clampf(float(r.wind),0.,100.)
   c.stays=yes(r.get("stays"))
   var spot=r.get("spot")
   c.anchor=Vector3(spot[0],spot[1],spot[2]) if g.records.numbers(spot) and spot.size()==3 else at
   bonds[r.kind].gift=int(r.get("gift",-1)) if g.records.numbers([r.get("gift")]) else -1
   if g.records.numbers([r.get("fed")]): bonds[r.kind].fed=minf(float(r.fed),g.elapsed+h.Clock.DAY)
 # Saved before places were kept: it is at your side
 if old_friend and bonds.grimmaw.who==null:
  var p=g.pos-g.aim*2.5
  back("grimmaw",g.world.ground(p.x,p.z),had)
func yes(v): return v is bool and v
func back(kind,at,called):
 var c=h.spawn(kind,at)
 h.mark(c)
 var b=bonds[kind]
 b.who=c
 b.name=called if called!="" else kind.capitalize()
 b.feeds=maxi(b.feeds,FEEDS)
 tame(c)
 return c
