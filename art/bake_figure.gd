extends SceneTree
# The figure on the pack screen, posed once out of his own model: godot --headless -s art/bake_figure.gd -- <folder>
# Saves models/figure.res, and in the folder what art/wear/tailor.py cuts clothes on: titan.raw and bones.json.
# Keep the stand-alone hand rig and the source character untouched.
const SOURCE="res://models/characters/Meshy_AI_Titan_Physique_20261227_animate.glb"

# Pose the actual skinned model once for the stationary fitting room.
# Keep the original joints for the knuckles, then bring elbows in and wrists forward.
func stance(rig,skin,src):
 var pose=[]
 for i in skin.get_bind_count():
  var k=skin.get_bind_bone(i)
  assert(k>=0)
  var n=rig.get_bone_name(k)
  var frame=Transform3D.IDENTITY
  if "Arm" in n or "Hand" in n:
   var s=1. if "Left" in n else -1.
   var anchor=Vector3(.215*s,1.484,-.045)
   var turn=Basis(Vector3.BACK,-s*.38)
   frame=Transform3D(turn,anchor-turn*anchor)
   if "ForeArm" in n or "Hand" in n:
    anchor=Vector3(.364*s,1.269,-.045)
    turn=Basis(Vector3.RIGHT,-.16)
    frame=frame*Transform3D(turn,anchor-turn*anchor)
   if "Hand" in n:
    anchor=Vector3(.527*s,1.054,.007)
    turn=Basis(Vector3.UP,s*.24)*Basis(Vector3.BACK,-s*.19)
    frame=frame*Transform3D(turn,anchor-turn*anchor)
    if not n.ends_with("Hand") and "Thumb" not in n:
     var digit=int(n.right(1))
     for j in digit:
      anchor=rig.get_bone_global_rest(k-digit+1+j).origin
      turn=Basis(Vector3(-.53*s,0.,.85).normalized(),-s*[.37,.54,.34][j])
      frame=frame*Transform3D(turn,anchor-turn*anchor)
  pose.append(frame)
 var points=src[Mesh.ARRAY_VERTEX]
 var normals=src[Mesh.ARRAY_NORMAL]
 var tangent=src[Mesh.ARRAY_TANGENT]
 var ids=src[Mesh.ARRAY_BONES]
 var weights=src[Mesh.ARRAY_WEIGHTS]
 for i in points.size():
  var pos=Vector3.ZERO
  var norm=Vector3.ZERO
  var t=Vector3.ZERO
  for j in 4:
   var w=weights[4*i+j]
   if w==0.: continue
   var f=pose[ids[4*i+j]]
   pos+=f*points[i]*w
   norm+=f.basis*normals[i]*w
   t+=f.basis*Vector3(tangent[i*4],tangent[i*4+1],tangent[i*4+2])*w
  points[i]=pos
  normals[i]=norm.normalized()
  t=t.normalized()
  for k in 3: tangent[i*4+k]=t[k]
 src[Mesh.ARRAY_VERTEX]=points
 src[Mesh.ARRAY_NORMAL]=normals
 src[Mesh.ARRAY_TANGENT]=tangent

func _init():
 var to=OS.get_cmdline_user_args()[0]
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var err=doc.append_from_file(ProjectSettings.globalize_path(SOURCE),state)
 if err!=OK:
  quit(err)
  return
 var actor=doc.generate_scene(state)
 var rig=actor.find_children("*","Skeleton3D",true,false)[0]
 var body=actor.find_children("*","MeshInstance3D",true,false)[0]
 var src=body.mesh.surface_get_arrays(0)
 stance(rig,body.skin,src)
 var names=[]
 for i in body.skin.get_bind_count(): names.append(rig.get_bone_name(body.skin.get_bind_bone(i)))
 var f=FileAccess.open(to.path_join("bones.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"names":names,"bones":Array(src[Mesh.ARRAY_BONES]),"weights":Array(src[Mesh.ARRAY_WEIGHTS])}))
 src[Mesh.ARRAY_BONES]=null
 src[Mesh.ARRAY_WEIGHTS]=null
 var figure=ArrayMesh.new()
 figure.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,src)
 var a=figure.surface_get_arrays(0)
 f=FileAccess.open(to.path_join("titan.raw"),FileAccess.WRITE)
 f.store_32(a[0].size())
 f.store_32(a[Mesh.ARRAY_INDEX].size())
 for part in [a[0],a[1],a[Mesh.ARRAY_TEX_UV],a[Mesh.ARRAY_INDEX]]: f.store_buffer(part.to_byte_array())
 var skin=[]
 var mat=body.mesh.surface_get_material(0)
 for key in ["albedo","normal"]:
  var im=mat.get(key+"_texture").get_image()
  im.convert(Image.FORMAT_RGB8)
  im.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
  im.generate_mipmaps()
  im.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC)
  skin.append(im)
 figure.set_meta("skin",skin)
 actor.free()
 err=ResourceSaver.save(figure,"res://models/figure.res",ResourceSaver.FLAG_COMPRESS)
 print("figure ",error_string(err))
 quit(err)
