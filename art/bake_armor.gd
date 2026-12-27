extends SceneTree
# python art/cinder_armor.py <scratch>, then godot --headless -s art/bake_armor.gd -- <scratch>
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
 var path=OS.get_cmdline_user_args()[0]
 var kits=Resource.new()
 var shields=Resource.new()
 for id in JSON.parse_string(FileAccess.get_file_as_string(path.path_join("armor.json"))):
  var f=FileAccess.open(path.path_join(id+".bin"),FileAccess.READ)
  var n=f.get_32()
  var data=f.get_buffer(n*40).to_float32_array()
  var pos=PackedVector3Array()
  var normal=PackedVector3Array()
  var colors=PackedColorArray()
  for k in range(0,n*10,10):
   pos.append(Vector3(data[k],data[k+1],data[k+2]))
   normal.append(Vector3(data[k+3],data[k+4],data[k+5]).normalized())
   colors.append(Color(data[k+6],data[k+7],data[k+8],data[k+9]))
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=pos
  arrays[Mesh.ARRAY_NORMAL]=normal
  arrays[Mesh.ARRAY_COLOR]=colors
  arrays[Mesh.ARRAY_INDEX]=f.get_buffer(f.get_length()-f.get_position()).to_int32_array()
  var obj=ArrayMesh.new()
  obj.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  var target=shields if id in ["canopy_buckler","amber_shield"] else kits
  target.set_meta(id,obj)
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var err=doc.append_from_file(ProjectSettings.globalize_path(SOURCE),state)
 if err!=OK:
  quit(err)
  return
 var actor=doc.generate_scene(state)
 var body=actor.find_children("*","MeshInstance3D",true,false)[0]
 var src=body.mesh.surface_get_arrays(0)
 stance(actor.find_children("*","Skeleton3D",true,false)[0],body.skin,src)
 var base=ArrayMesh.new()
 src[Mesh.ARRAY_BONES]=null
 src[Mesh.ARRAY_WEIGHTS]=null
 base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,src)
 kits.set_meta("titan",base)
 var mat=body.mesh.surface_get_material(0)
 for key in ["albedo","normal"]:
  var im=mat.get(key+"_texture").get_image()
  im.convert(Image.FORMAT_RGB8)
  im.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
  im.generate_mipmaps()
  im.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC)
  kits.set_meta(key,im)
 actor.free()
 for pair in [[kits,"cinder_armor"],[shields,"cinder_shields"]]:
  err=ResourceSaver.save(pair[0],"res://models/"+pair[1]+".res",ResourceSaver.FLAG_COMPRESS)
  print(pair[1]," ",error_string(err))
  if err!=OK: break
 quit(err)
