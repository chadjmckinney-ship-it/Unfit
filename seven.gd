extends Node3D
# Seven's body: clips, blinks, eyes, head and ponytail. Nothing here decides where she goes.
const MODEL=preload("res://models/seven.scn")
const HEIGHT=1.68
const CROWN=1.846
# Between her eyes, in the skeleton's own units.
const EYES=Vector3(0,1.72,.107)
var actor=MODEL.instantiate()
var player=actor.find_children("*","AnimationPlayer",true,false)[0]
var skeleton=actor.find_children("*","Skeleton3D",true,false)[0]
var body=skeleton.find_children("*","MeshInstance3D",true,false).filter(func(m): return m.find_blend_shape_by_name("blink")>=0)[0]
var eyes=ShaderMaterial.new()
var head=skeleton.find_bone("mixamorig_Head")
var head_rest=skeleton.get_bone_global_rest(head)
var tail=[]
var chance=RandomNumberGenerator.new()
var clock=0.
var gaze=Vector2.ZERO
var turn=Vector2.ZERO
var dart=Vector2.ZERO
var dart_goal=Vector2.ZERO
var dart_wait=0.
var asleep=false
# Lying down, but not asleep
var awake=false
const RADIUS=.24
# Her feet meet the ground at these speeds
const WALK=1.55
const RUN=5.3
var pace=0.
var rate=1.
var solid

func _init():
 name="Seven"
 add_child(actor)
 actor.scale=Vector3.ONE*(HEIGHT/CROWN)
 chance.randomize()
 for i in body.mesh.get_surface_count():
  var mat=body.mesh.surface_get_material(i)
  if mat.resource_name=="Eyes":
   eyes.shader=preload("res://seven.gdshader")
   eyes.set_shader_parameter("eye",mat.albedo_texture)
   body.set_surface_override_material(i,eyes)
 for i in 3:
  var b=skeleton.find_bone("pony%d"%(i+1))
  tail.append({"bone":b,"tip":Vector3.ZERO,"speed":Vector3.ZERO,"ready":false})
 play("Idle_4",0.)

func play(clip,blend=.3):
 asleep=clip=="Sleep"
 if player.current_animation!=clip: player.play(clip,blend)

func stride(dt,speed):
 pace=lerpf(pace,speed,1.-exp(-9.*dt))
 rate=1.
 if pace<.25:
  if player.current_animation in ["Walking_Woman","Running"]: play("Idle_4",.25)
  return
 var running=pace>(2.3 if player.current_animation=="Running" else 2.8)
 play("Running" if running else "Walking_Woman",.22)
 rate=clampf(pace/(RUN if running else WALK),.55,1.8)

# In the way at her pod. Out of it once she walks with you or lives in a tight room.
func block(on):
 if solid: solid.queue_free()
 solid=null
 if not on: return
 solid=StaticBody3D.new()
 var hull=CapsuleShape3D.new()
 hull.radius=RADIUS
 hull.height=1.66
 var form=CollisionShape3D.new()
 form.shape=hull
 form.position.y=.85
 solid.add_child(form)
 add_child(solid)

# seen: the point in the world she looks at, or null.
func pose(dt,seen=null):
 clock+=dt
 player.advance(dt*rate)
 look(dt,null if asleep else seen)
 if not asleep: swing(dt)
 body.set("blend_shapes/blink",1. if asleep and not awake else blink(clock))

func blink(t):
 var turn_=floorf(t/4.7)
 var luck=fposmod(sin(turn_*12.9898)*43758.5,1.)
 var since=t-turn_*4.7-1.2-2.4*luck
 var shut=lid(since)
 if luck>.84: shut=maxf(shut,lid(since-.42))
 return shut

func lid(since): return 1.-smoothstep(.028,.1 if since<0. else .16,absf(since))

func look(dt,seen):
 var at=skeleton.global_transform*skeleton.get_bone_global_pose(head)
 var want=Vector2.ZERO
 if seen!=null:
  var local=head_rest*(at.affine_inverse()*seen)
  var to=(local-EYES).normalized()
  var yaw=atan2(to.x,to.z)
  if absf(yaw)<1.5: want=Vector2(yaw,asin(clampf(to.y,-1.,1.)))
  # Bent over, she watches what she is doing. She finds you again as she straightens up.
  want*=smoothstep(.6,.88,(at.basis.orthonormalized()*head_rest.basis.orthonormalized().inverse()).y.y)
 dart_wait-=dt
 if dart_wait<=0.:
  dart_wait=chance.randf_range(.7,2.4)
  dart_goal=Vector2(chance.randf_range(-.05,.05),chance.randf_range(-.03,.03))
 dart=dart.lerp(dart_goal,1.-exp(-40.*dt))
 # Her eyes arrive first. The head takes up most of a wide look.
 var head_goal=Vector2(clampf(want.x*.65,-.75,.75),clampf(want.y*.8,-.45,.5)) if absf(want.x)>.18 or absf(want.y)>.12 else want*.35
 turn=turn.lerp(head_goal,1.-exp(-3.2*dt))
 var rest=want-turn+dart
 gaze=gaze.lerp(Vector2(clampf(rest.x,-.42,.42),clampf(rest.y,-.2,.13)),1.-exp(-22.*dt))
 # A 24 mm eyeball: the iris moves its sine across the shell. One uv is 48 mm.
 eyes.set_shader_parameter("gaze",Vector2(sin(gaze.x),sin(gaze.y))*.27)
 if turn.length()<.001: return
 var spin=Basis(Vector3.UP,turn.x)*Basis(Vector3.RIGHT,-turn.y)
 var pose_=skeleton.get_bone_global_pose(head).basis.orthonormalized()
 var face=pose_*head_rest.basis.orthonormalized().inverse()
 var parent=skeleton.get_bone_global_pose(skeleton.get_bone_parent(head)).basis.orthonormalized()
 skeleton.set_bone_pose_rotation(head,(parent.inverse()*face*spin*face.inverse()*pose_).get_rotation_quaternion())

# Each part of the ponytail trails its own tip and settles under its weight.
func swing(dt):
 if dt<=0.: return
 var step=minf(dt,.033)
 for part in tail:
  var b=part.bone
  var p=skeleton.get_bone_parent(b)
  var base=skeleton.get_bone_global_pose(p)*skeleton.get_bone_rest(b)
  var reach=skeleton.get_bone_global_rest(b).affine_inverse()*(skeleton.get_bone_global_rest(b+1).origin if part!=tail[2] else skeleton.get_bone_global_rest(b)*Vector3(0,.13,0))
  var world=skeleton.global_transform*base
  var home=world*reach
  if not part.ready or part.tip.distance_to(home)>.5:
   part.tip=home
   part.speed=Vector3.ZERO
   part.ready=true
  var hang=world.origin+Vector3.DOWN*world.origin.distance_to(home)
  var goal=home.lerp(hang,.2)
  # A damped spring on the tip, stiff enough that a sprint swings it and never whips it.
  part.speed=(part.speed+(goal-part.tip)*160.*step)/(1.+16.*step+160.*step*step)
  part.tip+=part.speed*step
  var a=(world.affine_inverse()*home).normalized()
  var c=(world.affine_inverse()*part.tip).normalized()
  var bend=Quaternion(a,c)
  if bend.get_angle()>.4:
   bend=Quaternion(bend.get_axis(),.4)
   part.tip=world*(bend*reach)
   part.speed*=.5
  skeleton.set_bone_pose_rotation(b,(skeleton.get_bone_rest(b).basis.get_rotation_quaternion()*bend).normalized())
