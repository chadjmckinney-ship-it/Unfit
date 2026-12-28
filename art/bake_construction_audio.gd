extends SceneTree
# Run with the Construction/Previews folder after --. Keep one resource per pick.
const PICKS=["Stone-A","Log-C","Plank-A","Bark-C","Brace-C","Sheet-B","Furniture-C","Station-C",
 "WoodOpen-B","WoodClose-B","IronOpen-A","IronClose-A","PullWood-C","PullStone-B","PullIron-A","Blocked-C"]

func _init():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:
  push_error("Expected the construction preview folder")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute("res://audio/construction")
 for id in PICKS:
  var clip=AudioStreamWAV.load_from_file(args[0].path_join(id+".wav"))
  if not clip or clip.stereo or clip.mix_rate!=48000 or clip.format!=AudioStreamWAV.FORMAT_16_BITS:
   push_error("Unexpected clip "+id)
   quit(1)
   return
  clip.resource_name=id
  var path="res://audio/construction/"+id.get_slice("-",0).to_lower()+".res"
  if ResourceSaver.save(clip,path,ResourceSaver.FLAG_COMPRESS)!=OK:
   quit(1)
   return
  print("BAKED ",id," ",clip.get_length())
 quit()
