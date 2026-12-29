extends SceneTree
# Run headless with -s art/bake_lantern.gd -- <Lantern source folder>.
# Keep the standalone launcher independent of the editor import cache.
func _init():
 var source=OS.get_cmdline_user_args()[0]
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var err=doc.append_from_file(source.path_join("Seven - Lantern.glb"),state)
 assert(err==OK,error_string(err))
 var model=doc.generate_scene(state)
 model.name="Lantern"
 var player=model.get_node("AnimationPlayer")
 print("GLB ",player.get_animation_list())
 for child in model.get_children():
  if not child is MeshInstance3D: continue
  print(child.name," ",child.position," ",child.get_aabb())
  for i in child.mesh.get_surface_count():
   var mat=child.mesh.surface_get_material(i)
   var tex=mat.albedo_texture
   if tex and not tex.has_mipmaps():
    var image=tex.get_image()
    image.generate_mipmaps()
    mat.albedo_texture=ImageTexture.create_from_image(image)
 var scene=PackedScene.new()
 assert(scene.pack(model)==OK)
 assert(ResourceSaver.save(scene,"res://models/lantern.scn",ResourceSaver.FLAG_COMPRESS)==OK)
 model.free()
 DirAccess.make_dir_recursive_absolute("res://audio/lantern")
 for i in range(1,7):
  var sound=AudioStreamWAV.load_from_file(source.path_join("Chimes/Stormglass_%02d.wav"%i))
  assert(sound and not sound.stereo and sound.mix_rate==48000)
  assert(ResourceSaver.save(sound,"res://audio/lantern/chime_%d.res"%i,ResourceSaver.FLAG_COMPRESS)==OK)
 print("PASS Lantern and six strikes baked")
 quit()
