extends RefCounted
# Plays real fights through the same calls the game makes. Run from landing.gd verify().
const DT=1./30.
var g

func beat(n=1):
 for i in n: await g.get_tree().physics_frame
func place(p,face=null):
 g.set_player_pos(p)
 if face!=null: look(face)
 g.update_camera()
func look(at):
 var d=at-g.pos
 g.yaw=atan2(-d.x,-d.z)
 g.pitch=0.
 g.update_camera()
# Walk straight at something at walking pace, staying on the ground
func walk_at(c):
 var d=c.position-g.pos
 d.y=0.
 if d.length()>1.7: place(g.world.ground(g.pos.x+d.normalized().x*4.5*DT,g.pos.z+d.normalized().z*4.5*DT))
 look(c.position)
func fresh(kind,p):
 g.creatures.clear_wild()
 var c=g.creatures.spawn(kind,p)
 await beat(2)
 return c
func step(clock=1500.):
 g.elapsed=floor(g.elapsed/g.Clock.DAY)*g.Clock.DAY+clock
 g.creatures.tick(DT)

func run(game,home):
 g=game
 var was=[g.elapsed,g.last_day_num,g.heard,g.recoveries]
 var beasts=g.creatures
 var fight=g.combat
 g.mode="play"
 g.food.active=[]
 g.elapsed=g.Clock.DAY*5.
 beasts.herd_day=5
 beasts.night_day=5
 beasts.howled=true
 beasts.met=true

 # Crafting spends materials and nothing else
 g.bag=[3,6,3,4,2,0]
 assert(not fight.has("spear"))
 fight.select(1)
 assert(fight.held==0)
 var ids=g.RECIPES.map(func(r): return r.id)
 assert(g.craft_recipe(ids.find("spear")) and fight.held==1 and g.craft_recipe(ids.find("sling")) and fight.held==2)
 assert(not g.craft_recipe(ids.find("spear")))
 assert(g.bag==[0,5,0,4,2,0],"Craft cost "+str(g.bag))
 # A hide vest takes a fifth off a hit
 g.gear.hide_vest=true
 fight.health=60.
 fight.take(20.,g.pos+Vector3.FORWARD)
 assert(fight.health==44.)
 g.gear.erase("hide_vest")

 # Fleetling: a walking human runs it down, spear finishes it
 var c=await fresh("fleetling",g.world.ground(0.,-13.))
 place(g.world.ground(0.,-3.),c.position)
 var secs=0.
 while c.state!="winded" and secs<120.:
  walk_at(c)
  step(100.)
  secs+=DT
 print("Fleetling winded after ",snappedf(secs,.1)," s of walking")
 assert(c.state=="winded")
 fight.select(1)
 var blows=0
 while c.state=="winded":
  walk_at(c)
  fight.cooldown=max(0.,fight.cooldown-DT)
  g.stamina=75.
  if g.pos.distance_to(c.position)<2.4 and fight.attack(): blows+=1
  step(100.)
 assert(c.state=="dead" and blows==2,"Fleetling blows "+str(blows)+" "+c.state)
 # Nothing reaches the pack until the work is done: hide first, then meat
 assert(g.food.pantry.haunch==0 and g.bag[5]==0)
 g.find_target()
 assert(g.carcass==c and g.prompt=="HOLD E    Skin the Fleetling",g.prompt)
 g.interact()
 assert(g.mode=="play" and c.cuts==0)
 for i in 45: beasts.cut(DT,true)
 assert(beasts.working and not fight.attack())
 assert(not beasts.cut(DT,false) and not beasts.working and c.cuts==0)
 for i in 50: beasts.cut(DT,true)
 assert(c.cuts==1 and g.bag[5]==2 and g.food.pantry.haunch==0,"Skinning "+str(g.bag))
 for i in 95: beasts.cut(DT,true)
 assert(c.cuts==2 and g.food.pantry.haunch==2 and not beasts.carcass_near())
 # Stoned to death, the hide is torn
 c=await fresh("fleetling",g.world.ground(0.,-13.))
 for i in 3: beasts.hurt(c,10.,"sling")
 place(c.position+Vector3(0,0,1.5),c.position)
 g.find_target()
 for i in 95: beasts.cut(DT,true)
 assert(c.ragged and g.bag[5]==3)
 beasts.cut(DT,false)
 # Bodies survive a save, and dawn, but not a fall
 var kept=JSON.stringify(beasts.serialize())
 beasts.deserialize(JSON.parse_string(kept))
 assert(JSON.stringify(beasts.serialize())==kept and beasts.all.size()==1 and beasts.all[0].cuts==1,kept)
 beasts.clear_wild(false)
 assert(beasts.all.size()==1)
 beasts.herd_day=5
 beasts.night_day=5
 # An open one at night brings a scavenger, which eats it if you leave
 c=beasts.all[0]
 c.opened=11.9
 place(g.world.ground(c.position.x*.2,20.))
 for i in 10: step()
 var thief=beasts.all.filter(func(o): return o.state in ["scent","feast"])
 assert(thief.size()==1 and thief[0].lure==c,"No scavenger")
 secs=0.
 while is_instance_valid(c) and c.state!="gone" and secs<45.:
  if g.pos.distance_to(thief[0].position)<12.: place(g.world.ground(g.pos.x,g.pos.z)+(g.pos-thief[0].position).normalized()*.3)
  step()
  secs+=DT
 print("Scavenger finished the body after ",snappedf(secs,.1)," s, state ",thief[0].state)
 assert(thief[0].state=="leave")
 # Left alone, one gets its wind back
 c=await fresh("fleetling",g.world.ground(0.,-13.))
 c.wind=40.
 place(g.world.ground(0.,20.))
 for i in 300: step(100.)
 assert(c.wind>60.)

 # Grimmaw: five blocked lunges empty an unfed player's stamina and wind it
 c=await fresh("grimmaw",g.world.ground(0.,-13.))
 c.state="stalk"
 place(g.world.ground(0.,-3.),c.position)
 fight.health=60.
 g.stamina=75.
 fight.blocking=true
 secs=0.
 while c.state!="winded" and secs<120.:
  look(c.position)
  step()
  secs+=DT
 print("Grimmaw winded after ",snappedf(secs,.1)," s, health ",fight.health," stamina ",g.stamina)
 assert(c.state=="winded" and fight.health==35. and g.stamina==0.)
 fight.blocking=false
 g.stamina=75.
 blows=0
 while c.state=="winded":
  walk_at(c)
  fight.cooldown=max(0.,fight.cooldown-DT)
  if g.pos.distance_to(c.position)<2.4 and fight.attack(): blows+=1
  step()
 assert(c.state=="dead" and blows==4,"Grimmaw blows "+str(blows)+" "+c.state)
 # Blocking with your back turned does nothing
 fight.health=60.
 g.stamina=75.
 fight.blocking=true
 place(g.world.ground(0.,-3.),g.pos+Vector3(0,0,-5))
 assert(fight.take(20.,g.pos+Vector3(0,0,3))=="hit" and fight.health==40. and g.stamina==75.)
 fight.blocking=false

 # Three open hits: down, next morning, meals gone, supplies kept
 c=await fresh("grimmaw",g.world.ground(0.,-13.))
 c.state="stalk"
 place(g.world.ground(0.,-3.))
 fight.health=60.
 g.food.pantry.seared=1
 g.bag=[4,5,4,4,2,3]
 var falls=g.recoveries
 var day=int(g.elapsed/g.Clock.DAY)
 secs=0.
 while g.recoveries==falls and secs<90.:
  g.elapsed=day*g.Clock.DAY+1500.
  beasts.tick(DT)
  secs+=DT
 print("Unfed and unblocked, down after ",snappedf(secs,.1)," s")
 assert(g.recoveries==falls+1 and int(g.elapsed/g.Clock.DAY)==day+1 and fight.health==30. and beasts.all.is_empty())
 assert(g.bag==[4,5,4,4,2,3] and g.food.pantry.seared==1 and g.food.active.is_empty())
 # Food raises health, and it heals only after a quiet spell
 g.food.eat("seared")
 assert(fight.max_health()==100.)
 fight.since_hit=0.
 fight.tick(5.)
 assert(fight.health==30.)
 for i in 20: fight.tick(.5)
 assert(fight.health>35.)

 # A heater keeps wild ones out
 beasts.night_day=int(g.elapsed/g.Clock.DAY)
 place(home+Vector3(0,.05,.2))
 var fire=g.builder.nearest_piece(g.pos,"heater")
 c=await fresh("grimmaw",g.world.ground(home.x+13.,home.z))
 c.state="stalk"
 fight.health=60.
 var closest=99.
 for i in 1800:
  step()
  closest=min(closest,c.position.distance_to(fire.pos))
 print("Closest to the heater in a minute: ",snappedf(closest,.1)," m")
 assert(closest>7.5 and fight.health==60.)

 # Sling: uses stone, hits at range, stops at walls
 g.building=false
 var from=g.world.ground(0.,2.)
 var mark=null
 for i in 24:
  var spot=from+Vector3(9,0,0).rotated(Vector3.UP,i*TAU/24.)
  spot=g.world.ground(spot.x,spot.z)
  if beasts.ray(from+Vector3.UP*1.66,spot+Vector3.UP*1.1).is_empty() and g.world.clear_at(spot,.5): mark=spot
 c=await fresh("fleetling",mark)
 place(from,c.position)
 g.cam.look_at(c.position+Vector3.UP*1.15)
 fight.select(2)
 fight.cooldown=0.
 var stone=g.bag[1]
 assert(fight.attack())
 for i in 20: fight.fly(DT)
 assert(g.bag[1]==stone-1 and c.hp==20.,"Sling "+str(c.hp))
 g.bag[1]=0
 fight.cooldown=0.
 assert(not fight.attack())

 # Feeding the same one on three nights
 g.food.pantry.haunch=3
 for night in 3:
  g.elapsed=g.Clock.DAY*(10+night)+1500.
  beasts.clear_wild()
  beasts.spawn_night(4 if night==0 else 1)
  await beat(2)
  c=beasts.all[0]
  assert(c.known==(night>0))
  c.wind=1.
  beasts.wear(c,20.)
  place(g.world.ground(c.position.x,c.position.z)+Vector3(1.6,.05,0))
  g.cam.look_at(c.position+Vector3.UP*.75)
  g.find_target()
  assert(g.beast==c and g.prompt.begins_with("E    Offer"),"Feed prompt "+g.prompt)
  assert(beasts.interact(c))
  assert(not beasts.interact(c) or beasts.companion==c)
 assert(beasts.companion==c and g.mode=="name" and g.food.pantry.haunch==0)
 await g.shot("Naming")
 for ch in "Biscuit":
  var e=InputEventKey.new()
  e.pressed=true
  e.unicode=ch.unicode_at(0)
  beasts.name_key(e)
 var enter=InputEventKey.new()
 enter.pressed=true
 enter.keycode=KEY_ENTER
 beasts.name_key(enter)
 assert(beasts.pet_name=="Biscuit" and g.mode=="play")

 # It follows through the doorway, over the foundation lip, and can't be hurt
 beasts.clear_wild()
 c.position=g.world.ground(home.x,home.z+3.4)
 place(home+Vector3(0,.05,-.1))
 await beat(2)
 for i in 240: step(100.)
 print("Companion ends ",snappedf(Vector2(c.position.x-home.x,c.position.z-home.z).length(),.1)," m from cabin center, height above deck ",snappedf(c.position.y-home.y,.01))
 assert(abs(c.position.y-home.y)<.05,"Companion did not come inside")
 beasts.hurt(c,500.)
 assert(c.hp==c.max_hp)
 # It cleans up after you
 var rest=beasts.spawn("fleetling",g.world.ground(home.x+3.,home.z+5.))
 beasts.hurt(rest,99.)
 rest.cuts=1
 place(g.world.ground(home.x,home.z+6.))
 for i in 60: step(100.)
 assert(rest.state=="dead","It should wait until you are done")
 rest.cuts=2
 for i in 300:
  if is_instance_valid(rest) and rest.state!="gone": step(100.)
 assert(beasts.scraps_seen,"Companion left the scraps")
 # It pulls a wild one off you
 place(g.world.ground(0.,-6.))
 c.position=g.world.ground(1.5,-6.)
 # One wild Grimmaw only: keep the night's own arrivals out of this check
 beasts.night_day=int(g.elapsed/g.Clock.DAY)
 var wild=beasts.spawn("grimmaw",g.world.ground(0.,-15.))
 wild.state="stalk"
 fight.health=60.
 for i in 900: step()
 print("After 30 s beside the companion: wild health ",wild.hp if is_instance_valid(wild) else 0," player ",fight.health)
 assert((not is_instance_valid(wild) or wild.hp<=0. or wild.state=="dead") and fight.health>=40. and g.recoveries==falls+1,"Companion did not protect the player")

 # First night is a howl and nothing else; the second brings one
 beasts.clear_wild()
 beasts.howled=false
 g.elapsed=0.
 for i in 60: step(1500.)
 assert(beasts.howled and beasts.all.size()==1)
 beasts.night_day=-1
 beasts.killed_day=-1
 g.elapsed=g.Clock.DAY
 step(1500.)
 assert(beasts.all.size()==2)
 beasts.clear_wild()
 beasts.herd_day=-1
 g.elapsed=2.*g.Clock.DAY
 step(20.)
 assert(beasts.all.size()>=3,"Herd "+str(beasts.all.size()))
 beasts.clear_wild()

 beasts.herd_day=0
 fight.select(1)
 fight.health=44.
 fight.tick(0.)
 fight.health=44.
 g.elapsed=was[0]
 g.last_day_num=was[1]
 g.heard=was[2]
 g.recoveries=was[3]
 g.warmth=100.
 g.food.active=[]
 g.food.eat("mash")
 g.mode="play"
 g.set_player_pos(home+Vector3(0,.05,.2))
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 await beat()
 g.climate(.01)
