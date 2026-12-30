extends Node3D
# A sculpted, skinned animal. Models come from art/*.py through art/bake.gd.
# The game keeps turning its plain hip, head and tail nodes; follow() copies those onto the
# skeleton and adds what they can't do: knees, hocks, paws, jaw and breathing.

const MODELS={"shardback":preload("res://models/shardback.res"),"shardback_ball":preload("res://models/shardback_ball.res"),"grimmaw":preload("res://models/grimmaw.res"),"fleetling":preload("res://models/fleetling.res"),"strider":preload("res://models/strider.res"),"strider_bones":preload("res://models/strider_bones.res"),"relay":preload("res://models/relay.res")}
# How each one moves. Pairs are walk then run. toe runs from the last leg joint to the ball of the foot, front then hind.
const WAYS={
 "grimmaw":{"toe":[Vector3(0,-.16,-.115),Vector3(0,-.33,-.155)],"runs":[2.9,6.],"stride":[1.15,2.5],"trot":0.,"top":6.5,"duty":[.62,.3],"lift":[.17,.3,.24],"bounce":.05,"pitch":.09,"arch":.13,"gallop":[.5,0.,.62,.12],"lie":{"f":[-.22,1.3,-1.08],"h":[1.07,-1.53,.46]}},
 "fleetling":{"toe":[Vector3(0,-.355,-.095),Vector3(0,-.445,-.13)],"tip":-.04,"lock":.3,"fold":[1.1,1.8,.75,1.2],"runs":[2.6,7.],"stride":[.95,3.3],"trot":.32,"top":9.,"duty":[.62,.25],"lift":[.13,.26,.2],"bounce":.1,"pitch":.1,"arch":.14,"gallop":[.46,0.,.56,.08]},
 # Low and wide: size scales the dips and sways, which are set for taller animals
 "shardback":{"toe":[Vector3(0,-.062,-.045),Vector3(0,-.075,-.075)],"runs":[1.8,3.4],"stride":[.44,.95],"trot":.14,"top":3.,"duty":[.64,.42],"lift":[.055,.09,.08],"bounce":.022,"pitch":.07,"arch":.05,"gallop":[.5,0.,.62,.12],"size":.3},
 # Walks by its own rules, in strider_body.gd
 "strider":{"toe":[Vector3(0,-1.6,-.2),Vector3(0,-1.72,-.28)],"tip":-.62,"lock":.22,"fold":[1.05,1.6,.7,1.1]}}
const SHADER=preload("res://beast.gdshader")
const PAINTED=preload("res://beast_painted.gdshader")
const EYE=preload("res://beast_eye.gdshader")
# An iris, its paler middle, half the width and height of the pupil, and how far round the ball the iris reaches
const GAZES={"fleetling":["145a74","56b3c2",Vector2(.64,.19),1.2],"shardback":["a8540f","f2bd4e",Vector2(.22,.44),1.12],"ambermaw":["6e2e08","d8902e",Vector2(.42,.27),1.2],"lanternback":["2e1508","9a5a26",Vector2(.40,.40),1.25],"cinderling":["b84408","ffb840",Vector2(.25,.30),1.25,.55],"stormback":["a84a04","f59a1c",Vector2(.16,.40),1.45,.5],"weatherjack":["1d1408","6b5222",Vector2(.62,.62),1.36,.05],"sicklefin":["5a1d06","c9702a",Vector2(.11,.46),1.42,.06],
 "saltbill":["9c3a14","cf6a34",Vector2(.34,.34),1.14,.03],"glarewing":["a33a06","ff9a30",Vector2(.27,.27),1.22,.10]}
# Where the dye goes on one you have been feeding: half its width, front, back, and how low
const DYE={"shardback":Vector4(.15,-2.72,-1.3,1.2),"shardback_ball":Vector4(.15,-1.1,1.15,.2),"ambermaw":Vector4(.13,-2.75,-1.3,1.4)}
static var gazes={}
static func gaze(kind):
 if not gazes.has(kind):
  var m=ShaderMaterial.new()
  m.shader=EYE
  m.set_shader_parameter("iris",Color(GAZES[kind][0]))
  m.set_shader_parameter("inner",Color(GAZES[kind][1]))
  m.set_shader_parameter("pupil",GAZES[kind][2])
  m.set_shader_parameter("wide",GAZES[kind][3])
  if GAZES[kind].size()>4: m.set_shader_parameter("glow",GAZES[kind][4])
  gazes[kind]=m
 return gazes[kind]
# Animals with a skin of their own keep it inside the model: [with hide, without], made once each
static var coats={}
static func coat(kind,bare):
 if not MODELS[kind].has_meta("skin"): return material(bare)
 if not coats.has(kind):
  var skin=MODELS[kind].get_meta("skin")
  var m=ShaderMaterial.new()
  m.shader=PAINTED
  m.set_shader_parameter("paint",ImageTexture.create_from_image(skin[0]))
  m.set_shader_parameter("relief",ImageTexture.create_from_image(skin[1]))
  m.set_shader_parameter("skins",material(false).get_shader_parameter("skins"))
  m.set_shader_parameter("stripe",DYE.get(kind,Vector4.ZERO))
  var without=m.duplicate()
  without.set_shader_parameter("skinned",1.)
  coats[kind]=[m,without]
 return coats[kind][1 if bare else 0]
static var plain
static var flayed
var bones
var body
var index={}
var rest=[]
var way
var kind=""
var jaw=0.
var sag=0.
var lying=0.
# Gait: where it is in its stride, how fast, how much of a run, and which way it is travelling
var phase=randf()
var speed=0.
var going=0.
var heading=Vector3.FORWARD
var last=null
# How the ground rises to the right and to the rear, so feet sit on hills
var slope=Vector2.ZERO
var rises=Vector2.ZERO
var next_look=0.
var limbs=[]
# Belly down, forearms out in front, hind feet tucked beside it
const LIE={"f":[-.6,2.1,-1.5],"h":[.9,-1.45,1.95]}
var breath=randf()*6.
# Where the game wants each foot, on top of the walk: front left, hind left, front right, hind right
var paws=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
# How big it stands against its sculpt, for the few things measured in both
var stands=1.
# Radians a second it is coming round, for the ones that step round instead of swivelling
var coming=0.
var faced=null
var gone=1.
# The Shardback curls until its other model, the ball, can take over
var ball=null
var curled=0.
const TUCK={"chest":-.7,"neck":-.8,"head":-.7,"tail1":.9,"tail2":.8,"tail3":.6}
const FOLD={"f":[1.,.9,-1.1],"h":[-.9,-1.,1.2]}
const BALL=.275

static func material(bare):
 if plain==null:
  plain=ShaderMaterial.new()
  plain.shader=SHADER
  var skins=Texture2DArray.new()
  skins.create_from_images(preload("res://models/skins.res").get_meta("layers"))
  plain.set_shader_parameter("skins",skins)
  # The same painted rock as the crags
  preload("res://landing_surfaces.gd").bind_material(plain,2)
  flayed=plain.duplicate()
  flayed.set_shader_parameter("skinned",1.)
 return flayed if bare else plain

func setup(which):
 kind=which
 var mesh=MODELS[kind]
 way=WAYS[kind.trim_suffix("_bones")]
 bones=Skeleton3D.new()
 add_child(bones)
 for b in mesh.get_meta("bones"):
  var i=bones.add_bone(b[0])
  index[b[0]]=i
  var at=Vector3(b[2][0],b[2][1],b[2][2])
  rest.append(at)
  if b[1]>=0: bones.set_bone_parent(i,b[1])
  bones.set_bone_rest(i,Transform3D(Basis(),at-(rest[b[1]] if b[1]>=0 else Vector3.ZERO)))
 bones.reset_bone_poses()
 body=MeshInstance3D.new()
 body.mesh=mesh
 body.material_override=coat(kind,false)
 bones.add_child(body)
 body.skin=bones.create_skin_from_rest_transforms()
 body.skeleton=NodePath("..")
 measure()
 if kind=="shardback":
  ball=MeshInstance3D.new()
  ball.mesh=MODELS.shardback_ball
  ball.material_override=coat("shardback_ball",false)
  ball.position.y=BALL
  ball.visible=false
  add_child(ball)

# Each leg's bones flattened to its bending plane as (y,z), and the ball of the foot it stands on
func measure():
 for n in ["fl","hl","fr","hr"]:
  var a=at(n+"1")
  var b=at(n+"2")
  var c=at(n+"3")
  var u=Vector2(b.y-a.y,b.z-a.z)
  var v=Vector2(c.y-b.y,c.z-b.z)
  var front=n[0]=="f"
  limbs.append({"n":n,"front":front,"root":a,"ankle":c,"toe":way.toe[0 if front else 1],
   "la":u.length(),"lb":v.length(),"ua":u.angle(),"ub":v.angle(),"i":index[n+"1"],"j":index[n+"2"],"k":index[n+"3"]})
  # Hoofed legs have a joint above the hoof as well, so the one higher up can lock straight
  if index.has(n+"4"):
   var d=at(n+"4")
   limbs[-1].merge({"m":index[n+"4"],"fetlock":d,"b":v,"c":Vector2(d.y-c.y,d.z-c.z)})

func at(name): return rest[index[name]]
func bend(name,x,y=0.,z=0.): bones.set_bone_pose_rotation(index[name],Quaternion.from_euler(Vector3(x,y,z)))
func skinned(): body.material_override=coat(kind,true)

# legs: front left, hind left, front right, hind right
# Walk: one foot at a time, three down. Gallop: hind pair, then front pair, then all four in the air.
const WALK=[.25,0.,.75,.5]
func follow(c,dt,open):
 var tired=c.state in ["winded","stagger"]
 breath+=dt*(5.5 if tired else (1.3 if c.state=="sleep" else 2.2))
 var dead=c.state=="dead"
 jaw=lerpf(jaw,open,1.-exp(-dt*14.))
 # The lower jaw is two halves: they drop, then swing apart
 if index.has("jawl"):
  bend("jawl",-jaw*.75,jaw*.6)
  bend("jawr",-jaw*.75,-jaw*.6)
 elif index.has("jaw") and not index.has("neck2"): bend("jaw",-jaw*.6)
 var puff=0. if dead else sin(breath)*(.035 if tired else .014)
 bones.set_bone_pose_scale(index.chest,Vector3(1.+puff,1.+puff*.6,1.))
 # Undo the chest's swell further down so the head and paws hold still
 for n in ["neck","fl1","fr1"]: bones.set_bone_pose_scale(index[n],Vector3(1./(1.+puff),1./(1.+puff*.6),1.))
 # Speed and direction of travel, eased so it never snaps from stand to run
 var pace=0. if dead or c.state=="sleep" else c.pace
 var walks=pace
 if way.has("steps_round") and not dead:
  var now=c.global_rotation.y
  if faced!=null and dt>0.: coming=lerpf(coming,clampf(angle_difference(faced,now)/dt,-3.,3.),1.-exp(-dt*10.))
  faced=now
  pace=maxf(pace,absf(coming)*way.steps_round)
 speed=lerpf(speed,pace,1.-exp(-dt*9.))
 going=lerpf(going,1. if pace>.2 else 0.,1.-exp(-dt*9.))
 # The part of its steps that takes it anywhere
 if way.has("steps_round"): gone=lerpf(gone,walks/maxf(pace,.01) if pace>.2 else 1.,1.-exp(-dt*9.))
 if last!=null:
  var moved=c.global_basis.inverse()*(c.global_position-last)
  moved.y=0.
  if moved.length()>.002 and pace>.2: heading=heading.lerp(moved.normalized(),1.-exp(-dt*8.))
 last=c.global_position
 var run=smoothstep(way.runs[0],way.runs[1],speed)*going
 # Ground covered per stride, and the share of it each foot spends planted
 var long=lerpf(way.stride[0],way.stride[1],run)+maxf(0.,speed-way.top)*.12+maxf(0.,speed-1.1)*way.trot*(1.-run)
 var duty=lerpf(way.duty[0],way.duty[1],run)
 phase=fposmod(phase+speed*dt/long,1.)
 var turn=phase*TAU
 var size=way.get("size",1.)
 var dip=going*(size*(-.05-.02*run)+lerpf(.014*size*cos(turn*2.),way.bounce*sin(turn-2.2),run))
 var pitch=run*way.pitch*cos(turn-.9)
 var arch=-run*way.arch*cos(turn)
 var graze=grazing(c) if index.has("neck2") else 0.
 pitch-=graze*.1
 arch-=graze*.3
 dip-=graze*.15
 bones.set_bone_pose_position(index.body,at("body")+Vector3(0,dip,0))
 bend("body",pitch,0.,going*(1.-run)*way.get("sway",.03)*sin(turn))
 bend("chest",arch,going*(1.-run)*.04*sin(turn))
 var steady=-(pitch+arch)
 if index.has("neck2"): crane(c,dt,graze,run,steady,turn)
 else:
  bend("neck",c.head.rotation.x*.35+steady*.5+going*(1.-run)*.035*cos(turn*2.+1.))
  bend("head",c.head.rotation.x*.65+steady*.5,c.head.rotation.y,c.head.rotation.z)
 lying=lerpf(lying,1. if c.state=="sleep" and not ball else 0.,1.-exp(-dt*5.))
 if dead and not way.has("kneels"): limp(dt)
 elif ball and c.turned>.6: kick(c)
 else:
  var hips=Transform3D(Basis(Vector3.RIGHT,pitch),at("body")+Vector3(0,dip,0))
  var ribs=hips*Transform3D(Basis(Vector3.RIGHT,arch),at("chest")-at("body"))
  var ground=Transform3D(c.rig.basis,c.rig.position/stands).affine_inverse()
  var planted=duty*long/maxf(speed,.2)
  tilt(c,dt)
  for i in 4:
   var l=limbs[i]
   var p=fposmod(phase-lerpf(WALK[i],way.gallop[i],run),1.)
   var sweep=duty*long
   var along=0.
   var up=0.
   var foot=0.
   if p<duty:
    # Planted: the body passes over it
    var u=p/duty
    along=(.5-u)*sweep
   else:
    # Swinging: tuck, reach, set down toes up. It leaves and meets the ground at the ground's own speed,
    # so nothing jerks: the foot trails on a little, comes through, and is already drawing back as it lands.
    var u=(p-duty)/(1.-duty)
    var drag=(duty-1.)/duty
    along=(smoothstep(0.,1.,u)-.5+drag*u*(u-1.)*(2.*u-1.))*sweep
    var rise=sin(PI*(u+.12*u*(1.-u)))
    up=rise*rise*lerpf(way.lift[0],way.lift[1 if l.front else 2],run)
    foot=1.4*smoothstep(.38,.84,u)-.2*smoothstep(.84,1.,u)
   # The heel peels up late in the step and folds on into the swing without a pause
   foot=(foot-1.2*smoothstep(duty*lerpf(.62,.2,run),duty+.38*(1.-duty),p))*going
   var spot=l.ankle+l.toe+(heading*along*gone+Vector3.UP*up)*going+paws[i]
   if coming!=0.: spot+=Vector3(coming*spot.z,0,-coming*spot.x)*(along/sweep*planted*going)
   if not l.front: spot.z-=.06*size*run
   spot.y+=spot.x*slope.x+spot.z*slope.y
   var parent=ribs if l.front else hips
   if l.has("m"):
    stand(l,parent,ground,spot,foot*.8,folding(l,p,duty,run)*going,along*going)
    continue
   var goal=parent.affine_inverse()*(ground*(spot-Basis(Vector3.RIGHT,foot)*l.toe))
   reach(l,goal-(l.root-at("chest" if l.front else "body")),foot-c.rig.rotation.x-pitch-(arch if l.front else 0.))
 if lying>.01:
  for l in limbs:
   var to=way.get("lie",LIE)[l.n[0]]
   for q in [[l.i,to[0]],[l.j,to[1]],[l.k,to[2]]]:
    bones.set_bone_pose_rotation(q[0],bones.get_bone_pose_rotation(q[0]).slerp(Quaternion(Vector3.RIGHT,q[1]),lying))
   if l.has("m"): bones.set_bone_pose_rotation(l.m,bones.get_bone_pose_rotation(l.m).slerp(Quaternion(),lying))
 if c.has_meta("tail"):
  var wag=c.get_meta("tail").rotation.y
  var sway=going*(1.-run)*.09*sin(turn+.6)
  bend("tail1",sin(breath*.6)*.05-pitch*1.4-(run*.45 if index.has("neck2") else 0.),wag*.6+sway)
  bend("tail2",run*.1*cos(turn-1.6),wag*.8+sway)
  bend("tail3",run*.12*cos(turn-2.3),wag+sway)
 if ball: tuck(c,dt)
 # Eyes hang off the head node, so put it where the head bone really is
 var pose=bones.get_bone_global_pose(index.head)
 c.head.position=pose.origin

# Head and tail come in, the feet fold away, and the ball rolls on from there
func tuck(c,dt):
 var shut=c.state in ["curl","roll","sleep"]
 curled=move_toward(curled,1. if shut else 0.,dt/(.9 if c.state=="sleep" else .34 if shut else .5))
 if shut or curled>.7:
  if c.state=="roll": ball.rotation.x-=c.pace*dt/BALL
  # It rocks back before it goes
  elif c.state=="curl": ball.rotation.x=.55*smoothstep(.2,1.,curled)
  else: ball.rotation.x=lerp_angle(ball.rotation.x,0.,1.-exp(-dt*7.))
 var k=smoothstep(0.,1.,curled)
 if k>0.:
  for n in TUCK: bones.set_bone_pose_rotation(index[n],bones.get_bone_pose_rotation(index[n])*Quaternion(Vector3.RIGHT,TUCK[n]*k))
  for l in limbs:
   var to=FOLD[l.n[0]]
   for q in [[l.i,to[0]],[l.j,to[1]],[l.k,to[2]]]: bones.set_bone_pose_rotation(q[0],bones.get_bone_pose_rotation(q[0]).slerp(Quaternion(Vector3.RIGHT,q[1]),k))
 ball.visible=curled>.7
 body.visible=not ball.visible
 ball.scale=Vector3.ONE*lerpf(.88,1.,smoothstep(.7,1.,curled))
 # A roll skips over the bumps
 ball.position.y=BALL+(.035*absf(sin(ball.rotation.x*.9)) if c.state=="roll" else 0.)
# On its back: every leg goes its own way, fast, and gets nowhere
func kick(c):
 for i in 4:
  var l=limbs[i]
  var u=breath*2.6+i*1.9
  var way=1. if l.front else -1.
  bones.set_bone_pose_rotation(l.i,Quaternion(Vector3.BACK,.18*sin(u*.7)*signf(l.root.x))*Quaternion(Vector3.RIGHT,.65*sin(u)))
  bones.set_bone_pose_rotation(l.j,Quaternion(Vector3.RIGHT,way*(.45+.5*sin(u+1.1))))
  bones.set_bone_pose_rotation(l.k,Quaternion(Vector3.RIGHT,-way*(.2+.5*sin(u+2.))))

func tilt(c,dt):
 next_look-=dt
 if next_look<=0.:
  next_look=.08
  var w=c.get_parent().g.world
  var p=c.global_position
  var x=c.global_basis.x*.3
  var z=c.global_basis.z*.45
  # On a floor or a rock it stands level
  rises=Vector2.ZERO
  if absf(p.y-w.height(p.x,p.z))<.12:
   rises=Vector2((w.height(p.x+x.x,p.z+x.z)-w.height(p.x-x.x,p.z-x.z))/.6,(w.height(p.x+z.x,p.z+z.z)-w.height(p.x-z.x,p.z-z.z))/.9).clamp(Vector2(-.45,-.45),Vector2(.45,.45))
 slope=slope.lerp(rises,1.-exp(-dt*12.))

# A long neck: down to the ground to feed, up now and then to look about, stretched out flat in a run
func grazing(c):
 if c.state!="idle": return 0.
 return smoothstep(.4,.85,-c.head.rotation.x)*(1.-smoothstep(.45,.7,sin(breath*.21)))
func crane(c,dt,graze,run,steady,turn):
 var alive=c.state!="dead"
 sag=lerpf(sag,1. if c.state in ["winded","stagger"] else 0.,1.-exp(-dt*5.))
 var nod=going*(1.-run)*.05*cos(turn*2.+1.)
 var look=0.
 if alive and c.state=="idle": look=sin(breath*.37)*.45*(1.-graze)*(1.-going)
 bend("neck",steady*.5*(1.-graze)-graze*1.25-run*.5-sag*.55+nod,look*.3)
 bend("neck2",steady*.25*(1.-graze)-graze*.5-run*.12-sag*.35,look*.3)
 bend("head",steady*.25*(1.-graze)+graze*.9+run*.55+sag*.45-nod+(0. if alive else -.3),look*.6)
 # Chewing while it feeds
 bend("jaw",-jaw*.55-(graze*.12*(.5+.5*sin(breath*4.)) if alive else 0.))

# Bend shoulder, elbow and wrist (hip, knee and hock) so the ankle lands on a point
func reach(l,to,foot):
 var t=Vector2(Vector2(to.y,to.x-(l.ankle.x-l.root.x)).length()*signf(to.y),to.z)
 var full=l.la+l.lb
 var d=maxf(t.length(),absf(l.la-l.lb)+.05)
 # Ease into a straight leg; a hard stop makes the knee snap
 if d>full*.93: d=full*(.995-.065*exp(-(d/full-.93)/.065))
 var line=t.angle()
 var a=acos(clampf((l.la*l.la+d*d-l.lb*l.lb)/(2.*l.la*d),-1.,1.))
 var upper=line+(-a if l.front else a)
 var lower=(Vector2.from_angle(line)*d-Vector2.from_angle(upper)*l.la).angle()
 var one=angle_difference(l.ua,upper)
 var two=angle_difference(l.ub,lower)
 var out=atan2(to.x-(l.ankle.x-l.root.x),-to.y)
 bones.set_bone_pose_rotation(l.i,Quaternion(Vector3.BACK,out)*Quaternion(Vector3.RIGHT,one))
 bones.set_bone_pose_rotation(l.j,Quaternion(Vector3.RIGHT,two-one))
 bones.set_bone_pose_rotation(l.k,Quaternion(Vector3.RIGHT,foot-two))
# A hoofed leg folds one way only: locked while it carries weight, tucked while it swings.
# How far the front knee or the hock is folded at this point in the stride:
func folding(l,p,duty,run):
 if p<duty: return 0.
 var s=sin(PI*pow((p-duty)/(1.-duty),.8))
 return s*s*(-lerpf(way.fold[0],way.fold[1],run) if l.front else lerpf(way.fold[2],way.fold[3],run))
# Set that fold first, then let shoulder and elbow (hip and knee) put the hoof on its spot.
# frame maps a level space at the animal's feet into the skeleton. tilt is the hoof rolling over its toe.
func stand(l,parent,frame,ball,tilt,fold,along):
 var tip=ball+Vector3(0,0,way.tip)
 var ankle=tip+Basis(Vector3.RIGHT,tilt)*(l.fetlock-l.ankle-l.toe-Vector3(0,0,way.tip))
 # The shoulder blade and pelvis swing a little with the leg
 var base=l.root-at("chest" if l.front else "body")+Vector3(0,0,-along*.2)
 bones.set_bone_pose_position(l.i,base)
 var to=parent.affine_inverse()*(frame*ankle)-base
 # Weight on a front leg stands it up straight
 if l.front: fold+=way.lock
 var low=l.b+l.c.rotated(fold)
 var lb=low.length()
 var side=to.x-(l.fetlock.x-l.root.x)
 var t=Vector2(Vector2(to.y,side).length()*signf(to.y),to.z)
 var full=l.la+lb
 var d=maxf(t.length(),absf(l.la-lb)+l.la*.1)
 if d>full*.97: d=full*(.998-.028*exp(-(d/full-.97)/.028))
 var line=t.angle()
 var a=acos(clampf((l.la*l.la+d*d-lb*lb)/(2.*l.la*d),-1.,1.))
 var upper=line+(-a if l.front else a)
 var lower=(Vector2.from_angle(line)*d-Vector2.from_angle(upper)*l.la).angle()
 var one=angle_difference(l.ua,upper)
 var two=angle_difference(low.angle(),lower)
 var i=Quaternion(Vector3.BACK,atan2(side,-to.y))*Quaternion(Vector3.RIGHT,one)
 var j=Quaternion(Vector3.RIGHT,two-one)
 var k=Quaternion(Vector3.RIGHT,fold)
 bones.set_bone_pose_rotation(l.i,i)
 bones.set_bone_pose_rotation(l.j,j)
 bones.set_bone_pose_rotation(l.k,k)
 bones.set_bone_pose_rotation(l.m,((parent.basis*Basis(i*j*k)).inverse()*frame.basis*Basis(Vector3.RIGHT,tilt)).orthonormalized().get_rotation_quaternion())
func limp(dt):
 for l in limbs:
  var to=[-.15,-.45,-.5] if l.front else [.25,-.35,-.4]
  for q in [[l.i,to[0]],[l.j,to[1]],[l.k,to[2]]]:
   bones.set_bone_pose_rotation(q[0],bones.get_bone_pose_rotation(q[0]).slerp(Quaternion(Vector3.RIGHT,q[1]),1.-exp(-dt*8.)))
  if l.has("m"): bones.set_bone_pose_rotation(l.m,bones.get_bone_pose_rotation(l.m).slerp(Quaternion(Vector3.RIGHT,-.35),1.-exp(-dt*8.)))
