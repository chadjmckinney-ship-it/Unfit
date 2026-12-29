extends RefCounted
# The Ambermaw: a bull that eats bleeding trees and wears what they spill. It leaves you alone until you come close
# or take resin beside it. Then it charges in a straight line, and a tree will stop it when you can't.
# capwood_life.gd (life) runs this with the rest of the forest; h is creatures.gd, g is landing.gd.

const HP=340.
# It lets you by outside CLOSE, and it minds its resin from further away than that
const CLOSE=8.
const MINDS=15.
# It bellows first. Back off this far before it is done and it goes back to its tree.
const ROUSE=1.5
const BACKED=11.
# Whole resin stops this much of a hit. It breaks a third at a time, and this many hits break a third.
const STOPS=.9
const HITS=4
# Either of these kills you on an empty stomach with no armor (60 health). A meal gets you through one.
const CHARGE=62.
const SPEED=8.
const FAR=14.
# It can't pull up on the spot: this hard, so the last few metres are a skid
const BRAKES=12.
const SCRAPE=1.5
# It stops following you this long before it goes
const SET=.2
# How much of a charge gets through a block, and how fast it shoves you back: about 3 m
const LEAK=.25
const SHOVED=12.
const SWIPE=60.
const SWIPE_TELL=.6
const SWIPE_REACH=3.8
const STUNNED=3.5
# Closer than this it can't get up to speed
const CRAMPED=4.6
# Radians a second. You can walk round it faster than it turns.
const TURNS=1.7
const LOST=30.
const PATIENCE=25.
# A dead one leaves the resin to you this long. One you walked away from, not so long.
const AGAIN=600.
# How many graze the forest round you
const BULLS=2
# How it is built: half as wide as this at the shoulder, and its nose this far ahead of its middle
const GIRTH=1.
const NOSE=2.25
const TOUCH=NOSE-.15
const FIGHTING=["alert","stalk","room","scrape","charge","swipe","recover","back","stagger"]

# Looked up, not kept: the forest owns this, and two that hold each other are never let go when the world closes
var life:
 get: return h.life
var h
var g
var wait=0.
var rng
var skin=preload("res://solid_animal.gd").new()
# Broken resin, turf and bark in the air or lying where it fell
var flying=[]
var chips=[]
var stuff={}
# Where they fall is only for show, so it never changes what an animal decides
var loose=RandomNumberGenerator.new()

func setup(forest):
 h=forest.h
 g=forest.g
 rng=forest.rng

# The one that matters: whichever is on you, or else the nearest
func bull():
 var best=null
 for c in bulls():
  if c.state in FIGHTING: return c
  if best==null or c.position.distance_to(g.pos)<best.position.distance_to(g.pos): best=c
 return best
func bulls(): return h.all.filter(func(c): return c.kind=="ambermaw" and not c.pet and not c.state in ["dead","gone"])
func up(but=null): return bulls().any(func(c): return not is_same(c,but) and c.state in FIGHTING)
func reset():
 for f in flying: f.node.queue_free()
 flying.clear()

func tick(dt):
 wait-=dt
 fall(dt)
 if life.ready() and wait<=0.:
  wait=2.
  if bulls().size()<BULLS and arrive(): life.breath=.25
 # You can't walk through it, standing or lying
 for c in h.all:
  if c.kind!="ambermaw" or c.state=="gone" or c.cuts>=2: continue
  if c.position.distance_to(g.pos)>=6.: continue
  var was=g.pos
  skin.press(g,solid(c),c.position,c.dir,c.pace,dt)
  # Yours moves over when you lean on it
  if c.pet and g.pos.distance_to(was)>.004: c.shoved=.5

# Its body as capsules, measured off the model: [left or right, up, ahead] of each end, then how thick.
# Standing: shoulders, hips, head, root of the tail. Lying: trunk, head, the four legs it has folded out, tail.
const STANDING=[[0.,1.2,.5,0.,1.2,.05,.98],[0.,1.15,0.,0.,1.1,-.85,.84],[0.,1.25,1.1,0.,1.2,1.85,.47],[0.,1.2,-1.35,0.,1.,-1.6,.24]]
const LYING=[[0.,.4,.5,0.,.35,-.85,.8],[-.05,.35,1.05,-.14,.35,1.62,.42],[1.03,.35,1.32,.97,.3,.35,.38],[-1.05,.35,1.32,-1.05,.3,.35,.38],
 [.84,.35,-.25,.84,.3,-.72,.36],[-.86,.35,-.25,-.86,.3,-.72,.36],[-.06,.4,-1.2,-.05,.35,-1.55,.3]]
func solid(c):
 var dead=c.state=="dead"
 var side=c.dir.cross(Vector3.UP)*(c.side if dead else 1.)
 var at=c.position+(Vector3.ZERO if dead else Vector3.UP*c.rig.position.y)
 var out=[]
 for p in (LYING if dead else STANDING): out.append([at+side*p[0]+Vector3.UP*p[1]+c.dir*p[2],at+side*p[3]+Vector3.UP*p[4]+c.dir*p[5],p[6]])
 return out

# ---- turning up ----

# Somewhere resin has pooled that you can't see from where you stand
func arrive():
 var found=[]
 for tile in g.world.wilds.tiles.values():
  for item in tile.crops:
   if item.id!="resin" or item.taken: continue
   var off=item.pos-g.pos
   off.y=0.
   var d=off.length()
   if d>45. and d<115. and life.handy(off): found.append(item)
 for i in mini(6,found.size()):
  var item=found[rng.randi()%found.size()]
  var f=life.field(item.pos)
  if f.x<.6 or f.y>.5 or not life.vacant(item.pos,"ambermaw"): continue
  var spot=beside(item)
  if spot==null or g.builder.pieces.any(func(b): return Vector2(b.pos.x-spot.at.x,b.pos.z-spot.at.z).length()<12.): continue
  var c=life.spawn("ambermaw",spot.at)
  c.home=spot
  face(c,h.flat(item.pos-c.position))
  h.pets.again(c)
  c.state="eat"
  c.t=rng.randf_range(12.,28.)
  return true
 return false
# Room to stand with its head over the resin
func beside(item):
 var from=rng.randf()*TAU
 for i in 10:
  var p=item.pos+Vector3(2.35,0,0).rotated(Vector3.UP,from+i*TAU/10.)
  if h.clear_at(p,1.35) and life.allowed(p,"ambermaw") and absf(g.world.height(p.x,p.z)-item.pos.y)<.7:
   return {"at":g.world.ground(p.x,p.z),"look":item.pos,"of":item}
 return null

# ---- what it does ----

func run(c,dt):
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 var way=h.flat(to)
 if d>life.FAR_OFF or (c.state in ["eat","roam"] and life.left_behind(c.position)):
  c.state="gone"
  return
 if c.state in FIGHTING and not c.state in ["charge","stagger"] and life.haven():
  settle(c)
  return
 match c.state:
  "eat","roam":
   if d<CLOSE and not friendly(c) and not life.brawl(c) and absf(g.pos.y-c.position.y)<3. and h.can_reach(c,g.pos) and not life.haven():
    rouse(c,false)
    return
   if d<26. and g.aim.dot(way)<-.8 and h.ray(c.position+Vector3.UP*1.6,g.pos+Vector3.UP*1.5,3).is_empty():
    life.say("ambermaw","It eats bleeding trees and wears what they spill. It has no opinion of you. I would keep it that way.")
   graze(c,dt)
  "alert":
   swing(c,way,dt)
   if not c.sure and d>BACKED: settle(c)
   elif c.t<=0.: hunt(c)
  "stalk": stalk(c,way,d,dt)
  "room":
   # Off to where it can take a run at you
   var off=c.anchor-c.position
   off.y=0.
   if c.t<=0. or off.length()<1.: c.state="stalk"
   else: amble(c,h.flat(off),4.8,dt,c.anchor)
  "scrape":
   if c.t>SET: swing(c,way,dt)
   if c.t<=0.:
    c.state="charge"
    c.goal=c.dir
    c.left=FAR
    c.since=0.
    c.struck=false
  "charge": charge(c,to,dt)
  "swipe":
   if c.t>SET: swing(c,way,dt,.6)
   if c.t<=0.: swipe(c,way,d)
  "recover":
   coast(c,dt)
   if c.t<=0.: c.state="stalk"
  "stagger":
   # Stumbling back off the trunk
   if c.push!=Vector3.ZERO: c.pace=c.push.length()
   if c.t<=0.:
    c.state="back"
    c.t=1.1
  "back":
   # Out from under the tree before it turns round
   h.shift(c,-c.dir*1.5*dt)
   c.pace=1.5
   if c.t<=0.: c.state="stalk"
 make_way(c)

func rouse(c,robbed):
 c.state="alert"
 c.t=ROUSE
 c.sure=robbed
 c.since=0.
 body(c).roared=false
 if not g.combat.taught:
  g.combat.taught=true
  g.say("It is telling you to leave. If you stay, it will charge. Hold right mouse to block. With it held, Space dodges the way you’re moving.",7.)
 elif robbed: g.say("Ambermaw, "+h.bearing(c.position)+". That was its resin.",3.5,"SUIT   /   MOTION")
 else: g.say("Ambermaw, "+h.bearing(c.position)+". Back away and it will let this go.",3.5,"SUIT   /   MOTION")
func hunt(c):
 c.state="stalk"
 c.sure=false
 c.bored=0.
 c.rest=0.
# Back to its tree
func settle(c):
 c.state="roam"
 c.home=null
 c.since=0.
 c.t=3.
# You fed it today, or you have one of its own along
func friendly(c): return c.fed or h.pets.kin("ambermaw")
# You picked resin at this spot
func robbed(at):
 for c in bulls():
  if not friendly(c) and c.state in ["eat","roam"] and c.position.distance_to(at)<MINDS and not life.haven(): return rouse(c,true)

func graze(c,dt):
 # Eating mends what you broke
 if c.state=="eat": c.wind=minf(100.,c.wind+dt*1.5)
 if c.home==null or (c.home.of!=null and c.home.of.taken) or (c.state=="eat" and c.t<=0.) or (c.state=="roam" and c.since>45.):
  c.home=next_meal(c)
  c.state="roam"
  c.since=0.
 var off=c.home.at-c.position
 off.y=0.
 if off.length()>.7 and c.state=="roam": amble(c,h.flat(off),c.home.get("pace",1.5) if off.length()>2. else .9,dt,c.home.at)
 else:
  if c.state=="roam":
   c.state="eat"
   c.t=rng.randf_range(16.,34.) if c.home.of!=null else rng.randf_range(4.,9.)
  swing(c,h.flat(c.home.look-c.position),dt,.7)
func next_meal(c):
 var best=null
 var most=-INF
 for tile in g.world.wilds.tiles.values():
  for item in tile.crops:
   if item.id!="resin" or item.taken or (c.home!=null and c.home.of==item): continue
   var far=item.pos.distance_to(c.position)
   if far>45. or far<4.: continue
   var worth=rng.randf()*20.-far*.4
   if worth>most:
    most=worth
    best=item
 var spot=beside(best) if best!=null else null
 if spot!=null: return spot
 for i in 10:
  var p=c.position+Vector3(rng.randf_range(5.,14.),0,0).rotated(Vector3.UP,rng.randf()*TAU)
  if h.clear_at(p,1.35) and life.allowed(p,"ambermaw"): return {"at":g.world.ground(p.x,p.z),"look":p+c.dir*4.,"of":null}
 return {"at":c.position,"look":c.position+c.dir*4.,"of":null}

# ---- the fight ----

func stalk(c,way,d,dt):
 c.bored+=dt
 if d>LOST or c.bored>PATIENCE:
  settle(c)
  return
 var ahead=c.dir.dot(way)
 if d<SWIPE_REACH and ahead>.5 and c.rest<=0.:
  c.state="swipe"
  c.t=SWIPE_TELL
  c.side=1. if c.dir.cross(Vector3.UP).dot(way)>0. else -1.
  c.calls.call_out("huff")
 # Too near to charge: it goes and makes itself some room, once, and then it goes from where it stands
 elif d<CRAMPED and not c.sure:
  c.sure=true
  c.state="room"
  c.t=2.4
  c.anchor=run_up(c,way)
 elif d<FAR-2.5 and lane(c.position,g.pos) and h.can_reach(c,g.pos):
  swing(c,way,dt)
  if ahead>.9 and d>2.9:
   c.state="scrape"
   c.t=SCRAPE
   c.bored=0.
   c.sure=false
   life.say("scrape","It is scraping the ground. It weighs four tonnes and it does not steer. Stand in front of a tree. Then stop standing there.",8.)
 # Round to you if there is a way. If you are somewhere it does not fit, it circles instead of standing there to be hit
 else: amble(c,way.rotated(Vector3.UP,1.2*c.side),3.6,dt,g.pos if d>5. or h.arrives(c,g.pos) else null)
# Seven to ten metres off, on the side it is already on, with a clear run at you
func run_up(c,way):
 var best=null
 var least=INF
 for i in 18:
  var p=g.pos-way.rotated(Vector3.UP,rng.randf_range(-1.4,1.4))*rng.randf_range(7.,10.)
  if not h.clear_at(p,1.4) or not life.allowed(p,"ambermaw") or not lane(p,g.pos): continue
  var far=p.distance_to(c.position)
  if far<least:
   least=far
   best=p
 return best if best!=null else c.position-way*6.
# No trunk between two points, for something this wide
func lane(from,to):
 if h.barred(from,to): return false
 var step=to-from
 step.y=0.
 var far=step.length()
 step=h.flat(step)
 for i in range(1,int((far-1.)/.8)+1):
  if not h.clear_at(from+step*i*.8,.9): return false
 return true

func charge(c,to,dt):
 var fast=lerpf(3.,SPEED,clampf(c.since/.3,0.,1.))
 var step=c.goal*fast*dt
 c.left-=fast*dt
 var tree=meets(c,step)
 if tree!=null:
  # The last few centimetres, so it ends with its nose on the bark
  c.position+=c.goal*clampf(wood(c.position,c.goal)-TOUCH,0.,step.length())
  ram(c,tree)
  return
 if stopped(c,step):
  # Your wall, or a bank it can't climb. That hurts too, but nothing like a tree
  c.calls.call_out("ram")
  chip(c)
  rest(c,1.7)
  jolt(c,.6)
  return
 c.position+=step
 c.pace=fast
 c.stride+=fast*dt
 if not c.struck and caught(c,to):
  c.struck=true
  var today=int(g.elapsed/h.Clock.DAY)
  c.calls.call_out("butt")
  var met=g.combat.take(CHARGE,c.position,true,g.combat.GUARD_LEAK if g.combat.guard_active() else LEAK)
  if int(g.elapsed/h.Clock.DAY)!=today: return # you went down, and the day was cleared
  match met:
   "hit":
    var side=c.goal.cross(Vector3.UP)
    g.combat.shove=h.flat(c.goal+side*(.8 if side.dot(to)>=0. else -.8))*14.
    rest(c,1.7,SPEED*.7)
   "blocked":
    g.combat.shove=c.goal*SHOVED
    rest(c,1.5,SPEED*.5)
   "dodged": c.struck=false
  if met!="dodged": return
 if c.left<=SPEED*SPEED/(2.*BRAKES): rest(c,1.7,SPEED)
# Four tonnes takes some stopping
func coast(c,dt):
 if c.slide<=0.: return
 var step=c.goal*c.slide*dt
 if meets(c,step)!=null or stopped(c,step):
  c.slide=0.
  return
 c.position+=step
 c.pace=c.slide
 c.slide=maxf(0.,c.slide-BRAKES*dt)
func rest(c,secs,carried=0.):
 c.slide=carried
 c.state="recover"
 c.t=secs
 c.since=0.
 c.rest=.4
# You are in front of it, not beside it
func caught(c,to):
 var along=to.dot(c.goal)
 return along>0. and along<NOSE+.5 and absf(to.dot(c.goal.cross(Vector3.UP)))<(.85 if along>1.5 else 1.) and absf(g.pos.y-c.position.y)<1.7 and h.can_reach(c,g.pos)
# The trunk its head or shoulders are about to hit
func meets(c,step):
 var p=c.position+step
 for b in near_trunks(p):
  var at=Vector2(b.x-p.x,b.z-p.z)
  var d=Vector2(c.goal.x,c.goal.z)
  var along=at.dot(d)
  if along<=0.: continue
  var across=absf(at.cross(d))
  # Brushing past with a shoulder doesn't count. The head or half the chest does.
  if across>b.y+.6: continue
  # The roots flare out well past the round footprint, so its head feels for the wood itself
  if wood(p,c.goal)<TOUCH: return b
  # The trunk narrows from its foot, and its head is down
  if at.distance_to(d*clampf(along,0.,NOSE-.4))<b.y+.08 or at.distance_to(d*minf(along,.8))<b.y+.6: return b
 return null
# How far ahead there is bark at the height of a lowered head
func wood(p,d):
 var side=d.cross(Vector3.UP)
 var least=INF
 for off in [-.3,0.,.3]:
  for up in [.7,1.1]:
   var a=p+side*off+Vector3.UP*up
   var hit=h.ray(a,a+d*(NOSE+.5),1)
   if not hit.is_empty() and hit.collider is StaticBody3D and absf(hit.normal.y)<.7: least=minf(least,a.distance_to(h.to_local(hit.position)))
 return least
func near_trunks(p):
 if maxf(absf(p.x),absf(p.z))>445.: return h.trunks_near(p)
 return h.blocks_near(p).map(func(i): return g.world.blockers[i]).filter(func(b): return b.y>.45)
func stopped(c,step):
 var p=c.position+step
 var front=p+c.goal*NOSE
 if g.world.margin(Vector2(front.x,front.z))<1. or h.floor_at(p+c.goal*1.6)-c.position.y>1.4 or h.barred(c.position,front): return true
 var side=c.goal.cross(Vector3.UP)
 for off in [-.7,0.,.7]:
  if not h.ray(c.position+side*off+Vector3.UP*.95,front+side*off*.6+Vector3.UP*.95,2).is_empty(): return true
 return false
func ram(c,tree):
 c.state="stagger"
 c.t=STUNNED
 c.since=0.
 c.slot+=1
 c.slide=0.
 # Everything stops for an instant, then it comes back off the bark
 c.hold=.07
 c.push=-c.goal*4.6
 jolt(c,1.)
 c.calls.call_out("ram")
 var at=c.position+c.goal*(NOSE-.1)+Vector3.UP*1.2
 fling(at,"bark",10,.17,-c.goal*2.2+Vector3.UP*1.8,2.4)
 if c.wind>0.: shatter(c,100.)
 # You feel that through the ground
 var near=clampf(1.-c.position.distance_to(g.pos)/16.,0.,1.)
 g.combat.kick+=Vector3(-.05,0,.035)*near
 if not life.say("ram","The tree won. It usually does. The resin is off and it can’t see straight. Now.",6.): g.say("Ambermaw is stunned. Now.",2.5,"SUIT   /   MOTION")
func swipe(c,way,d):
 rest(c,1.1)
 c.rest=2.6
 h.sound("whiff",c.position)
 if d>SWIPE_REACH or c.dir.dot(way)<.3 or absf(g.pos.y-c.position.y)>1.6 or not h.can_reach(c,g.pos): return
 c.calls.call_out("butt")
 var across=c.dir.cross(Vector3.UP)*c.side
 match g.combat.take(SWIPE,c.position):
  "hit": g.combat.shove=h.flat(way+across)*9.
  "blocked": g.combat.shove=h.flat(way+across*.5)*4.
  # Turned aside, it has to find its feet
  "parried": c.t=2.2

# ---- resin ----

# What gets through it
func soak(c,amount,by):
 if c.wind<=0.: return amount
 amount*=1.-STOPS*c.wind*.01
 c.calls.call_out("tap")
 # A maul is worth two of anything else
 if by!="":
  chip(c,2 if by=="maul" else 1)
  if c.wind>0.: life.say("resin","You are scratching the resin. It has noticed, in the way one notices weather. Something heavier has to break that. A tree, say.",8.)
 return amount
func chip(c,n=1):
 c.noise+=n
 if c.noise<HITS: return
 c.noise-=HITS
 if c.wind>0.: shatter(c,34.)
func shatter(c,much):
 c.wind=maxf(0.,c.wind-much)
 c.calls.call_out("shatter")
 var whole=much>50.
 for i in (6 if whole else 2):
  var at=c.position+c.dir*loose.randf_range(-1.,1.6)+c.dir.cross(Vector3.UP)*loose.randf_range(-.8,.8)+Vector3.UP*loose.randf_range(1.5,2.1)
  fling(at,"resin",7 if whole else 5,.24 if whole else .15,Vector3.UP*2.4,3.4 if whole else 2.4)

# Flat splinters with a few uneven corners, made once
func fling(at,kind,count,size,way,wild):
 if chips.is_empty(): make_chips()
 for i in count:
  var node=MeshInstance3D.new()
  node.mesh=chips[loose.randi()%chips.size()]
  node.material_override=stuff[kind]
  h.add_child(node)
  node.position=at+Vector3(loose.randf_range(-.3,.3),loose.randf_range(0.,.2),loose.randf_range(-.3,.3))
  node.scale=Vector3.ONE*size*loose.randf_range(.45,1.2)
  node.rotation=Vector3(loose.randf(),loose.randf(),loose.randf())*TAU
  flying.append({"node":node,"vel":way+Vector3(loose.randf_range(-1.,1.),loose.randf_range(-.4,1.),loose.randf_range(-1.,1.))*wild,
   "spin":Vector3(loose.randf_range(-1.,1.),loose.randf_range(-1.,1.),loose.randf_range(-1.,1.))*11.,"life":loose.randf_range(4.,7.) if kind=="resin" else loose.randf_range(1.6,2.6),"size":node.scale.x})
func fall(dt):
 if flying.is_empty(): return
 for f in flying:
  f.life-=dt
  var node=f.node
  if f.vel!=Vector3.ZERO:
   f.vel.y-=11.*dt
   node.position+=f.vel*dt
   node.rotation+=f.spin*dt
   var low=g.world.height(node.position.x,node.position.z)+.03
   if node.position.y<low and f.vel.y<0.:
    # Lies flat where it lands
    node.position.y=low
    node.rotation=Vector3(loose.randf_range(-.25,.25),node.rotation.y,loose.randf_range(-.25,.25))
    f.vel=Vector3.ZERO
  if f.life<.5: node.scale=Vector3.ONE*f.size*maxf(.01,f.life*2.)
  if f.life<=0.: node.queue_free()
 flying=flying.filter(func(f): return f.life>0.)
func make_chips():
 for n in 4:
  var r=RandomNumberGenerator.new()
  r.seed=31+n
  var rim=[]
  var corners=4+n%3
  for i in corners: rim.append(Vector3(r.randf_range(.45,1.),0,0).rotated(Vector3.UP,(i+r.randf_range(-.3,.3))*TAU/corners))
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.set_smooth_group(-1)
  var top=Vector3(r.randf_range(-.2,.2),.2,r.randf_range(-.2,.2))
  var under=Vector3(0,-.1,0)
  for i in corners:
   var a=rim[i]
   var c=rim[(i+1)%corners]
   # Clear and bright at the thin edge, dark where it is thick
   for v in [a,top,c,c,under,a]:
    st.set_color(Color("6e2408") if v==top or v==under else Color("f0a03a"))
    st.add_vertex(v)
  st.generate_normals()
  chips.append(st.commit())
 for look in [["resin","ffffff",.12,.22],["turf","4a352c",.95,0.],["bark","453750",.9,0.]]:
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(look[1])
  mat.roughness=look[2]
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  if look[3]>0.:
   mat.emission_enabled=true
   mat.vertex_color_use_as_albedo=true
   mat.vertex_color_is_srgb=true
   mat.emission=Color("d9560c")
   mat.emission_energy_multiplier=look[3]
   mat.rim_enabled=true
   mat.rim=.6
   mat.rim_tint=.8
  stuff[look[0]]=mat

func struck(c):
 c.fed=false
 if life.haven():
  # No free shots from the safety of home: it takes its resin somewhere else
  settle(c)
  var off=h.flat(c.position-g.pos)*34.
  for i in 9:
   var p=c.position+off.rotated(Vector3.UP,(i+1)/2*.35*(1. if i%2 else -1.))
   if h.clear_at(p,1.35) and life.allowed(p,"ambermaw"):
    c.home={"at":g.world.ground(p.x,p.z),"look":p+off,"of":null,"pace":4.6}
    break
  return
 if not c.state in ["eat","roam","alert"]: return
 # It knows now
 rouse(c,true)
 c.t=.6
func died(c):
 life.clear_out(c,AGAIN)
 c.beast.damage=1.
 g.say("Ambermaw down. Hold E to break off the resin.",4.,"SUIT   /   MOTION")
 g.save_game()

func prompt(c): return "HOLD E    "+("Break off the resin" if c.cuts==0 else "Skin and butcher the Ambermaw")
func reward(c):
 if c.cuts==1:
  g.inventory.give("resin",4)
  g.say("Amber resin +4",3.,"SUIT   /   PACK")
  return
 c.life=60.
 var hide=2 if c.ragged else 3
 g.bag[5]+=hide
 g.food.pantry.haunch+=3
 g.say("Hide +%d    /    Haunch +3"%hide+("    /    Torn up by stones" if c.ragged else ""),3.,"SUIT   /   PACK")

# ---- moving that much animal ----

func face(c,d):
 if d==Vector3.ZERO: return
 c.dir=d
 c.rotation.y=atan2(-d.x,-d.z)
# It comes round at its own pace, however fast you go
func swing(c,want,dt,share=1.):
 if want==Vector3.ZERO: return
 var most=TURNS*share*dt
 face(c,h.flat(c.dir.rotated(Vector3.UP,clampf(c.dir.signed_angle_to(want,Vector3.UP),-most,most))))
func amble(c,want,speed,dt,place=null):
 var way=h.track(c,place,dt) if place!=null else h.steer(c,want,3.4)
 swing(c,way,dt,1.35)
 # It walks where it points, slower while it is still coming round
 h.go(c,c.dir,speed*clampf(c.dir.dot(way),.12,1.),dt)
# Keep its head out of the trees when it turns
func make_way(c):
 if c.state in ["charge","stagger","gone"]: return
 var head=c.position+c.dir*(NOSE-.45)
 for b in near_trunks(head):
  var gap=Vector2(head.x-b.x,head.z-b.z)
  var room=b.y+.5
  if gap.length()>=room or gap.length()<.01: continue
  gap=gap.normalized()*(room-gap.length())*.35
  h.shift(c,Vector3(gap.x,0,gap.y))

# ---- the look of it ----

# Four tonnes over four planted feet. Where the body wants to be is one thing; it rides there on springs, so it leans
# into what it does, carries on past, and comes back. at is right, up and back; tilt is nose up, turn and left side down.
class Weight:
 var at=Vector3.ZERO
 var v=Vector3.ZERO
 var tilt=Vector3.ZERO
 var w=Vector3.ZERO
 var nod=Vector3.ZERO
 var n=Vector3.ZERO
 var knock=0.
 var beat=0
 var roared=false
 var dragging=false
 # Seconds since it died, and whether its front and its back are down
 var gone=0.
 var down=0
 func ride(to,lean,look,stiff,quick,dt):
  var steps=maxi(1,ceili(dt*100.))
  var u=dt/steps
  for i in steps:
   v+=((to-at)*stiff*stiff-v*1.15*stiff)*u
   at+=v*u
   w+=((lean-tilt)*stiff*stiff-w*1.15*stiff)*u
   tilt+=w*u
   n+=((look-nod)*quick*quick-n*1.3*quick)*u
   nod+=n*u
func body(c):
 if not c.has_meta("weight"): c.set_meta("weight",Weight.new())
 return c.get_meta("weight")
# Running into something: the front stops and the rest of it doesn't
func jolt(c,much):
 var b=body(c)
 b.v+=Vector3(0,1.1,-2.6)*much
 b.w+=Vector3(-3.1,0,.5*c.side)*much
 b.n+=Vector3(7.,2.5*c.side,1.5*c.side)*much
func foot(c,x,z): return c.position+c.dir.cross(Vector3.UP)*x+c.dir*z+Vector3.UP*.15

func pose(c,dt):
 var clock=g.world.world_time
 var b=body(c)
 var nose=0.
 var yaw=0.
 var cock=0.
 var to=Vector3.ZERO
 var lean=Vector3.ZERO
 var open=.02
 var stiff=8.
 var quick=9.
 # On yours it comes back slowly enough to watch
 c.beast.damage=lerpf(c.beast.damage,1.-c.wind*.01,minf(1.,dt*(1.5 if c.pet else 14.)))
 var paws=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
 match c.state:
  "eat":
   # Chews, and every few seconds takes hold and pulls
   var u=fposmod(clock+c.position.x,3.4)
   var tug=sin(PI*clampf((u-2.5)/.9,0.,1.))
   nose=-.5+.06*sin(clock*2.1)+.3*tug
   cock=.16*tug*sin(clock*9.)
   to=Vector3(.03*sin(clock*.7),-.05,-.1+.24*tug)
   lean=Vector3(.05*tug,0,.02*sin(clock*.7))
   open=.22+.2*sin(clock*4.2) if tug<.1 else .1
  "roam":
   nose=-.12+.05*sin(clock*.9)
   yaw=.16*sin(clock*.53)
   if c.pet and c.pace<.1 and c.position.distance_to(g.pos)<6.: yaw=life.watching(c,.7)
  "sleep":
   # Down on its belly with its chin on the ground, breathing like a tide
   to=Vector3(0,-.62+.018*sin(clock*1.1),0)
   lean=Vector3(.012*sin(clock*1.1),0,0)
   nose=-.36
   cock=.1*c.side
   stiff=4.
   quick=4.
  "alert":
   # It sits back and fills its lungs, then throws the whole front of itself at you
   var draw=smoothstep(0.,.32,c.since)*(1.-smoothstep(.42,.58,c.since))
   var roar=smoothstep(.42,.58,c.since)*(1.-smoothstep(1.2,1.5,c.since))
   if c.since>.4 and not b.roared:
    b.roared=true
    c.calls.call_out("bellow")
   nose=.12+.3*draw+.06*roar
   yaw=life.watching(c,.7)+.13*roar*sin(c.since*21.)
   cock=.1*roar*sin(c.since*21.+1.)
   to=Vector3(0,.05*draw-.1*roar,.26*draw-.34*roar)
   lean=Vector3(.13*draw-.05*roar,0,0)
   open=.25*draw+1.1*roar
   quick=16.
   stiff=11.
  "stalk","room","back":
   yaw=life.watching(c,.6) if c.state!="room" else 0.
   nose=-.16
   to.y=-.05
  "scrape":
   # Head down, and one forefoot rakes the litter back. The other three do the work.
   var u=fposmod(c.t/.5,1.)
   var i=0 if c.side>0. else 2
   var out=-1. if i==0 else 1.
   nose=-.42+.1*sin(TAU*u)
   quick=12.
   stiff=13.
   if c.t>SET:
    # 1 to 0 as time runs: reach forward in the air, then drag
    var drag=u<.55
    var along=lerpf(.46,-.42,u/.55) if drag else lerpf(-.42,.46,(u-.55)/.45)
    paws[i]=Vector3(0,0. if drag else .5*sin(PI*(u-.55)/.45),along)
    to=Vector3(-.1*out,-.07,-.12+.2*u/.55 if drag else .08-.2*(u-.55)/.45)
    lean=Vector3(.06-.13*(u/.55) if drag else -.07+.13*(u-.55)/.45,.05*out,(.02 if drag else .075)*out)
    if drag and not b.dragging:
     c.calls.call_out("scrape")
     fling(foot(c,.62*out,.4)+Vector3.UP*.05,"turf",9,.16,-c.dir*3.2+Vector3.UP*2.2,1.5)
    b.dragging=drag
   else:
    # Coiled over its haunches
    to=Vector3(0,-.14,.34)
    lean.x=.1
    nose=-.5
    stiff=18.
  "charge":
   nose=-.5
   to=Vector3(0,-.03,-.2)
   lean.x=-.05
   quick=14.
   # The ground comes up behind it, and through your boots
   var half=int(floorf(c.beast.phase*2.))
   if half!=b.beat:
    b.beat=half
    fling(foot(c,.5*(1. if half else -1.),-.9 if half else .5),"turf",3,.12,-c.dir*2.4+Vector3.UP*2.,1.2)
    g.combat.kick.x-=.016*clampf(1.-c.position.distance_to(g.pos)/10.,0.,1.)
  "swipe":
   # The head goes out to one side and hangs there, and the weight goes with it
   var u=1.-clampf(c.t/SWIPE_TELL,0.,1.)
   var back=smoothstep(0.,.7,u)
   yaw=.75*c.side*back
   cock=.2*c.side*back
   nose=-.2+.1*back
   to=Vector3(-.2*c.side,-.08,.16)*back
   lean=Vector3(.03,.2*c.side,.07*c.side)*back
   quick=13.
   stiff=12.
  "recover":
   # Out of a swipe it comes round fast the other way, shoulders and all
   if c.rest>1. and c.since<.34:
    var u=sin(PI*clampf(c.since/.3,0.,1.))
    yaw=-1.05*c.side*u
    cock=-.3*c.side*u
    nose=-.22
    to=Vector3(.3*c.side,-.08,-.36)*u
    lean=Vector3(-.05,-.36*c.side,-.1*c.side)*u
    var i=0 if c.side>0. else 2
    paws[i]=Vector3(.14*c.side,.2*sin(PI*clampf(c.since/.24,0.,1.)),-.3*smoothstep(0.,.24,c.since))
    quick=26.
    stiff=17.
   else:
    # Skidding: haunches down, front feet out ahead and ploughing
    var skid=clampf(c.slide/SPEED*2.2,0.,1.)
    var puff=sin(clock*7.)
    nose=lerpf(-.27+.07*puff,.06,skid)
    open=.3+.16*puff
    to=Vector3(0,lerpf(-.03+.02*puff,-.2,skid),.24*skid)
    lean.x=.13*skid
    for i in 4: paws[i]=Vector3((-.08 if i<2 else .08),0,-.34 if i%2==0 else -.3)*skid
    stiff=11.
    if c.slide>2.5 and int(c.slide*1.4)!=b.beat:
     b.beat=int(c.slide*1.4)
     for x in [-.6,.6]: fling(foot(c,x,1.1),"turf",3,.14,c.dir*c.slide*.5+Vector3.UP*2.2,1.3)
  "stagger":
   # Its back end comes up off the ground behind the blow and drops. Then it can't find its feet.
   var hop=sin(PI*clampf(c.since/.36,0.,1.))
   if c.since<.36:
    paws[1]=Vector3(0,.3,-.16)*hop
    paws[3]=Vector3(0,.36,-.2)*hop
    b.dragging=true
    to.y=.12*hop
    nose=-.1
   elif b.dragging:
    b.dragging=false
    b.v.y-=1.6
    c.calls.call_out("drop")
    for x in [-.6,.6]: fling(foot(c,x,-1.),"turf",4,.13,Vector3.UP*2.,1.4)
   var dizzy=smoothstep(.36,.8,c.since)
   # Once, a front leg goes from under it
   var give=sin(PI*clampf((c.since-1.25)/.75,0.,1.))
   nose=lerpf(nose,-.5+.14*sin(clock*3.1),dizzy)
   yaw=.36*sin(clock*2.3)*dizzy
   cock=.2*sin(clock*2.3+.9)*dizzy
   open=.42+.14*sin(clock*5.)
   to+=Vector3(.13*sin(clock*2.7),-.1-.26*give,.06*sin(clock*1.7)-.08*give)*dizzy
   lean=Vector3(-.17*give,.05*sin(clock*1.9),.085*sin(clock*2.7+.5)+.12*give*c.side)*dizzy
   for i in 4: paws[i]+=Vector3((-.15 if i<2 else .15),0,(-.12 if i%2==0 else .13))*dizzy
   stiff=7.
 # Yours, and you are scratching it: it shuts its eyes and pushes back
 if c.pet:
  var happy=maxf(0.,c.get_meta("happy",0.)-dt)
  c.set_meta("happy",happy)
  var bliss=smoothstep(0.,.7,happy) if c.state in ["roam","eat"] and c.pace<.1 else 0.
  c.beast.doze=bliss>.3 or c.state=="sleep"
  if bliss>0.:
   nose=lerpf(nose,.1+.1*sin(clock*4.),bliss)
   cock+=.2*sin(clock*2.)*bliss
   to+=Vector3(.05*sin(clock*2.),0,-.13)*bliss
   open=lerpf(open,.12,bliss)
 # A hit goes into it: hard through bare hide, hardly at all through whole resin
 if c.knock>b.knock+.2:
  var away=c.global_basis.inverse()*h.flat(c.position-g.pos)
  var felt=1.-.8*c.wind*.01
  b.v+=Vector3(away.x*2.6,-1.5,away.z*2.4)*felt
  b.w+=Vector3(away.z*1.3,-away.x*.9,-away.x*2.5)*felt
  b.n+=Vector3(8.,-away.x*10.,-away.x*6.)*felt
 b.knock=c.knock
 open=maxf(open,c.knock*.8*(1.-.8*c.wind*.01))
 # Leans into a bend, head first
 var turning=c.beast.coming
 yaw=clampf(yaw+turning*.2,-1.05,1.05)
 lean.z+=clampf(turning*c.pace*.022,-.09,.09)+turning*.018
 # Walking, the weight rolls over whichever side is carrying it
 var stroll=c.beast.going*(1.-smoothstep(2.6,7.,c.beast.speed*1.3))
 var over=cos(TAU*(c.beast.phase-.47))*stroll
 b.ride(to,lean,Vector3(nose,yaw,cock),stiff,quick,dt)
 c.rig.position=b.at+Vector3(-.055*over,0,0)
 c.rig.rotation=b.tilt+Vector3(0,0,.022*over)
 c.head.rotation=b.nod
 c.beast.paws=paws
 c.beast.follow(c,dt,open)
# Its front goes, then the back end after it, and it rolls a little onto one side and is still.
func slump(c,amount):
 c.wind=0.
 c.beast.damage=1.
 var b=body(c)
 var dt=amount/5.
 var still=Vector3(.1*c.side,-.64,0)
 var askew=Vector3(0,.04*c.side,.16*c.side)
 if amount>2.:
  # Loaded from a save: it has been lying here
  b.at=still
  b.tilt=askew
  b.nod=Vector3(-.42,.22*c.side,.1*c.side)
  b.gone=9.
  b.down=2
 if b.gone<9.:
  b.gone+=dt
  var u=b.gone
  if u<.42: b.ride(Vector3(0,-.34,-.24),Vector3(-.2,0,.03*c.side),Vector3(.25,.1*c.side,0),10.,9.,dt)
  else: b.ride(still,askew,Vector3(-.42,.22*c.side,.1*c.side),9.,8.,dt)
  if b.at.y<-.68:
   # The ground is there
   b.at.y=-.68
   b.v.y=absf(b.v.y)*.22
   b.w*=.5
  if (b.down==0 and u>.3) or (b.down==1 and b.at.y<-.6 and u>.5):
   c.calls.call_out("drop")
   for x in [-.8,.8]: fling(foot(c,x,.9 if b.down==0 else -.7),"turf",5,.13,Vector3.UP*1.8,1.8)
   g.combat.kick+=Vector3(-.03,0,.01)*clampf(1.-c.position.distance_to(g.pos)/12.,0.,1.)
   b.down+=1
 var k=smoothstep(.05,.7,b.gone)
 c.beast.paws=[Vector3(-.3,0,-.3)*k,Vector3(-.26,0,-.2)*k,Vector3(.3,0,-.26)*k,Vector3(.26,0,-.24)*k]
 c.rig.position=b.at
 c.rig.rotation=b.tilt
 c.head.rotation=b.nod
