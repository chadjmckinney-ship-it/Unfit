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
		for pair in [["oak","wall_log_a"], ["honey","wall_log_b"], ["heart","wall_log_c"], ["peg","wood_dark"],
				["walnut","outpost_timber"], ["plank","outpost_plank_a"], ["warm","outpost_plank_b"], ["trim","outpost_trim"]]:
			var mat = builder.pbr_mats[pair[1]].duplicate()
			mat.set_shader_parameter("furniture_uv", true)
			finishes[pair[0]] = mat
		finishes.iron = _finish("413c39", .72, .62)
		finishes.plate = builder.pbr_mats.hull_slate
		finishes.band = builder.pbr_mats.hull_iron
		finishes.rivet = _finish("b9a282", .64, .48)
		finishes.stud = _finish("a77a47", .59, .57)
		finishes.seam = _finish("482a20", .92)
		finishes.hide = _finish("955235", .89)
		var texture = builder._make_noise_tex(.22, 1.0, 57)
		finishes.hide.albedo_texture = texture
		finishes.hide.uv1_scale = Vector3(2.5, 2.5, 2.5)
		finishes.hide.uv1_triplanar = true
		finishes.cord = finishes.hide.duplicate()
		finishes.cord.albedo_color = Color("dfb376")
		finishes.cord.uv1_scale = Vector3(11.,11.,11.)
	# Bounded variation for repeated rooms. Keep each run facing the same
	# direction even when a player flips a floor by half a turn.
	var variant = builder._finish_seed(parent.position) % 8 if id == "floor" else 0
	var key_id = "floor%d" % variant if id == "floor" else id
	if not meshes.has(key_id):
		seed_index = 0
		match id:
			"floor": _floor(variant)
			"stairs": _stairs(builder.GRID, builder.WALL_H)
			"table": _table()
			"chair": _chair()
			"bed", "outpost_bed": preload("res://cabin_beds.gd").new().build(self, id == "outpost_bed")
			"chest": _chest(size)
			"large_chest": _chest(size, true)
			"outpost_cabinet": _cabinet()
			"log_rack": _frontier_rack()
			"stone_pile": _frontier_pile()
			"outpost_rack", "outpost_bin": _bulk_frame(size, id == "outpost_bin")
		var mesh = ArrayMesh.new()
		for key in surfaces:
			var st = surfaces[key]
			var finish = key
			if id == "large_chest":
				finish = {"oak":"plank","honey":"warm","heart":"walnut","iron":"band","stud":"rivet"}.get(key,key)
			if (id in ["floor","stairs"] and key!="seam") or (id=="bed" and key in ["oak","honey","heart","peg"]):
				st.set_material(builder.frontier.material(key))
			else:
				st.set_material(finishes[finish])
			st.index()
			st.commit(mesh)
		meshes[key_id] = mesh
		surfaces.clear()
	var instance = MeshInstance3D.new()
	instance.mesh = meshes[key_id]
	if id in builder.BED_IDS:
		preload("res://cabin_beds.gd").fit(instance,id)
	elif id == "floor":
		var axis = parent.basis.x
		if (axis.z if builder._log_axis_is_z(axis) else axis.x) < 0.:
			instance.rotation.y = PI
		instance.name = "Floorboards"
	elif id == "stairs":
		instance.name = "Treads"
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

# The first box is the continuous deck. Each rim is half a beam so
# adjoining panels build up a single full-width bearing at the joint.
const JOISTS = [-.34, .34]
const ROWS = [-1., -.736, -.428, -.172, .123, .426, .692, 1.]

func floor_parts():
	var parts = [[Vector3(0,-.036,0),Vector3(2.,.072,2.)]]
	for side in [-1,1]:
		parts.append([Vector3(.955*side,-.16,0),Vector3(.09,.176,2.)])
		parts.append([Vector3(0,-.15,.955*side),Vector3(1.82,.156,.09)])
	for x in JOISTS:
		parts.append([Vector3(x,-.156,0),Vector3(.142,.168,1.82)])
	return parts

func _floor(variant):
	# A dark tongue closes the narrow seams on both faces against light.
	_board("seam", Vector3(0,-.036,0), Vector3(1.996,.022,1.996), .002)
	for i in ROWS.size()-1:
		var left = -1.
		var cuts = [1.]
		if i % 2 == 1:
			cuts.push_front(JOISTS[(i / 2 + variant) % 2])
		for right in cuts:
			# Interrupted rows run flush through the panel edge with matching
			# grain. The others end at the rim, breaking the square tile outline.
			var run = i % 2 == 1
			var tone = (i + (0 if run else variant)) % 5
			var key = ["oak","honey","oak","heart","honey"][tone]
			var grain = i * 2.384 + (0. if run else variant * 1.13)
			_plank("deck_"+key, left, right, ROWS[i], ROWS[i+1], grain, run)
			left = right
	for part in floor_parts().slice(1):
		_board("peg",part[0],part[1],.013)
	# Peg through the lap at each bearing. Recess the shank in the beam.
	for x in [-.955,-.34,.34,.955]:
		for side in [-1,1]:
			var foot = Vector3(x,-.248 if absf(x)>.9 else -.228,side*.954)
			_pin("oak",foot+Vector3.UP*.024,foot+Vector3.DOWN*.005,.021)

func _plank(key, left, right, front, back, grain, run):
	var st = _surface(key)
	var mid = (front+back)*.5
	var previous = []
	var start = run and left == -1.
	var uv_offset = (1. if start else -1.) if run else 0.
	var finish = run and right == 1.
	var xs = [left,lerpf(left,right,.33),lerpf(left,right,.69),right]
	if not start: xs.insert(1,left+.006)
	if not finish: xs.insert(xs.size()-1,right-.006)
	for x in xs:
		var edge = (x == left and not start) or (x == right and not finish)
		var cut = .004 if edge else 0.
		var bevel = .005 + .0017*sin(grain*7. + x*PI*2.)
		var a = front + .001
		var b = back - .001
		var top = -cut
		var base = -.072 + cut
		var ring = [Vector3(x,base,a+bevel),Vector3(x,base,b-bevel),
			Vector3(x,base+bevel,b),Vector3(x,top-bevel,b),Vector3(x,top,b-bevel),
			Vector3(x,top,a+bevel),Vector3(x,top-bevel,a),Vector3(x,base+bevel,a)]
		for j in 8:
			var k = (j+1)%8
			if not previous.is_empty():
				_facet(st,previous[j],ring[k],ring[j],grain,mid,uv_offset)
				_facet(st,previous[j],previous[k],ring[k],grain,mid,uv_offset)
			if x == left or x == right:
				var c = Vector3(x,-.036,mid)
				_facet(st,c,ring[j] if x==right else ring[k],ring[k] if x==right else ring[j],grain,mid,uv_offset)
		previous = ring

func _facet(st,a,b,c,grain,mid,uv_offset):
	st.set_normal((c-a).cross(b-a).normalized())
	st.set_uv2(Vector2(grain,0.))
	for p in [a,b,c]:
		st.set_uv(Vector2(p.z-mid+.72*p.y,p.x+uv_offset))
		st.add_vertex(p)

func _stairs(span, height):
	var count = 9
	var pitch = span/count
	var rise = height/(count+1)
	var thick = .128
	for i in count:
		var y = (i+1)*rise
		var z = span*.5 - (i+.5)*pitch
		var front = z + pitch*.5 + (.035 if i>0 else 0.)
		var back = z - pitch*.5 - (.015 if i<count-1 else -.05)
		var depth = front - back
		var centre = (front + back)*.5
		var tone = ["honey","oak","oak","heart","oak"][i%5]
		_board(tone,Vector3(0,y-thick*.5,centre),Vector3(1.96,thick,depth),.016)
		for side in [-1,1]:
			var pin = Vector3(side*.788,y,z)
			_pin("peg",pin-Vector3.UP*.015,pin+Vector3.UP*.0015,.018)
	# Cut the shoulders out of each diagonal support, leaving a horizontal
	# seat under every tread and a plumb face against the landing.
	for side in [-1,1]:
		_stringer(side*.788,count,pitch,rise,thick)
	# A short ledger ties the tops of both stringers into the floor rim.
	_board("peg",Vector3(0,height-.227,-span*.5+.025),Vector3(1.80,.31,.05),.006)
	for side in [-1,1]:
		var pin = Vector3(.788*side,height-.154,-span*.5+.05)
		_pin("oak",pin-Vector3.BACK*.02,pin+Vector3.BACK*.004,.022)

func _stringer(x,count,pitch,rise,thick):
	var st = _surface("peg")
	var slope = Vector2(-pitch,rise).normalized()
	var seed = Vector2(6.21 if x<0 else 8.72,0.)
	var half = .088
	var start = count*pitch*.5
	var profile = [Vector2(start,0.)]
	for i in count:
		var y = (i+1)*rise-thick
		profile.append(Vector2(start-i*pitch,y))
		profile.append(Vector2(start-(i+1)*pitch,y))
	profile.append(Vector2(-start,count*rise-thick-.268))
	profile.append(Vector2(start-pitch*(1.+.268/rise-thick/rise),0.))
	var indices = Geometry2D.triangulate_polygon(PackedVector2Array(profile))
	for side in [-1,1]:
		for i in range(0,indices.size(),3):
			for k in ([0,1,2] if side>0 else [0,2,1]):
				var p = profile[indices[i+k]]
				st.set_normal(Vector3.RIGHT*side)
				st.set_uv2(seed)
				st.set_uv(Vector2(p.cross(slope),p.dot(slope)))
				st.add_vertex(Vector3(x+side*half,p.y,p.x))
	for i in profile.size():
		var a = profile[i]
		var b = profile[(i+1)%profile.size()]
		var n = Vector3(0,a.x-b.x,b.y-a.y).normalized()
		for k in [0,2,1,2,3,1]:
			var p = a if k<2 else b
			var offset = -half if k%2==0 else half
			st.set_normal(n)
			st.set_uv2(seed)
			st.set_uv(Vector2(offset,p.dot(slope)))
			st.add_vertex(Vector3(x+offset,p.y,p.x))

func _bolt(x, y, z):
	var tip = Vector3(x,y,z)
	_pin("rivet",tip-Vector3.BACK*signf(z)*.002,tip+Vector3.BACK*signf(z)*.009,.013,8)

# Shared split collars wrap around the outside of the timber posts.
func _post(x, z, height):
	_board("walnut",Vector3(x,height*.5,z),Vector3(.125,height,.125),.012)
	for y in [.138,height-.11]:
		_board("plate",Vector3(x,y,z),Vector3(.144,.146,.144),.008)
		for dy in [-.039,.039]:
			_bolt(x,y+dy,z+signf(z)*.072)
			var edge = Vector3(x+signf(x)*.071,y+dy,z)
			_pin("rivet",edge,edge+Vector3.RIGHT*signf(x)*.01,.013,8)

func _cabinet():
	_board("seam",Vector3(0,1.,-.01),Vector3(1.17,1.78,.557))
	_board("trim",Vector3(0,1.97,0),Vector3(1.4,.10,.76),.015)
	_board("walnut",Vector3(0,1.886,0),Vector3(1.33,.071,.69))
	_board("walnut",Vector3(0,.14,0),Vector3(1.32,.122,.66))
	_board("trim",Vector3(0,.522,.298),Vector3(1.12,.063,.068))
	for i in 8:
		_board("plank" if i%2 else "warm",Vector3((i-3.5)*.143,1.,-.306),Vector3(.14,1.76,.055))
	for side in [-1,1]:
		var x = side*.272
		for end in [-1,1]:
			_post(side*.605,end*.276,1.92)
		for i in 4:
			_board("plank" if i%2 else "warm",Vector3(side*.615,1.02,(i-1.5)*.108),Vector3(.063,1.674,.105))
		for y in [.24,1.02,1.8]:
			_board("walnut",Vector3(side*.642,y,0),Vector3(.041,.081,.434))
		# Two lower drawers and framed pantry doors with raked reed louvers.
		_board("warm",Vector3(x,.348,.299),Vector3(.531,.272,.068),.011)
		_board("band",Vector3(x,.356,.339),Vector3(.227,.074,.016))
		for dx in [-.078,.078]:
			_pin("rivet",Vector3(x+dx,.358,.34),Vector3(x+dx,.358,.374),.017)
		_pin("band",Vector3(x-.08,.358,.368),Vector3(x+.08,.358,.368),.013)
		for i in 4:
			_board(["plank","warm","trim","plank"][i],Vector3(x+(i-1.5)*.098,.942,.294),Vector3(.095,.625,.057))
		for i in 8:
			_board("trim" if i%3 else "warm",Vector3(x,1.36+i*.054,.307),Vector3(.398,.053,.036),.004,Vector3(-.51,0,0))
		for dx in [-.229,.229]:
			_board("walnut",Vector3(x+dx,1.201,.304),Vector3(.072,1.272,.07))
		for y in [.606,1.282,1.8]:
			_board("walnut",Vector3(x,y,.304),Vector3(.398,.08,.07))
		for y in [.704,1.698]:
			_board("plate",Vector3(side*.449,y,.343),Vector3(.265,.072,.025))
			_pin("band",Vector3(side*.545,y-.055,.355),Vector3(side*.545,y+.055,.355),.022)
			for dx in [.342,.49]: _bolt(side*dx,y,.356)
		_board("band",Vector3(side*.091,1.096,.335),Vector3(.092,.278,.02))
		for y in [.993,1.199]:
			_pin("rivet",Vector3(side*.091,y,.342),Vector3(side*.091,y,.369),.018)
		_pin("plate",Vector3(side*.091,.99,.366),Vector3(side*.091,1.202,.366),.014)

# Frontier cradle, hewn skids, mortised rails and crossed end braces.
func _frontier_rack():
	for i in 7:
		_board(["heart","oak","honey"][i%3],Vector3(0,.173,(i-3)*.122),Vector3(1.668,.074,.118),.008)
	for side in [-1,1]:
		var x = side*.852
		var z = side*.399
		_board("heart",Vector3(0,.088,z),Vector3(1.781,.109,.128),.015)
		_board("oak",Vector3(0,.285,z),Vector3(1.72,.145,.091),.014)
		_board("honey",Vector3(0,.358,z),Vector3(1.626,.027,.097),.008)
		_board("heart",Vector3(x,.096,0),Vector3(.125,.145,.864),.016)
		_board("oak",Vector3(x,.936,0),Vector3(.097,.104,.831),.014)
		for end in [-1,1]:
			var post = Vector3(x,0,end*.399)
			_board("oak" if side==end else "honey",post+Vector3.UP*.53,Vector3(.113,1.06,.113),.016,Vector3.ZERO,1.08)
			_board("heart",post+Vector3.UP*.089,Vector3(.131,.071,.13),.012)
			for y in [.275,.932]:
				_pin("peg",post+Vector3(0,y,end*.054),post+Vector3(0,y,end*.072),.022,9)
				_pin("peg",post+Vector3(.053*side,y,0),post+Vector3(.071*side,y,0),.021,9)
			_lashing(post+Vector3.UP*.183, .063)
			_lashing(post+Vector3.UP*.843, .059)
			_board("honey" if end>0 else "heart",Vector3(x+side*end*.027,.56,0),Vector3(.047,.961,.081),.008,Vector3(end*.808,0,0))
		_pin("peg",Vector3(x,.56,0),Vector3(side*.921,.56,0),.018)

func _frontier_pile():
	# Low front and back rails leave room to reach in. The taller ends
	# carry the thrust of the heap down to the two runners.
	for i in 8:
		_board(["heart","oak","honey"][i%3],Vector3(0,.146,(i-3.5)*.13),Vector3(1.37,.068,.126),.007)
	for side in [-1,1]:
		var x = side*.69
		var z = side*.533
		_board("heart",Vector3(x,.056,0),Vector3(.152,.112,1.20),.016)
		_board("heart",Vector3(0,.091,z),Vector3(1.475,.103,.128),.013)
		_board("oak",Vector3(0,.208,z),Vector3(1.39,.14,.084),.011)
		_board("honey",Vector3(0,.346,z),Vector3(1.39,.126,.088),.011)
		_board("heart",Vector3(0,.414,z),Vector3(1.32,.034,.103),.008)
		for i in 3:
			_board(["heart","oak","honey"][i],Vector3(x-side*.029,.221+i*.144,0),Vector3(.075,.139,1.073),.012)
		_board("oak",Vector3(x,.608,0),Vector3(.123,.067,1.08),.012)
		for end in [-1,1]:
			var post = Vector3(x,0,end*.533)
			_board("oak" if side==end else "honey",post+Vector3.UP*.384,Vector3(.119,.744,.119),.016,Vector3.ZERO,1.09)
			_lashing(post+Vector3.UP*.15,.063)
			_lashing(post+Vector3.UP*.672,.060)
			for y in [.224,.357]:
				_pin("peg",post+Vector3(0,y,end*.053),post+Vector3(0,y,end*.073),.021,9)
			_pin("peg",post+Vector3(side*.052,.602,0),post+Vector3(side*.072,.602,0),.019,9)
			# Short knees on the retaining planks and a pair of crossed end braces.
			_board("oak",Vector3(side*.509,.275,end*.589),Vector3(.318,.073,.049),.008,Vector3(0,0,side*.77))
			for offset in [-1,1]:
				var p = Vector3(side*(.509+offset*.086),.275+offset*.083,end*.607)
				_pin("peg",p,p+Vector3(0,0,end*.016),.014,8)
			_board("honey" if end>0 else "heart",Vector3(side*(.733+end*.018),.364,0),Vector3(.036,.998,.076),.007,Vector3(end*1.175,0,0))
		_pin("peg",Vector3(x,.364,0),Vector3(side*.779,.364,0),.018)

func _lashing(center, radius):
	# Three courses of cord around the eased corners, finished with a tuck.
	var points = []
	for i in 4:
		var a = i*PI*.5
		var corner = Vector3(cos(a+PI*.25),0,sin(a+PI*.25))*(radius-.012)*sqrt(2.)
		for j in 3:
			var angle = a+j*PI*.25
			points.append(corner+Vector3(cos(angle),0,sin(angle))*.018)
	for i in points.size():
		for winding in [-1,0,1]:
			var p = center+Vector3.UP*(winding*.018)
			var a = points[i]
			var b = points[(i+1)%points.size()]
			var extension = (b-a).normalized()*.002
			_pin("cord",p+a-extension,p+b+extension,.010,7)
	var tie = center+Vector3.BACK*signf(center.z)*(radius+.018)
	_pin("cord",tie+Vector3(-.023,-.029,0),tie+Vector3(.011,.029,0),.011,8)
	_pin("cord",tie+Vector3(-.005,-.03,0),tie+Vector3(.026,.028,0),.01,8)

func _bulk_frame(size, bin):
	var x = size.x*.5-.087
	var z = size.z*.5-.088
	var h = size.y
	for i in 6:
		_board("plank" if i%2 else "warm",Vector3(0,.164,(i-2.5)*size.z/6.),Vector3(size.x-.19,.082,size.z/6.-.006))
	for side in [-1,1]:
		_board("walnut",Vector3(0,.071,side*z),Vector3(x*2,.11,.13))
		_board("walnut",Vector3(side*x,.12,0),Vector3(.122,.164,z*2))
		for end in [-1,1]:
			_post(side*x,end*z,h)
		_board("warm",Vector3(side*x,h-.054,0),Vector3(.131,.104,z*2),.01)
		if bin:
			for i in 3:
				_board("plank" if i%2 else "warm",Vector3(side*x,.317+i*.259,0),Vector3(.095,.199,2*z-.12))
			for i in (2 if side>0 else 3):
				_board("warm" if i%2 else "plank",Vector3(0,.311+i*.249,side*z),Vector3(x*2-.119,.174,.091))
			_board("trim",Vector3(0,.704 if side>0 else 1.028,side*z),Vector3(2*x-.12,.068,.106))
			for dx in [-.524,.524]:
				_board("band",Vector3(dx,.394,side*(z+.055)),Vector3(.084,.665,.021))
				for y in [.107,.311,.56,.703]: _bolt(dx,y,side*(z+.066))
		else:
			var span = 2*z-.12
			var rise = h-.314
			_board("warm",Vector3(side*x,h*.5+.046,0),Vector3(.086,Vector2(span,rise).length(),.114),.008,Vector3(atan2(span,rise),0,0))
			_board("band",Vector3(side*x,.725,0),Vector3(.067,.104,span))
			_board("trim",Vector3(0,.185,side*(z+.054)),Vector3(2*x-.126,.094,.048))
			for dx in [-.608,.608]: _bolt(dx,.185,side*(z+.078))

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

func _chest(size, reinforced = false):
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
		var drop = .128 if reinforced else .08
		var gauge = .021 if reinforced else .012
		if reinforced:
			_board("plate",Vector3(side*(x-.049),y,0),Vector3(.019,.165,.36),.008)
			for end in [-1,1]:
				for level in [.143, rim+.074]:
					var height = .137 if level>rim else .184
					var cx = side*(x-.125)
					_board("plate",Vector3(cx,level,end*(face+.025)),Vector3(.203,height,.022))
					_board("plate",Vector3(side*(x-.023),level,end*(face-.064)),Vector3(.022,height,.19))
					for dx in [-.07,.07]:
						_bolt(cx+dx,level,end*(face+.036))
					for dz in [.032,.128]:
						_pin("rivet",Vector3(side*(x-.014),level,end*(face-dz)),Vector3(side*(x-.004),level,end*(face-dz)),.013)
		_board("iron",Vector3(side*(x-.045),y,0),Vector3(.023,.087,.278))
		for end in [-1,1]:
			_pin("stud",Vector3(side*(x-.05),y,end*.102),Vector3(grip,y,end*.102),.021)
			_pin("iron",Vector3(grip,y,end*.102),Vector3(grip,y-drop,end*.076),gauge)
		_pin("iron",Vector3(grip,y-drop,-.083),Vector3(grip,y-drop,.083),gauge+.001)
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
	if reinforced:
		_board("plate",Vector3(0,rim-.075,face+.005),Vector3(.316,.205,.022),.009)
		for side in [-1,1]:
			_board("band",Vector3(side*.132,rim-.074,face+.028),Vector3(.043,.202,.029))
			for level in [rim-.14,rim-.016]: _bolt(side*.132,level,face+.042)
			_board("plate",Vector3(side*strap,rim*.53,face+.026),Vector3(.108,.108,.017),.006,Vector3(0,0,PI*.25))
			_bolt(side*strap,rim*.53,face+.035)
	_board("iron",Vector3(0,rim-.07,face+.01),Vector3(.156,.131,.035),.012)
	_board("iron",Vector3(0,rim+.089,face+.023),Vector3(.152,.068,.02),.008)
	_pin("stud",Vector3(-.063,rim+.067,face+.035),Vector3(.063,rim+.067,face+.035),.014)
	_board("iron",Vector3(0,rim-.016,face+.037),Vector3(.075,.174,.017),.008)
	_pin("stud",Vector3(0,rim-.063,face+.03),Vector3(0,rim-.063,face+.055),.021)
	for side in [-1,1]:
		_pin("iron",Vector3(side*.014,rim-.063,face+.045),Vector3(side*.032,rim-.125,face+.045),.008)
		_pin("iron",Vector3(side*.032,rim-.125,face+.045),Vector3(0,rim-.144,face+.045),.008)
