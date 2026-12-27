extends Node3D
# The Basin's Keeper. It circles the rim with the ship's long-range relay stuck in its back.
# It can't be caught, only outlasted: every bolt, charge and stomp spends wind, and it gets wind
# back only if you let it out of your sight. g is landing.gd. Positions are map coordinates.

const HIP=4.3
const PACE=3.2
const BOLT_SPEED=9.4
const BOLT_TIME=8.
const BOLT_COST=13.
const NOTICE=26.
# Below this it stops running and turns around
const CORNERED=45.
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
var glows=[]
var eyes=[]
var prop
var lamp
var ring
var bones
var voices=[]
var voice_i=0
var sounds={}
var pose_down=0.
var pose_dead=0.
var knock=0.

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
 speed=0.
 knock=max(0.,knock-dt*4.)
 t-=dt
 var d=dist()
 if state!="dead" and state!="down": wind_back(dt,d)
 match state:
  "walk","free":
   follow(PACE,dt)
   if state=="walk" and w.rescued and d<NOTICE and not hidden(): bolt()
  "spook":
   follow(BOLT_SPEED,dt)
   if t<=0.: state="free"
  "bolt":
   follow(BOLT_SPEED*(1. if t>1.5 else .7),dt)
   if t<=0.:
    state="trot"
    wear(BOLT_COST)
  "trot":
   follow(2.6,dt)
   if hidden(): pass
   elif d<NOTICE-2.:
    if wind>CORNERED: bolt()
    else: stand()
  "square": square(dt,d)
  "stomp_up":
   turn(flat(to_you()),dt,2.)
   if t<=0.: stomp(d)
  "charge_up":
   if t>LOCK:
    turn(flat(to_you()),dt,4.)
    aim_dir=flat(to_you())
   else: turn(aim_dir,dt,9.)
   if t<=0.:
    state="charge"
    t=CHARGE_TIME
    struck_player=false
  "charge": charge(dt,d)
  "down":
   if t<=0. or (relay and d>25.): get_up()
 p.y=lerpf(p.y,w.height(p.x,p.z),min(1.,dt*8.)) if dt>0. else w.height(p.x,p.z)
 footsteps(d)
 pose(dt)
 bump(dt)

# You can't walk through it. Its legs, body and neck push you out sideways, so you can still run
# between its legs and under its belly, and it is never something to stand on or shelter beneath.
const YOU=.3
var footing=null
func bump(dt):
 if dt<=0.: return
 if dist()>8.:
  footing=null
  return
 var parts=body.solid() if bones==null else bones.get_child(0).solid(true)
 var from=g.pos
 var at=g.pos
 var clear=false
 for turn_ in 4:
  clear=true
  for part in parts:
   var near=Geometry3D.get_closest_points_between_segments(at+Vector3.UP*YOU,at+Vector3.UP*1.5,part[0],part[1])
   var gap=near[0]-near[1]
   var room=part[2]+YOU
   if gap.length()>=room: continue
   clear=false
   var out=flat(gap)
   if out==Vector3.ZERO: out=flat((part[1]-part[0]).cross(Vector3.UP))
   if out==Vector3.ZERO: out=face.cross(Vector3.UP)
   # A leg coming at speed knocks you aside; it doesn't carry you along in front of it
   if speed>6. and out.dot(face)>0.:
    var side=face.cross(Vector3.UP)
    out=side*(1. if side.dot(at-p)>=0. else -1.)
   # How far along out until the gap is wide enough
   var along=gap.dot(out)
   at+=out*(-along+sqrt(maxf(0.,along*along+room*room-gap.length_squared()))+.002)
  if clear: break
 # Wedged in a corner: stay at the last spot that was clear, if it still is
 if not clear and footing!=null and footing.distance_to(from)<.6 and room_at(footing,parts): at=footing
 footing=at if clear else footing
 var push=at-from
 push.y=0.
 if push.length()<.0005: return
 # Fast enough that you never get inside it, slow enough not to throw you
 var you=Vector2(g.player.velocity.x,g.player.velocity.z).length()
 push=push.limit_length(maxf(12.,you+6.)*dt)
 # Real walls and trees still stop you. Lifted a little so rising ground doesn't
 g.player.move_and_collide(Vector3.UP*.25)
 var lifted=g.player.position.y-(from.y+g.position.y)
 g.player.move_and_collide(push)
 g.player.move_and_collide(Vector3.DOWN*lifted)
 g.pos=g.player.position-g.position
 g.update_camera()

func room_at(at,parts):
 for part in parts:
  var near=Geometry3D.get_closest_points_between_segments(at+Vector3.UP*YOU,at+Vector3.UP*1.5,part[0],part[1])
  if near[0].distance_to(near[1])<part[2]+YOU-.004: return false
 return true

# Out of sight it recovers; far enough, or long enough, and it forgets you
func wind_back(dt,d):
 if state in ["bolt","charge","charge_up","stomp_up"]: return
 if d>LOSES_YOU or hidden():
  lost+=dt
  if lost>10. or not engaged(): wind=min(100.,wind+dt*5.)
  if engaged() and (wind>=100. or d>220.): state="walk"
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
 turn(dir,dt,3.)
 if t>0.: return
 if d<STOMP_REACH+.5:
  state="stomp_up"
  t=STOMP_UP
  sound("wind_up")
 elif d<24. and off_route(p+dir*8.)<LEASH:
  state="charge_up"
  t=CHARGE_UP
  sound("wind_up")
 elif off_route(p+dir*3.)<LEASH: move(dir,5.,dt)
 else:
  s=nearest_route()
  state="trot"
func off_route(at):
 var q=w.strider_route
 var best=INF
 for i in range(0,q.size(),4): best=min(best,Vector2(q[i].x-at.x,q[i].z-at.z).length())
 return best
func stomp(d):
 state="square"
 t=1.8
 sound("step",160.)
 g.combat.burst(p+face*1.6+Vector3.UP*.2,"8f7a68",16,5.)
 shake(d,.05)
 # Jumping clear works as well as dodging
 var up=g.pos.y-w.height(g.pos.x,g.pos.z)
 if d<STOMP_REACH and up<.45: g.combat.take(22.,p,true)
 wear(7.)
func charge(dt,d):
 move(aim_dir,CHARGE_SPEED,dt)
 if not struck_player and d<2.3:
  var result=g.combat.take(28.,p-aim_dir*4.,true)
  if state!="charge": return # the player went down and it has moved on
  if result!="dodged": struck_player=true
 if t<=0. or off_route(p)>LEASH or w.Landscape.distance_left(Vector2(p.x,p.z))<6.:
  state="square"
  t=2.2
  s=nearest_route()
  wear(5. if struck_player else 11.)

func wear(amount):
 if state in ["down","dead"]: return
 wind=max(0.,wind-amount)
 if wind>0.: return
 state="down"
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
 for z in [-1.5,1.5]:
  for x in [-1.05,1.05]: out.append(p+Vector3(x,0,z).rotated(Vector3.UP,rotation_y()))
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
 var middle=p+Vector3.UP*(1.5 if low() else HIP+.2)
 var crown=body.crown()
 return Geometry3D.get_closest_point_to_segment(middle,a,b).distance_to(middle)<2. or Geometry3D.get_closest_point_to_segment(crown,a,b).distance_to(crown)<.9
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
 if state=="walk": bolt()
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
const RELAY=preload("res://models/relay.res")
func draw():
 rig=w.group(self,Vector3(0,HIP,0))
 body=Body.new()
 rig.add_child(body)
 body.position.y=-HIP
 body.setup("strider")
 # Lines along its sides fade as it tires
 var chest=body.mount("chest")
 var hull=body.mount("body")
 var skull=body.mount("head")
 for side in [-1,1]:
  for q in Body.GLOWS:
   var on=chest if q[2]<-.32 else hull
   var o=w.orb(on,Vector3(side*(q[0]+.004),q[1],q[2])-body.at("chest" if on==chest else "body"),Vector3(.05,.075,.2),"2fc4dd",1.15)
   o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   glows.append(o)
  for q in Body.EYES: eyes.append(w.orb(skull,Vector3(side*q[0],q[1],q[2])-body.at("head"),Vector3(.8,1.,1.25)*q[3]*1.35,"1fb3cc",.9))
 for e in eyes:
  var slit=w.orb(e,Vector3(signf(e.position.x)*.36,0,-.08),Vector3(.36,.84,.2),"0b1418")
  slit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # The relay, jammed in between two slabs at an angle, still calling
 prop=w.group(hull,Vector3(.28,HIP+1.62,.55)-body.at("body"))
 prop.rotation=Vector3(-.28,.3,-.34)
 var case=MeshInstance3D.new()
 case.mesh=RELAY
 var worn=Body.material(false).duplicate()
 preload("res://landing_surfaces.gd").bind_material(worn,3)
 worn.set_shader_parameter("metal",1.)
 case.material_override=worn
 prop.add_child(case)
 lamp=w.orb(prop,Vector3(0,2.6,0),Vector3.ONE*.42,"ff5a12",2.2)
 ring=MeshInstance3D.new()
 var torus=TorusMesh.new()
 torus.inner_radius=.965
 torus.outer_radius=1.
 torus.rings=48
 ring.mesh=torus
 ring.material_override=w.paint("ff5a36",3.)
 ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ring.visible=false
 add_child(ring)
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
 bones.transform=Transform3D(lie*Basis(Vector3.BACK,1.45),Vector3(p.x,w.height(p.x,p.z),p.z)+up*.8)
func footsteps(d):
 var foot=body.beat()
 if foot==last_foot: return
 last_foot=foot
 if speed<=0.: return
 sound("step",140. if speed>6. else 90.)
 if d<30.: shake(d,.012 if speed<6. else .022)
func shake(d,amount):
 var near=clampf(1.-d/40.,0.,1.)
 if near>0.: g.combat.kick+=Vector3(-amount*near,0,amount*.5*near*(1. if last_foot%2 else -1.))

func pose(dt):
 position=Vector3.ZERO
 var quick=min(1.,dt*3.2) if dt>0. else 1.
 pose_down=lerpf(pose_down,1. if low() else 0.,quick)
 pose_dead=lerpf(pose_dead,1. if state=="dead" else 0.,quick)
 rig.position=Vector3(p.x,w.height(p.x,p.z)+lerpf(HIP,1.25,pose_down),p.z)
 var rear=0.
 if state=="stomp_up": rear=.26*clampf((STOMP_UP-t)/.5,0.,1.)
 elif state=="charge_up": rear=-.13*clampf((CHARGE_UP-t)/.6,0.,1.)
 elif state=="charge": rear=-.1
 rig.rotation=Vector3(lerpf(rig.rotation.x,rear,quick*2. if quick<.5 else 1.),rotation_y(),pose_dead*1.28+sin(knock*18.)*.03*knock)
 body.drive(self,dt)
 body.body.material_override=Body.flesh() if cuts>0 else Body.material(false)
 var tired=clampf(wind/100.,0.,1.)
 body.body.set_instance_shader_parameter("lit",ceilf(tired*6.) if alive() else 0.)
 for i in glows.size(): glows[i].visible=alive() and float(i%6)<ceilf(tired*6.)
 var hot=(state=="charge_up" and t<=LOCK) or state=="charge" or (state=="stomp_up" and t<.35)
 for e in eyes:
  e.visible=alive()
  e.material_override=w.paint("ff1c10" if hot else "1fb3cc",2.4 if hot else .9)
 prop.visible=not relay
 lamp.visible=not relay and fmod(w.world_time,1.5)<.8
 lamp.scale=Vector3.ONE*.42*(1.+clampf(dist()/170.,0.,2.4))
 ring.visible=state=="stomp_up"
 if ring.visible:
  var full=STOMP_REACH*clampf(1.-t/STOMP_UP,.15,1.)
  ring.position=p+Vector3.UP*.35
  ring.scale=Vector3(full,1.,full)
 rig.visible=cuts<3
 if cuts>=3 and bones==null: skeleton()

# ---- saving ----

func serialize():
 return {"relay":relay,"spared":spared,"killed":killed,"met":met,"turned":turned,"wind":snappedf(wind,.1),"cut":snappedf(cut,.01),"cuts":cuts,"s":snappedf(s,.1),"x":snappedf(p.x,.01),"z":snappedf(p.z,.01),"turn":snappedf(rotation_y(),.01)}
# Runs that linked a station before the Strider existed keep their network
func deserialize(d,had_network=false):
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
