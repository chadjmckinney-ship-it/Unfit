extends Node3D
# Old Mother Cap, Keeper of the Capwood, awake. She never leaves the spot she grew in. Her body is streamed with her den:
# this finds it, decides, and moves it. Positions are map coordinates, measured from the middle of her.
#
# Her fight is her breathing. Out: the plates shut, spores roll, and she strikes. In: the plates open over her heart. She
# has three caps and no other count. The first goes out at 67%. The second goes at 35%, and then she is mad: quicker, two
# blows at a time, roots all round you, and a breath that flattens the clearing. Everything warns you first.
#
# Beyond RADIUS nothing she has can reach you, so nothing you have can reach her: she shuts, and stays shut until you are
# back. And she can only stay awake so long. After LIMIT she folds back in and lights her caps again.
const Body=preload("res://mothercap_body.gd")
# How far out she can hurt you, and how far off the ground
const RADIUS=11.
const TALL=3.2
const HEALTH=1450.
const FIRST=.67
const MAD=.35
# Seconds awake before she has to fold back in, and when you are told
const LIMIT=240.
const TIRING=60.
# Further off than this and she goes back to sleep
const EDGE=46.
const PATIENCE=30.
# Seconds her plates stay open, by stage
const OPEN=[3.5,3.2,2.7]
const MOVES=[2,3,4]
const HANG=4.6
# Long enough to walk to a tree if you have no breath left to run
const INHALE=3.4
const SLAM=26.
const SLAM_WIDE=2.
const SWEEP=18.
const BLAST=34.
const BLAST_FAR=17.
const BLAST_SPEED=24.
# Chambers of the heart, in metres from the middle of her: where, and how big
const CHAMBERS=[[Vector3(.32,2.05,-2.15),.64],[Vector3(-.64,2.81,-2.12),.54]]
const FIGHTING=["waking","open","exhale","attack","guarded","flinch","rage","inhale","blast","hang"]
# What she won't be interrupted in, whether or not you are still there
const COMMITTED=["waking","flinch","rage","inhale","blast","hang"]

var g
var w
var body
var den
var plates
var ground=preload("res://mothercap_ground.gd").new()
var state="asleep"
var t=0.
var age=0.
var hp=HEALTH
# Which caps still burn, as body.caps has them, and the order the small two go in
var alight=Vector3.ONE
var order=[1,2]
var lost=0
var clock=0.
var away=0.
var told=false
var won=false
var spared=false
var killed=false
var met=false
var base=Vector3.ZERO
var drift=Vector3.ZERO
var stood=null
var left=0
var wait=0.
var later=[]
var last=""
var hacks=0
var since_breath=0
var bombs_in=8.
var wave=-1.
var swept=false
var flare=0.
var lines=[[],[]]
var caught=[false,false]
var flinch=0.
var tremor=0.
var tremor_age=9.
var voice=preload("res://mothercap_voice.gd").new()
var gift=preload("res://mothercap_gift.gd").new()
var rng=RandomNumberGenerator.new()

func setup(game):
 g=game
 w=g.world
 rng.seed=w.layout.stream(66103)
 add_child(voice)
 ground.begin(self)
 gift.setup(self)
func sound(id,at=null,pace=1.): voice.say(id,base+Vector3.UP*5. if at==null else at,pace)

func flat(v):
 v.y=0.
 return v.normalized() if v.length()>.001 else Vector3.ZERO
func off(): return g.pos-base
func dist(): return Vector2(g.pos.x-base.x,g.pos.z-base.z).length()
func fighting(): return state in FIGHTING
func busy(): return fighting() or state in ["fold","mend","spent"]
# Whether she can hurt someone standing there. Whatever she can't hurt can't hurt her
func reaches(at):
 if Vector2(at.x-base.x,at.z-base.z).length()>RADIUS: return false
 return at.y-ground.height(at.x,at.z)<TALL
func stage(): return mini(lost,2)

func go(next,secs=0.):
 state=next
 t=secs
 age=0.

# ---- finding her ----

func find():
 var rec=w.wilds.distress.dens.get(1)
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
  body=g.weather.veil.find_body(site)
  if body==null: return false
  base=w.to_local(body.global_position)
  body.landed.connect(landed)
  plates=preload("res://mothercap_plates.gd").new()
  plates.setup(body,den)
  settle()
 return true
func let_go():
 voice.hush()
 gift.clear()
 body=null
 den=null
 plates=null
 if fighting() or state in ["fold","mend"]: rest()
 ground.clear_all()
# Straight to how she stands when nobody has been here
func settle():
 rest()
 if killed: go("dead")
 elif spared: go("sated")
 elif won: go("spent")
 var down=1. if killed or (won and not spared) else 0.
 body.awake=1. if down>0. else 0.
 body.spent=down
 body.heart=0. if killed else 1.
 body.caps=Vector3.ZERO if down>0. else Vector3.ONE
 alight=body.caps
 body.lit=.2 if down==0. else .5
 body.open=1. if down>0. else .2
 body.lid=body.open
 body.shut=0.
 body.guard=0.
 body.slack=0.
 body.drained=0.
 body.mad=0.
 body.pose(0.)
 plates.follow(body)
# Everything about this fight forgotten
func rest():
 go("asleep")
 hp=HEALTH
 alight=Vector3.ONE
 lost=0
 clock=0.
 away=0.
 told=false
 left=0
 wait=0.
 later.clear()
 last=""
 hacks=0
 since_breath=0
 bombs_in=8.
 wave=-1.
 flare=0.
 flinch=0.
 stood=null
 drift=Vector3.ZERO
# After a fall or a jump across the map
func calm():
 voice.hush()
 ground.clear_all()
 if is_instance_valid(body): settle()
 else: rest()

# ---- the fight ----

func wake():
 if state!="asleep" or won: return
 rest()
 order=[1,2] if rng.randf()<.5 else [2,1]
 go("waking",2.5)
 sound("wake")
 shake(base,.02)
 if not met:
  met=true
  g.say("The old growth has a pulse. It also has your attention, which I believe was the idea.",6.)

func tick(dt):
 gift.tick(dt)
 if not find(): return
 if stood!=null and dt>0.: drift=drift.lerp((g.pos-stood)/dt,minf(1.,dt*7.)).limit_length(8.)
 stood=g.pos
 age+=dt
 t-=dt
 flinch=maxf(0.,flinch-dt)
 if fighting(): fight(dt)
 else: quiet(dt)
 look(dt)
 gift.show()
 lines[0]=body.limbs[0].line()
 lines[1]=body.limbs[1].line()
 body.pose(dt)
 plates.follow(body)
 blows()
 ground.tick(dt)
 tremor_age+=dt

func fight(dt):
 if dist()>EDGE: return calm()
 clock+=dt
 var here=reaches(g.pos)
 away=0. if here else away+dt
 if not here and state not in COMMITTED and state!="guarded":
  go("guarded")
  later.clear()
  sound("tink")
 if clock>=LIMIT and state not in ["waking","flinch","rage","blast"]: return fold()
 if clock>=LIMIT-TIRING and not told:
  told=true
  g.say("She is spending light she can’t replace. About a minute, and she folds back in and grows it all again.",7.)
 match state:
  "waking": if t<=0.: breathe_out()
  "exhale": if t<=0.: press()
  "attack": attack(dt)
  "open": opened(dt)
  "guarded":
   # Whatever got through starts to close over
   if away>4.: hp=minf(hp+dt*5.,HEALTH*[1.,FIRST,MAD][stage()])
   if away>PATIENCE: fold()
   elif here and age>.35: press()
  "flinch":
   if t<=0.:
    if lost==2 and body.mad<.01 and last!="rage": rage()
    else: breathe_out()
  "rage": raging()
  "inhale":
   # It drags at you while she fills
   if here and dist()>5. and g.combat.shove.length()<2.: g.combat.shove=flat(-off())*1.1
   if t<=0.: blast()
  "blast":
   blow(dt)
   if t<=0.: go("hang",HANG)
  "hang":
   # Emptied out, and wide open. She still shuts on anyone who won't come near enough to be hit
   if not here:
    t+=dt
    if age>HANG+5.: go("guarded")
   elif t<=0.: breathe_out()

# Out: plates shut, light along the gills, and anyone up against her is pushed off before they close
func breathe_out():
 go("exhale",.85)
 flare=1.1
 sound("sigh")
 if dist()<5.6 and off().y<7.:
  g.combat.shove+=flat(off())*(10. if off().z<0. else 7.)
  w.wilds.cap.exposure+=.10
 if lost>0 or clock>20.: shed([1,2,2][stage()])
func press():
 go("attack")
 left=MOVES[stage()]
 wait=.15
 if lost==2:
  since_breath+=1
  # The big one: every other time round
  if since_breath>=2: return inhale()

func attack(dt):
 for l in later: l[0]-=dt
 for l in later.filter(func(l): return l[0]<=0.): act(l[1],l[2])
 later=later.filter(func(l): return l[0]>0.)
 wait-=dt
 bombing(dt)
 if wait>0.: return
 if left<=0:
  later.clear()
  hacks=0
  go("open",OPEN[stage()])
  return
 left-=1
 var move_=choose()
 last=move_[0]
 wait=act(move_[0],move_[1])
func opened(dt):
 bombing(dt)
 # No standing at her heart for nothing: the ground there warns you once she has lost a cap
 if stage()>0 and age-dt<1.25 and age>=1.25: ground.strike(lead(.5))
 if t<=0.: breathe_out()
func bombing(dt):
 bombs_in-=dt
 if bombs_in<=0.: shed([2,3,5][stage()])

# Where you will be by then, or near enough
func lead(secs):
 var at=g.pos+Vector3(drift.x,0,drift.z)*secs*[.55,.7,.85][stage()]*rng.randf_range(.45,1.1)
 var out=Vector2(at.x-base.x,at.z-base.z).limit_length(RADIUS)
 return ground.floor_at(base.x+out.x,base.z+out.y)

# Which of them can get to you. s is 1 for her right limb and -1 for her left; hers come down from well out to each side
func can_slam(s,q):
 if body.limb(s).busy(): return false
 var x=q.x*s
 var far=Vector2(x-3.,q.z-.15).length()
 if far<2.9 or far>9.2: return false
 return x>-1.6 if q.z<-4.7 else x>2.4
func can_sweep(s,q):
 if body.limb(s).busy(): return false
 var a=atan2(q.x*s,-q.z)
 var far=Vector2(q.x,q.z).length()
 # Nearer in than this it goes by over your head
 return a>.12 and a<1.85 and far>lerpf(6.5,7.8,smoothstep(.6,1.2,a)) and far<(10.2 if a<.4 else RADIUS)
func choose():
 var q=lead(.6)-base
 var list=[]
 for s in [1,-1]:
  if can_slam(s,q): list.append(["slam",s,3.])
  if can_sweep(s,q): list.append(["sweep",s,2.2])
 list.append(["root",0,1.1 if list else 3.])
 if stage()>0:
  list.append(["ripple",0,1.5])
  list.append(["volley",0,1.5])
 if stage()>1:
  if can_slam(1,q) or can_slam(-1,q): list.append(["double",1 if can_slam(1,q) else -1,3.])
  if can_sweep(1,q) or can_sweep(-1,q): list.append(["scissors",1 if can_sweep(1,q) else -1,2.4])
  list.append(["cage",0,1.9])
 var sum=0.
 for m in list:
  if m[0]==last: m[2]*=.2
  sum+=m[2]
 var roll=rng.randf()*sum
 for m in list:
  roll-=m[2]
  if roll<=0.: return m
 return list[-1]
# Starts one, and says how long before the next may follow
func act(kind,s):
 var hurry=body.pace
 match kind:
  "slam":
   var to=lead(.8/hurry)-base
   if not can_slam(s,to): to=g.pos-base
   body.slam(s,Vector3(to.x,ground.height(base.x+to.x,base.z+to.z)-base.y,to.z),1.4 if stage()<2 else .8)
   sound("heave",base+to*.5+Vector3.UP*6.,hurry)
   return 1.30/hurry
  "sweep":
   body.sweep(s)
   caught[0 if s>0 else 1]=false
   sound("sweep",g.pos+Vector3.UP*2.,hurry)
   return 1.45/hurry
  "root":
   ground.strike(lead(.7))
   sound("roots",g.pos)
   return 1.
  "volley":
   for i in 3: later.append([.42*i,"root",0])
   return 1.9
  "ripple":
   ripple_()
   return 1.65
  "double":
   act("slam",s)
   later.append([.42,"other",-s])
   return 1.75
  "other":
   if can_slam(s,lead(.7/hurry)-base): return act("slam",s)
   return act("root",0)
  "scissors":
   act("sweep",s)
   later.append([.80/hurry,"back",-s])
   return 2.1/hurry
  "back":
   if not body.limb(s).busy(): return act("sweep",s)
  "cage": return cage()
 return .5
# A line of them, running out from her feet through where you stand
func ripple_():
 var way=flat(lead(.5)-base)
 if way==Vector3.ZERO: way=Vector3.FORWARD
 ground.tear(base+way*4.2,base+way*RADIUS,1.)
 for i in 6: ground.strike(base+way*(4.6+1.25*i),.90+.10*i)
 sound("roots",base+way*6.)
# All round you with room to get out between them, and then one in the middle
func cage():
 var at=lead(.3)
 var turn=rng.randf()*TAU
 for i in 6:
  var p=at+Vector3(2.7,0,0).rotated(Vector3.UP,turn+i*TAU/6.)
  if Vector2(p.x-base.x,p.z-base.z).length()>4.2: ground.strike(p,1.)
 ground.strike(at,1.72)
 sound("roots",at)
 return 2.1
# Shaken out from under a cap that still burns. One of them always falls near you
func shed(n):
 bombs_in=[10.,7.5,5.][stage()]*rng.randf_range(.8,1.25)
 var spots=[]
 for i in 40:
  if spots.size()>=n: break
  var p=lead(1.2)+Vector3(rng.randf_range(-1.4,1.4),0,rng.randf_range(-1.4,1.4)) if spots.is_empty() else base+Vector3(rng.randf_range(4.8,RADIUS-.6),0,0).rotated(Vector3.UP,rng.randf()*TAU)
  if spots.any(func(q): return Vector2(q.x-p.x,q.z-p.z).length()<3.): continue
  spots.append(p)
 for p in spots:
  var way=flat(p-base)
  ground.shed(base+way*rng.randf_range(4.5,6.6)+Vector3.UP*rng.randf_range(8.4,9.2),p,ground.FLIGHT+rng.randf_range(-.1,.5))

# ---- down to her last cap ----

func rage():
 last="rage"
 go("rage",2.9)
 later.clear()
 body.pace=1.24
 for s in [1,-1]:
  if body.limb(s).busy(): body.bounce(s)
 body.rear(1)
 body.rear(-1)
 g.say("She has one cap left, and she has stopped being patient about it.",5.)
func raging():
 if age>=.75 and later.is_empty():
  later.append([99.,"",0])
  flare=1.7
  sound("roar")
  shake(base,.05)
  if dist()<9.: g.combat.shove+=flat(off())*13.
  # Her roots come up in a ring round her as she does it
  var turn=rng.randf()*TAU
  for i in 11: ground.strike(base+Vector3(6.2,0,0).rotated(Vector3.UP,turn+i*TAU/11.),.8+.03*i)
 if t<=0.:
  later.clear()
  since_breath=0
  press()
func inhale():
 go("inhale",INHALE)
 since_breath=0
 sound("draw")
 g.say("She is filling up. Get a tree between you and her.",3.5)
func blast():
 go("blast",1.15)
 wave=0.
 swept=false
 flare=2.
 sound("blast")
 shake(base,.055)
 if ground.dust:
  for i in 14: ground.spray(ground.ground,base+Vector3(5.4,0,0).rotated(Vector3.UP,i*TAU/14.),1.2,Vector3(1,0,0).rotated(Vector3.UP,i*TAU/14.)*1.3)
  ground.epicentre=base
  ground.wave_time=0.
func blow(dt):
 wave+=dt*BLAST_SPEED
 var d=dist()
 # It goes by you once, however far it carries you
 if not swept and wave>=d:
  swept=true
  if d>BLAST_FAR or off().y>12. or covered(): return
  w.wilds.cap.exposure+=.30
  strike(BLAST,base,true,flat(off())*14.)
# Something solid between you and her, whoever put it there
func covered():
 var way=flat(off())
 var from=base+way*minf(5.4,maxf(0.,dist()-1.))
 from.y=maxf(base.y,ground.height(from.x,from.z))+3.
 for up in [1.5,.8]:
  var hit=g.creatures.ray(from,g.pos+Vector3.UP*up,3)
  if hit.is_empty() or w.to_local(hit.position).distance_to(g.pos+Vector3.UP*up)<.35: return false
 return true

# ---- running out of time, and running out of caps ----

func fold():
 later.clear()
 go("fold",3.4)
 sound("fold")
 g.say("She has folded back in. Give her a minute and it will be as if you were never here." if clock>=LIMIT else "She has lost interest. Her light is coming back.",6.)
func lose_cap():
 lost+=1
 var n=order[lost-1] if lost<3 else 0
 alight[n]=0.
 body.jar([0.,1.,-1.][n] if n else 0.,1.6)
 sound("crack")
 shake(base,.03)
 later.clear()
 if lost==3:
  go("spent")
  won=true
  g.inventory.describe()
  g.combat.mark_big=true
  ground.clear_all()
  sound("last")
  g.say("Her last light is out, and she has let go. The heart is open. Take the filter and she may live. Or don’t, and she won’t.",9.)
  return
 go("flinch",1.35)
 if lost==1: g.say("One cap out. Two to go. She has started using the ground.",4.5)

func quiet(dt):
 match state:
  "asleep": pass
  "fold":
   if t<=0.: go("mend",1.6)
  "mend":
   # One at a time, the last to go out first
   if t<=0.:
    if lost>0:
     lost-=1
     alight[0 if lost==2 else order[lost]]=1.
     flare=1.5
     sound("sigh")
     t=1.9
    else: rest()
  "spent":
   # Bodd's filter is hers to give up: his side of it says when there is something to take
   if body.spent>=.999: g.rescue.cook.mother_defeated()
   if dist()>EDGE: let_her_sleep(false)
  "sated":
   if age>2. and alight!=Vector3.ONE and fmod(age,1.6)<dt:
    for i in 3:
     if alight[i]<1.:
      alight[i]=1.
      break

# ---- how it shows on her ----

func look(dt):
 flare=maxf(0.,flare-dt*(1.1 if state!="inhale" else 0.))
 var up=1. if fighting() or state in ["spent","dead"] else 0.
 body.awake=move_toward(body.awake,up,dt/(2.2 if up else 3.))
 body.spent=move_toward(body.spent,1. if state in ["spent","dead"] else 0.,dt/2.4)
 body.heart=move_toward(body.heart,0. if state=="dead" else 1.,dt/1.6)
 body.mad=move_toward(body.mad,1. if lost==2 and state in FIGHTING and last!="" and (state!="flinch") else 0.,dt/(1.1 if lost==2 else .8))
 body.pace=1.24 if lost==2 else 1.
 body.slack=1. if state=="hang" else 0.
 var out=not reaches(g.pos)
 body.shut=1. if state in ["guarded","fold","mend"] or flinch>0. or (state=="hang" and out) else 0.
 match state:
  "open": body.open=1.
  "hang": body.open=0. if out else 1.
  "spent","dead": body.open=1.
  "asleep","sated": body.open=0. if flinch>0. else .2
  _: body.open=0.
 match state:
  "open": body.lungs=.65
  "exhale": body.lungs=-1.
  "inhale": body.lungs=1.3
  "blast": body.lungs=-1.2
  "hang": body.lungs=-.4
  "rage": body.lungs=-1. if age>.7 and age<2.2 else .8
  _: body.lungs=0.
 var burn=flare
 if state=="inhale": burn=lerpf(.2,1.7,clampf(age/INHALE,0.,1.))
 body.flash=move_toward(body.flash,burn,dt*7.)
 # Awake she burns through what she has. In the last half minute it gutters
 var glow=lerpf(.2,1.,body.awake)
 if fighting():
  glow*=lerpf(1.,.72,clampf(clock/LIMIT,0.,1.))
  var low=smoothstep(LIMIT-TIRING*.5,LIMIT,clock)
  glow*=1.-low*(.25+.25*sin(clock*13.)*sin(clock*5.3))
 body.lit=glow
 for i in 3:
  var goal=alight[i]
  body.caps[i]=move_toward(body.caps[i],goal,dt*(1.1 if goal<body.caps[i] else .6))
  if goal<.5 and body.caps[i]>.05: body.caps[i]=clampf(body.caps[i]*(1.+.12*sin(age*43.)),0.,1.)

func shake(at,much):
 var near=clampf(1.-at.distance_to(g.pos)/34.,0.,1.)
 if much*near<=tremor*exp(-7.*tremor_age): return
 tremor=much*near
 tremor_age=0.
func camera_shake():
 if tremor<=0. or tremor_age>.8: return Vector3.ZERO
 var force=tremor*exp(-7.*tremor_age)*(1.-smoothstep(.5,.8,tremor_age))
 return force*Vector3(cos(33.*tremor_age),.22*sin(41.*tremor_age),.35*sin(27.*tremor_age))

# ---- her hitting you ----

func strike(amount,from,heavy,push):
 var got=g.combat.take(amount,from,heavy,.45)
 if got=="hit": g.combat.shove=push
 elif got=="blocked": g.combat.shove=push*.55
 return got
# A tip has come down. Within its spread, or under the last of the limb behind it
func landed(at,slammed,side):
 if not slammed or not is_instance_valid(body): return
 at=w.to_local(at)
 sound("slam",at)
 shake(at,.036)
 if ground.dust:
  ground.spray(ground.ground,at,1.5)
  ground.epicentre=at
  ground.wave_time=0.
 var you=Vector2(g.pos.x,g.pos.z)
 var near=you.distance_to(Vector2(at.x,at.z))<SLAM_WIDE and absf(g.pos.y-at.y)<2.4
 if not near:
  var line=body.limb(side).line()
  for i in range(5,8):
   var a=w.to_local(body.to_global(line[i]))
   var b=w.to_local(body.to_global(line[i+1]))
   var c=Geometry3D.get_closest_points_between_segments(a,b,g.pos+Vector3.UP*.3,g.pos+Vector3.UP*1.6)
   if c[0].distance_to(c[1])<.95: near=true
 if near: strike(SLAM,at,true,flat(g.pos-at)*9.)
# A sweep goes by in a third of a second, so what it crossed since the last look counts too
func blows():
 for n in 2:
  var l=body.limbs[n]
  if not l.busy() or l.heavy or caught[n] or l.strike>50. or l.strike<.1: continue
  if l.clock<body.SWEEP[0]-.06 or l.clock>body.SWEEP[1]: continue
  var now=l.line()
  var was=lines[n]
  var low=g.pos+Vector3.UP*.3
  var high=g.pos+Vector3.UP*1.6
  for k in 5:
   var hit=false
   for i in range(3,8):
    var a=w.to_local(body.to_global(was[i].lerp(now[i],(k+1.)/5.)))
    var b=w.to_local(body.to_global(was[i+1].lerp(now[i+1],(k+1.)/5.)))
    var c=Geometry3D.get_closest_points_between_segments(a,b,low,high)
    if c[0].distance_to(c[1])<.72: hit=true
   if not hit: continue
   caught[n]=true
   var s=1. if n==0 else -1.
   var across=flat(off().cross(Vector3.UP))*s
   var got=strike(SWEEP,g.pos+flat(-off()),false,across*-9.+flat(off())*3.)
   if got=="parried":
    body.bounce(int(s))
    sound("crack",g.pos)
    later.clear()
    body.hurt(.7)
    go("open",OPEN[stage()]+.4)
   break

# ---- you hitting her ----

func chambers():
 var got=[]
 for c in CHAMBERS: got.append([w.to_local(body.to_global(c[0]/body.SIZE)),c[1]])
 return got
func bared(): return body.lid>.45 and body.guard<.35
# What a line runs into: her heart if the plates are off it, a tip stuck in the ground, or only bark
func touch(a,b,fat):
 if not is_instance_valid(body) or state in ["dead","mend"]: return null
 if bared():
  for c in chambers():
   var p=Geometry3D.get_closest_point_to_segment(c[0],a,b)
   if p.distance_to(c[0])<c[1]+fat: return {"what":"heart","at":p}
 for s in [1,-1]:
  var l=body.limb(s)
  if not (l.busy() and l.heavy and l.struck and l.clock<body.SLAM+1.2): continue
  var line=l.line()
  for i in range(5,8):
   var c=Geometry3D.get_closest_points_between_segments(w.to_local(body.to_global(line[i])),w.to_local(body.to_global(line[i+1])),a,b)
   if c[0].distance_to(c[1])<.38+fat: return {"what":"limb","at":c[1],"side":s}
 return null
func in_reach(reach):
 if not is_instance_valid(body) or dist()>RADIUS+6.: return null
 var eye=g.pos+Vector3.UP*1.62
 var way=-g.cam.global_basis.z
 var got=touch(eye,eye+way*reach,.24)
 if got: return got
 var hit=g.creatures.ray(eye,eye+way*reach,1)
 if hit.is_empty() or not mine(hit.collider): return null
 return {"what":"bark","at":w.to_local(hit.position)}
func mine(thing): return is_instance_valid(den) and thing is Node and den.is_ancestor_of(thing)
func on_path(a,b):
 if not is_instance_valid(body) or dist()>90.: return null
 if Geometry3D.get_closest_point_to_segment(base+Vector3.UP*5.,a,b).distance_to(base+Vector3.UP*5.)>14.: return null
 return touch(a,b,.10)
# Where you are when it lands is what counts, not where you were when you let go
func hurt(amount,by,hit):
 if state=="dead": return
 var at=hit.at
 if state=="spent":
  if hit.what=="heart" and body.spent>.6: finish(by,at)
  return
 if state=="sated" or won:
  flinch=2.5
  return tink(at)
 if not reaches(g.pos):
  if state=="asleep": flinch=2.5
  return tink(at)
 if state=="asleep":
  tink(at)
  return wake()
 if hit.what=="bark" or state not in ["open","hang","attack","exhale"]: return tink(at)
 g.combat.mark=1.
 g.combat.mark_big=false
 if by=="spear": g.combat.freeze=.07
 if hit.what=="limb":
  # Stuck fast, and she feels it: enough of that and she opens
  g.creatures.sound("thud")
  g.combat.burst(at,"c98a4a",9)
  hacks+=1
  wound(amount*.5)
  if hacks>=3 and state=="attack":
   hacks=0
   later.clear()
   body.hurt(1.)
   go("open",OPEN[stage()])
  return
 g.creatures.sound("stab" if by=="spear" else "thud")
 g.combat.burst(at,"ffb648",12,4.2)
 body.hurt(clampf(amount/24.,.45,1.2))
 wound(amount)
func wound(amount):
 var floor_=HEALTH*[FIRST,MAD,0.][stage()]
 hp=maxf(floor_,hp-amount)
 if hp<=floor_+.001: lose_cap()
func tink(at):
 sound("tink",at)
 g.combat.burst(at,"8a7258",5,2.4)

# ---- what you do about her ----

func finish(by,at):
 killed=true
 go("dead")
 g.combat.mark=1.
 g.combat.mark_big=true
 if by=="spear": g.combat.freeze=.09
 g.creatures.sound("stab" if by=="spear" else "thud")
 g.combat.burst(at,"ffb648",20,5.)
 body.hurt(1.2)
 sound("last")
 g.rescue.cook.mother_defeated()
 g.say("That was the last of her. She had been standing here since before there was anyone to be afraid of her.",8.)
 g.save_game()
func let_her_sleep(said=true):
 spared=true
 gift.spared()
 g.rescue.cook.mother_defeated()
 go("sated")
 sound("sigh")
 if said: g.say("She will light them again, in her own time. The heart is already growing over. Come back in three days and there will be more of it.",8.)
 g.save_game()
func by_heart(near):
 var c=chambers()[0][0]
 var to=c-g.pos
 to.y=0.
 return to.length()<near and g.aim.dot(to.normalized())>.45
func prompt():
 if not is_instance_valid(body) or g.building or dist()>9.: return ""
 if state=="asleep" and by_heart(3.1): return "E    Reach for the heart"
 if state=="spent" and body.spent>.9 and by_heart(5.): return "E    Let her sleep    /    Or finish her with the spear"
 return gift.prompt()
func interact():
 if prompt()=="": return false
 match state:
  "asleep": wake()
  "spent": let_her_sleep()
  # Her body is held, not tapped: see gift.work
  "sated": gift.take()
 return true

# ---- saving ----

func serialize():
 var d={"won":won,"spared":spared,"killed":killed,"met":met}
 gift.serialize(d)
 return d
func yes(d,id): return d.get(id) is bool and d[id]
func deserialize(d):
 won=false
 spared=false
 killed=false
 met=false
 if d is Dictionary:
  won=yes(d,"won")
  spared=won and yes(d,"spared")
  killed=won and yes(d,"killed") and not spared
  met=yes(d,"met")
 gift.deserialize(d if d is Dictionary else {})
 g.inventory.describe()
 calm()
