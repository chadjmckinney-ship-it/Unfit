extends RefCounted
# Starter structures only. Shared meshes and materials, with tree coordinates
# supplied by the placed piece so saved cabins have the same grain on reload.
const WOOD = preload("res://frontier_wood.gdshader")
const FINISHES = {
	"log_a":[0,"7a5c4c"], "log_b":[0,"846350"], "log_c":[0,"735544"],
	"pole":[1,"805d47"], "rafter":[1,"664836"], "ridge":[1,"735646"],
	"trim":[2,"684635"], "frame":[2,"76523c"], "sill":[2,"604131"],
	"clad":[2,"775744"], "clad_light":[2,"82624d"], "shade":[3,"443026"],
	"roof":[4,"544643"], "roof_light":[4,"635249"], "lining":[3,"3a2823"],
	"hip_x":[6,"55423d"], "hip_z":[7,"55423d"],
	"deck_oak":[5,"956e50"], "deck_honey":[5,"a27b5f"], "deck_heart":[5,"8a6349"],
	"oak":[5,"896044"], "honey":[5,"946e50"], "heart":[5,"79523e"], "peg":[5,"533728"]
}
var finishes = {}
var shapes = {}

func material(key):
	if not finishes.has(key):
		var mat = ShaderMaterial.new()
		mat.shader = WOOD
		mat.set_shader_parameter("kind", FINISHES[key][0])
		mat.set_shader_parameter("heart", Color(FINISHES[key][1]))
		if FINISHES[key][0] == 4: mat.set_shader_parameter("contrast",1.07)
		finishes[key] = mat
	return finishes[key]

func dress(node, key, number):
	node.material_override = material(key)
	node.set_instance_shader_parameter("timber_seed",float(number))
	return node

# Hand-cut arrises. Keep long faces flat with small variations in the bevel
# and tiny chips at the ends. Basis columns are length, thickness and depth.
func beam(parent, center, size, finish, number, turn = Vector3.ZERO, roof = false):
	var key = [size,roof]
	if not shapes.has(key):
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var half = size*.5
		var last = []
		var r = minf(.019,minf(half.y,half.z)*.30)
		var runs = 8 if roof else 5
		for i in runs+1:
			var x = lerpf(-half.x,half.x,float(i)/runs)
			var cut = r*(.89+.27*sin(i*3.8+size.z*48.))
			var h = half.y
			var d = half.z
			var section = []
			for yz in [Vector2(-h,-d+cut), Vector2(-h,d-cut), Vector2(-h+cut,d),
				Vector2(h-cut,d),Vector2(h,d-cut),Vector2(h,-d+cut),Vector2(h-cut,-d),Vector2(-h+cut,-d)]:
				var v = Vector3(x,yz.x,yz.y)
				if roof:
					v.y += .0035*sin(i*2.9+size.z*27.+yz.y*7.)
					if i==0 or i==runs: v.x += .009*sin(yz.y*25.+size.z*47.+i)
				section.append(v)
			for j in 8:
				var k = (j+1)%8
				if i>0:
					for p in [last[j],section[k],section[j],last[j],last[k],section[k]]: st.add_vertex(p)
				if i==0 or i==runs:
					st.add_vertex(Vector3(x,0,0))
					st.add_vertex(section[j] if i==runs else section[k])
					st.add_vertex(section[k] if i==runs else section[j])
			last = section
		st.generate_normals()
		st.index()
		shapes[key] = st.commit()
	var m = MeshInstance3D.new()
	m.mesh = shapes[key]
	parent.add_child(m)
	m.position = center
	m.rotation = turn
	return dress(m,finish,number)

func pin(b,parent,x,y,depth,number):
	for side in [-1.,1.]:
		var peg = b._pcyl(parent,Vector3(x,y,side*depth),.036,.039,.034,"wood_dark",9,Vector3(PI*.5,0,0))
		dress(peg,"rafter",number)

func frame(b, parent, door, preview):
	var seed = b._finish_seed(parent.position)
	var y = 2.214 if door else 2.016
	var leg = 2.126 if door else .884
	var base = 0. if door else 1.056
	var x = .565 if door else .531
	for side in [-1.,1.]:
		beam(parent,Vector3(side*x,base+leg*.5,0),Vector3(leg,.144,2.*(b.LOG_RADIUS+.012)),"frame",seed+side+7.,Vector3(0,0,PI*.5))
		pin(b,parent,side*x,y,b.LOG_RADIUS+.038,seed+side+10.)
	beam(parent,Vector3(0,y,0),Vector3(1.45 if door else 1.39,.182,2.*(b.LOG_RADIUS+.03)),"trim",seed+1.)
	if door: return
	beam(parent,Vector3(0,.985,0),Vector3(1.38,.144,2.*b.LOG_SILL),"trim",seed+2.)
	beam(parent,Vector3(0,1.5,0),Vector3(.93,.053,.092),"frame",seed+3.)
	beam(parent,Vector3(0,1.5,0),Vector3(.88,.057,.099),"frame",seed+4.,Vector3(0,0,PI*.5))
	if not preview:
		if not finishes.has("glass"):
			var glass = StandardMaterial3D.new()
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color = Color("433e39a4")
			glass.roughness = .18
			glass.metallic_specular = .49
			finishes.glass = glass
		var pane = b._pbox(parent,Vector3(0,1.50,0),Vector3(.95,.89,.018),"glass_warm")
		pane.material_override = finishes.glass

const BEAMS = ["beam","beam_half"]
const POSTS = ["pillar","pillar_half"]
const OVERHANG = .65
const PORCH_RUN = 1.65

func supports(b,parent,id):
	var seed = b._finish_seed(parent.position)
	if id in POSTS:
		var height = b.WALL_H * (.5 if id=="pillar_half" else 1.)
		var post = pole(b,parent,Vector3.UP*height*.5,b.LOG_RADIUS,height,Vector3.ZERO,"pole",seed)
		post.name = "Post"
		post.set_instance_shader_parameter("joinery",Vector4(height*.5,0,0,0))
		return
	var log_mesh = MeshInstance3D.new()
	log_mesh.name = "Header"
	parent.add_child(log_mesh)
	log_mesh.position.y = b.LOG_PITCH*.5
	log_mesh.rotation.z = PI*.5
	log_mesh.mesh = _header(b,id,0)
	log_mesh.set_instance_shader_parameter("cut_limits",Vector2(-1.,1.)*b.LOG_PITCH*.5)
	dress(log_mesh,"pole",seed)
	for side in [-1,1]:
		var pins = b.world.group(parent,Vector3.ZERO)
		pins.name = "PegL" if side<0 else "PegR"
		pin(b,pins,side*(_half_span(b,id)-.31),b.LOG_PITCH*.5,b.LOG_RADIUS+.006,seed+side)
		pins.visible = false

func _half_span(b,id):
	return b.GRID*(.5 if id=="beam" else .25)

# A beam is turned through 90 degrees. Local X is height and -Y is the
# run. Seat only the ends meeting a post, leaving all other cuts square.
func _header(b,id,mask):
	var key = id + "_seat_" + str(mask)
	if not shapes.has(key):
		var span = _half_span(b,id)
		var r = b.LOG_RADIUS
		var arrays = _cylinder(r,span*2.).surface_get_arrays(0)
		var points = arrays[Mesh.ARRAY_VERTEX]
		for i in points.size():
			var v = points[i]
			v.x = clampf(v.x,-b.LOG_PITCH*.5,b.LOG_PITCH*.5)
			if absf(v.y)>span-.001 and (mask & (1 if v.y>0. else 2)):
				# Leave a little wood inside the joint for irregular bark.
				var recess = maxf(0.,sqrt(maxf(0.,r*r-v.z*v.z))-.017)
				v.y -= signf(v.y)*recess
			points[i] = v
		arrays[Mesh.ARRAY_VERTEX] = points
		var mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		shapes[key] = mesh
	return shapes[key]

func fit_header(b,node,id,pos,axis,body=null):
	var span = _half_span(b,id)
	var mask = 0
	for post in b.pieces:
		if post.id not in POSTS: continue
		var delta = post.pos-pos
		var height = b.WALL_H*(.5 if post.id=="pillar_half" else 1.)
		if delta.y>b.JOINT_TOLERANCE or delta.y+height<b.LOG_PITCH-b.JOINT_TOLERANCE: continue
		delta.y = 0.
		if delta.distance_to(-axis*span)<b.JOINT_TOLERANCE: mask |= 1
		if delta.distance_to(axis*span)<b.JOINT_TOLERANCE: mask |= 2
	if node.get_meta("seat",-1)==mask: return
	node.get_node("Header").set_instance_shader_parameter("joinery",Vector4(span,float(mask&1),float((mask>>1)&1),1.))
	node.set_meta("seat",mask)
	node.get_node("Header").mesh = _header(b,id,mask)
	node.get_node("PegL").visible = (mask & 1)!=0
	node.get_node("PegR").visible = (mask & 2)!=0
	if body:
		var key = id + "_seat_" + str(mask)
		if not b.fitted_shapes.has(key):
			b.fitted_shapes[key] = b.SurfaceCollision.from_model(node)
		body.get_child(0).shape = b.fitted_shapes[key]

# Gables and roof panels share a 5:8 slope. The lip is measured in plan.
const ANGLE = atan2(1.25,2.0)
const RAFTERS = [-.75,-.25,.25,.75]
const EDGES = [-1.,-.733,-.413,-.13,.121,.45,.725,1.]

# Local X is up after rotation. Shape the bedding and frame cuts here so
# the preview, the finished model and SurfaceCollision share one profile.
func wall_log(b, parent, at, r, length, limits, tone):
	var key = Vector4(r, length, limits.x, limits.y)
	if not shapes.has(key):
		var arrays = _cylinder(r, length).surface_get_arrays(0)
		var vertices = arrays[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			vertices[i].x = clampf(vertices[i].x, limits.x, limits.y)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		shapes[key] = mesh
	var log_mesh = b.world.part(parent, shapes[key], at, Vector3.ONE, "ffffff")
	log_mesh.rotation.z = PI * .5
	log_mesh.set_instance_shader_parameter("cut_limits", limits)
	return dress(log_mesh, tone, 0.)

func _cylinder(r,length):
	var mesh_key = Vector2(r,length)
	if not shapes.has(mesh_key):
		var mesh = CylinderMesh.new()
		mesh.height = length
		mesh.top_radius = r
		mesh.bottom_radius = r
		mesh.radial_segments = 18 if r>.1 else 12
		mesh.rings = clampi(ceili(length/.34)-1,0,8)
		shapes[mesh_key] = mesh
	return shapes[mesh_key]

func pole(b,parent,at,r,length,turn,key,seed):
	var rod = b.world.part(parent,_cylinder(r,length),at,Vector3.ONE,"ffffff")
	rod.rotation = turn
	return dress(rod,key,seed)

func roof(b,parent,id):
	var seed = b._finish_seed(parent.position)
	if id in ["roof_outer","roof_inner"]:
		_corner(b,parent,id=="roof_inner",seed)
		return
	var porch = id=="roof_eave"
	var peaked = id=="roof_ridge"
	var run = PORCH_RUN if porch else (1. if peaked else 2.)
	var rise = run*(.5/1.05 if porch else .625)
	var angle = atan2(rise,run)
	var length = Vector2(run,rise).length()
	var lip = 0. if porch else OVERHANG/cos(angle)
	var span = length+lip
	var turn = Vector3(0,0,PI*.5)
	for side in ([-1.,1.] if peaked else [1.]):
		var center = Vector3(0,.42-rise*.5 if porch else rise*.5,run*.5 if porch else (side*.5 if peaked else 0.))
		var g = b.world.group(parent,center)
		g.rotation.x = side*angle
		var offset = side*lip*.5
		# The porch run includes the board tips. Tuck the high ends of
		# the rafters inside the ledger instead of through the wall.
		var trim = .095 if porch else 0.
		var lining = b._pbox(g,Vector3(0,-.036,offset-trim*.5),Vector3(2.,.06,span-.016-trim),"wood_dark")
		dress(lining,"lining",seed)
		for x in ([-.82,0.,.82] if porch else RAFTERS):
			pole(b,g,Vector3(x,-.109,offset+side*.02),.087,span+.08-trim*1.4,Vector3(PI*.5,0,0),"rafter",seed+3.*x)
		for i in 7:
			var width = EDGES[i+1]-EDGES[i]
			var x = EDGES[i]+width*.5
			var extra = .028+.026*sin(i*4.35+side)-trim
			var depth = .096+.013*cos(i*3.6)
			var key = "roof_light" if (i+seed)%3==0 else "roof"
			beam(g,Vector3(x,depth*.5-.014,offset+side*extra*.5),
				Vector3(span+extra,depth,width-.009),key,seed+i*2.73,Vector3(0,PI*.5,0),true)
		if not porch:
			pole(b,g,Vector3(0,.108,side*.08),.063,2.,turn,"ridge",seed)
	if porch:
		pole(b,parent,Vector3(0,.408,.04),.094,2.,turn,"ridge",seed)
		beam(parent,Vector3(0,.136,.064),Vector3(2.,.365,.16),"trim",seed+1.)
		pole(b,parent,Vector3(0,-.265,1.04),.104,2.,turn,"pole",seed+2.)
		for x in [-.82,.82]:
			beam(parent,Vector3(x,-.34,.173),Vector3(.955,.21,.166),"frame",seed+x,Vector3(0,0,PI*.5))
			var heel = Vector3(x,-.696,.165)
			var seat = Vector3(x,-.282,1.045)
			var brace = pole(b,parent,(heel+seat)*.5,.108,heel.distance_to(seat),Vector3(atan2(seat.z-heel.z,seat.y-heel.y),0,0),"pole",seed+x)
			brace.name = "KneeL" if x<0. else "KneeR"
			for tip in [heel.lerp(seat,.095),heel.lerp(seat,.918)]:
				pole(b,parent,tip,.036,.245,turn,"rafter",seed+x)
	else:
		var at = Vector3(0,.69,0) if peaked else Vector3(0,1.32,-1.)
		pole(b,parent,at,.113,2.,turn,"ridge",seed).name = "RidgePole"

# Split the two faces into parallel slabs clipped exactly to the diagonal.
# In a valley the high side is the square edge. On a hip it is the diagonal.
func _corner(b,parent,valley,seed):
	var limit = 1. if valley else 1.+OVERHANG
	var peak = Vector3(-1,1.25,-1)
	var toe = Vector3(limit,1.25-(limit+1.)*.625,limit)
	for mirror in [false,true]:
		var g = parent
		var bounds = EDGES.duplicate()
		if not valley:
			bounds.append(1.+OVERHANG*.5)
			bounds.append(limit)
		for i in bounds.size()-1:
			var l = bounds[i]
			var r = bounds[i+1]
			var border = [Vector2(l,-1),Vector2(r,-1),Vector2(r,r),Vector2(l,l)] if valley else [
				Vector2(l,l),Vector2(r,r),Vector2(r,limit),Vector2(l,limit)]
			var top = []
			for v in border:
				var pt = Vector3(v.x,.625*(1.-v.y),v.y)
				if mirror: pt = Vector3(pt.z,pt.y,pt.x)
				if not top.has(pt): top.append(pt)
			if mirror: top.reverse()
			var tris = []
			var low = Vector3.DOWN*.09
			var high = Vector3.UP*(.084+.009*sin(i*2.4))
			var middle = Vector3.ZERO
			for pt in top: middle += pt/top.size()
			for j in top.size():
				var a = top[j]
				var c = top[(j+1)%top.size()]
				var u = a.lerp(middle,.05)+high
				var v = c.lerp(middle,.05)+high
				var shoulder = high+Vector3.DOWN*.018
				tris.append([middle+high,u,v])
				tris.append([middle+low,c+low,a+low])
				for edge in [[a+shoulder,c+shoulder,v,u],[a+low,c+low,c+shoulder,a+shoulder]]:
					tris.append([edge[0],edge[1],edge[2]])
					tris.append([edge[0],edge[2],edge[3]])
			var slab = b._pmesh(g,tris,"wood_dark",true)
			dress(slab,"hip_x" if mirror else "hip_z",seed+i*3.7)
		var far = Vector3(-1,toe.y,limit) if not valley else Vector3(limit,1.25,-1.)
		var start = far if valley else peak
		var end = toe if valley else far
		if mirror:
			start = Vector3(start.z,start.y,start.x)
			end = Vector3(end.z,end.y,end.x)
		dress(b._prod(g,start+Vector3.DOWN*.12,end+Vector3.DOWN*.12,.067,"log_c"),"rafter",seed)
		if valley:
			dress(b._prod(g,peak+Vector3.UP*.07,start+Vector3.UP*.07,.106,"log_c"),"ridge",seed)
	if valley:
		b._prod(parent,peak+Vector3.UP*.078,toe+Vector3.UP*.078,.063,"alloy_mid")
	else:
		dress(b._prod(parent,peak+Vector3.UP*.083,toe+Vector3.UP*.083,.107,"log_c"),"ridge",seed)

func boards(b,parent,id):
	var seed = b._finish_seed(parent.position)
	var full = id in b.PLANK_WALLS
	var sign_x = -1 if id=="slope_wall" else (1 if id=="slope_wall_r" else 0)
	var back = []
	var group = parent
	if full:
		var height = b._plank_height(id)
		dress(b._pbox(parent,Vector3(0,height*.5,0),Vector3(2.,height,.123),"wood_dark"),"shade",seed)
		group = b.world.group(parent,Vector3.ZERO)
		group.name = "Boards"
	else:
		var apex = Vector3(sign_x,.625 if sign_x==0 else 1.25,-.06)
		b._add_prism(back,Vector3(-1,0,-.06),Vector3(1,0,-.06),apex,Vector3(0,0,.12))
		dress(b._pmesh(parent,back,"wood_dark",true),"shade",seed)
	for i in 7:
		var x = (i-3)*.26+sign_x*.06
		var h = b._plank_height(id) if full else (.625*(1.-(absf(x) if sign_x==0 else -x*sign_x)))
		var key = "clad" if i%3 else "clad_light"
		beam(group,Vector3(x,h*.5,0),Vector3(h,.248,.156),key,seed+2.87*i,Vector3(0,0,PI*.5))
	if full: return
	# Extend each slope past the gable. The pole is hidden by the builder
	# where paired slopes would otherwise place two caps on the same end.
	var split = sign_x!=0
	var run = (2. if split else 1.)+OVERHANG
	var length = run/cos(ANGLE)
	for side in ([-sign_x] if split else [-1,1]):
		var center = Vector3(sign_x+side*run*.5,(1.25 if split else .625)-run*.3125,.32)
		var g = b.world.group(parent,center)
		g.rotation.z = -side*ANGLE
		beam(g,Vector3(0,.034,0),Vector3(length,.10,.66),"roof",seed,Vector3.ZERO,true)
		beam(g,Vector3(0,-.045,.303),Vector3(length+.01,.14,.069),"frame",seed+1.)
		for x in ([-.98*side,-.05*side,.99*side] if split else [-.46*side,.46*side]):
			pole(b,g,Vector3(x,-.097,.015),.087,.698,Vector3(PI*.5,0,0),"rafter",seed+x)
		var batten = side*(.08-OVERHANG*.5/cos(ANGLE))
		pole(b,g,Vector3(batten,.108,.005),.063,.65,Vector3(PI*.5,0,0),"ridge",seed)
	var rp = b.world.group(parent,Vector3.ZERO)
	rp.name = "RidgePole"
	pole(b,rp,Vector3(sign_x,1.32 if split else .69,.34),.113,.68,Vector3(PI*.5,0,0),"ridge",seed)

# The sill and alternating ends can change as adjacent pieces come and go.
# Exclude them from the common wall mesh and reuse a local shape per pattern.
func fit_wall(b,body,id):
	var wall = body.get_parent()
	if not b.fitted_shapes.has(id):
		for key in ["EndL","EndR"]: wall.get_node(key).visible = false
		b.fitted_shapes[id] = b.SurfaceCollision.from_model(wall)
		for key in ["EndL","EndR"]: wall.get_node(key).visible = true
	b.SurfaceCollision.attach(body,b.fitted_shapes[id])
	var sill = "base_" + id
	if not b.fitted_shapes.has(sill):
		b.fitted_shapes[sill] = b.SurfaceCollision.from_model(wall.get_node("Sill"))
	var base = b.SurfaceCollision.attach(body,b.fitted_shapes[sill])
	base.name = "Sill"
	base.disabled = true
	for key in ["EndL","EndR"]:
		var col = CollisionShape3D.new()
		col.name = key
		body.add_child(col)

func fit_ends(b,rec,ends,side):
	var col = rec.body.get_node("EndL" if side==0 else "EndR")
	var mask = 0
	for i in ends.get_child_count():
		if ends.get_child(i).visible: mask |= 1 << i
	var key = "tail_%d_%d" % [side,mask]
	if col.get_meta("pattern","")==key: return
	col.set_meta("pattern",key)
	if mask==0:
		col.shape = null
		return
	if not b.fitted_shapes.has(key):
		b.fitted_shapes[key] = b.SurfaceCollision.from_model(ends)
	col.shape = b.fitted_shapes[key]
