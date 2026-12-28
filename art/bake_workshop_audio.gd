extends SceneTree
# Run with the Workshop/Previews folder after --. Keep one resource per pick.
const PICKS=["ChestOpen-B","ChestClose-C","StrongOpen-A","StrongClose-B","PantryOpen-C","PantryClose-C","Timber-C","Stone-A",
 "Hammer-B","Saw-B","Finish-B","Ignition-A","Coals-A","Bellows-B","Anvil-A","Alloy-B",
 "Chop-B","Sear-B","Simmer-F","Press-C"]

func _init():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:
  push_error("Expected the workshop preview folder")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute("res://audio/workshop")
 for id in PICKS:
  var clip=AudioStreamWAV.load_from_file(args[0].path_join(id+".wav"))
  if not clip or clip.stereo or clip.mix_rate!=48000 or clip.format!=AudioStreamWAV.FORMAT_16_BITS:
   push_error("Unexpected clip "+id)
   quit(1)
   return
  clip.resource_name=id
  if id.begins_with("Coals-"):
   clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
   clip.loop_end=clip.data.size()/2
  var path="res://audio/workshop/"+id.get_slice("-",0).to_lower()+".res"
  if ResourceSaver.save(clip,path,ResourceSaver.FLAG_COMPRESS)!=OK:
   quit(1)
   return
  print("BAKED ",id," ",clip.get_length())
 quit()
