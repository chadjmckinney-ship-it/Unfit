extends "res://beast.gd"
# Visuals only. The creature controller owns world motion, state and timing.
const FORMS={
 "lanternback":preload("res://models/lanternback.res"),
 "cinderling":preload("res://models/cinderling.res"),
 "ambermaw":preload("res://models/ambermaw.res"),
 "drape":preload("res://models/drape.res"),
 "hushcap":preload("res://models/hushcap.res")}
const WOOD=preload("res://capwood_beast.gdshader")
# The ones with a painted skin of their own, kept inside the model: how it is lit, and where the eyes sit
const PAINT={"lanternback":preload("res://lanternback.gdshader"),"ambermaw":preload("res://ambermaw.gdshader"),"cinderling":preload("res://cinderling.gdshader"),
 "hushcap":preload("res://hushcap.gdshader")}
const EYES={"lanternback":[[Vector3(.110,1.060,-2.485),.046,Vector3(.88,.06,-.47)]],"ambermaw":[[Vector3(.268,1.085,-1.266),.046,Vector3(.80,.10,-.60)]],
 "cinderling":[[Vector3(.0273,.3856,-.1958),.0096,Vector3(.78,.12,-.62)],[Vector3(.0352,.3856,-.1744),.0075,Vector3(.93,.10,-.36)]]}
const STEPS={
 "lanternback":{"toe":[Vector3(0,-.68,-.19),Vector3(0,-.725,-.20)],"tip":-.086,"lock":.03,"fold":[.72,1.21,.62,1.14],"runs":[3.,7.],"stride":[1.65,4.3],"trot":.32,"top":11.,"duty":[.63,.31],"lift":[.21,.38,.31],"bounce":.105,"pitch":.075,"arch":.082,"gallop":[.44,0.,.58,.13]},
 "ambermaw":{"toe":[Vector3(0,-.148,-.17),Vector3(0,-.137,-.17)],"runs":[2.,5.5],"stride":[.96,2.3],"trot":.19,"top":7.,"duty":[.69,.4],"lift":[.178,.232,.22],"bounce":.085,"pitch":.1,"arch":.085,"gallop":[.46,0.,.56,.09],"steps_round":.75,"sway":.045,"kneels":true,
  "lie":{"f":[-.75,1.9,-1.1],"h":[1.05,-1.75,.75]}}}
# How big each one stands in the world, against the size it was sculpted
const SIZE={"lanternback":1.2,"cinderling":1.7,"ambermaw":1.3,"drape":1.5,"hushcap":2.26}
static var finish:ShaderMaterial
static var painted={}
var eyes=[]
var awake=3.
# Shut because it is asleep, or because you found the good spot
var doze=false
var species:String
# Where the Lanternback's amber has swung to, and how fast it is moving
var hang=Vector3.ZERO
var pull=Vector3.ZERO
# Goals from the controller. One means fan open, frill flared, curled or standing.
var display:=0.
var damage:=0.
var shown:=0.
# Off the ground, 0 to 1, and how far through its leap a Cinderling is
var air:=0.
var pounce:=0.
# How fast its frill is opening, and which way it has its head cocked
var burst:=0.
var cock:=Vector2.ZERO
var tip:=Vector2.ZERO
var fidget:=0.
# Dead, its embers go out: 0 to 1
var cold:=0.
# Its frill has been cut away
var shorn:=false

# The Hushcap and the Drape have bodies of their own
static func make(kind): return load({"hushcap":"res://hushcap_body.gd","drape":"res://drape_body.gd"}.get(kind,"res://capwood_beast.gd")).new()
func setup(kind):
 assert(FORMS.has(kind) and not bones)
 species=kind
 scale=Vector3.ONE*SIZE[kind]
 display=1. if kind=="lanternback" else 0.
 shown=display
 var mesh=FORMS[kind]
 bones=Skeleton3D.new()
 add_child(bones)
 for b in mesh.get_meta("bones"):
  var i=bones.add_bone(b[0])
  index[b[0]]=i
  var p=Vector3(b[2][0],b[2][1],b[2][2])
  rest.append(p)
  if b[1]>=0: bones.set_bone_parent(i,int(b[1]))
  bones.set_bone_rest(i,Transform3D(Basis(),p-(rest[b[1]] if b[1]>=0 else Vector3.ZERO)))
 bones.reset_bone_poses()
 body=MeshInstance3D.new()
 body.mesh=mesh
 if PAINT.has(kind): body.material_override=own(kind)
 elif not finish:
  finish=ShaderMaterial.new()
  finish.shader=WOOD
  preload("res://landing_surfaces.gd").bind_material(finish,1)
  finish.set_shader_parameter("skins",material(false).get_shader_parameter("skins"))
 if not PAINT.has(kind): body.material_override=finish
 body.extra_cull_margin=1.2
 bones.add_child(body)
 body.skin=bones.create_skin_from_rest_transforms()
 body.skeleton=NodePath("..")
 stands=SIZE[kind]
 if EYES.has(kind):
  for k in EYES[kind].size()*2:
   var e=EYES[kind][k/2]
   var m=-1. if k%2==0 else 1.
   var hold=BoneAttachment3D.new()
   bones.add_child(hold)
   hold.bone_name="head"
   var ball_=MeshInstance3D.new()
   ball_.mesh=SphereMesh.new()
   ball_.mesh.radius=e[1]
   ball_.mesh.height=e[1]*2.
   ball_.mesh.radial_segments=24
   ball_.mesh.rings=12
   ball_.material_override=gaze(kind)
   ball_.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   hold.add_child(ball_)
   var out=Vector3(e[2].x*m,e[2].y,e[2].z)
   ball_.transform=Transform3D(Basis.looking_at(out),Vector3(e[0].x*m,e[0].y,e[0].z)-at("head"))
   eyes.append(ball_)
 if STEPS.has(kind):
  way=STEPS[kind]
  measure()
 elif kind=="cinderling":
  # Only the rear legs carry weight. Reuse the two-link foot solver.
  for s in ["l","r"]:
   var n="h"+s
   var a=at(n+"1")
   var b=at(n+"2")
   var c=at(n+"3")
   var u=Vector2(b.y-a.y,b.z-a.z)
   var v=Vector2(c.y-b.y,c.z-b.z)
   limbs.append({"n":n,"front":false,"root":a,"ankle":c,"la":u.length(),"lb":v.length(),"ua":u.angle(),"ub":v.angle(),"i":index[n+"1"],"j":index[n+"2"],"k":index[n+"3"],"toe":at(n+"4")-c,"t":index[n+"4"]})
 pose(0.,0.,0.)

static func own(kind):
 if not painted.has(kind):
  var skin=FORMS[kind].get_meta("skin")
  var m=ShaderMaterial.new()
  m.shader=PAINT[kind]
  m.set_shader_parameter("paint",ImageTexture.create_from_image(skin[0]))
  m.set_shader_parameter("relief",ImageTexture.create_from_image(skin[1]))
  m.set_shader_parameter("skins",material(false).get_shader_parameter("skins"))
  m.set_shader_parameter("metre",FORMS[kind].get_meta("metre"))
  m.set_shader_parameter("stripe",DYE.get(kind,Vector4.ZERO))
  painted[kind]=m
 return painted[kind]

func skinned():
 shorn=species=="cinderling"
 body.set_instance_shader_parameter("stripped",1.)

# Same interface as Beast.follow. The two walkers use its planted gait and slope tracking.
func follow(c,dt,open):
 var size=SIZE[species]
 if STEPS.has(species):
  # Legs work in sculpted metres, so a bigger animal takes fewer, longer strides at the same pace
  var pace=c.pace
  c.pace=pace/size
  super.follow(c,dt,open)
  c.pace=pace
  c.head.position*=size
  features(dt)
  if species=="ambermaw": bend("jaw",-jaw*.53)
  if not eyes.is_empty(): lids(c,dt)
 elif species=="cinderling":
  strut(c,dt,open)
  c.head.position=bones.get_bone_global_pose(index.head).origin*size
  lids(c,dt)
 else:
  var dead=c.state=="dead"
  if dead: open=0.
  pose(dt,0. if dead else c.pace/size,open,c.head.rotation if c.head else Vector3.ZERO,dead)
  if c.head: c.head.position=bones.get_bone_global_pose(index.head).origin*size

# Closed lids are painted behind the eyes, so to shut them the eyes step out of the way
func lids(c,dt):
 awake-=dt
 if awake<-.14: awake=2.2+4.2*fposmod(breath*3.71,1.)
 for e in eyes: e.visible=awake>0. and not doze and c.state!="dead"

# Everything you can walk into on a Lanternback, as [end, end, thickness] in map coordinates, wherever its bones are now.
# The gaps between its legs stay open, and the fan is soft: you push through that
func solid():
 var to=get_parent().get_parent().transform*get_parent().transform*transform
 var spot=func(n,off=Vector3.ZERO): return to*(bones.get_bone_global_pose(index[n])*off)
 var size=SIZE[species]
 var out=[
  [spot.call("chest",Vector3(0,0,-.16)),spot.call("body",Vector3(0,0,.22)),.29*size],
  [spot.call("neck",Vector3(0,-.02,.02)),spot.call("neck2"),.17*size],
  [spot.call("neck2"),spot.call("head"),.12*size],
  [spot.call("head",Vector3(0,-.07,-.18)),spot.call("head",Vector3(0,-.30,-.52)),.09*size]]
 for l in limbs:
  var toes=spot.call(l.n+"4",Vector3(0,-.17,0))
  out.append([spot.call(l.n+"1",Vector3(0,-.10,0)),spot.call(l.n+"2"),.125*size])
  out.append([spot.call(l.n+"2"),spot.call(l.n+"3"),.09*size])
  out.append([spot.call(l.n+"3"),spot.call(l.n+"4"),.07*size])
  out.append([toes,toes+Vector3.UP*.01,.19*size])
 return out

# Dead on its left side: the legs under it lie along the ground, and the two on top drop across them
func limp(dt):
 if species!="lanternback": return super.limp(dt)
 for l in limbs:
  var to=[-.15,-.45,-.5] if l.front else [.25,-.35,-.4]
  var over=Quaternion(Vector3.BACK,.21 if l.n[1]=="l" else -.17)
  for q in [[l.i,over*Quaternion(Vector3.RIGHT,to[0])],[l.j,Quaternion(Vector3.RIGHT,to[1])],[l.k,Quaternion(Vector3.RIGHT,to[2])]]:
   bones.set_bone_pose_rotation(q[0],bones.get_bone_pose_rotation(q[0]).slerp(q[1],1.-exp(-dt*8.)))

func grazing(c):
 return 1. if c.state=="eat" or (c.state=="idle" and c.head.rotation.x<-.5) else 0.

func crane(c,dt,graze,run,steady,turn):
 # The long horizontal neck reaches the ground with a shallower turn than a Fleetling, and its bristles brush it
 sag=lerpf(sag,graze,1.-exp(-dt*5.))
 bend("neck",steady*.6-sag*.205+.09*run+.021*sin(breath),c.head.rotation.y*.45)
 bend("neck2",steady*.4+sag*.03,c.head.rotation.y*.25)
 bend("head",.08*sag+clampf(c.head.rotation.x,-.26,.42)*(1.-sag),c.head.rotation.y*.3)
 bend("jaw",-jaw*.4)

func features(dt):
 if species=="cinderling":
  burst+=((clampf(display,0.,1.)-shown)*260.-burst*20.)*dt
  shown+=burst*dt
 else: shown=lerpf(shown,clampf(display,0.,1.),1.-exp(-dt*10.))
 if species=="lanternback":
  # It shuts like an umbrella: every lobe comes up and in, and the stand draws together. Open, each one stirs on its own
  var shut=1.-shown
  var flap=.11*smoothstep(way.runs[0],way.runs[1],speed)*going
  bones.set_bone_pose_scale(index.fan,Vector3(.62+.38*shown,1.+.012*sin(breath)+.05*shut,.70+.30*shown))
  bend("fan",.016*sin(breath*.57),0.,.022*sin(breath*.69))
  bones.set_bone_pose_scale(index.crown,Vector3(1.-.45*shut,1.+.06*shut,1.-.40*shut))
  bend("crown",.02*sin(breath*.61)+flap*.4*sin(phase*TAU-1.4),0.,.02*sin(breath*.47+1.))
  for m in [-1.,1.]:
   var s="l" if m<0. else "r"
   bend("front"+s,.62*shut+.025*sin(breath*.53+m)+flap*sin(phase*TAU-1.8),0.,m*(.22*shut+.012*sin(breath*.71)))
   bend("side"+s,0.,0.,m*(.66*shut+.025*sin(breath*.49+2.*m)+flap*sin(phase*TAU-2.2)))
  bend("back",-.60*shut-.025*sin(breath*.59+.7)-flap*sin(phase*TAU-2.6))
  sway(dt)
 elif species=="ambermaw":
  body.set_instance_shader_parameter("cracked",clampf(damage,0.,1.))
 elif species=="cinderling":
  # The frill lies back along its neck like a shut umbrella, and snaps open past flat before it settles
  bones.set_bone_pose_scale(index.collar,Vector3.ONE*(.02 if shorn else 1.))
  for i in 10:
   var a=TAU*i/10.
   var to=(1.-shown)*(1.32+(.66-.40*smoothstep(1.,2.7,speed))*cos(a))+clampf(speed*.05,0.,.2)*shown+.03*sin(breath*.8+i*1.3)
   bones.set_bone_pose_rotation(index["rim%d"%i],Quaternion(Vector3(cos(a),-sin(a),0.),to))
  body.set_instance_shader_parameter("heat",lerpf(clampf(shown,0.,1.),-.66,cold))
  bend("jawl",-jaw*.63,jaw*.43)
  bend("jawr",-jaw*.63,-jaw*.43)

# The amber hangs from the rims, so it lags when it sets off, trails while it runs and swings on when it stops
func sway(dt):
 if dt<=0.: return
 var want=Vector3(0,0,clampf(speed*.075,0.,.7))
 pull+=((want-hang)*52.-pull*3.6)*dt
 hang=(hang+pull*dt).limit_length(.9)
 body.set_instance_shader_parameter("swing",hang)

# Standalone presentation and bipeds. Does not move the character or choose any actions.
func pose(dt,pace=0.,open=0.,look=Vector3.ZERO,dead=false):
 if not dead: breath+=dt*2.2
 jaw=lerpf(jaw,open,1.-exp(-dt*15.))
 features(dt)
 if species=="cinderling": return
 if STEPS.has(species):
  bend("jaw",-jaw*.53)
  bend("head",look.x,look.y,look.z)
  return
 if species=="drape":
  for i in 8:
   var a=TAU*i/8.
   var angle=-shown*(1.38+.13*sin(2.*a))-.028*sin(breath+a)
   var q=Quaternion(Vector3(-sin(a),0.,cos(a)),angle)
   bones.set_bone_pose_rotation(index["rim"+str(i)],q)
  for i in 16:
   var j=index["thread"+str(i)]
   var parent=bones.get_bone_parent(j)
   bones.set_bone_pose_rotation(j,bones.get_bone_pose_rotation(parent).inverse().slerp(Quaternion(),shown*.47))
   bones.set_bone_pose_scale(j,Vector3(1.,1.-shown*.68,1.))
  bones.set_bone_pose_scale(index.head,Vector3(1.+.19*jaw,1.+.29*jaw,1.+.19*jaw))
  return

# The Cinderling: two sprung legs, a tail for balance, and a bird's habits. Everything here is in sculpted metres.
func strut(c,dt,open):
 var dead=c.state=="dead"
 if dead:
  open=0.
  display=0.
  cold=move_toward(cold,1.,dt/3.)
 else: breath+=dt*2.2
 jaw=lerpf(jaw,open,1.-exp(-dt*18.))
 # Turning on the spot takes steps too
 var now=c.global_rotation.y
 if faced!=null and dt>0.: coming=lerpf(coming,clampf(angle_difference(faced,now)/dt,-5.,5.),1.-exp(-dt*10.))
 faced=now
 var pace=0. if dead or air>.5 else maxf(c.pace/stands,absf(coming)*.11)
 speed=lerpf(speed,pace,1.-exp(-dt*12.))
 going=lerpf(going,1. if pace>.12 else 0.,1.-exp(-dt*11.))
 if last!=null:
  var moved=c.global_basis.inverse()*(c.global_position-last)
  moved.y=0.
  if moved.length()>.002: heading=heading.lerp(moved.normalized(),1.-exp(-dt*9.))
 last=c.global_position
 features(dt)
 var run=smoothstep(1.,2.7,speed)*going
 # Short quick steps at a walk. Flat out it bounds, with both feet off the ground between strides
 var long=lerpf(.36,.64,smoothstep(.6,2.2,speed))+maxf(0.,speed-2.2)*.17
 var duty=clampf(.235/long,.24,.60)
 phase=fposmod(phase+speed*dt/long,1.)
 var turn=TAU*(phase-duty*.5)
 var beat=cos(turn*2.)
 # Nose down in the litter: the whole animal tips forward over its feet and the tail goes up
 var down=smoothstep(.18,.5,-c.head.rotation.x)*(1.-going)*(0. if dead else 1.)
 var pitch=-.17*run+.03*beat*going*run-.74*down
 var hips=Vector3(.011*going*(1.-run)*cos(turn),going*(-.006-.014*run+beat*lerpf(.004,-.011,run))-.046*down+.0016*sin(breath),.012*down)
 bones.set_bone_pose_position(index.body,at("body")+hips)
 bend("body",pitch,.09*going*sin(turn),-.05*going*(1.-run)*cos(turn))
 var arch=.02*sin(breath)+.05*run*beat
 bend("chest",arch,-.10*going*sin(turn))
 # A bird's head: it stays where it is while the body walks on under it, then darts ahead to the next spot
 var u=fposmod(phase*2.+.25,1.)
 var dart=(lerpf(1.,-1.,u/.62) if u<.62 else lerpf(-1.,1.,smoothstep(.62,1.,u)))*going*(1.-smoothstep(1.2,2.4,speed))
 fidget-=dt
 if fidget<0.:
  # Every so often it cocks its head to look at you with a different eye
  fidget=.35+1.5*fposmod(breath*5.17,1.)
  tip=Vector2(fposmod(breath*3.31,1.)-.5,fposmod(breath*7.93,1.)-.5)*(1.-.75*run)
 cock=cock.lerp(tip*(0. if dead else 1.-air),1.-exp(-dt*20.))
 var stoop=-.30*dart-.40*run-.92*down
 bend("neck",stoop,c.head.rotation.y*.4+cock.x*.25)
 bones.set_bone_pose_position(index.head,at("head")-at("neck")+Vector3(0,0,-.015*dart-.012*run))
 bend("head",clampf(c.head.rotation.x,-.35,.5)-(pitch+arch+stoop)*lerpf(.92,.34,down),c.head.rotation.y*.6+cock.x*.55*(1.-down),cock.y*.85*(1.-down)+c.head.rotation.z)
 # The tail swings wide of a turn and trails each bounce
 var sweep=.13*going*sin(turn-.5)-clampf(coming*.13,-.45,.45)
 var idle=(1.-going)*(0. if dead else 1.)
 bend("tail1",-pitch*.75-.05*run*cos(turn*2.-.8),sweep+.07*idle*sin(breath*.43))
 bend("tail2",-.07*run*cos(turn*2.-1.7)+.03*sin(breath*.7),sweep*1.1+.10*idle*sin(breath*.43-.7))
 bend("tail3",-.09*run*cos(turn*2.-2.6)-.10*down,sweep*1.3+.16*idle*sin(breath*.43-1.4)+.25*idle*sin(breath*2.3)*maxf(0.,sin(breath*.31)-.6))
 if dead: return slack(dt)
 tilt(c,dt)
 # The controller tips and drops the rig. On the ground its feet stay put under it; in the air they go with it
 var keep=1.-air
 var rig=Transform3D(Basis(Quaternion().slerp(c.rig.quaternion,keep)),c.rig.position/stands*keep)
 var ground=rig.affine_inverse()
 var pelvis=bones.get_bone_global_pose(index.body)
 var kicking=c.state=="stagger"
 for i in 2:
  var l=limbs[i]
  var k=-1. if i==0 else 1.
  var p=fposmod(phase+.5*i,1.)
  var reachs=duty*long
  var along=0.
  var up=0.
  var foot=0.
  var toes=0.
  if p<duty: along=(.5-p/duty)*reachs
  else:
   var v=(p-duty)/(1.-duty)
   var drag=(duty-1.)/duty
   along=(smoothstep(0.,1.,v)-.5+drag*v*(v-1.)*(2.*v-1.))*reachs
   var rise=sin(PI*(v+.12*v*(1.-v)))
   up=rise*rise*lerpf(.055,.085,run)
   foot=1.35*smoothstep(.38,.84,v)-.2*smoothstep(.84,1.,v)
   # Toes hang and clench as they leave the ground, and open again to land
   toes=-1.15*smoothstep(0.,.25,v)*(1.-smoothstep(.45,.80,v))+.35*smoothstep(.55,.8,v)*(1.-smoothstep(.86,1.,v))
  foot=(foot-1.15*smoothstep(duty*lerpf(.55,.2,run),duty+.38*(1.-duty),p))*going
  var spot=l.ankle+l.toe+(heading*along+Vector3.UP*up)*going
  spot.x*=lerpf(1.,lerpf(.80,.42,run),going)
  spot.y+=spot.x*slope.x+spot.z*slope.y
  var goal=ground*(spot-Basis(Vector3.RIGHT,foot)*l.toe)
  toes*=going
  if air>0.:
   # It pushes off with both feet behind it, tucks them, and comes down claws first
   var far=smoothstep(.28,.82,pounce)
   var fly=l.root+Vector3(k*.012,-.235+.075*sin(PI*pounce),lerpf(.135,-.125,far))
   var heel=lerpf(-1.05,.75,far)
   var claw=lerpf(-.5,.65,far)
   if kicking:
    var w=breath*8.+i*2.5
    fly=l.root+Vector3(k*.02,-.17+.05*sin(w+1.3),.02+.085*sin(w))
    heel=.5*sin(w+2.)
    claw=-.5+.5*sin(w+.6)
   goal=goal.lerp(pelvis*(fly-at("body")),air)
   foot=lerpf(foot,heel,air)
   toes=lerpf(toes,claw,air)
  var tipped=foot-rig.basis.get_euler().x-pitch
  reach(l,pelvis.affine_inverse()*goal-(l.root-at("body")),tipped)
  bones.set_bone_pose_rotation(l.t,Quaternion(Vector3.RIGHT,toes-foot+atan(slope.y)*-keep))
  # Little arms: tucked at a run, reaching when it means it, always fussing
  var s="l" if i==0 else "r"
  bend("f"+s+"1",-.25*run+.20*going*(1.-run)*k*sin(turn)+.35*jaw+.5*air,0.,k*.12*jaw)
  bend("f"+s+"2",.30*run+.10*sin(breath*.9+i)-.25*jaw)
  bend("f"+s+"3",-.35*run+.22*sin(breath*1.7+i*2.)*maxf(0.,sin(breath*.37+i))+.4*jaw+.3*air)

# Dead on its left side: everything goes loose, the leg on top drops across the other, and its toes close
func slack(dt):
 var k=1.-exp(-dt*8.)
 for i in 2:
  var l=limbs[i]
  var over=Quaternion(Vector3.BACK,.16 if i==0 else -.52)
  for q in [[l.i,over*Quaternion(Vector3.RIGHT,.30-.42*i)],[l.j,Quaternion(Vector3.RIGHT,-.35+.2*i)],[l.k,Quaternion(Vector3.RIGHT,.3)],[l.t,Quaternion(Vector3.RIGHT,-1.)]]:
   bones.set_bone_pose_rotation(q[0],bones.get_bone_pose_rotation(q[0]).slerp(q[1],k))
