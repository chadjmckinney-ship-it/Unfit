extends RefCounted
# The Hushcap: a stump with a seam of resin down it, among the roots of the Cinder Canopy. Reach for the resin and it
# stands up. It breathes, if you watch it, and a scan knows. It is slow, it hits like a falling tree, and it lets you leave.
# capwood_life.gd (life) runs this with the rest of the forest; h is creatures.gd, g is landing.gd.

const Body=preload("res://hushcap_body.gd")
const HP=220.
const SWING=42.
# The first hit on one that is still pretending
const CAUGHT=3.
const WALK=2.15
const TURNS=1.45
# How far its fingers get, and from where to where they go: round from behind its own shoulder, across, and out
const REACH=3.4
const FROM=1.95
const TO=-1.25
const DRAW=[.95,.68]
const SWEEP=.42
const RECOVER=[.22,1.05]
# It stops following you this long before it lets go
const SET=.22
const OPENED=2.5
# The stomp, for when you are in under its arms or round behind it, and now and then so you can't settle in. The foot
# goes up, hangs there, and lands where you were a moment before. Nobody parries a foot. Get out from under it, and
# jump or dodge what comes along the ground. Then it has to pull that foot back out
const LIFT=1.15
const STUCK=1.5
const STOMP=60.
const CRUSH=1.0
const TREMOR=25.
const SHOCK=3.2
const UNDER=2.35
# Walk this far off and it folds up again. Something that threw a stone at it is worth a longer walk
const LEASH=15.
const GRUDGE=26.
const PATIENCE=30.
const WIDE=1.15
const AGAIN=600.
# How many stand about in the forest round you, waiting for a hand
const STUMPS=3
const FIGHTING=["rise","stalk","draw","sweep","recover","stagger","lift","stuck"]
const HIDDEN=["stump","sink"]

# Looked up, not kept: the forest owns this, and two that hold each other are never let go when the world closes
var life:
 get: return h.life
var h
var g
var rng
var wait=0.
var skin=preload("res://solid_animal.gd").new()
var quake=preload("res://hushcap_quake.gd").new()

func setup(forest):
 h=forest.h
 g=forest.g
 rng=forest.rng
 quake.begin(h)

# The one that matters: whichever is up, or else the nearest
func giant():
 var best=null
 for c in giants():
  if c.state in FIGHTING: return c
  if best==null or c.position.distance_to(g.pos)<best.position.distance_to(g.pos): best=c
 return best
func giants(): return h.all.filter(func(c): return c.kind=="hushcap" and not c.state in ["dead","gone"])
func up(but=null): return giants().any(func(c): return not is_same(c,but) and c.state in FIGHTING)

func tick(dt):
 wait-=dt
 quake.settle(dt)
 if life.ready() and wait<=0.:
  wait=2.5
  if giants().size()<STUMPS and arrive(): life.breath=.25
 # You can't walk through it, as a stump, on its feet or on the ground
 for c in h.all:
  if c.kind=="hushcap" and c.state!="gone" and c.position.distance_to(g.pos)<7.: skin.press(g,c.beast.solid(),c.position,c.dir,0.,dt)

# ---- being a stump ----

# Among the roots of a big tree, out of your sight, with its back to the trunk
func arrive():
 var found=[]
 for tile in g.world.wilds.tiles.values():
  for tree in tile.trees:
   if tree.taken or tree.scale<.9: continue
   var off=tree.pos-g.pos
   off.y=0.
   var d=off.length()
   if d>42. and d<110. and life.handy(off): found.append(tree)
 for i in mini(8,found.size()):
  var tree=found[rng.randi()%found.size()]
  var f=life.field(tree.pos)
  if f.x<.7 or f.y>.42 or not life.vacant(tree.pos,"hushcap"): continue
  var spot=beside(tree)
  if spot==null or g.builder.pieces.any(func(b): return Vector2(b.pos.x-spot.at.x,b.pos.z-spot.at.z).length()<14.): continue
  sit(spot.at,spot.look)
  return true
 return false
func beside(tree):
 var from=rng.randf()*TAU
 for i in 10:
  var out=Vector3(1,0,0).rotated(Vector3.UP,from+i*TAU/10.)
  var p=tree.pos+out*(1.61*tree.scale+1.9)
  if not h.clear_at(p,1.45) or not life.allowed(p,"hushcap"): continue
  # Level enough that its roots reach the ground all round, and open enough in front to be worth finding
  var y=g.world.height(p.x,p.z)
  var level=true
  for k in 6:
   var q=p+Vector3(1.9,0,0).rotated(Vector3.UP,k*TAU/6.)
   if absf(g.world.height(q.x,q.z)-y)>.55: level=false
  if level and h.clear_at(p+out*3.,1.2): return {"at":g.world.ground(p.x,p.z),"look":out}
 return null
func sit(at,look):
 var c=life.spawn("hushcap",at)
 face(c,look)
 c.state="stump"
 c.beast.display=0.
 c.beast.shown=0.
 return c

# What E says to you when you look at one that is pretending: just what it says at any other resin
func prompt_live(c):
 if c.state!="stump" or c.position.distance_to(g.pos)>3.4 or c.dir.dot(h.flat(g.pos-c.position))<.1: return ""
 return "E    Gather "+g.inventory.defs.resin.name+"    +2"
func reached(c):
 if prompt_live(c)=="": return false
 wake(c)
 if not life.say("hushcap","That was not a stump. I would like it noted that you reached into its chest.",6.): g.say("That one was not a stump.",3.,"SUIT   /   MOTION")
 return true
func wake(c):
 if not c.state in HIDDEN: return
 var fresh=c.state=="stump"
 c.state="rise"
 c.t=Body.RISE*(1.-c.beast.shown)+.05
 c.beast.display=1.
 c.bored=0.
 c.rest=0.
 c.slot=0
 c.rounds=1
 life.trails.forget(c)
 c.calls.call_out("wake")
 if not fresh: return
 # Bark and turf come off it all round as the roots let go
 for i in 7:
  var d=Vector3(1.1,0,0).rotated(Vector3.UP,i*TAU/7.+.3)
  life.maw.fling(c.position+d+Vector3.UP*.5,"bark",3,.16,d*1.6+Vector3.UP*2.,1.6)
  if i%2: life.maw.fling(c.position+d*1.3+Vector3.UP*.1,"turf",4,.10,d*1.3+Vector3.UP*2.2,1.8)
 shake(c,.030)
func sink(c):
 c.state="sink"
 c.t=Body.SINK
 c.beast.display=0.
 c.sure=false
 c.calls.call_out("fold")

# ---- what it does ----

func run(c,dt):
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 var way=h.flat(to)
 if d>life.FAR_OFF or (c.state=="stump" and life.left_behind(c.position)):
  c.state="gone"
  return
 match c.state:
  "stump":
   c.hp=minf(c.max_hp,c.hp+dt*2.)
   c.heard+=dt
   if g.scanner>0. and d<g.scan_range() and d<32. and c.heard>12.:
    c.heard=0.
    if not life.say("breathing","One of those stumps has a pulse, "+h.bearing(c.position)+". Four beats a minute. It is not a patient. Please do not touch it.",8.): g.say("A stump is breathing, "+h.bearing(c.position)+".",4.,"SUIT   /   SCAN")
  "sink":
   if c.t<=0.:
    c.state="stump"
    c.known=false
  "rise":
   # It comes round to you as it stands
   if c.t<Body.RISE*.6: swing(c,way,dt,.8)
   if c.t<=0.: c.state="stalk"
  "stalk": stalk(c,way,d,dt)
  "draw":
   if c.t>SET: swing(c,way,dt,.9)
   if c.t<=0.:
    c.state="sweep"
    c.t=SWEEP
    c.struck=false
    c.turned=0.
    c.calls.call_out("gust")
  "sweep": sweep(c,way,d,dt)
  "recover":
   if c.t<=0.:
    # Two swings, one from each side
    if c.slot==1 and d<REACH+1.6 and not life.haven(): pull_back(c,way)
    else:
     c.state="stalk"
     c.slot=0
     c.rest=.55
     c.rounds+=1
  "lift":
   if c.t>SET+.35: swing(c,way,dt,.55)
   if c.t>SET: aim_foot(c)
   if c.t<=0.: stomp(c,d)
  "stuck":
   if c.t<=STUCK*.30 and not c.struck:
    # Out it comes, with a good part of the forest floor
    c.struck=true
    c.calls.call_out("uproot")
    life.maw.fling(foot(c)+Vector3.UP*.1,"turf",5,.10,Vector3.UP*2.2-c.dir*.6,1.3)
   if c.t<=0.:
    c.state="stalk"
    c.slot=0
    c.rest=.35
  "stagger":
   if c.t<=0.:
    c.state="stalk"
    c.slot=0
    c.rest=.2

func stalk(c,way,d,dt):
 c.bored+=dt
 # Far enough away, it loses interest. It has all the time in the world
 c.left=c.left+dt if d>(GRUDGE if c.sure else LEASH) or life.haven() else 0.
 if c.left>.8 or c.bored>PATIENCE:
  c.left=0.
  sink(c)
  return
 if d<REACH-.35 and absf(g.pos.y-c.position.y)<2.6 and h.can_reach(c,g.pos):
  swing(c,way,dt)
  if c.rest>0.: return
  var ahead=c.dir.dot(way)
  if (d<UNDER and (c.rounds>0 or ahead<.3)) or (ahead>.55 and (c.rounds>2 or (c.rounds==2 and rng.randf()<.6))): raise_foot(c,way)
  elif ahead>.55:
   c.slot=0
   pull_back(c,way)
  return
 var going=life.trails.way(c,g.pos,WIDE,dt)
 swing(c,going,dt)
 h.go(c,c.dir,WALK*smoothstep(.2,.95,c.dir.dot(going)),dt)
func pull_back(c,way):
 c.state="draw"
 # The arm with the clear swing, and never the same one twice running
 if c.slot==1: c.side*=-1.
 elif in_the_way(c,way,c.side)!=null and in_the_way(c,way,-c.side)==null: c.side*=-1.
 c.t=DRAW[c.slot]
 c.slot+=1
 c.bored=0.
 c.calls.call_out("heave",DRAW[0]/c.t)
 if not g.combat.taught:
  g.combat.taught=true
  g.say("It swings wide and slow. Hold right mouse to block. With it held, Space dodges the way you’re moving.",7.)

# ---- the foot ----

# The foot on your side, or the other one from last time if you are dead ahead
func raise_foot(c,way):
 c.state="lift"
 c.t=LIFT
 c.rounds=0
 c.bored=0.
 c.struck=false
 var off=c.dir.cross(Vector3.UP).dot(way)
 c.side=signf(off) if absf(off)>.2 else -c.side
 aim_foot(c)
 c.calls.call_out("lift")
 life.say("stomp","It has feet, and it is about to show you one. Move. Jump when it lands.",5.)
# As near to you as that leg goes, in its own sculpted metres: where its ankle will be when the sole is flat
func aim_foot(c):
 var b=c.beast
 var to=(g.pos-c.position)/b.stands
 var x=clampf(to.dot(c.dir.cross(Vector3.UP))*c.side,.13,.44)
 var z=clampf(to.dot(c.dir),-.02,.60)
 b.mark=Vector3(x*c.side,0,-z+.10)
# The middle of that foot on the ground
func foot(c):
 var m=c.beast.mark
 var p=c.position+(c.dir.cross(Vector3.UP)*m.x-c.dir*(m.z-.10))*c.beast.stands
 return g.world.ground(p.x,p.z)
func stomp(c,_d):
 c.state="stuck"
 c.t=STUCK
 c.since=0.
 c.struck=false
 var at=foot(c)
 c.calls.call_out("stomp")
 shake(c,.075)
 quake.stamp(at,SHOCK)
 for i in 6:
  var out=Vector3(1,0,0).rotated(Vector3.UP,i*TAU/6.+.4)
  life.maw.fling(at+out*.75,"turf",3,.13,out*2.1+Vector3.UP*3.4,1.4)
 # And what was hanging on under its cap comes loose
 life.maw.fling(c.position+Vector3.UP*3.7+c.dir*.4,"bark",6,.09,Vector3.DOWN*.5,1.5)
 var off=g.pos-at
 off.y=0.
 var far=off.length()
 var up=g.pos.y-g.world.height(g.pos.x,g.pos.z)
 var under=far<CRUSH and absf(g.pos.y-at.y)<1.9
 # The rest of it goes along the ground, and you are only on the ground if you haven't jumped
 if not under and (far>SHOCK or up>.45 or not h.can_reach(c,g.pos)): return
 var today=int(g.elapsed/h.Clock.DAY)
 var met_=g.combat.take(STOMP if under else TREMOR,c.position,true,.6 if under else .3)
 if int(g.elapsed/h.Clock.DAY)!=today: return # you went down, and the day was cleared
 var out_=h.flat(off) if far>.2 else c.dir
 match met_:
  "hit": g.combat.shove=out_*(13. if under else 8.)
  "blocked": g.combat.shove=out_*(9. if under else 4.)

# Round to the right of where it faces is positive, for its right arm. Turned over for its left
func bearing(c,d,side): return -c.dir.signed_angle_to(d,Vector3.UP)*side
func hand(c):
 var u=1.-clampf(c.t/SWEEP,0.,1.)
 return lerpf(FROM,TO,u*u*(3.-2.*u))
# The first trunk that arm would meet before it got to you: how far round, and where
func in_the_way(c,way,side):
 var you=bearing(c,way,side)
 var best=null
 for b in life.maw.near_trunks(c.position):
  var off=Vector3(b.x-c.position.x,0,b.z-c.position.z)
  var far=off.length()
  # A trunk is narrower at that height than at its foot
  var thick=b.y*.78
  if far-thick>2.7 or far<=thick: continue
  var a=bearing(c,off/far,side)+asin(thick/far)
  if a>FROM or a<maxf(you,TO): continue
  if best==null or a>best[0]: best=[a,c.position+off/far*(far-thick)]
 return best
func sweep(c,way,d,dt):
 var now=hand(c)
 # A tree will stop it when you can't
 var tree=in_the_way(c,way,c.side) if not c.struck else null
 if tree!=null and now<=tree[0]:
  c.turned=1.+(1.-clampf(c.t/SWEEP,0.,1.))
  c.state="recover"
  c.t=1.5
  c.slot=2
  c.since=0.
  c.calls.call_out("knock")
  life.maw.fling(tree[1]+Vector3.UP*1.4,"bark",12,.17,h.flat(c.position-tree[1])*2.+Vector3.UP*1.6,2.4)
  shake(c,.045)
  life.say("trunk","It has hit a tree on your behalf. Keep trees where they are useful.",6.)
  return
 if not c.struck and d<REACH and bearing(c,way,c.side)>=now and bearing(c,way,c.side)<FROM+.1 and absf(g.pos.y-c.position.y)<2.4 and h.can_reach(c,g.pos):
  c.struck=true
  var today=int(g.elapsed/h.Clock.DAY)
  c.calls.call_out("club")
  var met=g.combat.take(SWING,c.position)
  if int(g.elapsed/h.Clock.DAY)!=today: return # you went down, and the day was cleared
  # The way its hand is going
  var across=way.cross(Vector3.UP)*-c.side
  match met:
   "hit": g.combat.shove=h.flat(across+way*.7)*12.
   "blocked": g.combat.shove=h.flat(across+way*.6)*6.
   "parried":
    c.state="stagger"
    c.t=OPENED+g.combat.dazzle()
    c.since=0.
    c.slot=0
    shake(c,.03)
    return
 if c.t<=0.:
  c.state="recover"
  c.t=RECOVER[c.slot-1]
  c.since=0.
  c.turned=0.

func struck(c):
 if c.state in HIDDEN: wake(c)
 # It takes stones from out of reach personally
 if c.position.distance_to(g.pos)>8.: c.sure=true
func soak(c,amount,_by):
 if c.state!="stump" or c.known: return amount
 c.known=true
 life.say("caught","It was counting on you not doing that.",5.)
 return amount*CAUGHT
func died(c):
 life.clear_out(c,AGAIN)
 g.say("Hushcap down. Hold E to cut its cap off.",4.,"SUIT   /   MOTION")
 g.save_game()

func prompt(c): return "HOLD E    "+("Cut off its cap" if c.cuts==0 else "Break out the resin")
func reward(c):
 if c.cuts==1:
  # Its cap is hollow, and two of them make the biggest pack there is
  g.inventory.give("hushcap_crown",1)
  g.inventory.give("hardcap",3)
  g.say("Hushcap crown +1    /    Hardcap +3",4.,"SUIT   /   PACK")
  life.say("crown","Hollow, light and watertight. Two of those would make you a much bigger pack. I doubt the next one will volunteer.",8.)
  return
 c.life=60.
 g.inventory.give("resin",3)
 g.say("Amber resin +3",3.,"SUIT   /   PACK")

# From your eyes to the part of it you are looking at: anywhere from its knees to its chest, or the whole of a stump
func closest(c,look):
 var foot=c.position+g.position-g.cam.global_position
 var out=foot-h.flat(foot)*.45
 # Where your line of sight passes nearest its middle
 var level=Vector2(look.x,look.z).length()
 var up=look.y/maxf(level,.15)*Vector2(out.x,out.z).length()
 return Vector3(out.x,clampf(up,foot.y+.5,foot.y+(2.5 if c.state in HIDDEN else 3.6)),out.z)
# A stone or an arrow, against the body it really has
func met(c,a,b):
 for p in c.beast.solid():
  var near=Geometry3D.get_closest_points_between_segments(a,b,p[0],p[1])
  if near[0].distance_to(near[1])<p[2]+.06: return true
 return false

# ---- moving that much wood ----

func face(c,d):
 if d==Vector3.ZERO: return
 c.dir=d
 c.rotation.y=atan2(-d.x,-d.z)
func swing(c,want,dt,share=1.):
 if want==Vector3.ZERO: return
 var most=TURNS*share*dt
 face(c,h.flat(c.dir.rotated(Vector3.UP,clampf(c.dir.signed_angle_to(want,Vector3.UP),-most,most))))
# You feel it through the ground
func shake(c,much): g.combat.kick+=Vector3(-much,0,much*.5)*clampf(1.-c.position.distance_to(g.pos)/16.,0.,1.)

func pose(c,dt):
 var b=c.beast
 b.arm=c.side
 b.blow=-1.
 b.reel=-1.
 b.stamp=-1.
 b.heel=c.side
 match c.state:
  "draw": b.blow=1.-clampf(c.t/DRAW[c.slot-1],0.,1.)
  "sweep": b.blow=2.-clampf(c.t/SWEEP,0.,1.)
  "recover":
   # Off a trunk, the arm goes back the way it came
   if c.turned>0.: b.blow=c.turned*(1.-smoothstep(.25,1.,c.since/1.5))
   else: b.blow=2.+clampf(c.since/1.05,0.,1.)
  "lift": b.stamp=1.-clampf(c.t/LIFT,0.,1.)
  "stuck": b.stamp=2.-clampf(c.t/STUCK,0.,1.)
  "stagger": b.reel=1.-clampf(c.t/OPENED,0.,1.)
 var yaw=life.watching(c,.95) if c.state in FIGHTING else 0.
 c.head.rotation.x=lerpf(c.head.rotation.x,-.10 if c.state in FIGHTING else 0.,1.-exp(-dt*3.))
 c.head.rotation.y=lerpf(c.head.rotation.y,yaw,1.-exp(-dt*3.5))
 var steps=b.steps
 b.follow(c,dt,0.)
 if b.steps!=steps and c.pace>.3:
  c.calls.call_out("tread")
  shake(c,.010)
# Straight to lying down, for one that was dead when you saved
func slump(c,amount):
 if amount<1.: return
 c.beast.fallen=1.
 c.beast.shown=1.
 c.beast.display=1.
