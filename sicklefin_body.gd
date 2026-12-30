extends "res://beast.gd"
# How a Sicklefin lies under the sand, bursts out of it, hauls itself about on its hands and dives again.
# Nothing here moves it across the ground or decides anything: whoever owns it moves the node, sets the goals below
# and calls follow(). Its shoulders sit at the node, on the ground, looking along -Z.
const MODEL=preload("res://models/sicklefin.res")
const SKIN=preload("res://sicklefin.gdshader")
const EYE_AT=[Vector3(.262,.822,-.880),.056,Vector3(.70,.10,-.70)]
# Half as big again as its drawing, so the sail stands nearly a metre out of the sand (Chad, 2026-12-28). Every length in
# here is in the drawing's own metres; only this turns them into the game's
const SIZE=1.5
# How far down it lies with only its sail out, and with nothing showing at all
# How sharply one link can turn from the one ahead
const BEND=[.50,.42,.36,.32,.30,.28]
const HIDDEN=1.06
const GONE=2.05
# Its back half is a chain that trails after its shoulders: where each link starts, and the last one's tip
const LINKS=["body","tail1","tail2","tail3","tail4","tail5"]
const TIP=Vector3(0.,.198,3.045)
static var hide_:ShaderMaterial
# ---- goals ----
# 0 lies on the sand, 1 only its sail shows, 2 right under
var under:=1.
# How far through a lunge or a dive it is, 0 to 1, or less than 0 for neither. The owner carries it along meanwhile
var lunge:=-1.
var dive:=-1.
# Where it looks: turn, nod
var gaze_:=Vector2.ZERO
# Up on its hands, chest off the sand, 0 to 1
var rear:=0.
# Worn out: sags, mouth open, sides heaving
var spent:=0.
# Sand still on it, 0 to 1. Fills by itself while it is under and runs off while it is out
var dusty:=1.
# ---- how it is now ----
var eyes=[]
var arms=[]
var chain=[]
var before=[]
var down:=HIDDEN
var nose:=0.
var lift:=0.
var roll:=0.
var look:=Vector2.ZERO
var wave:=0.
var awake:=2.
var shut:=0.
var heave:=0.
var pull:=0.
var gone_by:=0.
# Told when a hand comes down, with where: for sand and sound
var stepped=null

func setup(_which="sicklefin"):
 kind="sicklefin"
 bones=Skeleton3D.new()
 bones.scale=Vector3.ONE*SIZE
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
 body.extra_cull_margin=2.5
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
  b.mesh.radial_segments=32
  b.mesh.rings=16
  b.material_override=gaze("sicklefin")
  b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  hold.add_child(b)
  b.transform=Transform3D(Basis.looking_at(Vector3(EYE_AT[2].x*m,EYE_AT[2].y,EYE_AT[2].z)),Vector3(EYE_AT[0].x*m,EYE_AT[0].y,EYE_AT[0].z)-at("head"))
  eyes.append(b)
 for i in 2:
  var s="l" if i==0 else "r"
  var a=at("f%s1"%s)
  var b=at("f%s2"%s)
  var c=at("f%s3"%s)
  arms.append({"s":s,"m":-1. if i==0 else 1.,"root":a,"up":b-a,"low":c-b,"wrist":c,"one":index["f%s1"%s],"two":index["f%s2"%s],"hand":index["f%s3"%s],"toes":index["f%s4"%s],
   "held":null,"turn":0.,"from":Vector3.ZERO,"from_turn":0.,"step":1.,"at":c,"face":Quaternion(),"curl":0.,"load":0.})
 settle_down()

# Straight out behind, wherever it has just been put
func settle_down():
 chain=[]
 before=[]
 follow(null,0.,0.)

static func own():
 if hide_: return hide_
 var skin=MODEL.get_meta("skin")
 hide_=ShaderMaterial.new()
 hide_.shader=SKIN
 hide_.set_shader_parameter("paint",ImageTexture.create_from_image(skin[0]))
 hide_.set_shader_parameter("relief",ImageTexture.create_from_image(skin[1]))
 # The Copper Dunes, as flats_ground.gdshaderinc paints them
 hide_.set_shader_parameter("sand",Color(.40,.088,.040).linear_to_srgb())
 hide_.set_shader_parameter("skins",material(false).get_shader_parameter("skins"))
 return hide_

func skinned(): body.set_instance_shader_parameter("stripped",1.)

func ease_(from,to,rate,dt): return lerpf(from,to,1.-exp(-dt*rate))
static func curve(p,keys):
 # A smooth line through [when, how much] pairs
 for i in range(1,keys.size()):
  if p<=keys[i][0]: return lerpf(keys[i-1][1],keys[i][1],smoothstep(keys[i-1][0],keys[i][0],p))
 return keys[-1][1]
# How high the ground is under a spot given in its own metres, taken as a slope
func earth(p): return p.x*slope.x+p.z*slope.y
func joint(i): return at("chest") if i==0 else at(LINKS[i])
func middle(i): return TIP if i==LINKS.size()-1 else joint(i+1)

# c is the creature this belongs to, or null in a viewer that moves it about itself
func follow(c,dt,open):
 var dead=c!=null and c.state=="dead"
 if not dead: breath+=dt*(1.5+2.6*spent)
 # Its own speed and turning, off how the node moved
 var here=(global_transform if is_inside_tree() else transform)*Transform3D(Basis.from_scale(Vector3.ONE*SIZE),Vector3.ZERO)
 if last!=null and dt>0.:
  var moved=here.basis.inverse()*(here.origin-last)
  speed=ease_(speed,clampf(-moved.z/dt,-8.,14.),14.,dt)
  coming=ease_(coming,clampf(angle_difference(faced,here.basis.get_euler().y)/dt,-6.,6.),12.,dt)
 last=here.origin
 faced=here.basis.get_euler().y
 gone_by+=absf(speed)*dt
 var lunging=lunge>=0.
 var diving=dive>=0.
 # ---- how high its shoulders are and which way its nose points ----
 var level=under*HIDDEN if under<=1. else lerpf(HIDDEN,GONE,under-1.)
 if lunging:
  down=-curve(lunge,[[0.,-HIDDEN],[.10,-.98],[.36,.46],[.50,.52],[.66,.20],[.76,-.10],[.86,.02],[1.,0.]])
  nose=curve(lunge,[[0.,0.],[.14,.62],[.34,.42],[.52,-.02],[.68,-.30],[.78,-.04],[.88,.05],[1.,0.]])
 elif diving:
  down=-curve(dive,[[0.,0.],[.22,.20],[.46,.04],[.80,-.98],[1.,-HIDDEN]])
  nose=curve(dive,[[0.,0.],[.20,.26],[.46,-.50],[.72,-.52],[1.,0.]])
 else:
  down=ease_(down,level,2.6,dt)
  nose=ease_(nose,0.,5.,dt)
 var buried=smoothstep(.45,.95,down)
 var out_=1.-buried
 dusty=clampf(dusty+dt*(1.6*buried-(.30 if dusty>.35 else .035)*out_*(1.6 if lunging else 1.)),0.,1.) if dt>0. else dusty
 body.set_instance_shader_parameter("dusty",dusty)
 # ---- hands ----
 # Where each would like to be: planted either side, swept back along its flanks, or thrown out ahead
 var push=0.
 for i in 2: push=maxf(push,arms[i].load)
 heave=ease_(heave,push,9.,dt)
 pull=ease_(pull,rear,5.,dt)
 var puff=sin(breath)*(.016+.030*spent)
 var bob=(.075*heave+.20*pull)*out_*(0. if lunging or diving else 1.)-.05*spent*out_
 var chest=Transform3D(Basis.from_euler(Vector3(nose+(.07*heave+.24*pull-.05*spent)*out_+.012*sin(breath*.5),0.,roll)),Vector3.ZERO)
 # Leans the way it is being hauled
 roll=ease_(roll,clampf(coming*.10,-.16,.16)*out_-.05*(arms[1].load-arms[0].load)*out_,7.,dt)
 # It swings about its shoulders, which stay over the node
 var pivot=Vector3(0.,.44,0.)
 var tilt_=Basis(Quaternion(Vector3.RIGHT,atan(slope.y)*-1.)*Quaternion(Vector3.BACK,atan(slope.x)))
 chest=Transform3D(tilt_,Vector3.ZERO)*Transform3D(chest.basis,pivot+Vector3(0.,-down+bob,0.)-chest.basis*pivot)
 # ---- its back half trails after ----
 trail(here,chest,dt,buried,dead,lunging or diving)
 # ---- head ----
 look=look.lerp(gaze_*out_,1.-exp(-dt*7.))
 var sway=sin(breath*.43)*.05*out_*(1.-spent)
 jaw=ease_(jaw,maxf(open,.28*spent),22. if open<jaw else 13.,dt)
 var held=-(nose*.45+.06*heave*out_+.20*pull*out_)
 bend("neck",held*.5+look.y*.45-.10*spent*out_,look.x*.5+sway-coming*.05,0.)
 bend("head",held*.4+look.y*.55+jaw*.20,look.x*.5+sway,0.)
 bend("jaw",-jaw*.62)
 # The sail gives a little, and shivers when it hits
 var gust=.012*sin(breath*1.1)+.010*sin(breath*2.7+1.)
 bend("fin",-.02*nose,0.,gust-roll*.35-coming*.012)
 bend("fint",0.,0.,gust*2.2-roll*.5-coming*.030)
 bones.set_bone_pose_scale(index.chest,Vector3(1.+puff,1.+puff*.7,1.))
 for n in ["neck","fin","fl1","fr1"]: bones.set_bone_pose_scale(index[n],Vector3(1./(1.+puff),1./(1.+puff*.7),1.))
 for i in 2: arm(i,here,chest,dt,buried,dead)
 awake-=dt
 if awake<-.16: awake=2.2+5.*fposmod(breath*3.71,1.)
 # It dives with its eyes shut
 for e in eyes: e.visible=not dead and awake>0. and buried<.6 and not (diving and dive>.40)

# Every link is pulled along by the one ahead, wants to lie straight behind it, and rests on the sand or lies under it
func trail(here:Transform3D,chest:Transform3D,dt,buried,dead,flung):
 var n=LINKS.size()
 var root=chest*at("chest")
 if chain.is_empty():
  for i in n+1: chain.append(here*(root+(joint(i) if i<n else TIP)-at("chest")))
  before=chain.duplicate()
 wave=fposmod(wave+dt*(1.1+1.7*absf(speed)),TAU)
 chain[0]=here*root
 var up=here.basis.y.normalized()
 var hang=here.affine_inverse()
 var turn=chest.basis.get_rotation_quaternion()
 var turns=[]
 for i in n:
  var want=middle(i)-joint(i)
  var long=want.length()
  # A swimming wave that grows toward the tip: broad under the sand, a lazy drag on top of it
  var swim=(.035+.030*i)*clampf(absf(speed)*.55,0.,1.)*(.5+.5*buried)+(.010+.012*i)*(0. if dead else 1.)*(1.-buried)*(1.-minf(1.,absf(speed)))
  var aim=turn*Quaternion(Vector3.UP,swim*sin(wave-i*.85)*(0. if dead else 1.))*want
  if dt>0.:
   # Carries on the way it was going, which is what cracks it like a whip when he lands
   var p=chain[i+1]
   var went=(p-before[i+1])
   before[i+1]=p
   if went.length()<.6: p+=went*exp(-dt*(6. if flung else 11.))
   var q=hang*p
   # Pulled toward lying straight, more firmly near the body
   var straight=chain_local(hang,chain[i])+aim
   q=q.lerp(straight,1.-exp(-dt*(9.-1.1*i)*(1.6 if buried>.5 else 1.)))
   # Rests at its own height above the sand, or keeps his depth below it
   var lies=earth(q)+(middle(i).y)-down*buried
   if buried>.02: q.y=lerpf(q.y,lies,1.-exp(-dt*(3.6-.35*i)))
   elif q.y>lies: q.y=maxf(lies,q.y-dt*(1.2+2.4*(q.y-lies)))
   else: q.y=lerpf(q.y,lies,1.-exp(-dt*(4.2-.4*i)))
   var a=chain_local(hang,chain[i])
   var way_=(q-a).normalized()
   var plain_=(turn*want).normalized()
   var off=plain_.angle_to(way_)
   if off>BEND[i]:
    var round_=plain_.cross(way_)
    way_=plain_.rotated(round_.normalized() if round_.length()>.001 else Vector3.UP,BEND[i])
   chain[i+1]=here*(a+way_*long)
  var got=(chain_local(hang,chain[i+1])-chain_local(hang,chain[i])).normalized()
  turn=Quaternion((turn*want).normalized(),got)*turn
  turns.append(turn)
 # The root bone is the first link, and the chest hangs off it
 var one=turns[0]
 var from=root+one*(at("body")-at("chest"))
 bones.set_bone_pose_position(index.body,from)
 bones.set_bone_pose_rotation(index.body,one)
 bones.set_bone_pose_position(index.chest,one.inverse()*(root-from))
 bones.set_bone_pose_rotation(index.chest,one.inverse()*chest.basis.get_rotation_quaternion())
 for i in range(1,n):
  bones.set_bone_pose_rotation(index[LINKS[i]],turns[i-1].inverse()*turns[i])
 bones.set_bone_pose_position(index.tail1,at("tail1")-at("body"))
func chain_local(hang,p): return hang*p

# One arm: a hand that stays where it was put until it is left too far behind, then swings forward and digs in
func arm(i,here:Transform3D,chest:Transform3D,dt,buried,dead):
 var a=arms[i]
 var m=a.m
 var hang=here.affine_inverse()
 var free=buried>.35 or lunge>=0. or dive>=0. or dead
 var spot:Vector3
 var face:Quaternion
 var curl=0.
 var rate=16.
 a.load=0.
 if free:
  a.held=null
  if dead:
   spot=chest*Vector3(m*.66,.12,.02)
   spot.y=earth(spot)+.128
   face=Quaternion(Vector3.UP,-m*.9)*Quaternion(Vector3.BACK,m*.25)
   rate=4.
  else:
   # Swept back along its flanks, palms up, the way it swims
   var tucked=chest*Vector3(m*.50,.33,.52)
   var tuck_=chest.basis.get_rotation_quaternion()*Quaternion(Vector3.UP,m*2.75)*Quaternion(Vector3.RIGHT,-.35)
   spot=tucked
   face=tuck_
   curl=.35
   if lunge>=0.:
    # Out ahead and wide, claws spread, then down under it to take the fall
    var ahead=chest*Vector3(m*.72,.34,-.70)
    var ahead_=chest.basis.get_rotation_quaternion()*Quaternion(Vector3.UP,-m*.10)*Quaternion(Vector3.RIGHT,-.05)
    var k=smoothstep(.10+.05*i,.34+.05*i,lunge)
    spot=tucked.lerp(ahead,k)+chest.basis*Vector3(m*.45*sin(PI*k),.10*sin(PI*k),0.)
    face=tuck_.slerp(ahead_,k)
    curl=lerpf(.35,-.30,k)
    var land=home(i)+Vector3(0.,0.,-.18)
    var j=smoothstep(.56,.74,lunge)
    spot=spot.lerp(land,j)
    face=face.slerp(level_(i),j)
    curl=lerpf(curl,0.,j)
    rate=40.
   elif dive>=0.:
    # Two great scoops, one hand after the other, and then swept back
    var t=clampf((dive-.12-.13*i)/.34,0.,1.)
    var k=smoothstep(0.,1.,t)
    var scoop=home(i)+Vector3(m*.10*sin(PI*k),-.10-.30*k+.42*sin(PI*minf(1.,k*2.))*(1.-k),lerpf(-.22,.42,k))
    scoop.y-=maxf(0.,down)*.8
    var j=smoothstep(.50,.80,dive)
    spot=scoop.lerp(tucked,j)
    face=(level_(i)*Quaternion(Vector3.RIGHT,-1.1*k)).slerp(tuck_,j)
    curl=lerpf(-.75*sin(PI*k),.35,j)
    rate=30.
   else:
    # Creeping along under there, it still paddles a little
    spot+=Vector3(0.,.05*sin(wave*1.+i*PI),.08*cos(wave*1.+i*PI))*clampf(absf(speed),0.,1.)
  a.at=a.at.lerp(spot,1.-exp(-dt*rate)) if dt>0. else spot
  a.face=a.face.slerp(face,1.-exp(-dt*rate)) if dt>0. else face
  a.curl=ease_(a.curl,curl,rate,dt) if dt>0. else curl
  a.step=1.
 else:
  var want=home(i)
  # Reaches ahead of where it is going, and round the way it is turning
  var lead=Vector3(-coming*.10*0.,0.,-clampf(speed*.30,-.30,.46))
  want+=lead
  want=Quaternion(Vector3.UP,clampf(coming*.26,-.42,.42))*want
  want.y=earth(want)+a.wrist.y
  if a.held==null:
   a.held=here*a.at
   a.turn=faced
   a.step=0.
   a.from=a.held
   a.from_turn=faced
  if a.step>=1.:
   var stands_=hang*a.held
   var far=Vector2(stands_.x-want.x,stands_.z-want.z).length()
   var twisted=absf(angle_difference(a.turn,faced))
   var other=arms[1-i]
   # One hand at a time; the one further from where it should be goes first
   if (far>.24+.10*clampf(absf(speed),0.,1.) or twisted>.42) and other.step>=.72:
    a.step=0.
    a.from=a.held
    a.from_turn=a.turn
  if a.step<1. and dt>0.:
   a.step=minf(1.,a.step+dt/lerpf(.44,.27,clampf(absf(speed)*.4+absf(coming)*.35,0.,1.)))
   var k=smoothstep(0.,1.,a.step)
   var to=here*(want+lead*.5)
   a.held=a.from.lerp(to,k)
   a.turn=lerp_angle(a.from_turn,faced,k)
   if a.step>=1.:
    a.held.y=(here*Vector3(want.x,want.y,want.z)).y
    if stepped!=null: stepped.call(a.held)
  var airy=sin(PI*a.step) if a.step<1. else 0.
  spot=hang*a.held
  spot.y=lerpf(spot.y,maxf(spot.y,earth(spot)+a.wrist.y),1.)+.20*airy
  spot.x+=m*.07*airy
  face=Quaternion(Vector3.UP,angle_difference(faced,a.turn))*level_(i)*Quaternion(Vector3.RIGHT,-.75*airy*(1.-a.step)+.25*airy*a.step)
  curl=-.5*airy
  # How hard it is pushing: most when the hand passes under the shoulder
  a.load=clampf((absf(speed)*.8+absf(coming)*.7),0.,1.)*(1.-airy)
  var fast=1.-exp(-dt*34.) if dt>0. else 1.
  a.at=a.at.lerp(spot,fast)
  a.face=a.face.slerp(face,fast)
  a.curl=ease_(a.curl,curl,20.,dt) if dt>0. else curl
 reach_to(a,chest)

func home(i):
 var a=arms[i]
 var p=Vector3(a.wrist.x*1.02,0.,a.wrist.z-.02)
 p.y=earth(p)+a.wrist.y
 return p
func level_(i): return Quaternion(Vector3.RIGHT,atan(slope.y)*-1.)*Quaternion(Vector3.BACK,atan(slope.x))*Quaternion(Vector3.UP,-arms[i].m*.06)

# Shoulder to elbow to wrist, with the elbow kept out, back and up
func reach_to(a,chest:Transform3D):
 var trunk=chest.basis.get_rotation_quaternion()
 var root=chest*a.root
 var go=a.at-root
 var one=a.up.length()
 var two=a.low.length()
 var far=clampf(go.length(),absf(one-two)*1.05,(one+two)*.992)
 var way_=go.normalized()
 var pole=trunk*Vector3(a.m*.75,.55,.62)
 pole=(pole-way_*pole.dot(way_)).normalized()
 var bent=acos(clampf((one*one+far*far-two*two)/(2.*one*far),-1.,1.))
 var elbow=root+(way_*cos(bent)+pole*sin(bent))*one
 var wrist=root+way_*far
 var p=turned(a.up,a.low,elbow-root,wrist-elbow)
 var q=turned(a.low,a.up,wrist-elbow,elbow-root)
 bones.set_bone_pose_rotation(a.one,trunk.inverse()*p)
 bones.set_bone_pose_rotation(a.two,p.inverse()*q)
 bones.set_bone_pose_rotation(a.hand,q.inverse()*a.face)
 bones.set_bone_pose_rotation(a.toes,Quaternion(Vector3.RIGHT,-a.curl))
# The turn that takes one bone to its new direction while the plane it bends in follows the other
func turned(was:Vector3,was_side:Vector3,now:Vector3,now_side:Vector3) -> Quaternion:
 var a=facing(was,was.cross(was_side))
 var b=facing(now,now.cross(now_side))
 return (b*a.inverse()).get_rotation_quaternion()
func facing(along:Vector3,side_:Vector3) -> Basis:
 var x=along.normalized()
 var z=side_-x*x.dot(side_)
 z=z.normalized() if z.length()>1e-5 else x.cross(Vector3(.3,.9,.1)).normalized()
 return Basis(x,z.cross(x),z)
