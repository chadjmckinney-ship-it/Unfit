extends SceneTree
# Turns art/arms.json into models/arms.res: one mesh per part, each surface named by its material.
# Run:  godot --headless --path . -s art/bake_arms.gd
func _init():
 # Weapon art uses the same vertex format and material indices as the gloves.
 var asked=OS.get_cmdline_user_args()
 var name_tag="cinder_weapons" if "--weapons" in asked else "iron_weapons" if "--iron" in asked else ("capwood_sling" if "--sling" in asked else "arms")
 var source="res://art/arms.json" if name_tag=="arms" else asked[1]
 var all=JSON.parse_string(FileAccess.get_file_as_string(source))
 var out=Resource.new()
 var parts={}
 for part in all:
  var im=ArrayMesh.new()
  for kind in all[part]:
   var d=all[part][kind]
   var a=[]
   a.resize(Mesh.ARRAY_MAX)
   var P=PackedVector3Array()
   var N=PackedVector3Array()
   var C=PackedColorArray()
   var U=PackedVector2Array()
   var V=PackedVector2Array()
   for i in d.p.size()/3:
    P.append(Vector3(d.p[i*3],d.p[i*3+1],d.p[i*3+2]))
    N.append(Vector3(d.n[i*3],d.n[i*3+1],d.n[i*3+2]).normalized())
    C.append(Color(sqrt(d.c[i*3]),sqrt(d.c[i*3+1]),sqrt(d.c[i*3+2])))
    U.append(Vector2(d.u[i*4],d.u[i*4+1]))
    V.append(Vector2(d.u[i*4+2],d.u[i*4+3]))
   a[Mesh.ARRAY_VERTEX]=P
   a[Mesh.ARRAY_NORMAL]=N
   a[Mesh.ARRAY_COLOR]=C
   a[Mesh.ARRAY_TEX_UV]=U
   a[Mesh.ARRAY_TEX_UV2]=V
   a[Mesh.ARRAY_INDEX]=PackedInt32Array(d.i)
   im.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
   im.surface_set_name(im.get_surface_count()-1,kind)
  parts[part]=im
 out.set_meta("parts",parts)
 print("BAKED ",name_tag," ",ResourceSaver.save(out,"res://models/%s.res"%name_tag,ResourceSaver.FLAG_COMPRESS)," ",parts.keys())
 quit()
