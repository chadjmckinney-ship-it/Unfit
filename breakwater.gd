extends RefCounted
# Only Bodd's seeded camp. Keep the two carved surfaces and collision in
# the same cache as the Outpost kitchen and release effects with the tile.
const Collision=preload("res://surface_collision.gd")
const POT=Vector3(2.56,.81,.855)

static func build(w,n,body,blocks,p):
 var kitchen=w.get_parent().builder.kitchen
 var finish=ShaderMaterial.new()
 finish.shader=preload("res://breakwater.gdshader")
 var skins=kitchen.pictures()
 finish.set_shader_parameter("skin",skins[0])
 finish.set_shader_parameter("relief",skins[1])
 for file in ["breakwater","breakwater_galley"]:
  var piece=kitchen.show(n,file,file)
  piece.material_override=finish
  if not kitchen.shapes.has(file):
   kitchen.shapes[file]=Collision.from_faces(piece.mesh.get_meta("solid"))
  Collision.attach(body,kitchen.shapes[file])
 # Steering only. The playable gaps are determined by the baked faces above.
 for spot in [Vector3(0,1.75,0),Vector3(1.61,.14,1.12),Vector3(2.56,.52,.855),Vector3(3.62,.68,.744),Vector3(4.43,.28,.93),Vector3(4.59,.46,.07),Vector3(4.45,.48,-.87),Vector3(3.51,.51,-1.),Vector3(2.45,.58,-1.)]:
  blocks.append(spot+Vector3(p.x,0,p.y))
 var beacon=w.lamp(n,Vector3(.21,2.957,.12),"ff8319",.1,2.8)
 var pulse=beacon.create_tween().set_loops()
 pulse.set_parallel(true)
 pulse.tween_method(func(v): finish.set_shader_parameter("flash",v),.29,1.69,.15)
 pulse.tween_method(func(v): finish.set_shader_parameter("flash",v),1.69,.29,.45).set_delay(.15)
 pulse.tween_property(beacon,"light_energy",3.2,.15)
 pulse.tween_property(beacon,"light_energy",.08,.45).set_delay(.15)
 pulse.tween_interval(2.25)
 w.lamp(n,Vector3(2.07,1.895,1.374),"ffae52",1.89,3.4)
 # Indirect light from the lantern falls across the back of the alcove.
 w.lamp(n,Vector3(2.974,1.516,-.247),"ffc782",.69,2.64)
 w.lamp(n,POT+Vector3(0,-.42,.264),"ff6414",1.52,1.51)
 for i in 3:
  var flame=MeshInstance3D.new()
  flame.mesh=QuadMesh.new()
  flame.mesh.size=Vector2(.29,.293)
  flame.material_override=kitchen.fire
  flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  n.add_child(flame)
  flame.position=POT+Vector3((i-1)*.132,-.4,.145-.045*abs(i-1))
 # The little cluster on the worktop is the cook's fresh supply.
 for i in 4:
  var at=Vector3(3.257,1.003,.54)+Vector3.RIGHT.rotated(Vector3.UP,i*1.68)*.069
  var tip=at+Vector3(.05*cos(i*1.68),.113+.051*(i%3),-.05*sin(i*1.68))
  w.rod(n,at-Vector3.UP*.034,tip,.011,"85dbe7",.32)
  var cap=w.taper(n,tip,.019,.069,.037,"239ffe",1.44,16)
  cap.rotation.z=.2*sin(i)
  w.orb(n,tip+Vector3.UP*.013,Vector3(.056,.024,.056),"58ccff",1.31)
  w.orb(n,tip-Vector3.UP*.015,Vector3(.133,.021,.133),"60d8fd",1.7)
 steam(n)

static func steam(n):
 var mist=CPUParticles3D.new()
 mist.amount=11
 mist.lifetime=1.27
 mist.preprocess=1.29
 mist.direction=Vector3(.1,1,0)
 mist.spread=16.
 mist.initial_velocity_min=.23
 mist.initial_velocity_max=.36
 mist.gravity=Vector3(.042,.095,0)
 mist.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
 mist.emission_sphere_radius=.069
 mist.scale_amount_min=.055
 mist.scale_amount_max=.101
 mist.scale_amount_curve=Curve.new()
 mist.scale_amount_curve.max_value=2.
 mist.scale_amount_curve.add_point(Vector2(0,.45))
 mist.scale_amount_curve.add_point(Vector2(1,1.93))
 mist.color_ramp=Gradient.new()
 mist.color_ramp.offsets=PackedFloat32Array([0,.22,1])
 mist.color_ramp.colors=PackedColorArray([Color(1,1,1,0),Color(1,.915,.82,.061),Color(1,1,1,0)])
 mist.mesh=QuadMesh.new()
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.vertex_color_use_as_albedo=true
 mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
 var haze=GradientTexture2D.new()
 haze.fill=GradientTexture2D.FILL_RADIAL
 haze.fill_from=Vector2(.5,.5)
 haze.fill_to=Vector2(1,.5)
 haze.gradient=Gradient.new()
 haze.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
 mat.albedo_texture=haze
 mist.mesh.material=mat
 mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 n.add_child(mist)
 mist.position=POT+Vector3.UP*.051
