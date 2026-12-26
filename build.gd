extends Node3D

const GRID = 2.0
const WALL_H = 2.5

# Piece definitions: id, name, short, cat ("structure"|"station"|"storage"), cost [timber, stone, reed, alloy, crystal, hide], snap_kinds, rot_step
const Settlement = preload("res://settlement.gd")
const Storage = preload("res://storage.gd")
const Inventory = preload("res://inventory.gd")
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
	{"id": "roof",       "name": "Reed Roof",        "short": "ROOF",  "cat": "structure", "subcategory": "Roofs", "cost": [0, 0, 1, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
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
]
const CATS = ["structure", "station", "storage"]
const CAT_NAMES = ["STRUCTURE", "STATIONS", "STORAGE"]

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
	snap_steps = 0
	rebuild_ghost()

func rotate_piece(dir):
	free_rot = wrapf(free_rot + dir * (PI / 12.0), -PI, PI)
	snap_steps = posmod(snap_steps + (1 if dir > 0 else -1), 4)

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
	for child in ghost_piece.get_children():
		if child is MeshInstance3D:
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

func build_visuals(parent, id, is_ghost = false):
	if id in Storage.SIZES:
		Storage.model(world, parent, id, is_ghost)
		return
	match id:
		"core", "bed":
			Settlement.model(world, parent, id)
		"foundation":
			# Slate-stone deck, top walking surface at y = 0.0
			for j in 4:
				world.box(parent, Vector3(0, -0.12, -0.75 + j * 0.5), Vector3(2.0, 0.24, 0.48), "586878" if j % 2 else "6b7c8c")
			for side in [-1, 1]:
				world.box(parent, Vector3(side * 0.97, -0.10, 0), Vector3(0.08, 0.22, 2.02), "3b4958")
				for z in [-0.82, 0.82]:
					world.box(parent, Vector3(side * 0.82, -1.35, z), Vector3(0.26, 2.4, 0.26), "334150")
		"floor":
			for j in 4:
				world.box(parent, Vector3(0, -0.08, -0.75 + j * 0.5), Vector3(2.0, 0.16, 0.48), "7c5949" if j % 2 else "916a56")
			world.box(parent, Vector3(0, -0.17, 0), Vector3(1.96, 0.06, 1.96), "49333c")
		"wall":
			world.box(parent, Vector3(0, WALL_H * 0.5, 0), Vector3(2.0, WALL_H, 0.16), "6b4b46")
			world.box(parent, Vector3(0, 0.12, 0), Vector3(2.02, 0.24, 0.20), "422e36")
			world.box(parent, Vector3(0, WALL_H - 0.10, 0), Vector3(2.02, 0.20, 0.20), "a48169")
			world.box(parent, Vector3(0, 1.32, 0), Vector3(1.96, 0.14, 0.19), "8d6250")
		"doorway":
			# 1.0m wide x 2.12m tall clear opening
			for side in [-1, 1]:
				world.box(parent, Vector3(side * 0.75, WALL_H * 0.5, 0), Vector3(0.50, WALL_H, 0.16), "6b4b46")
				world.box(parent, Vector3(side * 0.52, 1.06, 0), Vector3(0.08, 2.12, 0.22), "a48169")
			world.box(parent, Vector3(0, 2.31, 0), Vector3(2.0, 0.38, 0.18), "422e36")
			world.box(parent, Vector3(0, WALL_H - 0.08, 0), Vector3(2.02, 0.16, 0.20), "a48169")
		"window":
			world.box(parent, Vector3(0, 0.48, 0), Vector3(2.0, 0.96, 0.16), "6b4b46")
			world.box(parent, Vector3(0, 2.22, 0), Vector3(2.0, 0.56, 0.16), "6b4b46")
			for side in [-1, 1]:
				world.box(parent, Vector3(side * 0.78, 1.45, 0), Vector3(0.44, 0.98, 0.16), "6b4b46")
			world.box(parent, Vector3(0, 0.96, 0), Vector3(1.18, 0.07, 0.22), "a48169")
			world.box(parent, Vector3(0, 1.94, 0), Vector3(1.18, 0.07, 0.22), "a48169")
			world.box(parent, Vector3(0, WALL_H - 0.08, 0), Vector3(2.02, 0.16, 0.20), "a48169")
		"pillar":
			world.box(parent, Vector3(0, WALL_H * 0.5, 0), Vector3(0.22, WALL_H, 0.22), "4e363c")
			world.box(parent, Vector3(0, 0.35, 0), Vector3(0.26, 0.22, 0.26), "8d6250")
			world.box(parent, Vector3(0, WALL_H - 0.12, 0), Vector3(0.26, 0.24, 0.26), "a48169")
		"roof":
			# Slopes from y=0.0 at z=+1.0 (eave) up to y=1.25 at z=-1.0 (ridge)
			var slope_ang = atan2(1.25, 2.0)
			var slope_len = sqrt(2.0 * 2.0 + 1.25 * 1.25)
			for j in 4:
				var p = world.box(parent, Vector3(-0.75 + j * 0.5, 0.625, 0), Vector3(0.48, 0.12, slope_len + 0.08), "c98245" if j % 2 else "d9a156")
				p.rotation.x = slope_ang
			for side in [-1, 1]:
				var beam = world.box(parent, Vector3(side * 0.95, 0.54, 0), Vector3(0.10, 0.12, slope_len), "4e363c")
				beam.rotation.x = slope_ang
		"stairs":
			# Rises from y=0.0 at z=+1.0 to y=2.5 at z=-1.0
			var steps = 9
			for i in steps:
				var t = (i + 0.5) / float(steps)
				var sy = t * WALL_H
				var sz = lerpf(1.0, -1.0, t)
				world.box(parent, Vector3(0, sy - 0.05, sz), Vector3(1.84, 0.10, 0.28), "8a6452" if i % 2 else "705044")
			var ang = atan2(WALL_H, 2.0)
			var rlen = sqrt(WALL_H * WALL_H + 4.0)
			for side in [-1, 1]:
				var strg = world.box(parent, Vector3(side * 0.94, WALL_H * 0.5 - 0.08, 0), Vector3(0.12, 0.18, rlen), "4e363c")
				strg.rotation.x = ang
		"workbench":
			# Heavy timber & slate crafting bench with tool rack and glowing holo pad
			world.box(parent, Vector3(0, 0.88, 0), Vector3(1.66, 0.12, 0.86), "7c5949")
			world.box(parent, Vector3(0, 0.95, 0), Vector3(1.56, 0.03, 0.76), "5c6e7e")
			world.box(parent, Vector3(0, 0.28, 0), Vector3(1.48, 0.08, 0.68), "5b413c")
			for sx in [-0.72, 0.72]:
				for sz in [-0.34, 0.34]:
					world.box(parent, Vector3(sx, 0.44, sz), Vector3(0.12, 0.88, 0.12), "422e36")
			world.box(parent, Vector3(0, 1.32, -0.38), Vector3(1.58, 0.76, 0.07), "4e363c")
			world.box(parent, Vector3(0, 1.54, -0.33), Vector3(1.46, 0.06, 0.05), "a48169")
			world.box(parent, Vector3(-0.62, 0.96, 0.36), Vector3(0.24, 0.14, 0.20), "364657")
			world.box(parent, Vector3(0.28, 0.98, 0.04), Vector3(0.56, 0.03, 0.38), "54ffee", 1.55)
			if not is_ghost:
				world.lamp(parent, Vector3(0.28, 1.35, 0.04), "6cf7ff", 1.2, 4.2)
		"heater":
			world.box(parent, Vector3(0, 0.12, 0), Vector3(0.76, 0.24, 0.76), "253242")
			world.taper(parent, Vector3(0, 0.55, 0), 0.28, 0.34, 0.66, "364657", 0.0, 8)
			world.taper(parent, Vector3(0, 0.58, 0), 0.30, 0.30, 0.24, "ff8838", 2.4, 8)
			world.taper(parent, Vector3(0, 0.96, 0), 0.16, 0.28, 0.18, "253242", 0.0, 8)
			if not is_ghost:
				world.lamp(parent, Vector3(0, 0.95, 0), "ff9d4d", 4.5, 9.5)
		"beacon":
			world.box(parent, Vector3(0, 0.48, 0), Vector3(1.24, 0.96, 0.62), "222e3f")
			for i in 5:
				world.box(parent, Vector3(-0.44 + i * 0.22, 0.52, 0.32), Vector3(0.12, 0.48, 0.04), "54ffee", 1.75)
			world.rod(parent, Vector3(0, 0.9, -0.1), Vector3(0, 4.4, -0.1), 0.05, "ccd9da")
			world.orb(parent, Vector3(0, 4.5, -0.1), Vector3(0.28, 0.28, 0.28), "62ffeb", 3.0)
			if not is_ghost:
				world.lamp(parent, Vector3(0, 4.5, -0.1), "64ffff", 2.4, 6.0)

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
		"wall":
			_add_box_col(body, Vector3(0, WALL_H * 0.5, 0), Vector3(2.0, WALL_H, 0.18))
		"doorway":
			_add_box_col(body, Vector3(-0.75, WALL_H * 0.5, 0), Vector3(0.50, WALL_H, 0.18))
			_add_box_col(body, Vector3(0.75, WALL_H * 0.5, 0), Vector3(0.50, WALL_H, 0.18))
			_add_box_col(body, Vector3(0, 2.31, 0), Vector3(2.0, 0.38, 0.18))
		"window":
			_add_box_col(body, Vector3(0, WALL_H * 0.5, 0), Vector3(2.0, WALL_H, 0.18))
		"pillar":
			_add_box_col(body, Vector3(0, WALL_H * 0.5, 0), Vector3(0.24, WALL_H, 0.24))
		"roof":
			var slope_ang = atan2(1.25, 2.0)
			var slope_len = sqrt(2.0 * 2.0 + 1.25 * 1.25)
			_add_box_col(body, Vector3(0, 0.625, 0), Vector3(2.0, 0.16, slope_len), Vector3(slope_ang, 0, 0))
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
		"wall", "doorway", "window":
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
		"roof":
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 0, -GRID), "rot": PI, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 1.25, -GRID), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, GRID), "rot": 0.0, "kind": "roof_center"})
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
			candidate_rot = wrapf(best_sock.world_rot + snap_steps * d.snap_rot, -PI, PI)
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
	var walls = ["wall", "doorway", "window"]
	if a in walls and b in walls:
		return true
	var decks = ["foundation", "floor"]
	if a in decks and b in decks:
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

func cost_text(cost):
	var names = ["timber", "stone", "reed", "alloy", "crystal", "hide"]
	var parts = []
	for i in 6:
		if cost[i] > 0:
			parts.append(str(cost[i]) + " " + names[i])
	return ", ".join(parts)
