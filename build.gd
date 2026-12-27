extends Node3D

const GRID = 2.0
const WALL_H = 2.5

# Piece definitions: id, name, short, cat ("structure"|"station"|"storage"), cost [timber, stone, reed, alloy, crystal, hide], snap_kinds, rot_step
const Settlement = preload("res://settlement.gd")
const Storage = preload("res://storage.gd")
const Inventory = preload("res://inventory.gd")
const Forge = preload("res://field_forge.gd")
const WOOD_SHADER = preload("res://build_wood.gdshader")
const OUTPOST_SHADER = preload("res://build_outpost.gdshader")
const WALL_LOG_TONES = ["wall_log_a", "wall_log_b", "wall_log_c"]
const LOG_WALLS = ["wall", "doorway", "window", "half_wall"]
const PLANK_WALLS = ["plank_wall", "plank_half_wall"]
const OUTPOST_FRAMES = ["outpost_wall", "outpost_doorway", "outpost_window"]
const OUTPOST_WALLS = OUTPOST_FRAMES + ["outpost_half_wall"]
const JOINT_TOLERANCE = 0.01 # Allow for rounded save positions and angles.
const OUTPOST_GABLES = ["outpost_gable", "outpost_slope_l", "outpost_slope_r"]
const STRAIGHT_WALLS = LOG_WALLS + PLANK_WALLS + OUTPOST_WALLS
const GABLES = ["gable", "slope_wall", "slope_wall_r"]
const WALL_SLOTS = STRAIGHT_WALLS + GABLES + OUTPOST_GABLES
const TRANSIT_PADS = ["waystone_pad", "waystone_field", "transit_hub", "transit_pad"]
var containers = []
var cores = []
var beds = []
var transit_pads = []
var claims_dirty = false
const PIECES = [
	{"id": "foundation", "name": "Stone Foundation", "short": "FOUND", "cat": "structure", "subcategory": "Foundations", "cost": [0, 4, 0, 0, 0, 0], "snaps": ["deck_center"], "snap_rot": PI * 0.5},
	{"id": "floor",      "name": "Timber Floor",     "short": "FLOOR", "cat": "structure", "subcategory": "Floors", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["deck_center"], "snap_rot": PI * 0.5},
	{"id": "wall",       "name": "Timber Wall",      "short": "WALL",  "cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "doorway",    "name": "Timber Doorway",   "short": "DOOR",  "cat": "structure", "subcategory": "Doors", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "window",     "name": "Window Wall",      "short": "WIN",   "cat": "structure", "subcategory": "Windows", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "pillar",      "name": "Timber Post",      "short": "POST",      "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["corner"], "snap_rot": PI * 0.5},
	{"id": "pillar_half", "name": "Half Post",        "short": "HALF POST", "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["corner"], "snap_rot": PI * 0.5},
	{"id": "beam",        "name": "Timber Beam 2m",   "short": "BEAM 2M",   "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["beam_2m", "wall_edge"], "snap_rot": PI * 0.5},
	{"id": "beam_half",   "name": "Timber Beam 1m",   "short": "BEAM 1M",   "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["beam_1m", "wall_edge"], "snap_rot": PI * 0.5},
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
	{"id": "stone_steps", "name": "Stone Steps", "short": "STEPS 1M", "cat": "structure", "subcategory": "Stairs", "cost": [0, 2, 0, 0, 0, 0], "snaps": ["stone_edge"], "snap_rot": TAU, "description": "1 m wide. Aim at a foundation edge to fit flagstone steps to the ground beneath a doorway."},
	{"id": "wide_stone_steps", "name": "Wide Stone Steps", "short": "STEPS 2M", "cat": "structure", "subcategory": "Stairs", "cost": [0, 4, 0, 0, 0, 0], "snaps": ["stone_edge"], "snap_rot": TAU, "description": "2 m wide. Aim at a foundation edge to fit a full-width stone entrance to the terrain."},
	{"id": "outpost_wall",       "name": "Outpost Wall",       "short": "OUT WALL",   "cat": "structure", "subcategory": "Walls",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_doorway",    "name": "Outpost Doorway",    "short": "OUT DOOR",   "cat": "structure", "subcategory": "Doors",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_window",     "name": "Outpost Window",     "short": "OUT WIN",    "cat": "structure", "subcategory": "Windows",  "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_half_wall",  "name": "Outpost Half Wall",  "short": "OUT HALF",   "cat": "structure", "subcategory": "Walls",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_gable",      "name": "Outpost Gable",      "short": "OUT GABLE",  "cat": "structure", "subcategory": "Walls",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_slope_l",    "name": "Outpost Slope L",    "short": "OUT SL L",   "cat": "structure", "subcategory": "Walls",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_slope_r",    "name": "Outpost Slope R",    "short": "OUT SL R",   "cat": "structure", "subcategory": "Walls",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_post",       "name": "Outpost Post",       "short": "OUT POST",   "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["corner"], "snap_rot": PI * 0.5},
	{"id": "outpost_post_half",  "name": "Outpost Half Post",  "short": "OUT HPOST",  "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["corner"], "snap_rot": PI * 0.5},
	{"id": "outpost_beam",       "name": "Outpost Beam 2m",    "short": "OUT BEAM 2", "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["beam_2m", "wall_edge"], "snap_rot": PI * 0.5},
	{"id": "outpost_beam_half",  "name": "Outpost Beam 1m",    "short": "OUT BEAM 1", "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["beam_1m", "wall_edge"], "snap_rot": PI * 0.5},
	{"id": "outpost_roof",       "name": "Outpost Roof",       "short": "OUT ROOF",   "cat": "structure", "subcategory": "Roofs",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "outpost_roof_ridge", "name": "Outpost Roof Ridge", "short": "OUT RIDGE",  "cat": "structure", "subcategory": "Roofs",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "outpost_roof_outer", "name": "Outpost Hip Roof",   "short": "OUT HIP",    "cat": "structure", "subcategory": "Roofs",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "outpost_roof_inner", "name": "Outpost Valley Roof","short": "OUT VAL",    "cat": "structure", "subcategory": "Roofs",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "outpost_eave",       "name": "Outpost Overhang",   "short": "OUT EAVE",   "cat": "structure", "subcategory": "Roofs",    "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "workbench",  "name": "Workbench",        "short": "BENCH", "cat": "station",   "subcategory": "Crafting", "cost": [2, 1, 0, 0, 0, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id":"forge", "name":"Frontier Field Forge", "short":"FORGE", "cat":"station", "subcategory":"Crafting", "cost":[6,20,0,0,0,0], "parts":{"resin":4,"spore_leather":2}, "snaps":["surface_center"], "snap_rot":PI/12.0, "description":"Smelt Capwood ore with timber. Gather amber resin at Cinder roots and spore leather in the Gardens."},
	{"id": "heater",     "name": "Heater",           "short": "HEAT",  "cat": "station",   "subcategory": "Heating", "cost": [0, 0, 0, 1, 1, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id": "beacon",     "name": "Distress Beacon",  "short": "BEACON","cat": "station",   "subcategory": "Signals", "cost": [0, 0, 0, 1, 1, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id": "waystone_pad", "name": "Base Waystone", "short": "WAYSTONE", "cat": "station", "subcategory": "Signals", "cost": [2, 4, 0, 0, 2, 0], "snaps": ["surface_center"], "snap_rot": PI / 4.0, "description": "Early base portal, three crystals. Step on it to open the map and choose where to go. Outer pads come back to the nearest base."},
	{"id": "waystone_field", "name": "Field Waystone", "short": "WAYSTONE", "cat": "station", "subcategory": "Signals", "cost": [1, 2, 0, 0, 1, 0], "snaps": ["surface_center"], "snap_rot": PI / 4.0, "description": "Early outer pad, one crystal. Step on it and you are back at your nearest base portal, with no menu. Leave them wherever you explore."},
	{"id": "transit_hub", "name": "Transit Hub", "short": "HUB", "cat": "station", "subcategory": "Signals", "cost": [0, 0, 0, 4, 2, 0], "snaps": ["surface_center"], "snap_rot": PI / 4.0, "description": "Metal base portal, three crystal cells. Step on it to open the map and choose where to go. Outer pads come back to the nearest base."},
	{"id": "transit_pad", "name": "Transit Disk", "short": "TRANSIT", "cat": "station", "subcategory": "Signals", "cost": [0, 0, 0, 2, 1, 0], "snaps": ["surface_center"], "snap_rot": PI / 4.0, "description": "Metal outer pad, one crystal cell. Step on it and you are back at your nearest base portal, with no menu. Leave them wherever you explore."},
	{"id": "core", "name": "Settlement Core", "short": "CORE", "cat": "station", "subcategory": "Settlement", "cost": [0, 0, 0, 2, 1, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id": "bed", "name": "Field Bed", "short": "BED", "cat": "station", "subcategory": "Settlement", "cost": [2, 0, 2, 0, 0, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id":"chest","name":"Timber Chest","short":"CHEST","cat":"storage","subcategory": "Chests", "cost":[6,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"16 slots for supplies and gear. Use bulk storage for timber and stone."},
	{"id":"large_chest","name":"Reinforced Large Chest","short":"LARGE CHEST","cat":"storage","subcategory": "Chests", "cost":[12,0,0,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"24 slots for supplies and gear. Use bulk storage for timber and stone."},
	{"id":"cupboard","name":"Food Cupboard","short":"CUPBOARD","cat":"storage","subcategory": "Food", "cost":[8,0,2,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"24 slots for meals, drinks and raw ingredients."},
	{"id":"log_rack","name":"Log Rack","short":"LOG RACK","cat":"storage","subcategory": "Bulk", "cost":[4,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Holds 1,200 timber. The stack grows as you fill it."},
	{"id":"stone_pile","name":"Stone Pile","short":"STONE PILE","cat":"storage","subcategory": "Bulk", "cost":[4,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"A timber frame for storing up to 1,200 stone."},
	{"id":"outpost_cabinet","name":"Outpost Food Cabinet","short":"FOOD CABINET","cat":"storage","subcategory":"Food","cost":[12,0,2,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"36 ventilated slots for meals, drinks and raw ingredients."},
	{"id":"outpost_rack","name":"Reinforced Log Rack","short":"HEAVY LOG RACK","cat":"storage","subcategory":"Bulk","cost":[8,0,0,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"An alloy-bound Outpost rack for up to 1,800 timber."},
	{"id":"outpost_bin","name":"Reinforced Stone Bin","short":"STONE BIN","cat":"storage","subcategory":"Bulk","cost":[8,0,0,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"A braced Outpost bin for up to 1,800 stone."},
	{"id":"table","name":"Timber Table","short":"TABLE","cat":"decor","subcategory": "Furniture", "cost":[2,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Crafted breadboard timber table. Lamps and gear can be placed on top."},
	{"id":"chair","name":"Timber Chair","short":"CHAIR","cat":"decor","subcategory": "Furniture", "cost":[1,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Slatted timber chair with a padded leather seat."},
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
var furniture = preload("res://cabin_furniture.gd").new()
var forge_model = preload("res://forge_model.gd").new()
var transit_model = preload("res://transit_pad.gd").new()
var masonry = preload("res://foundation.gd").new()
var stone_steps = preload("res://stone_steps.gd").new()
var loading_pieces = false
var forges = []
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

func _make_outpost_mat(base_hex, dark_hex, accent_hex, mat_mode = 0, rust = 0.25, bump = 0.34):
	var m = ShaderMaterial.new()
	m.shader = OUTPOST_SHADER
	m.set_shader_parameter("base_col", Color(base_hex))
	m.set_shader_parameter("dark_col", Color(dark_hex))
	m.set_shader_parameter("accent_col", Color(accent_hex))
	m.set_shader_parameter("mat_mode", mat_mode)
	m.set_shader_parameter("rust_amount", rust)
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
	pbr_mats["wall_sill"]   = _make_wood_mat("705048", "412e28", "947064", 2, 0.42)
	pbr_mats["threshold"]   = _make_wood_mat("846257", "533b31", "ae8871", 2, 0.38)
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
	# Type B Salvaged-Hull & Timber Outpost materials (plaster, aged walnut-oak, weathered pewter/slate/iron-oxide hull)
	pbr_mats["outpost_timber"]  = _make_wood_mat("674b3b", "3a2820", "8a6852", 2, 0.34)
	pbr_mats["outpost_plank_a"] = _make_wood_mat("785844", "453024", "9b765d", 2, 0.32)
	pbr_mats["outpost_plank_b"] = _make_wood_mat("84624c", "4e3629", "a88166", 2, 0.32)
	pbr_mats["outpost_trim"]    = _make_wood_mat("8f6b53", "553d2e", "b48d71", 2, 0.28)
	pbr_mats["outpost_plaster"] = _make_outpost_mat("b1a28e", "766959", "998062", 0, 0.0, 0.29)
	pbr_mats["hull_steel"]      = _make_outpost_mat("969396", "555153", "8b543a", 1, 0.22, 0.38)
	pbr_mats["hull_slate"]      = _make_outpost_mat("777880", "45434b", "754633", 1, 0.26, 0.36)
	pbr_mats["hull_pewter"]     = _make_outpost_mat("aaa394", "615a54", "915e41", 1, 0.19, 0.36)
	pbr_mats["hull_tin"]        = _make_outpost_mat("a5a5a1", "5e5d5c", "855339", 1, 0.16, 0.34)
	pbr_mats["hull_copper"]     = _make_outpost_mat("938175", "584b45", "65796c", 1, 0.31, 0.38)
	pbr_mats["hull_rust"]       = _make_outpost_mat("927d70", "60473e", "90513c", 1, 0.54, 0.42)
	pbr_mats["hull_iron"]       = _make_outpost_mat("44484e", "26292e", "52362a", 1, 0.04, 0.26)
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
	if mat_key == "outpost_plaster":
		o.set_instance_shader_parameter("patina", float(_finish_seed(parent.position)) + pos.x + 2.0)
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

func _pmesh(parent, tris, mat_key, flat = false):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if flat: st.set_smooth_group(-1)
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

# Every wall, including half walls, shares a 25 cm course and the same
# five-log palette. Only the lower half of the first log meets the sill.
const LOG_PITCH = WALL_H / 10.0
const LOG_TONES = [0, 1, 2, 0, 2]

# Project logical coordinates once. Grain then follows the whole run, even
# when the floating origin shifts or the next panel faces the other way.
func _log_axis_is_z(axis):
	# At 45 degrees, perpendicular walls still take opposite corner courses.
	if absf(absf(axis.x) - absf(axis.z)) < .0002:
		return axis.x * axis.z < 0.
	return absf(axis.z) > absf(axis.x)

func _wall_grain(panel, mesh, x):
	var axis = panel.basis.x
	var direction = signf(axis.z if _log_axis_is_z(axis) else axis.x)
	var offset = (panel.position.dot(axis) + x) * direction
	mesh.set_instance_shader_parameter("wall_grain", Vector2(offset, direction))

func _course(panel, parent, i, x, length, end = false):
	var y = (i + 0.5) * LOG_PITCH
	var radius = 0.134 + 0.003 * sin(float(i % 5) * 1.9)
	var turn = Vector3(0, 0, PI * 0.5)
	var tone = WALL_LOG_TONES[LOG_TONES[i % 5]]
	var log_mesh = _pcyl(parent, Vector3(x, y, 0), radius, radius, length, tone, 16, turn)
	_wall_grain(panel, log_mesh, x)
	log_mesh.name = "Log%d%s" % [i, "L" if x < 0 else "R" if x > 0 else ""]
	if end:
		_pcyl(parent, Vector3(signf(x) * 1.233, y, 0), radius * .90, radius * .90, .010, "wood_cut", 12, turn)

# A hewn beam with small variations in the bevel along the grain. The bottom
# beds just below the flagstones, leaving no daylight at their chipped edges.
func _hewn(parent, x, length, threshold = false):
	var half = length * .5
	var depth = .157 if threshold else .143
	var height = .028 if threshold else .126
	var runs = 6 if length > 1. else 3
	var tris = []
	var last = []
	for i in range(runs + 1):
		var pos_x = lerpf(-half, half, float(i) / runs)
		var cut = (.007 if threshold else .016) + .003 * sin(i * 3.7 + length)
		var top = height - .0025 * absf(sin(i * 1.7))
		var section = []
		for corner in [Vector2(-.009, -depth + cut), Vector2(-.009, depth - cut),
				Vector2(.003, depth), Vector2(top - cut, depth), Vector2(top, depth - cut),
				Vector2(top, -depth + cut), Vector2(top - cut, -depth), Vector2(.003, -depth)]:
			section.append(Vector3(pos_x, corner.x, corner.y))
		for j in 8:
			var k = (j + 1) % 8
			if i > 0:
				tris.append([last[j], section[k], section[j]])
				tris.append([last[j], last[k], section[k]])
			if i == 0 or i == runs:
				var center = Vector3(pos_x, top * .5, 0)
				tris.append([center, section[j], section[k]] if i == runs else [center, section[k], section[j]])
		last = section
	var beam = _pmesh(parent, tris, "threshold" if threshold else "wall_sill", true)
	beam.position.x = x
	_wall_grain(parent if threshold else parent.get_parent(), beam, x)
	return beam

func _log_panel(parent, id):
	var count = 5 if id == "half_wall" else 10
	var sill = world.group(parent, Vector3.ZERO)
	sill.name = "Sill"
	sill.visible = false
	if id == "doorway":
		for side in [-1, 1]:
			_hewn(sill, side * .75, .50)
	else:
		_hewn(sill, 0., GRID)
	for i in count:
		var opening = 0.0
		if id == "doorway" and i < 9: opening = .5
		if id == "window" and i >= 4 and i < 8: opening = .55
		if opening > 0.:
			for side in [-1, 1]:
				_course(parent, parent, i, side * (.5 + opening * .5), 1. - opening)
		else:
			_course(parent, parent, i, 0., GRID)
	# Recessed backing covers the ends of the floor boards and joists.
	if id == "doorway":
		for side in [-1, 1]:
			_pbox(parent, Vector3(.75 * side, 1.25, 0), Vector3(.5, 2.48, .09), "chink")
		_pbox(parent, Vector3(0, 2.32, 0), Vector3(1., .30, .09), "chink")
		_hewn(parent, 0., 1.06, true).name = "Threshold"
	elif id == "window":
		_pbox(parent, Vector3(0, .5, 0), Vector3(2., .98, .09), "chink")
		_pbox(parent, Vector3(0, 2.25, 0), Vector3(2., .48, .09), "chink")
		for side in [-1, 1]:
			_pbox(parent, Vector3(side * .775, 1.5, 0), Vector3(.45, 1.04, .09), "chink")
	else:
		var height = count * LOG_PITCH
		_pbox(parent, Vector3(0, height * .5, 0), Vector3(GRID, height - .02, .09), "chink")
	for side in [-1, 1]:
		var ends = world.group(parent, Vector3.ZERO)
		ends.name = "EndL" if side < 0 else "EndR"
		for i in count:
			var stub = world.group(ends, Vector3.ZERO)
			stub.visible = i % 2 == 0
			_course(parent, stub, i, side * 1.11, .24, true)

func _on_stone(p, yaw):
	var normal = Basis(Vector3.UP, yaw).z
	for side in [-1., 1.]:
		var base = masonry.lookup(p + normal * side)
		if base and absf(sin(2. * (base.rot_y - yaw))) < .004:
			return true
	return false

func _refresh_log_panel(rec):
	var axis = Basis(Vector3.UP, rec.rot_y).x
	var count = 5 if rec.id == "half_wall" else 10
	var on_stone = _on_stone(rec.pos, rec.rot_y)
	rec.node.get_node("Sill").visible = on_stone
	# Count from the foot of this stack so a second five-log panel
	# alternates its corner tails just like the upper half of a full wall.
	var phase = int(_log_axis_is_z(axis))
	var down = rec.pos
	var neighbors = [[], []]
	for other in pieces:
		if other.id not in STRAIGHT_WALLS or other == rec: continue
		if absf(cos(other.rot_y - rec.rot_y)) < .999: continue
		var delta = other.pos - rec.pos
		var flat = Vector3(delta.x, 0, delta.z)
		var side = 0 if flat.dot(axis) < 0 else 1
		if flat.distance_to(axis * (-GRID if side == 0 else GRID)) < JOINT_TOLERANCE:
			var h = WALL_H * .5 if other.id.ends_with("half_wall") else WALL_H
			neighbors[side].append(Vector2(delta.y, delta.y + h))
		elif flat.length() < JOINT_TOLERANCE and other.id in LOG_WALLS:
			if other.pos.y < down.y: down = other.pos
	phase += roundi((rec.pos.y - down.y) / (WALL_H * .5))
	for side in 2:
		var ends = rec.node.get_node("EndL" if side == 0 else "EndR")
		var exposed = false
		for i in count:
			var visible_tail = (i + phase) % 2 == 0
			if visible_tail:
				var y = (i + .5) * LOG_PITCH
				for span in neighbors[side]:
					if y > span.x and y < span.y:
						visible_tail = false
						break
			ends.get_child(i).visible = visible_tail
			exposed = exposed or visible_tail
		ends.visible = exposed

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
			_refresh_log_panel(rec)
		elif rec.id in ["roof", "outpost_roof"]:
			var rp = rec.node.get_node_or_null("RidgePole")
			if rp:
				var rpos = rec.pos + Basis(Vector3.UP, rec.rot_y) * Vector3(0.0, 1.32, -1.0)
				var hide_rp = false
				for other in pieces:
					if other == rec or other.id not in ["roof", "outpost_roof"]:
						continue
					var opos = other.pos + Basis(Vector3.UP, other.rot_y) * Vector3(0.0, 1.32, -1.0)
					if rpos.distance_to(opos) < 0.15:
						if other.pos.x < rec.pos.x - 0.01 or (absf(other.pos.x - rec.pos.x) <= 0.01 and other.pos.z < rec.pos.z - 0.01):
							hide_rp = true
							break
				rp.visible = not hide_rp
		elif rec.id in ["slope_wall_r", "outpost_slope_r"]:
			var rp = rec.node.get_node_or_null("RidgePole")
			if rp:
				var rpos = rec.pos + Basis(Vector3.UP, rec.rot_y) * Vector3(1.0, 1.32, 0.19)
				var hide_rp = false
				for other in pieces:
					if other.id not in ["slope_wall", "outpost_slope_l"]:
						continue
					var opos = other.pos + Basis(Vector3.UP, other.rot_y) * Vector3(-1.0, 1.32, 0.19)
					if rpos.distance_to(opos) < 0.15:
						hide_rp = true
						break
				rp.visible = not hide_rp

func setup(basin):
	world = basin
	world.terrain_graded.connect(masonry.graded)
	masonry.setup(world)
	world.terrain_graded.connect(_grade_steps)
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

var collar_bolts = {}

func _add_iron_collar(parent, y, h, w = 0.264):
	# Flanged riveted iron collar bracket wrapped around a Type B square timber post
	_pbox(parent, Vector3(0, y, 0), Vector3(w, h, w), "hull_iron")
	for fy in [-h * 0.48, h * 0.48]:
		_pbox(parent, Vector3(0, y + fy, 0), Vector3(w + 0.014, 0.022, w + 0.014), "hull_iron")
	# One reusable mesh per collar size instead of sixteen separate bolt instances.
	var key = Vector2(w, h)
	if not collar_bolts.has(key):
		var bolt = CylinderMesh.new()
		bolt.top_radius = 0.015
		bolt.bottom_radius = 0.016
		bolt.height = 0.012
		bolt.radial_segments = 6
		bolt.rings = 0
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for face in 4:
			var turn = Basis(Vector3.UP, face * PI * 0.5)
			for dy in [-h * 0.27, h * 0.27]:
				for dx in [-w * 0.31, w * 0.31]:
					var pos = turn * Vector3(dx, dy, w * 0.5 + 0.005)
					st.append_from(bolt, 0, Transform3D(turn * Basis(Vector3.RIGHT, PI * 0.5), pos))
		collar_bolts[key] = st.commit()
	var bolts = world.part(parent, collar_bolts[key], Vector3(0, y, 0), Vector3.ONE, "ffffff")
	bolts.material_override = _m("alloy_mid")

func _outpost_upright(parent):
	_pbox(parent, Vector3(0, WALL_H * 0.5, 0), Vector3(0.29, WALL_H, 0.29), "outpost_timber")
	_add_iron_collar(parent, 0.21, 0.38, 0.314)
	_add_iron_collar(parent, 1.61, 0.25, 0.314)

func _outpost_frame(parent, id, preview):
	# Each bay contributes one arm at either end. Leave room above the openings.
	var reach = 0.78 if id == "outpost_wall" else 0.51
	for side in [-1.0, 1.0]:
		var foot = Vector3(side * 0.91, 1.69, 0)
		var top = Vector3(side * (1.0 - reach), 2.38, 0)
		var delta = top - foot
		var brace = _pbox(parent, (foot + top) * 0.5, Vector3(0.19, delta.length(), 0.238),
			"outpost_timber", Vector3(0, 0, atan2(-delta.x, delta.y)))
		brace.name = "BraceL" if side < 0 else "BraceR"
		if preview:
			var post = world.group(parent, Vector3(side, 0, 0))
			post.name = "JointL" if side < 0 else "JointR"
			_outpost_upright(post)

# Posts belong to an existing piece, so saving a wall never creates another item.
# A separate player-built support takes precedence over the shared end post.
func _refresh_outpost_joints(changed):
	if changed.id == "outpost_post":
		_sync_outpost_joint(changed.pos)
	elif changed.id in OUTPOST_FRAMES:
		var axis = Basis(Vector3.UP, changed.rot_y).x
		_sync_outpost_joint(changed.pos - axis)
		_sync_outpost_joint(changed.pos + axis)

# Match to the same endpoint after a save has rounded position and rotation.
func _outpost_end(rec, point):
	if rec.id not in OUTPOST_FRAMES or rec.pos.distance_squared_to(point) > 1.05:
		return 0.0
	var axis = Basis(Vector3.UP, rec.rot_y).x
	var side = 1.0 if axis.dot(point - rec.pos) > 0.0 else -1.0
	return side if (rec.pos + axis * side).distance_to(point) < JOINT_TOLERANCE else 0.0

func _sync_outpost_joint(point, preview = false):
	var ends = []
	var supported = false
	for rec in pieces:
		if rec.id == "outpost_post" and rec.pos.distance_to(point) < JOINT_TOLERANCE:
			if preview: return true
			supported = true
		var side = _outpost_end(rec, point)
		if side != 0.0:
			if preview: return true
			ends.append([rec, side])
	for end in ends:
		var rec = end[0]
		var side = end[1]
		var key = "JointL" if side < 0 else "JointR"
		var post = rec.node.get_node_or_null(key)
		if supported:
			if post:
				post.free()
				rec.body.get_node(key).free()
			continue
		supported = true
		if post:
			continue
		post = world.group(rec.node, Vector3(side, 0, 0))
		post.name = key
		_outpost_upright(post)
		if not fitted_shapes.has("outpost_post"):
			fitted_shapes["outpost_post"] = SurfaceCollision.from_model(post)
		var col = SurfaceCollision.attach(rec.body, fitted_shapes["outpost_post"])
		col.name = key
		col.position = post.position
	return supported

# A roof's worn sheets and its fitted shape must pick the same layout after reload.
const HULL_ROOFS = ["outpost_roof", "outpost_roof_ridge", "outpost_roof_outer", "outpost_roof_inner", "outpost_eave"]
const HULL_PITCH = 0.625
const HULL_DECK = 0.105
const HULL_RIDGE_WIDTH = 0.22
const HULL_RIDGE_Y = 1.38
const HULL_METALS = ["hull_steel", "hull_pewter", "hull_slate", "hull_steel", "hull_tin", "hull_pewter", "hull_copper"]

func _finish_seed(p):
	# Use logical coordinates, independent of floating origin or build order.
	return hash(Vector3i(roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0))) % 64

# Cut the sheet in its own plane. The two corner slopes meet along x = z.
# A small overlap hides the cut underneath the flashing even on thick courses.
func _cut_sheet(g, center, size, material, cut):
	var half = size * 0.5
	var xz = Vector2(half.x, half.z)
	var corners = [-xz, Vector2(xz.x, -xz.y), xz, Vector2(-xz.x, xz.y)]
	var poly = []
	for i in 4:
		var a = corners[i]
		var b = corners[(i + 1) % 4]
		var da = cut.dot(a + Vector2(center.x, center.z)) + 0.022
		var db = cut.dot(b + Vector2(center.x, center.z)) + 0.022
		if da >= 0.0: poly.append(a)
		if (da >= 0.0) != (db >= 0.0):
			poly.append(a.lerp(b, da / (da - db)))
	if poly.size() < 3: return null
	var top = []
	var bottom = []
	for point in poly:
		top.append(Vector3(point.x, half.y, point.y))
		bottom.append(Vector3(point.x, -half.y, point.y))
	var tris = []
	# Godot uses clockwise front faces.
	for i in range(1, poly.size() - 1):
		tris.append([top[0], top[i], top[i+1]])
		tris.append([bottom[0], bottom[i+1], bottom[i]])
	for i in poly.size():
		var j = (i + 1) % poly.size()
		tris.append([top[i], bottom[i], bottom[j]])
		tris.append([top[i], bottom[j], top[j]])
	var plate = _pmesh(g, tris, material, true)
	plate.position = center
	if material != "outpost_timber":
		plate.set_instance_shader_parameter("cut_size", size)
	return plate

func _hull_sheet(g, center, size, material, cut, patina):
	var plate = _pbox(g, center, size, material) if cut == Vector2.ZERO else _cut_sheet(g, center, size, material, cut)
	if plate:
		plate.set_instance_shader_parameter("patina", patina)
	return plate

func _add_hull_plates(g, rows, z_start, z_end, variant, cut = Vector2.ZERO, x_min = -1.0, x_max = 1.0):
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(variant, rows))
	var length = z_end - z_start
	var previous = z_start
	var patch_row = rng.randi_range(0, rows - 1)
	var rust_index = rng.randi_range(0, 7)
	var index = 0
	for row in rows:
		var t = (row + 1.0 + rng.randf_range(-0.15, 0.15)) / rows
		var edge = z_end if row == rows - 1 else z_start + length * t
		var cz = (previous + edge) * 0.5
		var depth = absf(edge - previous)
		var count = rng.randi_range(2, 3) if rows == 2 else rng.randi_range(2, 4)
		var x = x_min
		var repair = rng.randi_range(0, count - 1)
		for col in count:
			var fraction = (col + 1.0 + rng.randf_range(-0.19, 0.19)) / count
			var right = x_max if col == count - 1 else lerpf(x_min, x_max, fraction)
			var width = right - x
			var cx = (x + right) * 0.5
			# Higher courses shed water onto the next row. Offset side laps too.
			var y = 0.014 + (rows - 1 - row) * 0.012 + col * 0.003
			var metal = HULL_METALS[rng.randi_range(0, HULL_METALS.size() - 1)]
			if index == rust_index: metal = "hull_rust"
			var center = Vector3(cx, y, cz)
			var size = Vector3(width + 0.034, 0.022, depth + 0.055)
			if row == rows - 1:
				# Small differences in the cut length break up the exposed drip edge.
				var extra = 0.029 * sin(variant * 5.3 + col * 1.8)
				size.z += extra
				center.z += signf(length) * extra * 0.5
			_hull_sheet(g, center, size, metal, cut, rng.randf_range(1.0, 97.0))
			if col == repair and (row == patch_row or rng.randf() < 0.25):
				var dx = width * rng.randf_range(-0.15, 0.15)
				var dz = depth * rng.randf_range(-0.22, 0.22)
				var patch = Vector3(minf(width * 0.61, 0.52), 0.016, minf(depth * 0.47, 0.39))
				if col > 0 and repair % 2 == 1:
					dx = -0.47 * width # Bridge a seam, resting on the upper lap.
				var finish = "hull_slate" if rng.randf() < 0.55 else "hull_tin"
				_hull_sheet(g, center + Vector3(dx, 0.019, dz), patch, finish, cut, rng.randf_range(1.0, 97.0))
			x = right
			index += 1
		previous = edge

func _hip_timber(parent, peak, toe):
	var along = (toe - peak).normalized()
	var across = Vector3.UP.cross(along).normalized()
	var up = along.cross(across)
	var half = HULL_RIDGE_WIDTH * 0.5
	# Two plumb cuts stop at the tile edges. The mirrored hip shares the cut
	# even at a four-way peak. Keep local X along the beam for the wood grain.
	var seat = world.group(parent, Vector3(peak.x, HULL_RIDGE_Y + half - half / up.y, peak.z))
	seat.basis = Basis(along, up, -across)
	var length = peak.distance_to(toe) + 0.10
	# One continuous face across the width, with a pointed upper end.
	var low = []
	var high = []
	for z in [-half, 0.0, half]:
		var inset = absf(z * across.x)
		low.append(Vector3((inset + half * up.x) / along.x, -half, z))
		high.append(Vector3((inset - half * up.x) / along.x, half, z))
	for z in [half, -half]:
		low.append(Vector3(length, -half, z))
		high.append(Vector3(length, half, z))
	# Normalize only the long axis so the timber shader follows the grain.
	for face in [low, high]:
		for i in face.size():
			face[i].x /= length
	var tris = []
	for i in range(1, high.size() - 1):
		tris.append([high[0], high[i+1], high[i]])
		tris.append([low[0], low[i], low[i+1]])
	for i in high.size():
		var j = (i + 1) % high.size()
		tris.append([high[i], high[j], low[i]])
		tris.append([low[i], high[j], low[j]])
	var beam = _pmesh(seat, tris, "outpost_timber", true)
	beam.scale.x = length
	beam.name = "HipTimber"

func _hull_corner(parent, inner, variant):
	var end = 1.0 if inner else 1.30
	var angle = atan(HULL_PITCH)
	var start = -1.0 / cos(angle)
	var finish = end / cos(angle)
	for side in [1.0, -1.0]:
		var g = world.group(parent, Vector3(0, HULL_DECK + HULL_PITCH, 0))
		g.basis = Basis(Vector3.UP, 0.0 if side > 0 else PI * 0.5) * Basis(Vector3.RIGHT, angle)
		var left = -1.0 if side > 0 else -end
		var right = end if side > 0 else 1.0
		var cut = Vector2(-side, cos(angle)) * (-1.0 if inner else 1.0)
		_cut_sheet(g, Vector3((left+right)*0.5, -0.02, (start+finish)*0.5),
			Vector3(right-left+0.008, 0.045, finish-start+0.008), "outpost_timber", cut)
		_add_hull_plates(g, 3, start, finish, variant + (64 if side < 0 else 0), cut, left, right)
	var peak = Vector3(-1.0, HULL_DECK + 1.25, -1.0)
	var toe = Vector3(end, HULL_DECK + HULL_PITCH * (1.0 - end), end)
	if inner:
		var lip = Vector3.UP * 0.043
		_prod(parent, peak + lip, toe + lip, 0.076, "hull_iron")
		_pbox(parent, Vector3(-1.0, 1.38, -0.055), Vector3(0.22, 0.22, 2.11), "outpost_timber")
		_pbox(parent, Vector3(0.055, 1.38, -1.0), Vector3(1.89, 0.22, 0.22), "outpost_timber")
	else:
		_hip_timber(parent, peak, toe)
		_pbox(parent, Vector3(0.15, toe.y - 0.08, 1.29), Vector3(2.34, 0.14, 0.09), "outpost_trim")
		_pbox(parent, Vector3(1.29, toe.y - 0.08, 0.15), Vector3(0.09, 0.14, 2.34), "outpost_trim")
	for corner in [Vector3(-1, peak.y if inner else toe.y, end), Vector3(end, peak.y if inner else toe.y, -1)]:
		var drop = Vector3.DOWN * 0.11
		_prod(parent, (toe if inner else peak) + drop, corner + drop, 0.065, "outpost_timber")

func build_visuals(parent, id, is_ghost = false):
	if id in stone_steps.WIDTH:
		stone_steps.create(masonry, parent, id, is_ghost)
		return
	if id == "foundation":
		masonry.create(world, parent, is_ghost)
		return
	if id == "forge":
		_init_pbr()
		forge_model.build(self, parent, is_ghost)
		return
	if id in TRANSIT_PADS:
		_init_pbr()
		transit_model.build(self, parent, id, is_ghost)
		return
	if id in ["chest", "large_chest", "table", "chair", "log_rack", "outpost_cabinet", "outpost_rack", "outpost_bin"]:
		_init_pbr()
		furniture.model(self, parent, id, Storage.SIZES.get(id, Vector3.ZERO))
		if is_ghost and id in Inventory.BULK:
			Storage.contents(world, parent, id, 16 if id == "log_rack" else 27)
		return
	if id in Storage.SIZES:
		Storage.model(world, parent, id, is_ghost)
		return
	_init_pbr()
	var variant = _finish_seed(parent.position) if id in HULL_ROOFS else 0
	if id in LOG_WALLS:
		_log_panel(parent, id)
	if id in OUTPOST_FRAMES:
		_outpost_frame(parent, id, is_ghost)
	match id:
		"core", "bed":
			Settlement.model(world, parent, id)
		"floor", "stairs":
			furniture.model(self, parent, id)
		"plank_wall", "plank_half_wall":
			var height = _plank_height(id)
			# Keep each backing board taller than wide for the grain direction.
			for side in [-1, 1]:
				_pbox(parent, Vector3(side * GRID * 0.25, height * 0.5, 0), Vector3(GRID * 0.5, height, 0.12), "wood_beam")
			var boards = world.group(parent, Vector3.ZERO)
			boards.name = "Boards"
			_gable_boards(boards, height)
		"doorway":
			for side in [-1, 1]:
				_pbox(parent, Vector3(side * 0.52, 1.09, 0), Vector3(0.09, 2.18, 0.30), "wood_trim")
			_pbox(parent, Vector3(0, 2.18, 0), Vector3(1.16, 0.10, 0.28), "wood_trim")
			for fz in [-0.17, 0.17]:
				_pbox(parent, Vector3(0.66, 1.92, fz), Vector3(0.09, 0.16, 0.07), "bronze")
				_pbox(parent, Vector3(0.66, 1.92, fz * 1.14), Vector3(0.055, 0.10, 0.05), "glow_warm")
		"window":
			for side in [-1, 1]:
				_pbox(parent, Vector3(side * 0.55, 1.52, 0), Vector3(0.08, 0.98, 0.29), "wood_trim")
			_pbox(parent, Vector3(0, 1.04, 0), Vector3(1.24, 0.09, 0.30), "wood_trim")
			_pbox(parent, Vector3(0, 2.00, 0), Vector3(1.24, 0.09, 0.27), "wood_trim")
			_pbox(parent, Vector3(0, 1.52, 0), Vector3(0.045, 0.90, 0.12), "wood_dark")
			_pbox(parent, Vector3(0, 1.52, 0), Vector3(1.06, 0.045, 0.12), "wood_dark")
			if not is_ghost:
				_pbox(parent, Vector3(0, 1.52, 0), Vector3(1.04, 0.90, 0.025), "glass_warm")
		"pillar", "pillar_half":
			# Clean peeled log post top-to-bottom matching wall logs (2.5m full or 1.25m half)
			var h = WALL_H if id == "pillar" else WALL_H * 0.5
			_pcyl(parent, Vector3(0, h * 0.5, 0), 0.128, 0.130, h, "wall_log_a", 12)
			_pcyl(parent, Vector3(0, h + 0.002, 0), 0.114, 0.114, 0.006, "wood_cut", 10)
			_pcyl(parent, Vector3(0, 0.002, 0), 0.116, 0.116, 0.006, "wood_cut", 10)
		"beam", "beam_half":
			# Horizontal peeled log beam matching wall logs (2.0m full or 1.0m half)
			var len_x = GRID if id == "beam" else GRID * 0.5
			_pcyl(parent, Vector3(0, 0.128, 0), 0.128, 0.128, len_x, "wall_log_b", 12, Vector3(0, 0, PI * 0.5))
			for sx in [-len_x * 0.5 - 0.002, len_x * 0.5 + 0.002]:
				_pcyl(parent, Vector3(sx, 0.128, 0), 0.114, 0.114, 0.006, "wood_cut", 10, Vector3(0, 0, PI * 0.5))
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
		"outpost_wall":
			# Concept B: bold proud walnut frame, shadow-seamed plank wainscot, deep recessed weathered plaster & sweeping Y-braces
			_pbox(parent, Vector3(0, 0.07, 0), Vector3(2.00, 0.14, 0.23), "outpost_timber")
			_pbox(parent, Vector3(0, 2.40, 0), Vector3(2.00, 0.20, 0.25), "outpost_timber")
			_pbox(parent, Vector3(0, 0.55, 0), Vector3(2.00, 0.80, 0.15), "outpost_timber")
			for i in 4:
				var thick = 0.204 if i % 2 == 0 else 0.214
				_pbox(parent, Vector3(0, 0.24 + i * 0.20, 0), Vector3(2.00, 0.178, thick), "outpost_plank_a" if i % 2 == 0 else "outpost_plank_b")
			_pbox(parent, Vector3(0, 0.99, 0), Vector3(2.00, 0.08, 0.25), "outpost_timber")
			_pbox(parent, Vector3(0, 1.66, 0), Vector3(1.94, 1.28, 0.13), "outpost_plaster")
		"outpost_doorway":
			# Concept B: heavy timber doorway with shadow-seamed wainscot/plaster sides, walnut lintel corbels, iron straps & glowing porch lantern
			_pbox(parent, Vector3(0, 0.02, 0), Vector3(1.10, 0.04, 0.29), "stone_light")
			_pbox(parent, Vector3(0, 2.40, 0), Vector3(2.00, 0.20, 0.25), "outpost_timber")
			for side in [-1.0, 1.0]:
				_pbox(parent, Vector3(side * 0.76, 0.07, 0), Vector3(0.48, 0.14, 0.23), "outpost_timber")
				_pbox(parent, Vector3(side * 0.76, 0.55, 0), Vector3(0.48, 0.80, 0.15), "outpost_timber")
				for i in 4:
					var thick = 0.204 if i % 2 == 0 else 0.214
					_pbox(parent, Vector3(side * 0.76, 0.24 + i * 0.20, 0), Vector3(0.48, 0.178, thick), "outpost_plank_a" if i % 2 == 0 else "outpost_plank_b")
				_pbox(parent, Vector3(side * 0.76, 0.99, 0), Vector3(0.48, 0.08, 0.25), "outpost_timber")
				_pbox(parent, Vector3(side * 0.76, 1.66, 0), Vector3(0.46, 1.28, 0.13), "outpost_plaster")
				_pbox(parent, Vector3(side * 0.52, 1.10, 0), Vector3(0.12, 2.16, 0.27), "outpost_timber")
				_pbox(parent, Vector3(side * 0.58, 2.06, 0), Vector3(0.14, 0.10, 0.28), "outpost_timber")
				_pbox(parent, Vector3(side * 0.52, 2.18, 0), Vector3(0.15, 0.16, 0.30), "hull_iron")
			_pbox(parent, Vector3(0, 2.18, 0), Vector3(1.32, 0.16, 0.31), "outpost_trim")
			_pbox(parent, Vector3(0, 2.29, 0), Vector3(1.04, 0.14, 0.18), "outpost_plank_a")
			# Wrought-iron scroll bracket + warm glowing bronze hanging porch lantern
			for fz in [-1.0, 1.0]:
				_pbox(parent, Vector3(0.70, 1.98, fz * 0.15), Vector3(0.036, 0.036, 0.18), "hull_iron")
				_pbox(parent, Vector3(0.70, 1.92, fz * 0.11), Vector3(0.032, 0.14, 0.032), "hull_iron", Vector3(fz * 0.65, 0, 0))
				_pbox(parent, Vector3(0.70, 1.91, fz * 0.23), Vector3(0.024, 0.11, 0.024), "hull_iron")
				_pcyl(parent, Vector3(0.70, 1.84, fz * 0.23), 0.028, 0.075, 0.045, "hull_iron", 6)
				_pcyl(parent, Vector3(0.70, 1.76, fz * 0.23), 0.052, 0.048, 0.12, "glow_warm", 6)
				_pcyl(parent, Vector3(0.70, 1.69, fz * 0.23), 0.068, 0.045, 0.035, "bronze", 6)
			if not is_ghost:
				world.lamp(parent, Vector3(0.70, 1.76, 0.32), "ffb85c", 1.8, 5.8)
		"outpost_window":
			# Concept B: shadow-seamed wainscot, deep weathered plaster & walnut framed 2x2 glowing window with sill corbels
			_pbox(parent, Vector3(0, 0.07, 0), Vector3(2.00, 0.14, 0.23), "outpost_timber")
			_pbox(parent, Vector3(0, 2.40, 0), Vector3(2.00, 0.20, 0.25), "outpost_timber")
			_pbox(parent, Vector3(0, 0.55, 0), Vector3(2.00, 0.80, 0.15), "outpost_timber")
			for i in 4:
				var thick = 0.204 if i % 2 == 0 else 0.214
				_pbox(parent, Vector3(0, 0.24 + i * 0.20, 0), Vector3(2.00, 0.178, thick), "outpost_plank_a" if i % 2 == 0 else "outpost_plank_b")
			_pbox(parent, Vector3(0, 2.18, 0), Vector3(1.94, 0.28, 0.13), "outpost_plaster")
			for side in [-1.0, 1.0]:
				_pbox(parent, Vector3(side * 0.77, 1.50, 0), Vector3(0.46, 1.08, 0.13), "outpost_plaster")
				_pbox(parent, Vector3(side * 0.55, 1.50, 0), Vector3(0.11, 1.02, 0.28), "outpost_trim")
				_pbox(parent, Vector3(side * 0.48, 0.90, 0), Vector3(0.11, 0.10, 0.28), "outpost_timber")
			_pbox(parent, Vector3(0, 0.98, 0), Vector3(1.30, 0.10, 0.32), "outpost_trim")
			_pbox(parent, Vector3(0, 2.02, 0), Vector3(1.32, 0.13, 0.30), "outpost_trim")
			_pbox(parent, Vector3(0, 1.50, 0), Vector3(0.055, 0.94, 0.14), "outpost_timber")
			_pbox(parent, Vector3(0, 1.50, 0), Vector3(1.04, 0.055, 0.14), "outpost_timber")
			if not is_ghost:
				_pbox(parent, Vector3(0, 1.50, 0), Vector3(1.02, 0.92, 0.025), "glass_warm")
		"outpost_half_wall":
			# Concept B: 1.25m timber-framed wainscot & recessed plaster knee wall with heavy walnut cap rail
			_pbox(parent, Vector3(0, 0.07, 0), Vector3(2.00, 0.14, 0.23), "outpost_timber")
			_pbox(parent, Vector3(0, 0.45, 0), Vector3(2.00, 0.60, 0.15), "outpost_timber")
			for i in 3:
				var thick = 0.204 if i % 2 == 0 else 0.214
				_pbox(parent, Vector3(0, 0.24 + i * 0.20, 0), Vector3(2.00, 0.178, thick), "outpost_plank_a" if i % 2 == 0 else "outpost_plank_b")
			_pbox(parent, Vector3(0, 0.77, 0), Vector3(2.00, 0.07, 0.24), "outpost_timber")
			_pbox(parent, Vector3(0, 0.97, 0), Vector3(1.94, 0.36, 0.13), "outpost_plaster")
			_pbox(parent, Vector3(0, 1.19, 0), Vector3(2.00, 0.12, 0.25), "outpost_timber")
			for sx in [-0.94, 0.0, 0.94]:
				_pbox(parent, Vector3(sx, 0.62, 0), Vector3(0.13, 1.14, 0.23), "outpost_timber")
			_pbox(parent, Vector3(0, 1.15, 0), Vector3(0.18, 0.11, 0.26), "hull_iron")
		"outpost_post":
			_outpost_upright(parent)
		"outpost_post_half":
			_pbox(parent, Vector3(0, WALL_H * 0.25, 0), Vector3(0.25, WALL_H * 0.5, 0.25), "outpost_timber")
			_add_iron_collar(parent, 0.20, 0.36, 0.272)
		"outpost_beam", "outpost_beam_half":
			# Concept B: square hewn walnut horizontal beam with flanged dome-riveted iron end straps
			var len_x = GRID if id == "outpost_beam" else GRID * 0.5
			_pbox(parent, Vector3(0, 0.128, 0), Vector3(len_x, 0.256, 0.23), "outpost_timber")
			for sx in [-len_x * 0.5 + 0.13, len_x * 0.5 - 0.13]:
				_pbox(parent, Vector3(sx, 0.128, 0), Vector3(0.15, 0.272, 0.246), "hull_iron")
				for sz in [-0.128, 0.128]:
					_pcyl(parent, Vector3(sx, 0.19, sz), 0.013, 0.014, 0.012, "alloy_mid", 6, Vector3(PI * 0.5, 0, 0))
					_pcyl(parent, Vector3(sx, 0.065, sz), 0.013, 0.014, 0.012, "alloy_mid", 6, Vector3(PI * 0.5, 0, 0))
		"outpost_roof":
			# Concept B: asymmetric thin-gauge riveted salvaged-hull plates, square rafters, heavy square knee-braces & proud square ridge beam
			var slope_ang = atan(HULL_PITCH)
			var slope_len = 2.0 / cos(slope_ang)
			var eave_ext = 0.354
			var ext_len = slope_len + eave_ext
			var z_off = eave_ext * 0.5
			var g = world.group(parent, Vector3(0, HULL_DECK + HULL_PITCH, 0))
			g.rotation.x = slope_ang
			_pbox(g, Vector3(0, -0.02, z_off), Vector3(2.004, 0.045, ext_len), "outpost_timber")
			for rx in [-0.82, -0.27, 0.27, 0.82]:
				_pbox(g, Vector3(rx, -0.10, z_off + 0.04), Vector3(0.11, 0.14, ext_len + 0.10), "outpost_timber")
			_pbox(g, Vector3(0, -0.085, z_off + ext_len * 0.5 + 0.02), Vector3(2.00, 0.13, 0.06), "outpost_trim")
			_add_hull_plates(g, 3, -slope_len * 0.5, slope_len * 0.5 + eave_ext, variant)
			# Heavy square angled timber eave corbel braces tucked cleanly beneath overhanging rafters
			for sx in [-0.82, 0.82]:
				_pbox(parent, Vector3(sx, -0.32, 1.08), Vector3(0.11, 0.11, 0.38), "outpost_timber", Vector3(-0.78, 0, 0))
			var rp = Node3D.new()
			rp.name = "RidgePole"
			parent.add_child(rp)
			_pbox(rp, Vector3(0.0, HULL_RIDGE_Y, -1.0), Vector3(2.00, HULL_RIDGE_WIDTH, HULL_RIDGE_WIDTH), "outpost_timber")
			for fz in [-0.12, 0.12]:
				_pbox(rp, Vector3(0.0, 1.30, -1.0 + fz), Vector3(2.00, 0.04, 0.08), "hull_iron")
		"outpost_roof_ridge":
			# Concept B: 2m x 2m peaked A-frame patched-metal roof with asymmetric riveted sheets & proud square ridge beam
			var slope_ang = atan(HULL_PITCH)
			var half_len = 1.0 / cos(slope_ang)
			var eave_ext = 0.33
			var ext_half = half_len + eave_ext
			for side in [-1.0, 1.0]:
				var z_off = side * eave_ext * 0.5
				var g = world.group(parent, Vector3(0, HULL_DECK + HULL_PITCH * 0.5, side * 0.5))
				g.rotation.x = side * slope_ang
				_pbox(g, Vector3(0, -0.02, z_off), Vector3(2.004, 0.045, ext_half + 0.04), "outpost_timber")
				for rx in [-0.82, -0.27, 0.27, 0.82]:
					_pbox(g, Vector3(rx, -0.10, z_off + side * 0.03), Vector3(0.10, 0.13, ext_half + 0.08), "outpost_timber")
				_pbox(g, Vector3(0, -0.08, side * (half_len * 0.5 + eave_ext + 0.01)), Vector3(2.00, 0.12, 0.06), "outpost_trim")
				var zs = -side * half_len * 0.5
				var ze = side * (half_len * 0.5 + eave_ext)
				_add_hull_plates(g, 2, zs, ze, variant + (64 if side < 0 else 0))
			_pbox(parent, Vector3(0.0, 0.75, 0.0), Vector3(2.00, 0.22, 0.22), "outpost_timber")
			for fz in [-0.12, 0.12]:
				_pbox(parent, Vector3(0.0, 0.67, fz), Vector3(2.00, 0.04, 0.08), "hull_iron")
		"outpost_roof_outer", "outpost_roof_inner":
			_hull_corner(parent, id == "outpost_roof_inner", variant)
		"outpost_eave":
			# Concept B: 2m x 1.05m salvaged-hull porch overhang with walnut rafters & heavy square diagonal knee-braces
			var ang = atan2(0.50, 1.05)
			var slen = sqrt(1.05 * 1.05 + 0.50 * 0.50)
			var g = world.group(parent, Vector3(0, 0.17, 0.525))
			g.rotation.x = ang
			_pbox(g, Vector3(0, -0.02, 0), Vector3(1.98, 0.045, slen), "outpost_timber")
			for rx in [-0.82, 0.0, 0.82]:
				_pbox(g, Vector3(rx, -0.095, 0.02), Vector3(0.10, 0.12, slen + 0.08), "outpost_timber")
			_pbox(g, Vector3(0, -0.08, slen * 0.5 + 0.02), Vector3(2.00, 0.12, 0.06), "outpost_trim")
			_add_hull_plates(g, 2, -slen * 0.5, slen * 0.5, variant)
			_pbox(parent, Vector3(0, 0.36, 0.06), Vector3(2.00, 0.15, 0.16), "outpost_timber")
			for sx in [-0.82, 0.82]:
				_pbox(parent, Vector3(sx, -0.27, 0.41), Vector3(0.12, 0.12, 0.88), "outpost_timber", Vector3(-0.72, 0, 0))
				_pbox(parent, Vector3(sx, -0.54, 0.09), Vector3(0.16, 0.18, 0.10), "hull_iron")
		"outpost_gable":
			# Concept B: recessed vertical dark-board gable, proud A-truss framing, multi-plate hull rake & bold protruding square ridge beam
			var tris = []
			_add_prism(tris, Vector3(-1.0, 0.0, -0.05), Vector3(1.0, 0.0, -0.05), Vector3(0.0, 0.625, -0.05), Vector3(0, 0, 0.10))
			_pmesh(parent, tris, "outpost_timber")
			for b in 7:
				var bx = -0.78 + b * 0.26
				var bh = maxf(0.06, (1.0 - minf(0.96, absf(bx) + 0.115)) * 0.625 - 0.02)
				_pbox(parent, Vector3(bx, bh * 0.5, 0), Vector3(0.22, bh, 0.14), "outpost_plank_a" if b % 2 == 0 else "outpost_plank_b")
			# Proud king-post & diagonal A-truss struts
			_pbox(parent, Vector3(0, 0.30, 0), Vector3(0.14, 0.58, 0.22), "outpost_timber")
			_pbox(parent, Vector3(0, 0.07, 0), Vector3(2.00, 0.14, 0.23), "outpost_timber")
			for side in [-1.0, 1.0]:
				_pbox(parent, Vector3(side * 0.26, 0.23, 0), Vector3(0.10, 0.42, 0.20), "outpost_timber", Vector3(0, 0, side * 0.68))
			var ra = atan2(0.625, 1.0)
			var rlen = sqrt(1.28 * 1.28 + 0.80 * 0.80)
			for side in [-1.0, 1.0]:
				var rg = world.group(parent, Vector3(side * 0.64, 0.315, 0.16))
				rg.rotation.z = -side * ra
				_pbox(rg, Vector3(-rlen * 0.24, 0.025, 0), Vector3(rlen * 0.54, 0.016, 0.38), "hull_steel" if side < 0 else "hull_slate")
				_pbox(rg, Vector3(rlen * 0.24, 0.019, 0), Vector3(rlen * 0.54, 0.016, 0.38), "hull_copper" if side < 0 else "hull_steel")
				_pbox(rg, Vector3(0, -0.02, 0), Vector3(rlen, 0.045, 0.34), "outpost_timber")
				_pbox(rg, Vector3(0, -0.065, 0.18), Vector3(rlen + 0.04, 0.14, 0.07), "outpost_trim")
			_pbox(parent, Vector3(0.0, 0.75, 0.22), Vector3(0.22, 0.22, 0.44), "outpost_timber")
			for fx in [-0.12, 0.12]:
				_pbox(parent, Vector3(fx, 0.67, 0.18), Vector3(0.08, 0.04, 0.36), "hull_iron")
		"outpost_slope_l":
			# Concept B: left-hand recessed vertical-board gable triangle, proud truss brace, multi-plate hull rake & bold protruding square ridge beam
			var tris = []
			_add_prism(tris, Vector3(-1.0, 0.0, -0.05), Vector3(1.0, 0.0, -0.05), Vector3(-1.0, 1.25, -0.05), Vector3(0, 0, 0.10))
			_pmesh(parent, tris, "outpost_timber")
			for b in 7:
				var bx = -0.84 + b * 0.26
				var x_hi = minf(0.96, bx + 0.115)
				var bh = maxf(0.06, (1.0 - (x_hi + 1.0) * 0.5) * 1.25 - 0.03)
				_pbox(parent, Vector3(bx, bh * 0.5, 0), Vector3(0.22, bh, 0.14), "outpost_plank_a" if b % 2 == 0 else "outpost_plank_b")
			_pbox(parent, Vector3(0, 0.07, 0), Vector3(2.00, 0.14, 0.23), "outpost_timber")
			_pbox(parent, Vector3(-0.92, 0.58, 0), Vector3(0.15, 1.12, 0.22), "outpost_timber")
			_pbox(parent, Vector3(-0.46, 0.40, 0), Vector3(0.11, 0.84, 0.20), "outpost_timber", Vector3(0, 0, 0.62))
			var sa = atan2(1.25, 2.0)
			var slen = sqrt(2.30 * 2.30 + 1.4375 * 1.4375)
			var sg = world.group(parent, Vector3(0.15, 0.63625, 0.16))
			sg.rotation.z = -sa
			_pbox(sg, Vector3(-slen * 0.33, 0.030, 0), Vector3(slen * 0.36, 0.016, 0.38), "hull_steel")
			_pbox(sg, Vector3(0.0, 0.024, 0), Vector3(slen * 0.36, 0.016, 0.38), "hull_pewter")
			_pbox(sg, Vector3(slen * 0.33, 0.018, 0), Vector3(slen * 0.36, 0.016, 0.38), "hull_slate")
			_pbox(sg, Vector3(0, -0.02, 0), Vector3(slen, 0.045, 0.34), "outpost_timber")
			_pbox(sg, Vector3(0, -0.065, 0.18), Vector3(slen + 0.04, 0.14, 0.07), "outpost_trim")
			var rp = Node3D.new()
			rp.name = "RidgePole"
			parent.add_child(rp)
			_pbox(rp, Vector3(-1.0, 1.38, 0.22), Vector3(0.22, 0.22, 0.44), "outpost_timber")
			for fx in [-0.12, 0.12]:
				_pbox(rp, Vector3(-1.0 + fx, 1.30, 0.18), Vector3(0.08, 0.04, 0.36), "hull_iron")
		"outpost_slope_r":
			# Concept B: right-hand recessed vertical-board gable triangle, proud truss brace, multi-plate hull rake & bold protruding square ridge beam
			var tris = []
			_add_prism(tris, Vector3(1.0, 0.0, -0.05), Vector3(-1.0, 0.0, -0.05), Vector3(1.0, 1.25, -0.05), Vector3(0, 0, 0.10))
			_pmesh(parent, tris, "outpost_timber")
			for b in 7:
				var bx = 0.84 - b * 0.26
				var x_lo = maxf(-0.96, bx - 0.115)
				var bh = maxf(0.06, (1.0 - (1.0 - x_lo) * 0.5) * 1.25 - 0.03)
				_pbox(parent, Vector3(bx, bh * 0.5, 0), Vector3(0.22, bh, 0.14), "outpost_plank_a" if b % 2 == 0 else "outpost_plank_b")
			_pbox(parent, Vector3(0, 0.07, 0), Vector3(2.00, 0.14, 0.23), "outpost_timber")
			_pbox(parent, Vector3(0.92, 0.58, 0), Vector3(0.15, 1.12, 0.22), "outpost_timber")
			_pbox(parent, Vector3(0.46, 0.40, 0), Vector3(0.11, 0.84, 0.20), "outpost_timber", Vector3(0, 0, -0.62))
			var sa = atan2(1.25, 2.0)
			var slen = sqrt(2.30 * 2.30 + 1.4375 * 1.4375)
			var sg = world.group(parent, Vector3(-0.15, 0.63625, 0.16))
			sg.rotation.z = sa
			_pbox(sg, Vector3(slen * 0.33, 0.030, 0), Vector3(slen * 0.36, 0.016, 0.38), "hull_slate")
			_pbox(sg, Vector3(0.0, 0.024, 0), Vector3(slen * 0.36, 0.016, 0.38), "hull_pewter")
			_pbox(sg, Vector3(-slen * 0.33, 0.018, 0), Vector3(slen * 0.36, 0.016, 0.38), "hull_steel")
			_pbox(sg, Vector3(0, -0.02, 0), Vector3(slen, 0.045, 0.34), "outpost_timber")
			_pbox(sg, Vector3(0, -0.065, 0.18), Vector3(slen + 0.04, 0.14, 0.07), "outpost_trim")
			var rp = Node3D.new()
			rp.name = "RidgePole"
			parent.add_child(rp)
			_pbox(rp, Vector3(1.0, 1.38, 0.22), Vector3(0.22, 0.22, 0.44), "outpost_timber")
			for fx in [-0.12, 0.12]:
				_pbox(rp, Vector3(1.0 + fx, 1.30, 0.18), Vector3(0.08, 0.04, 0.36), "hull_iron")

const SurfaceCollision = preload("res://surface_collision.gd")
var fitted_shapes = {}

func build_colliders(body, id):
	if id in stone_steps.WIDTH:
		# Each flight gets its own terrain-fitted solid when placed.
		body.add_child(CollisionShape3D.new())
		return
	if id in OUTPOST_FRAMES:
		for key in ["BraceL", "BraceR"]:
			var brace = body.get_parent().get_node(key)
			_add_box_col(body, brace.position, brace.scale, brace.rotation)
	# Smooth surfaces for walking, solid rectangular construction and glazed walls.
	# Everything else defaults to its assembled local shape, shared across placements.
	match id:
		"forge":
			if not fitted_shapes.has(id):
				fitted_shapes[id] = SurfaceCollision.from_faces(forge_model.meshes.Hearth.get_faces())
			SurfaceCollision.attach(body, fitted_shapes[id])
		"waystone_pad", "waystone_field", "transit_hub", "transit_pad":
			for shape in transit_model.solids(id):
				SurfaceCollision.attach(body, shape)
		"foundation":
			_add_box_col(body, Vector3(0, -0.12, 0), Vector3(2.0, 0.24, 2.0))
		"floor":
			# Flush walking surface, with the spaces below open between joists.
			for part in furniture.floor_parts():
				_add_box_col(body, part[0], part[1])
		"wall", "plank_wall", "outpost_wall":
			_add_box_col(body, Vector3(0, WALL_H * 0.5, 0), Vector3(2.0, WALL_H, 0.18))
		"doorway", "outpost_doorway":
			_add_box_col(body, Vector3(-0.75, WALL_H * 0.5, 0), Vector3(0.50, WALL_H, 0.18))
			_add_box_col(body, Vector3(0.75, WALL_H * 0.5, 0), Vector3(0.50, WALL_H, 0.18))
			_add_box_col(body, Vector3(0, 2.31, 0), Vector3(2.0, 0.38, 0.18))
		"window", "outpost_window":
			_add_box_col(body, Vector3(0, WALL_H * 0.5, 0), Vector3(2.0, WALL_H, 0.18))
		"half_wall", "plank_half_wall", "outpost_half_wall":
			_add_box_col(body, Vector3(0, 0.625, 0), Vector3(2.0, 1.25, 0.18))
		"stairs":
			# Smooth walkable ramp collider
			var ang = atan2(WALL_H, 2.0)
			var rlen = sqrt(WALL_H * WALL_H + 4.0)
			_add_box_col(body, Vector3(0, WALL_H * 0.5 - 0.08, 0), Vector3(1.96, 0.16, rlen), Vector3(ang, 0, 0))
		"rug":
			_add_box_col(body, Vector3(0, 0.008, 0), Vector3(2.04, 0.016, 1.44))
		_:
			# Old saves can contain unavailable pieces. Keep their records on reload.
			if piece_def(id).id != id: return
			var key = id
			if id in HULL_ROOFS:
				key = id + "_" + str(_finish_seed(body.get_parent().position))
			if not fitted_shapes.has(key):
				fitted_shapes[key] = SurfaceCollision.from_model(body.get_parent())
			SurfaceCollision.attach(body, fitted_shapes[key])

func local_sockets(id):
	var s = []
	match id:
		"foundation", "floor":
			if id == "foundation":
				for i in 4:
					s.append({"pos": masonry.EDGES[i] * masonry.OUTER, "rot": i * PI * 0.5, "kind": "stone_edge"})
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
			for mid in [Vector3(0, 0, -1.0), Vector3(0, 0, 1.0), Vector3(-1.0, 0, 0), Vector3(1.0, 0, 0)]:
				s.append({"pos": mid, "rot": 0.0, "kind": "corner"})
			for hs in [-0.5, 0.5]:
				s.append({"pos": Vector3(hs, 0, -1.0), "rot": 0.0, "kind": "beam_1m"})
				s.append({"pos": Vector3(hs, 0, 1.0), "rot": PI, "kind": "beam_1m"})
				s.append({"pos": Vector3(-1.0, 0, hs), "rot": PI * 0.5, "kind": "beam_1m"})
				s.append({"pos": Vector3(1.0, 0, hs), "rot": -PI * 0.5, "kind": "beam_1m"})
		"wall", "doorway", "window", "plank_wall", "outpost_wall", "outpost_doorway", "outpost_window":
			s.append({"pos": Vector3(0, WALL_H, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-0.5, WALL_H, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(0.5, WALL_H, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(0, WALL_H, -1.0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(0, WALL_H, 1.0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": 0.0, "kind": "corner"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": 0.0, "kind": "corner"})
		"pillar", "pillar_half", "outpost_post", "outpost_post_half":
			var h = WALL_H if id in ["pillar", "outpost_post"] else WALL_H * 0.5
			s.append({"pos": Vector3(0, h, 0), "rot": 0.0, "kind": "corner"})
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					s.append({"pos": Vector3(sx, h, sz), "rot": 0.0, "kind": "deck_center"})
			var beam_ys = [0.0, WALL_H * 0.5 - 0.256, WALL_H - 0.256] if id in ["pillar", "outpost_post"] else [0.0, h - 0.256]
			for by in beam_ys:
				for d2 in [[Vector3(1.0, by, 0), 0.0], [Vector3(-1.0, by, 0), 0.0], [Vector3(0, by, 1.0), PI * 0.5], [Vector3(0, by, -1.0), PI * 0.5]]:
					s.append({"pos": d2[0], "rot": d2[1], "kind": "beam_2m"})
				for d1 in [[Vector3(0.5, by, 0), 0.0], [Vector3(-0.5, by, 0), 0.0], [Vector3(0, by, 0.5), PI * 0.5], [Vector3(0, by, -0.5), PI * 0.5]]:
					s.append({"pos": d1[0], "rot": d1[1], "kind": "beam_1m"})
		"beam", "outpost_beam":
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "beam_2m"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "beam_2m"})
			s.append({"pos": Vector3(-1.5, 0, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(1.5, 0, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(0, 0.256, 0), "rot": 0.0, "kind": "wall_edge"})
			for sx in [-1.0, 0.0, 1.0]:
				s.append({"pos": Vector3(sx, 0.256, 0), "rot": 0.0, "kind": "corner"})
			s.append({"pos": Vector3(0, 0.256, -1.0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(0, 0.256, 1.0), "rot": 0.0, "kind": "deck_center"})
		"beam_half", "outpost_beam_half":
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(-1.5, 0, 0), "rot": 0.0, "kind": "beam_2m"})
			s.append({"pos": Vector3(1.5, 0, 0), "rot": 0.0, "kind": "beam_2m"})
			s.append({"pos": Vector3(0, 0.256, 0), "rot": 0.0, "kind": "beam_1m"})
			for sx in [-0.5, 0.5]:
				s.append({"pos": Vector3(sx, 0.256, 0), "rot": 0.0, "kind": "corner"})
		"half_wall", "plank_half_wall", "outpost_half_wall":
			s.append({"pos": Vector3(0, 1.25, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-0.5, 1.25, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(0.5, 1.25, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": 0.0, "kind": "corner"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": 0.0, "kind": "corner"})
		"roof", "outpost_roof":
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 0, -GRID), "rot": PI, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 1.25, -GRID), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, GRID), "rot": 0.0, "kind": "roof_center"})
		"roof_ridge", "outpost_roof_ridge":
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, GRID), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, -GRID), "rot": PI, "kind": "roof_center"})
		"roof_outer", "roof_inner", "outpost_roof_outer", "outpost_roof_inner":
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

	# Allow dismantling through a rack's open center without hovering new pieces on empty air.
	if not containers.is_empty():
		var target = space.intersect_ray(PhysicsRayQueryParameters3D.create(ray_from, hit.position if hit else ray_to, Storage.RACK_TARGET))
		if target: aim_dismantle = target.collider.get_meta("piece")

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
				if s.kind == "stone_edge":
					var outward = Basis(Vector3.UP, s.world_rot).z
					if masonry.lookup(p.pos + outward * GRID): continue
					# Aiming low on a raised foundation still targets its upper lip.
					var delta = hit_pos - s.world_pos
					dist = Vector3(delta.x, maxf(delta.y, 0.), delta.z).length() if delta.y >= -2.5 else INF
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
			if d.id in TRANSIT_PADS:
				candidate_pos.y = transit_model.seat(world, d.id, candidate_pos).y

	preview_pos = candidate_pos
	preview_rot = candidate_rot
	ghost_root.position = preview_pos
	ghost_root.rotation = Vector3(0, preview_rot, 0)
	if d.id == "foundation":
		masonry.preview(ghost_piece, preview_pos, preview_rot)
	elif d.id in LOG_WALLS:
		ghost_piece.get_node("Sill").visible = _on_stone(preview_pos, preview_rot)
	elif d.id in stone_steps.WIDTH:
		stone_steps.preview(masonry, ghost_piece, d.id, preview_pos, preview_rot, preview_snapped)
	if d.id in OUTPOST_FRAMES:
		var axis = ghost_root.basis.x
		ghost_piece.get_node("JointL").visible = not _sync_outpost_joint(preview_pos - axis, true)
		ghost_piece.get_node("JointR").visible = not _sync_outpost_joint(preview_pos + axis, true)

	preview_valid = validate_placement(d, preview_pos, preview_rot, player_pos, bag)
	apply_ghost_mat(ghost_ok_mat if preview_valid else ghost_bad_mat)
	return preview_valid

func _same_slot_group(a, b):
	if a in WALL_SLOTS and b in WALL_SLOTS:
		return true
	var decks = ["foundation", "floor"]
	if a in decks and b in decks:
		return true
	var roofs = ["roof", "roof_ridge", "roof_outer", "roof_inner", "outpost_roof", "outpost_roof_ridge", "outpost_roof_outer", "outpost_roof_inner"]
	if a in roofs and b in roofs:
		return true
	var posts = ["pillar", "pillar_half", "outpost_post", "outpost_post_half"]
	if a in posts and b in posts:
		return true
	var beams = ["beam", "beam_half", "outpost_beam", "outpost_beam_half"]
	if a in beams and b in beams:
		return true
	return a == b

func validate_placement(d, p, rot_y, player_pos, bag):
	preview_reason = ""
	if d.get("deferred", false): return false
	if d.id == "core" and not world.rescued:
		preview_reason = "Rescue Issa to unlock the Core"
		return false
	if not affordable(d, bag):
		preview_reason = "Need " + cost_text(d.cost, d.get("parts", {}))
		return false
	preview_reason = world.build_limit(Vector2(p.x,p.z))
	if preview_reason != "":
		return false
	if d.id in stone_steps.WIDTH:
		if not preview_snapped:
			preview_reason = "Aim at a stone foundation edge"
			return false
		preview_reason = stone_steps.check(self, d.id, p, rot_y, player_pos)
		return preview_reason.is_empty()
	if d.id == "foundation":
		if p.y - world.height(p.x, p.z) > 2.2:
			preview_reason = "Too high above ground"
			return false
		var local = (player_pos - p).rotated(Vector3.UP, -rot_y)
		if local.y < -0.02 and maxf(absf(local.x), absf(local.z)) < masonry.OUTER + .30:
			preview_reason = "Step clear of the foundation"
			return false
		for rec in pieces:
			if rec.id not in stone_steps.WIDTH: continue
			var out = Basis(Vector3.UP, rec.rot_y).z
			if p.distance_to(rec.pos + out * (GRID - masonry.OUTER)) < JOINT_TOLERANCE:
				preview_reason = "Dismantle the steps on this edge first"
				return false
		if not world.clear_for_build(p, 1.35):
			preview_reason = "Blocked by wreck or obstacle"
			return false
	elif d.id in ["workbench", "heater", "beacon"]:
		if not world.clear_for_build(p, 0.65):
			preview_reason = "Obstructed"
			return false
	else:
		if not world.clear_for_build(p, 0.65 if not d.id in TRANSIT_PADS or d.id == "transit_pad" else 0.95):
			preview_reason = "Obstructed"
			return false
	if d.id in TRANSIT_PADS and transit_model.too_steep(world, d.id, p) and not _on_deck(p):
		preview_reason = "Too steep here. Level it or lay a foundation"
		return false
	if d.id in Storage.SIZES or d.id == "forge" or d.id in TRANSIT_PADS:
		var bounds = Storage.SIZES.get(d.id, transit_model.PADS[d.id].room if d.id in TRANSIT_PADS else Vector3(1.94, 1.48, 1.45))
		var local_player = (player_pos - p).rotated(Vector3.UP, -rot_y)
		if abs(local_player.x) < bounds.x * 0.5 + 0.32 and abs(local_player.z) < bounds.z * 0.5 + 0.32 and abs(local_player.y) < bounds.y:
			preview_reason = "Too close to you"
			return false
		var query = PhysicsShapeQueryParameters3D.new()
		query.shape = BoxShape3D.new()
		query.shape.size = bounds - Vector3.ONE * 0.04
		query.transform = Transform3D(Basis(Vector3.UP, rot_y), to_global(p + Vector3.UP * bounds.y * 0.5))
		query.collision_mask = 2 | Storage.RACK_TARGET
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			preview_reason = "Leave space for the forge" if d.id == "forge" else ("Leave space for the pad" if d.id in TRANSIT_PADS else "Leave space for storage")
			return false
	# Prevent duplicate overlap in the same slot
	for existing in pieces:
		if d.id in ["core", "bed"] and existing.id in ["heater", "workbench", "beacon", "core", "bed", "forge"] and existing.pos.distance_to(p) < 1.05:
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
	if d.id in ["wall", "outpost_wall", "workbench", "heater", "beacon", "core", "bed"] and player_pos.distance_to(p + Vector3.UP * 0.9) < 0.72:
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
	_refresh_outpost_joints(rec)
	if id in Inventory.STORAGE:
		rec.merge({"title":piece_def(id).name, "stock":Inventory.empty(Inventory.STORAGE[id])})
		containers.append(rec)
		Storage.add_target(rec)
	elif id == "forge":
		forge_model.fit(rec)
		Forge.install(rec)
		forges.append(rec)
	elif id == "core":
		rec.merge({"title": "Settlement %02d" % (cores.size()+1), "tier": 0, "active": false, "region": world.wilds.index_at(Vector2(p.x,p.z))})
		cores.append(rec)
	elif id == "bed":
		beds.append(rec)
	elif id in TRANSIT_PADS:
		var region = world.wilds.index_at(Vector2(p.x, p.z))
		var rname = world.wilds.NAMES[region] if region >= 0 and region < world.wilds.NAMES.size() else "Field"
		var number = transit_pads.size() + 1
		while transit_pads.any(func(other): return other.title == "%s %02d" % [rname, number]): number += 1
		rec.merge({"title": "%s %02d" % [rname, number], "region": region})
		transit_pads.append(rec)
		if not loading_pieces: sync_grass_decks()
	claims_dirty = true
	if id == "foundation":
		masonry.add(rec, loading_pieces)
		if not loading_pieces: _refresh_sills(rec.pos)
		if not loading_pieces: sync_grass_decks()
	elif id in stone_steps.WIDTH:
		stone_steps.fit(masonry, rec)
		if not loading_pieces: sync_grass_decks()
	if id in PLANK_WALLS or id in GABLES:
		_align_planks(rec)
	if not loading_pieces and (id in STRAIGHT_WALLS or id in ["roof", "outpost_roof", "slope_wall", "slope_wall_r", "outpost_slope_l", "outpost_slope_r"]):
		refresh_wall_ends()
	return rec

func _refresh_sills(center):
	for wall in pieces:
		if wall.id in LOG_WALLS and absf(wall.pos.distance_to(center) - 1.) < JOINT_TOLERANCE:
			wall.node.get_node("Sill").visible = _on_stone(wall.pos, wall.rot_y)

func remove_piece(rec):
	if not rec or not (rec in pieces):
		return null
	if rec.id == "forge":
		if rec.queued + rec.ready > 0: return null
		forges.erase(rec)
	if rec.has("stock"):
		if Inventory.used(rec.stock) > 0: return null
		containers.erase(rec)
	var d = piece_def(rec.id)
	pieces.erase(rec)
	_refresh_outpost_joints(rec)
	if rec.id == "core":
		cores.erase(rec)
	elif rec.id == "bed":
		beds.erase(rec)
	elif rec.id in TRANSIT_PADS:
		transit_pads.erase(rec)
		sync_grass_decks()
	claims_dirty = true
	if is_instance_valid(rec.node):
		rec.node.queue_free()
	if rec.id == "foundation":
		masonry.remove(rec)
		_refresh_sills(rec.pos)
		sync_grass_decks()
	elif rec.id in stone_steps.WIDTH:
		sync_grass_decks()
	if rec.id in PLANK_WALLS or rec.id in GABLES:
		_align_planks(rec)
	if rec.id in STRAIGHT_WALLS or rec.id in ["roof", "outpost_roof", "slope_wall", "slope_wall_r", "outpost_slope_l", "outpost_slope_r"]:
		refresh_wall_ends()
	return Settlement.refund(rec, d.cost) if rec.id == "core" else d.cost

func clear_all():
	for rec in pieces:
		if is_instance_valid(rec.node):
			rec.node.queue_free()
	pieces.clear()
	masonry.clear()
	forges.clear()
	cores.clear()
	beds.clear()
	transit_pads.clear()
	containers.clear()
	claims_dirty = true
	sync_grass_decks()

func _grade_steps(area):
	var changed = false
	for rec in pieces:
		if rec.id in stone_steps.WIDTH and area.grow(stone_steps.MAX_RUN + 1.).has_point(Vector2(rec.pos.x, rec.pos.z)):
			stone_steps.fit(masonry, rec)
			changed = true
	if changed: sync_grass_decks()

func sync_grass_decks():
	if not world or not world.has_method("set_grass_decks"):
		return
	var decks = []
	for rec in transit_pads:
		if not _on_deck(rec.pos):
			decks.append(Vector4(rec.pos.x, rec.pos.z, cos(rec.rot_y), sin(rec.rot_y)))
	for rec in pieces:
		if rec.id == "foundation":
			decks.append(Vector4(rec.pos.x, rec.pos.z, cos(rec.rot_y), sin(rec.rot_y)))
		elif rec.id in stone_steps.WIDTH:
			var axis = Basis(Vector3.UP, rec.rot_y).z
			var count = ceili(rec.run / GRID)
			for i in count:
				var center = rec.pos + axis * rec.run * (i + 0.5) / count
				decks.append(Vector4(center.x, center.z, axis.z, axis.x))
	world.set_grass_decks(decks)

func _on_deck(p):
	for rec in pieces:
		if rec.id in ["foundation", "floor"] and absf(rec.pos.y - p.y) < 0.05 and Vector2(rec.pos.x - p.x, rec.pos.z - p.z).length() < 1.0:
			return true
	return false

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
		elif rec.id == "forge":
			arr[-1].merge({"queued":rec.queued, "ready":rec.ready, "due":rec.due})
		elif rec.id == "core":
			arr[-1].merge({"title": rec.title, "tier": rec.tier})
		elif rec.id in TRANSIT_PADS:
			arr[-1].merge({"title": rec.title})
	return arr

func deserialize(arr):
	clear_all()
	if not (arr is Array):
		return
	loading_pieces = true
	for row in arr:
		if row is Dictionary and row.has("id") and row.has("p") and row.has("r"):
			var p = row.p
			var rec = place_piece(str(row.id), Vector3(float(p[0]), float(p[1]), float(p[2])), float(row.r))
			if rec.has("stock"):
				rec.title = row.get("title", rec.title)
				rec.stock = Inventory.decode(row.get("stock", rec.stock))
				Inventory.fit_storage(rec)
				Storage.update_fill(world, rec)
			elif rec.id == "forge":
				rec.queued = int(row.queued)
				rec.ready = int(row.ready)
				rec.due = float(row.due)
				Forge.light(rec)
			elif rec.id == "core":
				rec.title = row.get("title",rec.title)
				rec.tier = int(row.get("tier",0))
			elif rec.id in TRANSIT_PADS:
				rec.title = row.get("title", rec.title)
	loading_pieces = false
	masonry.rebuild_all()
	# Old saves anchored the top tread to the wall line. Move only
	# those flights, after all foundations are indexed, regardless of order.
	for rec in pieces:
		if rec.id not in stone_steps.WIDTH: continue
		var out = Basis(Vector3.UP, rec.rot_y).z
		var base = masonry.lookup(rec.pos - out)
		if base and absf(sin(2. * (base.rot_y - rec.rot_y))) < .004:
			rec.pos = base.pos + out * masonry.OUTER
			rec.node.position = rec.pos
			stone_steps.fit(masonry, rec)
	sync_grass_decks()
	refresh_wall_ends()

func affordable(d, supply):
	for i in 6:
		if supply[i] < d.cost[i]: return false
	for key in d.get("parts", {}):
		if get_parent().inventory.stash(key) < d.parts[key]: return false
	return true

func cost_text(cost, extra = {}):
	var names = ["timber", "stone", "reed", "alloy", "crystal", "hide"]
	var parts = []
	for i in 6:
		if cost[i] > 0:
			parts.append(str(cost[i]) + " " + names[i])
	for key in extra:
		parts.append(str(extra[key]) + " " + get_parent().inventory.defs[key].name.to_lower())
	return ", ".join(parts)
