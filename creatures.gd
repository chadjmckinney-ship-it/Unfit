extends Node3D
# Fleetlings by day, Grimmaws by night, and the one that stays. g is landing.gd.
# Every creature spends wind to flee or lunge. At zero it is helpless for WINDED seconds.

const WINDED=6.
const HEATER_RING=8.
const EDGE=34.
const HERD=3
const BOLT=100./6.
const LUNGE=20.
const FEEDS=3
const DUSK=226.
const DAWN=342.

class Creature extends CharacterBody3D:
 var kind=""
 var hp=30.
 var max_hp=30.
 var wind=100.
 var state="idle"
 var t=0.
 var dir=Vector3.FORWARD
 var goal=Vector3.FORWARD
 var side=1.
 var struck=false
 var known=false
 var fed=false
 var pet=false
 var foe=null
 var rig
 var legs=[]
 var eyes=[]
 var head
 var stride=0.
 var pace=0.
 var knock=0.

var g
var all=[]
var companion=null
var feeds=0
var last_fed=-1
var killed_day=-1
var pet_name=""
var naming=""
var howled=false
var met=false
var herd_day=-1
var night_day=-1
var growl_wait=0.
var pat_wait=0.
var rng=RandomNumberGenerator.new()
var voice=AudioStreamPlayer.new()
var sounds={}

func setup(game):
 g=game
 rng.seed=77123
 add_child(voice)
 # Low, sliding tones made here so the game needs no sound files
 sounds.howl=tone(2.4,func(u): return 150.+190.*sin(PI*min(1.,u*1.25)),.5,.05)
 sounds.growl=tone(1.,func(u): return 62.+20.*u,.6,.45)
 sounds.thud=tone(.16,func(u): return 130.-90.*u,.7,.3)
 sounds.yelp=tone(.3,func(u): return 620.-260.*u,.35,.04)

func tone(secs,pitch,loud,rough):
 var rate=16000
 var n=int(secs*rate)
 var data=PackedByteArray()
 data.resize(n*2)
 var phase=0.
 var r=RandomNumberGenerator.new()
 r.seed=5
 for i in n:
  var u=float(i)/n
  phase+=TAU*pitch.call(u)/rate
  var v=sin(phase)*.6+sin(phase*2.01)*.25+sin(phase*3.02)*.15
  v=v*(1.-rough)+v*r.randf_range(-1.,1.)*rough
  data.encode_s16(i*2,int(clampf(v*loud*sin(PI*pow(u,.6)),-1.,1.)*30000))
 var a=AudioStreamWAV.new()
 a.format=AudioStreamWAV.FORMAT_16_BITS
 a.mix_rate=rate
 a.data=data
 return a
func sound(id,at=null):
 var near=1.
 if at!=null: near=clampf(1.-at.distance_to(g.pos)/38.,.05,1.)
 voice.stream=sounds[id]
 voice.volume_db=linear_to_db(near*.7)
 voice.play()

# ---- bodies ----

func spawn(kind,p):
 var c=Creature.new()
 c.kind=kind
 c.collision_layer=8
 c.collision_mask=3
 var cs=CollisionShape3D.new()
 var cap=CapsuleShape3D.new()
 # The capsule floats above the feet, so a foundation lip never stops a creature
 cap.radius=.32 if kind=="fleetling" else .42
 cap.height=1.0
 cs.shape=cap
 cs.position.y=1.0
 c.add_child(cs)
 c.rig=Node3D.new()
 c.add_child(c.rig)
 if kind=="fleetling": draw_fleetling(c)
 else:
  c.max_hp=90.
  c.hp=90.
  draw_grimmaw(c)
 add_child(c)
 c.position=Vector3(p.x,floor_at(p),p.z)
 c.side=1. if rng.randf()<.5 else -1.
 all.append(c)
 return c

func leg(c,at,length,thick,tone_a,tone_b):
 var hip=Node3D.new()
 c.rig.add_child(hip)
 hip.position=at
 g.world.rod(hip,Vector3.ZERO,Vector3(0,-length*.52,.06),thick,tone_a)
 g.world.rod(hip,Vector3(0,-length*.5,.06),Vector3(0,-length,-.02),thick*.72,tone_b)
 g.world.box(hip,Vector3(0,-length+.04,-.05),Vector3(thick*2.3,.08,thick*3.),tone_b)
 c.legs.append(hip)

func draw_fleetling(c):
 var w=g.world
 w.orb(c.rig,Vector3(0,1.05,0),Vector3(.5,.52,1.02),"d9b48a")
 w.orb(c.rig,Vector3(0,1.2,.08),Vector3(.36,.4,.8),"b5655a")
 for x in [-.15,.15]:
  leg(c,Vector3(x,.98,-.32),.98,.045,"c99a78","5b4350")
  leg(c,Vector3(x,.98,.34),.98,.05,"c99a78","5b4350")
 w.rod(c.rig,Vector3(0,1.15,-.38),Vector3(0,1.68,-.66),.075,"d9b48a")
 c.head=w.group(c.rig,Vector3(0,1.72,-.72))
 w.orb(c.head,Vector3.ZERO,Vector3(.2,.22,.36),"d9b48a")
 w.orb(c.head,Vector3(0,-.02,-.17),Vector3(.12,.12,.16),"5b4350")
 for s in [-1,1]:
  c.eyes.append(w.orb(c.head,Vector3(s*.1,.03,-.05),Vector3.ONE*.06,"70eaff",1.2))
  w.taper(c.head,Vector3(s*.12,.22,.08),.0,.05,.4,"b5655a",0.,5).rotation.z=-s*.5
 for i in 4: w.taper(c.rig,Vector3(0,1.42,-.24+i*.17),.0,.05,.2,"ff9969",.4,4)
 w.rod(c.rig,Vector3(0,1.15,.46),Vector3(0,1.36,.72),.03,"b5655a")

func draw_grimmaw(c):
 var w=g.world
 w.orb(c.rig,Vector3(0,.92,-.3),Vector3(.86,.84,.95),"35304a")
 w.orb(c.rig,Vector3(0,.84,.36),Vector3(.64,.64,1.),"3f3956")
 for i in 5:
  var plate=w.box(c.rig,Vector3(0,1.31-i*.045,-.58+i*.29),Vector3(.62-i*.06,.1,.33),"5d6478" if i%2 else "4b5266")
  plate.rotation.x=-.18
 for x in [-.29,.29]:
  leg(c,Vector3(x,.78,-.44),.78,.12,"3f3956","2a2639")
  leg(c,Vector3(x*.85,.74,.62),.74,.11,"3f3956","2a2639")
 w.rod(c.rig,Vector3(0,1.08,-.6),Vector3(0,1.2,-.92),.24,"3f3956")
 c.head=w.group(c.rig,Vector3(0,1.22,-1.02))
 w.box(c.head,Vector3(0,.04,0),Vector3(.5,.36,.42),"3f3956")
 w.box(c.head,Vector3(0,-.02,-.31),Vector3(.38,.22,.32),"4a4463")
 w.box(c.head,Vector3(0,-.17,-.24),Vector3(.42,.11,.44),"2a2639")
 w.box(c.head,Vector3(0,.23,.02),Vector3(.4,.07,.34),"5d6478")
 w.orb(c.head,Vector3(0,.05,-.47),Vector3(.15,.11,.09),"17131f")
 for s in [-1,1]:
  c.eyes.append(w.orb(c.head,Vector3(s*.16,.1,-.2),Vector3.ONE*.075,"ffb84d",2.2))
  w.taper(c.head,Vector3(s*.15,-.09,-.42),.0,.028,.14,"ece3cb",0.,4).rotation.x=PI
  var ear=w.box(c.head,Vector3(s*.29,.1,.06),Vector3(.06,.25,.18),"2a2639")
  ear.rotation.z=s*.35
 var tail=w.group(c.rig,Vector3(0,.98,.8))
 w.rod(tail,Vector3.ZERO,Vector3(0,.2,.3),.05,"3f3956")
 c.set_meta("tail",tail)

# A pale stripe marks the one you've been feeding
func mark(c):
 c.known=true
 g.world.box(c.head,Vector3(0,.275,0),Vector3(.09,.03,.42),"ffd489",.7)

# ---- movement ----

func ray(a,b,mask=3):
 return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))
func floor_at(p):
 var top=(p.y if p.y>-50. else 0.)+1.1
 var land=g.world.height(p.x,p.z)
 top=max(top,land+.6)
 var hit=ray(Vector3(p.x,top,p.z),Vector3(p.x,land-1.,p.z),2)
 return max(land,hit.position.y) if not hit.is_empty() else land
func flat(v):
 v.y=0.
 return v.normalized() if v.length()>.001 else Vector3.ZERO
func open_way(p,d,reach):
 var end=p+d*reach
 if Vector2(end.x,end.z).length()>EDGE: return false
 if not g.world.clear_at(p+d*min(reach,1.6),.5) or not g.world.clear_at(end,.5): return false
 return ray(p+Vector3.UP*1.,end+Vector3.UP*1.,2).is_empty()
func steer(c,want,reach=2.6):
 for a in [0.,.45,-.45,.9,-.9,1.4,-1.4,2.,-2.]:
  var d=want.rotated(Vector3.UP,a*c.side)
  if open_way(c.position,d,reach): return d
 return want
func turn(c,d,dt,rate=8.):
 if d==Vector3.ZERO: return
 c.dir=flat(c.dir.lerp(d,min(1.,dt*rate)))
 if c.dir==Vector3.ZERO: c.dir=d
 c.rotation.y=atan2(-c.dir.x,-c.dir.z)
func go(c,d,speed,dt):
 if d==Vector3.ZERO: return
 var hit=c.move_and_collide(d*speed*dt)
 if hit:
  var rest=hit.get_remainder().slide(hit.get_normal())
  rest.y=0.
  c.move_and_collide(rest)
 var out=Vector2(c.position.x,c.position.z)
 if out.length()>EDGE+1.:
  out=out.normalized()*(EDGE+1.)
  c.position.x=out.x
  c.position.z=out.y
 c.pace=speed
 c.stride+=speed*dt*(3.4 if c.kind=="fleetling" else 3.8)
func settle(c,dt):
 var y=floor_at(c.position)
 c.position.y=y if y>c.position.y else move_toward(c.position.y,y,dt*9.)

func heater_near(p,r): return g.builder.nearest_piece(p,"heater",r)

# ---- each frame ----

func tick(dt):
 var day_num=int(g.elapsed/360.)
 var clock=fmod(g.elapsed,360.)
 var night=clock>=DUSK and clock<DAWN
 if not night and clock<DUSK-26. and herd_day!=day_num:
  herd_day=day_num
  clear_wild()
  spawn_herd()
 if night:
  if day_num==0 and not howled and clock>DUSK+22.:
   howled=true
   sound("howl")
   g.say("That was a Grimmaw. The survey lost two teams to them. It would like you to know it can smell the stew.",9.)
  if day_num>=1 and night_day!=day_num and clock>DUSK+6.:
   night_day=day_num
   if killed_day!=day_num: spawn_night(day_num)
 for c in all:
  c.pace=0.
  if c.pet: run_pet(c,dt)
  elif c.kind=="fleetling": run_fleetling(c,dt,night)
  else: run_grimmaw(c,dt,night)
  settle(c,dt)
  animate(c,dt)
 for c in all:
  if c.state=="gone": c.queue_free()
 all=all.filter(func(c): return c.state!="gone")
 growl_wait-=dt
 pat_wait-=dt
 if companion and companion.state!="winded" and growl_wait<=0.:
  for c in all:
   if hunting(c) and c.position.distance_to(g.pos)<26.:
    growl_wait=25.
    sound("growl",companion.position)
    g.say(pet_name+" is growling at something out there.",3.5,"SUIT   /   MOTION")
    break

func hunting(c): return c.kind=="grimmaw" and not c.pet and c.state not in ["dead","leave","gone","eat"]

func spot(near,far):
 for i in 300:
  var p=Vector3(rng.randf_range(near,far),0,0).rotated(Vector3.UP,rng.randf()*TAU)+g.pos
  if Vector2(p.x,p.z).length()>EDGE-3. or not g.world.clear_at(p,1.2): continue
  if heater_near(g.world.ground(p.x,p.z),HEATER_RING+3.): continue
  if g.builder.pieces.any(func(b): return Vector2(b.pos.x-p.x,b.pos.z-p.z).length()<3.5): continue
  return g.world.ground(p.x,p.z)
 return null
func spawn_herd():
 var center=spot(17.,34.)
 if center==null: return
 for i in HERD:
  var p=center+Vector3(1.8,0,0).rotated(Vector3.UP,i*TAU/HERD)
  if g.world.clear_at(p,.6): spawn("fleetling",g.world.ground(p.x,p.z))
func spawn_night(day_num):
 var count=1 if day_num<4 else 2
 for i in count:
  var p=spot(20.,31.)
  if p==null: continue
  var c=spawn("grimmaw",p)
  c.state="stalk"
  if i==0 and feeds>0 and not companion: mark(c)
 if not met:
  met=true
  sound("howl")
  g.say("Large heat signature, circling. Survey guidance on Grimmaws is four words long. Do not approach. Do not feed.",8.)
func clear_wild():
 for c in all:
  if not c.pet: c.queue_free()
 all=all.filter(func(c): return c.pet)

func wear(c,amount):
 c.wind-=amount
 if c.wind<=.01:
  c.wind=0.
  c.state="winded"
  c.t=WINDED
  if not c.pet: g.say(("Fleetling" if c.kind=="fleetling" else "Grimmaw")+" is winded. "+("Now." if c.kind=="fleetling" else ("Strike, or offer it a haunch." if g.food.pantry.haunch>0 else "Now.")),2.5,"SUIT   /   MOTION")
  return true
 return false

func run_fleetling(c,dt,night):
 c.t-=dt
 var d=c.position.distance_to(g.pos)
 match c.state:
  "idle":
   if night and d>14.: c.state="gone"
   elif d<9.: start_bolt(c)
   else:
    if d>20.: c.wind=min(100.,c.wind+dt*3.)
    if c.t<=0.:
     c.t=rng.randf_range(2.,5.)
     c.goal=Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU) if rng.randf()<.55 else Vector3.ZERO
    if c.goal!=Vector3.ZERO:
     var way=steer(c,c.goal)
     turn(c,way,dt,3.)
     go(c,way,1.1,dt)
  "bolt":
   var way=steer(c,c.goal,3.4)
   turn(c,way,dt,10.)
   go(c,way,9.,dt)
   if c.t<=0.:
    if not wear(c,BOLT):
     c.state="idle"
     c.t=1.
     c.goal=Vector3.ZERO
  "winded":
   if c.t<=0.:
    c.wind=BOLT*2.
    c.state="idle"
  "dead": fade(c)
func start_bolt(c):
 c.state="bolt"
 c.t=2.
 var away=flat(c.position-g.pos)
 var best=-99.
 for i in 16:
  var d=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/16.)
  var end=c.position+d*14.
  var score=d.dot(away)*2.-max(0.,Vector2(end.x,end.z).length()-EDGE+2.)*.3
  if not open_way(c.position,d,3.): score-=2.
  if score>best:
   best=score
   c.goal=d

func prey(c):
 if companion and companion.state!="winded" and companion.position.distance_to(c.position)<5.: return companion
 return null
func run_grimmaw(c,dt,night):
 c.t-=dt
 c.foe=prey(c)
 var at=c.foe.position if c.foe else g.pos
 var to=at-c.position
 to.y=0.
 var d=to.length()
 if c.state=="dead": return fade(c)
 if not night and c.state not in ["leave","eat"]:
  c.state="leave"
  c.t=9.
 # Light and heat keep wild ones back, even mid-hunt
 var fire=heater_near(c.position,HEATER_RING+.6)
 if fire and c.state not in ["winded","eat"]:
  if c.state in ["crouch","lunge"]: c.state="stalk"
  var out=flat(c.position-fire.pos)
  if out==Vector3.ZERO: out=Vector3.BACK
  turn(c,out,dt)
  go(c,out,6.5,dt)
  return
 match c.state:
  "stalk":
   if d>20.: c.wind=min(100.,c.wind+dt*5.)
   if d>7.:
    var way=steer(c,flat(to))
    if heater_near(c.position+way*2.,HEATER_RING+1.): way=steer(c,flat(to).rotated(Vector3.UP,1.5*c.side))
    turn(c,way,dt)
    go(c,way,6.5 if d>12. else 4.5,dt)
   else:
    c.state="circle"
    c.t=rng.randf_range(1.1,2.2)
  "circle":
   var round_way=flat(to).rotated(Vector3.UP,1.35*c.side)
   if not open_way(c.position,round_way,2.): c.side*=-1.
   else: go(c,round_way,3.4,dt)
   turn(c,flat(to),dt)
   if d>10.: c.state="stalk"
   elif c.t<=0.:
    if can_reach(c,at): 
     c.state="crouch"
     c.t=1.
     sound("growl",c.position)
    else: c.t=1.
  "crouch":
   turn(c,flat(to),dt)
   if c.t<=0.:
    c.state="lunge"
    c.t=.55
    c.struck=false
    c.goal=flat(to)
  "lunge":
   go(c,c.goal,14.,dt)
   if not c.struck and d<1.55 and abs(at.y-c.position.y)<1.3 and can_reach(c,at):
    c.struck=true
    c.t=min(c.t,.08)
    if c.foe:
     wear(c.foe,LUNGE)
     sound("thud",c.position)
    else:
     var day_was=int(g.elapsed/360.)
     sound("thud",c.position)
     g.combat.take(20.,c.position)
     if int(g.elapsed/360.)!=day_was: return # the player went down and the night was cleared
   if c.t<=0.:
    if not wear(c,LUNGE):
     c.state="recover"
     c.t=1.4
  "recover":
   turn(c,flat(to),dt,3.)
   if d<3.2: go(c,steer(c,-flat(to)),3.,dt)
   if c.t<=0.: c.state="stalk"
  "winded":
   if c.t<=0.:
    c.wind=60.
    c.state="stalk"
  "eat":
   if c.t<=0.:
    c.state="leave"
    c.t=12.
  "leave":
   var way=steer(c,-flat(g.pos-c.position))
   turn(c,way,dt)
   go(c,way,6.5,dt)
   if c.t<=0. or (d>24. and c.t<9.): c.state="gone"
func can_reach(c,at):
 return ray(c.position+Vector3.UP*.9,at+Vector3.UP*.9,2).is_empty()
func fade(c):
 c.rig.rotation.z=move_toward(c.rig.rotation.z,1.45,.09)
 if c.t<1.: c.rig.position.y-=.012
 if c.t<=0.: c.state="gone"

# ---- the one that stays ----

func run_pet(c,dt):
 c.t-=dt
 var d=c.position.distance_to(g.pos)
 if c.state=="winded":
  if c.t<=0.:
   c.wind=100.
   c.state="follow"
  return
 c.wind=min(100.,c.wind+dt*4.)
 if d>30.:
  # Left behind by a rest, a fall or a wall: it catches up out of sight
  var p=g.pos-g.aim*3.
  c.position=g.world.ground(p.x,p.z)
  return
 var enemy=null
 for o in all:
  if hunting(o) and o.position.distance_to(g.pos)<13. and (enemy==null or o.position.distance_to(c.position)<enemy.position.distance_to(c.position)): enemy=o
 if enemy:
  c.state="guard"
  var to=flat(enemy.position-c.position)
  if c.position.distance_to(enemy.position)>1.9: 
   var way=steer(c,to)
   turn(c,way,dt)
   go(c,way,8.,dt)
  else:
   turn(c,to,dt)
   if c.t<=0.:
    c.t=1.5
    sound("thud",c.position)
    hurt(enemy,10.)
  return
 var bed=heater_near(g.pos,HEATER_RING)
 var place=g.pos
 var keep=2.8
 # With a wall in the way it heads for you, which brings it in through the door
 var settled=bed and can_reach(c,g.pos) and abs(c.position.y-g.pos.y)<.2
 if settled:
  place=bed.pos
  keep=1.25
 elif bed: keep=.8
 var to_place=place-c.position
 to_place.y=0.
 c.state="sleep" if settled and to_place.length()<=keep+.4 else "follow"
 if c.state!="sleep" and to_place.length()>keep:
  var way=steer(c,flat(to_place),min(1.4,to_place.length()*.6))
  turn(c,way,dt)
  go(c,way,min(8.,2.+to_place.length()),dt)

func bond(c):
 companion=c
 c.pet=true
 c.state="follow"
 c.wind=100.
 c.hp=c.max_hp
 for e in c.eyes: e.material_override=g.world.paint("70eaff",1.8)
 naming=""
 g.open_screen("name")

func name_key(event):
 if not event is InputEventKey or not event.pressed: return
 if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
  if event.echo: return
  finish_name()
 elif event.keycode==KEY_BACKSPACE: naming=naming.left(-1)
 elif event.unicode>=32 and event.unicode!=127 and naming.length()<14: naming+=char(event.unicode)
func finish_name():
 pet_name=naming.strip_edges()
 if pet_name=="": pet_name="Grimmaw"
 g.resume_play()
 g.say("You have brought the apex predator indoors. You are asking it who’s a good girl. Its tail is destroying the furniture. Welcome aboard, "+pet_name+".",10.)
 g.save_game()

# ---- what the player can do to them ----

func aimed(reach):
 var best=null
 var score=.78
 var look=-g.cam.global_basis.z
 for c in all:
  if c.state in ["dead","gone"]: continue
  var to=c.position+Vector3.UP*(.75 if c.kind=="grimmaw" else 1.)-g.cam.global_position
  if to.length()>reach+.5: continue
  var s=look.dot(to.normalized())
  # Up close, facing it is enough; nobody should have to stare at its feet
  if to.length()<2.6 and look.y>-.95: s=max(s,g.aim.dot(flat(to)) if flat(to)!=Vector3.ZERO else 1.)
  if s>score and can_reach(c,g.pos):
   score=s
   best=c
 return best
func in_reach(reach):
 var c=aimed(reach)
 return null if c and c.pet else c
func on_path(a,b):
 for c in all:
  if c.pet or c.state in ["dead","gone"]: continue
  var mid=c.position+Vector3.UP*(.8 if c.kind=="grimmaw" else 1.1)
  if Geometry3D.get_closest_point_to_segment(mid,a,b).distance_to(mid)<.72: return c
 return null

func hurt(c,amount):
 if c.pet or c.state in ["dead","gone"]: return
 if c.state=="winded": amount*=2.
 c.hp-=amount
 c.knock=1.
 sound("thud",c.position)
 if c.hp<=0.: return kill(c)
 if c.kind=="fleetling" and c.state=="idle": start_bolt(c)
 elif c.kind=="grimmaw" and c.state=="eat": c.state="stalk"
func kill(c):
 c.state="dead"
 c.t=4.
 sound("yelp",c.position)
 var hide=1 if c.kind=="fleetling" else 2
 g.food.pantry.haunch+=2
 g.food.pantry.hide+=hide
 if c.kind=="grimmaw" and not companion:
  if c.known:
   feeds=0
   g.say("That was the one with the stripe. It had started to recognize you.",7.)
   killed_day=int(g.elapsed/360.)
   g.save_game()
   return
 if c.kind=="grimmaw": killed_day=int(g.elapsed/360.)
 g.say("Haunch +2    /    Hide +%d"%hide,3.,"SUIT   /   PACK")
 g.save_game()

func can_feed(c):
 return c.kind=="grimmaw" and not c.pet and not companion and c.state=="winded" and last_fed!=int(g.elapsed/360.)
func prompt(c):
 if c.pet: return "E    Pat "+pet_name
 if can_feed(c): return "E    Offer a haunch    /    %d in pack"%g.food.pantry.haunch if g.food.pantry.haunch>0 else "No haunch to offer. Fleetlings carry it."
 return ""
func interact(c):
 if c.pet:
  if pat_wait<=0.:
   pat_wait=2.
   c.set_meta("happy",3.)
   var lines=[pet_name+" leans on you with its full weight.",pet_name+" has decided your arm is a chew toy. Gently.",pet_name+" rolls over. The ground shakes.",pet_name+" sneezes. It is not a small sneeze."]
   g.say(lines[rng.randi()%lines.size()],4.,"SUIT   /   MOTION")
  return true
 if not can_feed(c) or g.food.pantry.haunch<1: return false
 g.food.pantry.haunch-=1
 last_fed=int(g.elapsed/360.)
 feeds+=1
 if not c.known: mark(c)
 if feeds>=FEEDS: bond(c)
 else:
  c.state="eat"
  c.t=3.5
  g.say(["It took the food and did not take your arm. This is not in the survey.","It waited for you tonight. I’m amending the file. I don’t have a field for this."][feeds-1],8.)
  g.save_game()
 return true

func animate(c,dt):
 c.knock=max(0.,c.knock-dt*4.)
 if c.state=="dead": return
 var swing=sin(c.stride)*clampf(c.pace/5.,0.,1.)*(.75 if c.kind=="fleetling" else .6)
 for i in c.legs.size(): c.legs[i].rotation.x=swing*(1. if i in [0,3] else -1.)
 var low=0.
 var nose=0.
 if c.state=="winded":
  low=-.24
  nose=-.35+sin(g.world.world_time*9.)*.08
 elif c.state=="crouch":
  low=-.22
  nose=.12
 elif c.state=="sleep": low=-.42
 elif c.state=="eat": nose=-.6+sin(g.world.world_time*11.)*.12
 elif c.state=="idle" and c.kind=="fleetling" and c.goal==Vector3.ZERO: nose=-.9
 c.rig.position.y=lerpf(c.rig.position.y,low,min(1.,dt*8.))
 c.rig.position.x=sin(c.knock*22.)*.06*c.knock
 c.rig.rotation.x=lerpf(c.rig.rotation.x,.16 if c.state=="lunge" else (-.1 if c.state=="crouch" else 0.),min(1.,dt*10.))
 c.head.rotation.x=lerpf(c.head.rotation.x,nose,min(1.,dt*7.))
 var bright=1.9 if c.state=="crouch" else (.35 if c.state in ["winded","sleep"] else 1.)
 for e in c.eyes: e.scale=Vector3.ONE*(.075 if c.kind=="grimmaw" else .06)*bright
 if c.state in ["winded","sleep","crouch"]:
  for i in c.legs.size(): c.legs[i].rotation.x=(-.55 if i in [0,2] else .55)*(1.4 if c.state=="sleep" else 1.)
 if c.has_meta("tail"):
  var happy=max(0.,c.get_meta("happy",0.)-dt)
  c.set_meta("happy",happy)
  c.get_meta("tail").rotation.y=sin(g.world.world_time*(17. if happy>0. else 5.))*((.9 if happy>0. else .35) if c.pet else .08)

# ---- saving ----

func serialize():
 return {"feeds":feeds,"last_fed":last_fed,"killed_day":killed_day,"name":pet_name,"bonded":companion!=null,"howled":howled,"met":met}
func deserialize(d):
 for c in all: c.queue_free()
 all=[]
 companion=null
 herd_day=-1
 night_day=-1
 feeds=0
 last_fed=-1
 killed_day=-1
 pet_name=""
 howled=false
 met=false
 if not d is Dictionary: return
 feeds=int(d.get("feeds",0))
 last_fed=int(d.get("last_fed",-1))
 killed_day=int(d.get("killed_day",-1))
 pet_name=str(d.get("name",""))
 howled=bool(d.get("howled",false))
 met=bool(d.get("met",false))
 if d.get("bonded",false):
  if pet_name=="": pet_name="Grimmaw"
  var p=g.pos-g.aim*2.5
  var c=spawn("grimmaw",g.world.ground(p.x,p.z))
  mark(c)
  c.pet=true
  c.state="follow"
  companion=c
  for e in c.eyes: e.material_override=g.world.paint("70eaff",1.8)
