extends SceneTree
# godot --headless --path . --script art/bake_seven.gd
# art/seven/*.py clean the Meshy model and write seven.glb. This ships one scene.
const OUT="res://models/seven.scn"

func _initialize(): bake.call_deferred()

func bake():
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var source=OS.get_cmdline_user_args()[0]
 var err=doc.append_from_file(source,state)
 if err!=OK:
  push_error(error_string(err))
  quit(err)
  return
 var actor=doc.generate_scene(state)
 root.add_child(actor)
 actor.name="SevenModel"
 var parts=actor.find_children("*","MeshInstance3D",true,false)
 var skirt=parts.filter(func(m): return m.find_blend_shape_by_name("drape0")>=0)[0]
 var player=actor.find_children("*","AnimationPlayer",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var done={}
 var mats=[]
 for part in parts:
  part.extra_cull_margin=.45
  for i in part.mesh.get_surface_count():
   mats.append(part.mesh.surface_get_material(i))
   print("surface ",part.name," ",mats[-1].resource_name," ",part.mesh.surface_get_array_len(i))
 for mat in mats:
  mat.metallic_specular=.24
  mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  for prop in ["albedo_texture","normal_texture","roughness_texture","metallic_texture"]:
   var tex=mat.get(prop)
   if not tex: continue
   if not done.has(tex):
    var im=tex.get_image().duplicate()
    if im.is_compressed(): im.decompress()
    im.convert(Image.FORMAT_RGB8)
    im.generate_mipmaps()
    im.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC)
    done[tex]=ImageTexture.create_from_image(im)
   mat.set(prop,done[tex])
 for clip in ["Idle_3","Idle_4","Idle_7","Walking","Walking_Woman","Running","Flirty_Strut","Listening_Gesture","Talking","Sit_Cross_Legged","Sit_Cross_Legged_on_Floor","Work","Sleep"]:
  player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
 # A bone that never leaves its rest gets no track, and would keep whatever the last clip did to it.
 var bones=actor.find_children("*","Skeleton3D",true,false)[0]
 var used={}
 for clip in player.get_animation_list():
  var anim=player.get_animation(clip)
  for i in anim.get_track_count(): used[[anim.track_get_path(i),anim.track_get_type(i)]]=true
 for clip in player.get_animation_list():
  var anim=player.get_animation(clip)
  var filled=0
  for want in used:
   if anim.find_track(want[0],want[1])>=0: continue
   var rest=bones.get_bone_rest(bones.find_bone(want[0].get_concatenated_subnames()))
   var track=anim.add_track(want[1])
   anim.track_set_path(track,want[0])
   match want[1]:
    Animation.TYPE_ROTATION_3D: anim.rotation_track_insert_key(track,0.,rest.basis.get_rotation_quaternion())
    Animation.TYPE_POSITION_3D: anim.position_track_insert_key(track,0.,rest.origin)
    Animation.TYPE_SCALE_3D: anim.scale_track_insert_key(track,0.,rest.basis.get_scale())
   filled+=1
  if filled: print("rest tracks ",clip," ",filled)
 # The skirt lies over her thighs: art/seven/drape.py wrote how far each shape goes, clip by clip.
 var drape=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[1]))
 var home=player.get_node(player.root_node).get_path_to(skirt)
 for clip in player.get_animation_list():
  var anim=player.get_animation(clip)
  var keys=drape[clip]
  for i in keys.w[0].size():
   var track=anim.add_track(Animation.TYPE_BLEND_SHAPE)
   anim.track_set_path(track,NodePath("%s:drape%d"%[home,i]))
   var still=keys.w.all(func(w): return absf(w[i])<.0005)
   for k in (1 if still else keys.t.size()): anim.blend_shape_track_insert_key(track,minf(keys.t[k],anim.length),keys.w[k][i])
 player.stop()
 var packed=PackedScene.new()
 for n in actor.find_children("*","",true,false): n.owner=actor
 err=packed.pack(actor)
 if err==OK: err=ResourceSaver.save(packed,OUT,ResourceSaver.FLAG_COMPRESS)
 print("Seven ",error_string(err)," ",player.get_animation_list())
 actor.free()
 quit(err)
