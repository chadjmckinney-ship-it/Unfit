extends SceneTree
# godot --headless --path . --script art/bake_bodd.gd
# Ship one portable scene for Play.cmd. No editor import or runtime GLB parsing.
const SOURCE="res://models/characters/Bodd_20261227_animate.glb"
const OUT="res://models/bodd.scn"

func _initialize(): bake.call_deferred()

func bake():
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var err=doc.append_from_file(ProjectSettings.globalize_path(SOURCE),state)
 if err!=OK:
  push_error(error_string(err))
  quit(err)
  return
 var actor=doc.generate_scene(state)
 root.add_child(actor)
 var body=actor.find_children("*","MeshInstance3D",true,false)[0]
 var rig=actor.find_children("*","Skeleton3D",true,false)[0]
 var player=actor.get_node("AnimationPlayer")
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 body.name="BoddMesh"
 body.extra_cull_margin=.45
 var mat=body.mesh.surface_get_material(0)
 mat.metallic_specular=.26
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 var textures={}
 for prop in ["albedo_texture","normal_texture","roughness_texture","metallic_texture"]:
  var tex=mat.get(prop)
  if not tex: continue
  if textures.has(tex):
   mat.set(prop,textures[tex])
   continue
  var im=tex.get_image().duplicate()
  im.convert(Image.FORMAT_RGB8)
  im.generate_mipmaps()
  im.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC)
  textures[tex]=ImageTexture.create_from_image(im)
  mat.set(prop,textures[tex])
 for name in ["Idle_11","Look_Around_Dumbfounded"]:
  ground_clip(body,rig,player,name)
 player.get_animation("Idle_11").loop_mode=Animation.LOOP_LINEAR
 player.stop()
 rig.reset_bone_poses()
 var packed=PackedScene.new()
 err=packed.pack(actor)
 if err==OK: err=ResourceSaver.save(packed,OUT,ResourceSaver.FLAG_COMPRESS)
 print("Bodd ",error_string(err)," ",player.get_animation_list())
 actor.free()
 quit(err)

# Retain the weight shifts in each clip but pin the lower boot to the floor.
# Measure the skinned soles once at bake time, before changing any keys.
func ground_clip(body,rig,player,name):
 var clip=player.get_animation(name)
 var hip=clip.find_track("Armature/Skeleton3D:mixamorig_Hips",Animation.TYPE_POSITION_3D)
 assert(hip>=0)
 var skin=body.skin
 var arrays=body.mesh.surface_get_arrays(0)
 var points=arrays[Mesh.ARRAY_VERTEX]
 var bones=arrays[Mesh.ARRAY_BONES]
 var weights=arrays[Mesh.ARRAY_WEIGHTS]
 var sole=PackedInt32Array()
 for i in points.size():
  if points[i].y<.12: sole.append(i)
 var roots=PackedVector3Array()
 var frames=roundi(clip.length*30.)
 player.play(name)
 for frame in frames+1:
  player.seek(clip.length*frame/frames,true)
  player.advance(0.)
  rig.force_update_all_bone_transforms()
  var poses=[]
  for j in skin.get_bind_count():
   poses.append(rig.get_bone_global_pose(skin.get_bind_bone(j))*skin.get_bind_pose(j))
  var floor_y=INF
  for i in sole:
   var y=0.
   for j in 4:
    var k=i*4+j
    if weights[k]>0.: y+=(poses[bones[k]]*points[i]).y*weights[k]
   floor_y=minf(floor_y,y)
  var pelvis=rig.get_bone_pose_position(rig.find_bone("mixamorig_Hips"))
  roots.append(pelvis-Vector3.UP*floor_y)
 for i in roots.size():
  clip.position_track_insert_key(hip,clip.length*i/frames,roots[i])
 print(name," grounded ",frames+1," frames")
