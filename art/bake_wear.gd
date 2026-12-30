extends SceneTree
# Packs what art/wear/tailor.py made into models/wear_<id>.res: godot --headless -s art/bake_wear.gd -- <folder> <id>...
func _init():
 var args=OS.get_cmdline_user_args()
 for id in args.slice(1):
  var f=FileAccess.open(args[0].path_join(id+".wear"),FileAccess.READ)
  var n=f.get_32()
  var corners=f.get_32()
  var three=func():
   var raw=f.get_buffer(n*12).to_float32_array()
   var out=PackedVector3Array()
   for i in n: out.append(Vector3(raw[i*3],raw[i*3+1],raw[i*3+2]))
   return out
  var a=[]
  a.resize(Mesh.ARRAY_MAX)
  a[Mesh.ARRAY_VERTEX]=three.call()
  a[Mesh.ARRAY_NORMAL]=three.call()
  var raw=f.get_buffer(n*8).to_float32_array()
  var uv=PackedVector2Array()
  for i in n: uv.append(Vector2(raw[i*2],raw[i*2+1]))
  a[Mesh.ARRAY_TEX_UV]=uv
  a[Mesh.ARRAY_INDEX]=f.get_buffer(corners*4).to_int32_array()
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  var skin=[]
  for part in ["c","r"]:
   var im=Image.load_from_file(args[0].path_join("%s_%s.png"%[id,part]))
   im.generate_mipmaps()
   im.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC)
   skin.append(im)
  mesh.set_meta("skin",skin)
  print(id," ",error_string(ResourceSaver.save(mesh,"res://models/wear_"+id+".res",ResourceSaver.FLAG_COMPRESS)))
 quit()
