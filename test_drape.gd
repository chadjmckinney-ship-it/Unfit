extends RefCounted
# Every rule the Drape lives by, played in the real Cinder Canopy. Run from test_capwood_life.gd (t), which has
# already found an open strip there and does the clearing up.
const DT=1./30.
var t
var g
var b
var s
var m
var f
var spots=[]

func fight(test):
 t=test
 g=t.g
 b=t.b
 s=t.s
 m=s.drape
 f=g.combat
 arrives()
 hides()
 await drops()
 chased()
 await caught()
 await torn()
 await raised()
 await stoned()
 await returns()
 venom()
 cure()
 await loot()
 await saves()
 await downed()
 print("PASS Drape: under the low caps, clear of its cap, no bar, scan, rustle, falls on a walker, misses a runner, a dodge and a raised block, 12 a second, three pulls, a stone brings it down, climbs home, venom, warmth, antivenom, cutting, saves")

# One hanging where there is open ground under it all round, with you standing off to one side
func set_up(off=9.):
 t.ready()
 if spots.is_empty():
  for tile in g.world.wilds.tiles.values():
   for tree in tile.trees:
    if spots.size()>5 or not m.fits(tree) or tree.pos.distance_to(g.pos)>90.: continue
    for k in 8:
     var n=m.nest(tree,k*TAU/8.)
     if n and n.over>4.6 and n.over<6.8 and m.open(n.at) and range(-9,10).all(func(x): return b.clear_at(n.at+Vector3(x,0,0),1.) and absf(g.world.height(n.at.x+x,n.at.z)-n.at.y)<1.6):
      spots.append(n)
      break
 assert(not spots.is_empty(),"No open ground under a low cap")
 var spot=spots[0]
 var c=m.hang(spot)
 stand(c,off)
 return c
func stand(c,x):
 var o=c.home.at
 t.place(g.world.ground(o.x+x,o.z),o)
# Straight along under it from x metres one side, until it lets go of you or you are x metres past
func pass_under(c,speed,from=9.,each=null):
 var x=from
 for i in 400:
  if x<-from: break
  if c.state in ["wrap","stagger","falls"]: break
  x-=speed*DT*(f.DODGE_SPEED/speed if f.dodging>0. else 1.)
  stand(c,x)
  if each!=null: each.call(c)
  t.step(300.)
  f.tick(DT)
 return x

func arrives():
 for dark in [false,true]:
  t.ready()
  m.wait=0.
  var most=m.HANGING_DARK if dark else m.HANGING
  assert(t.until(func(): return m.all().size()==most,60.,null,1500. if dark else 300.)>=0.,"Only %d came"%m.all().size())
  t.act(5.,null,1500. if dark else 300.)
  assert(m.all().size()==most)
  for c in m.all():
   assert(c.state=="hang" and Vector2(c.position.x-g.pos.x,c.position.z-g.pos.z).length()>33.)
   var over=c.high-c.position.y+m.GAP
   assert(over>=m.LOW-.6 and over<=m.HIGH+.6,"Hangs %.1f up"%over)
   assert(s.field(c.position).x>=.6 and s.field(c.position).y<=.42)
   for o in m.all(): assert(o==c or o.position.distance_to(c.position)>m.APART-.1)

func hides():
 var c=set_up()
 g.scanner=0.
 t.act(3.)
 assert(c.state=="hang" and not s.menacing(c) and not m.up() and s.dozy(c)==false)
 # Its threads hang dead still while the forest's own move
 var j=c.beast.index.thread3
 var was=c.beast.bones.get_bone_global_pose(j)
 t.act(1.)
 assert(was.origin.distance_to(c.beast.bones.get_bone_global_pose(j).origin)<.03,"Its threads sway")
 # None of it pokes up through the cap
 for i in 8:
  var a=TAU*i/8.
  var out=(c.global_basis*Vector3(cos(a),0,sin(a))).normalized()
  var over=m.ceiling(c.home.tree,c.home.at+out*1.05,c.high+m.GAP)
  assert(over-(c.high+sin(c.beast.lay[i])*1.05)>-.3)
 # A scan knows
 s.told.erase("above")
 c.heard=99.
 stand(c,12.)
 g.scanner=5.
 t.act(.2)
 g.scanner=0.
 assert(s.told.has("above") and c.state=="hang")

func drops():
 var c=set_up()
 await t.beat(1)
 # Off to the side it lets you by
 stand(c,m.FEELS+.6)
 t.act(3.)
 assert(c.state=="hang")
 stand(c,1.5)
 var secs=t.until(func(): return c.state=="drop",3.)
 assert(absf(secs-m.RUSTLE)<.12,"Rustled for %.2f"%secs)
 secs=t.until(func(): return c.state=="wrap",3.)
 assert(secs>.3 and secs<1.2,"Took %.2f to land on you"%secs)

func chased():
 for spot in mini(4,spots.size()):
  spots.push_back(spots.pop_front())
  # Walking on, it has you. Running, it has the ground. Three goes each
  for off in [9.,9.4,9.8]:
   var c=set_up()
   pass_under(c,4.5,off)
   assert(c.state=="wrap","Missed someone walking: "+c.state)
   c=set_up()
   pass_under(c,7.6,off)
   assert(c.state!="wrap","Caught someone running")
   # A dodge once it is on its way down
   c=set_up()
   g.stamina=75.
   pass_under(c,4.5,off,func(d):
    if d.state=="drop" and d.high-(g.pos.y+m.CROWN)<1.1 and f.dodging<=0.: f.dodge(Vector3(-1,0,0)))
   assert(c.state!="wrap","Caught someone dodging")

func on_you():
 var c=set_up(1.)
 t.until(func(): return c.state=="wrap",4.)
 assert(c.state=="wrap")
 return c
func caught():
 var c=on_you()
 await t.beat(1)
 g.gear.scout_vest=false
 f.health=t.FULL
 f.venom=0.
 var bare=1.-f.damage_reduction()*.01
 t.act(3.)
 var lost=t.FULL-f.health
 # What it takes, and the venom already working underneath
 assert(absf(lost-3.*(m.SQUEEZE*bare+m.VENOM))<8.,"Lost %.1f in 3 s"%lost)
 assert(f.venom>m.LASTS-1. and m.dark==1. and m.drag()<1.)
 # Nothing to aim at but yourself, and nobody's animal bites it off you
 assert(b.in_reach(3.)==null and b.on_path(g.pos+Vector3.UP*1.6,g.pos+Vector3.UP*2.2)==null and not s.menacing(c))
 # Left there, it kills you
 f.health=t.FULL
 var days=g.recoveries
 var secs=t.until(func(): return g.recoveries>days,20.)
 assert(secs>7. and secs<14.,"Took %.1f to die"%secs)
 print("DRAPE left on: %.1f s to go down from %d"%[secs,t.FULL])
 assert(f.venom==0. and m.rider()==null)
 g.recoveries=days

func torn():
 for how in ["space","thrust","dodge"]:
  var c=on_you()
  await t.beat(1)
  g.stamina=75.
  f.health=t.FULL
  t.act(.2)
  var n=0
  for i in 120:
   if c.state!="wrap": break
   match how:
    "space": m.pull()
    "thrust": f.attack()
    "dodge": f.dodge(Vector3.ZERO)
   t.step(300.)
   f.tick(DT)
   n+=1
  assert(c.state=="falls" and c.slot==m.PULLS,how+" left it "+c.state)
  # Hammering at it can't beat the clock
  assert(n*DT>=m.PULL_GAP*(m.PULLS-1),"%s off in %.2f"%[how,n*DT])
  assert(m.dark>0. and f.venom>0.)
  print("DRAPE %s: off in %.2f s, %.0f lost"%[how,n*DT,t.FULL-f.health])
  t.until(func(): return c.state=="stagger",3.)
  var secs=t.until(func(): return c.state!="stagger",8.)
  assert(absf(secs-m.FLOPS)<.2 and c.state=="crawl","Helpless %.2f"%secs)
  assert(m.dark==0. and m.drag()==1.)
 # Helpless, two thrusts of a Spear end it
 var c=on_you()
 for i in 90:
  m.pull()
  t.step(300.)
 assert(c.state=="stagger")
 b.hurt(c,15.,"spear")
 assert(c.hp==m.HP-30. and c.state=="stagger")
 b.hurt(c,15.,"spear")
 assert(c.state=="dead")

func raised():
 var c=set_up()
 await t.beat(1)
 g.stamina=75.
 var had=f.health
 pass_under(c,2.2,9.,func(d): f.blocking=d.state in ["rustle","drop"])
 f.blocking=false
 assert(c.state=="falls" and f.health>=had and f.venom==0. and g.stamina<75.,"Blocked and it is "+c.state)
 # Nor does it come through a roof
 c=set_up()
 stand(c,1.)
 g.shelter.roof=true
 for i in 60: t.step(300.)
 assert(c.state=="hang")
 g.shelter.roof=false

func stoned():
 var c=set_up()
 stand(c,8.)
 await t.beat(1)
 var from=g.pos+Vector3.UP*1.6
 assert(b.on_path(from,Vector3(c.position.x,c.high,c.position.z)+Vector3.UP*.4)==c,"A stone at it goes by")
 assert(b.on_path(from,c.position+Vector3.UP*.2)==null,"Something in the way under it")
 b.hurt(c,10.,"sling")
 assert(c.state=="falls" and c.hp==m.HP-10.)
 t.until(func(): return c.state=="stagger",3.)
 var secs=t.until(func(): return c.state!="stagger",9.)
 assert(absf(secs-m.FLOORED)<.2,"Down %.2f"%secs)

func returns():
 var c=set_up()
 await t.beat(1)
 m.shot(c)
 stand(c,14.)
 var home=c.home.at
 var secs=t.until(func(): return c.state=="hang",50.,func(): stand(c,14.))
 assert(secs>0.,"Never got home: "+c.state)
 assert(Vector2(c.position.x-home.x,c.position.z-home.z).length()<.3 and c.rest>m.SULKS-1.)
 # And it sulks
 stand(c,1.)
 t.act(3.)
 assert(c.state=="hang")
 # Its tree cut down, it comes with it
 c.home=c.home.duplicate()
 c.home.tree=c.home.tree.duplicate()
 c.home.tree.taken=true
 t.act(.1)
 assert(c.state=="falls")

func venom():
 t.ready()
 f.health=t.FULL
 f.poison(m.LASTS)
 t.act(m.LASTS+1.)
 var lost=t.FULL-f.health
 assert(f.venom==0. and absf(lost-m.VENOM*m.LASTS)<2.,"All of it took %.1f"%lost)
 print("DRAPE venom ignored: %.0f over %d s"%[lost,m.LASTS])
 # Somewhere warm it burns off three times as fast
 f.health=t.FULL
 f.poison(m.LASTS)
 for i in int(m.LASTS/m.WARM/DT)+15:
  g.shelter.warm_heater=true
  f.tick(DT)
 g.shelter.warm_heater=false
 assert(f.venom==0. and absf(t.FULL-f.health-m.VENOM*m.LASTS/m.WARM)<2.,"By a fire %.1f"%(t.FULL-f.health))
 # A second dose starts the clock again, it doesn't add to it
 f.poison(m.LASTS)
 f.poison(m.LASTS)
 assert(f.venom==m.LASTS)
 # And it can finish you
 var days=g.recoveries
 f.health=5.
 for i in 200: f.tick(DT)
 assert(g.recoveries==days+1 and f.venom==0. and f.health>=30.)
 g.recoveries=days

func cure():
 t.ready()
 var food=g.food
 food.pantry.antivenom=2
 f.venom=0.
 assert(not g.eat_food(food.def("antivenom")) and food.pantry.antivenom==2,"Wasted one")
 var drinks=food.drinks.duplicate()
 var plates=food.active.duplicate(true)
 f.poison(m.LASTS)
 assert(g.eat_food(food.def("antivenom")) and f.venom==0. and food.pantry.antivenom==1)
 assert(food.drinks==drinks and food.active==plates,"It took a place at the table")
 food.pantry.antivenom=0
 # You can cook it from things that grow there, at any heater
 # once you have met one
 var told=s.told.duplicate()
 for known in [true,false]:
  if not known: s.told.clear()
  for id in ["heater","outpost_range"]: assert(food.cooked(id).any(func(d): return d.id=="antivenom")==known)
 s.told=told

func loot():
 t.ready()
 var c=s.spawn("drape",t.along(2.))
 await t.beat(1)
 c.state="dead"
 c.high=c.position.y
 t.act(1.)
 var inv=g.inventory
 inv.hotbar[inv.hotbar.find("antivenom")]="" if inv.hotbar.has("antivenom") else inv.hotbar[inv.hotbar.find("antivenom")]
 var had=[inv.ingredient("antivenom"),inv.total(inv.slots,"spore_leather")]
 c.cuts=1
 assert(b.life.prompt(c).contains("spore leather"))
 s.reward(c)
 assert(inv.ingredient("antivenom")==had[0]+1 and inv.hotbar.has("antivenom"))
 c.cuts=2
 s.reward(c)
 assert(inv.total(inv.slots,"spore_leather")==had[1]+2)
 # Stones tear it
 c.ragged=true
 s.reward(c)
 assert(inv.total(inv.slots,"spore_leather")==had[1]+3)
 inv.hotbar[inv.hotbar.find("antivenom")]=""

func saves():
 t.ready()
 var c=s.spawn("drape",t.along(3.))
 await t.beat(1)
 b.kill(c)
 t.act(1.)
 f.poison(33.)
 var beasts=JSON.parse_string(JSON.stringify(b.serialize()))
 var fight=JSON.parse_string(JSON.stringify(f.serialize()))
 f.venom=0.
 b.deserialize(beasts)
 f.deserialize(fight)
 assert(absf(f.venom-33.)<.2 and b.all.size()==1 and b.all[0].kind=="drape" and b.all[0].state=="dead" and s.cleared.any(func(e): return e[0]=="drape"))
 # Old saves have none, and nonsense is not believed
 f.deserialize({"health":50.,"held":1,"taught":true})
 assert(f.venom==0.)
 f.deserialize({"health":50.,"held":1,"taught":true,"venom":99999.})
 assert(f.venom==m.LASTS)
 f.deserialize({"health":50.,"held":1,"taught":true,"venom":"lots"})
 assert(f.venom==0.)
 s.cleared.clear()

# Going down with it on you clears it away and breaks nothing
func downed():
 var c=on_you()
 await t.beat(1)
 var days=g.recoveries
 f.health=2.
 t.act(1.5)
 assert(g.recoveries==days+1 and m.rider()==null and f.venom==0. and c!=null)
 g.recoveries=days
 t.act(.5)
