extends SceneTree
# Turns art/<name>.json into models/<name>.res, with simpler versions for distance.
# Run:  godot --headless --path . -s art/bake.gd -- grimmaw
func _init():
 for name in OS.get_cmdline_user_args():
  var d=JSON.parse_string(FileAccess.get_file_as_string("res://art/"+name+".json"))
  var a=[]
  a.resize(Mesh.ARRAY_MAX)
  var P=PackedVector3Array()
  var N=PackedVector3Array()
  var C=PackedColorArray()
  var U=PackedVector2Array()
  var n=d.p.size()/3
  var keep={}
  for i in d.bones.size(): keep[i]=d.bones[i][0] in ["head","jawl","jawr"] or d.bones[i][0].right(1) in ["3","4"]
  for i in n:
   P.append(Vector3(d.p[i*3],d.p[i*3+1],d.p[i*3+2]))
   N.append(Vector3(d.n[i*3],d.n[i*3+1],d.n[i*3+2]).normalized())
   var c=Color(d.c[i*3],d.c[i*3+1],d.c[i*3+2])
   C.append(Color(sqrt(c.r),sqrt(c.g),sqrt(c.b),d.a[i]))
   var off=0.
   for j in 4: if not keep[int(d.b[i*4+j])]: off+=d.w[i*4+j]
   # Hair and spines count double: they go with the hide. V marks the blaze down the face.
   var v=P[i]
   var blaze=1. if d.b[i*4]==3 and d.e[i]==0 and absf(v.x)<.06 and v.y>1.12 and v.z>-1.44 and v.z<-.85 and N[i].y>.2 else 0.
   U.append(Vector2(smoothstep(.4,.6,off)*(1.+d.e[i]),blaze))
  a[Mesh.ARRAY_VERTEX]=P
  a[Mesh.ARRAY_NORMAL]=N
  a[Mesh.ARRAY_COLOR]=C
  a[Mesh.ARRAY_TEX_UV]=U
  a[Mesh.ARRAY_BONES]=PackedInt32Array(d.b)
  a[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array(d.w)
  a[Mesh.ARRAY_INDEX]=PackedInt32Array(d.i)
  var im=ImporterMesh.new()
  im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a)
  im.generate_lods(60.,25.,[])
  var mesh=im.get_mesh()
  mesh.set_meta("bones",d.bones)
  print("BAKED ",name," ",ResourceSaver.save(mesh,"res://models/"+name+".res",ResourceSaver.FLAG_COMPRESS)," lods ",im.get_surface_lod_count(0))
 quit()
