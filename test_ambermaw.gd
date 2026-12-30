extends RefCounted
# Every rule the Ambermaw lives by, played in the real Cinder Canopy. Run from test_capwood_life.gd (t), which has
# already found an open strip there and does the clearing up.
const DT=1./30.
var t
var g
var b
var s
var m
var trunk
var out

func fight(test):
 t=test
 g=t.g
 b=t.b
 s=t.s
 m=s.maw
 lets_go()
 arrives()
 await temper()
 resin()
 await charges()
 await rams()
 await swipes()
 await walls()
 loot()
 await saves()
 await downed()
 print("PASS Ambermaw: where it feeds, warning, stolen resin, armor, charge, block, dodge, tree, stun, swipe, solid body, cutting, saves")

func put(at,face,state="stalk"):
 var c=s.spawn("ambermaw",at)
 m.face(c,face)
 c.state=state
 c.t=20.
 c.home={"at":c.position,"look":c.position+face*3.,"of":null}
 return c
func gap(c): return Vector2(c.position.x-g.pos.x,c.position.z-g.pos.z).length()

# The forest and the animals it runs must not hold on to each other, or every world you leave stays in memory
func lets_go():
 var spare=preload("res://capwood_life.gd").new()
 spare.setup(b)
 var seen=weakref(spare)
 spare=null
 assert(seen.get_ref()==null,"The forest outlives its world")

func arrives():
 for dark in [false,true]:
  t.ready()
  m.wait=0.
  var secs=t.until(func(): return m.bull()!=null,40.,null,1500. if dark else 300.)
  assert(secs>=0.,"No Ambermaw came")
  var c=m.bull()
  assert(c.hp==m.HP and c.wind==100. and c.state=="eat" and gap(c)>42. and s.field(c.position).x>.55,"Came at "+str(gap(c)))
  var near=INF
  for tile in g.world.wilds.tiles.values():
   for item in tile.crops:
    if item.id=="resin" and not item.taken: near=minf(near,item.pos.distance_to(c.position))
  assert(near<3.,"Feeding on nothing")
  # Two of them graze a stretch of forest, and not from the same pool
  assert(t.until(func(): return m.bulls().size()==m.BULLS,40.,null,1500. if dark else 300.)>=0.)
  t.act(5.,null,1500. if dark else 300.)
  assert(m.bulls().size()==m.BULLS and m.bulls()[0].position.distance_to(m.bulls()[1].position)>s.APART-9.)
 # It leaves you alone while something else is having a go at you
 t.ready()
 s.gather(t.along(-9.))
 s.hunt(s.pack,s.mob())
 var idle=put(t.along(6.),t.way,"eat")
 idle.t=99.
 t.step(300.)
 assert(idle.state=="eat" and m.bull()==idle)
 s.disband(s.pack)
 t.step(300.)
 assert(idle.state=="alert" and m.bull()==idle and m.up() and not m.up(idle))
 # Left alone it goes from meal to meal and never through a trunk
 t.ready()
 var c=put(t.along(12.),t.way,"eat")
 c.t=1.
 var from=c.position
 var went=0.
 for i in 2400:
  # Nobody near: it wanders, so you keep your distance
  if c.position.distance_to(t.g.pos)<30.: t.place(c.position-t.b.flat(c.position-t.g.pos)*45.)
  t.step(300.)
  if c.state=="gone": break
  went=maxf(went,from.distance_to(c.position))
  for k in m.near_trunks(c.position): assert(Vector2(c.position.x-k.x,c.position.z-k.z).length()>k.y+.8,"Walked into a trunk")
  assert(c.state in ["eat","roam"],"Left alone, it went %s at %.1f m"%[c.state,c.position.distance_to(t.g.pos)])
 assert(went>4.,"Never moved")

# It has to be pushed
func temper():
 t.ready()
 var c=put(t.along(9.),-t.way,"eat")
 c.t=99.
 t.act(6.)
 assert(c.state=="eat" and g.combat.health==t.FULL,"Bothered at nine metres")
 t.place(t.along(1.6),c.position)
 t.act(.1)
 assert(c.state=="alert")
 # Back away while it bellows and that is the end of it
 t.place(t.along(-2.5),c.position)
 t.act(1.)
 assert(c.state in ["roam","eat"],"Held a grudge")
 # Stay and it isn't
 c.position=t.along(9.)
 t.place(t.along(2.),c.position)
 t.act(m.ROUSE+.2)
 assert(c.state in ["stalk","scrape"],c.state)
 # Pick resin near it and distance won't help
 for far in [m.MINDS-1.,m.MINDS+2.]:
  t.ready()
  c=put(t.along(12.),t.way,"eat")
  c.t=99.
  var item={"id":"resin","key":"test/%d"%far,"pos":c.position-t.way*far,"amount":2,"taken":false,"group":null,"slot":0,"pose":Transform3D()}
  t.cap.collect(g,item)
  t.cap.picked.erase(item.key)
  assert((c.state=="alert")==(far<m.MINDS),"At %d m: %s"%[far,c.state])
  if far<m.MINDS:
   t.act(m.ROUSE+.2)
   assert(c.state in m.FIGHTING,"Forgave it")
 # Home is home
 t.ready()
 c=put(t.along(9.),-t.way)
 var stove={"id":"heater","pos":t.along(0.)}
 g.builder.pieces.append(stove)
 var safe=s.haven()
 t.act(.3)
 var calm=c.state in ["roam","eat"]
 b.hurt(c,10.,"sling")
 t.act(6.)
 var left=gap(c)
 g.builder.pieces.erase(stove)
 assert(safe and calm,"Fought on beside a heater")
 assert(c.state=="roam" and left>18.,"Free shots from home, %.1f"%left)
 await t.beat(1)

# Nine tenths, then six, then three, then nothing
func resin():
 t.ready()
 var c=put(t.along(6.),-t.way)
 var took=[]
 for i in 14:
  var was=c.hp
  b.hurt(c,10.,"spear")
  took.append(snappedf(was-c.hp,.1))
 assert(took.slice(0,4)==[1.,1.,1.,1.] and absf(took[4]-4.1)<.11 and absf(took[8]-7.1)<.11 and took[12]==10. and c.wind==0.,str(took))
 # A maul does it in half the blows
 c.wind=100.
 c.noise=0.
 b.hurt(c,1.,"maul")
 assert(c.wind==100.)
 b.hurt(c,1.,"maul")
 assert(c.wind==66.)
 c.wind=100.
 t.act(.6)
 assert(c.beast.damage<.05)
 c.wind=0.
 t.act(1.)
 assert(c.beast.damage>.95,"The resin doesn't show it")

# It comes at you from ten metres. each runs every step; returns when it is done
func come(each=null,from=10.):
 t.ready()
 var c=put(t.along(from),-t.way,"scrape")
 c.t=m.SCRAPE
 await t.beat(1)
 t.until(func(): return not c.state in ["scrape","charge"],6.,func(): if each!=null: each.call(c))
 return c
func guard(c):
 if c.state=="charge" and gap(c)<4. and not g.combat.blocking:
  g.combat.lowered=9.
  g.combat.blocking=true
  g.combat.was_blocking=false
  g.combat.guard(DT)
func charges():
 # Nothing for a second and a half, then 28
 t.ready()
 var c=put(t.along(10.),-t.way)
 await t.beat(1)
 assert(t.until(func(): return c.state=="scrape",2.)>=0.,"Wouldn't scrape")
 var tell=t.until(func(): return c.state=="charge",3.)
 assert(absf(tell-1.5)<.1 and g.combat.health==t.FULL)
 t.until(func(): return c.state!="charge",3.)
 assert(c.state=="recover" and g.combat.health==t.FULL-m.CHARGE,"Charge left "+str(g.combat.health))
 var lay=g.pos
 t.act(.6)
 assert(gap(c)>4.,"Still under it: %.2f m off, thrown %.2f, shove %s"%[gap(c),lay.distance_to(g.pos),g.combat.shove])
 # A perfect block is only a block
 c=await come(guard)
 assert(c.state=="recover" and g.combat.health==t.FULL-m.CHARGE*m.LEAK and g.stamina>54.5 and g.stamina<56.,"Block left %.1f, %.1f"%[g.combat.health,g.stamina])
 var from=g.pos
 t.act(.8)
 var ground=Vector2(from.x-g.pos.x,from.z-g.pos.z).length()
 assert(ground>2.2 and ground<3.8,"Pushed back %.2f"%ground)
 # Too tired to hold it
 c=await come(func(o):
  g.stamina=12.
  guard(o))
 assert(g.combat.health==t.FULL-m.CHARGE)
 # Dodge through it, or walk out of its way
 c=await come(func(o):
  if o.state=="charge" and gap(o)<4.2: g.combat.dodge(t.way.cross(Vector3.UP))
  if g.combat.dodging>0.:
   var q=g.pos+g.combat.dodge_dir*g.combat.DODGE_SPEED*DT
   t.place(g.world.ground(q.x,q.z)))
 assert(g.combat.health==t.FULL,"Dodge left "+str(g.combat.health))
 var path=[]
 c=await come(func(o):
  if o.state!="charge": return
  path.append(o.position)
  if path.size()<18:
   var q=g.pos+t.way.cross(Vector3.UP)*4.5*DT
   t.place(g.world.ground(q.x,q.z)))
 assert(g.combat.health==t.FULL,"Couldn't walk clear of it")
 # Straight as a road and no further than fourteen metres
 var line=b.flat(path[-1]-path[0])
 for p in path: assert((p-path[0]).slide(line).slide(Vector3.UP).length()<.05,"It steered")
 assert(path[0].distance_to(path[-1])<14.6)
 # It digs its feet in and slides to a stop, and that doesn't hurt anybody
 c=await come(func(o): if o.state=="charge": t.place(t.along(6.,-6.),o.position))
 var began=c.position
 var pace=INF
 assert(c.state=="recover" and c.slide>6.,"Stopped dead at %.1f"%c.slide)
 for i in 30:
  var stood=c.position
  t.step(300.)
  var went:float=stood.distance_to(c.position)
  assert(went<pace+.03,"Sped up")
  pace=went
 assert(pace<.02 and began.distance_to(c.position)>1.8 and began.distance_to(c.position)<3.2 and g.combat.health==t.FULL,"Slid %.2f"%began.distance_to(c.position))

# Three metres or more in front of a trunk, with a clear run at it
func find_tree():
 for i in 200:
  for k in m.near_trunks(t.at+Vector3(cos(i*2.4),0,sin(i*2.4))*(4.+i*.25)):
   for a in 16:
    var d=Vector3.FORWARD.rotated(Vector3.UP,a*TAU/16.)
    var foot=Vector3(k.x,0,k.z)
    if m.lane(foot+d*(k.y+1.2),foot+d*(k.y+12.)) and b.clear_at(foot+d*(k.y+10.),1.4) and absf(g.world.height(foot.x,foot.z)-g.world.height(foot.x+d.x*(k.y+9.),foot.z+d.z*(k.y+9.)))<1.5:
     trunk=k
     out=d
     return true
 return false
func to_tree(step_off=true):
 t.ready()
 var foot=Vector3(trunk.x,0,trunk.z)
 var me=foot+out*(trunk.y+.8)
 var from=foot+out*(trunk.y+9.)
 t.place(g.world.ground(me.x,me.z),from)
 s.stood=g.pos
 var c=put(g.world.ground(from.x,from.z),-out,"scrape")
 c.t=.4
 await t.beat(1)
 t.until(func(): return not c.state in ["scrape","charge"],6.,func():
  if step_off and c.state=="charge" and Vector2(g.pos.x-me.x,g.pos.z-me.z).length()<2.4:
   var q=g.pos+out.cross(Vector3.UP)*4.5*DT
   t.place(g.world.ground(q.x,q.z),c.position))
 return c
func rams():
 assert(find_tree(),"No tree to stand against")
 # Stay put and it hits you, not the tree
 var c=await to_tree(false)
 assert(c.state=="recover" and c.wind==100. and g.combat.health==t.FULL-m.CHARGE)
 # Step aside
 c=await to_tree()
 assert(c.state=="stagger" and c.wind==0. and g.combat.health==t.FULL,"%s, resin %d, health %.1f"%[c.state,c.wind,g.combat.health])
 var far=Vector2(c.position.x-trunk.x,c.position.z-trunk.z).length()-trunk.y
 assert(far>m.NOSE-.75,"Stopped %.2f from the bark"%far)
 # Nose on the bark, not in it and not short of it
 var gap=m.wood(c.position,c.goal)-m.TOUCH
 assert(absf(gap)<.12,"Nose %.2f from the wood"%gap)
 var was=c.hp
 b.hurt(c,15.,"spear")
 assert(was-c.hp==30.)
 var dizzy=t.until(func(): return c.state!="stagger",5.)
 assert(absf(dizzy-m.STUNNED)<.2,"Stunned "+str(dizzy))
 # Then it backs out before it turns round
 t.act(1.2)
 assert(Vector2(c.position.x-trunk.x,c.position.z-trunk.z).length()-trunk.y>far+.9)

func swipes():
 t.ready()
 var c=put(t.along(3.1),-t.way)
 await t.beat(1)
 t.step(300.)
 assert(c.state=="swipe",c.state)
 t.act(.4)
 assert(g.combat.health==t.FULL)
 t.act(.4)
 assert(g.combat.health==t.FULL-m.SWIPE and c.state=="recover","Swipe left "+str(g.combat.health))
 # This one you can turn aside
 t.ready()
 c=put(t.along(3.1),-t.way)
 await t.beat(1)
 t.until(func(): return c.state=="recover",2.,func():
  if c.state=="swipe" and c.t<.15 and not g.combat.blocking:
   g.combat.lowered=9.
   g.combat.blocking=true
   g.combat.was_blocking=false
   g.combat.guard(DT))
 assert(g.combat.health==t.FULL and c.t>1.9)
 # From behind it can't reach you, so it goes and makes itself room
 t.ready()
 c=put(t.along(3.),t.way)
 await t.beat(1)
 t.step(300.)
 assert(c.state=="room")
 var came=t.until(func(): return c.state=="scrape",9.,func(): t.full())
 assert(came>=0.,"Never turned round")

# Solid to walk into, and stopped by what you build
func walls():
 t.ready()
 var side=t.way.cross(Vector3.UP)
 for dead in [false,true]:
  t.ready()
  var c=put(t.along(6.),t.way,"stagger")
  c.t=99.
  if dead: b.hurt(c,999.)
  if dead: t.act(1.5)
  for off in [-.8,0.,.8]:
   var near=INF
   t.place(t.along(6.+off,-3.))
   for i in 80:
    var q=g.pos+side*4.5*DT
    if (q-t.along(6.+off)).dot(side)<0.: t.place(g.world.ground(q.x,q.z))
    m.tick(DT)
    near=minf(near,(t.along(6.+off)-g.pos).dot(side))
   assert(near>.75 and near<1.6,"Walked %.2f into it"%near)
 t.ready()
 var wall=StaticBody3D.new()
 wall.collision_layer=2
 wall.collision_mask=0
 var cs=CollisionShape3D.new()
 cs.shape=BoxShape3D.new()
 cs.shape.size=Vector3(4.,3.,.3)
 wall.add_child(cs)
 b.add_child(wall)
 wall.position=t.along(2.)+Vector3.UP*1.5
 wall.rotation.y=atan2(-t.way.x,-t.way.z)
 var c=put(t.along(10.),-t.way,"charge")
 c.goal=-t.way
 c.left=m.FAR
 c.since=0.
 await t.beat(2)
 t.until(func(): return c.state!="charge",3.)
 var stopped=c.position.distance_to(t.along(2.))
 wall.queue_free()
 assert(c.state=="recover" and stopped>1.9 and stopped<3. and c.wind==100.,"Stopped %.2f from a wall"%stopped)
 await t.beat(1)

func loot():
 t.ready()
 var c=put(t.along(2.),t.way)
 b.hurt(c,99999.)
 assert(c.state=="dead" and s.cleared[-1][0]=="ambermaw" and not s.vacant(c.position,"ambermaw"))
 t.act(1.)
 t.look(c.position)
 var had=[g.inventory.total(g.inventory.slots,"resin"),g.bag[5],g.food.pantry.ambermaw_meat]
 assert(b.carcass_near()==c and b.carcass_prompt(c).contains("resin"))
 g.carcass=c
 for i in 400:
  b.cut(DT,true)
  if c.cuts==1: break
 assert(g.inventory.total(g.inventory.slots,"resin")==had[0]+4 and g.bag[5]==had[1])
 assert(b.carcass_prompt(c).contains("butcher"))
 for i in 400:
  b.cut(DT,true)
  if c.cuts==2: break
 assert(g.bag[5]==had[1]+3 and g.food.pantry.ambermaw_meat==had[2]+3 and b.carcass_near()==null)
 b.working=false
 g.carcass=null

func saves():
 t.ready()
 var c=put(t.along(4.),t.way)
 b.hurt(c,99999.)
 var kept=JSON.stringify(b.serialize())
 b.deserialize(JSON.parse_string(kept))
 assert(JSON.stringify(b.serialize())==kept,kept)
 assert(b.all.size()==1 and b.all[0].kind=="ambermaw" and b.all[0].beast.damage==1. and s.cleared.size()==1)
 # Saves from before it existed, and nonsense
 for bad in [{"herd":1.,"pack":2.},{"maw":"x"},{"maw":-4.},{"maw":1e9}]:
  s.deserialize(bad)
  assert(m.wait==0. and s.cleared.is_empty())
 await t.beat(1)

func downed():
 t.ready()
 var c=put(t.along(8.),-t.way,"scrape")
 c.t=.1
 g.combat.health=5.
 await t.beat(1)
 var runs=g.recoveries
 t.until(func(): return g.recoveries>runs,4.)
 assert(g.recoveries==runs+1 and m.bull()==null and g.combat.health>0.)
 # The rest of the Capwood checks count these
 g.recoveries=runs
 g.elapsed=g.Clock.DAY*5.
 t.hush()
 await t.enter(t.area(false))
 assert(t.clearing(t.area(false)))
