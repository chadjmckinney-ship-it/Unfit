extends RefCounted
# Old Mother Cap's rules, played at her own den through the calls the game makes. Run from landing.gd verify().
const STEP=1./30.
var g
var b
var m
var cap

func beat(n=1):
 for i in n: await g.get_tree().physics_frame

func stand(x,z,look_=true):
 var p=m.ground.floor_at(m.base.x+x,m.base.z+z)
 g.set_player_pos(p+Vector3.UP*.05)
 g.combat.shove=Vector3.ZERO
 m.stood=g.pos
 m.drift=Vector3.ZERO
 if look_: aim()
func aim():
 var d=m.chambers()[0][0]-(g.pos+Vector3.UP*1.66)
 g.yaw=atan2(-d.x,-d.z)
 g.pitch=atan2(d.y,Vector2(d.x,d.z).length())
 g.update_camera()
# Fed, because a charge or a stomp is more than an empty stomach survives
const FULL=140.
func full():
 g.food.active=[{"id":"breakwater_roast","left":1800.}]
 g.combat.health=FULL

func run_(secs,hold=true):
 var here=g.pos
 for i in ceili(secs/STEP):
  if hold:
   g.set_player_pos(here)
   g.combat.shove=Vector3.ZERO
   m.stood=here
  full()
  m.tick(STEP)
func until(state_,secs=30.):
 var here=g.pos
 for i in ceili(secs/STEP):
  if m.state==state_: return true
  g.set_player_pos(here)
  g.combat.shove=Vector3.ZERO
  m.stood=here
  full()
  m.tick(STEP)
 return m.state==state_
# Awake and in a state, everything else out of the way
func set_state(state_,secs=9.):
 if m.state=="asleep": m.wake()
 m.body.awake=1.
 for l in m.body.limbs: l.track=[]
 m.later.clear()
 m.ground.clear_all()
 m.go(state_,secs)
 m.left=0
 m.wait=9.
 m.bombs_in=99.
func bare():
 set_state("open",30.)
 for i in 40: m.tick(STEP)
 assert(m.bared())
# A real shot, from where you stand, at her heart. Returns what it took off her
func shoot(leave=null):
 var was=m.hp
 var c=m.chambers()[0][0]
 var from=g.pos+Vector3.UP*1.6
 var ball=Node3D.new()
 g.combat.add_child(ball)
 ball.position=from
 var way=(c-from).normalized()
 g.combat.shots.append({"node":ball,"by":"sling","damage":10.,"vel":way*34.+Vector3.UP*.1*(c-from).length(),"life":2.5})
 await beat(2)
 var n=0
 while not g.combat.shots.is_empty() and n<90:
  n+=1
  if leave!=null and n==3: stand(leave.x,leave.z)
  g.combat.fly(STEP*.5)
 assert(g.combat.shots.is_empty())
 return was-m.hp

func run(game):
 g=game
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 b=g.creatures
 m=g.mother
 cap=g.world.wilds.cap
 var rec=g.world.wilds.distress.dens[1]
 g.set_player_pos(g.world.ground(rec.p.x,rec.p.y-20.))
 for i in 600:
  if g.world.wilds.pending.is_empty(): break
  await g.get_tree().process_frame
 await beat(3)
 b.clear_wild()
 g.combat.blocking=false
 g.combat.dodging=0.
 m.tick(STEP)
 assert(is_instance_valid(m.body) and m.plates.solids.size()==4 and m.state=="asleep")
 var tile=g.world.wilds.tiles[g.world.wilds.cell(rec.p)]
 await clearing(rec,tile)
 await waking()
 await immunity()
 everywhere()
 await stages()
 breath()
 voices()
 bombs()
 running_out()
 await endings(rec)
 m=null
 assert(g.records.write_slot(g.save_path,original) and g.load_game())

func clearing(rec,tile):
 var grove=tile.trees.filter(func(t): return "/grove" in t.key)
 assert(grove.size()>=6)
 for tree in grove:
  var off=Vector2(tree.pos.x-rec.p.x,tree.pos.z-rec.p.y)
  # Past the end of a limb, and near enough to run to
  assert(off.length()>13. and off.length()<17.)
  assert(tree.body.get_meta("harvestable")==tree and tree.blocker_idx==-1 and tree.block in tile.blocks)
 # Room to leave between them
 var out=0
 for k in 72:
  var way=Vector3(sin(k*TAU/72.),0,-cos(k*TAU/72.))
  stand(way.x*10.,way.z*10.,false)
  if not g.player.test_move(g.player.global_transform,way*9.): out+=1
 assert(out>36)
 # Cut one and it stays cut, like any other
 var tree=grove[0]
 cap.fell(g.world.wilds,tree)
 assert(cap.picked.has(tree.key) and tree.body.collision_layer==0)
 assert(not b.life.allowed(m.base+Vector3(12,0,0),"cinderling"))
 print("PASS Old Mother Cap's clearing: trees to hide behind, ways out, nothing else living in it")

func waking():
 # From outside she only shuts
 stand(0.,-16.)
 assert(not m.reaches(g.pos))
 assert(await shoot()==0.)
 run_(.5)
 assert(m.state=="asleep" and m.body.shut==1.)
 run_(3.)
 assert(m.body.shut==0.)
 # Standing about beside her does nothing, day in day out
 stand(0.,-4.6)
 run_(20.)
 assert(m.state=="asleep" and m.hp==m.HEALTH)
 # Your hand on it does
 g.trip.radio.found[1]=true
 aim()
 assert(m.prompt().contains("Reach for the heart") and g.trip.prompt()=="")
 g.find_target()
 assert(g.prompt.contains("Reach for the heart"))
 assert(m.interact() and m.state=="waking")
 assert(m.met)
 m.calm()
 stand(0.,-7.)
 await shoot()
 assert(m.state=="waking")
 # Trunk where it was, whatever she does
 var spot=m.body.global_position
 run_(30.)
 assert(m.body.global_position==spot and m.fighting())
 assert(m.body.awake==1. and g.weather.veil.find_body(m.den)==m.body)
 m.calm()
 print("PASS Old Mother Cap sleeps until you touch her")

# Lines straight in at her heart, side by side: how many a plate stops
func plated():
 var n=0
 var c=m.chambers()[0][0]
 await beat(3)
 for x in range(-3,2): for y in range(-1,3):
  var from=c+Vector3(x*.3,y*.3,-4.)
  var wall=g.creatures.ray(from,from+Vector3(0,0,5.),1)
  if not wall.is_empty() and m.plates.owns(wall.collider): n+=1
 return n

func immunity():
 stand(0.,-7.5)
 bare()
 assert(await shoot()==10.)
 # The same shot, but you step back out of her reach while it is in the air
 bare()
 stand(0.,-10.6)
 assert(await shoot(Vector3(0,0,-11.6))==0.)
 # Out there she shuts at once, and nothing goes in
 stand(0.,-11.5)
 m.tick(STEP)
 assert(m.state=="guarded" and m.body.shut==1.)
 for reach in [12.,14.,17.]:
  stand(0.,-reach)
  assert(await shoot()==0.)
 # Nor off a tower
 stand(0.,-6.)
 assert(m.reaches(g.pos) and not m.reaches(g.pos+Vector3.UP*4.))
 # Back inside, she comes at you first and opens afterwards
 var saw=[]
 stand(0.,-8.)
 var here=g.pos
 for i in 400:
  if saw.is_empty() or saw[-1]!=m.state: saw.append(m.state)
  if m.state=="open": break
  g.set_player_pos(here)
  g.combat.shove=Vector3.ZERO
  full()
  m.stood=here
  m.tick(STEP)
 assert(saw==["guarded","attack","open"],str(saw))
 # Shut, the plates stop it; bark never lets anything in
 set_state("attack")
 for i in 40: m.tick(STEP)
 assert(not m.bared())
 stand(0.,-7.)
 assert(await shoot()==0.)
 var shut=await plated()
 # The odd line finds the seam between two of them, and the light behind it
 assert(shut>=18,str(shut))
 bare()
 var wide=await plated()
 assert(wide==0,str(wide))
 # A spear at her heart, and one at her roots
 g.combat.held=1
 stand(0.,-4.7)
 var was=m.hp
 assert(g.combat.land()==m and m.hp==was-15.)
 stand(4.6,-6.4)
 g.yaw=atan2(-(-1.),-(1.))
 g.pitch=-.35
 g.update_camera()
 was=m.hp
 g.combat.land()
 assert(m.hp==was)
 # Nobody is caught when they swing out or swing shut on him
 for x in [-.8,0.,.8]:
  set_state("attack")
  m.wait=9.
  for i in 40: m.tick(STEP)
  stand(x,-3.95)
  await beat()
  m.go("open",9.)
  for i in 60:
   m.tick(STEP)
   g.combat.tick(STEP)
   full()
   g.move_player(STEP,Vector3.ZERO,false)
   if i%6==0: await beat()
  m.breathe_out()
  for i in 40:
   m.tick(STEP)
   g.combat.tick(STEP)
   full()
   g.move_player(STEP,Vector3.ZERO,false)
   if i%6==0: await beat()
  var from=g.pos
  for i in 30:
   g.move_player(STEP,Vector3(0,0,-1),false)
   if i%6==0: await beat()
  assert(g.pos.z<from.z-2.,"Caught by her plates at %.1f"%x)
 m.calm()
 print("PASS Old Mother Cap shuts beyond her reach, and only her open heart can be hurt")

# Nowhere in her clearing is safe, behind her included
func everywhere():
 var tried=0
 for ring in [4.5,7.,9.,10.8]:
  for k in 8:
   var a=(k+.5*(tried%2))*TAU/8.
   stand(sin(a)*ring,-cos(a)*ring,false)
   if g.player.test_move(g.player.global_transform,Vector3.UP*.02,null,.001,true): continue
   tried+=1
   var here=g.pos
   m.calm()
   set_state("attack")
   m.left=99
   m.wait=0.
   full()
   var hit=false
   for i in 420:
    g.set_player_pos(here)
    g.combat.shove=Vector3.ZERO
    m.stood=here
    m.tick(STEP)
    if g.combat.health<FULL:
     hit=true
     break
   assert(hit,"Safe spot at %.1f m, bearing %d"%[ring,rad_to_deg(a)])
 assert(tried>=20)
 m.calm()
 print("PASS Old Mother Cap reaches every side of herself from %d spots"%tried)

func stages():
 stand(0.,-7.)
 bare()
 m.wound(1e6)
 # One blow never takes two caps
 assert(m.lost==1 and m.state=="flinch" and is_equal_approx(m.hp,m.HEALTH*m.FIRST))
 assert(until("open"))
 assert(m.alight.x==1. and m.alight.y+m.alight.z==1.)
 m.wound(m.hp-m.HEALTH*m.MAD-1.)
 assert(m.lost==1)
 m.wound(2.)
 assert(m.lost==2 and is_equal_approx(m.hp,m.HEALTH*.35))
 assert(until("rage",4.) and until("attack",6.))
 run_(1.2)
 assert(m.body.mad==1. and m.body.pace>1.2 and m.alight==Vector3(1,0,0))
 # Two blows at once, a fence of roots, and the big breath, none of which she had before
 var seen={}
 for i in 40:
  set_state("attack")
  m.last="rage"
  stand([0.,5.,-6.,2.][i%4],[-6.5,-6.,-4.,7.][i%4],false)
  seen[m.choose()[0]]=true
 for id in ["double","cage","scissors"]: assert(seen.has(id),id)
 m.calm()
 set_state("attack")
 for i in 60:
  stand([0.,5.,-6.,2.][i%4],[-6.5,-6.,-4.,7.][i%4],false)
  assert(m.choose()[0] in ["slam","sweep","root"])
 m.calm()
 print("PASS Old Mother Cap loses a cap at 67% and goes mad at 35%")

func breath():
 stand(0.,-7.)
 m.wake()
 m.lost=2
 m.alight=Vector3(1,0,0)
 m.last="slam"
 # In the open it catches you once, wherever it throws you
 set_state("attack")
 m.inhale()
 assert(m.state=="inhale")
 var worst=60.
 for i in 200:
  full()
  m.tick(STEP)
  if g.combat.health<FULL: worst-=FULL-g.combat.health
  if m.state=="hang": break
 assert(m.state=="hang" and absf(60.-worst-m.BLAST*(1.-g.combat.damage_reduction()*.01))<.01)
 # Emptied out, she lies open
 stand(0.,-5.)
 run_(1.2)
 assert(m.bared() and m.body.drained>.9)
 # but not to someone who stays out there
 stand(0.,-13.)
 run_(.5)
 assert(not m.bared())
 # Behind a trunk it goes by
 var trees=g.world.wilds.tiles[g.world.wilds.cell(Vector2(m.base.x,m.base.z))].trees.filter(func(t): return "/grove" in t.key and not t.taken)
 for tree in trees:
  var way=m.flat(tree.pos-m.base)
  var at=tree.pos+way*2.2-m.base
  stand(at.x,at.z,false)
  set_state("attack")
  m.blast()
  var here=g.pos
  for i in 40:
   full()
   m.tick(STEP)
   assert(g.combat.health==FULL and g.pos==here)
 m.calm()
 print("PASS Old Mother Cap's breath is stopped by a trunk and by nothing else")

# Every blow has its own sound, a warning ends as the blow lands, and nothing else cuts her breath short
func voices():
 var v=m.voice
 for id in v.CLIPS: assert(v.CLIPS[id] and v.CLIPS[id].get_length()>.1 and v.MIX.has(id),id)
 stand(0.,-7.)
 for pace in [1.,1.24]:
  set_state("attack")
  m.body.pace=pace
  m.act("slam",1)
  var up=v.limbs[v.limb_i]
  assert(up.stream==v.CLIPS.heave and absf(up.stream.get_length()/up.pitch_scale-m.body.SLAM/pace)<.12)
 m.calm()
 set_state("attack")
 m.inhale()
 assert(v.lungs.stream==v.CLIPS.draw and is_equal_approx(v.lungs.pitch_scale,1.))
 assert(absf(v.CLIPS.draw.get_length()-m.INHALE)<.1)
 # A ring of roots, a slam, a chip and a pod, and she is still drawing in
 for i in 11: m.sound("burst",g.pos)
 for id in ["slam","tink","pop","heave","sweep","roots"]: m.sound(id,g.pos)
 assert(v.lungs.stream==v.CLIPS.draw and v.lungs.playing)
 # Five pods at once are five booms, and roots coming up under them take none away
 for i in 5: m.sound("pop",g.pos)
 for i in 11: m.sound("burst",g.pos)
 assert(v.pods.all(func(p): return p.playing and p.stream==v.CLIPS.pop))
 m.blast()
 assert(v.lungs.stream==v.CLIPS.blast)
 # Her last cap breaking is heard under the groan that follows it
 m.sound("crack")
 m.sound("last")
 assert(v.breaks.playing and v.lungs.stream==v.CLIPS.last)
 m.calm()
 assert(v.players().all(func(p): return not p.playing))
 print("PASS Old Mother Cap's sounds: each blow has its own, warnings end on the blow, her breath is never cut off")

func bombs():
 stand(6.,-6.)
 m.wake()
 set_state("open",30.)
 cap.exposure=0.
 m.shed(5)
 assert(m.ground.bombs.size()==5)
 for p in m.ground.bombs: assert(Vector2(p.to.x-m.base.x,p.to.z-m.base.z).length()<=m.RADIUS and p.wait>1.5)
 # One is meant for you. Stay and it costs you, move and it doesn't
 var clouds=b.life.puffs.size()
 var hurt=false
 for i in 90:
  full()
  stand(6.,-6.,false)
  m.bombs_in=99.
  m.tick(STEP)
  if g.combat.health<FULL: hurt=true
 assert(hurt and cap.exposure>.1 and b.life.puffs.size()==clouds+5)
 stand(-6.,-6.)
 m.ground.shed(m.base+Vector3.UP*9.,m.base+Vector3(6,0,-6),1.)
 for i in 40:
  full()
  stand(-6.,-6.,false)
  m.tick(STEP)
  assert(g.combat.health==FULL)
 b.life.drift(99.)
 cap.exposure=0.
 m.calm()
 print("PASS Old Mother Cap's pods fall where the rings say")

func running_out():
 stand(0.,-7.)
 bare()
 m.wound(1e6)
 assert(m.lost==1)
 until("attack")
 m.clock=m.LIMIT-m.TIRING-.1
 run_(.3)
 assert(m.told and m.fighting())
 m.clock=m.LIMIT
 assert(until("fold",6.))
 assert(m.body.shut==1.)
 var was=m.hp
 m.hurt(50.,"spear",{"what":"heart","at":m.base})
 assert(m.hp==was)
 assert(until("asleep",14.))
 # All of it back, and she can be woken again
 run_(3.)
 assert(m.hp==m.HEALTH and m.lost==0 and m.body.caps==Vector3.ONE and m.body.awake==0. and not m.won)
 assert(m.wake()==null and m.state=="waking" and m.clock==0.)
 # Walk right away and it is the same
 stand(0.,-m.EDGE-2.)
 m.tick(STEP)
 assert(m.state=="asleep" and m.hp==m.HEALTH)
 # and so does staying out of reach
 stand(0.,-7.)
 m.wake()
 run_(4.)
 stand(0.,-20.)
 run_(m.PATIENCE+8.)
 assert(m.state in ["fold","mend","asleep"])
 m.calm()
 print("PASS Old Mother Cap folds back in after four minutes and heals")

func endings(rec):
 var cook=g.rescue.cook
 for spare in [true,false]:
  m.deserialize(null)
  cook.stage=cook.WAITING
  stand(0.,-5.)
  empty_pack()
  bare()
  for i in 3:
   if i: until("open",40.)
   m.wound(1e6)
  assert(m.state=="spent" and m.won and m.hp==0.)
  run_(3.)
  assert(m.body.spent==1. and m.body.heart==1. and cook.stage==cook.FILTER)
  # Bodd's part comes first
  aim()
  g.find_target()
  assert(g.prompt.contains("filter organ"))
  g.interact()
  assert(cook.stage==cook.ORGAN)
  # and the first two pieces of amber with it, once
  assert(m.gift.given and held("heart_amber")==2)
  m.gift.first()
  assert(held("heart_amber")==2)
  g.find_target()
  assert(g.prompt.contains("Let her sleep"))
  if spare:
   assert(m.interact() and m.spared and m.state=="sated")
   run_(12.)
   assert(m.body.awake==0. and m.body.caps==Vector3.ONE and m.prompt().contains("3 days"))
   # She won't get up for you twice
   m.hurt(50.,"spear",{"what":"heart","at":m.base})
   run_(1.)
   assert(m.state=="sated" and not m.killed)
   tribute()
  else:
   g.combat.held=1
   assert(g.combat.land()==m and m.killed and m.state=="dead")
   run_(3.)
   assert(m.body.heart==0. and m.body.caps==Vector3.ZERO and m.prompt().contains("Cut out"))
   butcher()
  # It stays that way
  var kept=JSON.parse_string(JSON.stringify(m.serialize()))
  assert(g.save_game() and g.records.read_slot(g.save_path).mother==kept)
  m.deserialize(kept)
  assert(m.spared==spare and m.killed!=spare and m.body.spent==(0. if spare else 1.))
  m.tick(STEP)
  assert(m.state==("sated" if spare else "dead"))
 for bad in [null,5,{"won":3},{"won":false,"killed":true}]:
  m.deserialize(bad)
  assert(m.state=="asleep" and not m.killed and not m.won)
 # Her den coming and going underneath her
 stand(0.,-7.)
 m.wake()
 run_(5.)
 g.set_player_pos(g.world.ground(rec.p.x+600.,rec.p.y))
 for i in 5: m.tick(STEP)
 assert(m.body==null and m.state=="asleep" and m.ground.roots.is_empty())
 await beat(2)
 print("PASS Old Mother Cap can be spared or finished, and stays as you left her")

func held(id): return g.inventory.total(g.inventory.slots,id)
func empty_pack():
 g.inventory.slots=g.inventory.empty(g.inventory.capacity())
 g.inventory.publish()
# Spared: a piece every three days, however long you are gone
func tribute():
 var gift=m.gift
 var day=g.elapsed
 stand(0.,-3.4)
 assert(gift.ripe()==0 and m.prompt().contains("3 days"))
 g.elapsed+=2*g.Clock.DAY
 assert(m.prompt().contains("tomorrow") and gift.ripe()==0)
 g.elapsed+=g.Clock.DAY
 m.tick(STEP)
 assert(gift.ripe()==1 and gift.lumps.size()==1 and m.prompt().contains("+1"))
 assert(m.interact() and held("heart_amber")==3 and gift.ripe()==0)
 m.tick(STEP)
 assert(gift.lumps.is_empty())
 # Away for a month and a bit: it all waited, and the part grown piece isn't lost
 g.elapsed+=32*g.Clock.DAY
 assert(gift.ripe()==10)
 m.tick(STEP)
 assert(gift.lumps.size()==3)
 var kept=JSON.parse_string(JSON.stringify(m.serialize()))
 m.deserialize(kept)
 m.tick(STEP)
 assert(m.state=="sated" and gift.ripe()==10 and gift.given)
 stand(0.,-3.4)
 assert(m.interact() and held("heart_amber")==13 and m.prompt().contains("ready tomorrow"))
 # From across the clearing there is nothing to press
 stand(0.,-9.)
 assert(m.prompt()=="")
 g.elapsed=day
 # A save from before any of this: she owes the first two
 m.deserialize({"won":true,"spared":true})
 m.tick(STEP)
 stand(0.,-3.4)
 assert(gift.ripe()==2 and m.interact() and held("heart_amber")==15 and gift.ripe()==0)
 trait_()
 print("PASS Old Mother Cap spared grows heart amber every three days")
# Living in her breath
func trait_():
 var f=g.food
 var brew=f.FOODS.filter(func(d): return f.tainted(d))
 var plain=f.FOODS.filter(func(d): return not f.tainted(d))
 assert(not brew.is_empty() and not plain.is_empty())
 for d in brew: assert(f.lasts(d)==d.secs*1.5)
 for d in plain: assert(f.lasts(d)==d.secs)
 var strong=cap.spore_resistance()
 m.won=false
 assert(f.lasts(brew[0])==brew[0].secs)
 var weak=cap.spore_resistance()
 m.won=true
 assert(absf((1.-strong)-(1.-weak)*.75)<.001)
# Killed: three cuts, and then nothing, ever
func butcher():
 var gift=m.gift
 stand(0.,-3.4)
 empty_pack()
 g.combat.held=1
 assert(gift.ripe()==0)
 # Let go and it doesn't count itself down
 assert(not gift.work(1.,false) and gift.left==0.)
 for i in 3:
  assert(m.prompt()!="")
  var n=0
  while gift.cuts==i and n<400:
   assert(gift.work(STEP,true))
   n+=1
  assert(n*STEP>3. and n*STEP<7.)
  m.tick(STEP)
 assert(held("heart_amber")==4 and held("resin")==12 and held("cinderwood")==30 and held("mycelium_fiber")==20)
 assert(m.prompt()=="" and not gift.work(9.,true) and m.body.bare==1.)
 g.elapsed+=60*g.Clock.DAY
 assert(gift.ripe()==0 and m.prompt()=="")
 var kept=JSON.parse_string(JSON.stringify(m.serialize()))
 m.deserialize(kept)
 m.tick(STEP)
 assert(gift.cuts==3 and m.prompt()=="")
 g.elapsed-=60*g.Clock.DAY
 # Cut before the amber was ever handed over, from an old save: the first two come out as well
 m.deserialize({"won":true,"killed":true})
 m.tick(STEP)
 empty_pack()
 while gift.cuts==0: gift.work(STEP,true)
 assert(held("heart_amber")==6)
 # A full pack leaves it on the ground and loses nothing
 for i in g.inventory.slots.size(): g.inventory.slots[i]=["stone",50]
 g.inventory.publish()
 while gift.cuts==1: gift.work(STEP,true)
 assert(held("cinderwood")==0 and gift.cuts==2)
 empty_pack()
 gift.cuts=3
 print("PASS Old Mother Cap killed is cut up once for everything she had")
