extends SceneTree
# Run after art/capwood_fauna.py. Single surface, one skeletal draw per animal.
func _init():
 var kinds=OS.get_cmdline_user_args()
 if kinds.is_empty(): kinds=PackedStringArray(["lanternback","cinderling","ambermaw","drape","hushcap"])
 for kind in kinds:
  if not bake(kind):
   push_error("Cannot bake "+kind)
   quit(1)
   return
 quit()

func bake(kind):
 var d=JSON.parse_string(FileAccess.get_file_as_string("res://art/"+kind+".tmp"))
 if not d: return false
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 var p=PackedVector3Array()
 var n=PackedVector3Array()
 var c=PackedColorArray()
 var rest=PackedFloat32Array()
 var uv=PackedVector2Array()
 # Which way each point faced at rest, so skin wraps on from three sides
 var faced=PackedByteArray()
 for j in range(0,d.p.size(),3):
  var v=Vector3(d.p[j],d.p[j+1],d.p[j+2])
  p.append(v)
  n.append(Vector3(d.n[j],d.n[j+1],d.n[j+2]).normalized())
  c.append(Color(d.c[j],d.c[j+1],d.c[j+2],d.uv[j+1]))
  rest.append_array([v.x,v.y,v.z,d.uv[j+2]])
  for k in [n[-1].x,n[-1].y,n[-1].z,1.]: faced.append(int(round(clampf(k*.5+.5,0.,1.)*255.)))
  uv.append(Vector2.from_angle(d.uv[j]))
 a[Mesh.ARRAY_VERTEX]=p
 a[Mesh.ARRAY_NORMAL]=n
 a[Mesh.ARRAY_COLOR]=c
 a[Mesh.ARRAY_TEX_UV]=uv
 a[Mesh.ARRAY_CUSTOM0]=rest
 a[Mesh.ARRAY_CUSTOM1]=faced
 a[Mesh.ARRAY_BONES]=PackedInt32Array(d.b)
 a[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array(d.w)
 a[Mesh.ARRAY_INDEX]=PackedInt32Array(d.i)
 var im=ImporterMesh.new()
 im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},null,kind,(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
 im.generate_lods(60.,25.,[])
 var mesh=im.get_mesh()
 mesh.set_meta("bones",d.bones)
 mesh.set_meta("lod_count",im.get_surface_lod_count(0))
 print(kind," ",p.size()," vertices, ",im.get_surface_lod_count(0)," LODs ",mesh.get_aabb())
 return ResourceSaver.save(mesh,"res://models/"+kind+".res",ResourceSaver.FLAG_COMPRESS)==OK
