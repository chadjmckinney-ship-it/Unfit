extends "res://test_creatures.gd"
# Every rule a Lanternback and a Cinderling pack live by, played in the real Capwood through the same calls the
# game makes. Run from landing.gd verify().
const Life=preload("res://capwood_life.gd")
var b
var s
var cap
# Set before it runs, to play the Drape and nothing else
var only_drapes=false
var at
var way

# Fed, because a charge or a stomp is more than an empty stomach survives
const FULL=140.
func full():
 g.food.active=[{"id":"breakwater_roast","left":1800.}]
 g.combat.health=FULL

func area(garden):
 for i in 300:
  var p=Vector2.from_angle(i*2.4)*(820.+(i%9)*120.)
  if g.world.wilds.index_at(p)!=1: continue
  var f=s.field(Vector3(p.x,0,p.y))
  if f.x>.95 and (f.y>.85 if garden else f.y<.1): return p
 return null
func enter(p):
 g.set_player_pos(g.world.ground(p.x,p.y))
 for i in 600:
  if g.world.wilds.pending.is_empty(): break
  await g.get_tree().process_frame
 await beat(3)
# A strip with no trunk on it and no steep ground. Player at one end, way pointing along it.
func clearing(p,long=13.):
 for i in 6000:
  var q=p+Vector2.from_angle(i*2.4)*sqrt(i)*1.3
  if not b.clear_at(Vector3(q.x,0,q.y),1.4): continue
  for k in 8:
   var d=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/8.)
   var good=true
   for m in range(-3,int(long)+1):
    for side in [-2.,0.,2.]:
     var r=Vector3(q.x,0,q.y)+d*m+d.cross(Vector3.UP)*side
     if not b.clear_at(r,.7) or absf(g.world.height(r.x,r.z)-g.world.height(r.x+d.x,r.z+d.z))>.4: good=false
    if not good: break
   if good:
    at=g.world.ground(q.x,q.y)
    way=d
    return true
 return false
func along(m,side=0.):
 var q=at+way*m+way.cross(Vector3.UP)*side
 return g.world.ground(q.x,q.z)
func ready():
 b.clear_wild()
 hush()
 s.herd_wait=INF
 s.pack_wait=INF
 s.maw.wait=INF
 s.hush.wait=INF
 s.drape.wait=INF
 s.drape.dark=0.
 g.combat.venom=0.
 s.drifting=Vector3.ZERO
 s.cleared.clear()
 s.rested=99.
 var f=g.combat
 full()
 f.blocking=false
 f.lowered=9.
 f.guard_age=99.
 f.was_blocking=false
 f.dodging=0.
 f.dodge_wait=0.
 f.cooldown=0.
 f.shove=Vector3.ZERO
 f.held=1
 f.taught=true
 g.stamina=75.
 cap.exposure=0.
 cap.concentration=0.
 g.shelter.sheltered=false
 place(along(0.),along(5.))
 s.stood=g.pos
func act(secs,each=null,clock=300.):
 for i in int(secs/DT):
  if each!=null: each.call()
  step(clock)
  g.combat.tick(DT)
func until(test,secs=12.,each=null,clock=300.):
 for i in int(secs/DT):
  if test.call(): return i*DT
  if each!=null: each.call()
  step(clock)
  g.combat.tick(DT)
 return -1.
# A pack already round you, held still but for the ones a check is about
func surround(state="circle"):
 ready()
 s.gather(along(5.))
 s.hunt(s.pack,s.mob())
 s.pack.next=INF
 var mates=s.mob()
 for i in mates.size():
  mates[i].position=along(5.) if i==0 else along(9.+i,3.)
  mates[i].state=state
  mates[i].rest=99.
 await beat(2)
 return mates[0]

func run(game,_home=null):
 g=game
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 # Going down must not end the run here, whatever the test before this one was playing
 var level=g.difficulty
 g.difficulty="Normal"
 assert(g.save_game())
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.world.Layout.VERSION,true)
 g.mode="play"
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 b=g.creatures
 s=b.life
 cap=g.world.wilds.cap
 g.gear.spear=true
 g.gear.sling=true
 g.elapsed=g.Clock.DAY*5.
 hush()
 var recoveries=g.recoveries
 var woods=area(false)
 var pools=area(true)
 assert(woods!=null and pools!=null)
 await enter(woods)
 assert(clearing(woods),"No open ground in the canopy")
 if only_drapes: await preload("res://test_drape.gd").new().fight(self)
 else: await everything(woods,pools,recoveries)
 b.clear_wild()
 g.stamina=75.
 g.combat.health=g.combat.max_health()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 g.difficulty=level
 b=g.creatures
 hush()
 if only_drapes: return
 print("PASS Lanternback and Cinderlings: where they live, flight into the haze, kick, pack, jumps, block, parry, dodge, breaking, spore clouds, cutting, saves")

func everything(woods,pools,recoveries):
 ready()
 await ground()
 await arrivals()
 await manners()
 await temper()
 await jumps()
 await broken()
 clouds()
 loot()
 await saves()
 await preload("res://test_ambermaw.gd").new().fight(self)
 await preload("res://test_hushcap.gd").new().fight(self)
 await enter(woods)
 assert(clearing(woods),"No open ground in the canopy")
 await preload("res://test_drape.gd").new().fight(self)
 await enter(pools)
 assert(clearing(pools,9.),"No open ground in the garden")
 await herd()
 await flight()
 await bulk()
 await kick()
 assert(g.recoveries==recoveries,"The Capwood knocked the player out")
 await downed()

# The forest itself: same haze the player breathes, same trunks the renderer planted
func ground():
 var home=g.pos
 for i in 24:
  var p=g.world.ground(at.x+cos(i*2.4)*i*13.,at.z+sin(i*2.4)*i*13.)
  g.pos=p
  cap.tick(g,0.)
  var f=s.field(p)
  assert(absf(f.x-cap.density)<.001 and absf(f.y-cap.garden)<.001 and absf(s.haze(p)-cap.concentration)<.001,"Haze disagrees at "+str(p))
 g.pos=home
 cap.tick(g,0.)
 var r=RandomNumberGenerator.new()
 r.seed=4
 var full=0
 for i in 2500:
  var p=Vector3(at.x+r.randf_range(-90.,90.),0,at.z+r.randf_range(-90.,90.))
  var wide=[.35,.5,1.2][i%3]
  var plain=g.world.clear_at(p,wide)
  assert(b.clear_at(p,wide)==plain,"Trunk lookup disagrees at "+str(p))
  if not plain: full+=1
 assert(full>60)
 # Walked straight at a trunk, it goes round and never into it
 var t=b.trunks_near(at)
 for i in 40:
  if not t.is_empty(): break
  t=b.trunks_near(at+Vector3(cos(i*2.4),0,sin(i*2.4))*(6.+i))
 var c=s.spawn("cinderling",g.world.ground(t[0].x-t[0].y-3.,t[0].z+.2))
 s.gather(along(0.))
 for i in 150:
  s.trot(c,Vector3.RIGHT,5.,DT)
  assert(Vector2(c.position.x-t[0].x,c.position.z-t[0].z).length()>t[0].y+.3,"Inside a trunk")
 assert(c.position.x>t[0].x+t[0].y+1.,"Stuck on a trunk")

# Who turns up, where, and when
func arrivals():
 for clock in [300.,1500.]:
  ready()
  b.herd_wait=0.
  b.roam_wait=0.
  b.arrived=0
  b.spawn_wait=0.
  s.look=0.
  act(12.,null,clock)
  assert(s.inside and not b.all.any(func(c): return c.kind in ["fleetling","grimmaw"]),"Basin animals in the Capwood")
 for dark in [false,true]:
  ready()
  s.pack_wait=0.
  var first=until(func(): return s.pack!=null,40.,null,1500. if dark else 300.)
  # They walk in one at a time, so the game never stutters over it
  assert(first>=0. and s.mob().size()==1,"No pack came")
  act(.3,null,1500. if dark else 300.)
  assert(s.mob().size()==s.PACK and s.coming.is_empty())
  for c in s.mob(): assert(c.position.distance_to(g.pos)>40. and c.hp==15. and s.field(c.position).y<.6)
  assert(s.mob().filter(func(c): return c.plump).size()==2)
  # Two packs about, three after dark, well apart, and only ever one of them on you
  var most=s.PACKS_DARK if dark else s.PACKS
  assert(until(func(): return s.packs.size()==most and s.coming.is_empty(),40.,null,1500. if dark else 300.)>=0. and s.mob().size()==s.PACK*most,"%d packs"%s.packs.size())
  s.pack_wait=0.
  act(4.,null,1500. if dark else 300.)
  assert(s.packs.size()==most)
  ready()
  for i in 2:
   s.gather(along(10.+i*3.))
   s.packs[i].t=INF
  act(10.,func():
   full()
   assert(s.packs.filter(func(p): return p.state in ["alert","hunt"]).size()<2,"Two packs at once"),1500. if dark else 300.)
  assert(s.brawl() and s.packs.size()==2)
 # Running, they turn up in front of you and drop away behind
 for i in 40:
  ready()
  s.drifting=way*6.
  var p=s.spot("cinderling",50.,95.)
  if p!=null: assert(p.distance_to(g.pos)>49. and (p.distance_to(g.pos)>70. or b.flat(p-g.pos).dot(g.aim)<.25))
 s.drifting=way*6.
 assert(s.left_behind(g.pos-way*110.) and not s.left_behind(g.pos-way*80.) and not s.left_behind(g.pos+way*110.) and s.left_behind(g.pos+way*150.))
 s.drifting=Vector3.ZERO
 assert(not s.left_behind(g.pos-way*110.))
 # A heater or a Core's ground keeps them off
 var stove={"id":"heater","pos":along(0.)}
 g.builder.pieces.append(stove)
 assert(not s.allowed(along(4.),"cinderling") and not s.allowed(along(4.),"lanternback") and s.haven())
 g.builder.pieces.erase(stove)
 assert(s.allowed(along(4.),"cinderling") and not s.haven())

# Running, you bring them down on you. Between fights they leave you be, and they don't chase you off their ground
func manners():
 ready()
 s.rested=99.
 s.drifting=Vector3.ZERO
 assert(s.earshot(false)==s.NOTICE and s.earshot(true)==s.NOTICE_DARK)
 s.drifting=way*6.4
 assert(is_equal_approx(s.earshot(false),s.NOTICE+s.LOUD))
 s.rested=3.
 assert(s.earshot(false)==s.UNDERFOOT and s.earshot(true)==s.UNDERFOOT)
 # A pack that hears you coming goes to where you will be
 s.rested=99.
 var p=s.gather(along(0.)+way*4.)
 p.keen=true
 p.at=g.pos+way.cross(Vector3.UP)*40.
 var off=p.at.distance_to(g.pos+way*20.)
 s.drifting=way*6.4
 for i in 6: s.wander(p,false)
 assert(p.at.distance_to(g.pos)<off,"It didn't come your way")
 await surround()
 act(.3)
 assert(s.pack.state=="hunt" and s.rested==0.)
 s.pack.from=g.pos-way*(s.GROUND-3.)
 act(.1)
 assert(s.pack.state=="hunt")
 s.pack.from=g.pos-way*(s.GROUND+3.)
 act(.1)
 assert(s.pack==null or s.pack.state=="flee","It chased you off its ground")
 # Not while you are still hitting them
 await surround()
 s.pack.from=g.pos-way*(s.GROUND+3.)
 b.hurt(s.mob()[0],1.,"sling")
 act(.1)
 assert(s.pack.state=="hunt")
 ready()

# They warn you, and mean it
func temper():
 # Out of sight, out of mind
 ready()
 s.gather(along(12.))
 s.pack.t=INF
 place(along(12.)-way*(s.NOTICE+6.))
 act(3.)
 assert(s.pack.state=="roam")
 ready()
 s.gather(along(11.))
 s.pack.t=INF
 await beat(2)
 var seen=until(func(): return s.pack.state=="alert",4.)
 assert(seen>.3 and s.mob().all(func(c): return c.state=="alert"),"Never noticed you")
 # Get clear now and they let it go
 place(along(11.)-way*(s.NOTICE+9.))
 step(300.)
 assert(s.pack.state=="roam" and g.combat.health==FULL)
 # Stand there and they come, after the warning and a flare
 ready()
 s.gather(along(11.))
 s.pack.t=INF
 await beat(2)
 until(func(): return s.pack.state=="alert",4.)
 var first=until(func(): return s.mob().any(func(c): return c.state=="leap"),12.)
 assert(first>s.ALERT+s.FLARE and first<8.,"First jump after "+str(first))
 # A stone from the dark skips the warning
 ready()
 s.gather(along(12.))
 var c=s.mob()[0]
 b.hurt(c,10.,"sling")
 assert(s.pack.state=="hunt" and c.hp==5.)
 b.hurt(c,10.,"sling")
 assert(c.state=="dead","Two stones each")
 # A heater ends it
 ready()
 await surround()
 var stove={"id":"heater","pos":along(-1.)}
 g.builder.pieces.append(stove)
 act(2.3)
 assert(s.pack==null or s.pack.state=="flee","A heater did not call it off")
 g.builder.pieces.erase(stove)

# One jump, and what each answer to it gets you
func leaper():
 var c=await surround()
 c.state="flare"
 c.t=s.FLARE
 return c
func jumps():
 # Nothing: all of it
 var c=await leaper()
 var wait=until(func(): return c.state=="leap",2.)
 assert(absf(wait-s.FLARE)<.07 and c.beast.shown>.9,"Flared %.2f, frill %.2f"%[wait,c.beast.shown])
 until(func(): return c.state!="leap",2.)
 assert(c.state=="recover" and g.combat.health==FULL-s.NIP,"Bite %s %s"%[c.state,g.combat.health])
 act(.5)
 assert(c.position.distance_to(g.pos)>1.8,"It hung about after biting")
 # Block: a quarter of it, 10 stamina, and it is flat out
 c=await leaper()
 g.combat.guard_age=1.
 g.combat.was_blocking=true
 until(func(): return c.state=="stagger",3.,func():
  look(c.position)
  g.stamina=75.
  g.combat.blocking=true)
 assert(c.state=="stagger" and is_equal_approx(g.combat.health,FULL-s.NIP*.25) and is_equal_approx(g.stamina,65.),"Block %s %s %s"%[c.state,g.combat.health,g.stamina])
 g.combat.blocking=false
 act(.4)
 assert(absf(c.rig.rotation.z)>1.,"Not on its side")
 var up=until(func(): return c.state=="circle",4.)
 assert(absf(up+.4-s.FLAT)<.15,"Down "+str(up))
 # Parry: nothing lost, and the rest think again
 c=await leaper()
 until(func(): return c.state=="stagger",3.,func():
  look(c.position)
  if c.state=="leap" and c.position.distance_to(g.pos)<2.6 and not g.combat.blocking:
   g.combat.lowered=9.
   g.combat.blocking=true
   g.combat.was_blocking=false
   g.combat.guard(DT))
 assert(c.state=="stagger" and g.combat.health==FULL and s.pack.back>1.5,"Parry %s %s"%[c.state,g.combat.health])
 g.combat.blocking=false
 # Dodge: it goes by
 c=await leaper()
 until(func(): return c.state=="recover",3.,func():
  if c.state=="leap" and g.combat.dodging<=0.: g.combat.dodge(way.cross(Vector3.UP))
  if g.combat.dodging>0.: place(g.pos+g.combat.dodge_dir*g.combat.DODGE_SPEED*DT,c.position))
 assert(g.combat.health==FULL,"Dodge "+str(g.combat.health))
 # A thrust kills one, wherever it is in reach
 c=await surround("stagger")
 c.t=9.
 c.position=along(2.4)
 look(c.position)
 g.combat.cooldown=0.
 assert(g.combat.attack() and g.combat.land()==c and c.state=="dead","A thrust missed it")
 # A stone finds something this low, and not the air beside it
 c=await surround()
 c.position=along(6.)
 var eye=g.pos+Vector3.UP*1.66
 var to=c.position+Vector3.UP*.45-eye
 assert(b.on_path(eye,eye+to*1.1)==c and b.on_path(eye,eye+to.rotated(Vector3.UP,.2)*1.1)==null)
 # Never through a wall or a trunk
 var trunk=along(3.)
 b.trunks_near(trunk).append(Vector3(trunk.x,.6,trunk.z))
 assert(not s.lane(c))
 b.far_blocks.clear()
 assert(s.lane(c))
 # Left alone for half a minute: two in the air at most, and they keep out of a spear's reach between jumps
 ready()
 s.gather(along(8.))
 s.hunt(s.pack,s.mob())
 await beat(2)
 var most=[0,0,0]
 act(30.,func():
  full()
  var up_now=s.mob().filter(func(x): return x.state in ["flare","leap"]).size()
  most[0]=maxi(most[0],up_now)
  for x in s.mob():
   if x.state=="circle" and x.since>0.:
    most[1]+=1
    if x.position.distance_to(g.pos)<3.4: most[2]+=1)
 assert(most[0]==s.PAIR,"At once: "+str(most[0]))
 assert(most[2]<most[1]*.12,"Loitering in reach: %d of %d"%[most[2],most[1]])
 # Even when every one of them is ready to go at the same moment
 most[0]=0
 act(6.,func():
  full()
  s.pack.next=0.
  for x in s.mob(): x.rest=minf(x.rest,0.)
  most[0]=maxi(most[0],s.mob().filter(func(x): return x.state in ["flare","leap"]).size()))
 assert(most[0]==s.PAIR,"At once, pressed: "+str(most[0]))

# Three dead and the rest leave
func broken():
 var c=await surround()
 var mates=s.mob()
 for i in 3:
  assert(s.pack.state=="hunt")
  b.hurt(mates[i],15.,"spear")
 assert(s.pack.state=="flee" and s.cleared.size()==1 and s.cleared[0][0]=="cinderling" and s.mob().size()==2)
 var gone=until(func(): return s.mob().is_empty(),25.)
 assert(gone>0. and gone<20. and g.combat.health==FULL,"Still here after %s"%gone)
 step(300.)
 assert(s.pack==null)
 # Nothing takes their place for a while. A hundred metres on, the forest hasn't heard
 var here=Vector3(s.cleared[0][1],0,s.cleared[0][2])
 assert(not s.vacant(here+way*60.,"cinderling") and s.vacant(here+way*60.,"lanternback") and s.vacant(here+way*(s.CLEARED+5.),"cinderling"))
 s.cleared[0][3]=g.elapsed-1.
 assert(s.vacant(here+way*60.,"cinderling"))
 s.look=0.
 step(300.)
 assert(s.cleared.is_empty())

# The gold: stamina, never health
func clouds():
 ready()
 s.puff(g.pos)
 cap.exposure=0.
 act(3.,func(): cap.tick(g,DT))
 var dose=cap.exposure
 assert(dose>.3 and cap.recovery()<.92 and g.combat.health==FULL,"Dose "+str(dose))
 # Two at once are no worse
 cap.exposure=0.
 s.puffs.clear()
 for i in 3: s.puff(g.pos)
 act(3.,func(): cap.tick(g,DT))
 assert(absf(cap.exposure-dose)<.02)
 act(3.2)
 assert(s.puffs.is_empty())
 # Step outside it and it does nothing
 cap.exposure=0.
 s.puff(g.pos+way*(s.PUFF+.4))
 act(1.)
 assert(cap.exposure==0.)
 g.shelter.sheltered=true
 s.puff(g.pos)
 act(1.)
 assert(cap.exposure==0.,"Breathed it through a roof")
 g.shelter.sheltered=false
 s.reset()

func empty_pack():
 g.bag=[0,0,0,0,0,0]
 g.food.pantry.haunch=0
 g.inventory.slots.fill(null)
 g.inventory.publish()
func loot():
 for plump in [false,true]:
  ready()
  empty_pack()
  var c=s.spawn("cinderling",along(1.4))
  c.plump=plump
  b.hurt(c,99.,"spear")
  g.find_target()
  assert(g.carcass==c and g.prompt=="HOLD E    Cut out the hardcap",g.prompt)
  for i in 60: b.cut(DT,true)
  assert(g.inventory.stash("hardcap")==1 and c.cuts==(1 if plump else 2) and c.beast.shorn)
  g.carcass=c
  for i in 60: b.cut(DT,true)
  assert(c.cuts==2 and g.food.pantry.haunch==(1 if plump else 0) and g.inventory.stash("hardcap")==1)
 for by in ["spear","sling"]:
  ready()
  empty_pack()
  var c=s.spawn("lanternback",along(1.9))
  while c.state!="dead": b.hurt(c,10.,by)
  g.find_target()
  assert(g.carcass==c and g.prompt=="HOLD E    Take the spore leather",g.prompt)
  for i in 155: b.cut(DT,true)
  assert(c.cuts==1 and g.inventory.stash("spore_leather")==(2 if by=="spear" else 1),by)
  assert(b.carcass_prompt(c)=="HOLD E    Butcher the Lanternback")
  g.carcass=c
  for i in 155: b.cut(DT,true)
  assert(c.cuts==2 and g.food.pantry.haunch==3 and g.bag[5]==0)
 empty_pack()

func saves():
 ready()
 var c=s.spawn("cinderling",along(2.))
 c.plump=true
 b.hurt(c,99.)
 var d=s.spawn("lanternback",along(6.))
 b.hurt(d,99.)
 s.gather(along(12.))
 s.clear_out(d,120.)
 s.told={"puff":true,"lanternback":true}
 var kept=JSON.stringify(b.serialize())
 b.deserialize(JSON.parse_string(kept))
 assert(JSON.stringify(b.serialize())==kept,kept)
 assert(b.all.size()==2 and b.all[0].plump and s.pack==null and s.cleared.size()==2 and s.told.has("puff"))
 # Nonsense in a save is ignored
 for bad in [null,[],{"cleared":"x","told":4},{"herd":-9.,"pack":600.},{"cleared":[4,["strider",1,2,3],["cinderling","x",0,0],["cinderling",0,0,1e12],["ambermaw",1]],"told":[3,"broken"]}]:
  s.deserialize(bad)
  assert(s.cleared.is_empty() and s.herd_wait==0. and s.pack_wait==0. and s.maw.wait==0. and s.hush.wait==0.)
 # A new dawn doesn't snatch a pack out of a fight, going down does
 await surround()
 b.clear_wild(false)
 assert(s.mob().size()==s.PACK)
 b.clear_wild()
 assert(s.mob().is_empty() and s.pack==null)
 # Your Grimmaw takes your side
 c=await surround()
 var pet=b.spawn("grimmaw",along(4.,1.))
 pet.pet=true
 b.companion=pet
 c.position=along(4.)
 for i in 90: b.pets.run(pet,DT,false)
 assert(pet.state=="guard" and s.mob().any(func(o): return o.hp<15.) or s.mob().size()<s.PACK,"It watched")
 b.all.erase(pet)
 pet.queue_free()
 b.companion=null

func herd():
 ready()
 s.herd_wait=0.
 s.look=0.
 assert(until(func(): return not s.herd().is_empty() and s.coming.is_empty(),40.)>=0.,"No herd came")
 var all=s.herd()
 assert(all.size() in [2,3])
 for c in all: assert(c.position.distance_to(g.pos)>30. and s.field(c.position).y>.4 and c.hp==60.)
 # They feed, they wade, and they stay in the garden
 for c in all: c.anchor=c.position
 var ate=[false]
 act(40.,func():
  if s.herd().any(func(c): return c.state=="eat"): ate[0]=true)
 assert(ate[0] and s.herd().all(func(c): return s.field(c.position).y>.35))
 # Two herds to a stretch of garden, no more
 s.herd_wait=0.
 act(20.)
 assert(s.herds() in [1,s.HERDS])
 # At night they stand with their fans shut, wherever you find them
 act(2.,null,1500.)
 assert(s.herd().all(func(c): return c.state=="roost" and c.beast.shown<.1))
 ready()
 s.herd_wait=0.
 assert(until(func(): return not s.herd().is_empty(),40.,null,1500.)>=0.)
 act(2.,null,1500.)
 assert(s.herd().all(func(c): return c.state=="roost" and c.beast.shown<.1))

# Twice: five bolts, each slower, and it is spent in the gold
func flight():
 var thick=0.
 # One run can end up anywhere, so take six, and the same six whatever was tested before
 s.rng.seed=200
 for n in 6:
  ready()
  var c=s.spawn("lanternback",along(8.+n%3))
  var mate=s.spawn("lanternback",along(8.+n%3,-2.))
  await beat(1)
  step(300.)
  assert(c.state=="bolt" and mate.state=="bolt","They stood there")
  var fast=[]
  var state="bolt"
  var secs=0.
  while c.state!="winded" and secs<90.:
   var d=c.position-g.pos
   d.y=0.
   if d.length()>9.: place(g.world.ground(g.pos.x+d.normalized().x*6.*DT,g.pos.z+d.normalized().z*6.*DT),c.position)
   step(300.)
   if c.state=="bolt" and c.pace>0. and (fast.is_empty() or c.pace<fast[-1]-.1): fast.append(c.pace)
   secs+=DT
  assert(c.state=="winded" and fast.size()==5 and is_equal_approx(fast[0],s.FAST),"Bolts "+str(fast))
  assert(secs>10. and secs<60.,"Caught after "+str(secs))
  thick+=s.haze(c.position)/6.
  # Let it be and it gets its breath back
  if n==0:
   var back=until(func(): return c.state!="winded",10.)
   assert(absf(back-s.SPENT)<.2 and c.wind==s.BOLT*2.,"Rested "+str(back))
 assert(thick>.45,"They run past the haze: %.2f"%thick)

# What you see of it is what you bump into, and what a stone hits
func bulk():
 for dead in [false,true]:
  ready()
  var c=s.spawn("lanternback",along(6.))
  b.turn(c,way,1.,50.)
  c.dir=way
  c.state="winded"
  c.wind=0.
  c.t=99.
  if dead: b.hurt(c,99.)
  for i in 45: b.animate(c,DT)
  var side=way.cross(Vector3.UP)
  for off in ([-.3,0.,.3] if not dead else [0.]):
   var near=INF
   place(along(6.+off,-3.5))
   for i in 80:
    var q=g.pos+side*4.*DT
    if (q-along(6.+off)).dot(side)<0.: place(g.world.ground(q.x,q.z))
    s.lean(DT)
    near=minf(near,(along(6.+off)-g.pos).dot(side))
   assert(near>.45 and near<(1.4 if not dead else 3.2),"Stopped %.2f from it"%near)
  if dead: continue
  var parts=c.beast.solid()
  var up=Vector3.UP
  # Down through its neck and its muzzle a stone lands. Past the end of its nose, over its neck and between its legs it flies on
  for p in [parts[1],parts[2],parts[3]]:
   var mid=(p[0]+p[1])*.5
   assert(b.on_path(mid-side*4.,mid+side*4.)==c,"Through its neck")
  assert(b.on_path(parts[3][1]+way*.6-side*4.,parts[3][1]+way*.6+side*4.)==null)
  assert(b.on_path(parts[2][0]+up*.8-side*4.,parts[2][0]+up*.8+side*4.)==null)
  assert(b.on_path(c.position+up*.6-side*4.,c.position+up*.6+side*4.)==null)

func spent(side):
 ready()
 var c=s.spawn("lanternback",along(3.))
 b.turn(c,-way*side,1.,50.)
 c.dir=-way*side
 c.state="winded"
 c.wind=0.
 c.t=s.SPENT
 c.rest=0.
 place(along(.8),c.position)
 s.stood=g.pos
 await beat(1)
 return c
func kick():
 # In front of it, nothing
 var c=await spent(1.)
 act(3.)
 assert(c.state=="winded" and g.combat.health==FULL,"Kicked forwards")
 # Two clean thrusts finish it
 b.hurt(c,15.,"spear")
 assert(c.hp==30.)
 b.hurt(c,15.,"spear")
 assert(c.state=="dead" and s.cleared[-1][0]=="lanternback" and s.cleared[-1][3]>g.elapsed+s.HERD_AGAIN-2.)
 # Behind it: one hind foot comes up, then 12
 c=await spent(-1.)
 step(300.)
 assert(c.state=="kick")
 act(.4)
 assert(g.combat.health==FULL and maxf(c.beast.paws[1].y,c.beast.paws[3].y)>.2,"No tell")
 act(.4)
 assert(g.combat.health==FULL-s.KICK and c.state=="winded","Kick "+str(g.combat.health))
 # Turned aside, it gives that up
 c=await spent(-1.)
 until(func(): return c.sure,2.,func():
  if c.state=="kick" and c.t<.15 and not g.combat.blocking:
   g.combat.lowered=9.
   g.combat.blocking=true
   g.combat.was_blocking=false
   g.combat.guard(DT))
 assert(c.sure and g.combat.health==FULL)
 g.combat.blocking=false
 act(3.)
 assert(g.combat.health==FULL and c.state=="winded")
 # Step out from behind it in time and it finds nothing
 c=await spent(-1.)
 step(300.)
 place(along(-2.),c.position)
 act(1.)
 assert(g.combat.health==FULL)

# Going down in the middle of it clears everything and breaks nothing
func downed():
 var c=await leaper()
 g.combat.health=1.
 until(func(): return s.pack==null,4.)
 assert(s.pack==null and s.mob().is_empty() and g.combat.health>0.)
 act(.5)
