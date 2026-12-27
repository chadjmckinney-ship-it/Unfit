extends Node3D
# The Basin's Keeper. It circles the rim with the ship's long-range relay stuck in its back.
# It can't be caught, only outlasted: every bolt, charge and stomp spends wind, and it gets wind
# back only if you let it out of your sight. g is landing.gd. Positions are map coordinates.

const HIP=4.3
const PACE=3.2
const BOLT_SPEED=9.4
const BOLT_TIME=6.
const BOLT_COST=10.
const NOTICE=26.
# Below this it stops running and turns around
const CORNERED=65.
const LOSES_YOU=70.
const LEASH=24.
const CHARGE_UP=1.3
const CHARGE_TIME=1.5
const CHARGE_SPEED=15.
const LOCK=.35
const STOMP_UP=1.1
const STOMP_REACH=6.5
const DOWN_TIME=18.
const RELAY_TIME=5.
const HEALTH=180.
const SHY=35.

var g
var w
var state="walk"
var t=0.
var wind=100.
var hp=HEALTH
var relay=false
var spared=false
var killed=false
var met=false
var turned=false
var cut=0.
var cuts=0
var work_left=0.
var working=false
var lost=0.
var struck_player=false
var p=Vector3.ZERO
var face=Vector3.FORWARD
var aim_dir=Vector3.FORWARD
var s=0.
var way=1.
var speed=0.
var last_foot=0
var length=0.
var marks=PackedFloat32Array()
var rig
var body
var eyes=[]
var prop
var lamp
var bones
var voices=[]
var voice_i=0
var sounds={}
var pose_down=0.
var pose_dead=0.
var knock=0.

const STOMP_DAMAGE=22.
const LAST_STAND=25.
const KICK_REACH=5.3
const KICK_DAMAGE=18.
const ROAR_TIME=1.65
var furious=false
var follow_up=false
var double_stomp=false
var stomp_count=0
var charge_count=0
var windup=1.
var arc=0.
var run_speed=0.
var charge_length=0.
var travelled=0.
var contact=false
var tremor=0.
var tremor_age=0.
var tilt=1.
var fx=preload("res://strider_impacts.gd").new()

func reset_fight():
 tremor=0.
 furious=false
 follow_up=false
 double_stomp=false
 stomp_count=0
 charge_count=0
 arc=0.
 fx.clear(self)

func roar():
 furious=true
 state="roar"
 t=ROAR_TIME
 follow_up=false
 double_stomp=false
 sound("bellow",230.)
 shake(dist(),.026)
 g.say("His cardiovascular system is approaching failure. Unfortunately, he appears to have decided to take yours with him.",7.)

func attack_label():
 match state:
  "stomp_up": return "SECOND STOMP" if follow_up else ("DOUBLE STOMP" if double_stomp else "STOMP")
  "kick_up","kick": return "REAR KICK"
  "charge_up","charge": return "SWEEP" if arc!=0. else "CHARGE"
  "roar": return "LAST STAND"
  "down": return "DOWN"
  "square": return "CORNERED"
 return "RUNNING"


func setup(game):
 g=game
 w=g.world
 var route=w.strider_route
 marks.append(0.)
 for i in route.size():
  var a=route[i]
  var b=route[(i+1)%route.size()]
  length+=Vector2(b.x-a.x,b.z-a.z).length()
  marks.append(length)
 s=fposmod(float(w.layout.stream(55021)%1000)/1000.*length,length)
 draw()
 for i in 3:
  var v=AudioStreamPlayer3D.new()
  v.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
  add_child(v)
  voices.append(v)
 sounds.step=g.creatures.tone(.34,func(u): return 58.-26.*u,.95,.3)
 sounds.call=g.creatures.tone(2.6,func(u): return 74.+46.*sin(PI*u),.8,.12)
 sounds.wind_up=g.creatures.tone(1.2,func(u): return 44.+70.*u*u,.95,.35)
 sounds.groan=g.creatures.tone(2.2,func(u): return 96.-52.*u,.85,.25)
 fx.setup(self)
 sounds.slam=fx.impact_sound()
 sounds.bellow=g.creatures.tone(1.82,func(u):return 62.+45.*sin(PI*u)+4.*sin(u*47.),1.,.19)
 sounds.snort=g.creatures.tone(.53,func(u):return 107.-57.*u,.9,.51)
 sounds.kick=g.creatures.tone(.42,func(u):return 135.-99.*sqrt(u),.95,.39)
 settle_on_route()
 pose(0.)

func sound(id,reach=130.):
 var near=clampf(1.-dist()/reach,0.,1.)
 if near<=.02: return
 var v=voices[voice_i]
 voice_i=(voice_i+1)%voices.size()
 v.position=p+Vector3.UP*4.
 v.stream=sounds[id]
 v.volume_db=linear_to_db(near*.9)
 v.play()

# ---- the route ----

func on_route(at)->Vector3:
 at=fposmod(at,length)
 var i=clampi(marks.bsearch(at,false)-1,0,w.strider_route.size()-1)
 var a=w.strider_route[i]
 var b=w.strider_route[(i+1)%w.strider_route.size()]
 var q=a.lerp(b,clampf((at-marks[i])/maxf(.001,marks[i+1]-marks[i]),0.,1.))
 return w.ground(q.x,q.z)
func heading(at): return flat(on_route(at+3.)-on_route(at-3.))
func settle_on_route():
 p=on_route(s)
 face=heading(s)*way
func nearest_route():
 var best=INF
 var at=s
 for i in w.strider_route.size():
  var q=w.strider_route[i]
  var d=Vector2(q.x-p.x,q.z-p.z).length_squared()
  if d<best:
   best=d
   at=marks[i]
 return at
func flat(v):
 v.y=0.
 return v.normalized() if v.length()>.001 else Vector3.ZERO
func to_you():
 var d=g.pos-p
 d.y=0.
 return d
func dist(): return to_you().length()
func alive(): return not killed
func engaged(): return state not in ["walk","free","spook","dead"]
func scares(at,reach=SHY): return alive() and state!="down" and Vector2(at.x-p.x,at.z-p.z).length()<reach

func follow(pace,dt):
 # Off the route after a charge: head back to it first
 var target=on_route(s)
 var off=target-p
 off.y=0.
 if off.length()>3.:
  s=nearest_route() if off.length()>12. else s
  move(flat(on_route(s+way*4.)-p),pace,dt)
  return
 s=fposmod(s+way*pace*dt,length)
 var q=on_route(s)
 turn(flat(q-p) if flat(q-p)!=Vector3.ZERO else heading(s)*way,dt,3.)
 var step=q-p
 step.y=0.
 p+=step.limit_length((pace+3.)*dt)
 speed=pace
func move(dir,pace,dt):
 turn(dir,dt,3.5)
 p+=dir*pace*dt
 speed=pace
func turn(dir,dt,rate):
 if dir==Vector3.ZERO: return
 # Lerping between opposite headings has no middle, so nudge it round
 if face.dot(dir)<-.98: face=face.rotated(Vector3.UP,.1)
 face=flat(face.lerp(dir,min(1.,dt*rate)))

# ---- each frame ----

func tick(dt):
 working=false
 if tremor>0.:
  tremor_age+=dt
  if tremor_age>=.42: tremor=0.
 speed=0.
 knock=max(0.,knock-dt*4.)
 t-=dt
 var d=dist()
 if state!="dead" and state!="down": wind_back(dt,d)
 if wind<LAST_STAND and not furious and state in ["square","trot","bolt"] and d<49. and not hidden(): roar()
 match state:
  "walk","free":
   follow(PACE,dt)
   if state=="walk" and w.rescued and d<NOTICE and not hidden():
    if wind<LAST_STAND: roar()
    else: bolt()
  "spook":
   follow(BOLT_SPEED,dt)
   if t<=0.: state="free"
  "bolt":
   follow(BOLT_SPEED*(1. if t>1.5 else .7),dt)
   if t<=0.:
    state="trot"
    wear(BOLT_COST)
  "trot":
   if furious and not hidden() and d<=LOSES_YOU:
    # A sweep can end against the leash. Return to fighting distance first.
    var dir=flat(to_you())
    if off_route(p+dir*3.)>=LEASH:
     move(flat(on_route(nearest_route())-p),5.,dt)
    elif d>49.: move(dir,6.4,dt)
    else:
     state="square"
     t=.35
   elif not furious:
    follow(2.6,dt)
    if not hidden() and d<NOTICE-2.:
     if wind>CORNERED: bolt()
     else: stand()
  "square": square(dt,d)
  "roar":
   turn(flat(to_you()),dt,2.5)
   if t<=0.:
    state="square"
    t=0.
  "kick_up":
   if t<=0.: kick()
  "kick":
   if t<=0.:
    state="square"
    t=.52 if furious else 1.1
  "stomp_up":
   turn(flat(to_you()),dt,2.)
   if t<=0.: stomp(d)
  "charge_up":
   if t>LOCK:
    line_up(flat(to_you()),d)
    turn(aim_dir,dt,4.)
   else: turn(aim_dir,dt,9.)
   if t<=0.:
    state="charge"
    t=charge_length/run_speed
    travelled=0.
    contact=false
    struck_player=false
  "charge": charge(dt)
  "down":
   if t<=0. or (relay and d>25.): get_up()
 p.y=lerpf(p.y,w.height(p.x,p.z),min(1.,dt*8.)) if dt>0. else w.height(p.x,p.z)
 pose(dt)
 fx.advance(self,dt)
 footsteps(d)
 bump(dt)

# You can't walk through it. Its legs, body and neck push you out sideways, so you can still run
# between its legs and under its belly, and it is never something to stand on or shelter beneath.
var skin=preload("res://solid_animal.gd").new()
func bump(dt):
 if dt<=0.: return
 if dist()>9.5:
  skin.footing=null
  return
 skin.press(g,body.solid(false,cuts>0) if bones==null else bones.get_child(0).solid(true),p,face,speed,dt)

# Out of sight it recovers; far enough, or long enough, and it forgets you
func wind_back(dt,d):
 if state in ["bolt","charge","charge_up","stomp_up","kick_up","kick","roar"]: return
 if d>LOSES_YOU or hidden():
  lost+=dt
  if lost>10. or not engaged(): wind=min(100.,wind+dt*5.)
  if engaged() and (wind>=100. or d>220.):
   state="walk"
   reset_fight()
 else: lost=0.
# It won't come near a heater or a settlement, so you can't fight it from one
func hidden(): return g.creatures.safe_ground(g.pos)

func bolt():
 # Whichever way along the route gets it further from you
 if state!="spook":
  state="bolt"
  t=BOLT_TIME
 way=-1. if heading(s).dot(to_you())>0. else 1.
 sound("call",200.)
 if not met:
  met=true
  g.say("That is your long-range relay in its back. It outruns you. It does not outlast you. Stay on it, and cut across the valley when it runs.",9.)
func stand():
 state="square"
 t=1.6
 sound("wind_up")
 if not turned:
  turned=true
  g.say("It has stopped running. That was your plan, and now it is your problem. You can’t parry something that size. Dodge.",8.)
func square(dt,d):
 var dir=flat(to_you())
 if d>LOSES_YOU*.7 or hidden():
  s=nearest_route()
  state="trot"
  return
 # Check the blind spot before turning. During recovery the hind legs stay exposed.
 if t>0.:
  if face.dot(dir)>-.45: turn(dir,dt,2.4)
  return
 if kick_zone() and face.dot(dir)<-.56:
  state="kick_up"
  windup=.69 if furious else .94
  t=windup
  sound("snort")
  return
 turn(dir,dt,3.)
 if d<STOMP_REACH:
  stomp_count+=1
  # Vary the follow-up without moving the world or wildlife RNG streams.
  var roll=hash(Vector3i(w.layout.stream(29713),stomp_count,charge_count))&255
  double_stomp=(stomp_count==2 or roll<(140 if furious else 66))
  prepare_stomp(false)
 elif d<24. and off_route(p+dir*8.)<LEASH:
  charge_count+=1
  state="charge_up"
  windup=1.04 if furious else CHARGE_UP
  t=windup
  run_speed=CHARGE_SPEED*(1.18 if furious else 1.)
  charge_length=CHARGE_TIME*CHARGE_SPEED
  arc=0.
  if furious or charge_count%2==0:
   var side=1. if (hash(Vector3i(w.layout.stream(29714),charge_count,stomp_count))&1)==0 else -1.
   arc=side*(1.18 if furious else .98)
  line_up(dir,d)
  sound("wind_up")
 elif off_route(p+dir*3.)<LEASH: move(dir,6.4 if furious else 5.,dt)
 else:
  s=nearest_route()
  state="trot"

# Fixed-radius arc. Aim through the target, then lock the entire path before launch.
func line_up(dir,d):
 if dir==Vector3.ZERO: dir=face
 aim_dir=dir.rotated(Vector3.UP,-asin(clampf(d*arc/(2.*charge_length),-.95,.95)))

func path_offset(metres):
 var half=arc*metres/(2.*charge_length)
 var chord=metres if half==0. else metres*sin(half)/half
 return aim_dir.rotated(Vector3.UP,half)*chord

func prepare_stomp(second):
 follow_up=second
 state="stomp_up"
 windup=(.78 if furious else .91) if second else (.88 if furious else STOMP_UP)
 t=windup
 sound("snort" if second else "wind_up")

func off_route(at):
 var q=w.strider_route
 var best=INF
 for i in range(0,q.size(),4): best=min(best,Vector2(q[i].x-at.x,q[i].z-at.z).length())
 return best

func stomp(d):
 sound("slam",175.)
 fx.slam(self)
 shake(d,.055)
 var up=g.pos.y-w.height(g.pos.x,g.pos.z)
 var landed=false
 if d<STOMP_REACH and up<.45:
  landed=g.combat.take(STOMP_DAMAGE,p,true)!="dodged"
  if state!="stomp_up" or g.fallen!="": return
 wear(3. if landed else 8.)
 if low(): return
 if double_stomp and not follow_up:
  prepare_stomp(true)
 else:
  follow_up=false
  double_stomp=false
  state="square"
  t=.82 if furious else 1.48

func kick_power():
 if state=="kick_up": return smoothstep(.0,.8,1.-t/windup)
 if state=="kick": return smoothstep(.0,.32,t)
 return 0.

func kick_zone():
 var delta=to_you()
 var back=-delta.dot(face)
 var side=absf(delta.dot(face.cross(Vector3.UP)))
 return back>1.45 and back<KICK_REACH and side<2.2 and absf(g.pos.y-w.height(g.pos.x,g.pos.z))<2.1

func kick():
 var landed=false
 sound("kick")
 shake(dist(),.029)
 fx.spray(self,p-face*2.25,1.25)
 if kick_zone():
  var result=g.combat.take(KICK_DAMAGE,p,true)
  if state!="kick_up" or g.fallen!="": return
  landed=result!="dodged"
  if landed: g.combat.shove-=face*(5. if result=="blocked" else 10.)
 state="kick"
 t=.39
 wear(3. if landed else 8.)

func charge(dt):
 var next=minf(charge_length,travelled+run_speed*dt)
 var delta=path_offset(next)-path_offset(travelled)
 var dir=flat(delta)
 var from=p+dir
 p+=delta
 face=dir
 speed=run_speed
 travelled=next
 # Sweep between frames. A successful dodge clears this pass, even if the
 # player is still brushing the side when invulnerability ends.
 var q=Geometry3D.get_closest_point_to_segment(Vector3(g.pos.x,p.y,g.pos.z),from,p+dir)
 if not contact and Vector2(g.pos.x-q.x,g.pos.z-q.z).length()<2.3:
  contact=true
  var result=g.combat.take(28.,p-dir*4.,true)
  if state!="charge" or g.fallen!="": return
  struck_player=result!="dodged"
  if struck_player:
   g.combat.shove+=dir*(5. if result=="blocked" else 10.)
   sound("slam")
   shake(dist(),.045)
 if travelled>=charge_length or off_route(p)>LEASH or w.Landscape.distance_left(Vector2(p.x,p.z))<6.:
  state="square"
  speed=0.
  t=1.05 if furious else 1.9
  s=nearest_route()
  fx.spray(self,p,1.45)
  wear(4. if struck_player else 11.)

func wear(amount):
 if state in ["down","dead"]: return
 wind=max(0.,wind-amount)
 if wind>0.: return
 state="down"
 furious=false
 follow_up=false
 double_stomp=false
 t=DOWN_TIME
 sound("groan",200.)
 shake(dist(),.06)
 g.say("It is down. Go. Hold E at its shoulder to cut the relay loose.",7.)
func get_up():
 if relay:
  state="free"
  wind=100.
  spared=true
  s=nearest_route()
  sound("call",200.)
  g.say("You ran it into the ground, took your radio back, and let it go. Grimmaws keep clear of it. I think it is going to keep clear of you.",9.)
  g.save_game()
 else:
  state="square"
  wind=35.
  t=1.5
  g.say("It’s getting up. What you cut stays cut.",4.)
# After a fall or a jump across the map: back to its rounds
func calm():
 if killed: return
 reset_fight()
 if relay:
  if state=="down": spared=true
  state="free"
 else:
  state="walk"
  wind=max(wind,70.)
 lost=0.
 s=nearest_route()

# ---- hitting it ----

func feet():
 var out=[]
 for z in [-2.4,2.2]:
  for x in [-1.42,1.42]: out.append(p+Vector3(x,0,z).rotated(Vector3.UP,rotation_y()))
 return out
func rotation_y(): return atan2(-face.x,-face.z)
func low(): return state in ["down","dead"]
func in_reach(reach):
 if state=="dead" and cuts>=3: return null
 var spots=[p] if low() else feet()
 var extra=2.1 if low() else .35
 for q in spots:
  var to=q-g.pos
  to.y=0.
  if to.length()<reach+extra and (to.length()<1.2 or g.aim.dot(to.normalized())>.45): return q
 return null
func on_path(a,b):
 if state=="dead": return false
 var long=Vector3.FORWARD.rotated(Vector3.UP,rotation_y())*2.
 var middle=p+Vector3.UP*(1.6 if low() else HIP)
 var near=Geometry3D.get_closest_points_between_segments(middle-long,middle+long,a,b)
 var crown=body.crown()
 return near[0].distance_to(near[1])<1.6 or Geometry3D.get_closest_point_to_segment(crown,a,b).distance_to(crown)<1.
func hurt(amount,by,at):
 if state=="dead" or not w.rescued: return
 knock=1.
 g.combat.mark=1.
 g.combat.mark_big=false
 g.creatures.sound("stab" if by=="spear" else "thud")
 if by=="spear": g.combat.freeze=.07
 g.combat.burst(at,"ff8a70" if low() else "a9c7c4",10)
 if state=="down":
  hp-=amount*2.
  t=max(t,2.)
  if hp<=0.: die()
  return
 if state in ["free","spook"]:
  state="spook"
  t=6.
  bolt()
  return
 # On its feet you only cost it effort
 if state=="walk":
  if wind<LAST_STAND: roar()
  else: bolt()
 wear(4. if by=="spear" else 2.)
func die():
 state="dead"
 killed=true
 spared=false
 g.combat.mark_big=true
 sound("groan",200.)
 g.say("It is dead. It had been walking that circle for a very long time. The Grimmaws will notice nothing is walking it now.",9.)
 g.save_game()

# ---- the work: relay first, then the body ----

func near_shoulder(): return dist()<4.8 and g.aim.dot(flat(to_you())*-1.)>.2
func prompt():
 if not low() or g.building or not near_shoulder(): return ""
 if not relay: return "HOLD E    Cut the relay free"
 if state=="down": return "E    Let it go    /    Or finish it with the spear"
 return ["HOLD E    Skin the Strider","HOLD E    Butcher the Strider","HOLD E    Butcher the Strider",""][cuts]
func interact():
 if state!="down" or not relay or prompt()=="": return false
 get_up()
 return true
func work_at(): return p+Vector3.UP*1.7 if not relay else p+Vector3.UP*.9
func work(dt,holding):
 working=false
 if not holding or not low() or prompt()=="" or (state=="down" and relay): return false
 working=true
 var quick=1.45 if g.has_gear("cutter_mk2") else 1.
 if not relay:
  cut+=dt*quick/RELAY_TIME
  # It can't stand while you're most of the way through
  if cut>=1.: take_relay()
  return true
 work_left+=dt*quick/6.
 if work_left<1.: return true
 work_left=0.
 cuts+=1
 if cuts==1:
  g.bag[5]+=8
  g.say("Hide +8",3.,"SUIT   /   PACK")
 else:
  g.food.pantry.haunch+=6
  g.say("Haunch +6",3.,"SUIT   /   PACK")
 if cuts>=3: g.say("That is all it had. The bones will be here longer than either of us.",5.)
 g.save_game()
 return true
func take_relay():
 cut=1.
 relay=true
 t=25.
 g.trip.got_relay()
 g.say("That’s the relay. Your suit drive and every waystation out there can wake up now. And there’s a voice past the %s pass I couldn’t hear before."%w.layout.pass_name(),11.,"ISSA   /   VELN ENGINEER")
 g.save_game()

# ---- how it looks ----

const Body=preload("res://strider_body.gd")
const EYE="0c0a09"
# Where the relay rides, on the standing animal
const RIDE=Vector3(0,5.98,1.2)
func draw():
 rig=w.group(self,Vector3(0,HIP,0))
 body=Body.new()
 rig.add_child(body)
 body.position.y=-HIP
 body.setup("strider")
 var hull=body.mount("body")
 var skull=body.mount("head")
 for side in [-1,1]:
  for q in Body.EYES: eyes.append(w.orb(skull,Vector3(side*q[0],q[1],q[2])-body.at("head"),Vector3.ONE*q[3]*1.9,EYE))
 # A gold glint deep in each black eye
 for e in eyes:
  var glint=w.orb(e,Vector3(signf(e.position.x)*.27,.16,-.31),Vector3(.24,.34,.24),"e8a63c",1.6)
  glint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # The relay, its legs dug into the slate behind the shoulders, still calling
 prop=w.group(hull,RIDE-body.at("body"))
 prop.rotation=Vector3(.25,.05,.05)
 var case=MeshInstance3D.new()
 case.mesh=Body.MODELS.relay
 case.material_override=Body.coat("relay",false)
 case.material_override.set_shader_parameter("machine",1.)
 prop.add_child(case)
 lamp=w.orb(prop,Vector3(0,2.36,.16),Vector3.ONE*.42,"ff5a12",2.2)
# Bare bones, lying the way it fell but settled flat onto whatever ground is there
func skeleton():
 bones=w.group(self,Vector3.ZERO)
 var bare=Body.new()
 bones.add_child(bare)
 bare.position.y=-HIP
 bare.setup("strider_bones")
 bare.lie(body)
 var ahead=w.ground(p.x+face.x*3.,p.z+face.z*3.)-w.ground(p.x-face.x*2.5,p.z-face.z*2.5)
 var side=face.cross(Vector3.UP)
 var across=w.ground(p.x+side.x*3.5,p.z+side.z*3.5)-w.ground(p.x-side.x,p.z-side.z)
 var up=across.cross(ahead).normalized()
 var lie=Basis(across.normalized(),up,-ahead.slide(across.normalized()).normalized()).orthonormalized()
 bones.transform=Transform3D(lie*Basis(Vector3.BACK,1.45),Vector3(p.x,w.height(p.x,p.z),p.z)+up*1.1)
func footsteps(d):
 var foot=body.beat()
 if foot==last_foot: return
 last_foot=foot
 if speed<=0.: return
 sound("step",140. if speed>6. else 90.)
 if speed>6. and d<75.:
  fx.spray(self,body.hoof(0 if foot==1 else 2),1. if speed<12. else 1.32)
 if d<30.: shake(d,.012 if speed<6. else .022)
func shake(d,amount):
 var near=clampf(1.-d/40.,0.,1.)
 # Keep heavy impacts independent of damage recoil, which can overwrite a
 # stomp on the same frame. A quieter footstep should never retrigger it.
 var force=amount*fx.STRENGTH*near
 if force<=tremor*exp(-9.*tremor_age): return
 tremor=force
 tremor_age=0.
 tilt=1. if last_foot%2 else -1.

func camera_shake():
 if tremor<=0.: return Vector3.ZERO
 var impulse=tremor*exp(-9.*tremor_age)*(1.-smoothstep(.25,.42,tremor_age))
 return impulse*Vector3(-cos(36.*tremor_age),.12*tilt*sin(44.*tremor_age),.37*tilt*cos(29.*tremor_age))

func pose(dt):
 position=Vector3.ZERO
 var quick=min(1.,dt*3.2) if dt>0. else 1.
 pose_down=lerpf(pose_down,1. if low() else 0.,quick)
 pose_dead=lerpf(pose_dead,1. if state=="dead" else 0.,quick)
 rig.position=Vector3(p.x,w.height(p.x,p.z)+lerpf(HIP,lerpf(1.72,1.55,pose_dead),pose_down),p.z)
 var rear=0.
 if state=="stomp_up": rear=.26*body.stomp_lift(self)
 elif state=="roar": rear=.13*sin(PI*clampf(t/ROAR_TIME,0.,1.))
 elif state in ["kick_up","kick"]: rear=-.16*kick_power()
 elif state=="charge_up": rear=-.13*clampf((windup-t)/.6,0.,1.)
 elif state=="charge": rear=-.1
 rig.rotation=Vector3(lerpf(rig.rotation.x,rear,quick*2. if quick<.5 else 1.),rotation_y(),pose_dead*1.28+sin(knock*18.)*.03*knock)
 body.drive(self,dt)
 body.body.material_override=Body.coat("strider",cuts>0)
 var tired=clampf(wind/100.,0.,1.)
 # Four cells down each side burn low one after another as it tires, the thigh first, the shoulder last
 body.body.set_instance_shader_parameter("lit",tired*4. if alive() else 0.)
 body.body.set_instance_shader_parameter("flare",float(fx.STRENGTH) if furious else 0.)
 var hot=state in ["roar","charge","kick"] or (state in ["stomp_up","charge_up","kick_up"] and t<=LOCK)
 for e in eyes:
  e.visible=alive()
  e.material_override=w.paint("ff1c10",2.8) if hot else w.paint(EYE)
 prop.visible=not relay
 lamp.visible=not relay and fmod(w.world_time,1.5)<.8
 lamp.scale=Vector3.ONE*(.17+.55*clampf(dist()/170.,0.,2.4))
 rig.visible=cuts<3
 if cuts>=3 and bones==null: skeleton()

# ---- saving ----

func serialize():
 return {"relay":relay,"spared":spared,"killed":killed,"met":met,"turned":turned,"wind":snappedf(wind,.1),"cut":snappedf(cut,.01),"cuts":cuts,"s":snappedf(s,.1),"x":snappedf(p.x,.01),"z":snappedf(p.z,.01),"turn":snappedf(rotation_y(),.01)}
# Runs that linked a station before the Strider existed keep their network
func deserialize(d,had_network=false):
 reset_fight()
 t=0.
 speed=0.
 state="walk"
 relay=false
 spared=false
 killed=false
 met=false
 turned=false
 wind=100.
 hp=HEALTH
 cut=0.
 cuts=0
 lost=0.
 if bones:
  bones.free()
  bones=null
 if d is Dictionary and g.records.numbers([d.get("wind"),d.get("cut"),d.get("cuts"),d.get("s"),d.get("x"),d.get("z"),d.get("turn")]):
  relay=d.get("relay")==true
  spared=d.get("spared")==true
  killed=d.get("killed")==true
  met=d.get("met")==true
  turned=d.get("turned")==true
  wind=clampf(d.wind,0.,100.) if d.wind>0. else 35.
  cut=clampf(d.cut,0.,1.)
  cuts=clampi(int(d.cuts),0,3)
  s=fposmod(d.s,length)
 elif had_network: relay=true
 settle_on_route()
 if relay: state="free"
 if killed:
  state="dead"
  p=w.ground(d.x,d.z)
  face=Vector3.FORWARD.rotated(Vector3.UP,d.turn)
 pose(0.)
