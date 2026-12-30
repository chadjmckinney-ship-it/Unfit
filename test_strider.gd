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
# Returns [seconds, times hit, bolts, times it broke away]. A careful player dodges, a careless one never does
func hunt(careful,limit=600.):
 var time=0.
 var hits=0
 var runs=0
 var breaks=0
 var was=""
 # The song starts with the first bolt and runs through every round without a gap
 var song=preload("res://strider_score.gd").new()
 g.weather.add_child(song)
 while b.state!="down" and time<limit:
  chase(DT)
  g.combat.health=100.
  g.combat.dodging=1. if careful and b.state in ["charge","stomp_up","kick_up"] else 0.
  b.tick(DT)
  if g.combat.health<100.: hits+=1
  if b.state=="bolt" and was!="bolt": runs+=1
  if b.state=="break" and was!="break": breaks+=1
  was=b.state
  song.tick(b,DT,.48)
  assert(song.playing==(runs>0) or b.state=="down","Song dropped out in "+b.state)
  assert(b.off_route(b.p)<b.LEASH+3.,"Strider left its ground")
  assert(is_finite(b.p.x) and b.wind>=0. and b.wind<=100.)
  time+=DT
 g.combat.dodging=0.
 song.free()
 return [snappedf(time,.1),hits,runs,breaks]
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

# Three rounds of chase then fight, and what it gets back when you let it rest
func rounds():
 fresh()
 g.combat.health=60.
 var seen=[]
 for i in 3:
  var r=b.ROUNDS[i]
  assert(b.round_()==i and not b.cornered())
  # However hard you press it on the run, it only comes to bay
  b.state="trot"
  b.wear(999.)
  assert(b.wind==r.corner and b.cornered() and b.round_()==i and b.state=="trot")
  place(b.p+b.face*18.,b.p)
  b.tick(DT)
  assert(b.state==("roar" if i==2 else "square"),"Round %d %s"%[i,b.state])
  seen.append(b.furious)
  b.stomp_count=1
  b.charge_count=1
  b.state="square"
  b.t=0.
  place(b.p+b.face*5.,b.p)
  b.square(DT,b.dist())
  assert(b.double_stomp==(i>0) or i==2,"Double stomp in round "+str(i))
  b.chain=b.CHAINS[i]
  b.start_charge(12.,1.)
  assert((b.arc!=0.)==(i>0),"Sweep in round "+str(i))
  b.state="square"
  g.combat.shove=Vector3.ZERO
  place(b.p+b.face*4.,b.p)
  b.wear(999.)
  if i==2: break
  # It throws you off without hurting you, can't be worn while it does, then runs, from wherever it stood
  assert(b.state=="break" and b.wind==r.ends and b.round_()==i+1 and g.combat.health==60.)
  assert(g.combat.shove.dot(b.face)>6. and g.message==b.BREAK_LINES[i] and b.attack_label()=="BREAKING AWAY")
  b.hurt(15.,"spear",b.p)
  assert(b.wind==r.ends)
  b.p=g.world.ground(b.p.x+b.face.z*7.,b.p.z-b.face.x*7.)
  while b.state=="break": b.tick(DT)
  assert(b.state=="bolt")
  var from=b.p
  for k in 120: b.tick(DT)
  assert(from.distance_to(b.p)>24.,"Stalled on its way back to the route: "+str(from.distance_to(b.p)))
 assert(b.state=="down" and seen==[false,false,true])
 g.combat.shove=Vector3.ZERO
 # Stop to breathe and it does too, but never more than the round has cost it
 fresh()
 b.state="trot"
 b.wind=60.
 b.rested=0.
 var hold=func(gap,secs):
  for k in int(secs/DT):
   place(g.world.ground(b.p.x+gap,b.p.z),b.p)
   b.tick(DT)
 hold.call(45.,b.BREATHER-.5)
 assert(b.wind==60. and b.attack_label()=="RUNNING")
 hold.call(45.,2.)
 assert(b.wind>60. and b.attack_label()=="RECOVERING")
 hold.call(45.,12.)
 assert(b.wind==66. and b.round_()==1)
 # Out of sight it does the same, faster, then forgets you and starts afresh
 b.wind=40.
 hold.call(120.,20.)
 assert(b.wind==66. and b.state=="trot")
 hold.call(120.,40.)
 assert(b.state=="walk" and b.wind==100.)
 print("PASS three rounds of chase and fight, breaking away, getting its breath back")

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
 var hit=b.STOMP_DAMAGE*(1.-f.damage_reduction()*.01)
 b.tick(DT)
 assert(is_equal_approx(f.health,100.-hit) and is_equal_approx(b.wind,60.-3.*b.TOLL) and b.attack_label()=="SECOND STOMP")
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
 assert(is_equal_approx(f.health,100.-hit) and is_equal_approx(b.wind,60.-11.*b.TOLL))
 f.dodging=0.
 f.dodge_wait=0.
 b.t=0.
 place(b.p-b.face*4.,b.p)
 b.tick(DT)
 assert(b.state=="kick_up" and b.kick_zone())
 while b.state=="kick_up": b.tick(DT)
 assert(is_equal_approx(b.wind,60.-14.*b.TOLL) and f.shove.dot(b.face)<-9.)
 f.shove=Vector3.ZERO
 place(b.p+b.face*4.,b.p)
 assert(not b.kick_zone())
 b.state="square"
 b.t=0.
 b.wind=23.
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
 assert(f.health==before and is_equal_approx(b.wind,23.-11.*b.TOLL) and not b.struck_player)
 # A miss, and it comes straight round again, twice, before it needs a rest
 assert(b.state=="charge_up" and b.chain==1 and b.furious)
 f.dodging=99.
 for i in 600:
  if b.state=="square": break
  b.tick(DT)
 assert(b.state=="square" and b.chain==0 and b.furious)
 f.dodging=0.
 b.calm()
 assert(not b.furious and b.state=="walk" and b.camera_shake()==Vector3.ZERO)
 print("PASS 22 damage, double stomp dodge, rear kick, last stand, locked sweep, miss and reset")

func verify_score():
 var song=preload("res://strider_score.gd").new()
 g.weather.add_child(song)
 assert(song.stream.loop and absf(song.stream.get_length()-198.2)<.02)
 var initial=[b.state,b.relay]
 b.relay=false
 for state in ["walk","spook","free","dead","down"]:
  b.state=state
  song.tick(b,1.,.48)
  assert(not song.playing)
 for state in ["bolt","trot","square","charge_up","charge","stomp_up","kick_up","roar","break"]:
  b.state=state
  song.tick(b,1.,.48)
  assert(song.playing)
  var gain=.62 if state in ["charge_up","stomp_up","kick_up","roar","break"] else 1.
  assert(is_equal_approx(db_to_linear(song.volume_db),.48*gain))
 b.state="down"
 song.tick(b,2.,.48)
 assert(song.playing and song.level==0.)
 b.state="square"
 song.tick(b,1.,.25)
 assert(is_equal_approx(db_to_linear(song.volume_db),.25))
 song.tick(b,1.,0.)
 assert(db_to_linear(song.volume_db)==0.)
 b.state="down"
 b.relay=true
 song.tick(b,2.,.48)
 assert(not song.playing)
 b.relay=false
 for state in ["walk","dead"]:
  b.state="bolt"
  song.tick(b,1.,.48)
  b.state=state
  song.tick(b,2.,.48)
  assert(not song.playing)
 b.state=initial[0]
 b.relay=initial[1]
 song.free()
 print("PASS Strider score, warning levels, collapse, recovery, relay, retreat and death")

# Every warning ends with the wind-up it warns of, curved charges sound different, and its own feet and
# slams never cut a warning short
func verify_voice():
 var v=b.voice
 var want=[["charge",[1.3,1.175,1.05,1.02,.84]],["sweep",[1.175,1.05,1.02,.84]],["stomp",[1.1,.97,.84]],["stomp_2",[.825,.74]],["snort",[.94,.8,.66]]]
 for row in want:
  for secs in row[1]:
   v.warn(row[0],secs)
   var long=v.throat.stream.get_length()/v.throat.pitch_scale
   assert(long<=secs+.02 and (long>secs-.12 or row[0]=="snort"),"%s warning of %.2f s runs %.2f s"%[row[0],secs,long])
 for clip in v.CLIPS.values(): assert(clip.mix_rate==48000 and not clip.stereo and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED)
 v.warn("sweep",1.05)
 var tell=v.throat.stream
 for i in 6: v.say("step")
 v.say("slam")
 v.say("kick")
 assert(v.throat.stream==tell and v.throat!=v.ground and v.ground!=v.feet)
 v.say("slam")
 var landed=v.ground.volume_db
 v.warn("stomp_2",.83)
 assert(v.ground.volume_db<landed-3.)
 fresh()
 b.wind=52.
 b.charge_count=0
 b.start_charge(12.,1.175)
 assert(b.arc==0. and v.throat.stream in [v.CLIPS.charge_1,v.CLIPS.charge_2])
 b.start_charge(12.,1.175)
 assert(b.arc!=0. and v.throat.stream in [v.CLIPS.sweep_1,v.CLIPS.sweep_2])
 for i in 3:
  b.wind=[100.,60.,30.][i]
  b.bolt()
  assert(v.throat.stream==v.CLIPS["call_%d"%(i+1)])
 b.wind=66.
 b.break_away()
 assert(v.throat.stream==v.CLIPS.shove)
 b.roar()
 assert(v.throat.stream==v.CLIPS.roar)
 b.deserialize(null)
 assert(not v.throat.playing)
 g.message=""
 g.combat.shove=Vector3.ZERO
 print("PASS Strider voice: warnings fit their wind-ups, curved charges sound different, feet never cut one short")

# It buckles, drops and hits the ground once, loud enough to feel from across the valley, and only when it really falls
func verify_fall():
 fresh()
 b.wind=20.
 b.furious=true
 b.state="square"
 b.pose(0.)
 g.set_player_pos(b.p+b.face*45.)
 b.voice.hush()
 b.voice.ground.stream=null
 b.tremor=0.
 b.wear(20./b.TOLL)
 assert(b.state=="down" and b.voice.throat.stream==b.voice.CLIPS.down and b.camera_shake()==Vector3.ZERO)
 var time=0.
 var was=b.pose_down
 while b.falling<b.LANDS-DT*1.5:
  b.pose(DT)
  time+=DT
  assert(b.pose_down>=was and b.pose_down<1. and b.voice.ground.stream==null)
  was=b.pose_down
 while b.falling<b.LANDS: b.pose(DT)
 assert(b.voice.ground.stream==b.voice.CLIPS.fall and b.pose_down>.93 and absf(time-b.LANDS)<.1)
 assert(b.camera_shake().length()>.05)
 b.tremor_age=.5
 assert(b.camera_shake().length()>.005)
 b.voice.ground.stream=null
 for i in 60: b.pose(DT)
 assert(b.voice.ground.stream==null and is_equal_approx(b.pose_down,1.))
 # Finished off on the ground: no second fall. Loaded dead: none either
 b.die()
 for i in 90: b.pose(DT)
 assert(b.voice.ground.stream==null and b.pose_dead>.95)
 b.deserialize(b.serialize())
 b.pose(0.)
 for i in 30: b.pose(DT)
 assert(b.voice.ground.stream==null and b.pose_down==1.)
 # Killed on its feet, it lands before it rolls
 b.deserialize(null)
 b.pose(0.)
 b.die()
 for i in 12: b.pose(DT)
 assert(b.pose_dead==0. and b.voice.ground.stream==null)
 for i in 60: b.pose(DT)
 assert(b.pose_dead>.5 and b.voice.ground.stream==b.voice.CLIPS.fall)
 b.deserialize(null)
 b.pose(0.)
 g.message=""
 print("PASS Strider fall: buckles, lands once, felt from 45 m, silent when loaded or finished")

func run(game):
 g=game
 b=g.strider
 verify_score()
 var keep={"pos":g.pos,"yaw":g.yaw,"pitch":g.pitch,"health":g.combat.health,"stamina":g.stamina,"bag":g.bag.duplicate(),"meat":g.food.pantry.strider_meat,"fight":g.creatures.serialize(),"b":b.serialize(),"clock":g.elapsed}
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
 verify_voice()
 verify_fall()
 rounds()
 moves()
 # Skilled and careless hunts both work; only the careless one hurts
 fresh()
 var good=hunt(true)
 assert(b.state=="down" and good[1]==0,"Careful hunt "+str(good))
 fresh()
 var bad=hunt(false)
 assert(b.state=="down" and bad[1]>0,"Careless hunt "+str(bad))
 var legs=0
 for r in b.ROUNDS: legs+=r.bolts
 assert(good[0]<bad[0] and good[2]==legs and good[3]==2 and bad[3]==2,"Rounds "+str(good)+str(bad))
 g.combat.shove=Vector3.ZERO
 print("Strider route ",roundi(b.length)," m. Careful hunt ",good," careless ",bad," (seconds, hits, bolts, breaks)")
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
 assert(b.state=="square" and b.cut==half and b.wind==b.ROUNDS[2].corner)
 b.wind=1.
 b.wear(9.)
 assert(b.state=="down")
 while not b.relay: assert(b.work(DT,true))
 assert(g.trip.powered() and g.trip.charge_left()==0. and b.state=="down")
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
 b.state="square"
 b.wind=1.
 b.wear(9.)
 place(b.p-b.face.rotated(Vector3.UP,PI/2.)*3.,b.p)
 var stabs=0
 while not b.killed and stabs<30:
  assert(b.in_reach(g.combat.REACH)!=null)
  b.hurt(g.combat.SPEAR_DAMAGE,"spear",b.p)
  stabs+=1
 assert(b.killed and stabs==6,"Stabs "+str(stabs))
 var hide=g.bag[5]
 var meat=g.food.pantry.strider_meat
 for i in 900: b.work(DT,true)
 assert(b.cuts==3 and g.bag[5]==hide+8 and g.food.pantry.strider_meat==meat+12 and b.prompt()=="")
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
 g.food.pantry.strider_meat=keep.meat
 g.combat.health=keep.health
 g.stamina=keep.stamina
 g.elapsed=keep.clock
 g.yaw=keep.yaw
 g.pitch=keep.pitch
 g.set_player_pos(keep.pos)
 g.update_camera()
 print("PASS Strider route, chase, cornered fight, relay, spare, kill, butcher and save")
