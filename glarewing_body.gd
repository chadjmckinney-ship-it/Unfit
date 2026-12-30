extends "res://beast.gd"
# How a Glarewing glides, beats, banks, folds and strikes.
# Nothing here moves it through the air or decides anything: whoever owns it moves the node, sets the goals below and
# calls follow(). Its breastbone sits at the node, looking along -Z. The owner only turns the node about the upright: how
# it banks and noses up or down comes from how it is moving.
const MODEL=preload("res://models/glarewing.res")
const SKIN=preload("res://glarewing.gdshader")
const EYE_AT=[Vector3(.0790,-.014,-.548),.030,Vector3(.74,.03,-.67)]
const WHIPS=6
const WHIP_TIP=2.92
static var hide_:ShaderMaterial
# ---- goals ----
# How hard it beats its wings, 0 glides to 1 climbing for its life. Below zero it works that out from how it moves
var effort:=-1.
# Wings folded for a dive, 0 to 1
var stoop:=0.
# Wings thrown up and forward to stop itself, 0 to 1
var flare:=0.
# Feet swung out ahead, 0 to 1, and how far shut its claws are
var talons:=0.
var grip:=0.
# Where it looks: turn, nod
var gaze_:=Vector2.ZERO
# Shot out of the air: wings loose, limbs trailing
var shot:=0.
# Lying on the ground, 0 to 1
var flat:=0.
# ---- how it is now ----
var eyes=[]
var whips=[]
var beat:=0.
var power:=0.
var folded:=0.
var braking:=0.
var legs:=0.
var clench:=0.
var slack:=0.
var laid:=0.
var bank:=0.
var pitch:=0.
var heave:=0.
var look:=Vector2.ZERO
var pace:=0.
var rise:=0.
var awake:=2.
var clock:=0.
# Told at the bottom of every downstroke, with how hard it was: for sound
var stroke=null

func setup(_which="glarewing"):
 kind="glarewing"
 bones=Skeleton3D.new()
 add_child(bones)
 for b in MODEL.get_meta("bones"):
  var i=bones.add_bone(b[0])
  index[b[0]]=i
  var p=Vector3(b[2][0],b[2][1],b[2][2])
  rest.append(p)
  if b[1]>=0: bones.set_bone_parent(i,int(b[1]))
  bones.set_bone_rest(i,Transform3D(Basis(),p-(rest[b[1]] if b[1]>=0 else Vector3.ZERO)))
 bones.reset_bone_poses()
 body=MeshInstance3D.new()
 body.mesh=MODEL
 body.material_override=own()
 body.extra_cull_margin=1.5
 bones.add_child(body)
 body.skin=bones.create_skin_from_rest_transforms()
 body.skeleton=NodePath("..")
 for m in [-1.,1.]:
  var hold=BoneAttachment3D.new()
  bones.add_child(hold)
  hold.bone_name="head"
  var b=MeshInstance3D.new()
  b.mesh=SphereMesh.new()
  b.mesh.radius=EYE_AT[1]
  b.mesh.height=EYE_AT[1]*2.
  b.mesh.radial_segments=28
  b.mesh.rings=14
  b.material_override=gaze("glarewing")
  b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  hold.add_child(b)
  b.transform=Transform3D(Basis.looking_at(Vector3(EYE_AT[2].x*m,EYE_AT[2].y,EYE_AT[2].z)),Vector3(EYE_AT[0].x*m,EYE_AT[0].y,EYE_AT[0].z)-at("head"))
  eyes.append(b)
 for s in ["l","r"]:
  var w={"s":s,"m":-1. if s=="l" else 1.,"line":[],"was":[],"rest":[]}
  for i in WHIPS: w.rest.append(at("t%s%d"%[s,i+1]))
  w.rest.append(Vector3(w.rest[-1].x,w.rest[-1].y,WHIP_TIP))
  whips.append(w)
 clock=fposmod(breath*7.3,40.)
 beat=breath
 settle_down()

# Whips straight out behind, wherever it has just been put
func settle_down():
 last=null
 for w in whips:
  w.line=[]
  w.was=[]
 follow(null,0.,0.)

static func own():
 if hide_: return hide_
 var skin=MODEL.get_meta("skin")
 hide_=ShaderMaterial.new()
 hide_.shader=SKIN
 hide_.set_shader_parameter("paint",ImageTexture.create_from_image(skin[0]))
 hide_.set_shader_parameter("relief",ImageTexture.create_from_image(skin[1]))
 hide_.set_shader_parameter("skins",material(false).get_shader_parameter("skins"))
 return hide_

func skinned(): body.set_instance_shader_parameter("stripped",1.)
func ease_(from,to,rate,dt): return lerpf(from,to,1.-exp(-dt*rate))

# c is the creature this belongs to, or null in a viewer that moves it about itself
func follow(c,dt,open):
 var dead=c!=null and c.state=="dead"
 if not dead: breath+=dt*1.7
 # ---- its own speed, climb and turn, off how the node moved ----
 var here=global_transform if is_inside_tree() else transform
 if last!=null and dt>0.:
  var moved=here.origin-last
  var ahead=-(here.basis.inverse()*moved).z/dt
  speed=ease_(speed,clampf(ahead,-10.,40.),8.,dt)
  rise=ease_(rise,clampf(moved.y/dt,-40.,20.),6.,dt)
  coming=ease_(coming,clampf(angle_difference(faced,here.basis.get_euler().y)/dt,-4.,4.),7.,dt)
 last=here.origin
 faced=here.basis.get_euler().y
 pace=Vector2(speed,rise).length()
 # ---- goals reached gradually ----
 folded=ease_(folded,stoop,5.,dt)
 braking=ease_(braking,flare,7.,dt)
 legs=ease_(legs,maxf(talons,flare*.45),8.,dt)
 clench=ease_(clench,grip,14.,dt)
 slack=ease_(slack,1. if dead else shot,5.,dt)
 laid=ease_(laid,flat,6.,dt)
 var want=effort if effort>=0. else clampf(.10+rise*.16-maxf(0.,speed-9.)*.02+maxf(0.,6.-speed)*.10,0.,1.)
 power=ease_(power,want*(1.-folded)*(1.-slack)*(1.-laid),2.6,dt)
 # ---- the beat ----
 var before=beat
 beat=fposmod(beat+dt*TAU*lerpf(.95,1.75,power),TAU)
 var a=smoothstep(.02,.28,power)*lerpf(.45,1.,power)
 # Halfway down is where it pushes hardest
 if stroke!=null and dt>0. and a>.15 and before<PI and beat>=PI: stroke.call(a)
 clock=fposmod(clock+dt,628.)
 body.set_instance_shader_parameter("clock",clock)
 body.set_instance_shader_parameter("flutter",(.0035+.0007*clampf(pace,0.,26.)+.010*braking)*(1.-laid)*(1.+.8*slack))
 # ---- how the whole of it lies in the air ----
 var turning=clampf(atan(speed*coming/9.8),-1.15,1.15)*(1.-laid)*(1.-slack*.7)
 bank=ease_(bank,turning,4.5,dt)
 var nose=clampf(atan2(rise,maxf(4.,speed)),-1.25,.7)*(.85 if rise<0. else .55)
 pitch=ease_(pitch,(nose+.62*braking)*(1.-laid),5.,dt)
 heave=-.085*a*sin(beat-.35)
 var lies=Basis(Quaternion(Vector3.RIGHT,atan(slope.y)*-1.*laid)*Quaternion(Vector3.BACK,atan(slope.x)*laid))
 bones.transform=Transform3D(lies*Basis.from_euler(Vector3(pitch+.05*a*cos(beat-.35),0.,bank)),Vector3(0.,heave,0.))
 for i in 2: wing(i,a,dt)
 # ---- back, neck and head ----
 var hang=slack*(1.-laid)
 bend("chest",-.06*a*cos(beat-.4)+.10*braking-.20*hang)
 bend("rump",.07*a*cos(beat-.7)-.16*folded*0.+.12*braking-.25*hang)
 look=look.lerp(gaze_*(1.-slack),1.-exp(-dt*6.))
 # It keeps its head level while the rest of it rolls, and looks into its turn
 var level=bones.transform.basis.inverse()*Vector3.UP
 var tip=clampf(atan2(-level.x,level.y),-.75,.75)*(1.-slack)
 var nod=clampf(-(pitch)*.55+.045*a*cos(beat-.35),-.6,.6)*(1.-slack)*(1.-folded*.7)
 var into=clampf(coming*.22,-.45,.45)
 bend("neck",nod*.55+look.y*.5-.35*hang-.10*laid,look.x*.45+into*.5,-tip*0.)
 bend("head",nod*.45+look.y*.5+jaw*.12-.25*hang,look.x*.55+into*.5,tip*.62)
 jaw=ease_(jaw,maxf(open,.30*slack),22. if open<jaw else 14.,dt)
 bend("jaw",-jaw*.55)
 var puff=sin(breath)*.010
 bones.set_bone_pose_scale(index.body,Vector3(1.+puff,1.+puff,1.))
 for i in 2: leg(i,a)
 for w in whips: whip(w,here,dt)
 awake-=dt
 if awake<-.12: awake=2.4+6.*fposmod(breath*3.71,1.)
 for e in eyes: e.visible=not dead and awake>0. and laid<.9

# One wing, joint by joint from the shoulder: up, back, and leading edge up
func wing(i,a,dt):
 var s="l" if i==0 else "r"
 var m=-1. if i==0 else 1.
 var up=[.25,.09,-.27,-.10,-.15,-.17,-.18]
 var back=[0.,0.,0.,0.,0.,0.,0.]
 # The hooks sweep back as well as out, so it is a nose-up turn that hangs them down
 var twist=[.05,.0,-.02,-.02,-.02,.12,.34]
 # The beat runs outward: shoulder, then wrist, then the tips still going up while the arm comes down
 var down=sin(beat)
 var rate=cos(beat)
 var lifted=maxf(0.,rate)
 up[0]+=a*(.62*down+.10)
 up[1]+=a*.20*sin(beat-.35)
 up[2]+=a*(.27*sin(beat-.80)-.08*lifted)
 # The hand gives to the air: it bends up far more on the way down than it droops on the way up
 for j in range(3,7):
  var give=sin(beat-.85-.30*(j-2))
  up[j]+=a*(.19 if give>0. else .075)*give
 twist[0]+=a*(.26*rate)
 twist[2]+=a*.12*cos(beat-.5)
 twist[4]+=a*.10*cos(beat-1.)
 # Drawn in on the way up, spread on the way down
 back[0]-=a*.10*lifted
 back[2]+=a*.34*lifted
 back[3]+=a*.08*lifted
 # A lazy lift and settle while it glides, each wing trimming by itself into the turn
 var trim=(1.-a)*(1.-slack)*(1.-laid)
 up[0]+=trim*(.035*sin(breath*.55+.6*m)-.05*bank*m*0.)
 twist[0]+=trim*(.03*sin(breath*.8+m)-clampf(coming*.10,-.16,.16)*m*-1.)
 for j in range(3,7): up[j]+=trim*.03*sin(breath*1.3+j*.7+m)
 # Folded for the dive: elbows in and forward, wrists shut, tips swept right back
 var f=folded*(1.-slack)
 if f>.001:
  up[0]=lerpf(up[0],.34,f)
  up[1]=lerpf(up[1],-.02,f)
  up[2]=lerpf(up[2],-.26,f)
  for j in range(3,7): up[j]=lerpf(up[j],-.06,f)
  back[0]+=.16*f
  back[1]+=.10*f
  back[2]+=.62*f
  back[3]+=.24*f
  back[4]+=.10*f
 # Braking: the whole wing stood on its edge against the air, tips forward
 var b=braking
 up[0]+=.22*b
 twist[0]+=.42*b
 back[0]-=.22*b
 back[2]-=.10*b
 for j in range(3,7): up[j]+=.10*b
 # Shot: blown up and back as it drops, then slumped over the ground
 var h=slack*(1.-laid)
 if h>.001:
  up[0]=lerpf(up[0],.85+.10*sin(clock*9.+m*2.),h)
  up[2]=lerpf(up[2],.15+.12*sin(clock*11.+m),h)
  for j in range(3,7): up[j]=lerpf(up[j],.14+.08*sin(clock*14.+j+m*3.),h)
  back[2]+=.30*h
 if laid>.001:
  var g=[-.05,-.10,-.16,.10,.07,.06,.05]
  for j in 7:
   up[j]=lerpf(up[j],g[j],laid)
   twist[j]*=1.-laid
  back[0]=lerpf(back[0],.12+.10*m,laid)
  back[2]=lerpf(back[2],.34-.12*m,laid)
 for j in 7: bones.set_bone_pose_rotation(index["w%s%d"%[s,j+1]],Quaternion(Vector3.UP,-back[j]*m)*Quaternion(Vector3.BACK,up[j]*m)*Quaternion(Vector3.RIGHT,twist[j]))

func leg(i,a):
 var s="l" if i==0 else "r"
 var m=-1. if i==0 else 1.
 var k=legs*(1.-laid)
 # Trails a little more the faster it goes; swings with the beat
 var trail=smoothstep(5.,18.,pace)*.40*(1.-k)*(1.-slack)
 var sway=.06*a*sin(beat-1.2+.3*m)+.03*sin(breath*.7+m)
 var hang=slack*(1.-laid)
 bend("h%s1"%s,-trail+sway+(.92+maxf(0.,-pitch))*k-.30*hang-.98*laid,-.10*k*m,.06*k*m)
 bend("h%s2"%s,-trail*.5+.60*k-.30*hang*sin(clock*7.+m)-.02*laid)
 bend("h%s3"%s,.10*k-trail*.4+.06*laid,0.,0.)
 var open=k*(1.-clench)
 bend("h%s4"%s,.15*k+trail*.3-.25*clench*k)
 var easy=.05*sin(breath*.9+m)
 bend("h%s5"%s,easy+.62*open-.85*clench-.25*hang)
 bend("h%s6"%s,-easy-.55*open+.80*clench+.20*hang)

# Each whip is a chain that trails in the air it flies through
func whip(w,here:Transform3D,dt):
 var root=bones.transform*bones.get_bone_global_pose(index.rump)
 var turn=root.basis.get_rotation_quaternion()
 var off=at("rump")
 var n=WHIPS
 if w.line.is_empty():
  for i in n+1: w.line.append(here*(root*(w.rest[i]-off)))
  w.was=w.line.duplicate()
 w.line[0]=here*(root*(w.rest[0]-off))
 var hang=here.affine_inverse()
 # Which way the ground it lies on faces, seen from here
 var lies_=Vector3(-slope.x,1.,-slope.y).normalized()
 # Streams out along the air going past
 var wind=(hang.basis*(-(Vector3(0.,rise,0.))+here.basis.z.normalized()*maxf(speed,0.))).normalized()*clampf(pace/9.,0.,1.)
 var q=turn
 for i in n:
  var want=w.rest[i+1]-w.rest[i]
  var long=want.length()
  var from=hang*w.line[i]
  var straight=(q*want).normalized()
  var aim=(straight+wind*.55*(1.-laid)+Vector3(0.,-.10-.5*slack,0.)*(1.-clampf(pace/14.,0.,.85))).normalized()
  # A slow snake down its length, wider toward the tip
  var snake=(.030+.020*i)*(1.-laid)*(1.-.5*slack)
  aim=Quaternion(Vector3.UP,snake*sin(clock*3.1-i*.8+w.m*.9))*Quaternion(Vector3.RIGHT,snake*.8*sin(clock*2.3-i*.7+w.m*1.7))*aim
  if dt>0.:
   var p=w.line[i+1]
   var went=p-w.was[i+1]
   w.was[i+1]=p
   if went.length()<2.: p+=went*exp(-dt*9.)
   var to=from+aim*long
   var r=(hang*p).lerp(to,1.-exp(-dt*(13.-1.4*i)))
   var way_=(r-from).normalized()
   var bent=straight.angle_to(way_)
   var most=.30+.05*i
   if bent>most:
    var round_=straight.cross(way_)
    way_=straight.rotated(round_.normalized() if round_.length()>.001 else Vector3.UP,most)
   var end_=from+way_*long
   # Down on the ground nothing may hang through it, from the moment it lands
   if flat>.5:
    var floor_=-.17-(lies_.x*end_.x+lies_.z*end_.z)/lies_.y
    if end_.y<floor_:
     end_.y=floor_
     end_=from+(end_-from).normalized()*long
   w.line[i+1]=here*end_
  var got=(hang*w.line[i+1]-from).normalized()
  var now=Quaternion(straight,got)*q if straight.dot(got)>-.999 else q
  bones.set_bone_pose_rotation(index["t%s%d"%[w.s,i+1]],q.inverse()*now)
  q=now
