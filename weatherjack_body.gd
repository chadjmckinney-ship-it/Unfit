extends "res://beast.gd"
# How a Weatherjack stands, hops, listens and folds its ears away. Everything here is in game metres, and nothing here
# moves it about or decides anything: whoever owns it sets the goals below and calls follow().
const MODEL=preload("res://models/weatherjack.res")
const SKIN=preload("res://weatherjack.gdshader")
const FUR=preload("res://weatherjack_fur.gdshader")
const EYE_AT=[Vector3(.0339,.492,-.1158),.0154,Vector3(.76,.10,-.64)]
# How many layers its coat is drawn in, and how long the fur is at its longest
const LAYERS=9
const LONG=.0150
# Hertz of each ear's spring, and how much it overshoots
const SNAP=26.
static var hide:ShaderMaterial
# ---- goals ----
# Which way each ear listens, left then right: a turn from straight ahead (left is positive), and how far up
var hear=[Vector2(.75,.1),Vector2(-.75,.1)]
# Ears flat against its neck, 0 to 1
var flat:=0.
# Drawn up tall to look, 0 to 1. Crouched is below 0
var tall:=0.
# Nose down, picking at the ground, 0 to 1. Then sat up with it, eating
var forage:=0.
var nibble:=0.
# Static in the air: hair on end and light in its ears
var charge:=0.
# Where its head points: turn, nod
var gaze_:=Vector2.ZERO
# Asleep or being petted
var doze:=false
# ---- how it is now ----
var eyes=[]
var legs=[]
var ear=[]
var airborne:=0.
var pitch:=0.
var up:=0.
var shut:=0.
var bowed:=0.
var eat:=0.
var bristle:=0.
var look:=Vector2.ZERO
var tilt_:=0.
var tilt_to:=0.
var next_tilt:=0.
var next_ear=[0.,.4]
var next_sniff:=0.
var sniff:=0.
var awake:=2.
var swing:=Vector2.ZERO
var tail_=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var landed:=0

func setup(_which="weatherjack"):
 kind="weatherjack"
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
 body.extra_cull_margin=.4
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
  b.mesh.radial_segments=24
  b.mesh.rings=12
  b.material_override=gaze("weatherjack")
  b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  hold.add_child(b)
  b.transform=Transform3D(Basis.looking_at(Vector3(EYE_AT[2].x*m,EYE_AT[2].y,EYE_AT[2].z)),Vector3(EYE_AT[0].x*m,EYE_AT[0].y,EYE_AT[0].z)-at("head"))
  eyes.append(b)
 for s in ["l","r"]:
  var a=at("h%s1"%s)
  var b=at("h%s2"%s)
  var c=at("h%s3"%s)
  var d=at("h%s4"%s)
  legs.append({"s":s,"hip":a,"heel":d,"ball":Vector3(d.x,0.,-.098),"la":flat2(b-a).length(),"lb":flat2(c-b).length(),"lc":flat2(d-c).length(),
   "ua":flat2(b-a).angle(),"ub":flat2(c-b).angle(),"uc":flat2(d-c).angle(),"far":flat2(d-a).length(),"near":flat2(c-a).length(),
   "i":index["h%s1"%s],"j":index["h%s2"%s],"k":index["h%s3"%s],"t":index["h%s4"%s]})
  ear.append({"at":Vector2.ZERO,"go":Vector2.ZERO,"fold":0.,"rush":0.})
 follow(null,0.,0.)

static func flat2(v): return Vector2(v.y,v.z)

static func own():
 if hide: return hide
 var skin=MODEL.get_meta("skin")
 var paint=ImageTexture.create_from_image(skin[0])
 hide=ShaderMaterial.new()
 hide.shader=SKIN
 hide.set_shader_parameter("paint",paint)
 hide.set_shader_parameter("relief",ImageTexture.create_from_image(skin[1]))
 hide.set_shader_parameter("skins",material(false).get_shader_parameter("skins"))
 var hairs=ImageTexture.create_from_image(strands())
 var last_=hide
 for i in LAYERS:
  var m=ShaderMaterial.new()
  m.shader=FUR
  m.set_shader_parameter("paint",paint)
  m.set_shader_parameter("strands",hairs)
  m.set_shader_parameter("up",(i+1.)/LAYERS)
  m.set_shader_parameter("reach",LONG)
  # A tile of strands covers three centimetres of animal
  m.set_shader_parameter("fine",1./(MODEL.get_meta("metre")*.030))
  last_.next_pass=m
  last_=m
 return hide

# A patch of hairs seen end on, that repeats: how tall each is where you look, how the locks fall, and a shade of its own
static func strands():
 var n=256
 var r=RandomNumberGenerator.new()
 r.seed=11
 var tall_=PackedFloat32Array()
 var tone=PackedFloat32Array()
 tall_.resize(n*n)
 tone.resize(n*n)
 tone.fill(.5)
 var rows=26
 var cell=float(n)/rows
 for i in rows*rows:
  var x=(i%rows+r.randf_range(.12,.88))*cell
  var y=(i/rows+r.randf_range(.12,.88))*cell
  var wide=cell*r.randf_range(.62,.85)
  var high=r.randf_range(.66,1.)
  var shade_=r.randf()
  for dy in range(-ceili(wide),ceili(wide)+1):
   for dx in range(-ceili(wide),ceili(wide)+1):
    var d=Vector2(dx+floorf(x)-x,dy+floorf(y)-y).length()/wide
    if d>=1.: continue
    var k=posmod(int(x)+dx,n)+posmod(int(y)+dy,n)*n
    var h=high*(1.-pow(d,1.25))
    if h>tall_[k]:
     tall_[k]=h
     tone[k]=shade_
 var noise=FastNoiseLite.new()
 noise.seed=5
 noise.frequency=.028
 var locks=noise.get_seamless_image(n,n)
 var im=Image.create(n,n,false,Image.FORMAT_RGB8)
 for y in n:
  for x in n: im.set_pixel(x,y,Color(tall_[x+y*n],locks.get_pixel(x,y).r,tone[x+y*n]))
 im.generate_mipmaps()
 return im

func skinned(): body.set_instance_shader_parameter("stripped",1.)

func ease_(from,to,rate,dt): return lerpf(from,to,1.-exp(-dt*rate))

# c is the creature this belongs to, or null in a viewer that sets speed itself
func follow(c,dt,open):
 var dead=c!=null and c.state=="dead"
 if not dead: breath+=dt*2.6
 var pace=speed
 if c!=null:
  pace=0. if dead else c.pace
  var now=c.global_rotation.y
  if faced!=null and dt>0.: coming=ease_(coming,clampf(angle_difference(faced,now)/dt,-7.,7.),10.,dt)
  faced=now
  # Turning on the spot takes little hops too
  speed=ease_(speed,maxf(pace,absf(coming)*.09),12.,dt)
 jaw=open
 going=ease_(going,1. if speed>.10 else 0.,14.,dt)
 var run=smoothstep(.9,4.2,speed)*going
 # ---- the hop ----
 var long=lerpf(.24,1.30,smoothstep(.2,4.5,speed))+maxf(0.,speed-4.5)*.13
 var duty=lerpf(.56,.30,run)
 var was=phase
 phase=fposmod(phase+speed*dt/long,1.)
 if was<=1. and phase<was and going>.5: landed+=1
 var high=lerpf(.030,.105,run)
 var fly=(phase-duty)/(1.-duty)
 airborne=clampf(fly*(1.-fly)*4.,0.,1.) if phase>duty else 0.
 var rise=high*4.*fly*(1.-fly) if phase>duty else -high*duty/(1.-duty)*sin(PI*phase/duty)*lerpf(1.2,1.5,run)
 # Drawn up or hunkered down, nose to the ground, or sat back eating
 up=ease_(up,tall*(1.-going),9.,dt)
 bowed=ease_(bowed,forage*(1.-going),6.,dt)
 eat=ease_(eat,nibble*(1.-going)*(1.-forage),7.,dt)
 shut=ease_(shut,flat,15.,dt)
 bristle=ease_(bristle,charge,5.,dt)
 var pick_=sin(breath*5.3)*bowed
 var lean=-.16*going-.52*run+.10*up-1.02*bowed-.20*maxf(0.,-up)+.12*eat
 pitch=ease_(pitch,lean,12.,dt)
 var rock=going*(.05+.10*run)*cos(TAU*(phase-duty*.5))
 var hips=Vector3(0.,rise*going+.030*maxf(0.,up)-.062*maxf(0.,-up)-.052*bowed+.040*run-.012*eat+.0010*sin(breath),.030*bowed-.012*up+.010*eat)
 hips.y+=slope.y*0.
 bones.set_bone_pose_position(index.body,at("body")+hips)
 var tip=pitch+rock
 bend("body",tip)
 var puff=sin(breath)*.018
 bones.set_bone_pose_scale(index.chest,Vector3(1.+puff,1.+puff*.4,1.+puff))
 for n in ["neck","fl1","fr1"]: bones.set_bone_pose_scale(index[n],Vector3(1./(1.+puff),1./(1.+puff*.4),1./(1.+puff)))
 var arch=-.16*run+.10*up-.30*bowed-.6*rock+.10*eat
 bend("chest",arch,-coming*.02)
 # ---- head ----
 next_tilt-=dt
 if next_tilt<0.:
  next_tilt=.5+2.2*fposmod(breath*3.17,1.)
  tilt_to=(fposmod(breath*7.31,1.)-.5)*.62*(1.-run)
 tilt_=ease_(tilt_,tilt_to*(1.-shut)*(0. if dead else 1.),13.,dt)
 look=look.lerp(gaze_,1.-exp(-dt*11.))
 next_sniff-=dt
 if next_sniff<0.:
  next_sniff=.8+1.8*fposmod(breath*5.71,1.)
  sniff=1.
 sniff=maxf(0.,sniff-dt*1.7)
 var carry=tip+arch
 # Its head stays level while the rest of it bounces
 bend("neck",-carry*.42*(1.-bowed)-.30*shut-.16*bowed-.05*up,look.x*.42)
 bend("head",-carry*.50*(1.-bowed)+look.y+.22*bowed+.16*shut+.05*pick_,look.x*.58,tilt_)
 var twitch=sin(breath*19.)*sniff*.10+sin(breath*13.)*eat*.10+sin(breath*9.)*bowed*.05
 bend("nose",twitch)
 # ---- ears ----
 for i in 2:
  var e=ear[i]
  var m=-1. if i==0 else 1.
  next_ear[i]-=dt
  if next_ear[i]<0.:
   next_ear[i]=.35+1.9*fposmod(breath*(4.1+i*1.7),1.)
   e.stray=Vector2((fposmod(breath*(6.3+i),1.)-.5)*.75,(fposmod(breath*(9.1+i),1.)-.5)*.30)
  # Rest is hollow side out and forward, so a listening ear turns from there. Back over its shoulder is as far as it goes
  var want=Vector2(clampf(hear[i].x+m*.75,-1.15,1.15),clampf(hear[i].y,-.5,.6))+e.get("stray",Vector2.ZERO)*(1.-charge)*(1.-shut)
  e.go+=((want-e.at)*SNAP*SNAP*.32-e.go*SNAP*.62)*minf(dt,.03)
  e.at+=e.go*minf(dt,.03)
  e.rush+=((shut-e.fold)*420.-e.rush*27.)*minf(dt,.03)
  e.fold+=e.rush*minf(dt,.03)
  var s="l" if i==0 else "r"
  var u=Vector3(m*.60,.05,.70).normalized()
  var open_=1.-clampf(e.fold,0.,1.)
  var q=Quaternion(Vector3.UP,e.at.x*open_)*Quaternion(Vector3(cos(e.at.x),0.,0.).normalized(),e.at.y*open_*.8)
  # Laid back, it lies down along the side of its neck
  var along=Quaternion(u,Vector3(m*.24,-.70,.67).normalized())
  q=Quaternion().slerp(along,clampf(e.fold,-.1,1.15))*q
  # Air drags them back on every bound
  q=Quaternion(Vector3.RIGHT,(-.30*run-.22*rise*9.*going)*open_)*q
  bones.set_bone_pose_rotation(index["ear"+s],q)
  var flap=.05*sin(breath*1.3+i)*open_-e.go.x*.018*m+going*.16*sin(TAU*phase-1.)
  bones.set_bone_pose_rotation(index["ear%st"%s],Quaternion(u,m*(-1.02*e.fold-flap)))
  bones.set_bone_pose_rotation(index["ear%sb"%s],Quaternion(u,m*(.96*e.fold+flap)))
  bones.set_bone_pose_rotation(index["ear%so"%s],Quaternion(Vector3.UP,m*(.18*e.fold)-e.go.x*.020))
 # ---- tail: lies on the sand when it stands, flies out behind when it runs ----
 # At rest the root slopes to wherever the rest of it can lie flat
 var t1=at("tail1")
 var t2=at("tail2")
 var long_=flat2(t2-t1).length()
 var from=(bones.get_bone_global_pose(index.body)*(t1-at("body"))).y
 var a_=asin(clampf((from-t2.y)/long_,-.9,.98))-asin((t1.y-t2.y)/long_)
 var still=1.-going
 var lift=[(a_-tip-atan(slope.y))*still,-a_*still,0.]
 # Running, it streams out and whips down as he comes up
 lift[0]+=going*(.30-.06*run)+.20*run*sin(TAU*phase-.4)-.10*going*(1.-run)*cos(TAU*phase)
 lift[1]+=-.22*going+.28*run*sin(TAU*phase-1.3)-.10*going*(1.-run)*cos(TAU*phase-.8)
 lift[2]+=-.12*going+.34*run*sin(TAU*phase-2.2)-.12*going*(1.-run)*cos(TAU*phase-1.6)
 var sweep=-clampf(coming*.10,-.4,.4)
 var lazy=(1.-going)*(0. if dead else 1.)
 for i in 3:
  tail_[i]=tail_[i].lerp(Vector2(lift[i],sweep*(1.+.4*i)+lazy*(.05+.05*i)*sin(breath*.37-i*.8)),1.-exp(-dt*(16.-3.*i)))
  bend("tail%d"%(i+1),tail_[i].x,tail_[i].y)
 if dead: return limp(dt)
 # ---- legs ----
 var pelvis=bones.get_bone_global_pose(index.body)
 var reach_=duty*long
 for i in 2:
  var l=legs[i]
  # One foot lands a hair before the other
  var p=fposmod(phase+(.035 if i==0 else -.035)*going,1.)
  var along=0.
  var clear=0.
  var heel=0.
  if p<duty:
   var k=p/duty
   along=(k-.5)*reach_
   # It lands on the flat of its long foot and leaves off the toes
   heel=-smoothstep(.45,1.,k)*lerpf(.45,1.05,run)
  else:
   var v=(p-duty)/(1.-duty)
   along=lerpf(.5,-.5,smoothstep(0.,1.,v))*reach_
   clear=sin(PI*v)*lerpf(.030,.085,run)
   heel=lerpf(-lerpf(.45,1.05,run),.26,smoothstep(0.,.72,v))*(1.-smoothstep(.86,1.,v))
  var ball_=l.ball+Vector3(0.,clear+rise*smoothstep(0.,.25,fly)*(1.-smoothstep(.75,1.,fly))*(1. if phase>duty else 0.)*.75,along+.02*run)*going
  ball_.y+=ball_.x*slope.x+ball_.z*slope.y
  plant(l,pelvis,ball_,heel*going-.10*maxf(0.,up),tip)
 # ---- arms: folded on its chest, tucked hard at a run, busy when it eats ----
 for i in 2:
  var s="l" if i==0 else "r"
  var m=-1. if i==0 else 1.
  var wash=sin(breath*6.+i*.9)
  bend("f%s1"%s,-.30*run+.75*bowed+.22*wash*bowed+.42*eat+.10*sin(breath*.7+i),0.,m*(.05*bowed-.06*eat))
  bend("f%s2"%s,.42*run-.35*bowed+.25*wash*bowed+.55*eat+.05*sin(breath*12.)*eat)
  bend("f%s3"%s,-.45*run+.35*bowed-.15*eat+.14*sin(breath*1.1+i*2.)*maxf(0.,sin(breath*.31+i)),0.,0.)
 # ---- eyes ----
 awake-=dt
 if awake<-.13: awake=1.6+4.*fposmod(breath*3.71,1.)
 for e in eyes: e.visible=awake>0. and not doze and shut<.96
 body.set_instance_shader_parameter("charge",bristle)

# Puts the ball of a foot at a spot with the heel raised, and works back up through the ankle, the hock and the knee.
# All of it swings in one plane, so angles add up
func plant(l,pelvis:Transform3D,ball_:Vector3,heel_up,tip):
 var root=flat2(pelvis*(l.hip-at("body")))
 var foot=Quaternion(Vector3.RIGHT,heel_up+atan(slope.y)*-1.)
 var heel=flat2(ball_+foot*(l.heel-l.ball))
 var way_=heel-root
 var h=way_.length()
 # The more it straightens, the more every joint shares it
 var near_=clampf(l.near*pow(h/l.far,1.15),l.near*.42,(l.la+l.lb)*.985)
 var full=near_+l.lc
 if h>full*.995:
  heel=root+way_*(full*.995/h)
  h=full*.995
  way_=heel-root
 var a=acos(clampf((h*h+l.lc*l.lc-near_*near_)/(2.*h*l.lc),-1.,1.))
 # The hock sits behind the line from hip to heel
 var hock=heel-way_.normalized().rotated(-a)*l.lc
 if hock.y<(heel-way_.normalized().rotated(a)*l.lc).y: hock=heel-way_.normalized().rotated(a)*l.lc
 var to=hock-root
 var d=to.length()
 var b=acos(clampf((l.la*l.la+d*d-l.lb*l.lb)/(2.*l.la*d),-1.,1.))
 var knee=root+to.normalized().rotated(b)*l.la
 var other=root+to.normalized().rotated(-b)*l.la
 if other.y<knee.y: knee=other
 # Turning about X takes Y toward Z, which in this plane is the plain way round
 var one=wrapf((knee-root).angle()-l.ua,-PI,PI)
 var two=wrapf((hock-knee).angle()-l.ub,-PI,PI)
 var three=wrapf((heel-hock).angle()-l.uc,-PI,PI)
 bones.set_bone_pose_rotation(l.i,Quaternion(Vector3.RIGHT,one-tip))
 bones.set_bone_pose_rotation(l.j,Quaternion(Vector3.RIGHT,two-one))
 bones.set_bone_pose_rotation(l.k,Quaternion(Vector3.RIGHT,three-two))
 bones.set_bone_pose_rotation(l.t,Quaternion(Vector3.RIGHT,foot.get_euler().x-three))

func limp(dt):
 var k=1.-exp(-dt*8.)
 for l in legs:
  for q in [[l.i,.5],[l.j,-.5],[l.k,.4],[l.t,-.5]]: bones.set_bone_pose_rotation(q[0],bones.get_bone_pose_rotation(q[0]).slerp(Quaternion(Vector3.RIGHT,q[1]),k))
