extends Node3D
# The Veln engineer. Rescue owns location and progression. Everything here is visual.
const MODEL=preload("res://models/issa.res")
const SHADER=preload("res://issa.gdshader")
var skeleton=Skeleton3D.new()
var body=MeshInstance3D.new()
var material=ShaderMaterial.new()
var index={}
const EYE_HEIGHT=1.97
var clock=0.
var speech=0.
var cold=1.
var carrying=false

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
 material.set_shader_parameter("portrait",MODEL.get_meta("portrait"))
 body.mesh=MODEL
 body.material_override=material
 skeleton.add_child(body)
 body.skin=skeleton.create_skin_from_rest_transforms()
 body.skeleton=NodePath("..")
 body.extra_cull_margin=.45
 body.lod_bias=2.5

func rotate_joint(joint,x,y=0.,z=0.):
 skeleton.set_bone_pose_rotation(index[joint],Quaternion.from_euler(Vector3(x,y,z)))

func pose(g,dt,stranded,held):
 clock+=dt
 if held!=carrying:
  carrying=held
  body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if held else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
 var nod=.025*breath+.035*opening
 var tilt=.052*sin(t*.85)+.025*speech
 var down=.085
 if held:
  # Rest over the left arm, below the reticle and clear of the right-hand tool.
  var sway=sin(g.bob)*.014
  var roll=Basis.from_euler(Vector3(-.12,.21,.79+.016*breath))
  var offset=Vector3(-.572,-.208+sway,-.755)
  global_transform=g.cam.global_transform*Transform3D(roll,offset-roll*Vector3(0,EYE_HEIGHT,.06))
  down=-.14
 elif distance<14.:
  var to=g.pos-position
  if Vector2(to.x,to.z).length()>.05:
   var target=atan2(to.x,to.z)
   rotation.y=target if dt==0. else rotate_toward(rotation.y,target,dt*4.5)
  down=clampf(atan2(EYE_HEIGHT-to.y-1.66,maxf(.22,Vector2(to.x,to.z).length())), -.25,.52)
 var hunch=0. if held else .115*cold+.009*shake+.009*breath
 rotate_joint("chest",hunch,0,.009*shake)
 rotate_joint("head",down-hunch+nod+.048*cold,.038*sin(t*.92)+(.26 if held else 0.),tilt+.012*shake)
 rotate_joint("jaw",opening*.105)
 for side in [-1,1]:
  var s=str(side)
  var flick=pow(maxf(0.,sin(t*2.5+side)),13.)*.14
  rotate_joint("fin"+s,0,side*(flick+.08*cold),side*(-.24*cold+.06*breath+flick))
  rotate_joint("arm"+s,-.03-.31*cold+.017*breath,-side*(.12+.69*cold),side*(.034+.06*cold+.014*shake))
  rotate_joint("elbow"+s,-.13-1.21*cold-.21*side*cold-.04*side-.017*breath,0,-side*(.07+.18*cold))
  rotate_joint("hand"+s,.07*side,0,-side*(.09+.19*cold))
  if held:
   rotate_joint("thigh"+s,-1.14)
   rotate_joint("knee"+s,1.09)
  else:
   rotate_joint("thigh"+s,0.)
   rotate_joint("knee"+s,0.)
 var blink=Vector2(1.-smoothstep(.028,.114,absf(fposmod(t,4.31)-3.3)),
                   1.-smoothstep(.018,.094,absf(fposmod(t,5.79)-2.53)))
 body.set_blend_shape_value(0,blink.x)
 body.set_blend_shape_value(1,blink.y)
 material.set_shader_parameter("night",1.-g.day)
