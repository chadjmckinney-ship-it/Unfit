extends RefCounted

# The pose owns the contact time. Read both tips after combat has advanced,
# so even simultaneous blows land once each, without changing hit detection.
const LIFE=2.4
const RIM=11. # Visual edge of the rooted clearing, independent of damage.
const REACH=8.
const SECTORS=48
const PER_SECTOR=64
var hits=[Strike.new(),Strike.new()]

class Strike:
 var latched=false
 var age=LIFE
 var at=Vector3.ZERO
 var lamp
 var spores

 func clear():
  latched=false
  age=LIFE
  if lamp:
   lamp.hide()
   spores.hide()

 func contact(limb):
  var impact=limb.heavy and limb.struck and limb.busy()
  var fresh=impact and not latched
  latched=impact
  return fresh

 func prepare(w):
  lamp=OmniLight3D.new()
  lamp.light_color=Color("ffad52")
  lamp.omni_range=25.
  lamp.omni_attenuation=1.12
  lamp.light_specular=.18
  lamp.light_volumetric_fog_energy=.32
  lamp.hide()
  w.add_child(lamp)
  spores=MultiMeshInstance3D.new()
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.use_custom_data=true
  batch.mesh=QuadMesh.new()
  batch.instance_count=SECTORS*PER_SECTOR
  batch.custom_aabb=AABB(Vector3(-26,-15,-26),Vector3(52,32,52))
  var rng=RandomNumberGenerator.new()
  rng.seed=89523
  for i in batch.instance_count:
   var bearing=(floorf(float(i)/PER_SECTOR)+rng.randf())/SECTORS
   batch.set_instance_transform(i,Transform3D.IDENTITY)
   batch.set_instance_custom_data(i,Color(bearing,rng.randf(),rng.randf(),rng.randf()))
  spores.multimesh=batch
  spores.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  spores.material_override=ShaderMaterial.new()
  spores.material_override.shader=preload("res://mother_slam.gdshader")
  spores.hide()
  w.add_child(spores)

 # Reuse the streamed triangles. Calling altitude for each spore strip
 # would regenerate the same few terrain vertices hundreds of times.
 func ground_height(w,p:Vector2):
  var wild=w.wilds
  var id=wild.cell(p)
  var tile=wild.tiles.get(id)
  if not tile or not tile.has("verts"): return w.height(p.x,p.y)
  var q=(p-Vector2(id)*wild.TILE+Vector2.ONE*wild.HALF)/wild.STEP
  var base=q.floor().clampf(0.,wild.CELLS-1.)
  var f=q-base
  var stride=wild.CELLS+1
  var k=int(base.y)*stride+int(base.x)
  var v=tile.verts
  var third=k+(1 if f.x>f.y else stride)
  return v[k].y*(1.-maxf(f.x,f.y))+v[k+stride+1].y*minf(f.x,f.y)+v[third].y*absf(f.x-f.y)

 func start(w,tip,center):
  at=w.ground(tip.x,tip.z)
  age=0.
  if not lamp: return
  var delta=center-at
  spores.material_override.set_shader_parameter("center",Vector4(delta.x,delta.y,delta.z,RIM))
  lamp.position=at+Vector3.UP*1.65
  spores.position=at
  # Sample the hillside once on contact. The GPU interpolates four
  # ground heights per radial strip as the wave spreads over the clearing.
  var strips=PackedVector4Array()
  var rim_heights=PackedFloat32Array()
  for i in SECTORS:
   var ray=Vector2.from_angle(TAU*(i+.5)/SECTORS)*(REACH/4.)
   var heights=Vector4.ZERO
   for j in 4:
    var q=Vector2(at.x,at.z)+ray*(j+1)
    heights[j]=ground_height(w,q)-at.y
   var rim=center+Vector3(ray.x,0.,ray.y).normalized()*RIM
   strips.append(heights)
   rim_heights.append(ground_height(w,Vector2(rim.x,rim.z))-center.y)
  spores.material_override.set_shader_parameter("strips",strips)
  spores.material_override.set_shader_parameter("rim_heights",rim_heights)
  spores.show()
  lamp.show()

 func draw():
  if not lamp: return
  lamp.visible=age<.29
  lamp.light_energy=21.*exp(-11.*age)*(1.-smoothstep(.16,.29,age))
  spores.visible=age<LIFE
  spores.material_override.set_shader_parameter("age",age)

 func shake(viewer):
  if age>=.5: return Vector3.ZERO
  var distance=viewer.distance_to(at)
  var force=exp(-7.6*age)*(1.-smoothstep(.29,.5,age))
  force*=(1.-smoothstep(1.,22.,distance))/(1.+.085*distance)
  # Lens offsets in metres, roll in radians. Never change the aim vector.
  return force*Vector3(.085*sin(42.*age),-.34*cos(32.*age),.052*cos(24.*age))

func reset():
 for h in hits: h.clear()

func tick(g,body,dt):
 if not is_instance_valid(body) or not body.is_visible_in_tree() or body.spent>.05 or body.heart<=0.:
  if hits[0].latched or hits[1].latched or hits[0].age<LIFE or hits[1].age<LIFE: reset()
  return
 var offset=Vector3.ZERO
 for limb in body.limbs:
  var h=hits[limb.side]
  if not h.lamp and DisplayServer.get_name()!="headless": h.prepare(g.world)
  if h.contact(limb):
   var tip=g.world.to_local(body.to_global(limb.line().back()))
   h.start(g.world,tip,g.world.to_local(body.global_position))
  elif h.age<LIFE:
   h.age+=dt
  else: continue
  h.draw()
  var kick=h.shake(g.pos)
  kick.z*=1. if limb.side==0 else -1.
  offset+=kick
 g.cam.h_offset=clampf(offset.x,-.1,.1)
 g.cam.v_offset=clampf(offset.y,-.36,.36)
 g.cam.rotation.z+=clampf(offset.z,-.06,.06)
