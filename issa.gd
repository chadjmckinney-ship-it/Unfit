extends Node3D
# Rescue owns location and progression. All positions below are in model space.
const MODEL=preload("res://models/issa.res")
const SHADER=preload("res://issa.gdshader")
const IDLE="Idle_3"
const TALK="Talk_with_Left_Hand_on_Hip"
const EYE_HEIGHT=1.94
# Each eyeball, from art/issa_head.py: centre in the Head bone's space, half-width,
# half-height, slope, and how far the iris may travel toward nose, temple, up, down.
const EYES=[
 {"at":Vector3(.0546,.1226,.0784),"w":47.,"h":21.,"slope":39.,"reach":[.80,.80,.34,.42]},
 {"at":Vector3(.0698,.1603,.0744),"w":29.,"h":13.,"slope":33.,"reach":[.66,.66,.30,.36]}]
var skeleton=Skeleton3D.new()
var body=MeshInstance3D.new()
var coat=MeshInstance3D.new()
var material=ShaderMaterial.new()
var index={}
var clips=MODEL.get_meta("clips")
var curls=MODEL.get_meta("curls")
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
var away=0.
var chance=RandomNumberGenerator.new()

func _init():
 add_child(skeleton)
 var rest=[]
 for b in MODEL.get_meta("bones"):
  var i=skeleton.add_bone(b[0])
  var parent=int(b[1])
  index[b[0]]=i
  var joint=Vector3(b[2][0],b[2][1],b[2][2])
  rest.append(joint)
  if parent>=0: skeleton.set_bone_parent(i,parent)
  skeleton.set_bone_rest(i,Transform3D(Basis(),joint-(rest[parent] if parent>=0 else Vector3.ZERO)))
 skeleton.reset_bone_poses()
 material.shader=SHADER
 material.set_shader_parameter("portrait",ImageTexture.create_from_image(MODEL.get_meta("portrait")))
 body.mesh=MODEL
 body.material_override=material
 coat.mesh=MODEL.get_meta("coat")
 var fabric=StandardMaterial3D.new()
 fabric.albedo_texture=ImageTexture.create_from_image(coat.mesh.get_meta("albedo"))
 fabric.normal_enabled=true
 fabric.normal_texture=ImageTexture.create_from_image(coat.mesh.get_meta("normal"))
 fabric.normal_scale=.72
 fabric.roughness_texture=ImageTexture.create_from_image(coat.mesh.get_meta("roughness"))
 fabric.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
 fabric.metallic_specular=.27
 fabric.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 coat.material_override=fabric
 var skin=skeleton.create_skin_from_rest_transforms()
 for part in [coat,body]:
  skeleton.add_child(part)
  part.skin=skin
  part.skeleton=NodePath("..")
  part.extra_cull_margin=.45
  part.lod_bias=2.5
 # Match Issa's original in-game height and the rescue camera.
 skeleton.scale=Vector3.ONE*1.12

func sample_clip(name,time,amount=1.):
 var clip=clips[name]
 var f=fposmod(time*30.,clip.frames.size()-1)
 var k=floori(f)
 var root=clip.roots[k].lerp(clip.roots[k+1],f-k)
 if name!=TALK: skeleton.set_bone_pose_position(0,root)
 var a=clip.frames[k]
 var b=clip.frames[k+1]
 for i in a.size():
  if name==TALK and (i==0 or i>=index.LeftUpLeg): continue
  var rot=a[i].slerp(b[i],f-k)
  if amount<1.: rot=skeleton.get_bone_pose_rotation(i).slerp(rot,amount)
  skeleton.set_bone_pose_rotation(i,rot)

func pose_joint(joint,q,amount=1.):
 var i=index[joint]
 skeleton.set_bone_pose_rotation(i,skeleton.get_bone_pose_rotation(i).slerp(q,amount))

func hands(t,grip):
 for data in curls:
  var i=int(data[0])
  var axis=Vector3(data[1][0],data[1][1],data[1][2])
  var finger=int(data[2])
  var side=int(data[3])
  var open=gesture*(.44 if side>0 else .71+.29*sin(t*5.))
  var angle=(.17-.032*finger)+.034*sin(t*2.1+finger*.35)+grip*.24-open*.24
  if finger==4: angle=.04+.11*grip-.13*open
  skeleton.set_bone_pose_rotation(i,Quaternion(axis,angle))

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

# Where the iris sits when this eye points along a direction in the head's space.
# The ball is a stretched sphere, so solve for the spot the line of sight leaves it.
func aim_eye(eye,s,to):
 var q=s*to.x/eye.w
 var r=-to.y/eye.h+.73*q
 var c=(to.z+eye.slope*q)/(2.35*eye.h)
 var k=1./sqrt(pow(q/1.39,2.)+pow(r/1.95,2.)+c*c)
 return .84*Vector2(s*(k*q+.064)*eye.w/eye.h,.085-k*to.y/eye.h)

# All four eyes hold on the player while the head moves. Now and then the small
# upper pair looks elsewhere for a moment. Out of reach they all drift.
func look_at_player(g,dt,near,down):
 var head=skeleton.global_transform*skeleton.get_bone_global_pose(index.Head)
 var seen=g.cam.global_position if g.cam else g.pos+Vector3.UP*1.66
 var target=head.affine_inverse()*seen
 var ahead=target-Vector3(0,.135,.077)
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
  glance=Vector2([-1.,1.][chance.randi()%2]*chance.randf_range(.42,.66),chance.randf_range(-.26,.2))
 away=move_toward(away,1. if glance_time>0. else 0.,dt*10.)
 var idle=Vector2(.054*sin(clock*1.7),.034*cos(clock*2.3)+.09*down)
 var looks=PackedVector2Array()
 for eye in EYES:
  for s in [1.,-1.]:
   var to=(target-eye.at*Vector3(s,1,1)).normalized()
   to.z=maxf(to.z,.2)
   var at=aim_eye(eye,s,to)
   var side=s*at.x
   at.x=s*clampf(side,-eye.reach[0],eye.reach[1])
   at.y=clampf(at.y,-eye.reach[2],eye.reach[3])
   if eye==EYES[1]: at=at.lerp(glance,smoothstep(0.,1.,away))
   looks.append(idle.lerp(at,interest)+dart)
 material.set_shader_parameter("gaze",looks)
 # The plane between the left and right eyes, wherever the head has turned.
 var middle=skeleton.get_bone_global_pose(index.Head)
 var across=middle.basis.x.normalized()
 material.set_shader_parameter("midline",Vector4(across.x,across.y,across.z,across.dot(middle.origin)))

func pose(g,dt,stranded,held):
 clock+=dt
 if held!=carrying:
  carrying=held
  for part in [body,coat]:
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
 elif distance<14.:
  var to=g.pos-position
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
  # Straighten the wrist relative to the sleeve without erasing the gesture.
  pose_joint(side+"Hand",Quaternion.IDENTITY,.63-.38*gesture)
  if cold>0.:
   var shoulder=Quaternion.from_euler(Vector3(-.42+.012*shake,0,-s*.32))
   var forearm=Quaternion.from_euler(Vector3(-1.24-.19*s,-s*1.08,-s*.55))
   pose_joint(side+"Arm",shoulder,cold)
   pose_joint(side+"ForeArm",shoulder.inverse()*forearm,cold)
   pose_joint(side+"Hand",Quaternion.IDENTITY,cold)
 if held: shoulder_carry(g,breath)
 hands(t,cold)
 body.set_blend_shape_value(0,blink_at(t,4.31,3.3,12.9898))
 body.set_blend_shape_value(1,blink_at(t,5.79,2.53,78.233))
 look_at_player(g,dt,held or distance<14.,down)
 material.set_shader_parameter("night",1.-g.day)

# Player facing -Z. Carry follows the torso, never the camera's up/down tilt.
# The spine above the belt curves down the back. Knees fold over the front.
func shoulder_carry(g,breath):
 var step=sin(g.bob)
 var swing=sin(g.bob-.55)
 var facing=Basis(Vector3.UP,g.yaw)
 var hips=Vector3(-.398+.016*swing,-.012+.006*breath+.012*step,-.074-.011*swing)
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
