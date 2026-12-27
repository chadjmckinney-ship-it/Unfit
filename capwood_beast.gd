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
const PAINT={"ambermaw":preload("res://ambermaw.gdshader")}
const EYES={"ambermaw":[Vector3(.268,1.085,-1.266),.046,Vector3(.80,.10,-.60)]}
const STEPS={
 "lanternback":{"toe":[Vector3(0,-.655,-.21),Vector3(0,-.748,-.29)],"tip":-.086,"lock":.03,"fold":[.72,1.21,.62,1.14],"runs":[3.,7.],"stride":[1.65,4.3],"trot":.32,"top":11.,"duty":[.63,.31],"lift":[.21,.38,.31],"bounce":.105,"pitch":.075,"arch":.082,"gallop":[.44,0.,.58,.13]},
 "ambermaw":{"toe":[Vector3(0,-.148,-.17),Vector3(0,-.137,-.17)],"runs":[2.,5.5],"stride":[.96,2.3],"trot":.19,"top":7.,"duty":[.69,.4],"lift":[.178,.232,.22],"bounce":.085,"pitch":.1,"arch":.085,"gallop":[.46,0.,.56,.09],"steps_round":.75,"sway":.045,"kneels":true}}
# How big each one stands in the world, against the size it was sculpted
const SIZE={"lanternback":1.2,"cinderling":1.7,"ambermaw":1.3,"drape":1.5,"hushcap":1.2}
static var finish:ShaderMaterial
static var painted={}
var eyes=[]
var awake=3.
var species:String
# Goals from the controller. One means fan open, frill flared, curled or standing.
var display:=0.
var damage:=0.
var shown:=0.
# Off the ground, 0 to 1: a leaping Cinderling trails its feet
var air:=0.
# Its frill has been cut away
var shorn:=false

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
  var e=EYES[kind]
  for m in [-1.,1.]:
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
 elif kind=="hushcap" or kind=="cinderling":
  # Only the rear legs carry weight. Reuse the two-link foot solver.
  for s in ["l","r"]:
   var n="h"+s
   var a=at(n+"1")
   var b=at(n+"2")
   var c=at(n+"3")
   var u=Vector2(b.y-a.y,b.z-a.z)
   var v=Vector2(c.y-b.y,c.z-b.z)
   limbs.append({"n":n,"front":false,"root":a,"ankle":c,"la":u.length(),"lb":v.length(),"ua":u.angle(),"ub":v.angle(),"i":index[n+"1"],"j":index[n+"2"],"k":index[n+"3"]})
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
 else:
  var dead=c.state=="dead"
  if dead: open=0.
  pose(dt,0. if dead else c.pace/size,open,c.head.rotation if c.head else Vector3.ZERO,dead)
  if c.head: c.head.position=bones.get_bone_global_pose(index.head).origin*size

# Closed lids are painted behind the eyes, so to shut them the eyes step out of the way
func lids(c,dt):
 awake-=dt
 if awake<-.14: awake=2.2+4.2*fposmod(breath*3.71,1.)
 for e in eyes: e.visible=awake>0. and c.state!="dead"

func grazing(c):
 return 1. if c.state=="eat" or (c.state=="idle" and c.head.rotation.x<-.5) else 0.

func crane(c,dt,graze,run,steady,turn):
 # The long horizontal neck reaches water with a shallower turn than a Fleetling.
 sag=lerpf(sag,graze,1.-exp(-dt*5.))
 bend("neck",steady*.6-sag*.336+.09*run+.021*sin(breath),c.head.rotation.y*.45)
 bend("neck2",steady*.4-sag*.12,c.head.rotation.y*.25)
 bend("head",.19*sag+clampf(c.head.rotation.x,-.26,.42)*(1.-sag),c.head.rotation.y*.3)
 bend("jaw",-jaw*.4)

func features(dt):
 shown=lerpf(shown,clampf(display,0.,1.),1.-exp(-dt*10.))
 if species=="lanternback":
  bones.set_bone_pose_scale(index.fan,Vector3(.22+.78*shown,1.+.017*sin(breath),.38+.62*shown))
  bend("fan",.016*sin(breath*.57),0.,.035*sin(breath*.69))
 elif species=="ambermaw":
  body.set_instance_shader_parameter("cracked",clampf(damage,0.,1.))
 elif species=="cinderling":
  bones.set_bone_pose_scale(index.collar,Vector3.ONE*.02 if shorn else Vector3(.55+.45*shown,.57+.43*shown,1.))
  bend("collar",.58*(1.-shown))
  bend("jawl",-jaw*.63,jaw*.43)
  bend("jawr",-jaw*.63,-jaw*.43)

# Standalone presentation and bipeds. Does not move the character or choose any actions.
func pose(dt,pace=0.,open=0.,look=Vector3.ZERO,dead=false):
 if not dead: breath+=dt*2.2
 jaw=lerpf(jaw,open,1.-exp(-dt*15.))
 features(dt)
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
 var small=species=="cinderling"
 var fold=0. if small else 1.-shown
 var walk=clampf(pace/(.63 if small else 1.4),0.,1.)*(1.-fold)
 var stride=clampf(pace*.19,.26,.56) if small else clampf(pace*.38,.86,1.49)
 phase=fposmod(phase+dt*pace/stride,1.)
 var turn=TAU*phase
 var drop=fold*.6+walk*(.54+.45*cos(2.*turn))*(.024 if small else .082)
 bones.set_bone_pose_position(index.body,at("body")-Vector3.UP*drop)
 bend("chest",-.11*fold+.033*sin(breath)+walk*.045*cos(turn*2.),.11*walk*sin(turn))
 bend("head",look.x-.05*fold,look.y,look.z)
 if small:
  bend("tail1",.036*sin(breath),.16*walk*sin(turn))
  bend("tail2",-.08*walk,.11*walk*sin(turn-.6))
  bend("tail3",.032*sin(breath),.16*walk*sin(turn-1.))
 else:
  bones.set_bone_pose_position(index.chest,at("chest")-at("body")-Vector3.UP*.163*fold)
  bones.set_bone_pose_position(index.neck,at("neck")-at("chest")-Vector3.UP*.22*fold)
  bones.set_bone_pose_scale(index.head,Vector3(1.,1.-.38*fold,1.-.3*fold))
  bones.set_bone_pose_position(index.hood,at("hood")-at("chest")-Vector3.UP*.064*fold)
  bend("hood",-.25*fold,0.,-.274*fold)
  # Folded, a sleeve of bark comes down round the legs and it is a broken stump
  bones.set_bone_pose_scale(index.sleeve,Vector3(.5,.3,.5).lerp(Vector3.ONE,smoothstep(.1,.85,fold)))
  bones.set_bone_pose_scale(index.hood,Vector3(1.+.08*fold,1.,1.))
 for i in 2:
  var l=limbs[i]
  var side="l" if i==0 else "r"
  var k=-1. if i==0 else 1.
  var step=fposmod(phase+.5*i,1.)
  var swing=maxf(0.,(step-.55)/.45)
  var up=sin(PI*swing)*walk
  var dz=(step-smoothstep(0.,1.,swing)-.275)*stride*walk
  var to=l.ankle-l.root+Vector3(k*.035*fold,drop+up*(.054 if small else .21),dz+.124*fold)
  if small: to+=Vector3(0,.07,.1)*air
  reach(l,to,.5*air if small else 0.)
  # Knees fold away inside the bark
  if not small: bones.set_bone_pose_scale(l.i,Vector3.ONE*lerpf(1.,.52,smoothstep(.55,.95,fold)))
  if small:
   bend("f"+side+"1",k*.37*walk*sin(turn)-.16*jaw)
   bend("f"+side+"2",.13*sin(breath)-jaw*.29)
  else:
   # Folded, the arms lie along the ground like roots
   bend("f"+side+"1",(.2 if i==0 else -.2)*fold+k*.35*walk*sin(turn)+.92*jaw*(1.-fold),0.,k*(.04*fold+.27*jaw*(1.-fold)))
   bend("f"+side+"2",(.1 if i==0 else -.15)*fold+.23*jaw*(1.-fold),0.,k*(1.2 if i==0 else 1.14)*fold)
   bend("f"+side+"3",-.4*jaw*(1.-fold),0.,k*.3*fold)
