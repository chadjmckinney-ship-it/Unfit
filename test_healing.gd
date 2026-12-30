extends RefCounted
# Bandages, the health drink, slower free healing, a rested morning and the comfort score.
const DT=1./60.
var g
var c
var h
var inv
var f
func hurt(to=20.):
 c.health=to
 c.since_hit=0.
 c.venom=0.
 h.reset()
func run_for(secs):
 for i in roundi(secs/DT): c.tick(DT)
func near(a,b,by=.6): return absf(a-b)<=by
func have(id): return inv.total(inv.slots,id)
func add(id,p,turn=0.): return g.builder.place_piece(id,p,turn)

func run(game):
 g=game
 assert(g.save_game())
 var original=g.records.read_slot(g.save_path)
 g.mode="play"
 g.building=false
 g.creatures.clear_wild()
 g.creatures.working=false
 g.trip.active_until=0.
 bind()
 g.food.active.clear()
 g.food.drinks.clear()
 g.comfort.reset()
 inv.slots.fill(null)
 inv.publish()
 making()
 bandage()
 drink()
 waits_and_saves()
 free_healing()
 g.mode="play"
 comfort()
 rested()
 ground()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Healing: bandage, drink, waits, dodging, slower free healing, comfort of 8, rested until dawn, saves")

func bind():
 c=g.combat
 h=g.healing
 inv=g.inventory
 f=g.food

func making():
 var i=g.RECIPES.find_custom(func(r): return r.id=="bandage")
 assert(i>=0 and g.shut(g.RECIPES[i])=="" and not g.owned(g.RECIPES[i]))
 assert(not g.can_craft(g.RECIPES[i]))
 inv.give("hide",4)
 inv.give("silk_reed",8)
 inv.hotbar=inv.DEFAULT_BAR.duplicate()
 assert(g.craft_recipe(i) and have("bandage")==3 and have("hide")==2 and have("silk_reed")==4)
 assert(g.belt.key("bandage")=="C" and g.message.contains("when you are hurt"))
 # Never "already crafted": you can keep making them
 assert(g.craft_recipe(i) and have("bandage")==6 and f.pantry.bandage==6)
 inv.give("bandage",6)
 assert(inv.slots.count(["bandage",10])==1 and have("bandage")==12)
 assert(inv.accepts("chest","bandage") and not inv.accepts("cupboard","bandage"))
 assert(f.RECIPES.outpost_range.has("health_drink") and not f.RECIPES.heater.has("health_drink"))
 for need in [["glowcap",3],["resin",2],["spore_powder",1]]: inv.give(need[0],need[1])
 assert(f.cook(f.def("health_drink"),"outpost_range") and have("health_drink")==1 and have("glowcap")==0 and have("resin")==0)
 inv.give("health_drink",6)
 assert(inv.slots.count(["health_drink",5])==1 and have("health_drink")==7)

func bandage():
 hurt()
 var was=have("bandage")
 assert(inv.use("bandage") and h.busy() and have("bandage")==was)
 assert(not c.attack() and not inv.use("bandage"))
 run_for(2.9)
 assert(h.busy() and c.health==20. and have("bandage")==was)
 # A hit does not break it
 c.take(1.,g.pos+Vector3.FORWARD)
 run_for(.2)
 assert(not h.busy() and have("bandage")==was-1)
 var from=c.health
 run_for(4.)
 assert(near(c.health,from+20.),str(c.health-from))
 run_for(4.5)
 assert(near(c.health,minf(c.max_health(),from+40.)) and h.mending<=0.)
 # The wait
 c.health=20.
 assert(h.wait("bandage")>50. and not inv.use("bandage") and g.message.begins_with("Next bandage"))
 run_for(52.)
 c.health=20.
 assert(h.wait("bandage")==0. and inv.use("bandage"))
 # Letting go keeps it, and starts no wait
 was=have("bandage")
 g.stamina=60.
 assert(c.dodge(Vector3.RIGHT) and not h.busy() and have("bandage")==was and h.wait("bandage")==0.)
 run_for(1.)
 var relay=g.strider.relay
 g.strider.relay=true
 for way in ["build","drive","cut"]:
  c.health=20.
  assert(inv.use("bandage"),way)
  if way=="build": g.building=true
  elif way=="drive": g.trip.active_until=g.elapsed+100.
  else: g.creatures.working=true
  c.tick(DT)
  assert(not h.busy() and have("bandage")==was,way)
  g.building=false
  g.trip.active_until=0.
  g.creatures.working=false
 g.strider.relay=relay
 # Not while whole
 c.health=c.max_health()
 assert(not inv.use("bandage") and g.message=="You are not hurt." and have("bandage")==was)
 # Half speed, whatever you hold down
 c.health=20.
 var speeds=[]
 for on in [false,true]:
  if on: assert(inv.use("bandage"))
  g.stamina=60.
  g.move_player(DT,g.aim,true)
  speeds.append(Vector2(g.player.velocity.x,g.player.velocity.z).length())
 assert(near(speeds[1]/speeds[0],2.25/7.6,.01) and g.stamina>=60.,str(speeds))
 h.cancel()
 # From the pack it closes the pack and gets on with it
 g.open_screen("pack")
 assert(inv.use("bandage") and g.mode=="play" and h.busy())
 h.cancel()

func drink():
 hurt()
 var was=have("health_drink")
 var cup=f.drinks.duplicate()
 var top=c.max_health()
 assert(inv.use("health_drink") and not h.busy() and c.health==minf(top,80.) and have("health_drink")==was-1 and f.drinks==cup)
 c.health=20.
 assert(not inv.use("health_drink") and h.wait("health_drink")>119. and g.message.contains("2:00"),g.message)
 # The two waits have nothing to do with each other, and neither cures venom
 c.poison(10.)
 assert(inv.use("bandage"))
 run_for(3.1)
 assert(h.mending>0. and c.venom>0.)

func waits_and_saves():
 var due=h.mending
 var left=h.wait("health_drink")
 assert(g.save_game())
 var data=g.records.read_slot(g.save_path)
 assert(g.load_game())
 bind()
 assert(near(h.mending,due,.1) and near(h.wait("health_drink"),left,.1) and h.wait("bandage")>0.)
 # A save from before any of this, and one that has been meddled with
 for bad in [null,5,{"mending":"x"},{"mending":-4,"rate":0.,"waits":{"bandage":9999.,"spear":4.,"health_drink":"no"}}]:
  h.deserialize(bad)
  assert(h.mending==0. and not h.busy() and h.wait("bandage")<=60. and not h.waits.has("spear") and not h.waits.has("health_drink"))
  g.comfort.deserialize(bad)
  assert(not g.comfort.rested())
 data.erase("healing")
 data.erase("comfort")
 assert(g.records.write_slot(g.save_path,data) and g.load_game())
 bind()
 assert(h.waits.is_empty() and g.comfort.bonus()==0.)

# Three quarters of a point a second, half of what it was
func free_healing():
 g.mode="play"
 f.active.clear()
 f.drinks.clear()
 g.set_player_pos(open_ground()+Vector3.UP*.05)
 assert(not g.comfort.homely())
 hurt()
 run_for(7.9)
 assert(c.health==20.)
 run_for(10.1)
 assert(near(c.health,27.5,.1),str(c.health))
 # Four times that sitting by a fire or a bed. Standing there does nothing
 var k=g.comfort
 for id in ["heater","bed"]:
  var rec=add(id,g.pos+Vector3(1.8,0,0))
  assert(k.homely() and not k.sitting,id)
  hurt()
  c.since_hit=20.
  run_for(2.)
  assert(near(c.health,21.5,.05),id)
  hurt()
  k.sit()
  assert(k.sitting,id)
  run_for(7.9)
  assert(c.health==20.,id)
  run_for(5.1)
  assert(near(c.health,35.,.4),"%s %.1f"%[id,c.health])
  assert(k.drop()>.7)
  # Whatever you do next gets you up
  for way in ["hit","walk","swing","block","dodge","build","key"]:
   k.stand()
   # Only combat runs here, so nothing brings him down from the hop of a dodge
   g.player.velocity=Vector3.ZERO
   hurt()
   c.since_hit=20.
   c.cooldown=0.
   c.dodge_wait=0.
   g.stamina=70.
   k.sit()
   run_for(.1)
   assert(k.sitting,way)
   match way:
    "hit": c.take(1.,g.pos+Vector3.FORWARD)
    "walk": g.move_player(DT,g.aim,false)
    "swing": c.swing=1.
    "block": c.blocking=true
    "dodge": c.dodge(Vector3.RIGHT)
    "build": g.building=true
    "key": k.sit()
   c.tick(DT)
   assert(not k.sitting,way)
   g.building=false
   c.blocking=false
   run_for(1.)
  # Not with a boss on you, whoever it is
  var states=[g.strider.state,g.mother.state,g.stormback.state]
  for boss in [[g.strider,"charge"],[g.mother,g.mother.FIGHTING[0]],[g.stormback,g.stormback.FIGHTING[0]]]:
   var held=boss[0].state
   k.sit()
   assert(k.sitting)
   boss[0].state=boss[1]
   c.tick(DT)
   assert(not k.sitting)
   k.sit()
   assert(not k.sitting and g.message=="Not in the middle of this.")
   boss[0].state=held
  assert(states==[g.strider.state,g.mother.state,g.stormback.state] and not k.boss())
  var from=g.pos
  g.set_player_pos(from+Vector3(-3.,0,0))
  k.sit()
  assert(not k.sitting)
  assert(not g.comfort.homely(),id)
  g.set_player_pos(from)
  g.builder.remove_piece(rec)
 assert(not g.comfort.homely())

func open_ground():
 var at=g.world.ground(-22.,14.)
 for x in range(-30,31,6):
  var p=g.world.ground(float(x),24.)
  if not g.builder.pieces.any(func(r): return r.pos.distance_to(p)<14.): at=p
 return at

func comfort():
 var k=g.comfort
 # Open ground, well away from anything built
 var at=open_ground()
 g.set_player_pos(at+Vector3.UP*.05)
 var before=k.look()
 assert(before.score==0 and before.lacks[0]=="add a roof",str(before))
 var mine=[]
 mine.append(add("bed",at))
 assert(k.look().score==1)
 mine.append(add("chair",at+Vector3(1.6,0,.6)))
 assert(k.look().score==2)
 # A second of the same is worth nothing
 mine.append(add("chair",at+Vector3(1.6,0,-.6)))
 assert(k.look().score==2)
 for id in ["table","rug","lamp"]: mine.append(add(id,at+{"table":Vector3(-1.8,0,0),"rug":Vector3(0,0,1.6),"lamp":Vector3(-1.4,0,1.4)}[id]))
 assert(k.look().score==5 and k.look().lacks==["add a roof","close the walls","add a heater"],str(k.look()))
 # Too far away to count
 mine.append(add("heater",at+Vector3(8.5,0,0)))
 assert(k.look().score==5)
 mine.append(add("heater",at+Vector3(2.,0,2.)))
 assert(k.look().score==6)
 for i in 4:
  var way=Vector3.FORWARD.rotated(Vector3.UP,i*PI/2.)
  var side=way.cross(Vector3.UP)
  for s in [-2.,0.,2.]: mine.append(add("wall",at+way*3.+side*s,i*PI/2.))
 assert(k.look().score==7 and k.look().lacks==["add a roof"],str(k.look()))
 mine.append(add("floor",at+Vector3.UP*2.6))
 assert(k.look().score==8 and k.look().lacks.is_empty())
 k.seen=null
 assert(k.line()=="Comfort 8 of 8")
 g.elapsed=g.Clock.DAY*6.+g.Clock.SUNSET+20.
 c.health=12.
 h.mending=9.
 g.rest()
 assert(c.health==c.max_health() and h.mending==0.)
 assert(k.rested() and k.score==8 and near(k.bonus(),.3,.0001) and k.until==g.Clock.DAY*8.)
 for rec in mine: g.builder.remove_piece(rec)
 # Already slept, so taking the room apart changes nothing until tomorrow
 assert(near(k.bonus(),.3,.0001))

func rested():
 var k=g.comfort
 assert(near(k.worth(0),.1,.0001) and near(k.worth(4),.2,.0001) and near(k.worth(8),.3,.0001) and k.worth(20)==.3)
 f.active.clear()
 f.drinks.clear()
 assert(near(f.health_recovery(),1.3,.0001) and near(f.recovery(),1.3,.0001))
 hurt()
 c.since_hit=20.
 run_for(10.)
 assert(near(c.health,29.75,.1),str(c.health))
 # It is there in a save, and gone at the next dawn
 assert(g.save_game() and g.load_game())
 bind()
 k=g.comfort
 assert(k.rested() and k.score==8)
 g.elapsed=k.until-1.
 assert(k.rested())
 g.elapsed=k.until
 assert(not k.rested() and near(g.food.recovery(),1.,.0001))
 # Being knocked out ends it, and whatever was on you
 g.elapsed=g.Clock.DAY*9.+5.
 k.slept()
 assert(k.rested() and k.score<8 and k.bonus()>=.1)
 hurt()
 assert(inv.use("bandage"))
 run_for(3.1)
 assert(h.mending>0.)
 c.down()
 assert(not k.rested() and h.mending==0. and not h.busy() and h.wait("bandage")>0.)

# Nothing goes up on a boss's ground until it is beaten, except the rods the Stormback's fight needs
func ground():
 var B=g.builder
 var on=preload("res://boss_ground.gd")
 var purse=[999,999,999,999,999,999,999,999,999,999]
 var held=[g.mother.won,g.stormback.won,g.strider.state,g.strider.p,g.world.rescued]
 g.mother.won=false
 g.stormback.won=false
 g.world.rescued=true
 var dens=g.world.wilds.distress.dens
 for region in [1,2]:
  var at=dens[region].p
  for away in [16.,on.DEN[region]-1.]:
   for id in ["heater","bed","foundation","fence"]:
    var d=B.piece_def(id)
    if d==null or d.is_empty(): continue
    var p=at+Vector2(away,0)
    assert(on.limit(g,id,p)!="","%s %d"%[id,region])
    if B.locked(d)=="" and B.affordable(d,purse): assert(not B.validate_placement(d,Vector3(p.x,0,p.y),0.,Vector3.ZERO,purse) and "Something big" in B.preview_reason,B.preview_reason)
   assert(on.limit(g,"lightning_rod",at+Vector2(away,0))=="")
  assert(on.limit(g,"heater",at+Vector2(on.DEN[region]+1.,0))=="")
 g.mother.won=true
 g.stormback.won=true
 for region in [1,2]: assert(on.limit(g,"heater",dens[region].p+Vector2(16.,0))=="")
 # His ground is wherever he is, and only while he is fighting you
 var him=Vector2(g.strider.p.x,g.strider.p.z)
 for state in [["walk",false],["charge",true],["trot",true],["down",false],["dead",false]]:
  g.strider.state=state[0]
  assert((on.limit(g,"heater",him+Vector2(20.,0))!="")==state[1],state[0])
  assert(on.limit(g,"heater",him+Vector2(on.STRIDER+1.,0))=="")
 g.mother.won=held[0]
 g.stormback.won=held[1]
 g.strider.state=held[2]
 g.world.rescued=held[4]
 print("PASS Boss ground: nothing built there until it is beaten, rods allowed")
