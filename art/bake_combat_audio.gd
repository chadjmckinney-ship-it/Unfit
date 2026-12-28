extends SceneTree
# Pass the Combat soundboard's Previews directory after --.
const PICKS=["HatchetSwing-A","HatchetHit-B","MaulSwing-B","MaulHit-C",
 "Thrust-B","Miss-B","Arrow-A","Stone-B","Block-A","Parry-C","Damage-C","Dodge-B"]

func _init():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:
  push_error("Expected the combat preview folder")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute("res://audio/combat")
 for id in PICKS:
  var clip=AudioStreamWAV.load_from_file(args[0].path_join(id+".wav"))
  if not clip or clip.stereo or clip.mix_rate!=48000 or clip.format!=AudioStreamWAV.FORMAT_16_BITS:
   push_error("Unexpected clip "+id)
   quit(1)
   return
  clip.resource_name=id
  clip.loop_mode=AudioStreamWAV.LOOP_DISABLED
  var path="res://audio/combat/"+id.get_slice("-",0).to_lower()+".res"
  if ResourceSaver.save(clip,path,ResourceSaver.FLAG_COMPRESS)!=OK:
   quit(1)
   return
  print("BAKED ",id," ",clip.get_length())
 quit()
