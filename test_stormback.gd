extends RefCounted
# The Stormback's rules, played at his own den through the calls the game makes. Run from landing.gd verify().
const STEP=1./30.
const Rod=preload("res://lightning_rod.gd")
var g
var m
var rec

func beat(n=1):
 for i in n: await g.get_tree().physics_frame
# You, at a place given in his own metres: x to his right, z behind him
func stand(x,z):
 put(m.out(Vector3(x,0.,z)))
func put(at):
 g.set_player_pos(m.floor_at(at.x,at.z)+Vector3.UP*.05)
 g.combat.shove=Vector3.ZERO
 g.combat.dodging=0.
 m.stood=g.pos
 m.drift=Vector3.ZERO
func face(at):
 var d=at-(g.pos+Vector3.UP*1.62)
 g.yaw=atan2(-d.x,-d.z)
 g.pitch=atan2(d.y,Vector2(d.x,d.z).length())
 g.update_camera()
# where: nothing to stay put, or something that says where you are each step
func run_(secs,where=null,until=null):
 var here=g.pos
 for i in ceili(secs/STEP):
  if until!=null and until.call(): return true
  put(here if where==null else where.call())
  m.tick(STEP)
 return until!=null and until.call()
# Fed, because one bolt is more than an empty stomach survives
func whole():
 g.food.active=[{"id":"breakwater_roast","left":1800.}]
 g.combat.health=g.combat.max_health()
func lost_health(): return g.combat.max_health()-g.combat.health
func rod(at):
 return g.builder.place_piece(Rod.ID,m.floor_at(at.x,at.z),0.)
func rods(): return g.builder.pieces.filter(func(r): return r.id==Rod.ID)
func clear_rods():
 for r in rods(): g.builder.remove_piece(r)
# Awake, in a state, with so many pairs gone, standing where he sleeps
func set_state(state_,lost=0,secs=9.):
 m.calm()
 m.wake()
 m.tick(0.)
 m.go(state_,secs)
 m.lost=lost
 m.raged=lost>=m.MAD
 m.body.pairs=float(m.PAIRS-lost)
 m.charge=.2
 m.wait=0.
# A real shot, from where you stand, at a place on him
func shoot(at,damage=10.):
 var from=g.pos+Vector3.UP*1.6
 var ball=Node3D.new()
 g.combat.add_child(ball)
 ball.position=from
 var way=(at-from).normalized()
 g.combat.shots.append({"node":ball,"by":"sling","damage":damage,"vel":way*34.+Vector3.UP*.1*(at-from).length(),"life":2.5})
 await beat(2)
 var n=0
 while not g.combat.shots.is_empty() and n<120:
  n+=1
  g.combat.fly(STEP*.5)
 assert(g.combat.shots.is_empty())
# Beside a foreleg, looking at the nearest of him
func close():
 stand(4.1,-2.5)
 var best=null
 var eye=g.pos+Vector3.UP*1.62
 for q in m.shell():
  var c=Geometry3D.get_closest_point_to_segment(eye,q[0],q[1])
  if best==null or c.distance_to(eye)<best.distance_to(eye): best=c
 face(best)
# A blow with whatever is in your hand, the way the game lands one
func blow(damage):
 var hit=m.in_reach(3.)
 assert(hit!=null)
 m.hurt(damage,"spear",hit)

func run(game):
 g=game
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 m=g.stormback
 rec=g.world.wilds.distress.dens[2]
 g.set_player_pos(g.world.ground(rec.p.x,rec.p.y-24.))
 for i in 600:
  if g.world.wilds.pending.is_empty(): break
  await g.get_tree().process_frame
 await beat(3)
 g.creatures.clear_wild()
 g.combat.blocking=false
 g.combat.dodging=0.
 m.tick(STEP)
 assert(is_instance_valid(m.body) and m.state=="asleep" and m.static_!=null)
 assert(m.body.shapes.size()==m.body.PARTS.size() and m.body.shapes.all(func(s): return not s.disabled))
 if "--stormback-trial" in OS.get_cmdline_user_args():
  trial()
  m=null
  assert(g.records.write_slot(g.save_path,original) and g.load_game())
  return
 await waking()
 await charged()
 bolts()
 await emptied()
 learning()
 storm()
 blows()
 nowhere()
 leaving()
 await giving_in()
 clear_rods()
 m=null
 assert(g.records.write_slot(g.save_path,original) and g.load_game())

func waking():
 # Standing off and looking does nothing, day in day out
 stand(0.,-16.)
 run_(20.)
 assert(m.state=="asleep" and m.body.alone and not m.met)
 # Coming up to his hide does
 stand(0.,-7.6)
 run_(1.)
 assert(m.state=="waking" and m.met and not m.body.alone and g.trip.radio.found.has(2))
 assert(m.body.shapes.all(func(s): return s.disabled))
 m.calm()
 assert(m.state=="asleep" and m.body.alone and m.body.shapes.all(func(s): return not s.disabled))
 # So does anything you throw at him, and it does him no harm
 stand(0.,-20.)
 await shoot(m.out(Vector3(0.,2.2,-4.6)))
 assert(m.state=="waking" and m.lost==0 and m.hp==m.PAIR_HP)
 run_(4.)
 assert(m.state in ["stalk","stomp","sweep"])
 # And he comes for you, on his own feet
 var was=m.p
 run_(6.)
 assert(m.p.distance_to(was)>6. and m.dist()<19.)
 print("PASS Stormback sleeps on his feet until you crowd him or hit him, then comes for you")

func charged():
 set_state("stalk")
 close()
 # Blade or shot: nothing gets through while he holds a charge
 for i in 6: blow(60.)
 await shoot(m.out(Vector3(0.,2.2,-4.6)),80.)
 assert(m.lost==0 and m.hp==m.PAIR_HP and m.said.has("tink"))
 print("PASS his plates turn everything while he holds a charge")

func bolts():
 # No rod: it comes for you, and it follows you until the last moment
 set_state("stalk")
 stand(0.,-22.)
 m.charge=1.
 m.tick(STEP)
 assert(m.state=="brace" and m.targets.size()==1 and m.targets[0].rod==null)
 whole()
 run_(m.WARN[0]+.2,null,func(): return m.state!="brace")
 assert(m.state=="fired" and lost_health()>10. and m.lost==0)
 # Tile turns part of it, on top of what its armor stops
 var bare_=lost_health()/(1.-g.combat.damage_reduction()*.01)
 var wore=g.gear.duplicate()
 g.gear={"tile_helm":true,"tile_plate":true,"tile_legs":true,"tile_boots":true}
 g.inventory.publish()
 set_state("stalk")
 stand(0.,-22.)
 m.charge=1.
 m.tick(STEP)
 whole()
 run_(m.WARN[0]+.2,null,func(): return m.state!="brace")
 assert(absf(lost_health()-bare_*.6*(1.-g.combat.damage_reduction()*.01))<.6,"%s %s"%[bare_,lost_health()])
 g.gear=wore
 g.inventory.publish()
 # Step out once it has stopped following and it misses
 set_state("stalk")
 stand(0.,-22.)
 m.charge=1.
 m.tick(STEP)
 run_(m.WARN[0],null,func(): return m.locked)
 assert(m.locked and m.state=="brace")
 var mark=m.targets[0].at
 put(g.pos+Vector3(3.5,0.,0.))
 whole()
 run_(1.,null,func(): return m.state!="brace")
 assert(m.state=="fired" and lost_health()==0. and mark.distance_to(g.pos)>m.BOLT_WIDE)
 # A rod within reach of him takes it instead, wherever you stand
 set_state("stalk")
 stand(0.,-9.)
 var r=rod(m.out(Vector3(5.,0.,-11.)))
 assert(Vector2(r.pos.x-m.p.x,r.pos.z-m.p.z).length()<m.ROD_REACH)
 m.charge=1.
 m.tick(STEP)
 assert(m.state=="brace" and m.targets[0].rod==r)
 whole()
 run_(m.WARN[0]+.2,null,func(): return m.state!="brace")
 assert(m.state=="spent" and lost_health()==0. and r in g.builder.pieces and m.charge==0.)
 # One too far from him is no use to you
 clear_rods()
 set_state("stalk")
 stand(0.,-9.)
 rod(m.out(Vector3(0.,0.,-(m.ROD_REACH+2.))))
 m.charge=1.
 m.tick(STEP)
 assert(m.state=="brace" and m.targets[0].rod==null)
 clear_rods()
 # Where the game lets you plant one: not on top of him, and near enough to matter once he has come out to you
 var d=g.builder.piece_def(Rod.ID)
 g.bag[1]=9
 g.bag[3]=9
 var near=m.floor_at(m.home.x+9.,m.home.z)
 var off=m.floor_at(m.home.x+17.,m.home.z)
 put(off+Vector3(3.,0.,0.))
 assert(not g.builder.validate_placement(d,near,0.,g.pos,g.bag) and g.builder.preview_reason=="Leave this area clear")
 assert(g.builder.validate_placement(d,off,0.,g.pos,g.bag))
 print("PASS his bolt goes to a rod within ",m.ROD_REACH," m of him, and to you when there is none")

func emptied():
 set_state("spent",0,m.SPENT[0])
 m.charge=0.
 close()
 run_(.5)
 # Now it counts
 blow(60.)
 assert(m.hp==m.PAIR_HP-60. and m.lost==0)
 await shoot(m.out(Vector3(0.,2.2,-4.6)),30.)
 assert(m.hp==m.PAIR_HP-90.)
 # One blow never takes two pairs
 blow(900.)
 assert(m.lost==1 and m.hp==m.PAIR_HP and m.state=="crack")
 run_(3.)
 assert(m.state in ["stalk","stomp","sweep"] and m.body.pairs<5.01)
 # Leave him be and he gets up with what he had
 set_state("spent",1,m.SPENT[0])
 stand(0.,-20.)
 blow_none()
 run_(m.SPENT[0]+2.)
 assert(m.state in ["stalk","stomp","sweep","brace"] and m.lost==1)
 print("PASS empty, he can be hurt: ",m.PAIR_HP," a pair, one pair to a blow")
func blow_none(): assert(m.in_reach(3.)==null)

func learning():
 # The first two pairs he leaves your rod alone
 set_state("spent",1,.2)
 stand(0.,-20.)
 var r=rod(m.out(Vector3(6.,0.,-9.)))
 m.robbed=r
 run_(3.)
 assert(m.state!="wreck" and r in g.builder.pieces)
 # After that he goes and stands on it
 set_state("spent",2,.2)
 stand(0.,-24.)
 m.robbed=r
 run_(3.,null,func(): return m.state=="wreck")
 assert(m.state=="wreck")
 run_(14.,null,func(): return not r in g.builder.pieces)
 assert(not r in g.builder.pieces and m.said.has("learned"))
 # And anything he walks through goes the same way
 set_state("stalk",0)
 stand(0.,-26.)
 var across=rod(m.out(Vector3(0.,0.,-9.5)))
 m.charge=0.
 run_(9.,null,func(): return not across in g.builder.pieces)
 assert(not across in g.builder.pieces)
 clear_rods()
 print("PASS two pairs down he stamps flat the rod that robbed him, and he breaks any he walks through")

func storm():
 # The fourth pair brings the weather
 set_state("spent",3,5.)
 close()
 run_(.3)
 blow(900.)
 assert(m.lost==4 and m.state=="crack")
 stand(0.,-24.)
 run_(2.,null,func(): return m.state=="rage")
 assert(m.state=="rage" and m.raged and m.stage()==2 and m.forks()==2)
 run_(4.)
 assert(m.gloom>.8)
 # One rod is one rod short: half of it still comes for you
 set_state("stalk",4)
 stand(0.,-12.)
 var a=rod(m.out(Vector3(5.,0.,-9.)))
 m.charge=1.
 m.tick(STEP)
 assert(m.state=="brace" and m.targets.size()==2 and m.targets[0].rod==a and m.targets[1].rod==null)
 whole()
 run_(m.WARN[2]+.2,null,func(): return m.state!="brace")
 assert(m.state=="fired" and lost_health()>10.)
 # Two, and he is empty
 set_state("stalk",4)
 stand(0.,-12.)
 var b=rod(m.out(Vector3(-5.,0.,-9.)))
 m.charge=1.
 m.tick(STEP)
 assert(m.targets.size()==2 and m.targets.all(func(q): return q.rod!=null))
 whole()
 run_(m.WARN[2]+.2,null,func(): return m.state!="brace")
 assert(m.state=="spent" and lost_health()==0.)
 clear_rods()
 # Left long enough with nothing in the ground, a pair comes back
 set_state("stalk",4)
 stand(0.,-30.)
 m.starve=m.RELIGHT-1.
 run_(2.)
 assert(m.lost==3 and not m.raged)
 print("PASS four pairs down it goes dark and the bolt forks, and a pair relights after ",m.RELIGHT," s without a bolt in the ground")

func blows():
 # Under a forefoot
 set_state("stalk")
 m.charge=0.
 stand(2.,-3.6)
 whole()
 run_(3.,func(): return g.pos,func(): return lost_health()>0.)
 assert(lost_health()>10.)
 # Behind him, the tail
 set_state("stalk")
 m.charge=0.
 stand(1.4,6.4)
 whole()
 var spot=g.pos
 run_(3.,func(): return spot,func(): return lost_health()>0.)
 assert(lost_health()>8.)
 print("PASS his foot and his tail both find you")

# Wherever you stand beside him, and stay there as he turns, something of his gets to you before his charge is full
func nowhere():
 var safe=[]
 var n=0
 for ring in [3.2,4.4,5.6,6.8,8.]:
  for k in 16:
   var q=Vector3(ring,0.,0.).rotated(Vector3.UP,k*TAU/16.)
   set_state("stalk")
   m.charge=0.
   stand(q.x,q.z)
   if m.near_hide(g.pos+Vector3.UP*.9)<.3: continue
   n+=1
   whole()
   var got=run_(m.FILL[0]-1.,func(): return m.floor_at(m.out(q).x,m.out(q).z),func(): return lost_health()>0.)
   if not got: safe.append(Vector2(q.x,q.z))
 if not safe.is_empty(): print("SAFE ",n," ",safe)
 assert(n>=50)
 assert(safe.is_empty())
 print("PASS ",n," places to stand beside him, and none of them is safe")

func leaving():
 # Out of his reach long enough, he gives it up and goes home, growing them back
 set_state("stalk",3)
 m.p=m.floor_at(m.home.x+14.,m.home.z+9.)
 put(m.home+Vector3(m.LEASH+m.BOLT_REACH+8.,0.,0.))
 run_(m.PATIENCE+1.,null,func(): return m.state=="home")
 assert(m.state=="home")
 run_(60.,null,func(): return m.state=="asleep")
 assert(m.state=="asleep" and m.lost==0 and m.body.alone)
 assert(Vector2(m.p.x-m.home.x,m.p.z-m.home.z).length()<.01 and absf(angle_difference(m.yaw,m.home_yaw))<.01)
 assert(m.body.shapes.all(func(s): return not s.disabled))
 # And he never goes further than his leash
 set_state("stalk")
 put(m.home+Vector3(m.LEASH+20.,0.,0.))
 m.charge=0.
 for i in 40:
  m.charge=0.
  run_(1.)
 assert(Vector2(m.p.x-m.home.x,m.p.z-m.home.z).length()<=m.LEASH+.1 and Vector2(m.p.x-m.home.x,m.p.z-m.home.z).length()>m.LEASH-4.)
 # Except for a rod that robbed him, just past the end of it
 var past=rod(m.p+m.fwd()*9.)
 assert(Vector2(past.pos.x-m.home.x,past.pos.z-m.home.z).length()>m.LEASH+4.)
 m.lost=2
 m.robbed=past
 m.go("wreck",15.)
 run_(15.,null,func(): return not past in g.builder.pieces)
 assert(not past in g.builder.pieces)
 clear_rods()
 print("PASS he goes no further than ",m.LEASH," m from where he sleeps, and goes back there when you leave")

func giving_in():
 set_state("spent",5,6.)
 m.p=m.floor_at(m.home.x+11.,m.home.z-7.)
 m.yaw=1.1
 m.tick(0.)
 close()
 run_(.3)
 blow(900.)
 assert(m.lost==6 and m.won and m.state=="yielding")
 run_(6.)
 assert(m.state=="down" and m.body.alone and m.body.low==1. and m.body.shapes.all(func(s): return not s.disabled))
 var lay=m.p
 # He stays down, where he lay, through a save
 assert(g.save_game() and g.load_game())
 m=g.stormback
 await beat(3)
 m.tick(STEP)
 assert(m.won and m.state=="down" and m.p.distance_to(lay)<.05 and absf(angle_difference(m.yaw,1.1))<.02 and m.body.pairs==0.)
 # Nothing wakes him now
 close()
 run_(5.)
 var hit=m.in_reach(4.)
 if hit!=null: m.hurt(50.,"spear",hit)
 run_(2.)
 assert(m.state=="down")
 m.won=false
 m.lay=null
 m.calm()
 print("PASS six pairs out and he lies down, and stays down through a save")

# ---- how long it takes: not a rule, a measure. Run with --stormback-trial ----
# A player who never misses a dodge, keeps out of his reach between bolts, keeps as many rods standing as the bolt has forks
# (three seconds to plant each, standing still), and is on him the moment he is empty.
func trial():
 for kit in [["a basic spear",15.,.6],["an alloy spear",28.,.62],["a breaker maul",55.,1.1]]:
  for go in 2:
   var r=bout(kit[1],kit[2],go)
   print("TRIAL with %s: %s in %d s, %d damage taken, %d rods planted, %d broken, %d bolts grounded of %d, %d relit, tick %.3f ms mean %.3f worst"%[kit[0],"won" if r.won else "NOT WON",r.secs,r.took,r.planted,r.broken,r.grounded,r.bolts,r.relit,r.mean,r.worst])
func bout(damage,delay,seed_):
 var rng=RandomNumberGenerator.new()
 rng.seed=911+seed_
 clear_rods()
 m.won=false
 m.lay=null
 m.calm()
 stand(0.,-13.)
 m.wake()
 var r={"won":false,"secs":0.,"took":0.,"planted":0,"broken":0,"grounded":0,"bolts":0,"relit":0,"mean":0.,"worst":0.}
 var at=g.pos
 var plant=null
 var planting=0.
 var swing=0.
 var was=m.state
 var lit=m.lost
 var n=0
 var spent=0
 while not m.won and r.secs<1200.:
  var before=rods().size()
  var to=at
  var speed=4.5
  var need=m.forks()-m.rods(m.p,m.ROD_REACH-1.5).size()
  if m.state=="spent":
   # In beside a foreleg
   plant=null
   to=m.out(Vector3(4.2,0.,-2.6))
   speed=7.6
   swing-=STEP
   put(at)
   var hit=m.in_reach(2.8)
   if hit==null:
    var best=null
    var eye=g.pos+Vector3.UP*1.62
    for q in m.shell():
     var c=Geometry3D.get_closest_point_to_segment(eye,q[0],q[1])
     if best==null or c.distance_to(eye)<best.distance_to(eye): best=c
    face(best)
    hit=m.in_reach(2.8)
   if hit!=null and swing<=0.:
    swing=delay
    m.hurt(damage,"spear",hit)
  elif m.state=="brace" and m.locked and m.targets.any(func(q): return q.rod==null and Vector2(q.at.x-at.x,q.at.z-at.z).length()<m.BOLT_WIDE+.6):
   # Out from under it
   var mine=m.targets.filter(func(q): return q.rod==null)[0].at
   var way=m.flat(at-mine)
   if way==Vector3.ZERO: way=m.flat(at-m.p).rotated(Vector3.UP,PI*.5)
   to=at+way*4.
   speed=7.6
  elif m.spit!=null and m.spit.t<m.LOCK:
   to=at+m.flat(at-m.spit.mark.at+Vector3(.01,0.,0.))*4.
   speed=7.6
  elif planting>0.:
   planting-=STEP
   if planting<=0. and plant!=null:
    rod(plant)
    r.planted+=1
    plant=null
  elif need>0 and m.state in ["stalk","fired","wreck","stomp","sweep","waking","rouse","crack","rage"]:
   if plant==null:
    # Out from his den, and well off to one side of where he is heading
    for i in 12:
     var q=m.p+Vector3(10.5,0.,0.).rotated(Vector3.UP,rng.randf()*TAU)
     if Vector2(q.x-m.home.x,q.z-m.home.z).length()>16. and m.rods(q,5.).is_empty() and absf(m.into(q).x)>3.:
      plant=q
      break
   if plant!=null:
    to=plant+m.flat(at-plant)*2.5
    speed=7.6
    if at.distance_to(to)<1.: planting=3.
  else:
   # Just outside where he bothers with you
   to=m.p+m.flat(at-m.p)*12.
  var step=to-at
  step.y=0.
  at+=step.limit_length(speed*STEP)
  put(at)
  whole()
  var t0=Time.get_ticks_usec()
  m.tick(STEP)
  var took=(Time.get_ticks_usec()-t0)/1000.
  r.mean+=took
  r.worst=maxf(r.worst,took)
  n+=1
  at=g.pos
  r.took+=lost_health()
  r.broken+=maxi(0,before-rods().size())
  if m.state!=was:
   if was=="brace": r.bolts+=1
   if m.state=="spent": r.grounded+=1
   was=m.state
  if m.lost<lit: r.relit+=1
  lit=m.lost
  r.secs+=STEP
 r.won=m.won
 r.mean/=maxi(1,n)
 clear_rods()
 m.won=false
 m.lay=null
 m.calm()
 return r
