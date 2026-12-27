extends MultiMeshInstance3D
# The gold cloud a Cinderling leaves when it dies. capwood_life.gd says how old it is and does the breathing.
const WISPS=18
const MOTES=44
static var form
static var look

func setup(reach,_secs,seed):
 if form==null:
  form=QuadMesh.new()
  form.size=Vector2(2,2)
  look=preload("res://capwood_puff.gdshader")
 var r=RandomNumberGenerator.new()
 r.seed=seed
 multimesh=MultiMesh.new()
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 multimesh.use_custom_data=true
 multimesh.mesh=form
 multimesh.instance_count=WISPS+MOTES
 for i in multimesh.instance_count:
  multimesh.set_instance_transform(i,Transform3D())
  multimesh.set_instance_custom_data(i,Color(r.randf(),r.randf(),r.randf(),0. if i<WISPS else 1.))
 custom_aabb=AABB(Vector3.ONE*-reach*1.6,Vector3.ONE*reach*3.2)
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 material_override=ShaderMaterial.new()
 material_override.shader=look
 material_override.set_shader_parameter("reach",reach)
 show_age(0.)
func show_age(age): material_override.set_shader_parameter("age",clampf(age,0.,1.))
