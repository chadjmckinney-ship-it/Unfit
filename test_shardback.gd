extends "res://test_creatures.gd"
# Every rule a Shardback lives by, played through the same calls the game makes. Run from landing.gd verify().
var b
var s
var at
var way

func daylight(clock=300.): step(clock)
# Open ground: a strip with nothing on it, away from the wreck. Returns its near end; way points along it.
func clearing(long=26.):
 for i in 4000:
  var a=float(i)*2.399
  var p=g.world.ground(cos(a)*(24.+i*.03),sin(a)*(24.+i*.03))
  if p.distance_to(g.WRECK_POS)<s.WRECK+8.: continue
  for k in 8:
   var d=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/8.)
   var good=true
   for m in range(-2,int(long)):
    var q=p+d*m
    for side in [-1.5,0.,1.5]:
     var r=q+d.cross(Vector3.UP)*side
     if not b.clear_at(r,.9) or g.world.margin(Vector2(r.x,r.z))<4. or absf(g.world.height(r.x,r.z)-g.world.height((r+d).x,(r+d).z))>.35: good=false
    if q.distance_to(g.WRECK_POS)<s.WRECK+1. or b.heater_near(q,12.) or g.builder.pieces.any(func(o): return o.pos.distance_to(q)<4.): good=false
    if not good: break
   if good: return [p,d]
 return []
func along(m,side=0.):
 var q=at+way*m+way.cross(Vector3.UP)*side
 return g.world.ground(q.x,q.z)
# One Shardback m metres up the strip, with the player at the near end looking at it
func meet(m,state="dig"):
 b.clear_wild()
 s.day=int(g.elapsed/g.Clock.DAY)
 s.killed=s.COUNT
 var c=b.spawn("shardback",along(m))
 c.home={"rock":along(m+1.),"of":null,"at":c.position}
 c.state=state
 c.t=5.
 b.turn(c,-way,1.,20.)
 place(along(0.),c.position)
 g.combat.health=60.
 g.combat.blocking=false
 g.combat.lowered=9.
 g.combat.guard_age=99.
 g.combat.dodging=0.
 g.combat.dodge_wait=0.
 g.combat.shove=Vector3.ZERO
 g.stamina=100.
 g.combat.taught=true
 await beat(2)
 return c
func act(secs,each=null):
 for i in int(secs/DT):
  if each!=null: each.call()
  daylight()
  g.combat.tick(DT)
  g.combat.guard(DT)
func until(c,states,secs=12.,each=null):
 for i in int(secs/DT):
  if c.state in states: return i*DT
  if each!=null: each.call()
  daylight()
  g.combat.tick(DT)
 return -1.
func arm(on):
 g.gear.erase("spear")
 g.gear.erase("sling")
 # Spare weapons now live in pack slots. This fixture restores them after the test.
 for id in ["spear","sling"]: g.inventory.subtract(g.inventory.slots,id,1)
 if on: g.gear.spear=true
 g.combat.held=1 if on else 0

func run(game,home):
 g=game
 b=g.creatures
 s=b.shards
 var was=[g.elapsed,g.last_day_num,g.gear.duplicate(),g.bag.duplicate(),g.food.pantry.duplicate(),g.pos,g.yaw,g.combat.held,g.warmth,g.stamina,g.combat.taught,g.recoveries,g.inventory.slots.duplicate(true)]
 var pet=b.companion
 b.all.erase(pet)
 b.companion=null
 b.clear_wild()
 g.mode="play"
 g.diagnostic=true
 for id in ["cutter_mk2","hide_vest"]: g.gear.erase(id)
 g.elapsed=g.Clock.DAY*5.
 hush()
 homes()
 var found=clearing()
 assert(found.size()==2,"No open ground to test on")
 at=found[0]
 way=found[1]
 await temper()
 await fight()
 await damage()
 await company()
 await quits()
 await loot()
 await shell()
 await mining()
 b.clear_wild()
 if pet: b.all.append(pet)
 b.companion=pet
 g.elapsed=was[0]
 g.last_day_num=was[1]
 g.gear=was[2]
 g.bag=was[3]
 g.food.pantry.merge(was[4],true)
 g.inventory.slots.assign(was[12])
 g.inventory.publish()
 g.set_player_pos(was[5])
 g.yaw=was[6]
 g.combat.held=was[7]
 g.combat.health=g.combat.max_health()
 g.combat.taught=was[10]
 g.warmth=was[8]
 g.stamina=was[9]
 assert(g.recoveries==was[11],"A Shardback knocked the player out")
 g.update_camera()
 s.day=-1
 s.killed=0
 hush()
 await beat()
 print("PASS Shardbacks: homes, warning, roll, block, parry, dodge, plates, company, retreat, sleep, shell, guard, mining and save")

# Three a day, each by its own boulder, never on your doorstep
func homes():
 for day in range(20,32):
  b.clear_wild()
  place(g.world.ground(0.,-6.))
  g.elapsed=g.Clock.DAY*day
  b.herd_day=day
  b.herd_wait=INF
  b.roam_wait=INF
  step(100.)
  var three=s.herd()
  assert(three.size()==s.COUNT,"Day %d has %d Shardbacks"%[day,three.size()])
  for c in three:
   assert(c.position.distance_to(g.WRECK_POS)>=s.WRECK and b.heater_near(c.position,s.HEARTH)==null)
   assert(g.world.harvestables.any(func(r): return r.kind=="rock" and not r.taken and r.pos.distance_to(c.position)<3.),"No boulder near it")
   assert(three.all(func(o): return o==c or o.position.distance_to(c.position)>8.),"Bunched up")
  # Left alone they stay by it, and out of the scenery
  if day<23:
   place(g.world.ground(0.,30.) if day==21 else g.world.ground(0.,-6.))
   for i in 900: step(100.+i*DT)
   for c in three:
    assert(c.state in ["dig","warn","walk"],"Wandered into "+c.state)
    if c.state=="dig": assert(c.position.distance_to(c.home.rock)<4.5 and b.clear_at(c.position,.3),"Strayed %.1f m"%c.position.distance_to(c.home.rock))
 # Killed ones are not replaced until tomorrow
 var dead=s.herd()[0]
 b.hurt(dead,999.)
 for i in 300: step(200.)
 assert(s.herd().size()==s.COUNT-1)
 # Its boulder gone, it finds another
 var c=s.herd()[0]
 var old=c.home.of
 place(g.world.ground(0.,-6.))
 old.taken=true
 for i in 1500:
  step(200.)
  if c.state=="dig" and c.home and c.home.of!=old: break
 assert(c.state=="dig" and c.home.of!=old and c.position.distance_to(c.home.rock)<4.,"Still at a mined-out boulder "+c.state)
 old.taken=false
 # With every boulder gone they go to the emberroot, and dusk curls them up
 b.clear_wild()
 var rocks=g.world.harvestables.filter(func(r): return r.kind=="rock" and not r.taken)
 for r in rocks: r.taken=true
 g.elapsed=g.Clock.DAY*33.
 b.herd_day=33
 step(100.)
 assert(not s.herd().is_empty() and s.herd().all(func(o): return o.home.of.has("plant") and o.home.of.type==4),"Not at the emberroot")
 for r in rocks: r.taken=false
 place(g.world.ground(0.,60.))
 for i in 60: b.shards.run(s.herd()[0],DT,true)
 assert(s.herd()[0].state=="sleep")
 b.clear_wild()

# Warned first, and only the determined get rolled at
func temper():
 arm(false)
 var c=await meet(8.)
 # With nothing to fight with, it only complains
 var most=0
 act(9.,func(): s.mined(along(0.)))
 assert(c.state=="warn" and g.combat.health==60.,"Attacked an unarmed miner: "+c.state)
 act(6.)
 assert(c.state=="dig","Never calmed down: "+c.state)
 arm(true)
 # The boulder you were on is free: it stamps, you stop, it lets it go
 act(1.35,func(): s.mined(along(0.)))
 assert(c.state=="warn","State %s heard %s"%[c.state,c.heard])
 var calm=until(c,["dig"],8.)
 assert(calm>2.5 and calm<5.2 and g.combat.health==60.,"Calmed after "+str(calm))
 # Out of earshot it does not care
 c=await meet(s.HEARS+1.)
 act(4.,func(): s.mined(along(0.)))
 assert(c.state=="dig")
 # Keep mining and it comes, but never sooner than two stamps and a curl
 c=await meet(8.)
 var start=until(c,["roll"],9.,func(): s.mined(along(0.)))
 assert(start>=s.STAMP+s.ENOUGH+s.CURL-.05 and start<3.,"First roll after "+str(start))
 # Walking up to it is not forgiven
 c=await meet(2.5)
 daylight()
 assert(c.state=="warn" and c.sure)
 place(along(-2.),c.position)
 assert(until(c,["roll"],8.)>=0.,"Forgave a trespasser "+c.state)
 # Nor is hitting it
 c=await meet(9.)
 b.hurt(c,10.,"sling")
 assert(until(c,["roll"],8.)>=0. and c.hp==20.)

# What each answer to a roll gets you
func fight():
 # Nothing: all of it and a shove
 var c=await meet(7.,"stalk")
 c.t=0.
 var from=g.pos
 assert(until(c,["recover"],8.)>=0.,"Never landed one: "+c.state)
 assert(g.combat.health==60.-s.HIT,"Hit for "+str(60.-g.combat.health))
 act(.6)
 assert(g.pos.distance_to(from)>.7 and g.pos.distance_to(from)<2.5,"Shoved %.2f m"%g.pos.distance_to(from))
 # Block: a quarter of it, 10 stamina, and it is on its back a while
 c=await meet(7.,"stalk")
 c.t=0.
 g.combat.blocking=true
 g.combat.guard_age=1.
 g.combat.was_blocking=true
 until(c,["stagger"],8.,func():
  look(c.position)
  g.stamina=100.)
 assert(c.state=="stagger" and is_equal_approx(g.combat.health,60.-s.HIT*.25) and is_equal_approx(g.stamina,90.),"Block %s %s %s"%[c.state,g.combat.health,g.stamina])
 assert(absf(c.t-s.KNOCKED)<.1)
 g.combat.blocking=false
 var up=until(c,["stalk"],6.)
 assert(absf(up-s.KNOCKED)<.2,"Down "+str(up))
 # Parry: nothing lost, longer on its back
 c=await meet(7.,"stalk")
 c.t=0.
 until(c,["stagger"],8.,func():
  look(c.position)
  var near=c.state=="roll" and c.position.distance_to(g.pos)<2.
  if near and not g.combat.blocking:
   g.combat.blocking=true
   g.combat.lowered=9.)
 assert(c.state=="stagger" and g.combat.health==60. and absf(c.t-s.FLIPPED)<.1,"Parry %s %s %.2f"%[c.state,g.combat.health,c.t])
 g.combat.blocking=false
 # Dodge: it goes by, and staggers about
 c=await meet(6.,"stalk")
 c.t=0.
 until(c,["dizzy"],8.,func():
  if c.state=="roll" and c.position.distance_to(g.pos)<2.2 and g.combat.dodging<=0.:
   g.combat.dodge(way.cross(Vector3.UP))
  if g.combat.dodging>0.: place(g.pos+g.combat.dodge_dir*g.combat.DODGE_SPEED*DT,c.position))
 assert(c.state=="dizzy" and g.combat.health==60.,"Dodge %s %s"%[c.state,g.combat.health])
 assert((c.position-along(0.)).dot(-way)>.5,"It never got past")
 # Dodge with a boulder behind you and it does the work itself
 c=await meet(6.,"stalk")
 c.t=0.
 var rock=along(-1.6)
 g.world.blockers.append(Vector3(rock.x,.6,rock.z))
 until(c,["stagger"],8.,func():
  if c.state=="roll" and c.position.distance_to(g.pos)<2.2 and g.combat.dodging<=0.: g.combat.dodge(way.cross(Vector3.UP))
  if g.combat.dodging>0.: place(g.pos+g.combat.dodge_dir*g.combat.DODGE_SPEED*DT,c.position))
 assert(c.state=="stagger" and g.combat.health==60. and absf(c.t-s.FLIPPED)<.1,"Boulder %s %s"%[c.state,g.combat.health])
 g.world.blockers.pop_back()
 # Four rolls and it lies down
 c=await meet(7.,"stalk")
 c.t=0.
 var rolls=[0,""]
 until(c,["winded"],60.,func():
  if c.state=="roll" and rolls[1]!="roll": rolls[0]+=1
  rolls[1]=c.state
  g.combat.health=60.
  c.bored=0.
  if c.state=="stalk": c.position=along(7.)
  place(along(0.),c.position))
 assert(c.state=="winded" and rolls[0]==4,"Winded after %d rolls, %s"%[rolls[0],c.state])

func blows(kind,state):
 var c=await meet(3.,state)
 c.t=99.
 var n=0
 while c.state!="dead" and n<20:
  b.hurt(c,g.combat.SPEAR_DAMAGE if kind=="spear" else 10.,kind)
  if c.state!="dead": c.state=state
  n+=1
 return n
func damage():
 assert(await blows("spear","stalk")==4 and await blows("sling","stalk")==5 and await blows("spear","stagger")==1,"Plates")
 # A real thrust reaches something this low, and so does a real stone
 var c=await meet(2.2,"stagger")
 c.t=9.
 g.combat.held=1
 g.combat.cooldown=0.
 assert(g.combat.attack() and g.combat.land()==c and c.state=="dead","A thrust missed it")
 c=await meet(6.,"dizzy")
 c.t=9.
 var eye=g.pos+Vector3.UP*1.66
 var to=c.position+Vector3.UP*.3-eye
 assert(b.on_path(eye,eye+to*1.2)==c and b.on_path(eye,eye+to.rotated(Vector3.UP,.25)*1.2)==null,"Stone")

# One rolls at a time, two at most have it in for you
func company():
 var c=await meet(7.)
 var o=b.spawn("shardback",along(9.,5.))
 var e=b.spawn("shardback",along(9.,-5.))
 for x in [o,e]:
  x.home={"rock":x.position+way,"of":null,"at":x.position}
  x.state="dig"
 var worst=[0,0]
 act(25.,func():
  s.mined(along(3.))
  g.combat.health=60.
  for x in [c,o,e]: x.bored=0.
  place(along(0.),c.position)
  worst[0]=maxi(worst[0],s.herd().filter(func(x): return x.state in ["curl","roll"]).size())
  worst[1]=maxi(worst[1],s.fighting().size()))
 assert(worst==[1,2],"Rolling, fighting: "+str(worst))

func quits():
 # Out of reach
 var c=await meet(7.,"stalk")
 place(along(7.)-way*(s.LEASH+1.),c.position)
 daylight()
 assert(c.state=="walk")
 assert(until(c,["dig"],20.)>=0. and c.position.distance_to(c.home.at)<1.,"Never went home")
 # Up against the wreck
 c=await meet(7.,"stalk")
 g.set_player_pos(g.world.ground(g.WRECK_POS.x+3.,g.WRECK_POS.z))
 assert(s.haven(g.pos))
 c.position=g.pos+Vector3(8,0,0)
 daylight()
 assert(c.state=="walk")
 # Beside a heater, and on Core ground
 assert(not s.allowed(g.WRECK_POS+Vector3(s.WRECK-1.,0,0)))
 for h in g.builder.pieces:
  if h.id=="heater": assert(not s.allowed(h.pos+Vector3(s.HEARTH-1.,0,0)) and s.haven(h.pos))
 # Asleep it ignores you until you are on top of it, or mining
 c=await meet(4.,"sleep")
 for i in 60: s.run(c,DT,true)
 assert(c.state=="sleep")
 s.mined(along(0.))
 s.run(c,DT,true)
 assert(c.state=="warn","State %s heard %s"%[c.state,c.heard])
 c=await meet(1.2,"sleep")
 s.run(c,DT,true)
 assert(c.state=="warn","State %s heard %s"%[c.state,c.heard])
 c=await meet(6.,"sleep")
 daylight()
 assert(c.state=="dig")

func loot():
 for kind in ["spear","sling"]:
  g.bag=[0,0,0,0,0,0]
  g.food.pantry.shardback_meat=0
  g.inventory.slots.fill(null)
  g.inventory.publish()
  var c=await meet(1.6,"stagger")
  c.t=9.
  while c.state!="dead": b.hurt(c,10.,kind)
  place(along(0.),c.position)
  g.find_target()
  assert(g.carcass==c and g.prompt=="HOLD E    Take the shell",g.prompt)
  for i in 80: b.cut(DT,true)
  assert(c.cuts==0)
  for i in 15: b.cut(DT,true)
  assert(c.cuts==1 and g.inventory.stash("shell_plate")==2 and g.bag[5]==0,"Shell "+str(g.inventory.stash("shell_plate")))
  assert(b.carcass_prompt(c)=="HOLD E    Butcher the Shardback")
  # A half-worked body survives a save
  var kept=JSON.stringify(b.serialize())
  b.deserialize(JSON.parse_string(kept))
  assert(JSON.stringify(b.serialize())==kept and b.all.size()==1 and b.all[0].cuts==1,kept)
  await beat(2)
  g.find_target()
  for i in 95: b.cut(DT,true)
  assert(b.all[0].cuts==2 and g.food.pantry.shardback_meat==1 and g.inventory.stash("shell_plate")==2)
 # No room: it waits at your feet
 for i in g.inventory.slots.size(): g.inventory.slots[i]=["timber",50]
 g.inventory.publish()
 var bags=g.inventory.drops.size()
 g.inventory.give("shell_plate",2)
 assert(g.inventory.drops.size()==bags+1 and g.inventory.total(g.inventory.drops[-1].stock,"shell_plate")==2)
 g.inventory.drops[-1].stock.fill(null)
 g.inventory.tidy()
 g.inventory.slots.fill(null)
 g.inventory.publish()

# Twelve plates make a guard, and a guard makes a better block
func shell():
 b.clear_wild()
 g.gear.erase("shell_guard")
 var i=g.RECIPES.find_custom(func(r): return r.id=="shell_guard")
 g.bag=[0,0,8,0,0,6]
 g.inventory.sync()
 g.inventory.give("shell_plate",11)
 assert(not g.can_craft(g.RECIPES[i]) and not g.craft_recipe(i))
 g.inventory.give("shell_plate",1)
 assert(g.craft_recipe(i),"%s %s"%[g.message,g.inventory.stash("shell_plate")])
 assert(g.has_gear("shell_guard") and g.inventory.stash("shell_plate")==0 and g.bag==[0,0,0,0,0,0],"Guard cost "+str(g.bag))
 place(along(0.),along(5.))
 for on in [true,false]:
  if not on: assert(g.inventory.unwear("shell_guard") and g.inventory.has_item("shell_guard"))
  g.combat.health=60.
  g.stamina=50.
  g.combat.blocking=true
  g.combat.guard_age=1.
  assert(g.combat.take(20.,along(3.))=="blocked")
  assert(is_equal_approx(g.combat.health,58. if on else 55.) and is_equal_approx(g.stamina,45. if on else 40.),"Guard %s %s"%[g.combat.health,g.stamina])
 g.combat.blocking=false
 # Slots survive a save, and nothing else may claim to be a plate
 g.inventory.give("shell_plate",20)
 assert(g.inventory.valid_slots(JSON.parse_string(JSON.stringify(g.inventory.slots)),g.inventory.slots.size(),"pack"))
 assert(not g.inventory.valid_slots([["shell_plate",21]],1,"pack") and not g.inventory.valid_slots([["shell_plate",1]],1,"cupboard"))

# The real cutter on a real boulder
func mining():
 arm(true)
 g.combat.held=0
 b.clear_wild()
 hush()
 var rock=null
 for r in g.world.harvestables:
  if r.kind!="rock" or r.taken or r.pos.distance_to(g.WRECK_POS)<s.WRECK+4.: continue
  for k in 16:
   var d=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/16.)
   if b.clear_at(r.pos-d*2.4,.4) and b.clear_at(r.pos+d*5.,.6) and s.allowed(r.pos+d*5.):
    place(g.world.ground((r.pos-d*2.4).x,(r.pos-d*2.4).z),r.pos)
    g.pitch=-.4
    g.update_camera()
    await beat(2)
    g.find_harvest()
    if g.harvest_target==r:
     rock=[r,d]
     break
  if rock: break
 assert(rock!=null,"No boulder in reach")
 var q=rock[0].pos+rock[1]*5.
 var c=b.spawn("shardback",g.world.ground(q.x,q.z))
 c.home={"rock":c.position,"of":null,"at":c.position}
 c.state="dig"
 var key=InputEventKey.new()
 key.physical_keycode=KEY_E
 key.keycode=KEY_E
 key.pressed=true
 Input.parse_input_event(key)
 Input.flush_buffered_events()
 g.find_target()
 g.find_harvest()
 g.beast=null
 g.target=null
 g.update_harvest(DT)
 var heard=c.heard
 key=key.duplicate()
 key.pressed=false
 Input.parse_input_event(key)
 Input.flush_buffered_events()
 g.harvest_progress=0.
 g.beam.visible=false
 assert(heard==0.,"It never heard the cutter %s %s %s"%[g.harvest_target,g.combat.held,heard])
 # The next frame it looks up
 step(100.)
 assert(c.state=="warn","State %s heard %s"%[c.state,c.heard])
