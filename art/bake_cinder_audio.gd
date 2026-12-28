extends SceneTree
# Bake stereo Vorbis files into looped resources so Play.cmd works without
# an editor import. Pass the folder containing canopy.ogg and garden.ogg.
func _init():
 var folder=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute("res://audio")
 for id in ["canopy","garden"]:
  var track=AudioStreamOggVorbis.load_from_file(folder.path_join(id+".ogg"))
  if not track or track.get_length()<20.:
   quit(1)
   return
  track.loop=true
  var err=ResourceSaver.save(track,"res://audio/cinder_"+id+".res")
  if err!=OK:
   quit(1)
   return
  print("BAKED ",id," ",track.get_length(),"s")
 quit()
