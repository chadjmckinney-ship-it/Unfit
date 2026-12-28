extends SceneTree
# Packs what art/escape_pod.py and art/escape_pod_skin.py made into models/escape_pod_12.res,
# models/escape_pod_07.res and the skin both wear, models/escape_pod_skin.res.
# Run: godot --headless --path . -s art/bake_escape_pod.gd -- <folder>
var f
func floats(n): return f.get_buffer(n*4).to_float32_array()
func three(n):
 var raw=floats(n*3)
 var out=PackedVector3Array()
 for i in n: out.append(Vector3(raw[i*3],raw[i*3+1],raw[i*3+2]))
 return out
func two(n):
 var raw=floats(n*2)
 var out=PackedVector2Array()
 for i in n: out.append(Vector2(raw[i*2],raw[i*2+1]))
 return out
func size_of(path): return "%.1f MB"%(FileAccess.get_file_as_bytes(path).size()/1048576.)
func _init():
 var from=OS.get_cmdline_user_args()[0]
 for name in ["07"]:
  f=FileAccess.open("%s/escape_pod_%s.bin"%[from,name],FileAccess.READ)
  var d=JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
  var n=int(d.points)
  var a=[]
  a.resize(Mesh.ARRAY_MAX)
  a[Mesh.ARRAY_VERTEX]=three(n)
  a[Mesh.ARRAY_NORMAL]=three(n)
  a[Mesh.ARRAY_TANGENT]=floats(n*4)
  a[Mesh.ARRAY_TEX_UV]=two(n)
  # Tint at half strength, and how open each point is to the light
  var c=floats(n*4)
  var C=PackedColorArray()
  for i in n: C.append(Color(c[i*4]*.5,c[i*4+1]*.5,c[i*4+2]*.5,c[i*4+3]))
  a[Mesh.ARRAY_COLOR]=C
  var kind=floats(n)
  var K=PackedVector2Array()
  for i in n: K.append(Vector2(kind[i],0))
  a[Mesh.ARRAY_TEX_UV2]=K
  a[Mesh.ARRAY_INDEX]=f.get_buffer(int(d.corners)*4).to_int32_array()
  var solid=three(int(d.solid))
  var im=ImporterMesh.new()
  im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a)
  im.generate_lods(50.,25.,[])
  var mesh=im.get_mesh()
  mesh.set_meta("beacon",Vector3(d.beacon[0],d.beacon[1],d.beacon[2]))
  mesh.set_meta("number",Vector4(d.number[0],d.number[1],d.number[2],d.number[3]))
  # Walking and hitting use a lighter copy of the same surface, without the lit works inside
  var heavy=solid.size()/3
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for q in solid: st.add_vertex(q)
  st.index()
  st.generate_normals()
  var b=st.commit_to_arrays()
  b[Mesh.ARRAY_NORMAL]=null
  var light=ImporterMesh.new()
  light.add_surface(Mesh.PRIMITIVE_TRIANGLES,b)
  light.generate_lods(60.,60.,[])
  for i in light.get_surface_lod_count(0):
   var index=light.get_surface_lod_indices(0,i)
   print("SOLID ",name," step ",i," faces ",index.size()/3," error ",light.get_surface_lod_size(0,i))
   if light.get_surface_lod_size(0,i)>.02: break
   solid=PackedVector3Array()
   for q in index: solid.append(b[Mesh.ARRAY_VERTEX][q])
  mesh.set_meta("solid",solid)
  var steps=[]
  for i in im.get_surface_lod_count(0): steps.append(im.get_surface_lod_indices(0,i).size()/3)
  # Earth the wreck threw up. It wears the game's own ground
  if d.extra>0:
   var m=int(d.extra)
   var e=[]
   e.resize(Mesh.ARRAY_MAX)
   e[Mesh.ARRAY_VERTEX]=three(m)
   e[Mesh.ARRAY_NORMAL]=three(m)
   var open_=floats(m)
   var tone=PackedColorArray()
   var soil=PackedVector2Array()
   var rock=PackedVector2Array()
   for i in m:
    var k=lerpf(.45,1.,smoothstep(.1,.8,open_[i]))
    tone.append(Color(.42*k,.33*k,.27*k))
    soil.append(Vector2(1.,0.))
    rock.append(Vector2(0.,.0))
   e[Mesh.ARRAY_COLOR]=tone
   e[Mesh.ARRAY_TEX_UV]=soil
   e[Mesh.ARRAY_TEX_UV2]=rock
   var heap=ArrayMesh.new()
   heap.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,e)
   mesh.set_meta("earth",heap)
  var path="res://models/escape_pod_%s.res"%name
  print("BAKED ",name," ",ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)," triangles ",a[Mesh.ARRAY_INDEX].size()/3," lods ",steps," solid ",heavy," to ",solid.size()/3," ",size_of(path))
 var out=Resource.new()
 var picture=func(part):
  var im=Image.new()
  im.load_png_from_buffer(FileAccess.get_file_as_bytes("%s/escape_pod_%s.png"%[from,part]))
  im.generate_mipmaps()
  im.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC)
  return im
 # Kept as pictures: a texture comes out empty when saved without a screen
 var parts={"paint":"c","relief":"r","harm":"h","number":"n0"}
 for part in parts: out.set_meta(part,picture.call(parts[part]))
 print("BAKED skin ",ResourceSaver.save(out,"res://models/escape_pod_skin.res",ResourceSaver.FLAG_COMPRESS)," ",size_of("res://models/escape_pod_skin.res"))
 quit()
