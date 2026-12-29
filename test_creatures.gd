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
# Keep the night's own arrivals out of a check
func hush():
 g.creatures.night_day=int(g.elapsed/g.Clock.DAY)
 g.creatures.arrived=99
 g.creatures.herd_day=g.creatures.night_day
 g.creatures.herd_wait=INF
 g.creatures.roam_wait=INF
 g.creatures.shards.day=g.creatures.night_day
 g.creatures.shards.killed=g.creatures.shards.COUNT
# How many are about, leaving out Shardbacks, which have a test of their own
func about(): return g.creatures.all.filter(func(c): return c.kind!="shardback").size()
func jab():
 return g.combat.attack() and g.combat.land()!=null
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
 beasts.herd_wait=INF
 hush()
 beasts.howled=true
 beasts.met=true

 # Crafting spends materials and nothing else
 g.bag=[20,13,12,4,2,0]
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
 assert(fight.health==41.)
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
  if g.pos.distance_to(c.position)<2.4 and jab(): blows+=1
  step(100.)
 assert(c.state=="dead" and blows==1,"Fleetling blows "+str(blows)+" "+c.state)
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
 beasts.herd_wait=INF
 hush()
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
 assert(c.state=="winded" and fight.health==60.-5.*beasts.BITE*.25 and g.stamina==25.)
 fight.blocking=false
 g.stamina=75.
 blows=0
 while c.state=="winded":
  walk_at(c)
  fight.cooldown=max(0.,fight.cooldown-DT)
  if g.pos.distance_to(c.position)<2.4 and jab(): blows+=1
  step()
 assert(c.state=="dead" and blows==3,"Grimmaw blows "+str(blows)+" "+c.state)
 # Blocking with your back turned does nothing
 fight.health=60.
 g.stamina=75.
 fight.blocking=true
 place(g.world.ground(0.,-3.),g.pos+Vector3(0,0,-5))
 assert(fight.take(20.,g.pos+Vector3(0,0,3))=="hit" and fight.health==40. and g.stamina==75.)
 fight.blocking=false

 await defense()
 sights()
 # Four open bites: down, next morning, meals gone, supplies kept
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
 hush()
 place(home+Vector3(0,.05,.2))
 var fire=g.builder.nearest_piece(g.pos,"heater")
 c=await fresh("grimmaw",g.world.ground(home.x+13.,home.z))
 c.state="stalk"
 fight.health=60.
 var closest=99.
 var looks=0
 for i in 3000:
  step()
  if c.state=="prowl" and c.stare>0.: looks+=1
  if not is_instance_valid(c) or c.state=="gone": break
  closest=min(closest,c.position.distance_to(fire.pos))
 print("Closest to the heater: ",snappedf(closest,.1)," m, stood and stared for ",snappedf(looks*DT,.1)," s")
 assert(looks>30,"It never found the door to look in")
 assert(closest>7.5 and fight.health==60.)
 assert(not is_instance_valid(c) or c.state in ["leave","gone"],"It never gave up on the heater")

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
  hush()
  assert(beasts.spawn_hunter())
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
 hush()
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
 assert(beasts.howled and about()==1)
 beasts.night_day=-1
 g.elapsed=g.Clock.DAY
 beasts.spawn_wait=0.
 step(1500.)
 assert(about()==2)
 await settlements(home)
 await roamers(home)
 await preload("res://test_trails.gd").new().run(self)
 await preload("res://test_pets.gd").new().run(self)
 beasts.clear_wild()
 beasts.herd_day=-1
 g.elapsed=2.*g.Clock.DAY
 step(20.)
 assert(about()>=3,"Herd "+str(about()))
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

# Arrivals across a night, and how each difficulty treats a working Core
func settlements(home):
 var b=g.creatures
 var core=g.Settlement
 var was=g.difficulty
 b.clear_wild()
 # Spread through the night, the same every time you ask, never crowded into dusk
 for day in range(1,30):
  var plan=b.night_plan(day)
  assert(plan==b.night_plan(day) and plan.size()==(2 if day<4 else 3))
  for i in plan.size(): assert(plan[i]>=20. and plan[i]<g.Clock.NIGHT-60. and (i==0 or plan[i]-plan[i-1]>50.))
 assert(b.night_plan(1)!=b.night_plan(2))
 # Walk the clock through one night, removing each hunter as it comes
 g.elapsed=g.Clock.DAY*6.
 b.night_day=-1
 b.spawn_wait=0.
 var seen=[]
 place(g.world.ground(0.,-6.))
 for t in range(0,600):
  g.elapsed=g.Clock.DAY*6.+g.Clock.SUNSET+t
  b.tick(1.)
  for c in b.all.filter(b.hunting):
   seen.append(t)
   c.state="gone"
 print("Grimmaws arrived at ",seen," s after dusk")
 assert(seen.size()==3 and seen[2]-seen[0]>250)
 # Reloading brings back one that was still hunting, not one already dealt with
 b.arrived=1
 var c=await fresh("grimmaw",g.world.ground(0.,-20.))
 c.state="stalk"
 assert(b.serialize().arrived==0)
 b.clear_wild()
 assert(b.serialize().arrived==1)

 # A stand-in Core that is already switched on
 var rec={"id":"core","pos":g.world.ground(home.x,home.z),"tier":0,"active":true,"region":0}
 g.builder.cores.append(rec)
 g.builder.claims_dirty=false
 var line=core.RADII[0]+core.BUFFER.grimmaw
 for level in ["Easy","Normal","Hard","Hardcore"]:
  g.difficulty=level
  assert(b.warded(home,"grimmaw")==(level in ["Easy","Normal"]),level)
  place(home+Vector3(0,.05,6.))
  for kind in ["fleetling","grimmaw"]: assert((b.spot(kind,20.,31.)==null)==(level in ["Easy","Normal"]),level+" "+kind)
 rec.region=1
 g.difficulty="Normal"
 assert(not b.warded(home,"grimmaw"))
 g.difficulty="Easy"
 assert(b.warded(home,"grimmaw"))
 rec.region=0
 g.difficulty="Normal"

 # Find open ground on the line, well inside the valley
 var out=Vector3.ZERO
 for i in 32:
  var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32.)
  var far=rec.pos+d*(line+30.)
  if g.world.Landscape.distance_left(Vector2(far.x,far.z))<8.: continue
  var good=true
  for m in range(-12,30,2):
   var q=rec.pos+d*(line+m)
   if not g.world.clear_at(q,1.): good=false
  if good:
   out=d
   break
 assert(out!=Vector3.ZERO,"No clear ground on the Core line")
 var at=func(m):
  var q=rec.pos+out*(line+m)
  return g.world.ground(q.x,q.z)
 g.elapsed=g.Clock.DAY*7.+1500.
 hush()
 g.combat.health=60.
 # The companion sits this out, or it runs the wild one off first
 var pet=b.companion
 b.all.erase(pet)
 b.companion=null
 # You stand just inside. It comes to the line, never bites, and loses interest.
 c=await fresh("grimmaw",at.call(18.))
 c.state="stalk"
 place(at.call(-3.))
 var closest=INF
 var secs=0.
 while is_instance_valid(c) and c.state not in ["leave","gone"] and secs<130.:
  step()
  secs+=DT
  closest=min(closest,core.flat(c.position).distance_to(core.flat(rec.pos))-line)
 print("At the Core line: closest ",snappedf(closest,.1)," m, gave up after ",snappedf(secs,.1)," s")
 assert(closest>-1.5 and closest<5. and secs<120. and g.combat.health==60.)
 # Shooting it from safety drives it off instead of giving you a free kill
 c=await fresh("grimmaw",at.call(3.))
 c.state="stalk"
 b.hurt(c,10.,"sling")
 assert(c.state=="leave")
 # Step out and it is on you
 c=await fresh("grimmaw",at.call(25.))
 c.state="stalk"
 place(at.call(14.))
 for i in 450: step()
 assert(g.combat.health<60.,"Hunter ignored a player outside the line")
 g.combat.health=60.
 # With the companion along, the one at the line is driven off
 b.companion=pet
 b.all.append(pet)
 place(at.call(-3.))
 pet.position=at.call(-4.)
 pet.state="follow"
 pet.wind=100.
 c=await fresh("grimmaw",at.call(6.))
 c.state="stalk"
 for i in 300:
  if is_instance_valid(c) and c.state not in ["leave","gone","dead"]: step()
 assert(not is_instance_valid(c) or c.state in ["leave","gone","dead"],"Companion ignored the one at the line")
 b.clear_wild()
 # No scavenger comes for meat you work at home, and a stray Fleetling walks out
 c=await fresh("fleetling",g.world.ground(home.x+9.,home.z))
 b.hurt(c,99.)
 c.cuts=1
 c.opened=30.
 place(home+Vector3(0,.05,6.))
 step()
 assert(not c.drew and b.all.size()==2)
 var edge=core.RADII[0]+core.BUFFER.fleetling
 var from=rec.pos+out*(edge-12.)
 c=await fresh("fleetling",g.world.ground(from.x,from.z))
 var back=rec.pos+out*(edge-45.)
 place(g.world.ground(back.x,back.z))
 g.elapsed=g.Clock.DAY*7.
 hush()
 for i in 450: step(100.)
 assert(not b.warded(c.position,"fleetling"),"Fleetling stayed on settlement ground, "+str(core.flat(c.position).distance_to(core.flat(rec.pos))-edge)+" "+c.state)
 # Out of the field again, a herd turns up without waiting for tomorrow
 b.clear_wild()
 b.herd_wait=0.
 place(home+Vector3(0,.05,6.))
 step(100.)
 assert(b.all.size()==1 and b.herd_wait>0.)
 place(at.call(5.))
 for i in 180: step(100.)
 assert(b.all.size()>=2,"No herd outside the Core")
 b.clear_wild()
 g.builder.cores.erase(rec)
 g.builder.claims_dirty=true
 g.difficulty=was
 g.elapsed=g.Clock.DAY

# Daytime: seen from afar, warned up close, attacked if you push it, left alone if you back off
func roamers(home):
 var b=g.creatures
 var pet=b.companion
 b.all.erase(pet)
 b.companion=null
 b.clear_wild()
 b.herd_day=-1
 place(g.world.ground(0.,-6.))
 g.elapsed=0.
 for i in 60: step(100.)
 assert(not b.all.any(func(c): return c.kind=="grimmaw"),"Day one should be quiet")
 g.elapsed=g.Clock.DAY*8.
 for i in 700: step(100.)
 var pack=b.all.filter(func(c): return c.roams)
 assert(pack.size()==b.ROAMERS and pack.all(func(c): return c.state=="roam" and not b.hunting(c)),"Roamers "+str(pack.size()))
 for c in pack:
  assert(c.position.distance_to(g.pos)>25.)
  assert(c.anchor.distance_to(g.pos)>=44. and pack.all(func(o): return o==c or o.anchor.distance_to(c.anchor)>20.),"Roamers bunched up")
 # A killed one stays gone a while; the others are still about
 b.hurt(pack[0],999.)
 for i in 300: step(100.)
 assert(b.all.filter(func(c): return c.roams and c.state!="dead").size()==b.ROAMERS-1)
 hush()
 var c=await fresh("grimmaw",g.world.ground(0.,-17.))
 c.roams=true
 b.settle_down(c)
 g.combat.health=60.
 place(g.world.ground(0.,-6.),c.position)
 step(100.)
 assert(c.state=="warn")
 # Backing off ends it
 place(g.world.ground(0.,6.),c.position)
 step(100.)
 assert(c.state=="roam" and g.combat.health==60.)
 # Standing there does not
 place(g.world.ground(c.position.x,c.position.z+9.),c.position)
 for i in 600:
  if g.combat.health==60.: step(100.)
 assert(g.combat.health<60.,"A roamer never followed through")
 g.combat.health=60.
 # Getting well clear calls it off, and so does reaching the heater
 c.state="stalk"
 place(g.world.ground(c.position.x,c.position.z)+Vector3(0,0,30.))
 step(100.)
 assert(c.state=="roam")
 c.state="stalk"
 place(home+Vector3(0,.05,.2))
 step(100.)
 assert(c.state=="roam")
 # Hitting it starts the fight, and dusk sends it off
 b.hurt(c,5.,"sling")
 assert(c.state=="stalk")
 b.settle_down(c)
 for i in 3: step(1500.)
 assert(c.state=="leave" and not c.roams)
 b.clear_wild()
 b.companion=pet
 b.all.append(pet)
 g.elapsed=g.Clock.DAY

# The crosshair sits midway between the sling's prongs, and that is where the stone goes
func sights():
 var f=g.combat
 var was=[f.held,f.cooldown,g.bag[1],g.pitch]
 g.creatures.clear_wild()
 f.held=2
 f.blocking=false
 f.cooldown=0.
 f.swing=0.
 g.pitch=.2
 g.update_camera()
 # Across and up from the crosshair, as a share of the distance ahead
 var seen=func(p):
  var q=g.cam.global_transform.affine_inverse()*p
  return Vector2(q.x,q.y)/-q.z
 var tips=func(): return f.arms.FORK.map(func(t): return seen.call(f.models[2].global_transform*t))
 for i in 90: f.pose(DT)
 var t=tips.call()
 assert(absf(t[0].x+t[1].x)<.012 and absf(t[0].y-t[1].y)<.012 and t[0].x<-.06 and t[1].x>.06 and t[0].y<.0 and t[0].y>-.09,"Sling sights "+str(t))
 # Still between them at a run
 for i in 60:
  f.arms.stir=1.
  f.arms.gait+=.3
  f.pose(DT)
  t=tips.call()
  assert(t[0].x<-.05 and t[1].x>.05,"Sling sways off the crosshair "+str(t))
 g.bag[1]=5
 var had=f.shots.size()
 assert(f.attack() and f.shots.size()==had+1 and g.bag[1]==4)
 var stone=f.shots[-1].node
 for i in 12:
  f.fly(DT)
  if f.shots.is_empty(): break
  assert(absf(seen.call(stone.global_position).x)<.002,"The stone left the crosshair line")
 for s in f.shots: s.life=0.
 f.fly(DT)
 f.held=was[0]
 f.cooldown=was[1]
 f.swing=0.
 g.bag[1]=was[2]
 g.pitch=was[3]
 g.update_camera()

# Dodge, parry, and a thrust that connects mid-swing
func defense():
 var b=g.creatures
 var f=g.combat
 f.blocking=false
 f.dodging=0.
 f.dodge_wait=0.
 f.health=60.
 f.select(1)
 # A lunge that meets a dodge costs it more wind and does nothing to you
 for way in ["dodged","parried","sidestep"]:
  var c=await fresh("grimmaw",g.world.ground(0.,-8.))
  place(g.world.ground(0.,-3.),c.position)
  g.stamina=75.
  f.health=60.
  c.state="crouch"
  c.t=b.CROUCH
  c.wind=100.
  var ticks=0
  while c.state=="crouch" and ticks<90:
   step()
   ticks+=1
  assert(ticks>=35 and c.flared and c.state=="lunge")
  if way=="dodged":
   assert(f.dodge(Vector3.RIGHT) and not f.dodge(Vector3.RIGHT) and g.stamina==63.)
   f.dodging=1.
  elif way=="parried":
   f.lowered=1.
   f.blocking=true
   f.guard(DT)
  else: place(g.pos+Vector3(4.,0,0))
  ticks=0
  while c.state=="lunge" and ticks<60:
   step()
   ticks+=1
  assert(f.health==60.,way+" still hurt")
  assert(is_equal_approx(c.wind,60. if way=="parried" else 70.),way+" wind "+str(c.wind))
  assert(c.state==("stagger" if way=="parried" else "recover"),way+" "+c.state)
  if way=="parried":
   assert(g.stamina==75.)
   f.cooldown=0.
   b.hurt(c,f.SPEAR_DAMAGE,"spear")
   assert(c.hp==60. and c.push.length()>1. and f.mark==1.)
  f.dodging=0.
  f.dodge_wait=0.
  f.blocking=false
  f.guard(1.)
 # Holding the block is only a block, and so is tapping it quickly
 f.blocking=true
 f.guard(DT)
 for i in 12: f.guard(DT)
 g.stamina=75.
 place(g.world.ground(0.,-3.),g.pos+Vector3(0,0,-5))
 assert(f.take(15.,g.pos+g.aim*2.)=="blocked" and g.stamina==65.)
 f.blocking=false
 f.guard(DT)
 f.blocking=true
 f.guard(DT)
 assert(f.take(15.,g.pos+g.aim*2.)=="blocked")
 f.blocking=false
 f.guard(1.)
 # The thrust lands partway through, not on the click
 var c=await fresh("fleetling",g.world.ground(0.,-5.8))
 c.state="winded"
 c.t=99.
 place(g.world.ground(0.,-3.),c.position)
 f.cooldown=0.
 g.stamina=75.
 assert(f.attack() and c.hp==30. and g.stamina==69.)
 for i in 3: f.tick(DT)
 assert(c.hp==30.)
 for i in 3: f.tick(DT)
 assert(c.hp<=0. and c.state=="dead" and f.mark_big and not f.bits.is_empty())
 for i in 30: f.tick(DT)
 assert(f.bits.is_empty() and f.kick.length()<.002)
 # The quick obstacle lookup must agree with the full one everywhere
 var spots=RandomNumberGenerator.new()
 spots.seed=9
 var blocked=0
 for i in 3000:
  var q=Vector3(spots.randf_range(-440.,440.),0.,spots.randf_range(-320.,320.))
  if i%2: q=Vector3(spots.randf_range(-60.,60.),0.,spots.randf_range(-60.,60.))
  var r=[.5,.6,1.2][i%3]
  var plain=g.world.clear_at(q,r)
  assert(b.clear_at(q,r)==plain,"Lookup disagrees at "+str(q))
  if not plain: blocked+=1
 assert(blocked>50)
 # A real dodge moves you about three and a half metres
 place(g.world.ground(0.,-3.))
 await beat(2)
 var from=g.pos
 g.stamina=75.
 f.dodge_wait=0.
 assert(f.dodge(Vector3.BACK))
 var n=0
 while f.dodging>0.:
  # The body moves by real frame time, so match it
  g.move_player(1./60.,Vector3.ZERO,false)
  f.tick(1./60.)
  n+=1
 var far=Vector2(g.pos.x-from.x,g.pos.z-from.z).length()
 print("Dodge covers ",snappedf(far,.1)," m in ",n," ticks")
 assert(far>2.5 and far<4.5)
 f.kick=Vector3.ZERO
 f.health=60.
 b.clear_wild()
