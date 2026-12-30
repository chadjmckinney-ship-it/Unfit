extends "res://test_trails.gd"
# The ones that stay: a pen holds each of them through the day, the night, a long trip and a reload; a gate lets them
# out; the Shardback and the Ambermaw can be won over; and an old save still brings your Grimmaw back.
# Run from test_creatures.gd (t).
var pets

func run(test):
 t=test
 g=t.g
 b=g.creatures
 pets=b.pets
 var kept=[pets.serialize(),b.feeds,b.last_fed,b.pet_name,b.companion]
 var was=[g.elapsed,g.pos,g.food.pantry.duplicate(),g.inventory.slots.duplicate(true),g.difficulty]
 b.clear_wild()
 for c in pets.all(): b.all.erase(c)
 for kind in pets.FOOD: pets.bonds[kind]=pets.Bond.new()
 var pieces=g.builder.pieces.duplicate()
 await fences()
 await kept_in()
 await out_again()
 await prowlers()
 await wooed()
 await reload()
 await troughs()
 await clean()
 assert(g.builder.pieces==pieces)
 for c in pets.all():
  b.all.erase(c)
  c.queue_free()
 pets.deserialize(null,false)
 b.feeds=kept[1]
 b.last_fed=kept[2]
 b.pet_name=kept[3]
 b.companion=kept[4]
 if kept[4]: b.all.append(kept[4])
 g.elapsed=was[0]
 g.set_player_pos(was[1])
 g.food.pantry.merge(was[2],true)
 g.inventory.slots.assign(was[3])
 g.inventory.publish()
 g.mode="play"
 print("PASS pets: pens, gates, a day and a night shut in, left behind, called along, wild ones at the fence, three feeds each, saves old and new")

func pet(kind,p,name="Pebble"):
 var c=pets.back(kind,p,name)
 c.position=Vector3(p.x,b.floor_at(p),p.z)
 return c
# Fences share their posts, so they have to be taken down the way you would
func clean():
 b.clear_wild()
 for m in made: g.builder.remove_piece(m)
 made.clear()
 await t.beat(2)
func dismiss():
 for c in pets.all(): c.queue_free()
 b.all=b.all.filter(func(c): return not c.pet)
 for kind in pets.FOOD: pets.bonds[kind]=pets.Bond.new()
 b.clear_wild()
# A square of fence, side metres a side, turned a little so nothing lines up with the map. The gate is in the near side.
var turned=.31
var middle
var gate
func yard(side,gates="single"):
 middle=field()
 assert(middle!=null,"No open ground")
 middle=g.world.ground(middle.x,middle.z)
 var way=Basis(Vector3.UP,turned)
 var wide=4 if gates=="pair" else 2
 gate=null
 for k in 4:
  var out=way*Vector3(0,0,side*.5).rotated(Vector3.UP,k*PI*.5)
  var along=(way*Vector3.RIGHT).rotated(Vector3.UP,k*PI*.5)
  var x=-side*.5
  while x<side*.5-.01:
   var here=wide if k==0 and absf(x+wide*.5)<.01 else 2
   var p=middle+out+along*(x+here*.5)
   build(("pen_frontier_"+gates) if here==wide and k==0 and absf(x+wide*.5)<.01 else "pen_frontier_rail",p.x,g.world.height(p.x,p.z),p.z,turned+k*PI*.5)
   if made[-1].has("leaves"): gate=made[-1]
   x+=here
 assert(gate!=null)
 await t.beat(2)
func swing(open):
 if (gate.swing!=0)==open: return
 var said=g.builder.fences.toggle(g.builder,gate,g.pos)
 assert(said=="","Gate: "+str(said))
 for i in 40: await t.beat()
func outward(m): return g.world.ground(middle.x+(Basis(Vector3.UP,turned)*Vector3.BACK).x*m,middle.z+(Basis(Vector3.UP,turned)*Vector3.BACK).z*m)
func inside(c,side):
 var q=Basis(Vector3.UP,turned).inverse()*(c.position-middle)
 return absf(q.x)<side*.5 and absf(q.z)<side*.5

func fences():
 await yard(10.)
 var trails=b.life.trails
 g.set_player_pos(outward(12.))
 assert(trails.pen(middle)!=null and trails.pen(outward(9.))==null,"A shut pen should be a pen")
 assert(trails.pen(middle).size()>280 and trails.pen(middle).size()<480,"Pen is "+str(trails.pen(middle).size()))
 assert(b.barred(middle,outward(8.)) and not b.barred(middle,outward(2.)))
 assert(b.spot("grimmaw",0.,.1)==null or trails.pen(b.spot("grimmaw",0.,.1))==null)
 await swing(true)
 assert(trails.pen(middle)==null and not b.barred(middle,outward(8.)),"An open gate should be a way out")
 await swing(false)
 assert(trails.pen(middle)!=null)
 # One rail short and it holds nothing
 var rail=made[4]
 made.erase(rail)
 g.builder.remove_piece(rail)
 await t.beat(2)
 assert(trails.pen(middle)==null)
 await clean()
 assert(trails.fences().is_empty(),"%d bars left of %d"%[trails.bars.size(),g.builder.fences.runs.size()])

# A day and a night in there. They wander, they sleep, and they never get out or get hung up on a rail
func kept_in():
 for kind in pets.FOOD:
  await yard(12. if kind=="ambermaw" else 10.,"pair" if kind=="ambermaw" else "single")
  var side=12. if kind=="ambermaw" else 10.
  t.place(outward(18.),middle)
  var c=pet(kind,middle)
  await t.beat(2)
  assert(not c.stays)
  pets.order(c)
  assert(c.stays and c.anchor.distance_to(middle)<.1)
  var from=c.position
  var seen=[0.,from,0.]
  go(c,func():
   seen[0]+=seen[1].distance_to(c.position)
   seen[1]=c.position
   if c.state=="sleep": seen[2]+=DT
   assert(inside(c,side),"%s got out"%kind)
   return false,150.,300.)
  print("Penned ",kind," wandered ",snappedf(seen[0],.1)," m in 150 s by day, asleep ",snappedf(seen[2],.1)," s")
  assert(seen[0]>4.,kind+" never moved")
  for i in 90:
   t.step(1500.)
  assert(c.state=="sleep" and inside(c,side),kind+" awake at night, "+c.state)
  # You go a long way off, for a long time, and come back
  var bed=c.position
  t.place(g.world.ground(middle.x*.2,middle.z*.2+20.))
  for i in 600: t.step(100.)
  assert(c.position.distance_to(bed)<.01 and c.stays,kind+" left its pen")
  b.clear_wild()
  assert(c in b.all)
  # Told to follow, with the gate shut, it still can't, and it says so
  t.place(outward(16.),middle)
  pets.order(c)
  assert(not c.stays)
  go(c,func(): return false,12.,300.)
  assert(inside(c,side))
  t.place(outward(60.),middle)
  t.step(300.)
  assert(c.stays and inside(c,side),kind+" walked through the fence")
  dismiss()
  await clean()

# Open the gate and it comes, by the gate. On open ground it catches up
func out_again():
 for kind in pets.FOOD:
  var side=12. if kind=="ambermaw" else 10.
  for behind in [false,true]:
   await yard(side,"pair" if kind=="ambermaw" else "single")
   t.place(outward(13.),middle)
   await swing(true)
   # Called from the far side of the pen, it has to go away from you first
   t.place(outward(-side*.5-6.) if behind else outward(side*.5+7.),middle)
   var c=pet(kind,outward(-1.))
   await t.beat(2)
   var near=pets.KEEP[kind][0]+.7
   var secs=go(c,func(): return c.position.distance_to(g.pos)<near and pets.beside(c,g.pos),30.,300.)
   assert(secs>=0. and not inside(c,side),"%s stayed in, %s"%[kind,c.position-middle])
   # With the gate open one told to stay keeps to its spot
   if not behind:
    c.position=outward(-1.)
    pets.settle(c)
    t.place(outward(side*.5+7.),middle)
    go(c,func():
     assert(c.position.distance_to(c.anchor)<pets.PATCH+1.2,"%s wandered off"%kind)
     return false,40.,300.)
    pets.order(c)
    t.place(outward(side*.5+80.),middle)
    for i in 5: t.step(300.)
    assert(c.position.distance_to(g.pos)<14. and not c.stays,kind+" was left behind")
   dismiss()
   await clean()
 # All of them at once, all over the place, and nobody stands inside anybody
 var o=field()
 t.place(g.world.ground(o.x,o.z+4.),o)
 var three=[]
 for kind in pets.FOOD: three.append(pet(kind,g.world.ground(o.x+three.size()*2.5,o.z-4.)))
 await t.beat(2)
 for i in 900:
  t.place(g.world.ground(o.x+5.*sin(i*.012),o.z+4.+4.*cos(i*.017)),o)
  t.step(300.)
 for i in 90: t.step(300.)
 for c in three:
  assert(c.position.distance_to(g.pos)<9.,c.kind+" lost you")
  for k in three:
   if k!=c: assert(c.position.distance_to(k.position)>minf(.5,pets.WIDE[c.kind]+pets.WIDE[k.kind]-.12),"%s stands in %s"%[c.kind,k.kind])
 dismiss()

# A wild one at the fence: never through it, round by the gate if there is one, and it has no way to your animals
func prowlers():
 await yard(10.)
 t.place(outward(-1.),outward(8.))
 var c=b.spawn("grimmaw",outward(20.))
 c.state="stalk"
 for i in 900:
  g.combat.health=60.
  g.combat.dodging=9.
  t.step(1500.)
  assert(not inside(c,10.),"A Grimmaw came through the fence")
 b.clear_wild()
 await swing(true)
 c=b.spawn("grimmaw",outward(-20.))
 c.state="stalk"
 assert(go(c,func(): return inside(c,10.),20.)>=0.,"It couldn't find the gate, %s"%c.state)
 b.clear_wild()
 await clean()

func wooed():
 var at=field()
 for kind in ["shardback","ambermaw"]:
  g.food.pantry.emberroot=0
  g.inventory.subtract(g.inventory.slots,"resin",99)
  g.inventory.publish()
  var c
  for day in 3:
   g.elapsed=g.Clock.DAY*(20+day)+300.
   t.hush()
   b.clear_wild()
   t.place(g.world.ground(at.x,at.z+(2.6 if kind=="ambermaw" else 1.6)),at)
   c=b.spawn(kind,g.world.ground(at.x,at.z))
   pets.again(c)
   assert(c.known==(day>0),"%s day %d"%[kind,day])
   assert(b.prompt(c)=="" and not b.interact(c),"It should have to be helpless first")
   c.state="stagger"
   c.t=3.
   assert(b.prompt(c)==pets.NONE[kind] and not b.interact(c))
   if kind=="shardback": g.food.pantry.emberroot=2
   else: g.inventory.give("resin",2)
   assert(b.prompt(c).begins_with("E    Offer") and b.interact(c),b.prompt(c))
   assert(pets.larder(kind)==1 and (b.prompt(c)=="" or c.pet),"Twice in one day")
   if day==2: break
   assert(pets.bonds[kind].feeds==day+1 and not c.pet)
   # It is done with you for today, until you hit it
   t.place(g.world.ground(at.x,at.z+2.8),at)
   for i in 240: t.step(300.)
   assert(c.state not in ["warn","alert","stalk"],"It forgot already, "+c.state)
   b.hurt(c,1.,"spear")
   assert(not c.fed)
   # Half won over is saved
   var d=JSON.parse_string(JSON.stringify(b.serialize()))
   b.deserialize(d)
   assert(pets.bonds[kind].feeds==day+1 and pets.bonds[kind].last==20+day and pets.bonds[kind].who==null)
   if kind=="shardback": g.food.pantry.emberroot=0
   else: g.inventory.pay({"resin":1},"",0,true)
  assert(c.pet and pets.bonds[kind].who==c and g.mode=="name")
  await g.shot("Naming "+kind)
  for ch in "Pebble":
   var e=InputEventKey.new()
   e.pressed=true
   e.unicode=ch.unicode_at(0)
   b.name_key(e)
  var enter=InputEventKey.new()
  enter.pressed=true
  enter.keycode=KEY_ENTER
  b.name_key(enter)
  assert(pets.title(c)=="Pebble" and g.mode=="play" and pets.meeting==null)
  b.hurt(c,500.)
  assert(c.hp==c.max_hp and b.on_path(c.position+Vector3(0,1,5),c.position+Vector3(0,1,-5))==null)
  # Its wild cousins let you be while it is with you
  var wild=b.spawn(kind,g.world.ground(at.x+3.,at.z+4.))
  if kind=="shardback":
   wild.home={"rock":wild.position,"of":null,"at":wild.position}
   wild.state="dig"
   assert(b.shards.herd()==[wild])
   for i in 60:
    b.shards.mined(wild.position)
    t.step(300.)
   assert(wild.state!="warn")
  else:
   assert(b.life.maw.bull()==wild and b.life.maw.friendly(wild))
   # Resin is its armor, and you grow it back by hand
   wild.state="gone"
   t.step(300.)
   c.wind=0.
   g.inventory.give("resin",3)
   for i in 3:
    b.pat_wait=0.
    assert(b.prompt(c).begins_with("E    Feed") and b.interact(c))
   assert(c.wind==100. and b.prompt(c).begins_with("E    Pat"))
  # And it still won't take a second one
  wild=b.spawn(kind,g.world.ground(at.x+8.,at.z))
  wild.state="stagger"
  assert(b.prompt(wild)=="")
  # Lose the one with the stripe before it is yours and you start again
  dismiss()
  c=b.spawn(kind,g.world.ground(at.x,at.z))
  pets.bonds[kind].feeds=2
  b.mark(c)
  b.hurt(c,9999.,"spear")
  assert(c.state=="dead" and pets.bonds[kind].feeds==0)
  b.clear_wild()

func reload():
 var o=field()
 t.place(g.world.ground(o.x,o.z+3.),o)
 var three=[]
 for kind in pets.FOOD:
  var c=pet(kind,g.world.ground(o.x+three.size()*4.-4.,o.z-2.),"Mister "+kind.left(4))
  three.append(c)
 pets.settle(three[0])
 pets.settle(three[2])
 three[2].wind=34.
 var d=JSON.stringify(b.serialize())
 var where=three.map(func(c): return c.position)
 b.deserialize(JSON.parse_string(d))
 assert(JSON.stringify(b.serialize())==d,"Pets did not come back the same")
 await t.beat(2)
 var again=pets.all()
 assert(again.size()==4 and b.companion==again[0] and again.map(func(c): return c.stays)==[true,false,true,false] and again[2].wind==34.)
 for i in again.size(): assert(again[i].position.distance_to(where[i])<.02 and pets.title(again[i]).begins_with("Mister"))
 # Saved before any of this: one Grimmaw, at your side, and it follows
 var old=JSON.parse_string(d)
 old.erase("pets")
 old.bonded=true
 old.name="Biscuit"
 b.deserialize(old)
 assert(pets.all().size()==1 and b.companion.position.distance_to(g.pos)<4. and not b.companion.stays and b.pet_name=="Biscuit")
 # Nonsense in the file loses the animal, not the game
 old.bonded=false
 old.pets={"kept":[4,{"kind":"strider"},{"kind":"shardback","x":"no"}],"wooed":{"ambermaw":[1]},"told":3}
 b.deserialize(old)
 assert(pets.all().is_empty())
 dismiss()

# A trough in the pen feeds whoever you left there, once a day, and it is worth something
# All of them at one trough, and nobody goes hungry or stands in anybody else
func crowd():
 var y=g.yard
 for turn_ in 3:
  await clean()
  dismiss()
  await yard(12.,"pair")
  var rec=g.builder.place_piece("feeding_trough",middle,turned+turn_*.8)
  made.append(rec)
  rec.feed={"haunch":1,"emberroot":2,"resin":1}
  t.place(outward(11.),middle)
  var at={"grimmaw":Vector3(3.6,0,-2.6),"shardback":Vector3(-3.4,0,2.8),"ambermaw":Vector3(-1.6,0,-3.9),"weatherjack":Vector3(3.2,0,2.6)}
  for kind in at:
   var c=pet(kind,g.world.ground(middle.x+at[kind].x,middle.z+at[kind].z))
   pets.settle(c)
  await t.beat(2)
  var secs=0.
  while y.held_in(rec)>0 and secs<45.:
   t.step(300.)
   y.tick(DT)
   secs+=DT
   for kind in at:
    if pets.bonds[kind].dine<=0.: continue
    for other in at:
     if other!=kind: assert(y.flat(pets.bonds[kind].who.position-pets.bonds[other].who.position).length()>y.BROAD[kind]+.1,kind+" ate inside "+other)
  assert(at.keys().all(func(kind): return pets.bonds[kind].fed>g.elapsed),str(at.keys().map(func(kind): return [kind,pets.bonds[kind].fed>0.,pets.bonds[kind].who.position-middle,pets.bonds[kind].who.state])))
  print("Trough: all of them had eaten after ",snappedf(secs,.1)," s")
func troughs():
 var y=g.yard
 for kind in pets.FOOD:
  await clean()
  dismiss()
  var side=12. if kind=="ambermaw" else 10.
  await yard(side,"pair" if kind=="ambermaw" else "single")
  var rec=g.builder.place_piece("feeding_trough",middle+Vector3(-2.6,0,-2.2).rotated(Vector3.UP,turned),turned)
  made.append(rec)
  t.place(outward(6.5 if kind=="ambermaw" else 5.6),middle)
  var c=pet(kind,middle)
  assert(g.builder.locked(g.builder.piece_def("feeding_trough"))=="")
  await t.beat(3)
  pets.order(c)
  var bond=pets.bonds[kind]
  var id=pets.FOOD[kind]
  # Nothing in it, nothing happens
  for i in 60:
   t.step(300.)
   y.tick(DT)
  assert(bond.fed==0. and not y.well(c) and bond.dish==null)
  y.target=rec
  var had=y.carried(id)
  g.inventory.give(id,7)
  assert(y.use() and rec.feed[id]==y.HOLDS and y.carried(id)==had+7-y.HOLDS and rec.node.get_node("Feed").get_child_count()==3)
  if y.carried(id)>0: assert(not y.use())
  var secs=0.
  while bond.fed==0. and secs<45.:
   t.step(300.)
   y.tick(DT)
   secs+=DT
   assert(inside(c,side))
  assert(bond.fed>g.elapsed and rec.feed[id]==y.HOLDS-1 and y.well(c),kind+" never ate, "+c.state)
  assert(y.flat(c.position-rec.pos).length()<pets.NOSE[kind]+1.3,kind+" ate from across the pen")
  t.step(300.)
  assert(c.state==("munch" if kind in ["shardback","weatherjack"] else "eat"),c.state)
  print("Trough: ",kind," ate after ",snappedf(secs,.1)," s")
  # Once a day and no more
  for i in 300:
   t.step(300.)
   y.tick(DT)
  assert(rec.feed[id]==y.HOLDS-1 and bond.dine<=0. and bond.dish==null and inside(c,side))
  match kind:
   "grimmaw":
    c.position=middle
    c.anchor=middle
    var foe=b.spawn("grimmaw",g.world.ground(middle.x+13.,middle.z))
    foe.state="stalk"
    var barred=b.life.trails.pen(c.position)!=null
    assert(barred and pets.trouble(c)==null)
    # Without the fence, thirteen metres off is its business only when it has eaten
    for m in made.duplicate():
     if m!=rec:
      g.builder.remove_piece(m)
      made.erase(m)
    await t.beat(2)
    assert(pets.trouble(c)==foe)
    var till=bond.fed
    bond.fed=0.
    assert(pets.trouble(c)==null)
    bond.fed=till
   "weatherjack":
    # Fed, it hears twice as far
    var foe=b.spawn("grimmaw",g.world.ground(c.position.x+45.,c.position.z))
    foe.state="stalk"
    foe.position=c.position+Vector3(45.,0,0)
    t.place(c.position+Vector3(3.,0,0),c.position)
    b.flats.jack.said.clear()
    g.message=""
    b.flats.jack.warns(c)
    assert(pets.title(c) in g.message,g.message)
    var till=bond.fed
    bond.fed=0.
    b.flats.jack.said.clear()
    g.message=""
    b.flats.jack.warns(c)
    assert(g.message=="",g.message)
    bond.fed=till
    b.clear_wild()
   "shardback":
    bond.gift=-1
    c.quiet=10.
    var n=[y.carried("emberroot"),g.inventory.total(g.inventory.slots,"stone")]
    pets.digs(c,6.)
    var got=[y.carried("emberroot")-n[0],g.inventory.total(g.inventory.slots,"stone")-n[1]]
    assert(got in [[2,0],[0,6]],str(got))
   "ambermaw":
    bond.gift=-1
    var n=y.carried("resin")
    t.place(c.position+Vector3(5.,0,0),c.position)
    c.state="roam"
    y.beat=0.
    y.tick(DT)
    assert(y.carried("resin")==n+3)
    y.beat=0.
    y.tick(DT)
    assert(y.carried("resin")==n+3)
  # Kept in a save, food and appetite both
  var row=JSON.parse_string(JSON.stringify(pets.serialize()))
  var kept=row.kept.filter(func(r): return r.kind==kind)[0]
  assert(absf(kept.fed-bond.fed)<.1)
  assert(JSON.parse_string(JSON.stringify(y.pack(rec))).feed[id]==float(rec.feed[id]))
  # A day later it is hungry again, wherever you are
  t.place(g.world.ground(middle.x*.2,middle.z*.2+20.))
  bond.fed=g.elapsed-1.
  y.beat=0.
  y.tick(DT)
  assert(rec.feed[id]==y.HOLDS-2 and y.well(c))
  # The bag gets back what is left
  var before=y.carried(id)
  y.target=rec
  y.turn()
  assert(y.carried(id)==before+y.HOLDS-2 and y.held_in(rec)==0)
  pets.order(c)
  assert(not y.well(c))
 await crowd()
 dismiss()
 print("PASS Feeding Trough: each pet walks over, eats once a day, and does more for it")
