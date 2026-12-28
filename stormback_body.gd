extends "res://beast.gd"
# How the Stormback stands, breathes, walks, braces and lets go. Nothing here moves it across the ground or decides anything:
# whoever owns it moves the node, sets the goals below and calls follow(). It stands at the node looking along -Z.
# Every length in here is in sculpted metres, the model's own. Only SIZE turns them into the game's.
const MODEL=preload("res://models/stormback.res")
const SKIN=preload("res://stormback.gdshader")
# 13 m from nose to tail, nearly 6 m to the tips of its blades
const SIZE=5.
const LOOKS=Vector3(.74,.06,-.67)
const EYEBALL=.027
# What it turns about: the middle of its barrel
const MIDDLE=Vector3(0.,.40,0.)
# Front left, front right, hind left, hind right. When each foot goes, as a share of a stride: one at a time at a walk,
# opposite corners together when it lumbers
const FEET=["fl","fr","hl","hr"]
const STROLL=[.25,.75,0.,.5]
const LUMBER=[.5,1.,0.,.5]
const TAIL=["tail1","tail2","tail3","tail4","tail5"]
const BOLT="""shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
void fragment(){ ALBEDO=COLOR.rgb*5.; ALPHA=COLOR.a; }"""
static var hide_:ShaderMaterial
static var spark_:ShaderMaterial
# ---- goals ----
# Where it looks when nothing better offers: turn, nod. And a place in the world to look at instead
var gaze_:=Vector2.ZERO
var sight=null
# Set to take what is coming: low, feet wide, fan right up, and the arc starts to run down its blades. 0 to 1
var brace:=0.
# How much it holds, 0 to 1. Its blades glow by it
var charge:=.3
# How far up its fan stands, 0 laid back to 1 right up. Less than 0 leaves it to breathe by itself
var fan:=-1.
# Down on its belly, 0 to 1: asleep, or giving in
var low:=0.
# How many pairs of blades still burn, counted from the front: 6 down to 0. The dark ones lie back, and no arc reaches them
var pairs:=6.
# Worn out: sagging, mouth open, sides heaving, blades dull
var spent:=0.
# How far through a stamp of a forefoot it is, 0 to 1, or less than 0 for none. Which foot: 1 its right, -1 its left
var stomp:=-1.
var stomp_side:=1.
# How far through a swing of its tail, 0 to 1, or less than 0. It ends up on this side: 1 its right
var sweep:=-1.
var sweep_side:=1.
# How high the ground is at a place in the world, if somebody knows better than the slope under it
var ground=null
# Left to itself, with nobody driving it: it stands where it was put and breathes, looks about and blinks
var alone:=false
# ---- told when: a foot comes down (where, how hard 0 to 1); a stamp or the tail lands (where, "stomp" or "sweep");
#      the arc jumps to the next blades (where, how strong) ----
var stepped=null
var landed=null
var crackled=null
# ---- how it is now ----
var eyes=[]
var legs=[]
var blades=[]
var down:=0.
var set_:=0.
var worn:=0.
var running:=0.
var look:=Vector2.ZERO
var awake:=3.
var shown:=.3
var arc:=-9.
var heat:=0.
var flash:=0.
var idle:=4.
var hits=[]
# Its weight rides on springs: where its barrel is off its feet, how it leans, and how fast each is changing
var sits:=Vector3.ZERO
var sits_go:=Vector3.ZERO
var leans:=Vector3.ZERO
var leans_go:=Vector3.ZERO
var sunk:=0.
var swings=[]
var stamped:=false
var swept:=false
var time:=0.
var bolts:MeshInstance3D
var shapes=[]
var ember:OmniLight3D
var spark:OmniLight3D

func setup(_which="stormback"):
 kind="stormback"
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
 body.extra_cull_margin=1.5
 bones.add_child(body)
 body.skin=bones.create_skin_from_rest_transforms()
 body.skeleton=NodePath("..")
 for s in ["l","r"]:
  var hold=BoneAttachment3D.new()
  bones.add_child(hold)
  hold.bone_name="head"
  var b=MeshInstance3D.new()
  b.mesh=SphereMesh.new()
  b.mesh.radius=EYEBALL
  b.mesh.height=EYEBALL*2.
  b.mesh.radial_segments=32
  b.mesh.rings=16
  b.material_override=gaze("stormback")
  b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  hold.add_child(b)
  var m=-1. if s=="l" else 1.
  b.transform=Transform3D(Basis.looking_at(Vector3(LOOKS.x*m,LOOKS.y,LOOKS.z)),at("eye"+s)-at("head"))
  eyes.append(b)
 for i in 4:
  var n=FEET[i]
  var hip=at(n+"1")
  var knee=at(n+"2")
  var ankle=at(n+"3")
  # The way the leg bends when it is standing, for telling a pose from the sculpt
  var whole=(ankle-hip).normalized()
  var out=(knee-hip)-whole*(knee-hip).dot(whole)
  var across=whole.cross(out).normalized()
  legs.append({"m":-1. if n[1]=="l" else 1.,"front":n[0]=="f","hip":hip,"knee":knee,"ankle":ankle,"home":Vector3(ankle.x,0.,ankle.z-.02),"la":(knee-hip).length(),"lb":(ankle-knee).length(),
   "pole":out.normalized(),"upper":strut(knee-hip,across).inverse(),"lower":strut(ankle-knee,across).inverse(),"bones":[index[n+"1"],index[n+"2"],index[n+"3"]],
   "held":null,"turn":0.,"from":Vector3.ZERO,"from_turn":0.,"step":1.,"long":.6,"lift":0.,"high":.05,"tip":0.,"off":0.})
 for s in ["l","r"]:
  for j in 6: blades.append({"i":index["b%s%d"%[s,j+1]],"tip":index["t%s%d"%[s,j+1]],"m":-1. if s=="l" else 1.,"j":j,"give":Vector2.ZERO,"go":Vector2.ZERO})
 for i in 5: swings.append([Vector2.ZERO,Vector2.ZERO])
 bolts=MeshInstance3D.new()
 bolts.mesh=ImmediateMesh.new()
 bolts.material_override=sparks()
 bolts.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 bolts.extra_cull_margin=4.
 bones.add_child(bolts)
 # What it lights up round it: amber off its back by what it holds, violet when the arc runs
 ember=OmniLight3D.new()
 ember.light_color=Color("ff9a3a")
 ember.omni_range=9.
 ember.position=Vector3(0.,.86,.1)*SIZE
 add_child(ember)
 spark=OmniLight3D.new()
 spark.light_color=Color("a98cff")
 spark.omni_range=16.
 spark.position=Vector3(0.,1.05,.1)*SIZE
 add_child(spark)
 settle_down()

func _process(dt):
 if alone: follow(null,dt,0.)

# All four feet under it, wherever it has just been put
func settle_down():
 for l in legs:
  l.held=null
  l.step=1.
  l.lift=0.
 for s in swings:
  s[0]=Vector2.ZERO
  s[1]=Vector2.ZERO
 last=null
 faced=null
 speed=0.
 coming=0.
 sits=Vector3.ZERO
 sits_go=Vector3.ZERO
 leans=Vector3.ZERO
 leans_go=Vector3.ZERO
 follow(null,0.,0.)

static func own():
 if hide_: return hide_
 var skin=MODEL.get_meta("skin")
 hide_=ShaderMaterial.new()
 hide_.shader=SKIN
 hide_.set_shader_parameter("paint",ImageTexture.create_from_image(skin[0]))
 hide_.set_shader_parameter("relief",ImageTexture.create_from_image(skin[1]))
 hide_.set_shader_parameter("sheet",MODEL.get_meta("metre"))
 return hide_
static func sparks():
 if spark_: return spark_
 spark_=ShaderMaterial.new()
 spark_.shader=Shader.new()
 spark_.shader.code=BOLT
 return spark_
# A Keeper is not butchered
func skinned(): pass

func ease_(from,to,rate,dt): return lerpf(from,to,1.-exp(-dt*rate))
# A bone that runs along one line and bends in the plane another is square to
static func strut(along:Vector3,across:Vector3) -> Basis:
 var y=along.normalized()
 var x=(across-y*across.dot(y)).normalized()
 return Basis(x,y,x.cross(y))
# Its own space, in sculpted metres, wherever the node is
func place() -> Transform3D:
 return (global_transform if is_inside_tree() else transform)*Transform3D(Basis.from_scale(Vector3.ONE*SIZE),Vector3.ZERO)
# The ground under a spot given in its own metres
func earth(p:Vector3,here:Transform3D):
 if ground==null: return p.x*slope.x+p.z*slope.y
 return (ground.call(here*p)-here.origin.y)/SIZE
# Lets everything go at once. Whoever owns it says where the lightning went
func discharge():
 flash=1.
 sits_go+=Vector3(0.,-.5,.25)
 leans_go+=Vector3(.5,0.,0.)
 for b in blades: b.go+=Vector2(1.2,-1.6)
# A bolt from the top of its fan to a place in the world, for a moment
func strike_at(point:Vector3,secs:=.22):
 hits.append([point,secs])
# The top of each blade, in the world, front to back: left ones then right
func tips() -> Array:
 var here=bones.global_transform
 return blades.map(func(b): return here*bones.get_bone_global_pose(b.tip).origin)

# c is the creature this belongs to, or null in a viewer that moves it about itself
func follow(c,dt,open):
 var dead=c!=null and c.state=="dead"
 time+=dt
 var here=place()
 var hang=here.affine_inverse()
 # Its own speed and turning, off how the node moved
 if last!=null and dt>0.:
  var drift=here.basis.inverse()*(here.origin-last)/dt
  drift.y=0.
  if drift.length()>3.: drift=Vector3.ZERO
  speed=ease_(speed,drift.length(),8.,dt)
  if drift.length()>.012: heading=heading.lerp(drift.normalized(),1.-exp(-dt*6.))
  coming=ease_(coming,clampf(angle_difference(faced,here.basis.get_euler().y)/dt,-2.,2.),8.,dt)
 last=here.origin
 faced=here.basis.get_euler().y
 if c!=null and ground==null: tilt(c,dt)
 going=ease_(going,1. if speed>.03 else 0.,4.,dt)
 running=ease_(running,smoothstep(.50,.90,speed),3.,dt)
 # ---- what it is up to ----
 down=ease_(down,1. if dead else low,1.3,dt)
 set_=ease_(set_,brace*(1.-down),5. if brace>set_ else 1.8,dt)
 worn=ease_(worn,1. if dead else spent,1.6,dt)
 jaw=ease_(jaw,open,12.,dt)
 if not dead: breath+=dt*(1.05+1.7*worn+.8*running)
 var pant=sin(breath)*(1.-set_)
 # ---- the gait: how much ground a stride covers, and the share of it each foot spends down ----
 var long=lerpf(lerpf(.30,.46,smoothstep(.04,.40,speed)),.66,running)
 var duty=lerpf(.78,.56,running)
 phase=fposmod(phase+speed*dt/long,1.)
 # Standing, it only moves the foot that is furthest out of place, and only one at a time
 var worst=-1
 var most=0.
 var busy=0
 for i in 4:
  var l=legs[i]
  if l.held==null: continue
  if l.step<1.: busy+=1
  var q=hang*l.held
  var off=Vector2(q.x-home(l).x,q.z-home(l).z).length()+.35*absf(angle_difference(l.turn,faced))
  l.off=off
  if off>most:
   most=off
   worst=i
 for i in 4: pace(i,here,dt,long,duty,dead,worst if busy==0 and most>.075 else -1)
 # ---- its barrel rides over its feet ----
 var sole=[]
 var up_=0.
 var airs=0.
 var pull=Vector3.ZERO
 for l in legs:
  var q=hang*l.held
  sole.append(q)
  up_+=q.y*.25
  var a=sin(PI*l.step) if l.step<1. else 0.
  airs+=a
  # It leans off a foot it has in the air
  pull+=Vector3(-l.m*.030,0.,(.020 if l.front else -.020))*a
 var nose=atan2((sole[0].y+sole[1].y-sole[2].y-sole[3].y)*.5,sole[2].z-sole[0].z+.8)
 var roll=atan2((sole[1].y+sole[3].y-sole[0].y-sole[2].y)*.5,.80)
 # Hips swing after the hind feet and shoulders after the fore, a little
 var hips=clampf(atan2(sole[2].z-sole[3].z,.80)*.28,-.09,.09)*(1.-down)
 var chest=clampf(atan2(sole[0].z-sole[1].z,.80)*.28,-.09,.09)*(1.-down)
 var to=pull+Vector3(0.,up_-.012-.048*set_-.088*down-.040*worn*(1.-down)+.0045*pant+.012*running,0.)
 var lean=Vector3(nose*.85,0.,roll*.85)
 var stamp=attack(stomp,.52,.64)
 if stomp>=0.:
  # It rears a little off the foot, throws its weight the other way, and brings it down
  to+=Vector3(-stomp_side*.045,.030,.035)*stamp.x-Vector3(0.,.030,.020)*stamp.y
  lean+=Vector3(.105*stamp.x-.050*stamp.y,0.,stomp_side*.040*stamp.x)
 var lash=attack(sweep,.42,.62)
 var twist=0.
 if sweep>=0.:
  twist=sweep_side*(.10*lash.x-.20*lash.y)
  lean.z-=sweep_side*.03*lash.y
 lean.x+=.045*set_-.10*jaw*(1.-set_)*(1.-down)-.035*worn
 lean.z+=clampf(coming*speed*.10,-.05,.05)
 ride(to,lean,dt)
 var turned=Basis.from_euler(Vector3(leans.x,twist,leans.z))
 var off_=Vector3(sits.x,sits.y,sits.z)
 var pelvis=Transform3D(turned*Basis(Vector3.UP,hips),turned*(at("body")-MIDDLE)+MIDDLE+off_)
 var ribs=pelvis*Transform3D(Basis(Vector3.UP,chest-hips),at("chest")-at("body"))
 # If a leg will not reach, the whole of it comes down
 var need=0.
 for l in legs:
  var root=(ribs if l.front else pelvis)*(l.hip-at("chest" if l.front else "body"))
  var ankle=hang*l.held+Vector3(0.,l.lift+l.ankle.y,.02)
  var flat_=Vector2(ankle.x-root.x,ankle.z-root.z).length()
  var full=(l.la+l.lb)*.985
  need=maxf(need,root.y-ankle.y-sqrt(maxf(0.,full*full-flat_*flat_)))
 sunk=ease_(sunk,clampf(need,0.,.3),10. if need>sunk else 4.,dt)
 pelvis.origin.y-=sunk
 ribs.origin.y-=sunk
 bones.set_bone_pose_position(index.body,pelvis.origin)
 bones.set_bone_pose_rotation(index.body,pelvis.basis.get_rotation_quaternion())
 bones.set_bone_pose_rotation(index.chest,Quaternion(Vector3.UP,chest-hips))
 for l in legs: reach(l,hang,ribs if l.front else pelvis)
 crane_(here,ribs,dt,dead,lash)
 trail(dt,lash,pelvis,dead)
 raise(dt,pant,dead)
 light(dt,here,dead)
 # ---- eyes ----
 awake-=dt
 if awake<-.16: awake=2.5+5.*fposmod(breath*3.71,1.)
 for e in eyes: e.visible=not dead and awake>0. and (down<.6 or low<.5) and worn<.85

func home(l) -> Vector3:
 return l.home+Vector3(l.m*(.040*set_+.030*down),0.,(-.030 if l.front else .020)*set_)
# An attack that winds up, lands and comes back: how far wound up, and how far through the blow
func attack(how,from,to) -> Vector2:
 if how<0.: return Vector2.ZERO
 return Vector2(smoothstep(0.,from*.8,how)*(1.-smoothstep(from,to,how)),smoothstep(from,to,how)*(1.-smoothstep(to+.08,1.,how)))
func ride(to:Vector3,lean:Vector3,dt):
 var steps=maxi(1,ceili(dt*90.))
 var u=dt/steps
 for i in steps:
  sits_go+=((to-sits)*49.-sits_go*8.4)*u
  sits+=sits_go*u
  leans_go+=((lean-leans)*42.-leans_go*8.)*u
  leans+=leans_go*u
 if dt<=0.:
  sits=to
  leans=lean

# ---- feet ----
# A foot stays exactly where it came down until its turn to swing, and lands where the body will want it
func pace(i,here:Transform3D,dt,long,duty,dead,turn_):
 var l=legs[i]
 var hang=here.affine_inverse()
 var at_=home(l)
 if l.held==null:
  l.held=here*Vector3(at_.x,earth(at_,here),at_.z)
  l.turn=faced
  l.step=1.
 var moving=speed>.035
 var p=fposmod(phase+lerpf(STROLL[i],LUMBER[i],running),1.)
 var stamping=stomp>=0. and l.front and l.m==stomp_side
 if stamping:
  # Up and back, held there, then down hard a little ahead of where it stood
  var a=attack(stomp,.52,.64)
  var there=at_+Vector3(l.m*.03,0.,.05)*a.x-Vector3(0.,0.,.07)*smoothstep(.52,.64,stomp)
  there.y=earth(there,here)
  l.held=here*there
  l.turn=faced
  l.lift=.22*a.x*(1.-smoothstep(.52,.62,stomp))
  l.tip=-.30*a.x*(1.-smoothstep(.50,.60,stomp))
  l.step=1.
  if stomp>.62 and not stamped:
   stamped=true
   sits_go.y-=.55
   leans_go.x-=.55
   if landed!=null: landed.call(l.held,"stomp")
   if stepped!=null: stepped.call(l.held,1.)
  return
 if stomp<.3: stamped=false
 if l.step>=1. and not dead and dt>0. and down<.5:
  # By the beat when it walks; standing, only the one that is most out of place; and never left behind. At a walk two feet at least stay down
  var up_=legs.filter(func(o): return o.step<1.).size()
  if (moving and p>=duty and p<duty+(1.-duty)*.6 and (up_<2 or running>.5)) or (not moving and turn_==i) or (l.off>.30 and up_<2):
   l.step=0.
   l.from=l.held
   l.from_turn=l.turn
   l.long=clampf((1.-duty)*long/maxf(speed,.05)*(1.-(p-duty)/(1.-duty)),.22,1.00) if moving and p>=duty else .62
   l.high=lerpf(.050 if moving else .040,.085,running)
 if l.step<1.:
  l.step=minf(1.,l.step+dt/l.long)
  var s=l.step
  # Where its place will be when it lands, and half a stance further on
  var left=(1.-s)*l.long
  var land=Quaternion(Vector3.UP,coming*left)*at_+heading*speed*left+(heading*duty*long*.5 if moving else Vector3.ZERO)
  land.y=earth(land,here)
  var k=smoothstep(0.,1.,s)
  l.held=l.from.lerp(here*land,k)
  l.turn=lerp_angle(l.from_turn,faced+coming*left,k)
  l.lift=pow(sin(PI*s),1.25)*l.high
  # Its toes hang as it leaves and come up to meet the ground
  l.tip=-.26*sin(PI*clampf(s*1.7,0.,1.))+.10*sin(PI*clampf((s-.55)/.45,0.,1.))
  if l.step>=1.:
   l.lift=0.
   l.tip=0.
   # Something this heavy settles on every foot
   sits_go.y-=.10+.16*running
   if stepped!=null: stepped.call(l.held,.45+.55*running)
 elif not stamping:
  l.lift=0.
  l.tip=0.

# Shoulder, elbow and wrist (hip, knee and ankle) so the foot stands on its spot
func reach(l,hang:Transform3D,parent:Transform3D):
 var root=parent*(l.hip-at("chest" if l.front else "body"))
 var face=Quaternion(Vector3.UP,angle_difference(faced,l.turn))
 var foot=face*Quaternion(Vector3.RIGHT,l.tip)
 var spot=hang*l.held+Vector3(0.,l.lift,0.)
 var ankle=spot+foot*(l.ankle-l.home)
 var d=ankle-root
 var far=clampf(d.length(),absf(l.la-l.lb)+.02,(l.la+l.lb)*.998)
 var dir=d.normalized()
 ankle=root+dir*far
 # Which way the joint points: as it stood in the sculpt, carried round with the body and a little with the foot
 var pole=parent.basis*(face.slerp(Quaternion(),.6)*l.pole)
 var side=(pole-dir*pole.dot(dir)).normalized()
 var a=(l.la*l.la+far*far-l.lb*l.lb)/(2.*l.la*far)
 var knee=root+dir*l.la*a+side*l.la*sqrt(maxf(0.,1.-a*a))
 var across=dir.cross(side)
 var q1=(strut(knee-root,across)*l.upper).get_rotation_quaternion()
 var q2=(strut(ankle-knee,across)*l.lower).get_rotation_quaternion()
 bones.set_bone_pose_rotation(l.bones[0],parent.basis.get_rotation_quaternion().inverse()*q1)
 bones.set_bone_pose_rotation(l.bones[1],q1.inverse()*q2)
 bones.set_bone_pose_rotation(l.bones[2],q2.inverse()*foot)

# ---- neck and head ----
func crane_(here:Transform3D,ribs:Transform3D,dt,dead,lash:Vector2):
 var want=gaze_
 if sight!=null:
  var to=here.affine_inverse()*sight-ribs*(at("head")-at("chest"))
  want=Vector2(clampf(atan2(-to.x,-to.z),-.85,.85),clampf(atan2(to.y,Vector2(to.x,to.z).length()),-.45,.55))
 elif gaze_==Vector2.ZERO and not dead:
  # Left to itself it looks about, slowly
  want=Vector2(.34*smoothstep(.25,.85,sin(breath*.21))-.34*smoothstep(.25,.85,sin(breath*.17+2.)),.05*sin(breath*.29))*(1.-set_)*(1.-down)*(1.-worn)
 want.x-=coming*.16
 look=look.lerp(want,1.-exp(-dt*(4.5 if sight!=null else 2.2)))
 var steady=-leans.x
 # Chin down when it sets itself or lies down, up and out when it bellows, hanging when it is done
 var nod=look.y+steady*.7-.20*set_-.30*down-.30*worn*(1.-down)+.20*jaw*(1.-set_)+.03*going*sin(phase*TAU*2.)*(1.-running)+.16*lash.x
 var turn=look.x-.5*sweep_side*lash.y*(1. if sweep>=0. else 0.)
 bend("neck",nod*.45,turn*.42,-leans.z*.4)
 bend("head",nod*.55+.07*jaw,turn*.58,turn*.10)
 bend("jaw",-(jaw*.46+.07*worn*(.6+.4*sin(breath))+.02*down))

# ---- tail: every link swings on a spring, so it trails what the hips do and carries on past ----
func trail(dt,lash:Vector2,pelvis:Transform3D,dead):
 var drop=clampf(-sits.y+sunk,0.,.2)
 for i in 5:
  var s=swings[i]
  var share=(i+1.)/5.
  var want=Vector2.ZERO
  # Against its hips as it walks, behind it as it turns
  want.x=going*(.035+.03*share)*sin(phase*TAU-.9*i)*(1.-.4*running)-coming*(.05+.11*share)+(0. if dead else .012*share*sin(breath*.37+i))
  # Held off the ground as the body comes down on it, and kept level when the body tips
  want.y=-(drop/1.5)*(1.6-share)-leans.x*(.9 if i==0 else 0.)-.03*running*share
  if sweep>=0.:
   want.x+=sweep_side*(-(.16+.10*share)*lash.x+(.34+.16*share)*lash.y)
   want.y-=.035*lash.y
  var stiff=5.+7.*lash.y+3.*lash.x
  var steps=maxi(1,ceili(dt*90.))
  var u=dt/steps
  for k in steps:
   s[1]+=((want-s[0])*stiff*stiff-s[1]*stiff*(.9+.25*i))*u
   s[0]+=s[1]*u
  if dt<=0.: s[0]=want
  bend(TAIL[i],s[0].y,s[0].x)
 if sweep>.56 and not swept:
  swept=true
  if landed!=null: landed.call(bones.global_transform*bones.get_bone_global_pose(index.tail5).origin,"sweep")
 if sweep<.3: swept=false

# ---- blades: the fan rises and falls as it breathes, a ripple running back along it ----
func raise(dt,pant,dead):
 var level=fan
 if level<0.: level=lerpf(lerpf(lerpf(lerpf(.66,.46,running),.30,worn),.16,down),1.,set_)
 for b in blades:
  var wave=sin(breath-.55*b.j)
  var out_=1.-clampf(pairs-b.j,0.,1.)
  var open_=lerpf(level,minf(level,.22),out_)+(.085*(1.+.7*down)*wave*(1.-set_)*(1.-.6*out_)*(0. if dead else 1.))-.70
  # The arc shakes each pair as it goes through
  var near=exp(-pow((b.j-arc)/.7,2.))
  var shake=(.012*near+.020*flash)*sin(time*71.+b.j*2.3+b.m)
  # They are heavy and stand a long way up: they give when it stamps or stops
  var want=Vector2(leans_go.x*.030+sits_go.z*.05,-leans_go.z*.030)
  var steps=maxi(1,ceili(dt*90.))
  var u=dt/steps
  for k in steps:
   b.go+=((want-b.give)*400.-b.go*9.)*u
   b.give+=b.go*u
  if dt<=0.:
   b.give=Vector2.ZERO
   b.go=Vector2.ZERO
  var splay=open_*(.30+.05*b.j)+shake+clampf(b.give.y,-.12,.12)*b.m
  var back=-open_*.52+clampf(b.give.x,-.12,.12)+shake*.5
  bones.set_bone_pose_rotation(b.i,Quaternion(Vector3.BACK,-b.m*splay)*Quaternion(Vector3.RIGHT,back))

# ---- what it holds, and the arc ----
func light(dt,here:Transform3D,dead):
 shown=ease_(shown,0. if dead else charge*(1.-.7*worn),1.5,dt)
 flash=maxf(0.,flash-dt*3.2)
 heat=ease_(heat,1. if set_>.5 else 0.,.45 if set_>.5 else 2.,dt)
 var was=floori(arc)
 if set_>.5:
  # Set, the arc runs front to back, faster each time, until it lets go or stands down
  if arc<-1.5: arc=-1.
  arc+=dt*(2.6+5.5*heat)
  if arc>pairs+.2: arc=-1.
 elif arc>-1.5:
  arc+=dt*3.4
  if arc>pairs+.2: arc=-9.
 elif not dead and shown>.45 and down<.5:
  # Holding a lot, one gets away from it now and then
  idle-=dt*shown
  if idle<=0.:
   idle=2.5+3.*fposmod(breath*5.3,1.)
   if pairs>=1.: arc=-1.
 if floori(arc)!=was and arc>-1.5 and arc<pairs-.5 and crackled!=null:
  var k=clampi(floori(arc)+1,0,5)
  crackled.call(here*bones.get_bone_global_pose(blades[k].tip).origin,.4+.6*heat)
 body.set_instance_shader_parameter("charge",shown)
 body.set_instance_shader_parameter("arc",arc)
 body.set_instance_shader_parameter("flash",flash)
 body.set_instance_shader_parameter("pairs",pairs)
 var live=1. if arc>-1.5 else 0.
 ember.light_energy=.9*shown+.5*live
 ember.visible=ember.light_energy>.02
 spark.light_energy=(2.2+2.*heat)*live*(.6+.4*sin(time*53.))+12.*flash
 spark.visible=spark.light_energy>.02
 for h in hits: h[1]-=dt
 hits=hits.filter(func(h): return h[1]>0.)
 draw()

# Lightning between the tips: across the front pair first, then back along both rows
func draw():
 var im:ImmediateMesh=bolts.mesh
 im.clear_surfaces()
 var lines=[]
 var tip=func(side,j): return bones.get_bone_global_pose(blades[side*6+j].tip).origin
 if arc>-1.5 and arc<6.:
  var burn=floori(pairs+.01)
  if arc<.4 and burn>0: lines.append([tip.call(0,0),tip.call(1,0),1.-smoothstep(-.2,.4,arc),.55,1])
  for j in maxi(0,burn-1):
   var on=exp(-pow((j+.5-arc)/.62,2.))
   if on>.08:
    for side in 2: lines.append([tip.call(side,j),tip.call(side,j+1),on,.30,side*7+j+3])
 if flash>.05:
  var burn=floori(pairs+.01)
  for j in maxi(0,burn-1):
   for side in 2: lines.append([tip.call(side,j),tip.call(side,j+1),flash,.34,side*7+j+20])
  for j in [0,2,5]: if j<burn: lines.append([tip.call(0,j),tip.call(1,j),flash,.55,40+j])
 # What it has let go: from the nearest blade that still burns to wherever it went
 var fork=0
 for h in hits:
  var to=bones.global_transform.affine_inverse()*h[0]
  var last_=maxi(1,floori(pairs+.01))
  var best=0
  for i in 12: if i%6<last_ and tip.call(i/6,i%6).distance_to(to)<tip.call(best/6,best%6).distance_to(to): best=i
  lines.append([tip.call(best/6,best%6),to,1.,.10,60+fork*2])
  lines.append([tip.call(best/6,best%6),to,.7,.16,61+fork*2])
  fork+=1
 bolts.visible=not lines.is_empty()
 if lines.is_empty(): return
 im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 var beat=floori(time*26.)
 for q in lines:
  var a:Vector3=q[0]
  var b:Vector3=q[1]
  var far=a.distance_to(b)
  var along=(b-a)/maxf(far,.001)
  var x=along.cross(Vector3.UP if absf(along.y)<.9 else Vector3.RIGHT).normalized()
  var y=along.cross(x)
  var pts=[]
  var n=9
  for i in n+1:
   var t=i/float(n)
   var rough=sin(PI*t)
   # It stands up off the straight line, and jumps about on it
   var p=a.lerp(b,t)+Vector3.UP*far*q[3]*rough
   p+=(x*(hash_(beat*7.+q[4]*31.+i*3.)-.5)+y*(hash_(beat*13.+q[4]*17.+i*5.)-.5))*far*.16*rough
   pts.append(p)
  var tone=Color(.64,.50,1.,q[2])
  for i in n:
   for w in [[x,.0075],[y,.0075],[x,.026],[y,.026]]:
    var c=tone
    if w[1]>.02: c.a*=.18
    var e=w[0]*w[1]*(.6+.6*q[2])
    for v in [pts[i]-e,pts[i]+e,pts[i+1]+e,pts[i]-e,pts[i+1]+e,pts[i+1]-e]:
     im.surface_set_color(c)
     im.surface_add_vertex(v)
 im.surface_end()
func hash_(n) -> float: return fposmod(sin(n*12.9898)*43758.5453,1.)

# ---- what you bump into: round-ended lengths, each [one end, the other, how thick] in the world, wherever it stands now.
# It follows COLLISION.md: a compound of simple parts on what you can see, with the gaps left open: under its belly, between its
# legs, between its blades and down the valley in the middle of its fan. They are fitted to the sculpt by a script, not by eye:
# ribs running the length of its barrel, a thin part along the edge of every plate that stands clear, one for each toe and claw,
# two up each blade. Each end rides on a bone, so they bend with it. solid_animal.gd takes them as they are
func solids(here=null) -> Array:
 if here==null: here=bones.global_transform
 var pose={}
 var out=[]
 for q in PARTS:
  if not pose.has(q[0]): pose[q[0]]=here*bones.get_bone_global_pose(index[q[0]])
  if not pose.has(q[2]): pose[q[2]]=here*bones.get_bone_global_pose(index[q[2]])
  out.append([pose[q[0]]*q[1],pose[q[2]]*q[3],q[4]*SIZE])
 return out
# Hangs those parts on a body as real shapes, for when it stands somewhere as part of the world. The body must have the same parent
# as this. Call it again when it has moved, and the shapes go to where it stands now
func collide(on:CollisionObject3D):
 var parts=solids(on.transform.affine_inverse()*transform*bones.transform)
 for i in parts.size():
  if i>=shapes.size():
   var c=CollisionShape3D.new()
   c.shape=CapsuleShape3D.new()
   on.add_child(c)
   shapes.append(c)
  var q=parts[i]
  var far=(q[1]-q[0]).length()
  shapes[i].shape.height=far+q[2]*2.
  shapes[i].shape.radius=q[2]
  var up=(q[1]-q[0])/far if far>.001 else Vector3.UP
  var x=up.cross(Vector3.RIGHT if absf(up.x)<.9 else Vector3.FORWARD).normalized()
  shapes[i].transform=Transform3D(Basis(x,up,x.cross(up)),(q[0]+q[1])*.5)
# A bone and a place on it, another bone and a place on it, and how thick, in sculpted metres
const PARTS=[
 ["chest",Vector3(0.309,0.054,-0.211),"body",Vector3(0.31,0.065,-0.241),0.235],
 ["chest",Vector3(-0.309,0.054,-0.211),"body",Vector3(-0.31,0.065,-0.241),0.235],
 ["body",Vector3(0.31,0.065,-0.241),"body",Vector3(0.309,0.047,0.03),0.248],
 ["body",Vector3(-0.31,0.065,-0.241),"body",Vector3(-0.309,0.047,0.03),0.248],
 ["body",Vector3(0.309,0.047,0.03),"body",Vector3(0.306,-0.017,0.302),0.182],
 ["body",Vector3(-0.309,0.047,0.03),"body",Vector3(-0.306,-0.017,0.302),0.182],
 ["chest",Vector3(0.142,0.176,-0.483),"chest",Vector3(0.157,0.198,-0.211),0.157],
 ["chest",Vector3(-0.142,0.176,-0.483),"chest",Vector3(-0.157,0.198,-0.211),0.157],
 ["chest",Vector3(0.157,0.198,-0.211),"body",Vector3(0.158,0.21,-0.241),0.157],
 ["chest",Vector3(-0.157,0.198,-0.211),"body",Vector3(-0.158,0.21,-0.241),0.157],
 ["body",Vector3(0.158,0.21,-0.241),"body",Vector3(0.154,0.187,0.03),0.16],
 ["body",Vector3(-0.158,0.21,-0.241),"body",Vector3(-0.154,0.187,0.03),0.16],
 ["body",Vector3(0.154,0.187,0.03),"body",Vector3(0.144,0.111,0.302),0.105],
 ["body",Vector3(-0.154,0.187,0.03),"body",Vector3(-0.144,0.111,0.302),0.105],
 ["chest",Vector3(0,0.176,-0.483),"chest",Vector3(0,0.196,-0.211),0.156],
 ["chest",Vector3(0,0.196,-0.211),"body",Vector3(0,0.211,-0.241),0.169],
 ["body",Vector3(0,0.211,-0.241),"body",Vector3(0,0.18,0.03),0.155],
 ["body",Vector3(0,0.18,0.03),"body",Vector3(0,0.092,0.302),0.142],
 ["chest",Vector3(0,-0.054,-0.407),"chest",Vector3(0,-0.045,0),0.2],
 ["chest",Vector3(0,-0.045,0),"body",Vector3(0,-0.036,0),0.2],
 ["body",Vector3(0,-0.036,0),"body",Vector3(0,-0.06,0.226),0.19],
 ["neck",Vector3(0,-0.015,0.006),"chest",Vector3(0,-0.054,-0.407),0.15],
 ["chest",Vector3(0,-0.197,-0.452),"chest",Vector3(0,-0.224,-0.211),0.115],
 ["chest",Vector3(0,-0.224,-0.211),"body",Vector3(0,-0.219,-0.241),0.115],
 ["body",Vector3(0,-0.219,-0.241),"body",Vector3(0,-0.214,0.03),0.115],
 ["body",Vector3(0,-0.214,0.03),"body",Vector3(0,-0.232,0.256),0.115],
 ["chest",Vector3(0.17,-0.188,-0.452),"chest",Vector3(0.17,-0.216,-0.211),0.115],
 ["chest",Vector3(-0.17,-0.188,-0.452),"chest",Vector3(-0.17,-0.216,-0.211),0.115],
 ["chest",Vector3(0.17,-0.216,-0.211),"body",Vector3(0.17,-0.213,-0.241),0.115],
 ["chest",Vector3(-0.17,-0.216,-0.211),"body",Vector3(-0.17,-0.213,-0.241),0.115],
 ["body",Vector3(0.17,-0.213,-0.241),"body",Vector3(0.17,-0.207,0.03),0.115],
 ["body",Vector3(-0.17,-0.213,-0.241),"body",Vector3(-0.17,-0.207,0.03),0.115],
 ["body",Vector3(0.17,-0.207,0.03),"body",Vector3(0.17,-0.215,0.256),0.115],
 ["body",Vector3(-0.17,-0.207,0.03),"body",Vector3(-0.17,-0.215,0.256),0.115],
 ["chest",Vector3(0.33,-0.181,-0.211),"body",Vector3(0.33,-0.179,-0.241),0.115],
 ["chest",Vector3(-0.33,-0.181,-0.211),"body",Vector3(-0.33,-0.179,-0.241),0.115],
 ["body",Vector3(0.33,-0.179,-0.241),"body",Vector3(0.33,-0.193,0.03),0.115],
 ["body",Vector3(-0.33,-0.179,-0.241),"body",Vector3(-0.33,-0.193,0.03),0.115],
 ["chest",Vector3(0,-0.109,-0.639),"chest",Vector3(0,-0.141,-0.561),0.12],
 ["chest",Vector3(0,-0.141,-0.561),"chest",Vector3(0,-0.184,-0.483),0.12],
 ["chest",Vector3(0.207,0.053,-0.639),"chest",Vector3(0.25,0.041,-0.561),0.163],
 ["chest",Vector3(-0.207,0.053,-0.639),"chest",Vector3(-0.25,0.041,-0.561),0.163],
 ["head",Vector3(0,-0.005,-0.145),"head",Vector3(0,-0.031,-0.217),0.105],
 ["head",Vector3(0.12,-0.033,-0.009),"head",Vector3(0.075,-0.042,-0.13),0.114],
 ["head",Vector3(-0.12,-0.033,-0.009),"head",Vector3(-0.075,-0.042,-0.13),0.114],
 ["jaw",Vector3(0,-0.055,-0.015),"jaw",Vector3(0,-0.044,-0.106),0.04],
 ["jaw",Vector3(0,-0.044,-0.106),"jaw",Vector3(0,-0.043,-0.208),0.028],
 ["jaw",Vector3(0.11,-0.048,-0.021),"jaw",Vector3(0.075,-0.051,-0.166),0.061],
 ["jaw",Vector3(-0.11,-0.048,-0.021),"jaw",Vector3(-0.075,-0.051,-0.166),0.061],
 ["head",Vector3(0,0.027,-0.25),"head",Vector3(0.2,0.057,-0.136),0.029],
 ["head",Vector3(0,0.027,-0.25),"head",Vector3(-0.2,0.057,-0.136),0.029],
 ["head",Vector3(0.2,0.057,-0.136),"head",Vector3(0.215,0.09,0.021),0.04],
 ["head",Vector3(-0.2,0.057,-0.136),"head",Vector3(-0.215,0.09,0.021),0.04],
 ["head",Vector3(0,0.03,-0.247),"head",Vector3(0,0.16,0.024),0.022],
 ["head",Vector3(0.02,0.139,0.024),"head",Vector3(0.2,0.097,0.024),0.053],
 ["head",Vector3(-0.02,0.139,0.024),"head",Vector3(-0.2,0.097,0.024),0.053],
 ["head",Vector3(0.02,0.093,-0.145),"head",Vector3(0.19,0.066,-0.13),0.049],
 ["head",Vector3(-0.02,0.093,-0.145),"head",Vector3(-0.19,0.066,-0.13),0.049],
 ["neck",Vector3(0,0.148,-0.19),"neck",Vector3(0.24,0.112,-0.078),0.05],
 ["neck",Vector3(0,0.148,-0.19),"neck",Vector3(-0.24,0.112,-0.078),0.05],
 ["neck",Vector3(0,0.154,-0.181),"neck",Vector3(0,0.187,-0.03),0.022],
 ["neck",Vector3(0.03,0.187,0.006),"neck",Vector3(0.23,0.139,0.054),0.053],
 ["neck",Vector3(-0.03,0.187,0.006),"neck",Vector3(-0.23,0.139,0.054),0.053],
 ["chest",Vector3(0,0.256,-0.703),"chest",Vector3(0.33,0.199,-0.597),0.046],
 ["chest",Vector3(0,0.256,-0.703),"chest",Vector3(-0.33,0.199,-0.597),0.046],
 ["chest",Vector3(0.33,0.199,-0.597),"chest",Vector3(0.365,0.172,-0.374),0.039],
 ["chest",Vector3(-0.33,0.199,-0.597),"chest",Vector3(-0.365,0.172,-0.374),0.039],
 ["chest",Vector3(0,0.262,-0.694),"chest",Vector3(0,0.299,-0.519),0.034],
 ["chest",Vector3(0.05,0.293,-0.483),"chest",Vector3(0.35,0.202,-0.398),0.05],
 ["chest",Vector3(-0.05,0.293,-0.483),"chest",Vector3(-0.35,0.202,-0.398),0.05],
 ["chest",Vector3(0.391,0.211,-0.367),"chest",Vector3(0.442,0.023,-0.642),0.041],
 ["chest",Vector3(-0.391,0.211,-0.367),"chest",Vector3(-0.442,0.023,-0.642),0.041],
 ["chest",Vector3(0.516,0.103,-0.269),"chest",Vector3(0.568,-0.085,-0.544),0.05],
 ["chest",Vector3(-0.516,0.103,-0.269),"chest",Vector3(-0.568,-0.085,-0.544),0.05],
 ["fr1",Vector3(0.158,-0.066,-0.053),"fr1",Vector3(0.159,-0.156,-0.031),0.125],
 ["fl1",Vector3(-0.158,-0.066,-0.053),"fl1",Vector3(-0.159,-0.156,-0.031),0.125],
 ["fr1",Vector3(0.159,-0.156,-0.031),"fr2",Vector3(0.028,-0.02,-0.067),0.134],
 ["fl1",Vector3(-0.159,-0.156,-0.031),"fl2",Vector3(-0.028,-0.02,-0.067),0.134],
 ["fr2",Vector3(0.028,-0.02,-0.067),"fr3",Vector3(0.016,0.063,0.029),0.188],
 ["fl2",Vector3(-0.028,-0.02,-0.067),"fl3",Vector3(-0.016,0.063,0.029),0.188],
 ["fr3",Vector3(-0.085,-0.025,0.04),"fr3",Vector3(-0.095,-0.025,-0.045),0.081],
 ["fl3",Vector3(0.085,-0.025,0.04),"fl3",Vector3(0.095,-0.025,-0.045),0.081],
 ["fr3",Vector3(0.085,-0.025,0.04),"fr3",Vector3(0.095,-0.025,-0.045),0.085],
 ["fl3",Vector3(-0.085,-0.025,0.04),"fl3",Vector3(-0.095,-0.025,-0.045),0.085],
 ["fr3",Vector3(-0.16,-0.036,-0.015),"fr3",Vector3(-0.17,-0.048,-0.106),0.04],
 ["fl3",Vector3(0.16,-0.036,-0.015),"fl3",Vector3(0.17,-0.048,-0.106),0.04],
 ["fr3",Vector3(-0.17,-0.048,-0.106),"fr3",Vector3(-0.176,-0.074,-0.148),0.02],
 ["fl3",Vector3(0.17,-0.048,-0.106),"fl3",Vector3(0.176,-0.074,-0.148),0.02],
 ["fr3",Vector3(-0.094,-0.036,-0.048),"fr3",Vector3(-0.101,-0.048,-0.139),0.046],
 ["fl3",Vector3(0.094,-0.036,-0.048),"fl3",Vector3(0.101,-0.048,-0.139),0.046],
 ["fr3",Vector3(-0.101,-0.048,-0.139),"fr3",Vector3(-0.106,-0.074,-0.196),0.02],
 ["fl3",Vector3(0.101,-0.048,-0.139),"fl3",Vector3(0.106,-0.074,-0.196),0.02],
 ["fr3",Vector3(0,-0.036,-0.057),"fr3",Vector3(0,-0.048,-0.148),0.055],
 ["fl3",Vector3(0,-0.036,-0.057),"fl3",Vector3(0,-0.048,-0.148),0.055],
 ["fr3",Vector3(0,-0.048,-0.148),"fr3",Vector3(0,-0.074,-0.22),0.02],
 ["fl3",Vector3(0,-0.048,-0.148),"fl3",Vector3(0,-0.074,-0.22),0.02],
 ["fr3",Vector3(0.094,-0.036,-0.048),"fr3",Vector3(0.101,-0.048,-0.139),0.044],
 ["fl3",Vector3(-0.094,-0.036,-0.048),"fl3",Vector3(-0.101,-0.048,-0.139),0.044],
 ["fr3",Vector3(0.101,-0.048,-0.139),"fr3",Vector3(0.106,-0.074,-0.196),0.02],
 ["fl3",Vector3(-0.101,-0.048,-0.139),"fl3",Vector3(-0.106,-0.074,-0.196),0.02],
 ["hr1",Vector3(0.146,-0.078,0.082),"hr1",Vector3(0.183,-0.168,0.031),0.109],
 ["hl1",Vector3(-0.146,-0.078,0.082),"hl1",Vector3(-0.183,-0.168,0.031),0.109],
 ["hr2",Vector3(0.055,-0.02,0.065),"hr3",Vector3(0.052,0.063,-0.027),0.167],
 ["hl2",Vector3(-0.055,-0.02,0.065),"hl3",Vector3(-0.052,0.063,-0.027),0.167],
 ["hr3",Vector3(-0.085,-0.025,0.037),"hr3",Vector3(-0.095,-0.025,-0.048),0.112],
 ["hl3",Vector3(0.085,-0.025,0.037),"hl3",Vector3(0.095,-0.025,-0.048),0.112],
 ["hr3",Vector3(0.085,-0.025,0.037),"hr3",Vector3(0.095,-0.025,-0.048),0.099],
 ["hl3",Vector3(-0.085,-0.025,0.037),"hl3",Vector3(-0.095,-0.025,-0.048),0.099],
 ["hr3",Vector3(-0.094,-0.036,-0.045),"hr3",Vector3(-0.101,-0.048,-0.136),0.043],
 ["hl3",Vector3(0.094,-0.036,-0.045),"hl3",Vector3(0.101,-0.048,-0.136),0.043],
 ["hr3",Vector3(-0.101,-0.048,-0.136),"hr3",Vector3(-0.106,-0.074,-0.193),0.02],
 ["hl3",Vector3(0.101,-0.048,-0.136),"hl3",Vector3(0.106,-0.074,-0.193),0.02],
 ["hr3",Vector3(0,-0.036,-0.054),"hr3",Vector3(0,-0.048,-0.145),0.057],
 ["hl3",Vector3(0,-0.036,-0.054),"hl3",Vector3(0,-0.048,-0.145),0.057],
 ["hr3",Vector3(0,-0.048,-0.145),"hr3",Vector3(0,-0.074,-0.217),0.02],
 ["hl3",Vector3(0,-0.048,-0.145),"hl3",Vector3(0,-0.074,-0.217),0.02],
 ["hr3",Vector3(0.094,-0.036,-0.045),"hr3",Vector3(0.101,-0.048,-0.136),0.044],
 ["hl3",Vector3(-0.094,-0.036,-0.045),"hl3",Vector3(-0.101,-0.048,-0.136),0.044],
 ["hr3",Vector3(0.101,-0.048,-0.136),"hr3",Vector3(0.106,-0.074,-0.193),0.02],
 ["hl3",Vector3(-0.101,-0.048,-0.136),"hl3",Vector3(-0.106,-0.074,-0.193),0.02],
 ["tail1",Vector3(0,0.054,0),"tail1",Vector3(0,-0.015,0.09),0.208],
 ["tail1",Vector3(0,-0.015,0.09),"tail2",Vector3(0,0.013,0),0.219],
 ["tail2",Vector3(0,0.013,0),"tail2",Vector3(0,-0.025,0.09),0.193],
 ["tail2",Vector3(0,-0.025,0.09),"tail3",Vector3(0,0.002,0),0.172],
 ["tail3",Vector3(0,0.002,0),"tail3",Vector3(0,-0.014,0.084),0.149],
 ["tail3",Vector3(0,-0.014,0.084),"tail4",Vector3(0,0.003,0),0.127],
 ["tail4",Vector3(0,0.003,0),"tail4",Vector3(0,-0.006,0.081),0.107],
 ["tail4",Vector3(0,-0.006,0.081),"tail5",Vector3(0,0.003,0),0.083],
 ["tail5",Vector3(0,0.003,0),"tail5",Vector3(0,-0.012,0.078),0.059],
 ["tail5",Vector3(0,-0.012,0.078),"tail5",Vector3(0,-0.027,0.145),0.026],
 ["bl1",Vector3(0.001,-0.01,-0.006),"bl1",Vector3(-0.012,0.134,0.025),0.051],
 ["bl1",Vector3(-0.012,0.134,0.025),"bl1",Vector3(-0.025,0.272,0.075),0.033],
 ["bl2",Vector3(0.001,-0.004,-0.006),"bl2",Vector3(-0.044,0.165,0.051),0.058],
 ["bl2",Vector3(-0.044,0.165,0.051),"bl2",Vector3(-0.087,0.325,0.13),0.038],
 ["bl3",Vector3(-0.001,0.001,-0.005),"bl3",Vector3(-0.073,0.193,0.072),0.064],
 ["bl3",Vector3(-0.073,0.193,0.072),"bl3",Vector3(-0.14,0.374,0.175),0.042],
 ["bl4",Vector3(-0.004,0.008,-0.002),"bl4",Vector3(-0.116,0.224,0.113),0.065],
 ["bl4",Vector3(-0.116,0.224,0.113),"bl4",Vector3(-0.22,0.426,0.258),0.043],
 ["bl5",Vector3(-0.008,0.009,0),"bl5",Vector3(-0.172,0.204,0.128),0.061],
 ["bl5",Vector3(-0.172,0.204,0.128),"bl5",Vector3(-0.324,0.384,0.289),0.045],
 ["bl6",Vector3(-0.007,0.006,-0.002),"bl6",Vector3(-0.191,0.167,0.106),0.053],
 ["bl6",Vector3(-0.191,0.167,0.106),"bl6",Vector3(-0.363,0.318,0.244),0.041],
 ["br1",Vector3(-0.001,-0.01,-0.006),"br1",Vector3(0.012,0.134,0.025),0.051],
 ["br1",Vector3(0.012,0.134,0.025),"br1",Vector3(0.025,0.272,0.075),0.033],
 ["br2",Vector3(-0.001,-0.004,-0.006),"br2",Vector3(0.044,0.165,0.051),0.058],
 ["br2",Vector3(0.044,0.165,0.051),"br2",Vector3(0.087,0.325,0.13),0.038],
 ["br3",Vector3(0.001,0.001,-0.005),"br3",Vector3(0.073,0.193,0.072),0.064],
 ["br3",Vector3(0.073,0.193,0.072),"br3",Vector3(0.14,0.374,0.175),0.042],
 ["br4",Vector3(0.004,0.008,-0.002),"br4",Vector3(0.116,0.224,0.113),0.065],
 ["br4",Vector3(0.116,0.224,0.113),"br4",Vector3(0.22,0.426,0.258),0.043],
 ["br5",Vector3(0.008,0.009,0),"br5",Vector3(0.172,0.204,0.128),0.061],
 ["br5",Vector3(0.172,0.204,0.128),"br5",Vector3(0.324,0.384,0.289),0.045],
 ["br6",Vector3(0.007,0.006,-0.002),"br6",Vector3(0.191,0.167,0.106),0.053],
 ["br6",Vector3(0.191,0.167,0.106),"br6",Vector3(0.363,0.318,0.244),0.041]
]
# How far a place in the world is outside all of that: less than 0 inside
static func outside(parts:Array,p:Vector3) -> float:
 var best=INF
 for q in parts:
  var ab:Vector3=q[1]-q[0]
  var t=clampf((p-q[0]).dot(ab)/maxf(ab.length_squared(),1e-6),0.,1.)
  best=minf(best,p.distance_to(q[0]+ab*t)-q[2])
 return best
