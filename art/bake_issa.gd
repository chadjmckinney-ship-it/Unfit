extends SceneTree
# Bake the rig, skin and portrait atlas into one resource for direct Play.cmd launches.
func _init():
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://art/issa.tmp"))
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 var points=PackedVector3Array()
 var normals=PackedVector3Array()
 var colors=PackedColorArray()
 var uv=PackedVector2Array()
 var tags=PackedVector2Array()
 for i in data.p.size():
  var p=data.p[i]
  var n=data.n[i]
  var c=data.c[i]
  var u=data.u[i]
  points.append(Vector3(p[0],p[1],p[2]))
  normals.append(Vector3(n[0],n[1],n[2]).normalized())
  colors.append(Color(c[0],c[1],c[2]))
  uv.append(Vector2(u[0],u[1]))
  tags.append(Vector2(u[2],u[3]))
 a[Mesh.ARRAY_VERTEX]=points
 a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_COLOR]=colors
 a[Mesh.ARRAY_TEX_UV]=uv
 a[Mesh.ARRAY_TEX_UV2]=tags
 a[Mesh.ARRAY_BONES]=PackedInt32Array(data.b)
 a[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array(data.w)
 a[Mesh.ARRAY_INDEX]=PackedInt32Array(data.i)
 var im=ImporterMesh.new()
 im.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
 var shapes=[]
 for pair in 2:
  im.add_blend_shape("BlinkUpper" if pair else "BlinkPrimary")
  # Godot stores unit normals. Start from the full rest pose so blinking
  # cannot change the lighting on the rest of the body.
  var closed=points.duplicate()
  var closed_normals=normals.duplicate()
  for lid in data.blinks[pair]:
   var start=int(lid[0])
   for i in lid[1].size():
    var d=lid[1][i]
    closed[start+i]+=Vector3(d[0],d[1],d[2])
    var n=lid[2][i]
    closed_normals[start+i]=(normals[start+i]+Vector3(n[0],n[1],n[2])).normalized()
  var shape=[]
  shape.resize(Mesh.ARRAY_MAX)
  shape[Mesh.ARRAY_VERTEX]=closed
  shape[Mesh.ARRAY_NORMAL]=closed_normals
  shapes.append(shape)
 im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,shapes)
 im.generate_lods(60.,25.,[])
 var model=im.get_mesh()
 assert(model.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED)
 model.set_meta("bones",data.bones)
 var atlas=Image.load_from_file("res://art/issa_head.png").get_region(Rect2i(0,0,1024,887))
 atlas.convert(Image.FORMAT_RGB8)
 atlas.generate_mipmaps()
 model.set_meta("portrait",ImageTexture.create_from_image(atlas))
 var err=ResourceSaver.save(model,"res://models/issa.res",ResourceSaver.FLAG_COMPRESS)
 print("Issa ",points.size()," vertices, ",im.get_surface_lod_count(0)," LODs, ",error_string(err))
 quit(err)
