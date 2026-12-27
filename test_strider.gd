extends RefCounted
# Hunts the Strider through the same calls the game makes. Run from landing.gd verify_basin().
const DT=1./30.
var g
var b

func place(p,at=null):
 g.set_player_pos(p)
 if at!=null:
  var d=at-p
  g.yaw=atan2(-d.x,-d.z)
 g.pitch=0.
 g.update_camera()
# Chase in a straight line at real walking and sprinting speed, with real stamina
func chase(dt):
 var d=b.to_you()*-1.
 var run=g.stamina>8. and d.length()>9.
 g.stamina=clampf(g.stamina+(-12. if run else 15.)*dt,0.,g.food.max_stamina())
 var pace=7.6 if run else 4.5
 var q=g.pos
 if d.length()>5.: q+=d.normalized()*minf(pace*dt,d.length()-5.)
 place(g.world.ground(q.x,q.z),b.p)
# Returns [seconds, times hit, bolts]. A careful player dodges, a careless one never does
func hunt(careful,limit=600.):
 var time=0.
 var hits=0
 var runs=0
 var was=""
 while b.state!="down" and time<limit:
  chase(DT)
  g.combat.health=100.
  g.combat.dodging=1. if careful and b.state in ["charge","stomp_up","kick_up"] else 0.
  b.tick(DT)
  if g.combat.health<100.: hits+=1
  if b.state=="bolt" and was!="bolt": runs+=1
  was=b.state
  assert(b.off_route(b.p)<b.LEASH+3.,"Strider left its ground")
  assert(is_finite(b.p.x) and b.wind>=0. and b.wind<=100.)
  time+=DT
 g.combat.dodging=0.
 return [snappedf(time,.1),hits,runs]
func fresh(away=20.):
 b.deserialize(null)
 var q=b.on_route(b.s-away)
 g.creatures.clear_wild()
 g.stamina=75.
 place(q,b.p)

# Walk straight at a spot from the side and return the closest you ever got to its middle
func press(spot,frames=90):
 var side=b.face.cross(Vector3.UP)
 var q=spot+side*3.
 place(g.world.ground(q.x,q.z))
 var near=INF
 for i in frames:
  q=g.pos-side*4.5*DT
  if (g.pos-spot).dot(side)>0.: place(g.world.ground(q.x,q.z))
  b.bump(DT)
  near=minf(near,Vector2(g.pos.x-spot.x,g.pos.z-spot.z).length())
 return near

func moves():
 fresh()
 var f=g.combat
 f.health=100.
 f.blocking=false
 f.dodging=0.
 f.dodge_wait=0.
 b.state="square"
 b.wind=60.
 b.t=0.
 b.stomp_count=1
 place(b.p+b.face*5.,b.p)
 g.pos.y=b.w.height(g.pos.x,g.pos.z)
 b.tick(DT)
 assert(b.attack_label()=="DOUBLE STOMP")
 while b.t>DT: b.tick(DT)
 var hit=22.*(1.-f.damage_reduction()*.01)
 b.tick(DT)
 assert(is_equal_approx(f.health,100.-hit) and b.wind==57. and b.attack_label()=="SECOND STOMP")
 var jolt=b.camera_shake()
 assert(jolt.x<-.08 and jolt.x>=-.11)
 g.update_camera()
 assert(g.cam.rotation.is_equal_approx(Vector3(g.pitch,g.yaw,0.)+f.kick+jolt))
 # Use the real dodge duration, cost and cooldown for the follow-up.
 while b.t>.15: b.tick(DT)
 assert(f.dodge(b.face.cross(Vector3.UP)))
 while b.state=="stomp_up":
  f.dodging-=DT
  b.tick(DT)
 assert(is_equal_approx(f.health,100.-hit) and b.wind==49.)
 f.dodging=0.
 f.dodge_wait=0.
 b.t=0.
 place(b.p-b.face*4.,b.p)
 b.tick(DT)
 assert(b.state=="kick_up" and b.kick_zone())
 while b.state=="kick_up": b.tick(DT)
 assert(b.wind==46. and f.shove.dot(b.face)<-9.)
 f.shove=Vector3.ZERO
 place(b.p+b.face*4.,b.p)
 assert(not b.kick_zone())
 b.state="square"
 b.t=0.
 b.wind=24.
 place(b.p+b.face*15.,b.p)
 b.tick(DT)
 assert(b.furious and b.state=="roar" and g.message.contains("cardiovascular"))
 while b.state=="roar": b.tick(DT)
 b.tick(DT)
 assert(b.state=="charge_up" and b.arc!=0. and b.run_speed>b.CHARGE_SPEED)
 while b.t>b.LOCK: b.tick(DT)
 var locked=b.aim_dir
 var away=b.face.cross(Vector3.UP)*8.
 var target=g.pos
 place(target+away,b.p)
 while b.state=="charge_up": b.tick(DT)
 assert(b.aim_dir==locked)
 var before=f.health
 while b.state=="charge": b.tick(DT)
 assert(f.health==before and b.wind==13. and not b.struck_player)
 assert(b.state=="square" and b.furious)
 b.calm()
 assert(not b.furious and b.state=="walk" and b.camera_shake()==Vector3.ZERO)
 print("PASS 22 damage, double stomp dodge, rear kick, last stand, locked sweep, miss and reset")

func run(game):
 g=game
 b=g.strider
 var keep={"pos":g.pos,"yaw":g.yaw,"pitch":g.pitch,"health":g.combat.health,"stamina":g.stamina,"bag":g.bag.duplicate(),"haunch":g.food.pantry.haunch,"fight":g.creatures.serialize(),"b":b.serialize(),"clock":g.elapsed}
 # Its whole circle is walkable and it keeps moving round it
 b.deserialize(null)
 assert(b.length>800.,"Short route "+str(b.length))
 place(g.world.ground(-2.,-1.))
 var from=b.p
 var went=0.
 for i in 900:
  var was=b.p
  b.tick(DT)
  var hop=Vector2(b.p.x-was.x,b.p.z-was.z).length()
  assert(hop<.5,"Jumped "+str(hop))
  went+=hop
 assert(went>80. and b.state=="walk" and from.distance_to(b.p)>20.)
 # Solid legs, but you can run underneath
 b.speed=0.
 b.pose(0.)
 var leg=b.body.solid()[-1][1]
 assert(press(leg)>.45,"Walked through a leg")
 assert(press(b.p)<.2,"Can't get under it")
 moves()
 # Skilled and careless hunts both work; only the careless one hurts
 fresh()
 var good=hunt(true)
 assert(b.state=="down" and good[1]==0,"Careful hunt "+str(good))
 fresh()
 var bad=hunt(false)
 assert(b.state=="down" and bad[1]>0,"Careless hunt "+str(bad))
 assert(good[0]<bad[0] and good[2]==4)
 g.combat.shove=Vector3.ZERO
 print("Strider route ",roundi(b.length)," m. Careful hunt ",good," careless ",bad," (seconds, hits, bolts)")
 # Heavy blows ignore a parry and halve through a block
 g.combat.health=100.
 g.stamina=75.
 g.combat.blocking=true
 g.combat.guard_age=0.
 g.combat.taught=true
 place(g.pos,b.p)
 assert(g.combat.take(28.,b.p,true)=="blocked" and g.combat.health<100. and g.combat.health>80.)
 g.combat.blocking=false
 # On the ground its body is solid too, and you can still reach the relay from there
 for i in 60: b.pose(DT)
 assert(press(b.p)>1.,"Walked through its body")
 place(g.pos,b.p)
 g.find_target()
 assert(b.prompt().contains("relay") and b.in_reach(g.combat.REACH)!=null)
 # Down: cut the relay in two goes, keep progress when it gets up
 place(b.p-b.face.rotated(Vector3.UP,PI/2.)*3.,b.p)
 g.find_target()
 assert(b.prompt().contains("relay") and g.prompt==b.prompt(),"Prompt "+g.prompt)
 for i in 45: assert(b.work(DT,true))
 assert(b.cut>.2 and not b.relay)
 var half=b.cut
 b.t=0.
 b.tick(DT)
 assert(b.state=="square" and b.cut==half and b.wind>30.)
 b.wind=1.
 b.wear(5.)
 assert(b.state=="down")
 while not b.relay: assert(b.work(DT,true))
 assert(g.trip.powered() and g.trip.drive_ready and b.state=="down")
 # Let it go: it walks free, stays peaceful, and Grimmaws keep clear
 var spare=b.serialize()
 g.interact()
 assert(b.spared and b.state=="free" and not b.killed)
 for i in 60: b.tick(DT)
 assert(b.state=="free")
 # A daytime hunter leaves independently of the Strider. Run this check
 # at night with an active hunter so it actually exercises the fear response.
 g.elapsed=g.creatures.DUSK+5.
 var c=g.creatures.spawn("grimmaw",g.world.ground(b.p.x+8.,b.p.z))
 c.state="stalk"
 var gap=c.position.distance_to(b.p)
 for i in 40: g.creatures.tick(DT)
 assert(c.position.distance_to(b.p)>gap+3.,"Grimmaw ignored the Strider")
 g.creatures.clear_wild()
 var saved=JSON.parse_string(JSON.stringify(b.serialize()))
 b.deserialize(saved)
 assert(b.spared and b.relay and b.state=="free")
 # Or finish it
 b.deserialize(null)
 b.relay=true
 b.wind=1.
 b.wear(5.)
 place(b.p-b.face.rotated(Vector3.UP,PI/2.)*3.,b.p)
 var stabs=0
 while not b.killed and stabs<30:
  assert(b.in_reach(g.combat.REACH)!=null)
  b.hurt(g.combat.SPEAR_DAMAGE,"spear",b.p)
  stabs+=1
 assert(b.killed and stabs==6,"Stabs "+str(stabs))
 var hide=g.bag[5]
 var meat=g.food.pantry.haunch
 for i in 900: b.work(DT,true)
 assert(b.cuts==3 and g.bag[5]==hide+8 and g.food.pantry.haunch==meat+12 and b.prompt()=="")
 b.tick(DT)
 assert(b.bones!=null and not b.rig.visible)
 b.deserialize(JSON.parse_string(JSON.stringify(b.serialize())))
 assert(b.killed and b.state=="dead" and b.cuts==3)
 # Broken data starts clean; a run that already linked a station keeps its network
 for junk in ["x",{"wind":"a"},{"wind":NAN},[]]:
  b.deserialize(junk)
  assert(b.state=="walk" and not b.relay)
 b.deserialize(null,true)
 assert(b.relay and b.state=="free")
 b.deserialize(keep.b)
 g.creatures.deserialize(keep.fight)
 g.bag=keep.bag
 g.food.pantry.haunch=keep.haunch
 g.combat.health=keep.health
 g.stamina=keep.stamina
 g.elapsed=keep.clock
 g.yaw=keep.yaw
 g.pitch=keep.pitch
 g.set_player_pos(keep.pos)
 g.trip.drive_ready=b.relay
 g.update_camera()
 print("PASS Strider route, chase, cornered fight, relay, spare, kill, butcher and save")
