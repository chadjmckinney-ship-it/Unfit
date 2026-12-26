extends RefCounted
# One reusable mesh per furnishing, batched by finish. UVs follow each timber
# before the individual parts get rotated into the assembled model.
var meshes = {}
var finishes = {}
var surfaces = {}
var seed_index = 0

func model(builder, parent, id, size = Vector3.ZERO):
	if finishes.is_empty():
		# Share the wall palette, with finer grain for dressed boards.
		for pair in [["oak","wall_log_a"], ["honey","wall_log_b"], ["heart","wall_log_c"], ["peg","wood_dark"]]:
			var mat = builder.pbr_mats[pair[1]].duplicate()
			mat.set_shader_parameter("furniture_uv", true)
			finishes[pair[0]] = mat
		finishes.iron = _finish("413c39", .72, .62)
		finishes.stud = _finish("a77a47", .59, .57)
		finishes.seam = _finish("482a20", .92)
		finishes.hide = _finish("955235", .89)
		var texture = builder._make_noise_tex(.22, 1.0, 57)
		finishes.hide.albedo_texture = texture
		finishes.hide.uv1_scale = Vector3(2.5, 2.5, 2.5)
		finishes.hide.uv1_triplanar = true
	if not meshes.has(id):
		seed_index = 0
		match id:
			"table": _table()
			"chair": _chair()
			"chest", "large_chest": _chest(size)
		var mesh = ArrayMesh.new()
		for key in surfaces:
			var st = surfaces[key]
			st.set_material(finishes[key])
			st.index()
			st.commit(mesh)
		meshes[id] = mesh
		surfaces.clear()
	var instance = MeshInstance3D.new()
	instance.mesh = meshes[id]
	parent.add_child(instance)

func _finish(tone, roughness, metal = 0.0):
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(tone)
	mat.roughness = roughness
	mat.metallic = metal
	return mat

func _surface(key):
	if not surfaces.has(key):
		var surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[key] = surface
	seed_index += 1
	return surfaces[key]

# Rounded edge strips retain flat faces. Each strip has its own normals,
# so the long sides stay flat even in grazing lamplight.
func _board(key, center, size, bevel = .007, rot = Vector3.ZERO, taper = 1.0):
	var st = _surface(key)
	var basis = Basis.from_euler(rot)
	var half = size * .5
	var r = minf(bevel, half[half.min_axis_index()] * .85)
	var core = half - Vector3.ONE * r
	var along = size.max_axis_index()
	var seed = Vector2(fmod(seed_index * 3.718, 19.), 0.)
	for axis in 3:
		var u = (axis + 1) % 3
		var v = (axis + 2) % 3
		for side in [-1., 1.]:
			var points = PackedVector3Array()
			var normals = PackedVector3Array()
			var coords = PackedVector2Array()
			for i in 16:
				var p = Vector3.ZERO
				p[axis] = half[axis] * side
				p[u] = [-half[u],-core[u],core[u],half[u]][i % 4]
				p[v] = [-half[v],-core[v],core[v],half[v]][i / 4]
				var base = p.clamp(-core, core)
				var n = (p - base).normalized()
				p = base + n * r
				var scale = lerpf(taper, 1., p.y / size.y + .5)
				p.x *= scale
				p.z *= scale
				points.append(center + basis * p)
				normals.append(basis * n)
				coords.append(Vector2(p[(along+1)%3] + .77*p[(along+2)%3], p[along]))
			for y in 3:
				for x in 3:
					var k = y * 4 + x
					for j in ([0,4,1,1,4,5] if side > 0 else [0,1,4,1,5,4]):
						st.set_normal(normals[k+j])
						st.set_uv(coords[k+j])
						st.set_uv2(seed)
						st.add_vertex(points[k+j])

# Cylindrical dowels, pins, hinge barrels and forged bail handles.
func _pin(key, a, b, radius, sides = 10):
	var st = _surface(key)
	var axis = (b-a).normalized()
	var u = axis.cross(Vector3.RIGHT if absf(axis.x)<.85 else Vector3.UP).normalized()
	var seed = Vector2(fmod(seed_index * 3.718,19.), 0.)
	for i in sides:
		var n = u.rotated(axis, TAU*i/sides)
		var m = u.rotated(axis, TAU*(i+1)/sides)
		for j in [0,2,1,1,2,3]:
			var normal = n if j%2==0 else m
			st.set_normal(normal)
			st.set_uv(Vector2(radius*(i+j%2), 0. if j<2 else a.distance_to(b)))
			st.set_uv2(seed)
			st.add_vertex((a if j<2 else b)+normal*radius)
		for end in [a,b]:
			for delta in ([Vector3.ZERO,n,m] if end==a else [Vector3.ZERO,m,n]):
				st.set_normal(-axis if end==a else axis)
				st.set_uv(Vector2(delta.dot(u),delta.dot(axis.cross(u)))*radius)
				st.set_uv2(seed)
				st.add_vertex(end + delta*radius)

func _table():
	# Unequal widths and eased edges, with a flat 78 cm placement surface.
	var edges = [-.426, -.231, -.01, .196, .426]
	for i in 4:
		var depth = edges[i+1]-edges[i]-.003
		_board(["oak","honey","oak","heart"][i], Vector3(0,.739,(edges[i]+edges[i+1])*.5), Vector3(1.218,.082,depth), .008)
	for side in [-1,1]:
		var x = side*.552
		_board("honey",Vector3(side*.675,.739,0),Vector3(.13,.082,.858),.01)
		for z in [-.315,0.,.315]:
			_pin("peg",Vector3(side*.66,.772,z),Vector3(side*.66,.7805,z),.014)
		_board("heart",Vector3(x,.636,0),Vector3(.075,.14,.663))
		_board("oak",Vector3(x,.194,0),Vector3(.09,.095,.64))
		_board("oak",Vector3(0,.646,.32*side),Vector3(1.11,.122,.068))
		for end in [-1,1]:
			var z = end*.32
			_board("heart",Vector3(x,.354,z),Vector3(.136,.708,.136),.012,Vector3.ZERO,.76)
			_board("oak",Vector3(x,.536,z),Vector3(.145,.051,.145),.008)
			_board("honey",Vector3(x*.77,.528,z),Vector3(.075,.32,.072),.009,Vector3(0,0,side*.78))
			for y in [.605,.666]:
				_pin("peg",Vector3(x,y,z+end*.052),Vector3(x,y,z+end*.069),.013)
		_board("peg",Vector3(side*.615,.194,0),Vector3(.026,.136,.046),.004,Vector3(0,0,-side*.11))
	_board("oak",Vector3(0,.194,0),Vector3(1.282,.078,.07))

func _chair():
	for side in [-1,1]:
		var x = .193*side
		for z in [-.181,.181]:
			_board("heart",Vector3(x,.215,z),Vector3(.076,.43,.076),.008,Vector3.ZERO,.76)
			_board("oak",Vector3(x,.35,z),Vector3(.082,.034,.082),.005)
		_board("oak",Vector3(x,.179,0),Vector3(.039,.043,.365))
		_board("heart",Vector3(x,.394,0),Vector3(.053,.064,.387))
		_board("oak",Vector3(0,.39,.181*side),Vector3(.385,.066,.055))
		_board("honey",Vector3(x,.697,-.215),Vector3(.064,.578,.064),.009,Vector3(-.124,0,0))
		_pin("peg",Vector3(x,.39,.199),Vector3(x,.39,.222),.01)
		_pin("peg",Vector3(x,.944,-.284),Vector3(x,.944,-.197),.011)
	_board("heart",Vector3(0,.158,-.181),Vector3(.39,.044,.04))
	_board("honey",Vector3(0,.433,0),Vector3(.48,.046,.46),.011)
	# Rounded leather pad over a dark welt.
	_board("seam",Vector3(0,.46,.016),Vector3(.435,.038,.386),.018)
	_board("hide",Vector3(0,.47,.016),Vector3(.429,.052,.38),.025)
	for x in [-.168,-.084,0.,.084,.168]:
		_pin("stud",Vector3(x,.468,.202),Vector3(x,.468,.209),.006)
	_board("heart",Vector3(0,.557,-.198),Vector3(.39,.056,.042),.006,Vector3(-.124,0,0))
	for i in [-1,0,1]:
		_board("honey" if i==0 else "oak",Vector3(i*.103,.74,-.22),Vector3(.078 if i else .096,.339,.029),.006,Vector3(-.124,0,0))
	_board("heart",Vector3(0,.936,-.244),Vector3(.48,.078,.069),.013,Vector3(-.124,0,0))
	_board("honey",Vector3(0,.981,-.249),Vector3(.47,.026,.078),.006,Vector3(-.124,0,0))

func _chest(size):
	var x = size.x*.5
	var z = size.z*.5
	var h = size.y
	var rim = h - .17
	var rows = 4 if h > .9 else 3
	var strap = x*.59
	var face = z-.055
	var step = (rim-.14)/rows
	# Recessed dark box behind the tongue-and-groove sides.
	_board("seam",Vector3(0,h*.5,0),Vector3(size.x-.17,h-.16,size.z-.182))
	for side in [-1,1]:
		var sx = side*(x-.083)
		for end in [-1,1]:
			var p = Vector3(sx,rim*.5,end*(face-.033))
			_board("heart",p,Vector3(.102,rim,.101),.01)
			_board("iron",Vector3(sx,.071,p.z),Vector3(.11,.056,.11),.006)
			for y in [.156,rim-.066]:
				_pin("peg",Vector3(sx,y,p.z+.04*end),Vector3(sx,y,p.z+.054*end),.012)
		for i in rows:
			var tone = ["oak","honey","oak","heart"][i]
			var y = .135 + (i+.5)*step
			_board(tone,Vector3(0,y,side*(face-.025)),Vector3(size.x-.24,step-.003,.05),.006)
			_board(tone,Vector3(side*(x-.073),y,0),Vector3(.05,step-.003,2.*face-.158),.006)
		_board("heart",Vector3(0,.097,side*(face-.029)),Vector3(size.x-.088,.087,.082))
		_board("heart",Vector3(sx,.097,0),Vector3(.093,.087,2.*face-.108))
		# Side ring handle and its two iron eyes.
		var grip = (x-.021)*side
		var y = rim*.56
		_board("iron",Vector3(side*(x-.045),y,0),Vector3(.023,.087,.278))
		for end in [-1,1]:
			_pin("stud",Vector3(side*(x-.05),y,end*.102),Vector3(grip,y,end*.102),.021)
			_pin("iron",Vector3(grip,y,end*.102),Vector3(grip,y-.08,end*.076),.012)
		_pin("iron",Vector3(grip,y-.08,-.083),Vector3(grip,y-.08,.083),.013)
		# Reinforced lid and projecting wooden corner caps.
		_board("oak",Vector3(0,rim+.05,side*(face-.017)),Vector3(size.x-.091,.093,.06),.009)
		_board("heart",Vector3(sx,rim+.05,0),Vector3(.104,.093,2.*face-.064))
		_board("honey",Vector3(sx,h-.046,0),Vector3(.102,.064,2.*face+.04))
		# Forged bands follow the lid and break at the opening seam.
		var bx = side*strap
		_board("iron",Vector3(bx,h-.009,0),Vector3(.069,.010,2.*face+.065),.004)
		for end in [-1,1]:
			_board("iron",Vector3(bx,(rim+.077)*.5,end*(face+.008)),Vector3(.064,rim-.084,.027),.004)
			_board("iron",Vector3(bx,rim+.083,end*(face+.023)),Vector3(.069,.151,.019),.004)
			for ry in [.116,rim-.06,rim+.105]:
				var rz = face + (.032 if ry>rim else .021)
				_pin("stud",Vector3(bx,ry,end*(rz-.004)),Vector3(bx,ry,end*(rz+.005)),.011)
			_pin("stud",Vector3(bx,h-.01,end*face*.69),Vector3(bx,h,end*face*.69),.011)
		_pin("iron",Vector3(bx-.064,rim,-face-.028),Vector3(bx+.064,rim,-face-.028),.022)
	for i in 5:
		var dz = (2.*face+.04)/5.
		_board("honey" if i%2 else "oak",Vector3(0,h-.046,(i-2)*dz),Vector3(size.x-.268,.064,dz-.004),.007)
	# Front hasp, brass hinge pin, keeper and hanging loop.
	_board("iron",Vector3(0,rim-.07,face+.01),Vector3(.156,.131,.035),.012)
	_board("iron",Vector3(0,rim+.089,face+.023),Vector3(.152,.068,.02),.008)
	_pin("stud",Vector3(-.063,rim+.067,face+.035),Vector3(.063,rim+.067,face+.035),.014)
	_board("iron",Vector3(0,rim-.016,face+.037),Vector3(.075,.174,.017),.008)
	_pin("stud",Vector3(0,rim-.063,face+.03),Vector3(0,rim-.063,face+.055),.021)
	for side in [-1,1]:
		_pin("iron",Vector3(side*.014,rim-.063,face+.045),Vector3(side*.032,rim-.125,face+.045),.008)
		_pin("iron",Vector3(side*.032,rim-.125,face+.045),Vector3(0,rim-.144,face+.045),.008)
