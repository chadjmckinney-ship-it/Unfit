extends SceneTree

func _init():
 var d=JSON.parse_string(FileAccess.get_file_as_string("res://art/leviathan.tmp"))
 var v=PackedVector3Array()
 var normals=PackedVector3Array()
 var colors=PackedColorArray()
 for i in d.a.size():
  var j=i*3
  v.append(Vector3(d.p[j],d.p[j+1],d.p[j+2]))
  normals.append(Vector3(d.n[j],d.n[j+1],d.n[j+2]).normalized())
  colors.append(Color(d.a[i],d.a[i],d.a[i]))
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=v
 a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_COLOR]=colors
 a[Mesh.ARRAY_INDEX]=PackedInt32Array(d.f)
 var lod=ImporterMesh.new()
 lod.add_surface(Mesh.PRIMITIVE_TRIANGLES,a)
 lod.generate_lods(60.,25.,[])
 var mesh=lod.get_mesh()
 print("Leviathan skull ",v.size()," vertices, ",lod.get_surface_lod_count(0)," LODs")
 quit(ResourceSaver.save(mesh,"res://models/leviathan_skull.res",ResourceSaver.FLAG_COMPRESS))
