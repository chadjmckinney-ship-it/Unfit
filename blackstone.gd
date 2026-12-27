extends RefCounted

# Volcanic columns use an independent random stream, after the ore rolls.
var meshes=[]
var material=ShaderMaterial.new()

func setup(w):
 material.shader=preload("res://blackstone.gdshader")
 if DisplayServer.get_name()!="headless": material.set_shader_parameter("strata",w.relief_texture())
 for i in 3: meshes.append(outcrop(i))

func outcrop(variant):
 var rng=RandomNumberGenerator.new()
 rng.seed=14249+variant*919
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 # Tilted hexagonal basalt with chipped shoulders and uneven fracture planes.
 for i in 8:
  var angle=i*2.4
  var center=Vector3(cos(angle),0,sin(angle))*(.47*sqrt(float(i)))
  var h=(1.5-.14*i)*rng.randf_range(.85,1.18)
  var r=rng.randf_range(.38,.53)
  var lean=Vector3(.21,0,-.13)*h
  var rim=[]
  for j in 6:
   var a=j*TAU/6.+angle
   rim.append(Vector3(cos(a),0,sin(a))*r*rng.randf_range(.84,1.12))
  var last=[]
  for ring in 4:
   var edge=[]
   var y=[-.51,.13,h-.09,h][ring]
   for v in rim:
    var point=center+lean*y+v*[1.09,1.,.92,.73][ring]
    point.y=y+v.x*.23-v.z*.17+rng.randf_range(-.045,.045)
    edge.append(point)
   if ring>0:
    for j in 6:
     for v in [last[j-1],last[j],edge[j],last[j-1],edge[j],edge[j-1]]: st.add_vertex(v)
   last=edge
  for j in 6:
   for v in [last[j-1],last[j],center+lean*h+Vector3.UP*h]: st.add_vertex(v)
 st.generate_normals()
 st.set_material(material)
 return st.commit()

func scatter(w,id,at,tile):
 tile.blackstone=[]
 var forest=false
 for f in tile.cover:
  if f.x>.25:
   forest=true
   break
 if not forest: return
 var rng=RandomNumberGenerator.new()
 rng.seed=hash(Vector3i(id.x,id.y,w.cap.seed^0x371ad))
 var site=w.lookup(id)
 for i in 16:
  var q=Vector2(i%4-1.5,i/4-1.5)*40.+Vector2(rng.randf_range(-16.,16.),rng.randf_range(-16.,16.))
  var p=at+q
  var scale=rng.randf_range(.78,1.21)
  var angle=rng.randf()*TAU
  var variant=rng.randi_range(0,2)
  if w.layout.on_pass(p,10.,840.) or (site and site.p.distance_to(p)<27.): continue
  var uv=(q+Vector2.ONE*w.HALF)/w.STEP
  var k=roundi(uv.y)*(w.CELLS+1)+roundi(uv.x)
  if tile.water[k]>.06 or w.index_at(p)!=1: continue
  if tile.blocks.any(func(b): return Vector2(b.x,b.z).distance_to(q)<b.y+2.6): continue
  var h=w.tile_height(tile.verts,q)
  var pos=Vector3(p.x,h,p.y)
  if tile.crops.any(func(c):return c.pos.distance_squared_to(pos)<8.): continue
  if tile.deposits.any(func(c):return c.pos.distance_squared_to(pos)<16.): continue
  if absf(w.tile_height(tile.verts,q+Vector2.RIGHT)-h)+absf(w.tile_height(tile.verts,q+Vector2.UP)-h)>.49: continue
  var key=w.code(id)+"/basalt"+str(i)
  # Older settlements may already occupy a new deposit's footprint.
  var body=StaticBody3D.new()
  body.transform=Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*scale),Vector3(q.x,h,q.y))
  body.collision_mask=0
  var visual=MeshInstance3D.new()
  visual.mesh=meshes[variant]
  visual.visibility_range_end=155.
  body.add_child(visual)
  w.w.SurfaceCollision.attach(body,w.w.surface_shape(visual.mesh))
  var item={"key":key,"kind":"blackstone","id":"blackstone","amount":6,"bonus":2,
   "pos":pos,"body":body,"block":Vector3(q.x,1.61*scale,q.y),"duration":2.4,"taken":false}
  body.set_meta("harvestable",item)
  tile.node.add_child(body)
  tile.blackstone.append(item)
  tile.blocks.append(item.block)
