extends "res://beast.gd"
# How a Saltbill walks, runs, scrapes salt and stretches up to look. Nothing here moves it across the ground or decides
# anything: whoever owns it moves the node, sets the goals below and calls follow(). It stands at the node looking along -Z.
const MODEL=preload("res://models/saltbill.res")
const SKIN=preload("res://saltbill.gdshader")
const EYE_AT=[Vector3(.114,1.91556,-1.67382),.042,Vector3(.88,.03,-.47)]
# The front of its comb, which is what touches the ground
const LIP=Vector3(0.,1.2990,-2.0500)
# Its neck is six links and a head. Which way each points in degrees, 0 straight up and -90 straight ahead, for:
const NECK=["n1","n2","n3","n4","n5","n6","head"]
const STAND=[-100.8,-45.,-28.7,-65.3,-110.3,-133.3,-164.]
const TALL=[-56.,-16.,-3.,-2.,-10.,-36.,-112.]
const RUN=[-82.,-46.,-34.,-52.,-84.,-104.,-138.]
# A scrape starts out ahead and ends drawn in toward its feet
const FAR=[-112.,-122.,-134.,-146.,-157.,-166.,-176.]
const NEAR=[-138.,-151.,-160.,-165.,-164.,-160.,-194.]
# How much of a turn of the head each link takes
# Hip to ankle, as far as it stretches
const LEG=1.735
const TWIST=[.08,.12,.15,.16,.16,.15,.18]
static var hide_:ShaderMaterial
# ---- goals ----
# Head down, combing salt out of a seam, 0 to 1
var graze:=0.
# Drawn right up with its crest on end, 0 to 1
var alarm:=0.
# Where it looks when nothing better offers: turn, nod. And a place in the world to look at instead
var gaze_:=Vector2.ZERO
var sight=null
# Folded down on its shins, 0 to 1
var sit:=0.
# How high the ground is at a place in the world, if somebody knows better than the slope under it
var ground=null
# ---- told when: a foot comes down (where); while the comb is dragging (where, which way, how hard) ----
var stepped=null
var scraped=null
# ---- how it is now ----
var eyes=[]
var legs=[]
var down:=0.
var up:=0.
var low:=0.
var look:=Vector2.ZERO
var crest:=0.
var stroke:=0.
var drag:=0.
var side_:=1.
var bob:=0.
var swing:=Vector2.ZERO
var swing_go:=Vector2.ZERO
var arc=[]
var awake:=2.
var running:=0.
var drop:=0.
var sunk_:=0.
var lean:=0.
var fallen:=0.
var comb:=Vector3.ZERO
var before=null

func setup(_which="saltbill"):
 kind="saltbill"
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
 body.extra_cull_margin=1.6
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
  b.material_override=gaze("saltbill")
  b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  hold.add_child(b)
  b.transform=Transform3D(Basis.looking_at(Vector3(EYE_AT[2].x*m,EYE_AT[2].y,EYE_AT[2].z)),Vector3(EYE_AT[0].x*m,EYE_AT[0].y,EYE_AT[0].z)-at("head"))
  eyes.append(b)
 for i in 2:
  var s="l" if i==0 else "r"
  var j=[]
  for k in range(1,6): j.append(at("h%s%d"%[s,k]))
  legs.append({"m":-1. if i==0 else 1.,"hip":j[0],"ankle":j[3],"toe":j[4],"thigh":flat2(j[1]-j[0]),"shin":flat2(j[2]-j[1]),"rod":flat2(j[3]-j[2]),"wide":j[3].x-j[0].x,
   "bones":[index["h%s1"%s],index["h%s2"%s],index["h%s3"%s],index["h%s4"%s],index["h%s5"%s]],
   "held":null,"turn":0.,"from":Vector3.ZERO,"from_turn":0.,"step":1.,"long":.4,"heel":0.,"off":0.,"lift":0.,"curl":0.,"land":Vector3.ZERO})
 arc=STAND.duplicate()
 settle_down()

# Both feet under it, wherever it has just been put
func settle_down():
 for l in legs: l.held=null
 last=null
 faced=null
 speed=0.
 coming=0.
 follow(null,0.,0.)

static func flat2(v): return Vector2(v.y,v.z)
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
# The ground under a spot given in its own metres
func earth(p:Vector3,here:Transform3D):
 if ground==null: return p.x*slope.x+p.z*slope.y
 return ground.call(here*p)-here.origin.y

# c is the creature this belongs to, or null in a viewer that moves it about itself
func follow(c,dt,open):
 var dead=c!=null and c.state=="dead"
 if not dead: breath+=dt*(1.7+1.6*running)
 fallen=move_toward(fallen,1. if dead else 0.,dt/1.3)
 var here=global_transform if is_inside_tree() else transform
 # Its own speed and turning, off how the node moved
 var drift=Vector3.ZERO
 if last!=null and dt>0.:
  drift=here.basis.inverse()*(here.origin-last)/dt
  drift.y=0.
  if drift.length()>14.: drift=Vector3.ZERO
  speed=ease_(speed,drift.length(),12.,dt)
  if drift.length()>.05: heading=heading.lerp(drift.normalized(),1.-exp(-dt*9.))
  coming=ease_(coming,clampf(angle_difference(faced,here.basis.get_euler().y)/dt,-5.,5.),12.,dt)
 last=here.origin
 faced=here.basis.get_euler().y
 if c!=null: tilt(c,dt)
 going=ease_(going,1. if speed>.12 else 0.,7.,dt)
 running=ease_(running,smoothstep(2.2,6.,speed),5.,dt)
 # ---- what it is up to ----
 var busy=1. if dead else 0.
 low=ease_(low,maxf(sit,busy),2.6,dt)
 # Up in a hurry, down at its leisure
 up=ease_(up,alarm*(1.-busy),9. if alarm>up else 2.2,dt)
 down=ease_(down,graze*(1.-alarm)*(1.-running)*(1.-busy),2.3 if graze>down and alarm<.1 else 8. if alarm>.1 else 3.,dt)
 crest=ease_(crest,maxf(alarm,.35*running)*(1.-busy),11. if alarm>crest else 2.,dt)
 body.set_instance_shader_parameter("crest",clampf(crest+.05*sin(breath*.7)+.10*crest*sin(breath*9.),0.,1.2))
 # ---- the gait ----
 var long=lerpf(lerpf(1.05,1.85,smoothstep(.2,1.5,speed)),3.75,smoothstep(1.8,7.,speed))+maxf(0.,speed-7.)*.30
 var duty=lerpf(.64,.37,smoothstep(1.5,6.5,speed))
 phase=fposmod(phase+speed*dt/long,1.)
 var turn=phase*TAU
 # The left foot carries it from 0 to duty, the right half a stride later
 var mid=turn-duty*PI
 var walk=going*(1.-running)
 drop=ease_(drop,.018+.085*walk+.135*running*going+.05*down+.02*absf(coming)*.3-.035*up*(1.-going),8.,dt)
 var bounce=walk*.022*cos(mid*2.)-running*going*.050*cos(mid*2.+.35)
 var across=-(walk*.050+running*.020)*going*cos(mid)
 if going<.5 and up<.3: across+=.020*sin(breath*.27)*(1.-going)
 lean=ease_(lean,-.02*walk-.13*running*going-.10*down+.13*up*(1.-going)+.05*low,6.,dt)
 var sunk=low*1.12*(1.-fallen)+fallen*1.30
 var pelvis=Transform3D(Basis.from_euler(Vector3(lean+going*(.018*walk*sin(mid*2.+.7)+.035*running*sin(mid*2.-.4)),going*.07*sin(mid)*(1.-.4*running),across*.55-clampf(coming*.05*speed*.25,-.14,.14)+1.32*fallen)),
  at("body")+Vector3(across+.35*fallen,-drop+bounce-sunk+slope.y*0.,.03*down-.05*up*(1.-going)))
 pelvis.origin.y-=sink(here,pelvis,dt) if fallen<=0. else 0.
 bones.set_bone_pose_position(index.body,pelvis.origin)
 var hips=pelvis.basis.get_rotation_quaternion()
 bones.set_bone_pose_rotation(index.body,hips)
 var puff=0. if dead else sin(breath)*(.012+.018*running)
 bend("chest",-.05*running*going*sin(mid*2.-.8)+.05*up*(1.-going),-going*.10*sin(mid)*(1.-.4*running))
 bones.set_bone_pose_scale(index.chest,Vector3(1.+puff,1.+puff*.7,1.))
 bones.set_bone_pose_scale(index.n1,Vector3(1./(1.+puff),1./(1.+puff*.7),1.))
 var ribs=pelvis*Transform3D(Basis(bones.get_bone_pose_rotation(index.chest)),at("chest")-at("body"))
 crane_(here,ribs,dt,open,mid,walk,dead)
 for i in 2: leg(i,here,pelvis,dt,long,duty,dead)
 # ---- tail: swings against the hips, tips down as it stretches up ----
 var wag=-going*.16*sin(mid)*(1.-.3*running)+.05*sin(breath*.41)*(0. if dead else 1.)-coming*.05
 bend("tail1",-lean*.8-.10*up+.10*running*going*cos(mid*2.),wag)
 bend("tail2",-lean*.5-.08*up+.13*running*going*cos(mid*2.-1.),wag*1.5)
 # ---- eyes ----
 awake-=dt
 if awake<-.14: awake=(1.8+4.*fposmod(breath*3.71,1.))*(1.8 if alarm>.5 else 1.)
 for e in eyes: e.visible=not dead and awake>0. and (sit<.5 or alarm>.2)

# ---- neck ----
# Every link is given a direction of its own, so its head stays level whatever the body under it is doing
func crane_(here:Transform3D,ribs:Transform3D,dt,open,mid,walk,dead):
 # Where to look: at the thing it has seen, or wherever it was told, with an idle glance now and then
 var want=gaze_
 var hang=here.affine_inverse()
 if sight!=null:
  var to=hang*sight-(ribs*(at("n1")-at("chest"))+Vector3(0.,.9*up+.3,-.2))
  want=Vector2(clampf(atan2(-to.x,-to.z),-2.2,2.2),clampf(atan2(to.y,Vector2(to.x,to.z).length()),-.9,1.25))
 elif gaze_==Vector2.ZERO and not dead:
  want=Vector2(.55*smoothstep(.2,.8,sin(breath*.23))-.55*smoothstep(.2,.8,sin(breath*.19+2.)),.10*sin(breath*.31))*(1.-down)*(1.-running)
 want.x-=coming*.12
 look=look.lerp(want,1.-exp(-dt*(9. if alarm>.5 else 3.5)))
 # A bird's head waits while its body walks on, then darts forward to catch up: twice a stride
 var u=fposmod(mid/PI+.15,1.)
 var hold_=lerpf(1.,-1.,u/.62) if u<.62 else lerpf(-1.,1.,smoothstep(0.,1.,(u-.62)/.38))
 bob=ease_(bob,-hold_*walk*(1.-down),26.,dt)
 # ---- the stroke: down on the glass, dragged in, lifted, reached out again to the other side ----
 var pull=0.
 var lift=0.
 var over=0.
 if down>.02 and dt>0.:
  stroke+=dt/1.25
  if stroke>=1.:
   stroke-=1.
   side_=-side_
 if down>.02:
  pull=smoothstep(.04,.66,stroke)-smoothstep(.70,1.,stroke)
  lift=sin(PI*clampf((stroke-.66)/.34,0.,1.))
  over=side_*lerpf(1.,-1.,smoothstep(.04,.66,stroke)) if stroke<.66 else -side_
 drag=clampf(sin(PI*clampf(stroke/.66,0.,1.))*1.4,0.,1.) if stroke<.66 else 0.
 # ---- how each link points ----
 var turns=[]
 var base=ribs*(at("n1")-at("chest"))
 var free=[]
 for i in 7:
  var a=STAND[i]
  a=lerpf(a,RUN[i],running)
  # The base goes first and the head follows it up
  a=lerpf(a,TALL[i],smoothstep(.05*i,.70+.05*i,up))
  a+=[0.,-9.,-12.,3.,7.,5.,0.][i]*bob
  free.append(a)
 var nod=look.y*up+look.y*.5*(1.-up)
 free[5]+=rad_to_deg(nod)*.22
 free[4]+=rad_to_deg(nod)*.12
 free[6]+=rad_to_deg(nod)*.85
 if dead or fallen>0.:
  for i in 7: free[i]=lerpf(free[i],[-95.,-104.,-98.,-92.,-90.,-90.,-100.][i],smoothstep(0.,1.,fallen))
 var yaw=look.x*(1.-down)+.20*over*down
 if down>.001:
  # However far it must stoop for the comb to sit on the ground just there
  var reach_=[]
  for i in 7: reach_.append(lerpf(FAR[i],NEAR[i],pull))
  var lo=.35
  var hi=1.45
  for k in 9:
   var t=(lo+hi)*.5
   var try=[]
   for i in 7: try.append(lerpf(STAND[i],reach_[i],t))
   var tip=lipped(base,try,yaw,over)
   if tip.y>earth(tip,here)+.012+.11*lift: lo=t
   else: hi=t
  for i in 7: free[i]=lerpf(free[i],lerpf(STAND[i],reach_[i],lo),smoothstep(0.,1.,down))
 for i in 7: turns.append(aim(i,free[i],yaw,over))
 var from=ribs.basis.get_rotation_quaternion()
 for i in 7:
  bones.set_bone_pose_rotation(index[NECK[i]],from.inverse()*turns[i])
  from=turns[i]
 # Grinding what it has combed up, now and then, and gaping when it calls
 jaw=ease_(jaw,open,20.,dt)
 var chew=.045*maxf(0.,sin(breath*3.1))*(1.-up)*(1.-down)*smoothstep(.1,.6,sin(breath*.17+1.))+.05*down*lift
 bend("jaw",-(jaw*.36+chew+.10*fallen))
 # ---- the pouch: a slack weight that lags whatever its throat does ----
 var neck_=turns[1]
 var now=neck_.get_euler()
 var goal=Vector2(clampf(-now.x*.55,-.6,.5)+.10*running*sin(mid*2.),clampf(-now.y*.3,-.3,.3)+.10*walk*sin(mid))
 if dt>0.:
  var h=minf(dt,.03)
  swing_go+=((goal-swing)*90.-swing_go*7.5)*h
  swing+=swing_go*h
 bend("pouch",swing.x,0.,swing.y)
 # Where the comb is, for whoever wants to pour salt off it
 var tip=here*lipped(base,free,yaw,over)
 if scraped!=null and before!=null and dt>0. and down>.9 and drag>.05: scraped.call(tip,(tip-before)/dt,drag)
 before=tip
 comb=tip
func aim(i,angle,yaw,over):
 var share=0.
 for k in i+1: share+=TWIST[k]
 return Quaternion(Vector3.UP,yaw*share)*Quaternion(Vector3.BACK,-.10*over*down*share)*Quaternion(Vector3.RIGHT,deg_to_rad(angle-STAND[i]))
func lipped(base:Vector3,angles,yaw,over) -> Vector3:
 var p=base
 for i in 6: p+=aim(i,angles[i],yaw,over)*(at(NECK[i+1])-at(NECK[i]))
 return p+aim(6,angles[6],yaw,over)*(LIP-at("head"))

# How far the hips must come down for both feet to reach their ground: downhill, or at full stretch. It starts sinking
# while a foot is still on its way down
func sink(here:Transform3D,pelvis:Transform3D,dt):
 var hang=here.affine_inverse()
 var must=0.
 var soon=0.
 for l in legs:
  if l.held==null: continue
  var swinging=l.step<1.
  var spot=hang*(l.land if swinging else l.held)+Vector3(0.,l.toe.y,0.)
  var heel=0. if swinging else heel_for(spot.z-l.toe.z)
  var ankle=spot+Quaternion(Vector3.UP,angle_difference(faced,l.turn))*Quaternion(Vector3.RIGHT,heel)*(l.ankle-l.toe)
  var root=pelvis*(l.hip-at("body"))
  var flat_=Vector2(ankle.x-root.x,ankle.z-root.z).length()
  var need=clampf(root.y-ankle.y-sqrt(maxf(0.,LEG*LEG-flat_*flat_)),0.,.45)
  if swinging: soon=maxf(soon,need*smoothstep(.15,.95,l.step))
  else: must=maxf(must,need)
 sunk_=maxf(must,ease_(sunk_,maxf(soon,must),16. if soon>sunk_ else 7.,dt))
 return sunk_
# The heel comes up as a foot is left behind
func heel_for(behind): return -lerpf(.80,.95,running)*smoothstep(.12,.66,behind)

# ---- legs ----
# A foot stays exactly where it came down until its turn to swing, and lands where the body will want it
func leg(i,here:Transform3D,pelvis:Transform3D,dt,long,duty,dead):
 var l=legs[i]
 var hang=here.affine_inverse()
 var home=Vector3(l.toe.x+l.m*.02*up,0.,l.toe.z-.03*down-.16*low)
 if l.held==null:
  l.held=here*Vector3(home.x,earth(home,here),home.z)
  l.turn=faced
  l.step=1.
 var moving=speed>.14
 var p=fposmod(phase+.5*i,1.)
 var other=legs[1-i]
 if l.step>=1. and not dead and dt>0.:
  var q=hang*l.held
  var out=Vector2(q.x-home.x,q.z-home.z).length()
  var twisted=absf(angle_difference(l.turn,faced))
  # Walking it goes by the beat. Standing, only when it has been turned or shoved off its feet
  if (moving and p>=duty and p<duty+(1.-duty)*.6) or (not moving and other.step>=1. and (out>.17 or twisted>.34)) or (out>.95 and other.step>.5):
   l.step=0.
   l.from=l.held
   l.from_turn=l.turn
   l.off=l.heel
   l.long=clampf((1.-duty)*long/maxf(speed,.3)*(1.-(p-duty)/(1.-duty)),.15,.62) if moving and p>=duty else .40
 var lift=0.
 var heel=0.
 var curl=0.
 if l.step<1.:
  l.step=minf(1.,l.step+dt/l.long)
  var s=l.step
  # Where home will be when it lands, and half a stance further on
  var left=(1.-s)*l.long
  var land=Quaternion(Vector3.UP,coming*left)*home+heading*speed*left+(heading*duty*long*.5 if moving else Vector3.ZERO)
  land.y=earth(land,here)
  l.land=here*land
  var k=smoothstep(0.,1.,s)
  l.held=l.from.lerp(here*land,k)
  l.turn=lerp_angle(l.from_turn,faced+coming*left,k)
  lift=pow(sin(PI*(s+.10*s*(1.-s))),1.4)*lerpf(.12 if moving else .09,.46,running)
  # Toes trail and curl as it leaves, then reach out flat, a touch raised, to land
  heel=lerpf(l.off,-lerpf(.95,1.35,running)*(1. if moving else .45),smoothstep(0.,.28,s))
  heel=lerpf(heel,.16*going,smoothstep(.40,.90,s))*(1.-smoothstep(.93,1.,s))
  curl=-.75*sin(PI*clampf(s*1.15,0.,1.))*(1. if moving else .5)
  if l.step>=1. and stepped!=null: stepped.call(l.held)
 else:
  heel=heel_for((hang*l.held).z-l.toe.z)
 l.heel=heel
 l.lift=lift
 var spot=hang*l.held
 spot.y+=lift+l.toe.y
 var face=Quaternion(Vector3.UP,angle_difference(faced,l.turn))
 var root=pelvis*(l.hip-at("body"))
 var foot=face*Quaternion(Vector3.RIGHT,heel)
 if fallen>0.:
  # Over on its side, legs half folded and slack
  var slack=pelvis.basis.get_rotation_quaternion()
  var k=smoothstep(0.,1.,fallen)
  spot=spot.lerp(root+slack*Vector3(0.,-.92-.25*i,-.55+.75*i),k)
  foot=foot.slerp(slack*Quaternion(Vector3.RIGHT,-.7),k)
  face=face.slerp(slack*Quaternion(Vector3.RIGHT,-1.1),k)
 # If the leg will not reach, the heel gives before the toes do
 var ankle=spot+foot*(l.ankle-l.toe)
 for k in 4:
  var over_=(ankle-root).length()-LEG
  if over_<=0. or fallen>0.: break
  heel-=minf(.5,over_*5.+.05)
  foot=face*Quaternion(Vector3.RIGHT,heel)
  ankle=spot+foot*(l.ankle-l.toe)
 bend_leg(l,pelvis,root,ankle,foot,face*Quaternion(Vector3.RIGHT,heel*.55+curl) if l.step<1. else face)

func bend_leg(l,pelvis:Transform3D,root:Vector3,ankle:Vector3,foot:Quaternion,toes:Quaternion):
 # The whole leg leans out from the hip in one plane, then folds within it
 var body_=pelvis.basis.get_rotation_quaternion()
 var v=body_.inverse()*(ankle-root)
 var across=Vector2(v.x,v.y).length()
 var out=atan2(v.x,-v.y)-asin(clampf(l.wide/maxf(across,.05),-.9,.9))
 var plane=body_*Quaternion(Vector3.BACK,out)
 v=plane.inverse()*(ankle-root)
 var to=flat2(v)
 var la=l.shin.length()
 var lb=l.rod.length()
 # The thigh stays up inside the haunch: it swings a little with the foot, and more as the leg is picked up
 var short=clampf(1.69-to.length(),0.,1.2)
 var swing_=clampf(-.55*(to.y+.107)+.62*short,-.60,.85)
 var knee=l.thigh.rotated(swing_)
 var gap=to-knee
 var full=(la+lb)*.996
 if gap.length()>full:
  # Straightened right out, the thigh turns to help
  for k in 4:
   if gap.length()<=full: break
   swing_+=clampf(angle_difference(knee.angle(),to.angle()),-.12,.12)
   knee=l.thigh.rotated(swing_)
   gap=to-knee
 var d=clampf(gap.length(),absf(la-lb)+.06,full)
 var bent=acos(clampf((la*la+d*d-lb*lb)/(2.*la*d),-1.,1.))
 # Its ankle, halfway down, always folds behind it, like any bird's
 var one=gap.angle()-bent
 var shin=Vector2.from_angle(one)*la
 var two=(Vector2.from_angle(gap.angle())*d-shin).angle()
 var q1=plane*Quaternion(Vector3.RIGHT,swing_)
 var q2=plane*Quaternion(Vector3.RIGHT,angle_difference(l.shin.angle(),one))
 var q3=plane*Quaternion(Vector3.RIGHT,angle_difference(l.rod.angle(),two))
 bones.set_bone_pose_rotation(l.bones[0],body_.inverse()*q1)
 bones.set_bone_pose_rotation(l.bones[1],q1.inverse()*q2)
 bones.set_bone_pose_rotation(l.bones[2],q2.inverse()*q3)
 bones.set_bone_pose_rotation(l.bones[3],q3.inverse()*foot)
 bones.set_bone_pose_rotation(l.bones[4],foot.inverse()*toes)
