extends RefCounted
# The Capwood's own animals. Lanternbacks wade the Spore Gardens by day in twos and threes, and run into the gold
# haze when you come close. Cinderlings hunt the Cinder Canopy in fives, and only two ever jump at once. The Ambermaw,
# the Hushcap and the Drape have files of their own.
# creatures.gd (h) runs these alongside its own; g is landing.gd.

const Body=preload("res://capwood_beast.gd")
const Maw=preload("res://ambermaw.gd")
const Hush=preload("res://hushcap.gd")
const Drape=preload("res://drape.gd")
const KINDS=["lanternback","cinderling","ambermaw","hushcap","drape"]
const HP={"lanternback":60.,"cinderling":15.,"ambermaw":Maw.HP,"hushcap":Hush.HP,"drape":Drape.HP}
# A Settlement Core clears the same ground of these as it does of this Basin animal
const LIKE={"lanternback":"fleetling","cinderling":"grimmaw","ambermaw":"grimmaw","hushcap":"grimmaw","drape":"grimmaw"}
# How hard a hit shoves each one, against a Grimmaw
const LIGHT={"lanternback":.2,"cinderling":1.25,"ambermaw":.04,"hushcap":.05,"drape":.5}
const HEARTH=8.
const FAR_OFF=140.
# How many of each the forest round you holds at once. Night belongs to the Cinderlings
const HERDS=2
const PACKS=2
const PACKS_DARK=3
# Nobody turns up closer to the next lot than this
const APART=32.
# Go this far past one that never noticed you and it is behind you for good, so there can be another ahead
const PASSED=85.
# Kill something and this much forest is empty of its kind for a while. The rest of the forest isn't
const CLEARED=90.

# ---- Lanternback ----
const SHY=12.
# Five bolts and it is spent, each a little slower than the last
const BOLT=20.
const BOLT_TIME=2.4
const FAST=8.5
const SLOWS=.45
const SPENT=8.
# Only from behind, while it stands there pretending to be a mushroom
const KICK=34.
const KICK_TELL=.6
const KICK_REACH=2.8
const HERD_AGAIN=300.

# ---- Cinderlings ----
const PACK=5
const NOTICE=14.
const NOTICE_DARK=18.
# Running, they hear you this much further off. Walk, and you can still slip by
const LOUD=9.
# After any fight they leave you be for a while
const BREATHER=30.
const UNDERFOOT=8.
# They hunt on their own ground: get this far from where it started and they let you go
const GROUND=55.
const ALERT=1.5
const RING=4.7
# A thrust reaches 3.7 m. Between jumps they stay outside this.
const CLEAR_OF=4.1
const SPEED=7.2
# Faster than you walk, slower than you sprint
const BACKS_OFF=6.2
const NIP=28.
const FLARE=.7
const LEAP=.42
const HASTY=.16
# One of them dies and the rest hold off for a moment
const SHAKEN=1.1
const FLAT=2.
# Jumping at the same moment
const PAIR=2
# This many dead and the rest leave
const BROKEN=3
# A parry makes the others think about it this long
const SPOOKED=2.5
const PACK_AGAIN=240.
const LOST=30.
const PATIENCE=20.
# The gold cloud one leaves: how wide, how long, and how fast you breathe it in. It never does damage.
const PUFF=2.
const PUFF_TIME=6.
const DOSE=.16
const HERS=30.

var h
var g
var maw=Maw.new()
var hush=Hush.new()
var drape=Drape.new()
var trails=preload("res://trails.gd").new()
var skin=preload("res://solid_animal.gd").new()
var packs=[]
# The one that matters: whichever is on you, or else the nearest
var pack:
 get:
  var best=null
  for p in packs:
   if p.state!="roam": return p
   if best==null or p.at.distance_to(g.pos)<best.at.distance_to(g.pos): best=p
  return best
var lots=0
# On their way in: one animal a frame, and a breath between one lot and the next, so you never feel them arrive
var coming=[]
var breath=0.
# Where you killed what, and until when it stays quiet there: [kind, x, z, until]
var cleared=[]
var herd_wait=0.
var pack_wait=0.
var inside=false
var look=0.
var puffs=[]
# Which way you are moving, metres a second, smoothed
var drifting=Vector3.ZERO
var stood=Vector3.ZERO
# How long since anything here was after you
var rested=99.
var told={}
var rng=RandomNumberGenerator.new()

func setup(creatures):
 h=creatures
 g=h.g
 rng.seed=g.world.layout.stream(77125)
 maw.setup(self)
 hush.setup(self)
 drape.setup(self)
 trails.setup(h)

func say(id,words,secs=7.):
 if told.has(id): return false
 told[id]=true
 g.say(words,secs)
 return true

# ---- the forest ----

# How much Capwood there is at p, and how much of it is Spore Garden. Matches capwood.gd's own reading.
func field(p):
 var wild=g.world.wilds
 var at=Vector2(p.x,p.z)
 var fringe=smoothstep(0.,48.,-g.world.Landscape.distance_left(at))
 if fringe<=0.: return Vector2.ZERO
 var f=wild.cap.field(wild,at)
 return Vector2(fringe*smoothstep(.16,.96,f.x),f.y)
# How thick the gold haze hangs at p, 0 to 1
func haze(p):
 var f=field(p)
 return f.x*f.y*smoothstep(-.09,.32,g.world.wilds.cap.habitat.banks.get_noise_2d(p.x+115.,p.z+337.))
func allowed(p,kind):
 # Nothing else lives in Old Mother Cap’s clearing
 if g.world.wilds.distress.dens.has(1) and Vector2(p.x,p.z).distance_to(g.world.wilds.distress.dens[1].p)<HERS: return false
 return not h.warded(p,LIKE[kind],3.) and not h.heater_near(p,HEARTH+3.) and g.world.margin(Vector2(p.x,p.z))>6.
# Ground that calls a fight off once you are standing on it
func haven(): return h.warded(g.pos,LIKE.cinderling) or h.heater_near(g.pos,HEARTH)!=null
# Somewhere empty that you can't see from where you stand
func spot(kind,near,far):
 var off=Vector3(rng.randf_range(near,far),0,0).rotated(Vector3.UP,rng.randf()*TAU)
 # On the move, you come across things. They don't come up behind you
 if drifting.length()>2. and rng.randf()<.8: off=h.flat(drifting).rotated(Vector3.UP,rng.randf_range(-.8,.8)*rng.randf())*rng.randf_range(72.,far+5.)
 var p=g.pos+off
 if not unseen(off) or not vacant(p,kind) or not allowed(p,kind) or not h.clear_at(p,1.4): return null
 if g.builder.pieces.any(func(b): return Vector2(b.pos.x-p.x,b.pos.z-p.z).length()<8.): return null
 return g.world.ground(p.x,p.z)
# Far enough off, or behind you, that you don't see it appear
func unseen(off): return off.length()>70. or h.flat(off).dot(g.aim)<.25
# For the two that belong to a tree or a pool: on the move, only what is ahead of you
func handy(off): return unseen(off) and (drifting.length()<2. or h.flat(off).dot(h.flat(drifting))>.65)
# Room for one more here: nothing else about, and you haven't just emptied the place of them
func vacant(p,kind):
 for c in h.all:
  # A Drape is overhead, and in nobody's way
  if c.kind in KINDS and c.kind!="drape" and not c.pet and c.state!="dead" and c.state!="gone" and c.position.distance_to(p)<APART: return false
 for e in cleared:
  if e[0]==kind and e[3]>g.elapsed and Vector2(e[1]-p.x,e[2]-p.z).length()<CLEARED: return false
 return true
func clear_out(c,secs):
 cleared.append([c.kind,snappedf(c.position.x,.1),snappedf(c.position.z,.1),snappedf(g.elapsed+secs,.1)])
 if cleared.size()>24: cleared.pop_front()
const CALM=["roam","eat","idle","roost","stump","hang"]
func dozy(c): return c.kind in KINDS and not c.pet and c.state in CALM and c.hold<=0. and c.push==Vector3.ZERO and c.position.distance_to(g.pos)>62.
func left_behind(p):
 var off=p-g.pos
 off.y=0.
 return off.length()>FAR_OFF or (off.length()>PASSED and drifting.length()>2. and off.dot(drifting)<0.)
# One fight at a time. Whatever isn't in it minds its own business
func brawl(but=null): return packs.any(func(p): return not is_same(p,but) and p.state in ["alert","hunt"]) or hush.up(but) or maw.up(but) or drape.up(but)
func herd(): return h.all.filter(func(c): return c.kind=="lanternback" and c.state!="dead" and c.state!="gone")
func mob(p=null): return h.all.filter(func(c): return c.kind=="cinderling" and c.state!="dead" and c.state!="gone" and (p==null or is_same(c.lot,p)))
func herds():
 var out={}
 for c in herd(): out[c.lot]=true
 return out.size()
# Something a bonded Grimmaw should take an interest in
func menacing(c): return not c.pet and ((c.kind=="cinderling" and c.state in ["alert","circle","flare","leap","recover","stagger"]) or (c.kind=="ambermaw" and c.state in Maw.FIGHTING) or (c.kind=="hushcap" and c.state in Hush.FIGHTING) or (c.kind=="drape" and c.state in ["stagger","crawl"]))

# Is the player in the Capwood? Asked before anything, here or in the Basin, decides to turn up.
func sense(dt):
 look-=dt
 if look<=0.:
  look=1.
  inside=field(g.pos).x>.35
  cleared=cleared.filter(func(e): return e[3]>g.elapsed)

# Is this a moment for something new to turn up?
func ready(): return inside and coming.is_empty() and breath<=0.

func tick(dt,night):
 var moved=(g.pos-stood)/maxf(dt,.001)
 stood=g.pos
 moved.y=0.
 drifting=drifting.lerp(moved,1.-exp(-dt*9.)) if moved.length()<15. else Vector3.ZERO
 rested=0. if brawl() else rested+dt
 herd_wait-=dt
 pack_wait-=dt
 breath-=dt
 if not coming.is_empty():
  come(coming.pop_front())
  breath=.25
 if ready() and herd_wait<=0.:
  herd_wait=1.5
  if herds()<HERDS and spawn_herd(night): breath=.25
 if ready() and pack_wait<=0.:
  pack_wait=1.5
  if packs.size()<(PACKS_DARK if night else PACKS) and spawn_pack(): breath=.25
 for p in packs.duplicate(): lead(p,dt,night)
 maw.tick(dt)
 hush.tick(dt)
 drape.tick(dt)
 lean(dt)
 drift(dt)

# You can't walk through a Lanternback, standing or lying. Only the nearest one is ever close enough to matter
func lean(dt):
 var near=null
 var most=4.5
 for c in h.all:
  if c.kind!="lanternback" or c.state=="gone" or c.cuts>=2: continue
  var d=c.position.distance_to(g.pos)
  if d<most:
   near=c
   most=d
 if near: skin.press(g,near.beast.solid(),near.position,near.dir,near.pace,dt)

func spawn(kind,p):
 var c=h.spawn(kind,p)
 c.rotation.y=rng.randf()*TAU
 c.dir=-c.global_basis.z
 return c
func spawn_herd(night=false):
 var best=null
 var most=0.
 for i in 14:
  var p=spot("lanternback",38.,95.)
  if p==null: continue
  var f=field(p)
  if f.x<.6 or f.y<.6: continue
  # They like their feet wet
  var worth=f.y+g.world.wilds.water_at(Vector2(p.x,p.z))+rng.randf()*.4
  if worth>most:
   most=worth
   best=p
 if best==null: return false
 var n=rng.randi_range(2,3)
 var from=rng.randf()*TAU
 var came=false
 lots+=1
 for i in n:
  var p=best+Vector3(3.6,0,0).rotated(Vector3.UP,from+i*TAU/n)
  if not h.clear_at(p,1.) or not allowed(p,"lanternback"): continue
  coming.append({"kind":"lanternback","at":p,"lot":lots,"night":night})
  came=true
 return came
func spawn_pack():
 for i in 14:
  var p=spot("cinderling",50.,95.)
  if p==null: continue
  var f=field(p)
  if f.x<.6 or f.y>.42: continue
  gather(p,false)
  return true
 return false
func come(e):
 var c=spawn(e.kind,g.world.ground(e.at.x,e.at.z))
 c.lot=e.lot
 if e.kind=="lanternback":
  c.anchor=c.position
  c.t=rng.randf_range(1.,5.)
  if e.night: c.state="roost"
  return
 c.state="roam"
 c.slot=e.slot
 c.plump=e.slot%2==1
 c.t=rng.randf()*3.
func gather(at,now=true):
 var p={"state":"roam","at":at,"t":rng.randf_range(12.,20.),"eyes":0.,"slain":0,"next":0.,"turn":rng.randf()*TAU,"spin":1. if rng.randf()<.5 else -1.,"back":0.,"lost":0.,"dull":0.,"keen":false,"heard":NOTICE,"from":at}
 packs.append(p)
 for i in PACK:
  var q=at+Vector3(1.5+.4*(i%3),0,0).rotated(Vector3.UP,i*TAU/PACK)
  if not h.clear_at(q,.4): q=at
  coming.append({"kind":"cinderling","at":q,"lot":p,"slot":i})
  if now or i==0: come(coming.pop_back())
 return p
# Everyone alive and wild is gone, or a save was loaded
func reset():
 packs.clear()
 coming.clear()
 for p in puffs: p.node.queue_free()
 puffs.clear()
 maw.reset()
 look=0.

func run(c,dt,night):
 c.t-=dt
 c.since+=dt
 c.rest-=dt
 if c.kind=="lanternback": graze(c,dt,night)
 elif c.kind=="ambermaw": maw.run(c,dt)
 elif c.kind=="hushcap": hush.run(c,dt)
 elif c.kind=="drape": drape.run(c,dt)
 else: scamper(c,dt)

# ---- Lanternback ----

func graze(c,dt,night):
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 if d>FAR_OFF or (c.state in ["idle","eat","roost"] and left_behind(c.position)):
  c.state="gone"
  return
 match c.state:
  "idle","eat","roost":
   if d<SHY:
    bolt(c)
    # One goes, they all go
    for o in herd():
     if o!=c and o.state in ["idle","eat","roost"] and o.position.distance_to(c.position)<16.: bolt(o)
    return
   if d>20.: c.wind=minf(100.,c.wind+dt*3.)
   if d<34. and h.can_reach(c,g.pos) and g.aim.dot(to/-maxf(d,.1))>.7: say("lanternback","That tree is grazing. The survey has it filed under scenery.")
   if night:
    c.state="roost"
    return
   if c.state=="roost": c.state="idle"
   wade(c,dt)
  "bolt":
   var way=h.steer(c,c.goal,3.8)
   h.turn(c,way,dt,6.)
   h.go(c,way,FAST-SLOWS*(100.-c.wind)/BOLT,dt)
   # The last of its wind goes on getting into the gold
   if c.t<=0. and c.wind<=BOLT and c.t>-3. and c.home!=null and haze(c.position)<.55:
    var on=c.home.at-c.position
    on.y=0.
    if on.length()>2.: c.goal=h.flat(on)
    return
   if c.t<=0.:
    c.wind-=BOLT
    if c.wind<=.01:
     c.wind=0.
     c.state="winded"
     c.t=SPENT
     c.sure=false
     if not say("mushroom","It has folded its fan and is standing very still. I believe it is being a mushroom."): g.say("Lanternback is winded. Come at it from the front.",2.5,"SUIT   /   MOTION")
    else: settle(c)
  "winded":
   if c.t<=0.:
    c.wind=BOLT*2.
    settle(c)
   elif not c.sure and c.rest<=0. and behind(c,to,d):
    c.state="kick"
    c.left=c.t
    c.t=KICK_TELL
    # The foot on your side
    c.side=1. if c.dir.cross(Vector3.UP).dot(to)>0. else -1.
    c.calls.call_out("snort")
  "kick":
   if c.t>0.: return
   c.state="winded"
   c.t=maxf(.6,c.left-KICK_TELL)
   c.since=0.
   c.rest=1.4
   if not behind(c,to,d): return
   c.calls.call_out("kick")
   match g.combat.take(KICK,c.position):
    "hit": g.combat.shove=h.flat(to)*7.
    # Turned aside once, it gives that up
    "parried":
     c.sure=true
     c.t+=g.combat.dazzle()
func behind(c,to,d): return d<KICK_REACH and c.dir.dot(h.flat(to))<-.5 and absf(g.pos.y-c.position.y)<1.2
func settle(c):
 c.state="idle"
 c.t=1.2
 c.anchor=c.position
func wade(c,dt):
 var way=c.anchor-c.position
 way.y=0.
 if c.state=="idle" and way.length()>.8:
  way=h.steer(c,h.flat(way),minf(3.,way.length()))
  h.turn(c,way,dt,2.5)
  h.go(c,way,1.5,dt)
  if c.t<-14.: c.anchor=c.position
  return
 if c.t>0.: return
 if c.state=="eat":
  c.state="idle"
  c.t=1.
  c.anchor=c.position
  # On to the next pool, near the others
  var best=-9.
  var mates=herd()
  for i in 10:
   var p=c.position+Vector3(rng.randf_range(4.,13.),0,0).rotated(Vector3.UP,rng.randf()*TAU)
   if not h.clear_at(p,.9) or not allowed(p,"lanternback") or field(p).y<.4: continue
   var worth=g.world.wilds.water_at(Vector2(p.x,p.z))*1.5+rng.randf()
   for o in mates:
    if o!=c: worth-=absf(o.position.distance_to(p)-6.)*.06
   if worth>best:
    best=worth
    c.anchor=g.world.ground(p.x,p.z)
 else:
  c.state="eat"
  c.t=rng.randf_range(6.,12.)
# Away from you, and into the thickest gold it can find: nothing else on this planet can follow it there
func bolt(c):
 # One of them calls and they all go
 if c.state!="bolt" and h.alarm_wait<=0.:
  h.alarm_wait=2.5
  c.calls.call_out("hoot")
 c.state="bolt"
 c.t=BOLT_TIME
 var away=h.flat(c.position-g.pos)
 # It picks a bank of haze and keeps making for it until it gets there or you cut it off
 var left=c.home.at-c.position if c.home!=null else Vector3.ZERO
 left.y=0.
 if left.length()<7. or h.flat(left).dot(away)<-.1:
  c.home=null
  var most=.25
  # Only as far as the wind it has left will carry it, and through gold on the way if it can
  var far=clampf(c.wind/BOLT*16.+10.,26.,75.)
  for i in 40:
   var p=c.position+away.rotated(Vector3.UP,rng.randf_range(-1.5,1.5))*rng.randf_range(14.,far)
   var worth=haze(p)+haze((p+c.position)*.5)*.4+rng.randf()*.1
   if worth>most and field(p).x>.5 and allowed(p,"lanternback"):
    most=worth
    c.home={"at":p}
 var goal=h.flat(c.home.at-c.position) if c.home!=null else away
 var best=-99.
 for i in 16:
  var d=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/16.)
  var end=c.position+d*21.
  var worth=d.dot(away)*.9+d.dot(goal)*1.6
  if d.dot(away)<-.2: worth-=2.
  if not h.open_way(c.position,d,3.4): worth-=1.5
  if not allowed(end,"lanternback"): worth-=2.
  if field(end).x<.4: worth-=1.5
  if worth>best:
   best=worth
   c.goal=d

# ---- the pack ----

func lead(pack,dt,night):
 var mates=mob(pack)
 if mates.is_empty():
  drop(pack)
  return
 var near=INF
 for c in mates: near=minf(near,c.position.distance_to(g.pos))
 pack.t-=dt
 match pack.state:
  "roam":
   if near>FAR_OFF or mates.all(func(c): return left_behind(c.position)):
    disband(pack)
    return
   pack.keen=drifting.length()>4.2 and rested>BREATHER and near<75. and not haven()
   if pack.keen: pack.t=minf(pack.t,1.5)
   if pack.t<=0.: wander(pack,night)
   var sees=near<earshot(night) and not haven() and not brawl(pack) and mates.any(func(c): return spots(c,night))
   pack.eyes=pack.eyes+dt if sees else maxf(0.,pack.eyes-dt)
   if pack.eyes>.35: alarm(pack,mates)
  "alert":
   # They want to see whether you run. Get clear now and they let it go.
   if near>pack.heard+5. or haven(): calm(pack,mates)
   elif pack.t<=0. or near<5.5: hunt(pack,mates)
  "hunt":
   pack.turn+=pack.spin*.3*dt
   pack.back-=dt
   pack.dull+=dt
   pack.lost=pack.lost+dt if near>LOST or haven() else 0.
   if pack.lost>2. or pack.dull>PATIENCE or g.pos.distance_to(pack.from)>GROUND:
    # Somebody else's turn, somewhere else
    clear_out(mates[0],60.)
    scatter(pack,mates)
    return
   pack.next-=dt
   if pack.next>0. or pack.back>0.: return
   if mates.filter(func(c): return c.state in ["flare","leap"]).size()>=PAIR: return
   var ready=mates.filter(func(c): return c.state=="circle" and c.rest<=0. and c.position.distance_to(g.pos)>3.3 and within(c) and lane(c))
   if ready.is_empty(): return
   var c=ready[rng.randi()%ready.size()]
   c.state="flare"
   c.t=FLARE
   pack.next=rng.randf_range(.6,1.1)
   pack.dull=0.
   c.calls.call_out("rattle")
   if not g.combat.taught:
    g.combat.taught=true
    g.say("When the red one opens, it jumps. Hold right mouse to block. With it held, Space dodges the way you’re moving.",7.)
func within(c):
 var d=c.position.distance_to(g.pos)
 return d>1.6 and d<6.8 and absf(g.pos.y-c.position.y)<1.6
# Nothing solid between it and you
func lane(c):
 var way=h.flat(g.pos-c.position)
 var d=c.position.distance_to(g.pos)
 for i in range(1,int((d-.7)/.6)+1):
  if not h.clear_at(c.position+way*i*.6,.25): return false
 return h.can_reach(c,g.pos) and not h.barred(c.position,g.pos)
func earshot(night):
 # Still getting your breath back: only if you walk right into them
 if rested<BREATHER: return UNDERFOOT
 return (NOTICE_DARK if night else NOTICE)+LOUD*smoothstep(4.4,6.,drifting.length())
func spots(c,night):
 if c.position.distance_to(g.pos)>=earshot(night): return false
 # Trunks and rises hide you, not only walls
 return h.ray(c.position+Vector3.UP*.75,g.pos+Vector3.UP*1.3,3).is_empty()
func wander(pack,night):
 pack.t=rng.randf_range(16.,28.)
 # They drift your way, more so after dark
 var want=16. if night else 30.
 var by=g.pos
 if brawl(pack): want=60.
 elif rested<BREATHER: want=40.
 elif pack.keen:
  # They can hear you coming, so they go where you are going to be
  want=6.
  by+=drifting*clampf(pack.at.distance_to(g.pos)/9.,.5,7.)
 var best=INF
 var next=null
 for i in 10:
  var p=pack.at+Vector3(rng.randf_range(9.,20.),0,0).rotated(Vector3.UP,rng.randf()*TAU)
  if not h.clear_at(p,1.) or not allowed(p,"cinderling"): continue
  var f=field(p)
  if f.x<.5 or f.y>.6: continue
  var worth=absf(p.distance_to(by)-want)+rng.randf()*(3. if pack.keen else 14.)
  if worth<best:
   best=worth
   next=p
 if next!=null: pack.at=g.world.ground(next.x,next.z)
func alarm(pack,mates):
 pack.state="alert"
 pack.t=ALERT
 pack.heard=earshot(false)
 for c in mates:
  c.state="alert"
  c.since=0.
  c.rest=rng.randf()*.4
 mates[0].calls.call_out("chirp")
 if not say("cinderling","Five small heat signatures. Four are looking at you. I would find out about the fifth."): g.say("Cinderlings, "+h.bearing(mates[0].position)+". They have seen you.",3.,"SUIT   /   MOTION")
func calm(pack,mates):
 pack.state="roam"
 pack.eyes=0.
 pack.t=rng.randf_range(6.,12.)
 for c in mates:
  c.state="roam"
  c.t=rng.randf()*2.
func hunt(pack,mates):
 pack.state="hunt"
 pack.from=g.pos
 pack.next=.6
 pack.back=0.
 pack.lost=0.
 pack.dull=0.
 # Start each one from the side it is already on, so they don't cross
 pack.turn=0.
 for c in mates:
  c.state="circle"
  c.rest=rng.randf()*.6
 share(pack,mates)
# Spread whoever is left evenly round you, in the order they already stand
func share(pack,mates):
 if mates.is_empty(): return
 var from=func(c): return atan2(c.position.z-g.pos.z,c.position.x-g.pos.x)
 mates.sort_custom(func(a,b): return from.call(a)<from.call(b))
 for i in mates.size(): mates[i].slot=i
 pack.turn=from.call(mates[0])
func scatter(pack,mates):
 pack.state="flee"
 pack.t=10.
 for c in mates:
  if c.state=="stagger": continue
  c.state="flee"
func disband(pack):
 for c in mob(pack): c.state="gone"
 drop(pack)
func drop(pack): packs=packs.filter(func(p): return not is_same(p,pack))

func scamper(c,dt):
 var pack=c.lot
 if pack==null:
  c.state="gone"
  return
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 var way=h.flat(to)
 match c.state:
  "roam":
   var home=pack.at+Vector3(1.4+.9*(c.slot%3),0,0).rotated(Vector3.UP,c.slot*TAU/PACK)
   var off=home-c.position
   off.y=0.
   if off.length()>7.: trot(c,h.flat(off),5.4 if pack.keen else 3.2 if off.length()>12. else 2.2,dt)
   elif c.t<=0.:
    # A few steps, then nose down in the litter
    c.t=rng.randf_range(1.5,4.)
    c.goal=h.flat(off+Vector3(rng.randf_range(-4.,4.),0,rng.randf_range(-4.,4.))) if rng.randf()<.55 else Vector3.ZERO
   elif c.goal!=Vector3.ZERO: trot(c,c.goal,1.3,dt)
  "alert": h.turn(c,way,dt,6.)
  "circle": circle(c,way,d,dt)
  "flare":
   h.turn(c,way,dt,12.)
   # Rush it and it goes early, before you are in reach
   if d<4.3: c.t=minf(c.t,HASTY)
   if c.t>0.: return
   if not within(c) or not lane(c):
    land(c,.4)
    return
   c.state="leap"
   c.t=LEAP
   c.calls.call_out("leap")
   # It jumps at where you are walking to. A sprint, a dodge or a change of mind still beats it.
   var ahead=to+drifting.limit_length(4.5)*LEAP*.75
   c.goal=h.flat(ahead)
   c.left=clampf(ahead.length()+.8,2.4,7.)/LEAP
   c.struck=false
  "leap":
   h.go(c,c.goal,c.left,dt)
   if not c.struck and d<1.05 and absf(g.pos.y-c.position.y)<1.4 and h.can_reach(c,g.pos): nip(c)
   if c.state=="leap" and c.t<=0.: land(c,.55)
  "recover":
   h.turn(c,way,dt,5.)
   if c.t<=0.: c.state="circle" if pack.state=="hunt" else "flee"
  "stagger":
   if c.t<=0.: c.state="circle" if pack.state=="hunt" else "flee"
  "flee":
   trot(c,h.flat(-to),8.,dt)
   if d>42. or (pack.t<=0. and d>24.) or pack.t<-10.: c.state="gone"
func nip(c):
 var pack=c.lot
 c.struck=true
 var today=int(g.elapsed/h.Clock.DAY)
 c.calls.call_out("bite")
 var met=g.combat.take(NIP,c.position)
 if int(g.elapsed/h.Clock.DAY)!=today or not c.lot in packs: return # you went down, and the day was cleared
 match met:
  "hit":
   # Off you and away before you can swing
   c.push=-c.goal*11.
   land(c,.35)
  "blocked","parried":
   c.push=-c.goal*6.
   c.state="stagger"
   c.t=FLAT
   if met=="parried":
    c.t+=g.combat.dazzle()
    pack.back=SPOOKED
func land(c,secs):
 c.state="recover"
 c.t=secs
 c.rest=secs+rng.randf_range(.7,1.6)
func trot(c,want,speed,dt):
 var way=h.steer(c,want,2.)
 h.turn(c,way,dt,8.)
 h.go(c,way,speed,dt)
# Its own place on the ring. It walks the way it faces, head turned to watch you, and stops to face you.
func circle(c,way,d,dt):
 var pack=c.lot
 var n=maxi(1,mob(pack).size())
 var angle=pack.turn+c.slot*TAU/n
 var wide=RING+.5*(c.slot%3)+(4. if pack.back>0. else 0.)
 var at=null
 # A trunk in its place: a little further round, or further out
 for shift in [0.,.35,-.35,.7,-.7,1.05,-1.05]:
  var p=g.pos+Vector3(wide,0,0).rotated(Vector3.UP,-(angle+shift))
  if h.clear_at(p,.45):
   at=p
   break
 var off=(at if at!=null else g.pos+way*-wide)-c.position
 off.y=0.
 var far=off.length()
 if far<.5 and d>CLEAR_OF:
  h.turn(c,way,dt,7.)
  return
 var going=h.flat(off)
 var speed=clampf(far*2.2,1.4,SPEED)
 # Round you, never through you. Which way round is whichever is shorter to its place.
 if going.dot(way)>.2 and far>d*.7 and d<wide+1.5:
  var side=signf(way.cross(going).y)
  going=h.flat(way.rotated(Vector3.UP,1.4*(side if side!=0. else c.side)))
  speed=maxf(speed,4.)
 # Step toward one and it skips back. The time to hit it is after it jumps.
 if d<CLEAR_OF:
  going=h.flat(going*.45-way*(1.+CLEAR_OF-d))
  speed=maxf(speed,BACKS_OFF)
 elif d<wide-.35: speed=maxf(speed,3.)
 trot(c,going,speed,dt)

# ---- hits and deaths ----

func struck(c):
 if c.kind=="ambermaw": return maw.struck(c)
 if c.kind=="hushcap": return hush.struck(c)
 if c.kind=="drape": return drape.struck(c)
 if c.kind=="lanternback":
  if c.state in ["idle","eat","roost"]: bolt(c)
  return
 var pack=c.lot
 if pack==null: return
 if c.state in ["flare","leap"]: land(c,.6)
 # Stones out of nowhere: they know where you are now
 if pack.state in ["roam","alert"]: hunt(pack,mob(pack))
 pack.from=g.pos
func died(c):
 if c.kind=="ambermaw": return maw.died(c)
 if c.kind=="hushcap": return hush.died(c)
 if c.kind=="drape": return drape.died(c)
 if c.kind=="lanternback":
  c.beast.display=0.
  clear_out(c,HERD_AGAIN)
  g.say("Lanternback down. Hold E to take its leather.",4.,"SUIT   /   MOTION")
  g.save_game()
  return
 puff(c.position)
 var pack=c.lot
 if pack==null: return
 pack.slain+=1
 var mates=mob(pack)
 if pack.slain==BROKEN: clear_out(c,PACK_AGAIN)
 if mates.is_empty():
  drop(pack)
  return
 if pack.slain>=BROKEN and pack.state!="flee":
  scatter(pack,mates)
  if not say("broken","The rest have reconsidered. It is the smartest thing I have seen anything do here."): g.say("The pack has broken.",3.,"SUIT   /   MOTION")
 elif pack.state=="hunt":
  share(pack,mates)
  pack.next=maxf(pack.next,SHAKEN)
 if pack.state!="flee": say("puff","It was carrying a lungful of spores. It is your lungful now. Fight the next one somewhere else.")

# ---- the gold clouds ----

func puff(at):
 var node=preload("res://capwood_puff.gd").new()
 g.creatures.add_child(node)
 node.position=at+Vector3.UP*.7
 node.setup(PUFF,PUFF_TIME,rng.randi())
 puffs.append({"at":at,"t":PUFF_TIME,"node":node})
func drift(dt):
 var deep=false
 for p in puffs:
  p.t-=dt
  p.node.show_age(1.-p.t/PUFF_TIME)
  var off=g.pos-p.at
  if Vector2(off.x,off.z).length()<PUFF and absf(off.y)<2.: deep=true
  if p.t<=0.: p.node.queue_free()
 puffs=puffs.filter(func(p): return p.t>0.)
 # Two clouds are no worse than one, and a sealed roof keeps them out
 if deep and not g.shelter.sheltered:
  var cap=g.world.wilds.cap
  cap.exposure=minf(1.,cap.exposure+dt*DOSE)
  cap.concentration=maxf(cap.concentration,.85)

# ---- what you take from them ----

func prompt(c):
 if c.kind=="ambermaw": return maw.prompt(c)
 if c.kind=="hushcap": return hush.prompt(c)
 if c.kind=="drape": return drape.prompt(c)
 if c.cuts==1: return "HOLD E    Butcher the "+c.kind.capitalize()
 return "HOLD E    Take the spore leather" if c.kind=="lanternback" else "HOLD E    Cut out the hardcap"
func reward(c):
 if c.kind=="ambermaw": return maw.reward(c)
 if c.kind=="hushcap": return hush.reward(c)
 if c.kind=="drape": return drape.reward(c)
 if c.kind=="lanternback":
  if c.cuts==1:
   var n=1 if c.ragged else 2
   g.inventory.give("spore_leather",n)
   g.say("Spore leather +%d"%n+("    /    Torn up by sling stones" if c.ragged else ""),3.,"SUIT   /   PACK")
   return
 elif c.cuts==1:
  g.inventory.give("hardcap",1)
  # Every second one has enough on it to be worth the knife
  if not c.plump:
   c.cuts=2
   c.life=60.
   h.dress(c)
  g.say("Hardcap +1",3.,"SUIT   /   PACK")
  return
 c.life=60.
 var meat=3 if c.kind=="lanternback" else 1
 g.food.pantry.haunch+=meat
 g.say("Haunch +%d"%meat,3.,"SUIT   /   PACK")

# ---- the look of them ----

func draw(c):
 c.calls=h.AnimalVoice.new(c.kind)
 c.add_child(c.calls)
 c.beast=Body.make(c.kind)
 c.rig.add_child(c.beast)
 c.beast.setup(c.kind)
 c.head=g.world.group(c.rig,c.beast.at("head"))
 if c.beast.index.has("tail1"): c.set_meta("tail",g.world.group(c.rig,c.beast.at("tail1")))
# Where its head should point to watch you, as a turn from straight ahead
func watching(c,most):
 var to=h.flat(g.pos-c.position)
 return clampf(c.dir.signed_angle_to(to,Vector3.UP),-most,most) if to!=Vector3.ZERO else 0.
func animate(c,dt):
 c.knock=maxf(0.,c.knock-dt*4.)
 if c.kind=="lanternback": pose_lanternback(c,dt)
 elif c.kind=="ambermaw": maw.pose(c,dt)
 elif c.kind=="hushcap": hush.pose(c,dt)
 elif c.kind=="drape": drape.pose(c,dt)
 else: pose_cinderling(c,dt)
func pose_lanternback(c,dt):
 var nose=0.
 var yaw=0.
 var open=.02
 var near=c.position.distance_to(g.pos)
 c.beast.display={"bolt":.5,"winded":0.,"kick":0.,"roost":0.}.get(c.state,1.)
 for i in 4: c.beast.paws[i]=Vector3.ZERO
 match c.state:
  "idle":
   if near<24.: yaw=watching(c,1.)
  "eat": open=.1+.1*sin(g.world.world_time*5.)
  "winded","kick":
   nose=.06*sin(g.world.world_time*7.)
   open=.18+.08*sin(g.world.world_time*7.)
   var i=3 if c.side>0. else 1
   if c.state=="kick":
    # One hind foot comes up and hangs there
    var u=1.-clampf(c.t/KICK_TELL,0.,1.)
    yaw=watching(c,1.2)
    c.beast.paws[i]=Vector3(0,.34*smoothstep(0.,.45,u),-.2*smoothstep(.1,.7,u))
   elif c.rest>0. and c.since<.34:
    var out=sin(PI*clampf(c.since/.34,0.,1.))
    c.beast.paws[i]=Vector3(0,.34+.3*out,-.2+1.05*out)*smoothstep(.34,.24,c.since)
 c.rig.position=Vector3(sin(c.knock*22.)*.08*c.knock,lerpf(c.rig.position.y,0.,minf(1.,dt*8.)),0.)
 c.rig.rotation=Vector3(0,0,sin(c.knock*15.)*.06*c.knock)
 c.head.rotation.x=lerpf(c.head.rotation.x,nose,minf(1.,dt*6.))
 c.head.rotation.y=lerpf(c.head.rotation.y,yaw,minf(1.,dt*4.))
 c.beast.follow(c,dt,open)
func pose_cinderling(c,dt):
 var clock=g.world.world_time+(c.get_instance_id()%97)*1.7
 var nose=0.
 var yaw=0.
 var open=0.
 var up=0.
 var tip=0.
 var roll=0.
 var quick=10.
 c.beast.display={"alert":1.,"flare":1.,"leap":1.,"circle":.3,"recover":.4,"stagger":.8}.get(c.state,0.)
 c.beast.air=move_toward(c.beast.air,1. if c.state=="leap" or c.state=="stagger" else 0.,dt*9.)
 if c.state=="leap": c.beast.pounce=1.-clampf(c.t/LEAP,0.,1.)
 match c.state:
  "roam":
   if c.pace<.1: nose=-.55+.2*maxf(0.,sin(clock*7.))
  "alert":
   yaw=watching(c,.6)
   nose=.12
   open=.35+.3*sin(clock*16.)
   up=.03*absf(sin(clock*8.))
  "circle":
   yaw=watching(c,1.25)
   open=.12
  "flare":
   # Sinks on its legs and shakes, then goes
   var u=1.-clampf(c.t/FLARE,0.,1.)
   up=-.1*smoothstep(0.,.6,u)
   tip=.16*smoothstep(0.,.7,u)
   roll=.05*sin(clock*60.)*u
   nose=.15
   open=.55
   quick=16.
  "leap":
   var u=1.-clampf(c.t/LEAP,0.,1.)
   up=2.6*u*(1.-u)
   tip=lerpf(.42,-.3,u)
   nose=.1
   open=1.
   quick=40.
  "recover":
   nose=-.2+.08*sin(clock*12.)
   open=.3
  "stagger":
   # Flat on its side, kicking, and up again just before it can bite
   roll=1.4*smoothstep(0.,.3,c.t)+.08*sin(clock*21.)
   up=.13*smoothstep(0.,.3,c.t)
   nose=.3*sin(clock*13.)
   open=.5+.4*sin(clock*17.)
 var k=minf(1.,dt*quick)
 var side=roll*c.side
 c.rig.rotation.z=lerpf(c.rig.rotation.z,side+sin(c.knock*15.)*.12*c.knock,k)
 c.rig.rotation.x=lerpf(c.rig.rotation.x,tip,k)
 c.rig.position.y=lerpf(c.rig.position.y,up,k)
 c.rig.position.x=.4*sin(c.rig.rotation.z)
 c.head.rotation.x=lerpf(c.head.rotation.x,nose,minf(1.,dt*12.))
 c.head.rotation.y=lerpf(c.head.rotation.y,yaw,minf(1.,dt*8.))
 c.beast.follow(c,dt,open)

# ---- saving ----

func serialize():
 var said=told.keys()
 said.sort()
 return {"cleared":cleared.duplicate(true),"told":said}
func deserialize(d):
 reset()
 herd_wait=0.
 pack_wait=0.
 maw.wait=0.
 hush.wait=0.
 drape.wait=0.
 told.clear()
 cleared.clear()
 if not d is Dictionary: return
 var places=d.get("cleared")
 for e in places if places is Array else []:
  if e is Array and e.size()==4 and e[0] in KINDS and g.records.numbers(e.slice(1)) and e[3]<g.elapsed+Maw.AGAIN+1. and cleared.size()<24: cleared.append(e.duplicate())
 var said=d.get("told")
 for id in said if said is Array else []:
  if id is String and id.length()<24: told[id]=true
