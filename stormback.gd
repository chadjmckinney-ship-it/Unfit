extends Node3D
# The Stormback, Keeper of the Glass Flats, awake. His body is streamed with his den: this finds it, decides, and moves it.
# Positions are map coordinates. g is landing.gd.
#
# The fight is his charge. It fills, his blades glow by it, and while he holds any of it his plates throw a weapon off.
# When it is full he sets himself, the arc runs down his fan, and he lets go: at the nearest lightning rod standing within
# ROD_REACH of him, and if there is none, at you. A bolt that goes into a rod leaves him empty for a few seconds, and only
# then can he be hurt. He has six pairs of blades and no other count. Each takes PAIR_HP, and one blow never takes two.
#
# He learns. After two pairs he goes and stamps flat the rod that robbed him. After four he brings the weather: it goes
# dark, the bolt forks, and every fork needs a rod of its own. Let him go too long without a bolt in the ground and a pair
# relights. He is outlasted, not killed: with the last pair out he lies down, and stays down.
const Body=preload("res://stormback_body.gd")
const Rod=preload("res://lightning_rod.gd")
const Press=preload("res://solid_animal.gd")
const PAIRS=6
const PAIR_HP=170.
# Pairs gone before he goes after rods, and before the storm
const LEARNS=2
const MAD=4
# By stage: seconds to fill, seconds of warning once he sets himself, seconds he is empty after a bolt goes to ground
const FILL=[13.,11.,8.]
const WARN=[3.4,3.,2.5]
const SPENT=[7.5,6.8,6.]
# The last of the warning, when where it will land no longer follows you
const LOCK=.4
const ROD_REACH=14.
const BOLT_REACH=36.
const BOLT=56.
const BOLT_WIDE=2.1
const STOMP=49.
const STOMP_WIDE=3.1
const STOMP_TIME=1.7
const SWEEP=34.
const SWEEP_TIME=1.5
const SWEEP_WIDE=.95
# What comes off his plates if you stand against him while he holds a charge
const SHED=26.
const HUG=1.7
# And standing off his flank, where neither foot nor tail comes, earns a spark: by stage, the seconds he puts up with it
const SPIT=26.
const SPIT_WIDE=1.7
const SPIT_REACH=9.
const SPIT_WARN=.95
const LOITER=[4.5,3.8,3.]
const WALK=[2.4,2.8,3.5]
const TURN=[.55,.62,.8]
# How near wakes him, measured from his hide
const NOTICE=3.
# How far he will go from where he sleeps, and how far off you have to be for him to give it up
const LEASH=40.
const EDGE=90.
const PATIENCE=22.
# Seconds without a bolt in the ground before a dark pair relights
const RELIGHT=50.
const FIGHTING=["waking","stalk","stomp","sweep","brace","fired","spent","rouse","crack","rage","wreck"]

var g
var w
var body
var den
var static_
var state="asleep"
var t=0.
var age=0.
var p=Vector3.ZERO
var yaw=PI
var home=Vector3.ZERO
var home_yaw=PI
var lost=0
var hp=PAIR_HP
var charge=.3
var starve=0.
var away=0.
var wait=0.
var hug=0.
var shedding=-1.
var loiter=0.
var spit=null
var side=1.
var struck=false
var again=false
var wrecking=false
var robbed=null
var raged=false
var targets=[]
var locked=false
var mend=0.
var jaw=0.
var parts=[]
var parts_at=-1
var frame=0
var tread=0.
var gloom=0.
var glare=0.
var tremor=0.
var tremor_age=9.
var drift=Vector3.ZERO
var stood=null
var won=false
var met=false
var said={}
var lay=null
var skin=Press.new()
var ground=preload("res://stormback_ground.gd").new()
var voice=preload("res://stormback_voice.gd").new()
var rng=RandomNumberGenerator.new()

func setup(game):
 g=game
 w=g.world
 rng.seed=w.layout.stream(66207)
 add_child(voice)
 ground.begin(self)

func flat(v):
 v.y=0.
 return v.normalized() if v.length()>.001 else Vector3.ZERO
func fwd(): return Vector3(-sin(yaw),0.,-cos(yaw))
func turned(): return Basis(Vector3.UP,yaw)
# A place given in his own metres: x to his right, z behind him
func out(q:Vector3): return p+turned()*q
func into(at:Vector3): return turned().inverse()*(at-p)
func dist(): return Vector2(g.pos.x-p.x,g.pos.z-p.z).length()
func fighting(): return state in FIGHTING
func busy(): return fighting() or state in ["home","yielding"]
# 0 while he is only an animal, 1 once he has learned what a rod is, 2 mad
func stage(): return 0 if lost<LEARNS else (1 if lost<MAD else 2)
func pace(): return 1.25 if stage()==2 else 1.
func sound(id,at=null,pace_=1.): voice.say(id,(g.pos-(p+Vector3.UP*3. if at==null else at)).length(),pace_)
func once(id,text,secs=7.):
 if said.has(id): return
 said[id]=true
 g.say(text,secs)
func go(next,secs=0.):
 state=next
 t=secs
 age=0.
# The triangles you see and stand on
func height(x,z):
 var wild=w.wilds
 var q=Vector2(x,z)
 var id=wild.cell(q)
 var tile=wild.tiles.get(id)
 if not tile or not tile.has("verts"): return w.height(x,z)
 return wild.tile_height(tile.verts,q-Vector2(id)*wild.TILE)
func floor_at(x,z): return Vector3(x,height(x,z),z)
func grounded_(at): return at.y-height(at.x,at.z)<1.4

# ---- finding him ----

func find():
 var rec=w.wilds.distress.dens.get(2)
 var site=null
 if rec and Vector2(g.pos.x,g.pos.z).distance_to(rec.p)<220.:
  var tile=w.wilds.tiles.get(w.wilds.cell(rec.p))
  if tile: site=tile.get("encounter")
 if site==null or not is_instance_valid(site):
  if body!=null: let_go()
  return false
 if site!=den or not is_instance_valid(body):
  let_go()
  den=site
  body=site.get_node_or_null("Stormback")
  if body==null: return false
  static_=null
  for c in site.get_children(): if c is StaticBody3D: static_=c
  home=w.to_local(site.global_position)
  home_yaw=PI
  body.stepped=stepped
  body.landed=landed
  body.crackled=crackled
  body.ground=func(at): return w.to_global(floor_at(w.to_local(at).x,w.to_local(at).z)).y
  voice.ready_up()
  settle()
 return true
func let_go():
 voice.hush()
 ground.clear_all()
 targets.clear()
 body=null
 den=null
 static_=null
 if busy(): rest()
# Straight to how he is when nobody has been here: asleep on his feet where he was found, or down where he gave in
func settle():
 rest()
 ground.clear_all()
 targets.clear()
 if won:
  go("down")
  lost=PAIRS
  var at=home
  var way=home_yaw
  if lay is Array and lay.size()==3 and Vector2(lay[0]-home.x,lay[1]-home.z).length()<LEASH+12.:
   at=Vector3(lay[0],0.,lay[1])
   way=lay[2]
  p=floor_at(at.x,at.z)
  yaw=way
 else:
  p=floor_at(home.x,home.z)
  yaw=home_yaw
 body.brace=0.
 body.spent=0.
 body.stomp=-1.
 body.sweep=-1.
 body.sight=null
 body.low=1. if won else 0.
 body.fan=0. if won else -1.
 body.pairs=float(PAIRS-lost)
 body.charge=.06 if won else .3
 body.down=body.low
 body.shown=body.charge
 body.arc=-9.
 body.hits.clear()
 place()
 body.settle_down()
 body.alone=true
 solid(true)
# Everything about this fight forgotten
func rest():
 go("asleep")
 lost=0
 hp=PAIR_HP
 charge=.3
 starve=0.
 away=0.
 wait=0.
 hug=0.
 shedding=-1.
 loiter=0.
 spit=null
 struck=false
 again=false
 wrecking=false
 robbed=null
 raged=false
 locked=false
 mend=0.
 jaw=0.
 stood=null
 drift=Vector3.ZERO
# After a fall or a jump across the map
func calm():
 voice.hush()
 if is_instance_valid(body): settle()
 else: rest()
func place():
 p.y=height(p.x,p.z)
 body.global_transform=Transform3D(turned(),w.to_global(p))
# Standing still for good he is part of the world, with real shapes on him. On the move he pushes you aside instead
func solid(on):
 if static_==null or not is_instance_valid(static_): return
 if on: body.collide(static_)
 for s in body.shapes: s.disabled=not on
# His round-ended parts where he stands this frame, in map coordinates
func shell():
 if parts_at!=frame:
  parts_at=frame
  parts=body.solids(w.global_transform.affine_inverse()*body.bones.global_transform)
 return parts
func near_hide(at): return Body.outside(shell(),at)
# How much room there is between you, standing, and the nearest of him
func gap():
 var best=INF
 for q in shell():
  var c=Geometry3D.get_closest_points_between_segments(q[0],q[1],g.pos+Vector3.UP*.3,g.pos+Vector3.UP*1.5)
  best=minf(best,c[0].distance_to(c[1])-q[2])
 return best

# ---- each frame ----

func tick(dt):
 if not find(): return
 frame+=1
 if stood!=null and dt>0.: drift=drift.lerp((g.pos-stood)/dt,minf(1.,dt*7.)).limit_length(8.)
 stood=g.pos
 age+=dt
 t-=dt
 tremor_age+=dt
 glare=maxf(0.,glare-dt*4.)
 gloom=move_toward(gloom,1. if raged and fighting() else 0.,dt/(4. if raged and fighting() else 6.))
 if state=="asleep": doze(dt)
 elif state!="down":
  fight(dt)
  look(dt)
  if not is_instance_valid(body) or body.alone: return ground.tick(dt)
  place()
  body.follow(null,dt,jaw)
  bump(dt)
 ground.tick(dt)

func doze(_dt):
 if dist()>14. or g.building: return
 if gap()<NOTICE: wake()
func wake():
 if state!="asleep" or won: return
 rest()
 go("waking",2.4)
 charge=.3
 body.alone=false
 solid(false)
 sound("bellow")
 shake(p,.03)
 # You have found whose ground this is, whether or not you stopped to write it down
 g.trip.radio.found[2]=true
 if not met:
  met=true
  g.say("That is not a landmark. It is forty tonnes of capacitor with a temper, and you have its attention.",7.)

func fight(dt):
 var far=Vector2(g.pos.x-home.x,g.pos.z-home.z).length()
 if far>EDGE and state!="home": return calm()
 var d=dist()
 wait-=dt
 if state in ["stalk","stomp","sweep","wreck"]:
  charge=minf(1.,charge+dt/FILL[stage()])
  starve+=dt
  if lost>0 and starve>RELIGHT: relight()
 away=away+dt if d>BOLT_REACH else 0.
 if away>PATIENCE and state in ["stalk","fired"]: return leave()
 if state in ["stalk","wreck","brace","fired"]: shed(dt)
 if spit!=null: spitting(dt)
 crush()
 match state:
  "waking":
   turn_to(flat(g.pos-p),dt,TURN[0])
   if t<=0.: go("stalk")
  "stalk": stalk(dt,d)
  "stomp":
   body.stomp=clampf(1.-t/(STOMP_TIME/pace()),0.,1.)
   if t<=0.:
    body.stomp=-1.
    for m in targets: ground.lift(m.mark)
    targets.clear()
    if wrecking:
     wrecking=false
     robbed=null
    # When he is mad the other foot follows
    if again:
     again=false
     if reach_foot(-side,g.pos): return stomp_(-side)
    go("stalk")
    wait=.7/pace()
  "sweep":
   body.sweep=clampf(1.-t/(SWEEP_TIME/pace()),0.,1.)
   lash()
   if t<=0.:
    body.sweep=-1.
    go("stalk")
    wait=.6/pace()
  "brace": bracing(dt,d)
  "fired":
   if t<=0.: go("stalk")
  "spent":
   if t<=0.: go("rouse",1.4)
  "rouse":
   # He gets his feet under him and throws off whoever is on him
   if age-dt<.45 and age>=.45: throw_off(9.)
   if t<=0.: after()
  "crack":
   if age-dt<.5 and age>=.5: throw_off(11.)
   if t<=0.:
    if lost>=MAD and not raged: rage()
    else: after()
  "rage":
   if t<=0.: after()
  "wreck": wreck(dt)
  "home": going_home(dt,d)
  "yielding":
   if t<=0.:
    go("down")
    body.alone=true
    solid(true)

# What he does once he has his feet again
func after():
 if stage()>0 and robbed!=null and robbed in g.builder.pieces:
  go("wreck",15.)
  once("learned","He has worked out what the rod was for. He is going to go and stand on it. Plant another.")
 else:
  robbed=null
  go("stalk")
  wait=.4

# ---- getting to you ----

func turn_to(dir,dt,rate):
 if dir==Vector3.ZERO: return 0.
 var to=atan2(-dir.x,-dir.z)
 yaw=rotate_toward(yaw,to,rate*pace()*dt)
 return absf(angle_difference(yaw,to))
# Forward at a walk, as far as his leash
func advance(dt,much=1.,leash=LEASH):
 var next=p+fwd()*WALK[stage()]*much*dt
 if Vector2(next.x-home.x,next.z-home.z).length()>leash and Vector2(next.x-home.x,next.z-home.z).length()>Vector2(p.x-home.x,p.z-home.z).length(): return
 p=next
# Where a forefoot comes down when he stamps: 1 his right, -1 his left
func foot(s): return out(Vector3(s*2.,0.,-2.79))
func reach_foot(s,at): return Vector2(at.x-foot(s).x,at.z-foot(s).z).length()<STOMP_WIDE*.82
func stalk(dt,d):
 if charge>=1. and (d<BOLT_REACH or not rods(p,ROD_REACH).is_empty()): return brace()
 var q=into(g.pos+Vector3(drift.x,0.,drift.z)*.5)
 if wait<=0. and grounded_(g.pos):
  for s in [1.,-1.]:
   if reach_foot(s,out(q)):
    again=stage()==2
    return stomp_(s)
  # Behind him, inside the swing of his tail
  if q.z>3.6 and q.z<8.4 and absf(q.x)<3.: return sweep_(1. if q.x>=0. else -1.)
 var off=turn_to(flat(g.pos-p),dt,TURN[stage()])
 # He walks onto you. Side on, he only turns
 if off<1. and d>5.2: advance(dt,1. if off<.5 else .5)

func stomp_(s):
 loiter=0.
 side=s
 body.stomp_side=s
 body.stomp=0.
 struck=false
 go("stomp",STOMP_TIME/pace())
 sound("sweep",foot(s),.7)
 var m=ground.mark(floor_at(foot(s).x,foot(s).z),STOMP_WIDE,0.)
 targets=[{"mark":m,"rod":null,"at":m.at}]
func sweep_(s):
 loiter=0.
 side=s
 body.sweep_side=s
 body.sweep=0.
 struck=false
 go("sweep",SWEEP_TIME/pace())
 sound("sweep",out(Vector3(0.,1.,5.)))
# A foot or the tail has landed
func landed(at,kind):
 if not fighting(): return
 at=w.to_local(at)
 if kind!="stomp": return
 sound("stomp",at)
 shake(at,.05)
 ground.stamp(at,STOMP_WIDE)
 for m in targets: m.mark.fill=1.
 for rec in rods(at,STOMP_WIDE+.2): break_rod(rec)
 var off=g.pos-at
 if Vector2(off.x,off.z).length()<STOMP_WIDE and grounded_(g.pos):
  strike(STOMP,at,true,flat(off)*9. if flat(off)!=Vector3.ZERO else fwd()*9.)
# His tail, link by link, where it is this frame
func tail():
 var line=[]
 var here=w.global_transform.affine_inverse()*body.bones.global_transform
 for n in Body.TAIL: line.append(here*body.bones.get_bone_global_pose(body.index[n]).origin)
 line.append(line[4]+(line[4]-line[3]).normalized()*.9)
 return line
func lash():
 # It is heavy, and comes round later than he throws it
 if body.sweep<.38 or body.sweep>.95: return
 var line=tail()
 for i in 5:
  for rec in rods(line[i],4.):
   if Geometry3D.get_closest_point_to_segment(rec.pos+Vector3.UP*.8,line[i],line[i+1]).distance_to(rec.pos+Vector3.UP*.8)<.8: break_rod(rec)
 if struck: return
 for i in 5:
  var c=Geometry3D.get_closest_points_between_segments(line[i],line[i+1],g.pos+Vector3.UP*.3,g.pos+Vector3.UP*1.6)
  if c[0].distance_to(c[1])>SWEEP_WIDE: continue
  struck=true
  var across=turned()*Vector3(side,0.,0.)
  strike(SWEEP,line[i],false,across*9.+flat(g.pos-p)*3.)
  return
func stepped(at,hard):
 if not fighting() and state!="home": return
 at=w.to_local(at)
 if hard<.99: sound("step",at,lerpf(1.1,.9,hard))
 shake(at,.008+.012*hard)
 if hard>.6: ground.spray(ground.ground,at,.5)
func crackled(at,strength):
 if state=="asleep" or state=="down": return
 sound("crackle",w.to_local(at),.8+.5*strength)

# Standing against him is no shelter while he holds a charge
func shed(dt):
 var near=gap()
 if shedding>=0.:
  shedding-=dt
  if shedding>0.: return
  shedding=-1.
  hug=0.
  glare=maxf(glare,.4)
  sound("zap",g.pos)
  ground.flare(g.pos+Vector3.UP*1.2,"a98cff",5.,7.)
  if near<2.2:
   g.combat.burst(g.pos+Vector3.UP*1.1,"c9b8ff",10,4.)
   strike(SHED*g.combat.shock_scale(),p+Vector3.UP*2.,false,flat(g.pos-p)*8.)
  return
 hug=hug+dt if near<1.5 else maxf(0.,hug-dt*.6)
 if hug>HUG:
  shedding=.8
  if body.arc<-1.5: body.arc=-1.
  sound("crackle",p,1.4)
  return
 # Off his flank he has no foot or tail for you, so he spares a spark
 loiter=loiter+dt if near<SPIT_REACH and state=="stalk" and spit==null else maxf(0.,loiter-dt)
 if loiter>LOITER[stage()]:
  loiter=0.
  spit={"t":SPIT_WARN,"mark":ground.mark(floor_at(g.pos.x,g.pos.z),SPIT_WIDE,0.)}
  if body.arc<-1.5: body.arc=-1.
  sound("crackle",p,1.6)
  once("spit","He does not have to turn round to reach you. Stand near him long enough and he spares you a spark. Keep moving.",7.)
func spitting(dt):
 spit.t-=dt
 if state in ["spent","crack","rouse","yielding","down","home","asleep"]:
  ground.lift(spit.mark)
  spit=null
  return
 if spit.t>LOCK*.7: ground.place(spit.mark,floor_at(g.pos.x,g.pos.z))
 spit.mark.fill=clampf(1.-spit.t/SPIT_WARN,0.,1.)
 if spit.t>0.: return
 var at=spit.mark.at
 ground.lift(spit.mark)
 spit=null
 body.strike_at(w.to_global(at+Vector3.UP*.1),.2)
 glare=maxf(glare,.35)
 sound("zap",at)
 ground.flare(at+Vector3.UP*.8,"cfd8ff",7.,9.)
 var off=g.pos-at
 if Vector2(off.x,off.z).length()<SPIT_WIDE and absf(off.y)<3.:
  g.combat.burst(g.pos+Vector3.UP*1.1,"c9b8ff",10,4.)
  strike(SPIT*g.combat.shock_scale(),p+Vector3.UP*3.,false,(flat(off) if flat(off)!=Vector3.ZERO else flat(g.pos-p))*6.)
# Anything of yours he treads on
func crush():
 if body.speed<.08 and state!="sweep": return
 tread+=1.
 if fmod(tread,6.)>0.: return
 for rec in rods(p,10.):
  if near_hide(rec.pos+Vector3.UP*.7)<.2: break_rod(rec)

# ---- the bolt ----

func rods(at,reach):
 var found=[]
 for rec in g.builder.pieces:
  if rec.id==Rod.ID and Vector2(rec.pos.x-at.x,rec.pos.z-at.z).length()<reach: found.append(rec)
 found.sort_custom(func(a,b): return a.pos.distance_squared_to(at)<b.pos.distance_squared_to(at))
 return found
func break_rod(rec):
 if not rec in g.builder.pieces: return
 var at=rec.pos
 g.builder.remove_piece(rec)
 sound("break",at)
 g.combat.burst(at+Vector3.UP*1.6,"9fb3c2",14,5.)
 g.combat.burst(at+Vector3.UP*3.4,"c89f56",8,4.)
 ground.spray(ground.ground,at,.6)
 if robbed==rec: robbed=null
func brace():
 go("brace",WARN[stage()])
 locked=false
 for m in targets: ground.lift(m.mark)
 targets.clear()
 sound("whine",null,3./WARN[stage()])
 aim()
 if rods(p,ROD_REACH).is_empty():
  once("brace","The arc is running down its fan. When it reaches the back it lets go, at the tallest thing near it. Right now that is you. Move when the ring stops following you.",9.)
func forks(): return 2 if stage()==2 else 1
# Where each fork is going: a rod if one stands near enough, otherwise you, or the ground beside you
func aim():
 var near=rods(p,ROD_REACH)
 var want=[]
 for i in forks():
  if i<near.size(): want.append({"rod":near[i],"at":near[i].pos})
  elif not want.any(func(q): return q.rod==null and q.get("you",false)):
   var lead=g.pos+Vector3(drift.x,0.,drift.z)*LOCK*[0.,.5,.8][stage()]
   if Vector2(lead.x-p.x,lead.z-p.z).length()>BOLT_REACH: lead=p+flat(lead-p)*BOLT_REACH
   want.append({"rod":null,"at":floor_at(lead.x,lead.z),"you":true})
  else:
   # The second fork cuts off the way you are going
   var way=flat(Vector3(drift.x,0.,drift.z))
   if way==Vector3.ZERO: way=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
   var at=g.pos+way*4.6
   want.append({"rod":null,"at":floor_at(at.x,at.z)})
 for i in want.size():
  if i>=targets.size():
   want[i].mark=ground.mark(want[i].at,BOLT_WIDE,1. if want[i].rod!=null else 0.)
   targets.append(want[i])
  else:
   var m=targets[i].mark
   m.safe=1. if want[i].rod!=null else 0.
   ground.place(m,want[i].at)
   want[i].mark=m
   targets[i]=want[i]
func bracing(dt,_d):
 turn_to(flat(g.pos-p),dt,TURN[stage()]*.5)
 if t>LOCK: aim()
 elif not locked:
  locked=true
  aim()
 var u=clampf(age/WARN[stage()],0.,1.)
 for m in targets: m.mark.fill=u
 if t<=0.: fire()
func fire():
 body.discharge()
 glare=1.
 shake(p,.06)
 sound("thunder")
 var took=[]
 var missed=false
 for m in targets:
  if m.rod!=null and m.rod in g.builder.pieces:
   took.append(m.rod)
   var tip=m.rod.pos+Rod.CROWN
   body.strike_at(w.to_global(tip),.3)
   ground.flare(tip,"cfd8ff",14.,16.)
   ground.flare(m.rod.pos+Vector3.UP*.4,"ffb648",5.,8.)
   g.combat.burst(tip,"e8ecff",12,5.)
   sound("ground",m.rod.pos)
  else:
   missed=true
   body.strike_at(w.to_global(m.at),.3)
   ground.flare(m.at+Vector3.UP*.8,"cfd8ff",14.,16.)
   ground.spray(ground.ground,m.at,.7)
   var off=g.pos-m.at
   if Vector2(off.x,off.z).length()<BOLT_WIDE and absf(off.y)<3.:
    strike(BOLT*g.combat.shock_scale(),p+Vector3.UP*4.,true,(flat(off) if flat(off)!=Vector3.ZERO else flat(g.pos-p))*8.)
  ground.lift(m.mark)
 targets.clear()
 charge=0.
 if took.is_empty() or missed:
  if not took.is_empty(): once("half","Half of it went into the rod. The other half went looking for you. He is not empty until every fork has iron of its own.",8.)
  go("fired",1.2)
  return
 starve=0.
 robbed=took[0]
 go("spent",SPENT[stage()])
 once("spent","The rod took it. He is empty, and his plates are only plates. Hit him now, before he fills again.",8.)

# ---- running out of pairs ----

func relight():
 starve=0.
 lost-=1
 hp=PAIR_HP
 glare=maxf(glare,.3)
 sound("crackle",null,.6)
 if lost<MAD: raged=false
 once("relit","He has had the time to grow a pair back. Keep his bolts going into iron.")
func lose_pair():
 lost+=1
 hp=PAIR_HP
 sound("shatter")
 shake(p,.04)
 body.leans_go+=Vector3(-.7,0.,.5 if lost%2 else -.5)
 body.sits_go.y-=.4
 # Off the pair that went: the last one still burning, each side
 for i in [PAIRS-lost,PAIRS+PAIRS-lost]:
  var tip=w.to_local(body.tips()[i])
  g.combat.burst(tip,"ffb648",16,6.)
  g.combat.burst(tip,"7a6a78",10,4.)
 if lost>=PAIRS: return give_in()
 go("crack",1.7)
 sound("bellow",null,1.12)
 if lost==1: g.say("One pair out. Five to go, and each one needs a bolt in the ground first.",5.)
func rage():
 raged=true
 go("rage",2.6)
 sound("bellow",null,.86)
 shake(p,.05)
 g.say("Two pairs left, and he has brought the weather with him. It forks now. One rod is one rod short.",7.)
func give_in():
 won=true
 lay=[snappedf(p.x,.01),snappedf(p.z,.01),snappedf(yaw,.01)]
 go("yielding",4.2)
 for m in targets: ground.lift(m.mark)
 targets.clear()
 charge=0.
 sound("down")
 g.combat.mark_big=true
 g.say("His last pair is out and he has lain down. That is a Keeper giving in. Leave him be. He will not trouble this side of the Flats again.",9.)
 g.save_game()
# You have gone, and he goes back to where he sleeps, growing them back as he walks
func leave():
 go("home")
 mend=2.5
 for m in targets: ground.lift(m.mark)
 targets.clear()
 body.stomp=-1.
 body.sweep=-1.
 g.say("He has lost interest. His fan is filling again.",5.)
func going_home(dt,d):
 mend-=dt
 if mend<=0. and lost>0:
  mend=2.5
  lost-=1
  if lost<MAD: raged=false
 var to=home-p
 to.y=0.
 if d<16. and to.length()>3.:
  hp=PAIR_HP
  starve=0.
  return go("stalk")
 if to.length()>.6:
  if turn_to(flat(to),dt,TURN[0])<.9: advance(dt)
  return
 if absf(angle_difference(yaw,home_yaw))>.04:
  yaw=rotate_toward(yaw,home_yaw,TURN[0]*dt)
  return
 if lost>0: return
 settle()

# He goes to the rod that robbed him and stamps it flat
func wreck(dt):
 if robbed==null or not robbed in g.builder.pieces or t<=0.:
  robbed=null
  return go("stalk")
 for s in [1.,-1.]:
  if Vector2(robbed.pos.x-foot(s).x,robbed.pos.z-foot(s).z).length()<STOMP_WIDE*.6:
   wrecking=true
   return stomp_(s)
 var q=into(robbed.pos)
 # He lines a forefoot up on it, not his nose
 var aim_=out(Vector3(q.x-(2. if q.x>=0. else -2.),0.,q.z))
 var off=turn_to(flat(aim_-p) if q.z<-3.5 else flat(robbed.pos-p),dt,TURN[stage()])
 # A rod that took his bolt was within reach of him, so his leash lets out that much for it
 if off<.9: advance(dt,1.,LEASH+ROD_REACH+2.)

# ---- how it shows on him ----

func look(dt):
 if not is_instance_valid(body): return
 var up=state not in ["yielding","down"]
 body.brace=1. if state=="brace" else 0.
 body.spent=1. if state=="spent" else 0.
 body.low=0. if up else 1.
 body.fan=-1. if up else 0.
 body.pairs=move_toward(body.pairs,float(PAIRS-lost),dt*1.6)
 body.charge=lerpf(.10,1.,charge) if up and state!="spent" else .03
 body.sight=w.to_global(g.pos+Vector3.UP*1.5) if state in ["waking","stalk","stomp","brace","fired","rage","crack"] else null
 var open_=0.
 match state:
  "waking": open_=1. if age>.25 and age<1.7 else 0.
  "crack": open_=1. if age>.2 and age<1.3 else 0.
  "rouse": open_=.8 if age>.3 and age<1.1 else 0.
  "rage": open_=1. if age>.3 and age<2.1 else 0.
  "spent": open_=.35
 jaw=move_toward(jaw,open_,dt*5.)
func shake(at,much):
 var near=clampf(1.-at.distance_to(g.pos)/40.,0.,1.)
 if much*near<=tremor*exp(-7.*tremor_age): return
 tremor=much*near
 tremor_age=0.
func camera_shake():
 if tremor<=0. or tremor_age>.8: return Vector3.ZERO
 var force=tremor*exp(-7.*tremor_age)*(1.-smoothstep(.5,.8,tremor_age))
 return force*Vector3(cos(33.*tremor_age),.22*sin(41.*tremor_age),.35*sin(27.*tremor_age))
# You can't walk through him. He pushes you out sideways, so the way under his belly stays open
func bump(dt):
 if dt<=0. or dist()>12.:
  skin.footing=null
  return
 skin.press(g,shell(),p,fwd(),body.speed*Body.SIZE,dt)

# ---- him hitting you ----

func strike(amount,from,heavy,push):
 var got=g.combat.take(amount,from,heavy,.45)
 if got=="hit": g.combat.shove=push
 elif got=="blocked": g.combat.shove=push*.55
 return got
func throw_off(hard):
 if gap()>3.2: return
 g.combat.shove+=flat(g.pos-p)*hard
 shake(p,.03)

# ---- you hitting him ----

# What a line runs into on him: the nearest of his parts along it
func touch(a,b,fat):
 if not is_instance_valid(body): return null
 var best=null
 var first=INF
 for q in shell():
  var c=Geometry3D.get_closest_points_between_segments(q[0],q[1],a,b)
  if c[0].distance_to(c[1])>=q[2]+fat: continue
  var along=a.distance_to(c[1])
  if along<first:
   first=along
   best=c[1]
 return null if best==null else {"at":best}
func in_reach(reach):
 if not is_instance_valid(body) or dist()>reach+9.: return null
 var eye=g.pos+Vector3.UP*1.62
 return touch(eye,eye-g.cam.global_basis.z*reach,.24)
func on_path(a,b):
 if not is_instance_valid(body) or Vector2(a.x-p.x,a.z-p.z).length()>16.: return null
 return touch(a,b,.10)
func mine(thing): return static_!=null and thing==static_
func hurt(amount,by,hit):
 var at=hit.at
 if state=="asleep":
  tink(at)
  return wake()
 if state!="spent":
  tink(at)
  if fighting(): once("tink","His plates throw your edge off while he holds a charge. Put a bolt into a rod first.",7.)
  return
 g.combat.mark=1.
 g.combat.mark_big=false
 if by=="spear": g.combat.freeze=.07
 g.combat.impact(by,at)
 g.combat.burst(at,"ffb648",12,4.2)
 body.leans_go+=Vector3(.25,0.,.3*signf(into(at).x))
 hp-=amount
 if hp<=0.: lose_pair()
func tink(at):
 sound("tink",at)
 g.combat.burst(at,"b8a4ff" if fighting() else "8a7258",6,3.)

# ---- saving ----

func serialize():
 var d={"won":won,"met":met,"said":said.keys()}
 if won and lay is Array: d.lay=lay
 return d
func yes(d,id): return d.get(id) is bool and d[id]
func deserialize(d):
 won=false
 met=false
 lay=null
 said.clear()
 if d is Dictionary:
  won=yes(d,"won")
  met=yes(d,"met")
  if d.get("said") is Array:
   for id in d.said: if id is String: said[id]=true
  var at=d.get("lay")
  if won and at is Array and at.size()==3 and g.records.numbers(at): lay=[float(at[0]),float(at[1]),float(at[2])]
 calm()
