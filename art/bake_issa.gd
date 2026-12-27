extends SceneTree
# Pack both skinned surfaces, the portrait and motion tracks for direct Play.cmd launches.
func texture(key, channels):
 var img=Image.new()
 var err=img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/issa_"+key+".tmp"))
 assert(err==OK)
 if channels==1:
  # glTF packs roughness into green.
  img=Image.create_from_data(img.get_width(),img.get_height(),false,Image.FORMAT_R8,green(img))
 else:
  img.convert(Image.FORMAT_RGB8)
 img.generate_mipmaps()
 return img

func green(img):
 img.convert(Image.FORMAT_RGB8)
 var bytes=img.get_data()
 var channel=PackedByteArray()
 channel.resize(img.get_width()*img.get_height())
 for i in channel.size(): channel[i]=bytes[i*3+1]
 return channel

func bake_coat(data):
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 var points=PackedVector3Array()
 var normals=PackedVector3Array()
 var tex=PackedVector2Array()
 for i in data.p.size():
  points.append(vec(data.p[i]))
  normals.append(vec(data.n[i]).normalized())
  tex.append(Vector2(data.uv[i][0],data.uv[i][1]))
 a[Mesh.ARRAY_VERTEX]=points
 a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_TEX_UV]=tex
 a[Mesh.ARRAY_TANGENT]=PackedFloat32Array(data.tan)
 a[Mesh.ARRAY_BONES]=PackedInt32Array(data.b)
 a[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array(data.w)
 a[Mesh.ARRAY_INDEX]=PackedInt32Array(data.i)
 var im=ImporterMesh.new()
 im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a)
 im.generate_lods(60.,25.,[])
 var coat=im.get_mesh()
 coat.set_meta("albedo",texture("color",3))
 coat.set_meta("normal",texture("normal",3))
 coat.set_meta("roughness",texture("rough",1))
 return coat

func vec(v): return Vector3(v[0],v[1],v[2])

func bake_clips(clips):
 var library={}
 for name in clips:
  var clip=clips[name]
  var roots=PackedVector3Array()
  var frames=[]
  for i in clip.root.size():
   roots.append(vec(clip.root[i]))
   var frame=[]
   for q in clip.rot[i]:
    frame.append(Quaternion(q[0],q[1],q[2],q[3]).normalized())
   frames.append(frame)
  library[name]={"roots":roots,"frames":frames}
 return library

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
 model.set_meta("portrait",atlas)
 model.set_meta("coat",bake_coat(data.costume))
 model.set_meta("clips",bake_clips(data.clips))
 model.set_meta("curls",data.curls)
 var err=ResourceSaver.save(model,"res://models/issa.res",ResourceSaver.FLAG_COMPRESS)
 print("Issa ",points.size()," vertices, ",im.get_surface_lod_count(0)," LODs, ",error_string(err))
 quit(err)
