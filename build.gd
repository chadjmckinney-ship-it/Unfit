extends Node3D

const GRID = 2.0
const WALL_H = 2.5

# Piece definitions: id, name, short, cat ("structure"|"station"|"storage"), cost [timber, stone, reed, alloy, crystal, hide], snap_kinds, rot_step
const Settlement = preload("res://settlement.gd")
const Storage = preload("res://storage.gd")
const Inventory = preload("res://inventory.gd")
const WOOD_SHADER = preload("res://build_wood.gdshader")
const WALL_LOG_TONES = ["wall_log_a", "wall_log_b", "wall_log_c"]
const LOG_WALLS = ["wall", "doorway", "window", "half_wall"]
const PLANK_WALLS = ["plank_wall", "plank_half_wall"]
const STRAIGHT_WALLS = LOG_WALLS + PLANK_WALLS
const GABLES = ["gable", "slope_wall", "slope_wall_r"]
const WALL_SLOTS = STRAIGHT_WALLS + GABLES
var containers = []
var cores = []
var beds = []
var claims_dirty = false
const PIECES = [
	{"id": "foundation", "name": "Stone Foundation", "short": "FOUND", "cat": "structure", "subcategory": "Foundations", "cost": [0, 1, 0, 0, 0, 0], "snaps": ["deck_center"], "snap_rot": PI * 0.5},
	{"id": "floor",      "name": "Timber Floor",     "short": "FLOOR", "cat": "structure", "subcategory": "Floors", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["deck_center"], "snap_rot": PI * 0.5},
	{"id": "wall",       "name": "Timber Wall",      "short": "WALL",  "cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "doorway",    "name": "Timber Doorway",   "short": "DOOR",  "cat": "structure", "subcategory": "Doors", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "window",     "name": "Window Wall",      "short": "WIN",   "cat": "structure", "subcategory": "Windows", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "pillar",     "name": "Timber Pillar",    "short": "POST",  "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["corner"], "snap_rot": PI * 0.5},
	{"id": "half_wall",  "name": "Half Wall",        "short": "HALF",  "cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "roof",       "name": "Sloped Roof",      "short": "ROOF",  "cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "roof_ridge", "name": "Roof Ridge",       "short": "RIDGE", "cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "roof_outer", "name": "Roof Outer Corner","short": "HIP",   "cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "roof_inner", "name": "Roof Inner Corner","short": "VALLEY","cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "roof_eave",  "name": "Porch Overhang",   "short": "EAVE",  "cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "plank_wall", "name": "Timber Plank Wall", "short": "PLANK WALL", "cat": "structure", "subcategory": "Walls", "cost": [2, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI, "description": "Full-height vertical boards to match the gables. Fits a 2 m wide, 2.5 m tall opening."},
	{"id": "plank_half_wall", "name": "Timber Plank Half Wall", "short": "HALF PLANK", "cat": "structure", "subcategory": "Walls", "cost": [2, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI, "description": "Vertical boards for the space below a gable. Stack two 1.25 m panels for a full wall."},
	{"id": "gable",      "name": "Gable Wall",       "short": "GABLE", "cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "slope_wall", "name": "Sloped Wall L",    "short": "SLOPE L","cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "slope_wall_r","name": "Sloped Wall R",   "short": "SLOPE R","cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "stairs",     "name": "Timber Stairs",    "short": "STAIR", "cat": "structure", "subcategory": "Stairs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "workbench",  "name": "Workbench",        "short": "BENCH", "cat": "station",   "subcategory": "Crafting", "cost": [2, 1, 0, 0, 0, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id": "heater",     "name": "Heater",           "short": "HEAT",  "cat": "station",   "subcategory": "Heating", "cost": [0, 0, 0, 1, 1, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id": "beacon",     "name": "Distress Beacon",  "short": "BEACON","cat": "station",   "subcategory": "Signals", "cost": [0, 0, 0, 1, 1, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id": "core", "name": "Settlement Core", "short": "CORE", "cat": "station", "subcategory": "Settlement", "cost": [0, 0, 0, 2, 1, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id": "bed", "name": "Field Bed", "short": "BED", "cat": "station", "subcategory": "Settlement", "cost": [2, 0, 2, 0, 0, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id":"chest","name":"Timber Chest","short":"CHEST","cat":"storage","subcategory": "Chests", "cost":[6,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"16 slots for supplies and spare equipment."},
	{"id":"large_chest","name":"Large Timber Chest","short":"LARGE CHEST","cat":"storage","deferred":true,"subcategory": "Chests", "cost":[12,0,0,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"32 slots with reinforced alloy fittings."},
	{"id":"cupboard","name":"Food Cupboard","short":"CUPBOARD","cat":"storage","subcategory": "Food", "cost":[8,0,2,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"24 slots for meals, drinks and raw ingredients."},
	{"id":"log_rack","name":"Log Rack","short":"LOG RACK","cat":"storage","subcategory": "Bulk", "cost":[4,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Holds 100 timber. The stack grows as you fill it."},
	{"id":"stone_pile","name":"Stone Pile","short":"STONE PILE","cat":"storage","subcategory": "Bulk", "cost":[4,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"A timber frame for storing up to 100 stone."},
	{"id":"table","name":"Timber Table","short":"TABLE","cat":"decor","subcategory": "Furniture", "cost":[2,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Crafted breadboard timber table. Lamps and gear can be placed on top."},
	{"id":"chair","name":"Timber Chair","short":"CHAIR","cat":"decor","subcategory": "Furniture", "cost":[1,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Reclined craftsman chair with a padded hide-and-reed seat."},
	{"id":"rug","name":"Hide Rug","short":"RUG","cat":"decor","subcategory": "Rugs", "cost":[0,0,1,0,0,1],"snaps":[],"snap_rot":PI/12.0,"description":"Woven reed hearth mat topped with a trimmed predator hide pelt."},
	{"id":"lamp","name":"Crystal Lamp","short":"LAMP","cat":"decor","subcategory": "Lighting", "cost":[1,0,0,0,1,0],"snaps":[],"snap_rot":PI/12.0,"description":"Caged bronze-and-timber crystal lantern. Sets on tables, floors, or ground."},
]
const CATS = ["structure", "station", "storage", "decor"]
const CAT_NAMES = ["STRUCTURE", "STATIONS", "STORAGE", "DECOR"]

var world
var pieces = [] # Array of dicts: {id, node, body, pos, rot_y, sockets}
var active_cat = 0
var selected = 0
var free_rot = 0.0
var snap_steps = 0
var ghost_root = Node3D.new()
var ghost_piece = null
var ghost_type = ""
var preview_pos = Vector3.ZERO
var preview_rot = 0.0
var preview_valid = false
var preview_snapped = false
var preview_reason = ""
var aim_dismantle = null
var ghost_ok_mat = StandardMaterial3D.new()
var ghost_bad_mat = StandardMaterial3D.new()
var pbr_mats = {}
var pbr_ready = false

func _make_noise_tex(freq, stretch_y = 1.0, seed_val = 11):
	var n = FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 3
	var tex = NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = n
	return tex

func _build_pbr_pair(sz, h_buf, c_buf, bump = 1.6):
	var alb = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var nrm = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in sz:
		var ym = (y - 1 + sz) % sz
		var yp = (y + 1) % sz
		for x in sz:
			var xm = (x - 1 + sz) % sz
			var xp = (x + 1) % sz
			var idx = y * sz + x
			alb.set_pixel(x, y, c_buf[idx])
			var dx = (h_buf[y * sz + xp] - h_buf[y * sz + xm]) * bump
			var dy = (h_buf[yp * sz + x] - h_buf[ym * sz + x]) * bump
			var v = Vector3(-dx, -dy, 1.0).normalized()
			nrm.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5, 1.0))
	return [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(nrm)]

func _make_stone_pbr():
	var sz = 128
	var n1 = FastNoiseLite.new()
	n1.seed = 73
	n1.frequency = 0.08
	n1.fractal_octaves = 3
	var h_buf = PackedFloat32Array()
	h_buf.resize(sz * sz)
	var c_buf = PackedColorArray()
	c_buf.resize(sz * sz)
	var rows = 4
	var cols = 4
	for y in sz:
		var fy = float(y) / float(sz) * float(rows)
		var row = int(fy) % rows
		var ly = fy - floorf(fy)
		var shift = 0.45 if row % 2 == 1 else 0.0
		for x in sz:
			var fx = fposmod(float(x) / float(sz) * float(cols) + shift, float(cols))
			var col_i = int(fx) % cols
			var lx = fx - floorf(fx)
			var rough = n1.get_noise_2d(float(x) * 1.4, float(y) * 1.4) * 0.5 + 0.5
			var mortar = smoothstep(0.03, 0.11, lx) * smoothstep(0.03, 0.11, 1.0 - lx) * smoothstep(0.03, 0.11, ly) * smoothstep(0.03, 0.11, 1.0 - ly)
			var st_hash = fposmod(sin(float(row * 23 + col_i * 41) * 9.137) * 29183.1, 1.0)
			var h = clampf((0.45 + rough * 0.48) * mortar, 0.0, 1.0)
			h_buf[y * sz + x] = h
			var lum = lerpf(0.38, 0.72 + st_hash * 0.24 + (rough - 0.5) * 0.16, mortar)
			c_buf[y * sz + x] = Color(lum, lum, lum * 1.03, 1.0)
	return _build_pbr_pair(sz, h_buf, c_buf, 2.4)

func _make_wood_mat(base_hex, dark_hex, light_hex, axis_mode = 0, bump = 0.30):
	var m = ShaderMaterial.new()
	m.shader = WOOD_SHADER
	m.set_shader_parameter("base_col", Color(base_hex))
	m.set_shader_parameter("dark_col", Color(dark_hex))
	m.set_shader_parameter("light_col", Color(light_hex))
	m.set_shader_parameter("axis_mode", axis_mode)
	m.set_shader_parameter("bump_strength", bump)
	return m

func _init_pbr():
	if pbr_ready:
		return
	pbr_ready = true
	var stone_pair = _make_stone_pbr()
	var reed_tex = _make_noise_tex(0.16, 1.0, 97)
	# GPU procedural matte wood materials (zero texture blur, zero plastic gloss)
	# Keep the lighter wall courses independent of roof rafters and posts.
	pbr_mats["wall_log_a"]  = _make_wood_mat("9c7b70", "5f4843", "ba9788", 0, 0.32)
	pbr_mats["wall_log_b"]  = _make_wood_mat("a78576", "674f47", "c5a290", 0, 0.32)
	pbr_mats["wall_log_c"]  = _make_wood_mat("8e7069", "55413f", "ab8a7e", 0, 0.34)
	pbr_mats["log_c"]       = _make_wood_mat("7d5d55", "4a3432", "9e7b6e", 0, 0.34)
	pbr_mats["log_dark"]    = _make_wood_mat("664b46", "3c2a29", "85665e", 0, 0.34)
	pbr_mats["log_trim"]    = _make_wood_mat("a6836e", "6b5042", "c7a38b", 0, 0.28)
	pbr_mats["wood_dark"]   = _make_wood_mat("684c47", "3d2b2a", "886860", 2, 0.32)
	pbr_mats["wood_beam"]   = _make_wood_mat("7e5e56", "4b3532", "a07d70", 2, 0.32)
	pbr_mats["wood_plank1"] = _make_wood_mat("8d6b5e", "563d37", "b08c7a", 2, 0.30)
	pbr_mats["wood_plank2"] = _make_wood_mat("9a7666", "5f443b", "bd9884", 2, 0.30)
	pbr_mats["wood_trim"]   = _make_wood_mat("ad8a74", "705445", "cea990", 2, 0.26)
	pbr_mats["wood_cut"]    = _make_wood_mat("c9ae92", "7d624c", "e4ccb0", 3, 0.36)
	pbr_mats["reed_a"]      = _make_wood_mat("846355", "4e3730", "a68270", 2, 0.38)
	pbr_mats["reed_b"]      = _make_wood_mat("926e5c", "573f36", "b58f7a", 2, 0.38)
	var specs = {
		"stone_dark":  {"col": "4b5966", "rough": 0.92, "metal": 0.0, "tex": stone_pair[0], "nrm": stone_pair[1], "nscale": 1.35, "uv": Vector3(0.55, 0.55, 0.55)},
		"stone_mid":   {"col": "637482", "rough": 0.90, "metal": 0.0, "tex": stone_pair[0], "nrm": stone_pair[1], "nscale": 1.30, "uv": Vector3(0.50, 0.50, 0.50)},
		"stone_light": {"col": "7b8c9a", "rough": 0.88, "metal": 0.0, "tex": stone_pair[0], "nrm": stone_pair[1], "nscale": 1.25, "uv": Vector3(0.50, 0.50, 0.50)},
		"chink":       {"col": "a89e92", "rough": 0.96, "metal": 0.0, "tex": reed_tex,      "uv": Vector3(1.2, 1.2, 1.2)},
		"alloy_dark":  {"col": "283544", "rough": 0.42, "metal": 0.72, "tex": null, "uv": Vector3.ONE},
		"alloy_mid":   {"col": "4b5d6e", "rough": 0.34, "metal": 0.82, "tex": null, "uv": Vector3.ONE},
		"alloy_bright":{"col": "9fb3c2", "rough": 0.28, "metal": 0.88, "tex": null, "uv": Vector3.ONE},
		"alloy_orange":{"col": "db6c32", "rough": 0.44, "metal": 0.55, "tex": null, "uv": Vector3.ONE},
		"bronze":      {"col": "8f6c43", "rough": 0.34, "metal": 0.80, "tex": null, "uv": Vector3.ONE},
		"brass":       {"col": "c89f56", "rough": 0.26, "metal": 0.88, "tex": null, "uv": Vector3.ONE},
		"hide_pelt":   {"col": "4b3b52", "rough": 0.86, "metal": 0.0, "tex": reed_tex,  "uv": Vector3(1.1, 1.1, 1.1)},
		"hide_warm":   {"col": "7d5448", "rough": 0.82, "metal": 0.0, "tex": reed_tex,  "uv": Vector3(1.2, 1.2, 1.2)},
		"weave_red":   {"col": "8b3a36", "rough": 0.90, "metal": 0.0, "tex": reed_tex,  "uv": Vector3(2.4, 2.4, 2.4)},
		"glass":       {"col": "88e6f0", "rough": 0.10, "metal": 0.15, "tex": null, "uv": Vector3.ONE, "alpha": 0.24},
		"glass_warm":  {"col": "ffe6b5", "rough": 0.12, "metal": 0.08, "tex": null, "uv": Vector3.ONE, "alpha": 0.28},
		"glow_cyan":   {"col": "5ef7ec", "rough": 0.20, "metal": 0.0, "tex": null, "uv": Vector3.ONE, "glow": 2.1},
		"glow_amber":  {"col": "ff923b", "rough": 0.20, "metal": 0.0, "tex": null, "uv": Vector3.ONE, "glow": 2.6},
		"glow_warm":   {"col": "ffd584", "rough": 0.20, "metal": 0.0, "tex": null, "uv": Vector3.ONE, "glow": 2.2},
	}
	for k in specs.keys():
		var s = specs[k]
		var m = StandardMaterial3D.new()
		var c = Color(s.col)
		if s.has("alpha"):
			c.a = s.alpha
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = c
		m.roughness = s.rough
		m.metallic = s.metal
		if s.tex != null:
			m.albedo_texture = s.tex
			m.uv1_triplanar = s.get("tri", true)
			m.uv1_world_triplanar = false
			m.uv1_scale = s.uv
		if s.has("nrm") and s.nrm != null:
			m.normal_enabled = true
			m.normal_texture = s.nrm
			m.normal_scale = s.get("nscale", 1.2)
		if s.has("glow"):
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = s.glow
		pbr_mats[k] = m

func _m(key):
	_init_pbr()
	return pbr_mats.get(key, pbr_mats["wood_plank1"])

func _pbox(parent, pos, sz, mat_key, rot = Vector3.ZERO):
	var o = world.box(parent, pos, sz, "ffffff")
	o.material_override = _m(mat_key)
	o.rotation = rot
	return o

func _pcyl(parent, pos, r_top, r_bot, h, mat_key, sides = 8, rot = Vector3.ZERO):
	var o = world.taper(parent, pos, r_top, r_bot, h, "ffffff", 0.0, sides)
	o.material_override = _m(mat_key)
	o.rotation = rot
	return o

func _prod(parent, a, b, r, mat_key):
	var o = world.rod(parent, a, b, r, "ffffff")
	o.material_override = _m(mat_key)
	return o

func _porb(parent, pos, sz, mat_key):
	var o = world.orb(parent, pos, sz, "ffffff")
	o.material_override = _m(mat_key)
	return o

func _pmesh(parent, tris, mat_key):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in tris:
		for v in tri:
			st.add_vertex(v)
	st.generate_normals()
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _m(mat_key)
	parent.add_child(mi)
	return mi

func _add_prism(tris, a, b, c, thick_vec):
	# Front face, back face, and 3 side quads for a solid extruded triangle
	var a2 = a + thick_vec
	var b2 = b + thick_vec
	var c2 = c + thick_vec
	tris.append([a, b, c])
	tris.append([a2, c2, b2])
	for edge in [[a, b, b2, a2], [b, c, c2, b2], [c, a, a2, c2]]:
		tris.append([edge[0], edge[1], edge[2]])
		tris.append([edge[0], edge[2], edge[3]])

func _add_log_ends(parent, count, y0, step, r_base):
	# Smart saddle-notched corner stubs toggled by refresh_wall_ends() so straight walls stay seamless
	for pair in [["EndL", -1.0], ["EndR", 1.0]]:
		var eg = Node3D.new()
		eg.name = pair[0]
		parent.add_child(eg)
		var ev = Node3D.new()
		ev.name = "Even"
		eg.add_child(ev)
		var od = Node3D.new()
		od.name = "Odd"
		eg.add_child(od)
		var side = pair[1]
		for i in count:
			var cy = y0 + i * step
			var r = r_base + 0.004 * sin(float(i) * 1.9)
			var dst = ev if i % 2 == 0 else od
			_pcyl(dst, Vector3(side * 1.11, cy, 0), r, r * 0.98, 0.24, WALL_LOG_TONES[i % WALL_LOG_TONES.size()], 12, Vector3(0, 0, PI * 0.5))
			_pcyl(dst, Vector3(side * 1.233, cy, 0), r * 0.90, r * 0.90, 0.010, "wood_cut", 10, Vector3(0, 0, PI * 0.5))
		od.visible = false

# Only a change in this column can affect the boards below its gable.
# Walk down from the cap so stacks and reversed panels stay aligned.
func _align_planks(changed):
	var column = []
	for other in pieces:
		if other.id not in PLANK_WALLS and other.id not in GABLES:
			continue
		var delta = other.pos - changed.pos
		if delta.x * delta.x + delta.z * delta.z < 0.0025 and absf(cos(other.rot_y - changed.rot_y)) > 0.999:
			column.append(other)
	column.sort_custom(func(a, b): return a.pos.y > b.pos.y)
	var offset = Vector3.ZERO
	var above_y = INF
	for rec in column:
		if rec.id in GABLES:
			# The slope boards start at +/-0.84 m, the centered boards at +/-0.78 m.
			var side = -1.0 if rec.id == "slope_wall" else (1.0 if rec.id == "slope_wall_r" else 0.0)
			offset = Basis(Vector3.UP, rec.rot_y).x * (0.06 * side)
		else:
			if absf(rec.pos.y + _plank_height(rec.id) - above_y) > 0.05:
				offset = Vector3.ZERO
			rec.node.get_node("Boards").position.x = offset.dot(Basis(Vector3.UP, rec.rot_y).x)
		above_y = rec.pos.y

func refresh_wall_ends():
	for rec in pieces:
		if not is_instance_valid(rec.node):
			continue
		if rec.id in LOG_WALLS:
			var basis = Basis(Vector3.UP, rec.rot_y)
			var wall_dir = basis.x
			var use_odd = absf(sin(rec.rot_y)) > 0.707
			for pair in [["EndL", -2.0], ["EndR", 2.0]]:
				var eg = rec.node.get_node_or_null(pair[0])
				if not eg:
					continue
				var neighbor_pos = rec.pos + wall_dir * pair[1]
				var has_collinear = false
				for other in pieces:
					if other == rec or other.id not in STRAIGHT_WALLS:
						continue
					if other.pos.distance_to(neighbor_pos) < 0.25:
						var odir = Basis(Vector3.UP, other.rot_y).x
						if absf(wall_dir.dot(odir)) > 0.90:
							has_collinear = true
							break
				eg.visible = not has_collinear
				if eg.visible:
					var ev = eg.get_node_or_null("Even")
					var od = eg.get_node_or_null("Odd")
					if ev: ev.visible = not use_odd
					if od: od.visible = use_odd
		elif rec.id == "roof":
			var rp = rec.node.get_node_or_null("RidgePole")
			if rp:
				var rpos = rec.pos + Basis(Vector3.UP, rec.rot_y) * Vector3(0.0, 1.32, -1.0)
				var hide_rp = false
				for other in pieces:
					if other == rec or other.id != "roof":
						continue
					var opos = other.pos + Basis(Vector3.UP, other.rot_y) * Vector3(0.0, 1.32, -1.0)
					if rpos.distance_to(opos) < 0.15:
						if other.pos.x < rec.pos.x - 0.01 or (absf(other.pos.x - rec.pos.x) <= 0.01 and other.pos.z < rec.pos.z - 0.01):
							hide_rp = true
							break
				rp.visible = not hide_rp
		elif rec.id == "slope_wall_r":
			var rp = rec.node.get_node_or_null("RidgePole")
			if rp:
				var rpos = rec.pos + Basis(Vector3.UP, rec.rot_y) * Vector3(1.0, 1.32, 0.19)
				var hide_rp = false
				for other in pieces:
					if other.id != "slope_wall":
						continue
					var opos = other.pos + Basis(Vector3.UP, other.rot_y) * Vector3(-1.0, 1.32, 0.19)
					if rpos.distance_to(opos) < 0.15:
						hide_rp = true
						break
				rp.visible = not hide_rp

func setup(basin):
	world = basin
	add_child(ghost_root)
	ghost_root.visible = false
	for pair in [[ghost_ok_mat, Color("56ffea", 0.45), Color("56ffea")], [ghost_bad_mat, Color("ff5c47", 0.45), Color("ff5c47")]]:
		var m = pair[0]
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = pair[1]
		m.emission_enabled = true
		m.emission = pair[2]
		m.emission_energy_multiplier = 1.15
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	rebuild_ghost()

func piece_def(id_or_idx):
	if id_or_idx is int:
		return PIECES[clampi(id_or_idx, 0, PIECES.size() - 1)]
	for d in PIECES:
		if d.id == id_or_idx:
			return d
	return PIECES[0]

func cat_indices(cat_idx = -1):
	var ci = active_cat if cat_idx < 0 else cat_idx
	var cname = CATS[posmod(ci, CATS.size())]
	var out = []
	for i in PIECES.size():
		if PIECES[i].cat == cname and not PIECES[i].get("deferred", false):
			out.append(i)
	return out

func switch_category(dir = 1):
	active_cat = posmod(active_cat + dir, CATS.size())
	var idxs = cat_indices(active_cat)
	if idxs.size() > 0:
		select_piece(idxs[0])

func select_in_category(slot):
	var idxs = cat_indices(active_cat)
	if slot >= 0 and slot < idxs.size():
		select_piece(idxs[slot])

func select_piece(idx):
	var next = posmod(idx, PIECES.size())
	if PIECES[next].get("deferred", false): return
	selected = next
	var cname = PIECES[selected].cat
	var ci = CATS.find(cname)
	if ci != -1:
		active_cat = ci
	rebuild_ghost()

func rotate_piece(dir):
	var d = piece_def(selected)
	var step = d.snap_rot if preview_snapped else (PI / 12.0)
	var base = preview_rot if preview_snapped else free_rot
	free_rot = wrapf(base + (1.0 if dir > 0 else -1.0) * step, -PI, PI)

func set_ghost_visible(v):
	ghost_root.visible = v
	if not v:
		aim_dismantle = null

func rebuild_ghost():
	if ghost_piece:
		ghost_piece.queue_free()
		ghost_piece = null
	var d = piece_def(selected)
	ghost_type = d.id
	ghost_piece = Node3D.new()
	ghost_root.add_child(ghost_piece)
	build_visuals(ghost_piece, d.id, true)
	apply_ghost_mat(ghost_ok_mat)

func apply_ghost_mat(mat):
	if not ghost_piece:
		return
	for child in ghost_piece.find_children("*", "MeshInstance3D", true, false):
		child.material_override = mat
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _add_box_col(body, pos, sz, rot = Vector3.ZERO):
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	cs.position = pos
	cs.rotation = rot
	body.add_child(cs)

func _plank_height(id):
	return WALL_H if id == "plank_wall" else WALL_H * 0.5

# The rectangular panels share the centered gable's board positions and recessed backing.
func _gable_boards(parent, panel_height = 0.0):
	for b in 7:
		var bx = -0.78 + b * 0.26
		var bh = panel_height if panel_height > 0.0 else maxf(0.10, (1.0 - absf(bx)) * 0.60)
		_pbox(parent, Vector3(bx, bh * 0.5, 0), Vector3(0.23, bh, 0.15), "wood_plank1" if b % 2 == 0 else "wood_plank2")

func build_visuals(parent, id, is_ghost = false):
	if id in Storage.SIZES:
		Storage.model(world, parent, id, is_ghost)
		return
	_init_pbr()
	match id:
		"core", "bed":
			Settlement.model(world, parent, id)
		"foundation":
			# Dressed flagstone masonry deck (top walking surface at y = 0.0) with timber-braced stone piers
			_pbox(parent, Vector3(0, -0.15, 0), Vector3(1.98, 0.22, 1.98), "stone_dark")
			# Staggered flagstone pavers on top surface
			for row in 4:
				var z = -0.75 + row * 0.50
				var shift = 0.16 if row % 2 == 0 else -0.16
				_pbox(parent, Vector3(-0.48 + shift * 0.5, -0.03, z), Vector3(0.94 + shift, 0.06, 0.46), "stone_light" if row % 2 == 0 else "stone_mid")
				_pbox(parent, Vector3(0.48 + shift * 0.5, -0.03, z), Vector3(0.94 - shift, 0.06, 0.46), "stone_mid" if row % 2 == 0 else "stone_light")
			# Rim coping & alloy corner tie brackets
			for side in [-1, 1]:
				_pbox(parent, Vector3(side * 0.96, -0.12, 0), Vector3(0.09, 0.24, 2.02), "stone_dark")
				_pbox(parent, Vector3(0, -0.12, side * 0.96), Vector3(2.02, 0.24, 0.09), "stone_dark")
				for z in [-0.82, 0.82]:
					# Heavy corner pier leg into ground + alloy collar
					_pbox(parent, Vector3(side * 0.82, -1.36, z), Vector3(0.28, 2.32, 0.28), "stone_dark")
					_pbox(parent, Vector3(side * 0.82, -0.28, z), Vector3(0.32, 0.09, 0.32), "alloy_dark")
					_pbox(parent, Vector3(side * 0.94, -0.12, z * 1.15), Vector3(0.14, 0.16, 0.14), "alloy_mid")
			# Under-deck cross-bracing beams for hillside builds
			for side in [-1, 1]:
				_prod(parent, Vector3(side * 0.82, -0.32, -0.80), Vector3(side * 0.82, -1.25, 0.80), 0.055, "wood_dark")
				_prod(parent, Vector3(-0.80, -0.32, side * 0.82), Vector3(0.80, -1.25, side * 0.82), 0.055, "wood_dark")
		"floor":
			# 6-plank timber deck with underside joists & corner alloy brackets
			for j in 6:
				var z = -0.825 + j * 0.33
				_pbox(parent, Vector3(0, -0.04, z), Vector3(1.98, 0.08, 0.305), "wood_plank1" if j % 2 == 0 else "wood_plank2")
			# Rim frame & joists underneath
			for side in [-1, 1]:
				_pbox(parent, Vector3(side * 0.94, -0.11, 0), Vector3(0.12, 0.14, 2.0), "wood_dark")
				_pbox(parent, Vector3(0, -0.11, side * 0.94), Vector3(2.0, 0.14, 0.12), "wood_dark")
				_pbox(parent, Vector3(side * 0.35, -0.13, 0), Vector3(0.09, 0.10, 1.84), "wood_beam")
			_pbox(parent, Vector3(0, -0.13, 0), Vector3(1.84, 0.09, 0.10), "wood_beam")
		"plank_wall", "plank_half_wall":
			var height = _plank_height(id)
			# Keep each backing board taller than wide for the grain direction.
			for side in [-1, 1]:
				_pbox(parent, Vector3(side * GRID * 0.25, height * 0.5, 0), Vector3(GRID * 0.5, height, 0.12), "wood_beam")
			var boards = world.group(parent, Vector3.ZERO)
			boards.name = "Boards"
			_gable_boards(boards, height)
		"wall":
			# Concept A: tightly stacked smooth peeled plum-mahogany logs, thin recessed chink seams, smart corner saddle-notches
			_pbox(parent, Vector3(0, 0.07, 0), Vector3(2.00, 0.14, 0.24), "stone_dark")
			_pbox(parent, Vector3(0, 1.30, 0), Vector3(2.00, 2.26, 0.09), "chink")
			for i in 10:
				var cy = 0.24 + i * 0.236
				var r = 0.128 + 0.004 * sin(float(i) * 1.9)
				_pcyl(parent, Vector3(0, cy, 0), r, r * 0.98, 2.00, WALL_LOG_TONES[i % WALL_LOG_TONES.size()], 12, Vector3(0, 0, PI * 0.5))
			_add_log_ends(parent, 10, 0.24, 0.236, 0.128)
		"doorway":
			# Concept A log doorway with aligned peeled-log side courses, framed timber jambs, lintel & warm lantern
			for side in [-1, 1]:
				_pbox(parent, Vector3(side * 0.75, 0.07, 0), Vector3(0.50, 0.14, 0.24), "stone_dark")
				_pbox(parent, Vector3(side * 0.75, 1.14, 0), Vector3(0.50, 2.02, 0.09), "chink")
				for i in 9:
					var cy = 0.24 + i * 0.236
					var r = 0.126 + 0.004 * sin(float(i) * 1.9)
					_pcyl(parent, Vector3(side * 0.75, cy, 0), r, r * 0.98, 0.50, WALL_LOG_TONES[i % WALL_LOG_TONES.size()], 12, Vector3(0, 0, PI * 0.5))
				_pbox(parent, Vector3(side * 0.52, 1.09, 0), Vector3(0.09, 2.18, 0.27), "wood_trim")
			_pbox(parent, Vector3(0, 0.015, 0), Vector3(1.06, 0.03, 0.28), "stone_light")
			_pbox(parent, Vector3(0, 2.32, 0), Vector3(2.00, 0.22, 0.09), "chink")
			_pbox(parent, Vector3(0, 2.18, 0), Vector3(1.16, 0.10, 0.28), "wood_trim")
			_pcyl(parent, Vector3(0, 2.364, 0), 0.128, 0.126, 2.00, WALL_LOG_TONES[2], 12, Vector3(0, 0, PI * 0.5))
			_add_log_ends(parent, 10, 0.24, 0.236, 0.126)
			for fz in [-0.17, 0.17]:
				_pbox(parent, Vector3(0.66, 1.92, fz), Vector3(0.09, 0.16, 0.07), "bronze")
				_pbox(parent, Vector3(0.66, 1.92, fz * 1.14), Vector3(0.055, 0.10, 0.05), "glow_warm")
		"window":
			# Concept A log window wall: course-aligned horizontal logs, square framed 2x2 paned window & sill
			_pbox(parent, Vector3(0, 0.07, 0), Vector3(2.00, 0.14, 0.24), "stone_dark")
			_pbox(parent, Vector3(0, 0.56, 0), Vector3(2.00, 0.84, 0.09), "chink")
			for i in 4:
				var cy = 0.24 + i * 0.236
				var r = 0.126 + 0.004 * sin(float(i) * 1.9)
				_pcyl(parent, Vector3(0, cy, 0), r, r * 0.98, 2.00, WALL_LOG_TONES[i % WALL_LOG_TONES.size()], 12, Vector3(0, 0, PI * 0.5))
			_pbox(parent, Vector3(0, 2.24, 0), Vector3(2.00, 0.42, 0.09), "chink")
			for i in [8, 9]:
				var cy = 0.24 + i * 0.236
				var r = 0.126 + 0.004 * sin(float(i) * 1.9)
				_pcyl(parent, Vector3(0, cy, 0), r, r * 0.98, 2.00, WALL_LOG_TONES[i % WALL_LOG_TONES.size()], 12, Vector3(0, 0, PI * 0.5))
			for side in [-1, 1]:
				_pbox(parent, Vector3(side * 0.775, 1.52, 0), Vector3(0.45, 0.92, 0.09), "chink")
				for i in [4, 5, 6, 7]:
					var cy = 0.24 + i * 0.236
					var r = 0.126 + 0.004 * sin(float(i) * 1.9)
					_pcyl(parent, Vector3(side * 0.775, cy, 0), r, r * 0.98, 0.45, WALL_LOG_TONES[i % WALL_LOG_TONES.size()], 12, Vector3(0, 0, PI * 0.5))
				_pbox(parent, Vector3(side * 0.55, 1.52, 0), Vector3(0.08, 0.98, 0.27), "wood_trim")
			_add_log_ends(parent, 10, 0.24, 0.236, 0.126)
			_pbox(parent, Vector3(0, 1.04, 0), Vector3(1.24, 0.09, 0.30), "wood_trim")
			_pbox(parent, Vector3(0, 2.00, 0), Vector3(1.24, 0.09, 0.27), "wood_trim")
			_pbox(parent, Vector3(0, 1.52, 0), Vector3(0.045, 0.90, 0.12), "wood_dark")
			_pbox(parent, Vector3(0, 1.52, 0), Vector3(1.06, 0.045, 0.12), "wood_dark")
			if not is_ghost:
				_pbox(parent, Vector3(0, 1.52, 0), Vector3(1.04, 0.90, 0.025), "glass_warm")
		"pillar":
			# Rough stone footing + smooth peeled log column
			_pbox(parent, Vector3(0, 0.14, 0), Vector3(0.32, 0.28, 0.32), "stone_dark")
			_pcyl(parent, Vector3(0, WALL_H * 0.5 + 0.05, 0), 0.135, 0.150, WALL_H - 0.28, "log_c", 12)
			_pbox(parent, Vector3(0, WALL_H - 0.11, 0), Vector3(0.30, 0.20, 0.30), "wood_dark")
		"half_wall":
			# 2m x 1.25m course-aligned peeled-log knee-wall with thin chink seam & smart corner ends
			_pbox(parent, Vector3(0, 0.07, 0), Vector3(2.00, 0.14, 0.24), "stone_dark")
			_pbox(parent, Vector3(0, 0.66, 0), Vector3(2.00, 1.02, 0.09), "chink")
			for i in 5:
				var cy = 0.24 + i * 0.236
				var r = 0.124 + 0.004 * sin(float(i) * 1.9)
				_pcyl(parent, Vector3(0, cy, 0), r, r * 0.98, 2.00, WALL_LOG_TONES[i % WALL_LOG_TONES.size()], 12, Vector3(0, 0, PI * 0.5))
			_add_log_ends(parent, 5, 0.24, 0.236, 0.124)
		"roof":
			# Concept A: broad vertical weathered timber roof boards running down the slope, horizontal mid-purlin log, round rafter tails & exact-aligned log ridge pole
			var slope_ang = atan2(1.25, 2.0)
			var slope_len = sqrt(2.0 * 2.0 + 1.25 * 1.25)
			var eave_ext = 0.354
			var ext_len = slope_len + eave_ext
			var z_off = eave_ext * 0.5
			var g = world.group(parent, Vector3(0, 0.625, 0))
			g.rotation.x = slope_ang
			# Under-sheathing & 4 round peeled-log rafters with cut-wood tails at eave
			_pbox(g, Vector3(0, -0.04, z_off), Vector3(1.98, 0.04, ext_len), "wood_dark")
			for rx in [-0.75, -0.25, 0.25, 0.75]:
				_pcyl(g, Vector3(rx, -0.11, z_off + 0.04), 0.068, 0.072, ext_len + 0.14, "log_c", 10, Vector3(PI * 0.5, 0, 0))
				_pcyl(g, Vector3(rx, -0.11, z_off + ext_len * 0.5 + 0.115), 0.056, 0.056, 0.014, "wood_cut", 8, Vector3(PI * 0.5, 0, 0))
			# 7 broad vertical roof slabs running from ridge down to eave (slight rustic length variation)
			for b in 7:
				var bx = -0.855 + b * 0.285
				var extra = 0.04 * sin(float(b) * 2.3)
				var mk = "reed_a" if b % 2 == 0 else "reed_b"
				_pbox(g, Vector3(bx, 0.035, z_off + extra * 0.5), Vector3(0.272, 0.075, ext_len + extra), mk)
			# Horizontal tie-purlin pole across the roof face (flush 2.00m width)
			_pcyl(g, Vector3(0, 0.095, 0.08), 0.055, 0.055, 2.00, "log_trim", 10, Vector3(0, 0, PI * 0.5))
			# Heavy peeled-log ridge pole locked to exact world ridge centerline (y=1.32, z=-1.0)
			var rp = _pcyl(parent, Vector3(0.0, 1.32, -1.0), 0.095, 0.095, 2.00, "log_trim", 12, Vector3(0, 0, PI * 0.5))
			rp.name = "RidgePole"
		"roof_ridge":
			# Concept A 2m x 2m peaked A-frame: broad vertical boards down both slopes, round rafter tails & heavy log ridge pole
			var slope_ang = atan2(0.625, 1.0)
			var half_len = sqrt(1.0 + 0.625 * 0.625)
			var eave_ext = 0.33
			var ext_half = half_len + eave_ext
			for side in [-1, 1]:
				var z_off = side * eave_ext * 0.5
				var g = world.group(parent, Vector3(0, 0.3125, side * 0.5))
				g.rotation.x = side * slope_ang
				_pbox(g, Vector3(0, -0.04, z_off), Vector3(1.98, 0.04, ext_half + 0.04), "wood_dark")
				for rx in [-0.75, -0.25, 0.25, 0.75]:
					_pcyl(g, Vector3(rx, -0.105, z_off + side * 0.04), 0.062, 0.066, ext_half + 0.12, "log_c", 10, Vector3(PI * 0.5, 0, 0))
					_pcyl(g, Vector3(rx, -0.105, z_off + side * (ext_half * 0.5 + 0.10)), 0.052, 0.052, 0.014, "wood_cut", 8, Vector3(PI * 0.5, 0, 0))
				for b in 7:
					var bx = -0.855 + b * 0.285
					var extra = 0.035 * sin(float(b) * 2.1 + float(side))
					_pbox(g, Vector3(bx, 0.035, z_off + side * extra * 0.5), Vector3(0.272, 0.075, ext_half + extra), "reed_a" if b % 2 == 0 else "reed_b")
				_pcyl(g, Vector3(0, 0.09, side * 0.06), 0.048, 0.048, 2.00, "log_trim", 10, Vector3(0, 0, PI * 0.5))
			# Heavy peeled-log ridge pole (exact match for gable extension)
			_pcyl(parent, Vector3(0.0, 0.69, 0.0), 0.105, 0.105, 2.00, "log_trim", 12, Vector3(0, 0, PI * 0.5))
		"roof_outer":
			# 2m x 2m hipped outer corner with matching 0.30m eave overhang along +Z and +X
			var pk = Vector3(-1.0, 1.25, -1.0)
			var fl = Vector3(-1.0, -0.1875, 1.30)
			var fr = Vector3(1.30, -0.1875, 1.30)
			var br = Vector3(1.30, -0.1875, -1.0)
			var tris_a = []
			var tris_b = []
			_add_prism(tris_a, pk, fl, fr, Vector3(0, -0.11, 0))
			_add_prism(tris_b, pk, fr, br, Vector3(0, -0.11, 0))
			_pmesh(parent, tris_a, "reed_a")
			_pmesh(parent, tris_b, "reed_b")
			# Hip ridge beam, rafters & extended eave fascia boards
			_prod(parent, pk + Vector3(0, 0.03, 0), fr + Vector3(0, 0.03, 0), 0.08, "log_trim")
			_prod(parent, pk + Vector3(0, -0.10, 0), fl + Vector3(0, -0.10, 0), 0.06, "log_c")
			_prod(parent, pk + Vector3(0, -0.10, 0), br + Vector3(0, -0.10, 0), 0.06, "log_c")
			_pbox(parent, Vector3(0.15, -0.20, 1.29), Vector3(2.34, 0.12, 0.10), "wood_dark")
			_pbox(parent, Vector3(1.29, -0.20, 0.15), Vector3(0.10, 0.12, 2.34), "wood_dark")
		"roof_inner":
			# 2m x 2m valley inner corner: ridge along x=-1 and z=-1 (y=1.25), eave at (+1, 0, +1)
			var pk = Vector3(-1.0, 1.25, -1.0)
			var fl = Vector3(-1.0, 1.25, 1.0)
			var fr = Vector3(1.0, 0.0, 1.0)
			var br = Vector3(1.0, 1.25, -1.0)
			var tris_a = []
			var tris_b = []
			_add_prism(tris_a, pk, fl, fr, Vector3(0, -0.11, 0))
			_add_prism(tris_b, pk, fr, br, Vector3(0, -0.11, 0))
			_pmesh(parent, tris_a, "reed_a")
			_pmesh(parent, tris_b, "reed_b")
			# Metallic valley flashing trough & ridge beams
			_prod(parent, pk + Vector3(0, 0.02, 0), fr + Vector3(0, 0.02, 0), 0.065, "alloy_mid")
			_pbox(parent, Vector3(-0.96, 1.26, 0), Vector3(0.16, 0.12, 2.04), "wood_trim")
			_pbox(parent, Vector3(0, 1.26, -0.96), Vector3(2.04, 0.12, 0.16), "wood_trim")
			_prod(parent, fl + Vector3(0, -0.10, 0), fr + Vector3(0, -0.10, 0), 0.06, "log_c")
			_prod(parent, br + Vector3(0, -0.10, 0), fr + Vector3(0, -0.10, 0), 0.06, "log_c")
		"roof_eave":
			# Concept A 2m x 1.05m porch overhang: broad vertical boards, round rafter tails & peeled-pole braces
			var ang = atan2(0.50, 1.05)
			var slen = sqrt(1.05 * 1.05 + 0.50 * 0.50)
			var g = world.group(parent, Vector3(0, 0.17, 0.525))
			g.rotation.x = ang
			_pbox(g, Vector3(0, -0.04, 0), Vector3(1.98, 0.04, slen), "wood_dark")
			for rx in [-0.75, 0.0, 0.75]:
				_pcyl(g, Vector3(rx, -0.10, 0.03), 0.056, 0.060, slen + 0.10, "log_c", 10, Vector3(PI * 0.5, 0, 0))
				_pcyl(g, Vector3(rx, -0.10, slen * 0.5 + 0.085), 0.046, 0.046, 0.014, "wood_cut", 8, Vector3(PI * 0.5, 0, 0))
			for b in 7:
				var bx = -0.855 + b * 0.285
				var extra = 0.03 * sin(float(b) * 2.5)
				_pbox(g, Vector3(bx, 0.035, extra * 0.5), Vector3(0.272, 0.075, slen + extra), "reed_a" if b % 2 == 0 else "reed_b")
			_pcyl(parent, Vector3(0, 0.36, 0.04), 0.075, 0.075, 2.00, "log_trim", 10, Vector3(0, 0, PI * 0.5))
			for sx in [-0.86, 0.86]:
				_prod(parent, Vector3(sx, -0.52, 0.08), Vector3(sx, 0.02, 0.72), 0.055, "log_dark")
		"gable":
			# Concept A: vertical plank gable infill + protruding round purlin/ridge log ends + rake overhang
			var tris = []
			_add_prism(tris, Vector3(-1.0, 0.0, -0.06), Vector3(1.0, 0.0, -0.06), Vector3(0.0, 0.625, -0.06), Vector3(0, 0, 0.12))
			_pmesh(parent, tris, "wood_beam")
			_gable_boards(parent)
			var ra = atan2(0.625, 1.0)
			var rlen = sqrt(1.28 * 1.28 + 0.80 * 0.80)
			for side in [-1, 1]:
				var rg = world.group(parent, Vector3(side * 0.64, 0.225, 0.16))
				rg.rotation.z = -side * ra
				_pbox(rg, Vector3(0, 0.035, 0), Vector3(rlen, 0.075, 0.38), "reed_a")
				_pbox(rg, Vector3(0, -0.03, 0), Vector3(rlen, 0.04, 0.34), "wood_dark")
				_pbox(rg, Vector3(0, -0.02, 0.18), Vector3(rlen + 0.04, 0.12, 0.05), "wood_trim")
				# Protruding purlin log end under the rake overhang
				_pcyl(rg, Vector3(0.0, -0.095, 0.02), 0.062, 0.062, 0.42, "log_c", 10, Vector3(PI * 0.5, 0, 0))
				_pcyl(rg, Vector3(0.0, -0.095, 0.235), 0.052, 0.052, 0.014, "wood_cut", 8, Vector3(PI * 0.5, 0, 0))
			_pcyl(parent, Vector3(0.0, 0.69, 0.19), 0.105, 0.105, 0.38, "log_trim", 12, Vector3(PI * 0.5, 0, 0))
			_pcyl(parent, Vector3(0.0, 0.69, 0.384), 0.092, 0.092, 0.012, "wood_cut", 10, Vector3(PI * 0.5, 0, 0))
		"slope_wall":
			# Concept A: left-hand vertical-plank gable triangle + protruding round purlin/ridge log ends + rake overhang
			var tris = []
			_add_prism(tris, Vector3(-1.0, 0.0, -0.06), Vector3(1.0, 0.0, -0.06), Vector3(-1.0, 1.25, -0.06), Vector3(0, 0, 0.12))
			_pmesh(parent, tris, "wood_beam")
			for b in 7:
				var bx = -0.84 + b * 0.26
				var bh = maxf(0.10, (1.0 - (bx + 1.0) * 0.5) * 1.22)
				_pbox(parent, Vector3(bx, bh * 0.5, 0), Vector3(0.23, bh, 0.15), "wood_plank1" if b % 2 == 0 else "wood_plank2")
			var sa = atan2(1.25, 2.0)
			var slen = sqrt(2.30 * 2.30 + 1.4375 * 1.4375)
			var sg = world.group(parent, Vector3(0.15, 0.53125, 0.16))
			sg.rotation.z = -sa
			_pbox(sg, Vector3(0, 0.035, 0), Vector3(slen, 0.075, 0.38), "reed_b")
			_pbox(sg, Vector3(0, -0.03, 0), Vector3(slen, 0.04, 0.34), "wood_dark")
			_pbox(sg, Vector3(0, -0.02, 0.18), Vector3(slen + 0.04, 0.12, 0.05), "wood_trim")
			for px in [-0.75, 0.15]:
				_pcyl(sg, Vector3(px, -0.095, 0.02), 0.068, 0.068, 0.42, "log_c", 10, Vector3(PI * 0.5, 0, 0))
				_pcyl(sg, Vector3(px, -0.095, 0.235), 0.056, 0.056, 0.014, "wood_cut", 8, Vector3(PI * 0.5, 0, 0))
			var rp = Node3D.new()
			rp.name = "RidgePole"
			parent.add_child(rp)
			_pcyl(rp, Vector3(-1.0, 1.32, 0.19), 0.095, 0.095, 0.38, "log_trim", 12, Vector3(PI * 0.5, 0, 0))
			_pcyl(rp, Vector3(-1.0, 1.32, 0.384), 0.084, 0.084, 0.012, "wood_cut", 10, Vector3(PI * 0.5, 0, 0))
		"slope_wall_r":
			# Concept A: right-hand vertical-plank gable triangle + protruding round purlin/ridge log ends + rake overhang
			var tris = []
			_add_prism(tris, Vector3(1.0, 0.0, -0.06), Vector3(-1.0, 0.0, -0.06), Vector3(1.0, 1.25, -0.06), Vector3(0, 0, 0.12))
			_pmesh(parent, tris, "wood_beam")
			for b in 7:
				var bx = 0.84 - b * 0.26
				var bh = maxf(0.10, (1.0 - (1.0 - bx) * 0.5) * 1.22)
				_pbox(parent, Vector3(bx, bh * 0.5, 0), Vector3(0.23, bh, 0.15), "wood_plank1" if b % 2 == 0 else "wood_plank2")
			var sa = atan2(1.25, 2.0)
			var slen = sqrt(2.30 * 2.30 + 1.4375 * 1.4375)
			var sg = world.group(parent, Vector3(-0.15, 0.53125, 0.16))
			sg.rotation.z = sa
			_pbox(sg, Vector3(0, 0.035, 0), Vector3(slen, 0.075, 0.38), "reed_b")
			_pbox(sg, Vector3(0, -0.03, 0), Vector3(slen, 0.04, 0.34), "wood_dark")
			_pbox(sg, Vector3(0, -0.02, 0.18), Vector3(slen + 0.04, 0.12, 0.05), "wood_trim")
			for px in [-0.15, 0.75]:
				_pcyl(sg, Vector3(px, -0.095, 0.02), 0.068, 0.068, 0.42, "log_c", 10, Vector3(PI * 0.5, 0, 0))
				_pcyl(sg, Vector3(px, -0.095, 0.235), 0.056, 0.056, 0.014, "wood_cut", 8, Vector3(PI * 0.5, 0, 0))
			var rp = Node3D.new()
			rp.name = "RidgePole"
			parent.add_child(rp)
			_pcyl(rp, Vector3(1.0, 1.32, 0.19), 0.095, 0.095, 0.38, "log_trim", 12, Vector3(PI * 0.5, 0, 0))
			_pcyl(rp, Vector3(1.0, 1.32, 0.384), 0.084, 0.084, 0.012, "wood_cut", 10, Vector3(PI * 0.5, 0, 0))
		"stairs":
			# Heavy bullnose timber treads, dual stringers, under-brace & outer handrails
			var steps = 9
			for i in steps:
				var t = (i + 0.5) / float(steps)
				var sy = t * WALL_H
				var sz = lerpf(1.0, -1.0, t)
				_pbox(parent, Vector3(0, sy - 0.04, sz), Vector3(1.86, 0.09, 0.28), "wood_plank2" if i % 2 == 0 else "wood_plank1")
				_pbox(parent, Vector3(0, sy - 0.13, sz - 0.09), Vector3(1.82, 0.16, 0.05), "wood_dark")
			var ang = atan2(WALL_H, 2.0)
			var rlen = sqrt(WALL_H * WALL_H + 4.0)
			for side in [-1, 1]:
				# Stringer beam
				_pbox(parent, Vector3(side * 0.94, WALL_H * 0.5 - 0.10, 0), Vector3(0.12, 0.22, rlen), "wood_dark", Vector3(ang, 0, 0))
				# Outer handrail posts & sloped rail (clear of walking lane)
				_pbox(parent, Vector3(side * 0.95, 0.48, 0.92), Vector3(0.08, 0.96, 0.08), "wood_beam")
				_pbox(parent, Vector3(side * 0.95, WALL_H * 0.5 + 0.46, 0.0), Vector3(0.07, 0.92, 0.07), "wood_beam")
				_pbox(parent, Vector3(side * 0.95, WALL_H + 0.44, -0.92), Vector3(0.08, 0.92, 0.08), "wood_beam")
				_pbox(parent, Vector3(side * 0.95, WALL_H * 0.5 + 0.88, 0), Vector3(0.09, 0.08, rlen + 0.10), "wood_trim", Vector3(ang, 0, 0))
				# Alloy post caps
				_pbox(parent, Vector3(side * 0.95, 0.98, 0.92), Vector3(0.10, 0.04, 0.10), "alloy_mid")
		"workbench":
			# Detailed butcher-block bench, lower shelf with lumber/toolbox, pegged backboard with hanging tools, vise & holo pad
			# Butcher-block top + metal edge trim
			for p in 3:
				_pbox(parent, Vector3(0, 0.88, -0.27 + p * 0.27), Vector3(1.68, 0.11, 0.255), "wood_plank2" if p == 1 else "wood_plank1")
			_pbox(parent, Vector3(0, 0.88, 0.42), Vector3(1.70, 0.12, 0.04), "alloy_dark")
			_pbox(parent, Vector3(0, 0.945, -0.02), Vector3(1.56, 0.025, 0.72), "stone_mid")
			# Sturdy legs + cross-stretchers + lower storage shelf
			for sx in [-0.74, 0.74]:
				for sz in [-0.34, 0.34]:
					_pbox(parent, Vector3(sx, 0.44, sz), Vector3(0.12, 0.88, 0.12), "wood_dark")
					_pbox(parent, Vector3(sx, 0.05, sz), Vector3(0.15, 0.10, 0.15), "alloy_dark")
			_pbox(parent, Vector3(0, 0.26, 0), Vector3(1.48, 0.07, 0.66), "wood_beam")
			# Stacked spare lumber & alloy toolbox on lower shelf
			_pbox(parent, Vector3(-0.34, 0.34, 0.04), Vector3(0.64, 0.08, 0.34), "wood_trim")
			_pbox(parent, Vector3(-0.32, 0.41, 0.02), Vector3(0.58, 0.07, 0.26), "wood_plank2")
			_pbox(parent, Vector3(0.38, 0.40, 0.04), Vector3(0.46, 0.22, 0.28), "alloy_orange")
			_pbox(parent, Vector3(0.38, 0.52, 0.04), Vector3(0.18, 0.04, 0.06), "alloy_dark")
			# Backboard & tool rack with hanging wrench, hammer & saw
			_pbox(parent, Vector3(0, 1.34, -0.39), Vector3(1.62, 0.82, 0.06), "wood_dark")
			_pbox(parent, Vector3(0, 1.56, -0.34), Vector3(1.48, 0.06, 0.05), "alloy_mid")
			# Hammer
			_pbox(parent, Vector3(-0.48, 1.38, -0.33), Vector3(0.045, 0.34, 0.04), "wood_trim")
			_pbox(parent, Vector3(-0.48, 1.53, -0.33), Vector3(0.18, 0.08, 0.06), "alloy_bright")
			# Wrench
			_pbox(parent, Vector3(-0.18, 1.40, -0.33), Vector3(0.05, 0.32, 0.03), "alloy_bright")
			_pbox(parent, Vector3(-0.18, 1.55, -0.33), Vector3(0.12, 0.08, 0.035), "alloy_bright")
			# Saw blade + handle
			_pbox(parent, Vector3(0.22, 1.34, -0.33), Vector3(0.42, 0.11, 0.02), "alloy_mid")
			_pbox(parent, Vector3(0.44, 1.36, -0.32), Vector3(0.11, 0.15, 0.045), "alloy_orange")
			# Bench vise on front-left
			_pbox(parent, Vector3(-0.64, 0.98, 0.37), Vector3(0.24, 0.14, 0.18), "alloy_dark")
			_pbox(parent, Vector3(-0.64, 1.00, 0.47), Vector3(0.22, 0.12, 0.06), "alloy_mid")
			_pcyl(parent, Vector3(-0.64, 0.96, 0.53), 0.02, 0.02, 0.20, "alloy_bright", 6, Vector3(0, 0, PI * 0.5))
			# Angled holographic schematic pad on right
			_pbox(parent, Vector3(0.28, 0.98, 0.04), Vector3(0.58, 0.04, 0.40), "alloy_dark")
			_pbox(parent, Vector3(0.28, 1.005, 0.04), Vector3(0.50, 0.015, 0.32), "glow_cyan")
			if not is_ghost:
				world.lamp(parent, Vector3(0.28, 1.38, 0.04), "6cf7ff", 1.2, 4.2)
		"heater":
			# Cast-alloy thermal stove on octagonal stone hearth with visible glowing firebox grate, radiator fins & flue
			_pcyl(parent, Vector3(0, 0.08, 0), 0.48, 0.52, 0.16, "stone_dark", 8)
			_pcyl(parent, Vector3(0, 0.22, 0), 0.38, 0.42, 0.14, "alloy_dark", 8)
			# Glowing ember core inside vertical alloy grate bars
			_pcyl(parent, Vector3(0, 0.52, 0), 0.25, 0.26, 0.42, "glow_amber", 10)
			for i in 8:
				var a = i * TAU / 8.0
				_pbox(parent, Vector3(cos(a) * 0.30, 0.52, sin(a) * 0.30), Vector3(0.055, 0.48, 0.055), "alloy_dark", Vector3(0, -a, 0))
			# Stacked radiator heat-exchanger fins
			for f in 3:
				_pcyl(parent, Vector3(0, 0.78 + f * 0.09, 0), 0.34 - f * 0.03, 0.36 - f * 0.03, 0.05, "alloy_mid", 8)
			# Top hood & exhaust flue with rain cap
			_pcyl(parent, Vector3(0, 1.04, 0), 0.14, 0.26, 0.16, "alloy_dark", 8)
			_pcyl(parent, Vector3(0, 1.30, 0), 0.10, 0.11, 0.40, "alloy_dark", 8)
			_pcyl(parent, Vector3(0, 1.54, 0), 0.18, 0.20, 0.05, "alloy_orange", 8)
			if not is_ghost:
				world.lamp(parent, Vector3(0, 0.95, 0), "ff9d4d", 4.5, 9.5)
		"beacon":
			# Ruggedized expedition comms console with twin crystal power cells, angled display & lattice mast
			_pbox(parent, Vector3(0, 0.08, 0), Vector3(1.32, 0.16, 0.72), "alloy_dark")
			_pbox(parent, Vector3(0, 0.50, -0.04), Vector3(1.18, 0.76, 0.54), "alloy_mid")
			# Sloped front control panel + glowing telemetry screen
			_pbox(parent, Vector3(0, 0.92, 0.04), Vector3(1.14, 0.16, 0.50), "alloy_dark", Vector3(0.32, 0, 0))
			_pbox(parent, Vector3(-0.16, 0.99, 0.08), Vector3(0.62, 0.04, 0.30), "glow_cyan", Vector3(0.32, 0, 0))
			for i in 3:
				_pbox(parent, Vector3(0.34, 0.97 + i * 0.01, -0.04 + i * 0.09), Vector3(0.18, 0.03, 0.05), "glow_amber" if i == 0 else "alloy_orange", Vector3(0.32, 0, 0))
			# Twin caged flux-crystal power cells on sides
			for sx in [-0.64, 0.64]:
				_pcyl(parent, Vector3(sx, 0.50, 0.02), 0.09, 0.09, 0.52, "glow_cyan", 6)
				_pcyl(parent, Vector3(sx, 0.78, 0.02), 0.12, 0.12, 0.08, "alloy_dark", 6)
				_pcyl(parent, Vector3(sx, 0.22, 0.02), 0.12, 0.12, 0.08, "alloy_dark", 6)
			# Braced antenna mast, cross-arms, dish & beacon orb
			_pcyl(parent, Vector3(0, 2.65, -0.14), 0.045, 0.075, 3.6, "alloy_bright", 8)
			for side in [-1, 1]:
				_prod(parent, Vector3(side * 0.42, 0.88, -0.14), Vector3(0, 2.15, -0.14), 0.024, "alloy_dark")
			_pbox(parent, Vector3(0, 3.45, -0.14), Vector3(0.92, 0.05, 0.05), "alloy_orange")
			_pbox(parent, Vector3(0, 3.95, -0.14), Vector3(0.56, 0.05, 0.05), "alloy_bright")
			_pcyl(parent, Vector3(0, 3.15, 0.02), 0.34, 0.10, 0.16, "alloy_mid", 10, Vector3(1.15, 0, 0))
			_porb(parent, Vector3(0, 4.52, -0.14), Vector3(0.28, 0.28, 0.28), "glow_cyan")
			if not is_ghost:
				world.lamp(parent, Vector3(0, 4.52, -0.14), "64ffff", 2.4, 6.0)
		"table":
			# Breadboard-ended timber dining/craft table with trestle stretchers, brass pins & iron ferrules
			for j in 4:
				var tz = -0.315 + j * 0.21
				_pbox(parent, Vector3(0, 0.755, tz), Vector3(1.18, 0.052, 0.198), "wood_plank2" if j % 2 == 0 else "wood_plank1")
			# Breadboard end caps + brass dowel pins
			for sx in [-0.665, 0.665]:
				_pbox(parent, Vector3(sx, 0.754, 0), Vector3(0.145, 0.054, 0.855), "wood_trim")
				for pz in [-0.28, 0.0, 0.28]:
					_pcyl(parent, Vector3(sx, 0.782, pz), 0.012, 0.012, 0.008, "brass", 6)
			# Recessed apron frame + under-bevel
			_pbox(parent, Vector3(0, 0.685, 0), Vector3(1.18, 0.09, 0.68), "wood_dark")
			for sx in [-0.56, 0.56]:
				for sz in [-0.31, 0.31]:
					# Tapered square-chamfered leg + bronze foot ferrule
					_pcyl(parent, Vector3(sx, 0.37, sz), 0.052, 0.038, 0.70, "wood_beam", 4, Vector3(0, PI * 0.25, 0))
					_pcyl(parent, Vector3(sx, 0.045, sz), 0.044, 0.042, 0.09, "bronze", 4, Vector3(0, PI * 0.25, 0))
				# Side lower stretchers & top knee corbels
				_pbox(parent, Vector3(sx, 0.20, 0), Vector3(0.06, 0.065, 0.60), "wood_dark")
				_prod(parent, Vector3(sx, 0.54, -0.30), Vector3(sx * 0.82, 0.68, -0.30), 0.028, "wood_dark")
				_prod(parent, Vector3(sx, 0.54, 0.30), Vector3(sx * 0.82, 0.68, 0.30), 0.028, "wood_dark")
			# Central pegged H-stretcher beam
			_pbox(parent, Vector3(0, 0.20, 0), Vector3(1.22, 0.065, 0.085), "wood_trim")
			for sx in [-0.59, 0.59]:
				_pbox(parent, Vector3(sx, 0.20, 0), Vector3(0.04, 0.09, 0.04), "brass")
		"chair":
			# Ergonomic frontier craftsman chair with reclined slatted backrest & padded hide cushion
			# Planked seat + front bullnose edge
			for j in 3:
				_pbox(parent, Vector3(0, 0.445, -0.15 + j * 0.15), Vector3(0.48, 0.042, 0.142), "wood_plank2" if j == 1 else "wood_plank1")
			_pbox(parent, Vector3(0, 0.415, 0), Vector3(0.44, 0.045, 0.42), "wood_dark")
			# Padded hide-and-reed seat cushion
			_pbox(parent, Vector3(0, 0.478, 0.01), Vector3(0.41, 0.036, 0.38), "hide_warm")
			_pbox(parent, Vector3(0, 0.482, 0.01), Vector3(0.36, 0.032, 0.33), "weave_red")
			# Front legs + bronze feet
			for sx in [-0.20, 0.20]:
				_pcyl(parent, Vector3(sx, 0.215, 0.19), 0.030, 0.024, 0.43, "wood_beam", 4, Vector3(0, PI * 0.25, 0))
				_pcyl(parent, Vector3(sx, 0.035, 0.19), 0.028, 0.026, 0.07, "bronze", 4, Vector3(0, PI * 0.25, 0))
				# Back leg extending cleanly up into reclined backrest stile
				_pcyl(parent, Vector3(sx, 0.215, -0.19), 0.032, 0.025, 0.43, "wood_beam", 4, Vector3(0, PI * 0.25, 0))
				_pcyl(parent, Vector3(sx, 0.035, -0.19), 0.028, 0.026, 0.07, "bronze", 4, Vector3(0, PI * 0.25, 0))
				_prod(parent, Vector3(sx, 0.44, -0.19), Vector3(sx, 0.98, -0.26), 0.028, "wood_dark")
				_pbox(parent, Vector3(sx, 0.99, -0.26), Vector3(0.062, 0.04, 0.062), "brass")
				# Side stretchers
				_pbox(parent, Vector3(sx, 0.15, 0.0), Vector3(0.035, 0.04, 0.36), "wood_dark")
			_pbox(parent, Vector3(0, 0.15, -0.19), Vector3(0.38, 0.04, 0.035), "wood_dark")
			# Reclined backrest rails & 3 vertical craftsman slats
			var back = world.group(parent, Vector3(0, 0.72, -0.225))
			back.rotation.x = -0.13
			_pbox(back, Vector3(0, 0.21, 0), Vector3(0.45, 0.085, 0.042), "wood_trim")
			_pbox(back, Vector3(0, -0.16, 0), Vector3(0.42, 0.055, 0.036), "wood_dark")
			for bx in [-0.12, 0.0, 0.12]:
				_pbox(back, Vector3(bx, 0.025, 0), Vector3(0.065, 0.34, 0.024), "wood_plank2")
		"rug":
			# Layered woven reed & crimson-bordered hearth rug with organic predator-hide pelt centerpiece
			_pbox(parent, Vector3(0, 0.008, 0), Vector3(2.04, 0.014, 1.44), "reed_a")
			_pbox(parent, Vector3(0, 0.011, 0), Vector3(1.88, 0.014, 1.28), "weave_red")
			_pbox(parent, Vector3(0, 0.014, 0), Vector3(1.68, 0.014, 1.08), "reed_b")
			# Woven fringe tassels along both short ends
			for sx in [-1.05, 1.05]:
				for i in 11:
					var fz = -0.65 + i * 0.13
					_pbox(parent, Vector3(sx, 0.006, fz), Vector3(0.09, 0.008, 0.045), "reed_b" if i % 2 == 0 else "wood_trim")
			# Contoured predator-hide pelt centerpiece (body + 4 splayed limb lobes + spine stripe)
			_pcyl(parent, Vector3(0, 0.018, 0), 0.56, 0.58, 0.014, "hide_pelt", 12)
			_pbox(parent, Vector3(0, 0.019, 0), Vector3(1.18, 0.014, 0.68), "hide_pelt")
			for sx in [-0.58, 0.58]:
				for sz in [-0.36, 0.36]:
					_pcyl(parent, Vector3(sx, 0.018, sz), 0.18, 0.20, 0.013, "hide_pelt", 8)
					_pcyl(parent, Vector3(sx * 1.04, 0.020, sz * 1.04), 0.10, 0.11, 0.012, "hide_warm", 8)
			_pbox(parent, Vector3(0, 0.022, 0), Vector3(1.22, 0.009, 0.14), "wood_dark")
			_pbox(parent, Vector3(0, 0.023, 0), Vector3(0.96, 0.008, 0.05), "hide_warm")
		"lamp":
			# Heirloom bronze-and-timber caged crystal lantern with glass chimney & brass carry bail
			_pcyl(parent, Vector3(0, 0.025, 0), 0.135, 0.155, 0.05, "wood_dark", 8)
			_pcyl(parent, Vector3(0, 0.065, 0), 0.115, 0.130, 0.035, "bronze", 8)
			# Glowing faceted flux-crystal core + warm glass chimney
			_pcyl(parent, Vector3(0, 0.165, 0), 0.042, 0.058, 0.15, "glow_warm", 6)
			_pcyl(parent, Vector3(0, 0.255, 0), 0.006, 0.042, 0.045, "glow_warm", 6)
			if not is_ghost:
				_pcyl(parent, Vector3(0, 0.18, 0), 0.088, 0.095, 0.20, "glass_warm", 10)
			# 4 protective bronze lantern cage ribs
			for i in 4:
				var a = i * PI * 0.5 + PI * 0.25
				var rx = cos(a) * 0.105
				var rz = sin(a) * 0.105
				_prod(parent, Vector3(rx, 0.075, rz), Vector3(rx * 0.92, 0.295, rz * 0.92), 0.011, "bronze")
			# Stepped vented bronze hood, brass cap & tilted carry bail
			_pcyl(parent, Vector3(0, 0.30, 0), 0.115, 0.138, 0.035, "bronze", 8)
			_pcyl(parent, Vector3(0, 0.335, 0), 0.055, 0.110, 0.045, "alloy_dark", 8)
			_pcyl(parent, Vector3(0, 0.372, 0), 0.028, 0.042, 0.032, "brass", 8)
			_prod(parent, Vector3(-0.10, 0.31, 0), Vector3(-0.07, 0.42, 0.05), 0.009, "brass")
			_prod(parent, Vector3(0.10, 0.31, 0), Vector3(0.07, 0.42, 0.05), 0.009, "brass")
			_prod(parent, Vector3(-0.07, 0.42, 0.05), Vector3(0.07, 0.42, 0.05), 0.010, "brass")
			if not is_ghost:
				world.lamp(parent, Vector3(0, 0.22, 0), "ffd28a", 2.8, 9.0)

func build_colliders(body, id):
	if id in Storage.SIZES:
		var bounds = Storage.SIZES[id]
		_add_box_col(body, Vector3.UP * bounds.y * 0.5, bounds)
		return
	match id:
		"core":
			_add_box_col(body, Vector3(0, 0.74, 0), Vector3(0.88, 1.48, 0.88))
		"bed":
			_add_box_col(body, Vector3(0, 0.24, 0), Vector3(0.92, 0.48, 1.84))
		"foundation":
			_add_box_col(body, Vector3(0, -0.12, 0), Vector3(2.0, 0.24, 2.0))
		"floor":
			_add_box_col(body, Vector3(0, -0.08, 0), Vector3(2.0, 0.16, 2.0))
		"wall", "plank_wall":
			_add_box_col(body, Vector3(0, WALL_H * 0.5, 0), Vector3(2.0, WALL_H, 0.18))
		"doorway":
			_add_box_col(body, Vector3(-0.75, WALL_H * 0.5, 0), Vector3(0.50, WALL_H, 0.18))
			_add_box_col(body, Vector3(0.75, WALL_H * 0.5, 0), Vector3(0.50, WALL_H, 0.18))
			_add_box_col(body, Vector3(0, 2.31, 0), Vector3(2.0, 0.38, 0.18))
		"window":
			_add_box_col(body, Vector3(0, WALL_H * 0.5, 0), Vector3(2.0, WALL_H, 0.18))
		"pillar":
			_add_box_col(body, Vector3(0, WALL_H * 0.5, 0), Vector3(0.24, WALL_H, 0.24))
		"half_wall", "plank_half_wall":
			_add_box_col(body, Vector3(0, 0.625, 0), Vector3(2.0, 1.25, 0.18))
		"roof":
			var slope_ang = atan2(1.25, 2.0)
			var slope_len = sqrt(2.0 * 2.0 + 1.25 * 1.25)
			_add_box_col(body, Vector3(0, 0.625, 0), Vector3(2.0, 0.16, slope_len), Vector3(slope_ang, 0, 0))
		"roof_ridge":
			var ra = atan2(0.625, 1.0)
			var hl = sqrt(1.0 + 0.625 * 0.625)
			_add_box_col(body, Vector3(0, 0.3125, 0.5), Vector3(2.0, 0.16, hl), Vector3(ra, 0, 0))
			_add_box_col(body, Vector3(0, 0.3125, -0.5), Vector3(2.0, 0.16, hl), Vector3(-ra, 0, 0))
		"roof_outer":
			var sh = ConvexPolygonShape3D.new()
			sh.points = PackedVector3Array([Vector3(-1, 1.25, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 1.10, -1), Vector3(-1, -0.15, 1), Vector3(1, -0.15, 1), Vector3(1, -0.15, -1)])
			var cs = CollisionShape3D.new()
			cs.shape = sh
			body.add_child(cs)
		"roof_inner":
			var sh = ConvexPolygonShape3D.new()
			sh.points = PackedVector3Array([Vector3(-1, 1.25, -1), Vector3(-1, 1.25, 1), Vector3(1, 0, 1), Vector3(1, 1.25, -1), Vector3(-1, 1.10, -1), Vector3(-1, 1.10, 1), Vector3(1, -0.15, 1), Vector3(1, 1.10, -1)])
			var cs = CollisionShape3D.new()
			cs.shape = sh
			body.add_child(cs)
		"roof_eave":
			var ea = atan2(0.50, 1.05)
			var el = sqrt(1.05 * 1.05 + 0.50 * 0.50)
			_add_box_col(body, Vector3(0, 0.17, 0.525), Vector3(2.0, 0.14, el), Vector3(ea, 0, 0))
		"gable":
			_add_box_col(body, Vector3(0, 0.31, 0), Vector3(1.8, 0.62, 0.18))
		"slope_wall":
			_add_box_col(body, Vector3(-0.35, 0.55, 0), Vector3(1.3, 1.10, 0.18))
		"slope_wall_r":
			_add_box_col(body, Vector3(0.35, 0.55, 0), Vector3(1.3, 1.10, 0.18))
		"stairs":
			# Smooth walkable ramp collider
			var ang = atan2(WALL_H, 2.0)
			var rlen = sqrt(WALL_H * WALL_H + 4.0)
			_add_box_col(body, Vector3(0, WALL_H * 0.5 - 0.08, 0), Vector3(1.96, 0.16, rlen), Vector3(ang, 0, 0))
		"workbench":
			_add_box_col(body, Vector3(0, 0.52, 0), Vector3(1.68, 1.04, 0.90))
		"heater":
			_add_box_col(body, Vector3(0, 0.5, 0), Vector3(0.76, 1.0, 0.76))
		"beacon":
			_add_box_col(body, Vector3(0, 0.5, 0), Vector3(1.26, 1.0, 0.64))
		"table":
			_add_box_col(body, Vector3(0, 0.39, 0), Vector3(1.48, 0.78, 0.86))
		"chair":
			_add_box_col(body, Vector3(0, 0.24, 0), Vector3(0.48, 0.48, 0.46))
			_add_box_col(body, Vector3(0, 0.72, -0.22), Vector3(0.46, 0.54, 0.08))
		"rug":
			_add_box_col(body, Vector3(0, 0.008, 0), Vector3(2.04, 0.016, 1.44))
		"lamp":
			_add_box_col(body, Vector3(0, 0.19, 0), Vector3(0.28, 0.38, 0.28))

func local_sockets(id):
	var s = []
	match id:
		"foundation", "floor":
			for off in [Vector3(GRID, 0, 0), Vector3(-GRID, 0, 0), Vector3(0, 0, GRID), Vector3(0, 0, -GRID)]:
				s.append({"pos": off, "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3.ZERO, "rot": 0.0, "kind": "surface_center"})
			s.append({"pos": Vector3(0, 0, -1.0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(0, 0, 1.0), "rot": PI, "kind": "wall_edge"})
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": PI * 0.5, "kind": "wall_edge"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": -PI * 0.5, "kind": "wall_edge"})
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					s.append({"pos": Vector3(sx, 0, sz), "rot": 0.0, "kind": "corner"})
		"wall", "doorway", "window", "plank_wall":
			s.append({"pos": Vector3(0, WALL_H, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(0, WALL_H, -1.0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(0, WALL_H, 1.0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": 0.0, "kind": "corner"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": 0.0, "kind": "corner"})
		"pillar":
			s.append({"pos": Vector3(0, WALL_H, 0), "rot": 0.0, "kind": "corner"})
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					s.append({"pos": Vector3(sx, WALL_H, sz), "rot": 0.0, "kind": "deck_center"})
		"half_wall", "plank_half_wall":
			s.append({"pos": Vector3(0, 1.25, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": 0.0, "kind": "corner"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": 0.0, "kind": "corner"})
		"roof":
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 0, -GRID), "rot": PI, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 1.25, -GRID), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, GRID), "rot": 0.0, "kind": "roof_center"})
		"roof_ridge":
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, GRID), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, -GRID), "rot": PI, "kind": "roof_center"})
		"roof_outer", "roof_inner":
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 0, GRID), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 0, -GRID), "rot": 0.0, "kind": "roof_center"})
		"stairs":
			s.append({"pos": Vector3(0, WALL_H, -GRID), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(0, 0, GRID), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "deck_center"})
	return s

func update_preview(cam, player_pos, bag, free_place = false):
	var d = piece_def(selected)
	if ghost_type != d.id:
		rebuild_ghost()
	ghost_root.visible = true
	aim_dismantle = null

	var space = get_world_3d().direct_space_state
	var ray_from = cam.global_position
	var ray_dir = -cam.global_basis.z
	var ray_to = ray_from + ray_dir * 8.0
	var q = PhysicsRayQueryParameters3D.create(ray_from, ray_to, 3) # layers 1 (world) + 2 (build)
	var hit = space.intersect_ray(q)

	var hit_pos = to_local(ray_from + ray_dir * 4.5)
	var hit_on_build = false
	if not hit.is_empty():
		hit_pos = to_local(hit.position)
		var col = hit.collider
		if col and col.has_meta("piece"):
			aim_dismantle = col.get_meta("piece")
			hit_on_build = true
	else:
		hit_pos = world.ground(hit_pos.x, hit_pos.z)

	var candidate_pos = hit_pos
	var candidate_rot = free_rot
	preview_snapped = false

	if not free_place and d.snaps.size() > 0 and pieces.size() > 0:
		var best_dist = 1.55
		var best_sock = null
		for p in pieces:
			if p.pos.distance_to(hit_pos) > 5.5:
				continue
			for s in p.sockets:
				if not (s.kind in d.snaps):
					continue
				var dist = s.world_pos.distance_to(hit_pos)
				if dist < best_dist:
					best_dist = dist
					best_sock = s
		if best_sock != null:
			candidate_pos = best_sock.world_pos
			var step = d.snap_rot
			var diff = wrapf(free_rot - best_sock.world_rot, -PI, PI)
			candidate_rot = wrapf(best_sock.world_rot + float(roundi(diff / step)) * step, -PI, PI)
			preview_snapped = true

	if not preview_snapped:
		if d.id == "foundation":
			var g = world.ground(candidate_pos.x, candidate_pos.z)
			candidate_pos = Vector3(g.x, g.y + 0.20, g.z)
		elif d.id in ["workbench", "heater", "beacon"]:
			if not hit_on_build:
				candidate_pos = world.ground(candidate_pos.x, candidate_pos.z)
		elif not hit_on_build:
			candidate_pos = world.ground(candidate_pos.x, candidate_pos.z)

	preview_pos = candidate_pos
	preview_rot = candidate_rot
	ghost_root.position = preview_pos
	ghost_root.rotation = Vector3(0, preview_rot, 0)

	preview_valid = validate_placement(d, preview_pos, preview_rot, player_pos, bag)
	apply_ghost_mat(ghost_ok_mat if preview_valid else ghost_bad_mat)
	return preview_valid

func _same_slot_group(a, b):
	if a in WALL_SLOTS and b in WALL_SLOTS:
		return true
	var decks = ["foundation", "floor"]
	if a in decks and b in decks:
		return true
	var roofs = ["roof", "roof_ridge", "roof_outer", "roof_inner"]
	if a in roofs and b in roofs:
		return true
	return a == b

func validate_placement(d, p, rot_y, player_pos, bag):
	preview_reason = ""
	if d.get("deferred", false): return false
	if d.id == "core" and not world.rescued:
		preview_reason = "Rescue Issa to unlock the Core"
		return false
	for i in 6:
		if bag[i] < d.cost[i]:
			preview_reason = "Need " + cost_text(d.cost)
			return false
	preview_reason = world.build_limit(Vector2(p.x,p.z))
	if preview_reason != "":
		return false
	if d.id == "foundation":
		if p.y - world.height(p.x, p.z) > 2.2:
			preview_reason = "Too high above ground"
			return false
		if not world.clear_for_build(p, 1.35):
			preview_reason = "Blocked by wreck or obstacle"
			return false
	elif d.id in ["workbench", "heater", "beacon"]:
		if not world.clear_for_build(p, 0.65):
			preview_reason = "Obstructed"
			return false
	else:
		if not world.clear_for_build(p, 0.65):
			preview_reason = "Obstructed"
			return false
	if d.id in Storage.SIZES:
		var bounds = Storage.SIZES[d.id]
		var local_player = (player_pos - p).rotated(Vector3.UP, -rot_y)
		if abs(local_player.x) < bounds.x * 0.5 + 0.32 and abs(local_player.z) < bounds.z * 0.5 + 0.32 and abs(local_player.y) < bounds.y:
			preview_reason = "Too close to you"
			return false
		var query = PhysicsShapeQueryParameters3D.new()
		query.shape = BoxShape3D.new()
		query.shape.size = bounds - Vector3.ONE * 0.04
		query.transform = Transform3D(Basis(Vector3.UP, rot_y), to_global(p + Vector3.UP * bounds.y * 0.5))
		query.collision_mask = 2
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			preview_reason = "Leave space for storage"
			return false
	# Prevent duplicate overlap in the same slot
	for existing in pieces:
		if d.id in ["core", "bed"] and existing.id in ["heater", "workbench", "beacon", "core", "bed"] and existing.pos.distance_to(p) < 1.05:
			preview_reason = "Leave room between stations"
			return false
		if existing.pos.distance_to(p) < 0.22 and _same_slot_group(existing.id, d.id):
			preview_reason = "Already built here"
			return false
	# Prevent trapping player inside solid wall/station
	if d.id in PLANK_WALLS:
		var local_player = (player_pos - p).rotated(Vector3.UP, -rot_y)
		var height = _plank_height(d.id)
		if absf(local_player.x) < GRID * 0.5 + 0.32 and absf(local_player.z) < 0.41 and local_player.y > -1.8 and local_player.y < height:
			preview_reason = "Too close to you"
			return false
	if d.id in ["wall", "workbench", "heater", "beacon", "core", "bed"] and player_pos.distance_to(p + Vector3.UP * 0.9) < 0.72:
		preview_reason = "Too close to you"
		return false
	return true

func place_piece(id, p, rot_y):
	var root = Node3D.new()
	root.position = p
	root.rotation = Vector3(0, rot_y, 0)
	add_child(root)
	build_visuals(root, id, false)

	var body = StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	root.add_child(body)
	build_colliders(body, id)

	var basis = Basis(Vector3.UP, rot_y)
	var world_socks = []
	for s in local_sockets(id):
		world_socks.append({
			"world_pos": p + basis * s.pos,
			"world_rot": wrapf(rot_y + s.rot, -PI, PI),
			"kind": s.kind
		})

	var rec = {
		"id": id,
		"node": root,
		"body": body,
		"pos": p,
		"rot_y": rot_y,
		"sockets": world_socks
	}
	body.set_meta("piece", rec)
	pieces.append(rec)
	if id in Inventory.STORAGE:
		rec.merge({"title":piece_def(id).name, "stock":Inventory.empty(Inventory.STORAGE[id])})
		containers.append(rec)
	elif id == "core":
		rec.merge({"title": "Settlement %02d" % (cores.size()+1), "tier": 0, "active": false, "region": world.wilds.index_at(Vector2(p.x,p.z))})
		cores.append(rec)
	elif id == "bed":
		beds.append(rec)
	claims_dirty = true
	if id == "foundation":
		sync_grass_decks()
	if id in PLANK_WALLS or id in GABLES:
		_align_planks(rec)
	if id in STRAIGHT_WALLS or id in ["roof", "slope_wall", "slope_wall_r"]:
		refresh_wall_ends()
	return rec

func remove_piece(rec):
	if not rec or not (rec in pieces):
		return null
	if rec.has("stock"):
		if Inventory.used(rec.stock) > 0: return null
		containers.erase(rec)
	var d = piece_def(rec.id)
	pieces.erase(rec)
	if rec.id == "core":
		cores.erase(rec)
	elif rec.id == "bed":
		beds.erase(rec)
	claims_dirty = true
	if is_instance_valid(rec.node):
		rec.node.queue_free()
	if rec.id == "foundation":
		sync_grass_decks()
	if rec.id in PLANK_WALLS or rec.id in GABLES:
		_align_planks(rec)
	if rec.id in STRAIGHT_WALLS or rec.id in ["roof", "slope_wall", "slope_wall_r"]:
		refresh_wall_ends()
	return Settlement.refund(rec, d.cost) if rec.id == "core" else d.cost

func clear_all():
	for rec in pieces:
		if is_instance_valid(rec.node):
			rec.node.queue_free()
	pieces.clear()
	cores.clear()
	beds.clear()
	containers.clear()
	claims_dirty = true
	sync_grass_decks()

func sync_grass_decks():
	if not world or not world.has_method("set_grass_decks"):
		return
	var decks = []
	for rec in pieces:
		if rec.id == "foundation":
			decks.append(Vector4(rec.pos.x, rec.pos.z, rec.rot_y, 1.15))
	world.set_grass_decks(decks)

func count_of(id):
	var c = 0
	for rec in pieces:
		if rec.id == id:
			c += 1
	return c

func nearest_piece(p, id, max_dist = 999.0):
	var best = null
	var bd = max_dist
	for rec in pieces:
		if rec.id != id:
			continue
		var d = rec.pos.distance_to(p)
		if d < bd:
			bd = d
			best = rec
	return best

func has_heater_near(p, radius = 8.0):
	return nearest_piece(p, "heater", radius) != null

func shelter_state(p):
	# Returns {sheltered: bool, roof: bool, walls: int, warm_heater: bool}
	var space = get_world_3d().direct_space_state
	var origin = to_global(p) + Vector3.UP * 1.15
	var up_q = PhysicsRayQueryParameters3D.create(origin, origin + Vector3.UP * 10.0, 2)
	var roof = not space.intersect_ray(up_q).is_empty()
	var walls = 0
	for dir in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var hq = PhysicsRayQueryParameters3D.create(origin, origin + dir * 6.5, 2)
		if not space.intersect_ray(hq).is_empty():
			walls += 1
	var warm_heater = has_heater_near(p, 8.0)
	return {
		"sheltered": roof and walls >= 2,
		"roof": roof,
		"walls": walls,
		"warm_heater": warm_heater
	}

func serialize():
	var arr = []
	for rec in pieces:
		arr.append({
			"id": rec.id,
			"p": [snappedf(rec.pos.x, 0.001), snappedf(rec.pos.y, 0.001), snappedf(rec.pos.z, 0.001)],
			"r": snappedf(rec.rot_y, 0.0001)
		})
		if rec.has("stock"):
			arr[-1].merge({"title":rec.title, "stock":rec.stock.duplicate(true)})
		elif rec.id == "core":
			arr[-1].merge({"title": rec.title, "tier": rec.tier})
	return arr

func deserialize(arr):
	clear_all()
	if not (arr is Array):
		return
	for row in arr:
		if row is Dictionary and row.has("id") and row.has("p") and row.has("r"):
			var p = row.p
			var rec = place_piece(str(row.id), Vector3(float(p[0]), float(p[1]), float(p[2])), float(row.r))
			if rec.has("stock"):
				rec.title = row.get("title", rec.title)
				rec.stock = Inventory.decode(row.get("stock", rec.stock))
				Storage.update_fill(world, rec)
			elif rec.id == "core":
				rec.title = row.get("title",rec.title)
				rec.tier = int(row.get("tier",0))
	refresh_wall_ends()

func cost_text(cost):
	var names = ["timber", "stone", "reed", "alloy", "crystal", "hide"]
	var parts = []
	for i in 6:
		if cost[i] > 0:
			parts.append(str(cost[i]) + " " + names[i])
	return ", ".join(parts)
