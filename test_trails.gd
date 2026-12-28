extends RefCounted
# Nothing gets hung up. An animal that wants to get somewhere gets there, round your walls, your fires and the Strider's
# feet, and never stands pushing at something on the way. Run from test_creatures.gd (t).
const DT=1./30.
var t
var g
var b
var made=[]

func run(test):
 t=test
 g=t.g
 b=g.creatures
 # The companion sits this out, or it runs the wild ones off
 var pet=b.companion
 b.all.erase(pet)
 b.companion=null
 var kept=g.builder.pieces.duplicate()
 await doorway()
 await corner()
 await fire()
 await strider()
 b.clear_wild()
 b.companion=pet
 b.all.append(pet)
 assert(g.builder.pieces==kept)
 print("PASS nothing gets stuck: a doorway, a corner of walls, past a heater to you and to a carcass, round you at one, the Strider's ground")

func build(id,x,y,z,turn=0.):
 g.builder.place_piece(id,Vector3(x,y,z),turn)
 made.append(g.builder.pieces[-1])
func clean():
 b.clear_wild()
 for m in made:
  m.node.queue_free()
  g.builder.pieces.erase(m)
 made.clear()
 await t.beat(2)
# Level, open ground a good way from anything
func field():
 for i in 400:
  var p=Vector3(150.+i*.5,0,0).rotated(Vector3.UP,i*2.4)
  if g.strider.p.distance_to(p)<120. or b.warded(p,"grimmaw",30.) or b.heater_near(p,40.) or not b.clear_at(p,9.): continue
  var y=[]
  for k in 8: y.append(g.world.height(p.x+7.*cos(k*PI/4.),p.z+7.*sin(k*PI/4.)))
  if y.max()-y.min()<1.4: return p
 return null
# Runs it until done says so. Pushing without moving for half a second is being stuck
func go(c,done,secs,clock=1500.):
 var ring=[]
 var down=0.
 for i in int(secs/DT):
  var was=c.position
  g.combat.health=60.
  g.combat.dodging=9.
  c.bored=0.
  t.step(clock)
  ring.append([c.pace*DT,was.distance_to(c.position)])
  if ring.size()>45: ring.pop_front()
  var asked=0.
  var went=0.
  for e in ring:
   asked+=e[0]
   went+=e[1]
  down=down+DT if ring.size()==45 and asked>1.2 and went<asked*.4 else 0.
  assert(down<.5,"%s stuck at %s, %s"%[c.kind,c.position,c.state])
  if done.call(): return i*DT
 return -1.
func friend(p):
 var c=b.spawn("grimmaw",p)
 c.pet=true
 c.state="follow"
 b.companion=c
 return c

# Two by two, one doorway, and you inside. It starts at the back
func doorway():
 var o=field()
 assert(o!=null,"No open ground")
 var y=g.world.height(o.x,o.z)+.3
 for x in [-1.,1.]:
  for z in [-1.,1.]: build("foundation",o.x+x,y,o.z+z)
 for x in [-1.,1.]:
  build("wall",o.x+x,y,o.z-2.)
  build("wall",o.x-2.,y,o.z+x,PI*.5)
  build("wall",o.x+2.,y,o.z+x,-PI*.5)
 build("wall",o.x-1.,y,o.z+2.,PI)
 build("doorway",o.x+1.,y,o.z+2.,PI)
 await t.beat(3)
 for from in [Vector3(0,0,-8.),Vector3(-8.,0,-1.),Vector3(7.,0,-6.)]:
  b.clear_wild()
  t.place(Vector3(o.x,g.world.height(o.x,o.z)+.32,o.z),o+from)
  var c=friend(g.world.ground(o.x+from.x,o.z+from.z))
  await t.beat(2)
  assert(not b.can_reach(c,g.pos))
  var secs=go(c,func(): return c.position.distance_to(g.pos)<3.1 and b.can_reach(c,g.pos),14.,100.)
  assert(secs>=0.,"Your Grimmaw couldn't find the door, %s from you"%(c.position-g.pos))
  c.pet=false
  b.companion=null
 await clean()

# You are tucked into an L of walls
func corner():
 var o=field()
 for i in range(-2,3): build("wall",o.x+i*2.,g.world.height(o.x+i*2.,o.z)+.05,o.z)
 for i in 3: build("wall",o.x+5.,g.world.height(o.x+5.,o.z+1.+i*2.)+.05,o.z+1.+i*2.,PI*.5)
 await t.beat(3)
 t.place(g.world.ground(o.x+3.4,o.z+1.6),o)
 var c=b.spawn("grimmaw",g.world.ground(o.x+4.,o.z-9.))
 c.state="stalk"
 await t.beat(2)
 assert(go(c,func(): return c.state=="crouch",16.)>=0.,"Walls stopped it, %s"%c.state)
 await clean()

func watch(c,o,near,what):
 near[0]=minf(near[0],Vector2(c.position.x-o.x,c.position.z-o.z).length())
 return what
func fire():
 var o=field()
 build("heater",o.x,g.world.height(o.x,o.z),o.z)
 await t.beat(2)
 var near=[INF]
 # Straight across from you
 t.place(g.world.ground(o.x+11.,o.z),o)
 var c=b.spawn("grimmaw",g.world.ground(o.x-13.,o.z+.2))
 c.state="stalk"
 await t.beat(2)
 assert(go(c,func(): return watch(c,o,near,c.state=="crouch"),16.)>=0.,"A heater stopped it, %s"%c.state)
 assert(near[0]>b.HEATER_RING+.4,"Went %.1f m from the fire"%near[0])
 # To something you opened, with you well away
 b.clear_wild()
 t.place(g.world.ground(o.x,o.z+34.),o)
 var food=b.spawn("fleetling",g.world.ground(o.x+11.,o.z))
 b.kill(food)
 c=b.spawn("grimmaw",g.world.ground(o.x-13.,o.z+.2))
 c.state="scent"
 c.t=40.
 c.lure=food
 near[0]=INF
 await t.beat(2)
 var thief=c
 assert(go(c,func(): return watch(thief,o,near,thief.state=="feast"),16.)>=0.,"A heater kept it from its food")
 assert(near[0]>b.HEATER_RING+.4)
 # Round you, sat beside it
 b.clear_wild()
 t.place(g.world.ground(o.x+1.5,o.z),o)
 c=b.spawn("grimmaw",g.world.ground(o.x-13.,o.z+.2))
 c.state="stalk"
 await t.beat(2)
 var turned=[0.,c.position]
 var pacer=c
 go(c,func():
  turned[0]+=Vector2(turned[1].x-o.x,turned[1].z-o.z).angle_to(Vector2(pacer.position.x-o.x,pacer.position.z-o.z))
  turned[1]=pacer.position
  return false,24.)
 assert(c.state=="prowl" and absf(turned[0])>PI,"Only went %.1f round, %s"%[turned[0],c.state])
 await clean()

# You go past the Strider's feet. It goes round them
func strider():
 var s=g.strider
 if not s.alive(): return
 var was=s.p
 for i in 24:
  var side=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/24.)
  var you=was+side*47.
  var from=was-side*47.
  if g.world.margin(Vector2(you.x,you.z))<20. or g.world.margin(Vector2(from.x,from.z))<20. or not b.clear_at(you,1.) or not b.clear_at(from,1.): continue
  var trail=b.life.trails.Trail.new()
  var c=b.spawn("grimmaw",g.world.ground(from.x,from.z))
  trail.shuns=b.shuns(c)
  b.life.trails.look(trail,Vector2(from.x,from.z),Vector2(you.x,you.z),b.girth(c))
  for p in trail.points: assert(p.distance_to(Vector2(was.x,was.z))>s.SHY,"Its way goes under the Strider")
  assert(not trail.points.is_empty())
  return
 assert(false,"Nowhere to stand by the Strider")
