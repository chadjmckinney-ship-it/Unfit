extends RefCounted

# Fast-travel pads, sculpted from Gemini's concepts A and H by the waystone and transit scripts in art/.
# BASE pads have three crystals and open the map. The rest have one and go to the nearest base.
# WAY is the open side, which you face on arrival.
# STAND is where your boots end up, REACH half its width, DEEP how far its base covers a slope,
# ROOM the space it needs, RUST how weathered its iron is and LAMP the height, strength and range of its light.
const PADS = {
	"waystone_pad": {"model": preload("res://models/waystone.res"), "stand": 0.2, "reach": 0.93, "rust": 0.38, "deep": 0.7, "room": Vector3(1.7, 0.8, 1.7), "lamp": Vector3(0.85, 0.42, 3.8), "base": true, "way": Vector3.BACK},
	"waystone_field": {"model": preload("res://models/waystone_field.res"), "stand": 0.2, "reach": 0.93, "rust": 0.38, "deep": 0.7, "room": Vector3(1.7, 0.8, 1.7), "lamp": Vector3(0.85, 0.3, 3.4), "base": false, "way": Vector3.BACK},
	"transit_hub": {"model": preload("res://models/transit_hub.res"), "stand": 0.13, "reach": 0.86, "rust": 0.05, "deep": 0.45, "room": Vector3(1.7, 0.55, 1.7), "lamp": Vector3(0.5, 0.42, 3.8), "base": true, "way": Vector3.BACK},
	"transit_pad": {"model": preload("res://models/transit_disk.res"), "stand": 0.13, "reach": 0.62, "rust": 0.05, "deep": 0.45, "room": Vector3(1.3, 0.55, 1.3), "lamp": Vector3(0.5, 0.3, 3.2), "base": false, "way": Vector3(1.0, 0.0, 1.0)},
}
const SHADERS = {
	"Metal": preload("res://waystone_metal.gdshader"),
	"Glow": preload("res://waystone_glow.gdshader"),
	"Crystal": preload("res://waystone_crystal.gdshader"),
	"Light": preload("res://waystone_light.gdshader"),
}
var looks = {}

# The base sits on the highest ground under it. x is the lowest, y the highest.
func seat(world, id, p):
	var low = world.height(p.x, p.z)
	var high = low
	for i in 8:
		var way = Vector2.from_angle(i * PI / 4.0) * PADS[id].reach
		var h = world.height(p.x + way.x, p.z + way.y)
		low = minf(low, h)
		high = maxf(high, h)
	return Vector2(low, high)

func too_steep(world, id, p):
	return p.y - seat(world, id, p).x > PADS[id].deep

func solids(id):
	return PADS[id].model.get_meta("solids")

func build(b, parent, id, is_ghost = false):
	if looks.is_empty():
		b.masonry.setup(b.world)
		looks.Stone = b.masonry.material
		for part in SHADERS:
			looks[part] = ShaderMaterial.new()
			looks[part].shader = SHADERS[part]
			looks[part].set_shader_parameter("strata", b.world.relief_texture())
	var pad = PADS[id]
	for mesh in [pad.model, pad.model.get_meta("base")]:
		var mi = MeshInstance3D.new()
		mi.name = "Pad" if mesh == pad.model else "Base"
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, looks[mesh.surface_get_name(i)])
		mi.set_instance_shader_parameter("rust", pad.rust)
		parent.add_child(mi)
	if not is_ghost:
		b.world.lamp(parent, Vector3(0.0, pad.lamp.x, 0.0), "4ae0ee", pad.lamp.y, pad.lamp.z)
