extends Node3D
# Rescue owns location and progression. All positions below are in model space.
const MODEL=preload("res://models/issa.res")
const IDLE="Idle_7"
const TALK="Hand_on_Hip_Gesture"
const WALK="Walking_Woman"
const WORK="Work"
# Her feet meet the ground at this speed
const WALK_SPEED=1.97
const EYE_HEIGHT=1.94
# How far each joint of a finger closes round her own arm
const HOLD=[.72,.68,.42]
const HOLD_THUMB=[-.27,.02,.16]
# Centres in the Head joint's local axes, in the same order as the gaze controls.
const EYES=[Vector3(-.044,.0677,.1136),Vector3(.044,.0677,.1136),
 Vector3(-.051,.0987,.1144),Vector3(.051,.0987,.1144)]
var skeleton=Skeleton3D.new()
var body=MeshInstance3D.new()
var lids=MeshInstance3D.new()
var eyes=MeshInstance3D.new()
var pendant=MeshInstance3D.new()
var material=ShaderMaterial.new()
var index={}
var clips=MODEL.get_meta("clips").merged({WORK:preload("res://models/home_clips.res").get_meta("issa")})
var fps=MODEL.get_meta("fps")
var gaze_controls=[]
var curls=[]
var upper_body=[]
var clock=0.
var speech=0.
var gesture=0.
var talk_time=0.
var cold=1.
var carrying=false
var turning=false
var interest=0.
var dart=Vector2.ZERO
var dart_goal=Vector2.ZERO
var dart_wait=0.
var glance=Vector2.ZERO
var glance_wait=4.
var glance_time=0.
# Somebody other than the player she is listening to or teasing
var attend=null
# How fast she is walking, whether her hands are busy, and which way she has to face for it
var stride=0.
var working=false
var heading=null
var walk=0.
var walk_time=0.
var busy=0.
var busy_time=0.
var away=0.
var chance=RandomNumberGenerator.new()

func _init():
 add_child(skeleton)
 var rest=[]
 for b in MODEL.get_meta("bones"):
  var i=skeleton.add_bone(b[0])
  var parent=int(b[1])
  index[b[0]]=i
  var joint=b[2]
  rest.append(joint)
  upper_body.append(b[0]=="Spine" or (parent>=0 and upper_body[parent]))
  if parent>=0: skeleton.set_bone_parent(i,parent)
  skeleton.set_bone_rest(i,Transform3D(Basis(),joint-(rest[parent] if parent>=0 else Vector3.ZERO)))
 skeleton.reset_bone_poses()
 body.mesh=MODEL
 lids.mesh=MODEL.get_meta("lids")
 eyes.mesh=MODEL.get_meta("eyes")
 pendant.mesh=MODEL.get_meta("pendant")
 material.shader=preload("res://issa.gdshader")
 eyes.material_override=material
 for pair in ["Lower","Upper"]:
  for side in ["R","L"]:
   var suffix="_"+pair+"_"+side
   gaze_controls.append([eyes.find_blend_shape_by_name("GazeX"+suffix),eyes.find_blend_shape_by_name("GazeZ"+suffix)])
 for side in ["Left","Right"]:
  # Each finger folds toward the palm around its own knuckle, and the thumb across it
  var across=rest[index[side+"HandIndex1"]]-rest[index[side+"HandPinky1"]]
  var palm=(rest[index[side+"HandMiddle1"]]-rest[index[side+"Hand"]]).cross(across).normalized()*(1. if side=="Left" else -1.)
  for finger in ["Pinky","Ring","Middle","Index","Thumb"]:
   var base=side+"Hand"+finger
   var line=rest[index[base+"3"]]-rest[index[base+"2"]]
   var fold=palm if finger!="Thumb" else palm*.8-across.normalized()*.6
   curls.append([[index[base+"1"],index[base+"2"],index[base+"3"]],line.cross(fold).normalized(),finger=="Thumb"])
 var skin=skeleton.create_skin_from_rest_transforms()
 for part in [body,lids,eyes,pendant]:
  skeleton.add_child(part)
  part.skin=skin
  part.skeleton=NodePath("..")
  part.extra_cull_margin=.45
  part.lod_bias=2.5
 # Match Issa's original in-game height and the rescue camera.
 skeleton.scale=Vector3.ONE*1.14

func sample_clip(name,time,amount=1.):
 var clip=clips[name]
 var f=fposmod(time*fps,clip.frames.size()-1)
 var k=floori(f)
 var root=clip.roots[k].lerp(clip.roots[k+1],f-k)
 if name!=TALK: skeleton.set_bone_pose_position(0,root if amount>=1. else skeleton.get_bone_pose_position(0).lerp(root,amount))
 var a=clip.frames[k]
 var b=clip.frames[k+1]
 for i in a.size():
  if name==TALK and not upper_body[i]: continue
  var rot=a[i].slerp(b[i],f-k)
  if amount<1.: rot=skeleton.get_bone_pose_rotation(i).slerp(rot,amount)
  skeleton.set_bone_pose_rotation(i,rot)

func pose_joint(joint,q,amount=1.):
 var i=index[joint]
 skeleton.set_bone_pose_rotation(i,skeleton.get_bone_pose_rotation(i).slerp(q,amount))

func hands(t,grip):
 # The takes carry the fingers, which never keep quite still. In the cold they close round her arms.
 for data in curls:
  var stir=.026*sin(t*2.1+data[0][0]*.35)*(.5 if data[2] else 1.)
  for k in 3:
   var rot=skeleton.get_bone_pose_rotation(data[0][k])
   if grip>0.: rot=rot.slerp(Quaternion(data[1],(HOLD_THUMB if data[2] else HOLD)[k]),grip)
   skeleton.set_bone_pose_rotation(data[0][k],rot*Quaternion(data[1],stir*[1.,.8,.5][k]))

# 1 when shut. Each pair keeps its own beat, but where a blink falls in that beat
# wanders, and about one in seven is a double. Eyes shut faster than they open.
func blink_at(t,beat,latest,seed):
 var turn=floorf(t/beat)
 var luck=fposmod(sin(turn*seed)*43758.5,1.)
 var since=t-turn*beat-latest+1.9*luck
 var shut=lid_shut(since)
 if fposmod(luck*7.31,1.)>.86: shut=maxf(shut,lid_shut(since-.44))
 return shut

func lid_shut(since):
 return 1.-smoothstep(.028,.114 if since<0. else .165,absf(since))

# All four eyes hold on the player while the head moves. Now and then the small
# upper pair looks elsewhere for a moment. Out of reach they all drift.
func look_at_player(g,dt,near,down):
 var head=skeleton.global_transform*skeleton.get_bone_global_pose(index.Head)
 var seen=g.to_global(attend) if attend!=null else g.cam.global_position if g.cam else g.pos+Vector3.UP*1.66
 var target=head.affine_inverse()*seen
 var ahead=target-Vector3(0,.083,.114)
 var facing=near and ahead.z>0. and absf(atan2(ahead.x,ahead.z))<1.2
 interest=(1. if facing else 0.) if dt==0. else lerpf(interest,1. if facing else 0.,1.-exp(-7.*dt))
 dart_wait-=dt
 if dart_wait<=0.:
  dart_wait=chance.randf_range(.6,2.)
  dart_goal=Vector2(chance.randf_range(-.036,.036),chance.randf_range(-.024,.024))
 dart=dart.lerp(dart_goal,1.-exp(-45.*dt))
 glance_time-=dt
 glance_wait-=dt
 if glance_wait<=0.:
  glance_time=chance.randf_range(.55,1.4)
  glance_wait=glance_time+chance.randf_range(3.5,9.)
  glance=Vector2([-1.,1.][chance.randi()%2]*chance.randf_range(.42,.66),chance.randf_range(-.2,.26))
 away=move_toward(away,1. if glance_time>0. else 0.,dt*10.)
 var idle=Vector2(.054*sin(clock*1.7),.034*cos(clock*2.3)-.09*down)
 for i in EYES.size():
  var to=target-EYES[i]
  # GazeX moves toward model +X on both sides and GazeZ lifts the pupil.
  var at=Vector2(atan2(to.x,maxf(.001,to.z)),atan2(to.y,maxf(.001,to.z)))*1.65
  if i>=2: at=at.lerp(glance,smoothstep(0.,1.,away))
  var look=(idle.lerp(at.limit_length(),interest)+dart).limit_length()
  eyes.set_blend_shape_value(gaze_controls[i][0],look.x)
  eyes.set_blend_shape_value(gaze_controls[i][1],look.y)

func pose(g,dt,stranded,held):
 clock+=dt
 if held!=carrying:
  carrying=held
  for part in [body,lids,eyes,pendant]:
   part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if held else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  if not held: rotation=Vector3.ZERO
 var distance=g.pos.distance_to(position)
 if not held and distance>35. and dt>0.: return
 cold=move_toward(cold,1. if stranded or held else 0.,dt*.55)
 var t=clock
 var breath=sin(t*2.42)+.18*sin(t*4.84)
 var shake=cold*(.5+.5*sin(t*3.7))*sin(t*43.)
 var talk=g.message_time>0. and g.channel.begins_with("ISSA") and g.mode=="play"
 speech=move_toward(speech,1. if talk else 0.,dt*9.)
 var opening=speech*maxf(0.,.46+.38*sin(t*26.)+.23*sin(t*15.))*(.65+.35*sin(t*4.1))
 var down=.085
 if held:
  down=0.
 elif heading!=null:
  rotation.y=rotate_toward(rotation.y,heading,dt*4.)
  turning=false
  if working: down=.34
 elif distance<14.:
  var to=(attend-Vector3.UP*1.66 if attend!=null else g.pos)-position
  var horizontal=Vector2(to.x,to.z).length()
  if horizontal>.05:
   var target=atan2(to.x,to.z)
   # Her eyes go first. She only turns once the player is well to one side.
   var off=absf(angle_difference(rotation.y,target))
   if off>.33: turning=true
   elif off<.05: turning=false
   if dt==0.: rotation.y=target
   elif turning: rotation.y=rotate_toward(rotation.y,target,dt*clampf(off*5.,.35,4.5))
  down=clampf(atan2(EYE_HEIGHT-to.y-1.66,maxf(.22,horizontal)), -.25,.52)

 # The talk take has a different stance. Keep her boots planted in the idle
 # stance while crossfading the upper body. The rescue has its own tucked pose.
 var chatting=talk and not held and not stranded and cold<.3
 gesture=move_toward(gesture,1. if chatting else 0.,dt*2.7)
 if held or stranded: gesture=0.
 talk_time=talk_time+dt if gesture>0. else 0.
 sample_clip(IDLE,t)
 busy=move_toward(busy,1. if working and stride<.05 else 0.,dt*2.4)
 if busy>0.:
  busy_time+=dt
  sample_clip(WORK,busy_time,smoothstep(0.,1.,busy))
 walk=move_toward(walk,clampf(stride*2.,0.,1.) if not held and not stranded else 0.,dt*4.5)
 if walk>0.:
  walk_time+=dt*maxf(stride,.35)/WALK_SPEED
  sample_clip(WALK,walk_time,smoothstep(0.,1.,walk))
 if gesture>0.: sample_clip(TALK,talk_time,smoothstep(0.,1.,gesture))
 var hunch=0. if held else .095*cold+.009*shake+.009*breath
 if cold>0.:
  pose_joint("Spine2",Quaternion.from_euler(Vector3(hunch,0,.009*shake)),cold)
 var nod=.025*breath+.035*opening
 var tilt=.045*sin(t*.85)+.025*speech
 var look=Quaternion.from_euler(Vector3(down+nod+.048*cold,.038*sin(t*.92)+(.26 if held else 0.),tilt+.012*shake))
 # Cancel the baked downward stare in the talking take. Keep some head motion.
 var parent=skeleton.get_bone_global_pose(index.Neck).basis.get_rotation_quaternion()
 pose_joint("Head",parent.inverse()*look,.88)
 pose_joint("jaw",Quaternion(Vector3.RIGHT,opening*.13))
 for s in [-1,1]:
  var side="Left" if s>0 else "Right"
  var flick=pow(maxf(0.,sin(t*2.5+s)),13.)*.14
  pose_joint("fin"+str(s),Quaternion.from_euler(Vector3(0,s*(flick+.08*cold),s*(-.24*cold+.06*breath+flick))))
  # Keep a relaxed wrist without erasing the gesture.
  pose_joint(side+"Hand",Quaternion.IDENTITY,.63-.38*gesture)
  if cold>0.:
   # She hugs herself: the left hand round the right arm, the right one under the left elbow.
   var shoulder=Quaternion.from_euler((Vector3(-.674,-.174,-.139) if s>0 else Vector3(-.297,-.095,.405))+Vector3(.012*shake,0,0))
   var forearm=Quaternion.from_euler(Vector3(-1.238,-2.701,1.038) if s>0 else Vector3(-.148,-.537,2.198))
   pose_joint(side+"Arm",shoulder,cold)
   pose_joint(side+"ForeArm",shoulder.inverse()*forearm,cold)
   pose_joint(side+"Hand",Quaternion.from_euler(Vector3(.139,.113,-.176) if s>0 else Vector3(-.214,-.157,.192)),cold)
 if held: shoulder_carry(g,breath)
 hands(t,0. if held else cold)
 lids.set("blend_shapes/Blink_Lower",blink_at(t,4.31,3.3,12.9898))
 lids.set("blend_shapes/Blink_Upper",blink_at(t,5.79,2.53,78.233))
 look_at_player(g,dt,held or distance<14.,down)
 material.set_shader_parameter("night",1.-g.day)

# Player facing -Z. Carry follows the torso, never the camera's up/down tilt.
# The spine above the belt curves down the back. Knees fold over the front.
func shoulder_carry(g,breath):
 var step=sin(g.bob)
 var swing=sin(g.bob-.55)
 var facing=Basis(Vector3.UP,g.yaw)
 var hips=Vector3(-.378+.016*swing,-.012+.006*breath+.012*step,-.115-.011*swing)
 var roll=Basis(Vector3.RIGHT,1.36+.026*step)
 var pelvis=skeleton.get_bone_rest(index.Hips).origin
 skeleton.set_bone_pose_position(index.Hips,pelvis)
 pose_joint("Hips",Quaternion.IDENTITY)
 global_transform=Transform3D(facing*roll,g.cam.global_position+facing*(hips-roll*(skeleton.scale*pelvis)))
 pose_joint("Spine",Quaternion(Vector3.RIGHT,.34))
 pose_joint("Spine1",Quaternion(Vector3.RIGHT,.43))
 pose_joint("Spine2",Quaternion(Vector3.RIGHT,.39+.028*swing))
 pose_joint("Neck",Quaternion(Vector3.RIGHT,.12))
 pose_joint("Head",Quaternion.from_euler(Vector3(-.19+.026*breath,-.82,.09)))
 for s in [-1,1]:
  var side="Left" if s>0 else "Right"
  pose_joint(side+"UpLeg",Quaternion.from_euler(Vector3(-.84+.025*s+.028*swing,-.04*s,-.103*s)))
  pose_joint(side+"Leg",Quaternion(Vector3.RIGHT,.075+.028*s+.081*swing))
  pose_joint(side+"Foot",Quaternion.from_euler(Vector3(-.37-.06*step,.09*s,0)))
  pose_joint(side+"ToeBase",Quaternion.IDENTITY)
  pose_joint(side+"Shoulder",Quaternion.IDENTITY)
  # Let the upper arms hang under gravity and fold the forearms inward.
  pose_joint(side+"Arm",Quaternion.from_euler(Vector3(-2.46+.055*swing,.1*s,-.29*s)))
  pose_joint(side+"ForeArm",Quaternion.from_euler(Vector3(-.39-.06*s,.24*s,-.49*s)))
  pose_joint(side+"Hand",Quaternion.IDENTITY)

func joint_world(joint):
 return skeleton.global_transform*skeleton.get_bone_global_pose(index[joint]).origin
