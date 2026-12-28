extends Node3D
# Issa's escape pod, 07, as it came to rest. art/escape_pod.py builds it with its origin on the ground, hatch facing +Z.
const Collision=preload("res://surface_collision.gd")
const MODEL="res://models/escape_pod_07.res"
# Two pads and the snapped leg, for whatever has to walk round them
const FEET=[Vector2(-1.7,1.06),Vector2(1.79,-1.25),Vector2(.76,1.72)]
const PAD=.42
static var looks={}
static var solid_shape
var mesh=load(MODEL)
var body

static func skin():
 if looks.is_empty():
  var s=load("res://models/escape_pod_skin.res")
  for part in ["paint","relief","harm","number"]: looks[part]=ImageTexture.create_from_image(s.get_meta(part))
 return looks

# The solid is the model's own surface without the lit works inside
static func shape():
 if not solid_shape: solid_shape=Collision.from_faces(load(MODEL).get_meta("solid"))
 return solid_shape

# Where it lies: the hatch opens on Issa, who waits at the site itself
static func heading(w): return -.84 if w.layout.key=="" else -w.ISSA_SITE.angle()-PI*.5
static func resting(w): return w.ISSA_SITE+Vector2(0,-2.25).rotated(-heading(w))

func _init():
 body=MeshInstance3D.new()
 body.name="Hull"
 body.mesh=mesh
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://escape_pod.gdshader")
 var s=skin()
 for part in s: mat.set_shader_parameter(part,s[part])
 mat.set_shader_parameter("number_at",mesh.get_meta("number"))
 mat.set_shader_parameter("wrecked",1.)
 body.material_override=mat
 add_child(body)
 var earth=MeshInstance3D.new()
 earth.name="Earth"
 earth.mesh=mesh.get_meta("earth")
 var soil=ShaderMaterial.new()
 soil.shader=preload("res://escape_pod_soil.gdshader")
 preload("res://landing_surfaces.gd").bind_material(soil,preload("res://landing_surfaces.gd").SOIL)
 earth.material_override=soil
 add_child(earth)

func calling(on): body.material_override.set_shader_parameter("lit",1. if on else .12)
func beacon(): return mesh.get_meta("beacon")

func wisp(at):
 var p=CPUParticles3D.new()
 p.name="Wisp"
 p.position=at
 p.amount=22
 p.lifetime=3.4
 p.direction=Vector3(.35,1.,.25)
 p.spread=13.
 p.gravity=Vector3(.05,.045,0)
 p.initial_velocity_min=.12
 p.initial_velocity_max=.30
 p.scale_amount_min=.16
 p.scale_amount_max=.42
 p.scale_amount_curve=Curve.new()
 p.scale_amount_curve.add_point(Vector2(0,.25))
 p.scale_amount_curve.add_point(Vector2(1,1))
 var quad=QuadMesh.new()
 var mat=StandardMaterial3D.new()
 mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 mat.billboard_keep_scale=true
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 mat.proximity_fade_enabled=true
 mat.proximity_fade_distance=.25
 var tex=GradientTexture2D.new()
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(.5,0)
 tex.gradient=Gradient.new()
 tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
 mat.albedo_texture=tex
 quad.material=mat
 p.mesh=quad
 p.color_ramp=Gradient.new()
 p.color_ramp.offsets=PackedFloat32Array([0,.18,1])
 p.color_ramp.colors=PackedColorArray([Color(.55,.52,.5,0),Color(.55,.52,.5,.27),Color(.6,.58,.58,0)])
 add_child(p)
 return p
