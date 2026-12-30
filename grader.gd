extends Node3D

const MODES = ["LEVEL", "RAISE", "LOWER"]
const MODE_COLORS = [Color("7fffe4"), Color("ffae68"), Color("ff7a6b")]
const RADIUS = 2.6
const STEP = 0.35
const MIN_DY = -4.0
const MAX_DY = 6.0
const REACH = 8.5
const STAMINA_COST = 4.0
const RAISE_STONE = 1

var g
var mode = 0 # 0=LEVEL, 1=RAISE, 2=LOWER
var cooldown = 0.0
var aim_pos = Vector3.ZERO
var aim_valid = false
var aim_reason = ""
var ring_mesh = ImmediateMesh.new()
var ring_inst = MeshInstance3D.new()
var ring_mat = StandardMaterial3D.new()

func setup(game):
	g = game
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_inst.mesh = ring_mesh
	ring_inst.material_override = ring_mat
	ring_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_inst.visible = false
	add_child(ring_inst)

func active():
	return g != null and g.mode == "play" and not g.building and g.combat.held == 3

func cycle_mode(dir = 1):
	mode = posmod(mode + dir, MODES.size())
	g.say("Grader mode  /  " + MODES[mode], 1.6, "SUIT   /   GRADER")

func tick(dt):
	cooldown = maxf(0.0, cooldown - dt)
	if not active():
		ring_inst.visible = false
		aim_valid = false
		return
	update_aim()
	draw_ring()

func update_aim():
	aim_valid = false
	aim_reason = ""
	var space = get_world_3d().direct_space_state
	var rfrom = g.cam.global_position
	var rdir = -g.cam.global_basis.z
	var rq = PhysicsRayQueryParameters3D.create(rfrom, rfrom + rdir * REACH, 1)
	var hit = space.intersect_ray(rq)
	if hit.is_empty():
		aim_reason = "Aim at ground within %.0fm" % REACH
		return
	aim_pos = to_local(hit.position)
	var p2 = Vector2(aim_pos.x, aim_pos.z)
	if maxf(absf(p2.x), absf(p2.y)) > 424.0:
		aim_reason = "Grading works inside the valley"
		return
	var lim = g.world.build_limit(p2)
	if lim != "":
		aim_reason = lim
		return
	if p2.distance_to(g.world.WRECK) < 7.5:
		aim_reason = "Too close to the wreck"
		return
	if p2.distance_to(g.world.ISSA_SITE) < 5.5:
		aim_reason = "Keep the escape pod clear"
		return
	if mode == 1 and g.bag[1] < RAISE_STONE:
		aim_reason = "Need 1 stone to raise ground"
		return
	aim_valid = true

func draw_ring():
	ring_mesh.clear_surfaces()
	if not aim_valid and aim_reason == "Aim at ground within %.0fm" % REACH:
		ring_inst.visible = false
		return
	ring_inst.visible = true
	var col = MODE_COLORS[mode] if aim_valid else Color("ff5c47")
	ring_mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
	ring_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var segs = 32
	for i in segs + 1:
		var ang = TAU * float(i) / float(segs)
		var dx = cos(ang)
		var dz = sin(ang)
		for r in [RADIUS - 0.08, RADIUS + 0.08]:
			var wx = aim_pos.x + dx * r
			var wz = aim_pos.z + dz * r
			var wy = g.world.height(wx, wz) + 0.07
			ring_mesh.surface_add_vertex(Vector3(wx, wy, wz))
	ring_mesh.surface_end()

func prompt():
	if not active():
		return ""
	if not aim_valid:
		return "GRADER [%s]    /    %s" % [MODES[mode], aim_reason if aim_reason != "" else "Aim at ground"]
	match mode:
		0:
			var ref = "aim height" if g.bindings.held("sprint") else "foot height"
			return "{attack}  Level (%s)    /    {block}  Mode: LEVEL    •    {sprint}  Aim".format(g.bindings.labels) % ref
		1:
			return "{attack}  Raise Ground (1 stone)    /    {block}  Mode: RAISE".format(g.bindings.labels)
		2:
			return "{attack}  Lower Ground    /    {block}  Mode: LOWER".format(g.bindings.labels)
	return ""

func apply(use_aim_height = false):
	if not active() or cooldown > 0.0:
		return false
	update_aim()
	if not aim_valid:
		if aim_reason != "":
			g.say(aim_reason, 2.5, "SUIT   /   GRADER")
		return false
	if g.stamina < STAMINA_COST:
		g.say("Low stamina.", 1.5, "SUIT   /   GRADER")
		return false
	if mode == 1 and g.bag[1] < RAISE_STONE:
		g.say("Raising ground needs 1 stone. Mine a boulder with the cutter.", 3.0, "SUIT   /   GRADER")
		return false

	var outer = maxf(absf(aim_pos.x), absf(aim_pos.z)) > 52.0
	var r = 4.6 if outer else RADIUS
	var min_ix = floori(aim_pos.x - r)
	var max_ix = ceili(aim_pos.x + r)
	var min_iz = floori(aim_pos.z - r)
	var max_iz = ceili(aim_pos.z + r)
	var target_y = aim_pos.y if use_aim_height else g.pos.y
	var changed = false

	for ix in range(min_ix, max_ix + 1):
		for iz in range(min_iz, max_iz + 1):
			var dist = Vector2(float(ix) - aim_pos.x, float(iz) - aim_pos.z).length()
			if dist > r:
				continue
			var w = 1.0 - smoothstep(r * 0.45, r, dist)
			if w <= 0.01:
				continue
			var nat = g.world.natural_height(float(ix), float(iz))
			var k = Vector2i(ix, iz)
			var cur_dy = float(g.world.terrain_edits.get(k, 0.0))
			var new_dy = cur_dy
			match mode:
				0: # LEVEL
					var want_dy = clampf(target_y - nat, MIN_DY, MAX_DY)
					new_dy = lerpf(cur_dy, want_dy, clampf(w * 0.72, 0.0, 1.0))
				1: # RAISE
					new_dy = clampf(cur_dy + STEP * w, MIN_DY, MAX_DY)
				2: # LOWER
					new_dy = clampf(cur_dy - STEP * w, MIN_DY, MAX_DY)
			if absf(new_dy - cur_dy) > 0.004:
				if absf(new_dy) < 0.005:
					g.world.terrain_edits.erase(k)
				else:
					g.world.terrain_edits[k] = new_dy
				changed = true

	if not changed:
		cooldown = 0.16
		return false

	g.world.refresh_terrain_area(float(min_ix - 1), float(max_ix + 1), float(min_iz - 1), float(max_iz + 1))
	g.stamina = maxf(0.0, g.stamina - STAMINA_COST)
	if mode == 1:
		g.bag[1] -= RAISE_STONE
	cooldown = 0.22
	g.combat.swing = 1.0
	# Keep player cleanly on top if terrain rose under their feet
	var ground_under = g.world.height(g.pos.x, g.pos.z)
	if g.pos.y < ground_under + 0.02:
		g.set_player_pos(Vector3(g.pos.x, ground_under + 0.04, g.pos.z))
	g.save_game()
	return true

func serialize():
	var out = []
	for k in g.world.terrain_edits.keys():
		var dy = float(g.world.terrain_edits[k])
		if absf(dy) >= 0.005:
			out.append([k.x, k.y, snappedf(dy, 0.001)])
	return out

func deserialize(arr):
	g.world.terrain_edits.clear()
	if not (arr is Array) or arr.is_empty():
		return
	var min_x = INF
	var max_x = -INF
	var min_z = INF
	var max_z = -INF
	for row in arr:
		if row is Array and row.size() == 3:
			var ix = int(row[0])
			var iz = int(row[1])
			var dy = clampf(float(row[2]), MIN_DY, MAX_DY)
			g.world.terrain_edits[Vector2i(ix, iz)] = dy
			min_x = minf(min_x, float(ix))
			max_x = maxf(max_x, float(ix))
			min_z = minf(min_z, float(iz))
			max_z = maxf(max_z, float(iz))
	if min_x <= max_x:
		g.world.refresh_terrain_area(min_x - 1.0, max_x + 1.0, min_z - 1.0, max_z + 1.0)
