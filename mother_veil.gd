extends RefCounted

# The streamed den owns the body. Read the same pose that drives the gill
# lights, without retaining the actor, starting combat or advancing its clock.
const FULL=28.
const EDGE=46.
const COVER_TIME=3.2
const CLEAR_TIME=4.2
var slam=preload("res://mother_slam.gd").new()
var actor
var den
var engaged=false
var progress=0.
var strength=0.
var light=1.
var inhale=0.
var motes
var origin=Vector3.ZERO

func reset():
 slam.reset()
 actor=null
 den=null
 engaged=false
 progress=0.
 strength=0.
 light=1.
 inhale=0.
 if motes: motes.hide()

func find_body(site):
 if not is_instance_valid(site): return null
 if site.get_script() and site.get_script().resource_path=="res://mothercap_body.gd":
  return site
 for child in site.get_children():
  var found=find_body(child)
  if found: return found
 return null

func tick(g,dt):
 var wild=g.world.wilds
 var home=wild.distress.dens.get(1)
 var here=Vector2(g.pos.x,g.pos.z)
 if not home or here.distance_squared_to(home.p)>=EDGE*EDGE:
  if den!=null or progress>0. or engaged: reset()
  return
 var tile=wild.tiles.get(wild.cell(home.p))
 var site=tile.get("encounter") if tile else null
 if site!=den or (typeof(actor)==TYPE_OBJECT and not is_instance_valid(actor)):
  den=site
  actor=find_body(site)
 var present=is_instance_valid(actor) and actor.is_visible_in_tree()
 if present:
  origin=g.world.to_local(actor.global_position)
 update(dt,here.distance_to(home.p),actor if present else null)

# Latch the first exhale. The gaps between breaths must not bring back the sun.
func update(dt,distance,body):
 if not body or body.awake<.1 or body.spent>.05 or body.heart<=0. or body.caps.length_squared()<.001:
  engaged=false
 elif body.lungs<-.05:
  engaged=true
 progress=move_toward(progress,float(engaged),dt/(COVER_TIME if engaged else CLEAR_TIME))
 strength=smoothstep(0.,1.,progress)*(1.-smoothstep(FULL,EDGE,distance))
 var glow=clampf((body.caps.x+body.caps.y+body.caps.z)/3.,0.,1.) if body else 0.
 light=move_toward(light,glow,dt*.65)
 inhale=move_toward(inhale,clampf(body.lungs,0.,1.) if body else 0.,dt*1.6)

# Called after the ordinary sun, canopy and fog are rebuilt for this frame.
# Nothing is restored from a snapshot: even a sunset during combat works.
func apply(w,day,time):
 var k=strength
 w.sky_mat.set_shader_parameter("veil",k)
 if k<=0.:
  if motes: motes.hide()
  return
 var air=w.env
 var cool=Color("204058").lerp(Color("286467"),light)
 w.sun.light_energy=lerpf(w.sun.light_energy,.09+.04*day,k)
 w.sun.light_color=w.sun.light_color.lerp(Color("a1c7e7"),k)
 air.ambient_light_energy=lerpf(air.ambient_light_energy,minf(air.ambient_light_energy,.19+.11*light),k)
 air.fog_light_color=air.fog_light_color.lerp(cool,k)
 air.fog_light_energy=lerpf(air.fog_light_energy,.43+.13*light,k)
 # During a storm Cinder weather already applies this density to depth range.
 if air.fog_mode==Environment.FOG_MODE_EXPONENTIAL:
  air.fog_density=lerpf(air.fog_density,.018-.007*inhale,k)
 air.fog_sky_affect=lerpf(air.fog_sky_affect,.32,k)
 if air.volumetric_fog_enabled:
  air.volumetric_fog_albedo=air.volumetric_fog_albedo.lerp(Color("74b8cb"),k)
  w.sun.light_volumetric_fog_energy=lerpf(2.4,.25,k)
 w.wilds.cap.material.set_shader_parameter("daylight",day*(1.-k))
 if not motes: make_motes(w)
 motes.visible=true
 motes.position=origin
 motes.material_override.set_shader_parameter("breath",Vector4(time,k,inhale,light))

# One batch, no physics bodies, no new lights or per-particle CPU updates.
func make_motes(w):
 motes=MultiMeshInstance3D.new()
 motes.name="VeilSpores"
 var cloud=MultiMesh.new()
 cloud.transform_format=MultiMesh.TRANSFORM_3D
 cloud.use_custom_data=true
 cloud.mesh=QuadMesh.new()
 cloud.instance_count=768+1800+1100 # Canopy, low drifting dust and rim current.
 cloud.custom_aabb=AABB(Vector3(-26,-2,-26),Vector3(52,23,52))
 var rng=RandomNumberGenerator.new()
 rng.seed=7483
 for i in cloud.instance_count:
  cloud.set_instance_transform(i,Transform3D.IDENTITY)
  cloud.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
 motes.multimesh=cloud
 motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 motes.material_override=ShaderMaterial.new()
 motes.material_override.shader=preload("res://mother_spores.gdshader")
 motes.material_override.set_shader_parameter("rim_radius",slam.RIM)
 w.add_child(motes)
