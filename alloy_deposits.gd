extends RefCounted

# A separate stream and stable slot per candidate keep the crop and tree rolls intact.
var meshes=[]
var ore_mat

func scatter(w,id,at,tile):
 tile.deposits=[]
 var forest=false
 for f in tile.cover:
  if f.x>.25:
   forest=true
   break
 if not forest: return
 var rng=RandomNumberGenerator.new()
 rng.seed=hash(Vector3i(id.x,id.y,w.cap.seed^0x67af1))
 var site=w.lookup(id)
 for i in 12:
  var q=Vector2((i%4-1.5)*41.,(i/4-1)*54.)+Vector2(rng.randf_range(-16.,16.),rng.randf_range(-22.,22.))
  var p=at+q
  var scale=rng.randf_range(.81,1.23)
  var angle=rng.randf()*TAU
  var variant=rng.randi_range(0,2)
  if w.layout.on_pass(p,10.,840.) or (site and site.p.distance_to(p)<27.): continue
  var uv=(q+Vector2.ONE*w.HALF)/w.STEP
  var k=roundi(uv.y)*(w.CELLS+1)+roundi(uv.x)
  if tile.water[k]>.06 or w.index_at(p)!=1: continue
  if tile.blocks.any(func(b):return Vector2(b.x,b.z).distance_to(q)<b.y+2.): continue
  var h=w.tile_height(tile.verts,q)
  var pos=Vector3(p.x,h,p.y)
  if tile.crops.any(func(c):return c.pos.distance_squared_to(pos)<6.): continue
  if absf(w.tile_height(tile.verts,q+Vector2.RIGHT)-h)+absf(w.tile_height(tile.verts,q+Vector2.UP)-h)>.55: continue
  if meshes.is_empty(): bake()
  var body=StaticBody3D.new()
  body.transform=Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*scale),Vector3(q.x,h,q.y))
  body.collision_mask=0
  var visual=MeshInstance3D.new()
  visual.mesh=meshes[variant]
  visual.visibility_range_end=155.
  body.add_child(visual)
  var col=CollisionShape3D.new()
  col.shape=w.w.surface_shape(visual.mesh)
  body.add_child(col)
  var item={"key":w.code(id)+"/ore"+str(i),"kind":"ore","id":"alloy_ore","amount":6,"bonus":0,
   "pos":pos,"body":body,"block":Vector3(q.x,1.16*scale,q.y),"duration":3.,"taken":false}
  body.set_meta("harvestable",item)
  tile.node.add_child(body)
  tile.deposits.append(item)
  if w.cap.picked.has(item.key): set_mined(w,item,true)
  else: tile.blocks.append(item.block)

func set_mined(w,item,taken):
 if item.taken==taken: return
 var tile=w.tiles[w.cell(Vector2(item.pos.x,item.pos.z))]
 if taken: tile.blocks.erase(item.block)
 else: tile.blocks.append(item.block)
 w.chunks_built+=1
 item.taken=taken
 item.body.visible=not taken
 item.body.collision_layer=0 if taken else 1

func bake():
 ore_mat=ShaderMaterial.new()
 ore_mat.shader=preload("res://alloy_ore.gdshader")
 for variant in 3:
  var rng=RandomNumberGenerator.new()
  rng.seed=739+variant
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.set_smooth_group(-1)
  for i in 7:
   var angle=i*2.4
   var center=Vector3.ZERO if i==0 else Vector3(cos(angle)*.78,0.,sin(angle)*.61)
   var size=Vector3(.82,1.15,.72) if i==0 else Vector3(.4,.68,.38)*rng.randf_range(.67,1.12)
   var last=[]
   for row in 5:
    var ring=[]
    for j in 8:
     var a=j*PI*.25+rng.randf_range(-.13,.13)
     var r=[.77,1.,.81,.53,.0][row]*rng.randf_range(.86,1.09)
     var y=[-.36,.16,.57,.88,1.][row]+rng.randf_range(-.07,.07)
     var v=Vector3(cos(a)*r+.16*y,y,sin(a)*r)
     if row==4: v=Vector3(.19,1.,-.06)
     ring.append(center+v*size)
    if row>0:
     for j in 8:
      for pt in [last[j-1],last[j],ring[j]]: st.add_vertex(pt)
      if row<4:
       for pt in [last[j-1],ring[j],ring[j-1]]: st.add_vertex(pt)
    last=ring
  st.generate_normals()
  st.set_material(ore_mat)
  meshes.append(st.commit())
