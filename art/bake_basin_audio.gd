extends SceneTree
# Pass the Basin soundboard's Previews directory after --.
const LOOPS=["Breeze-C","Insects-C","Canopy-B","Ridge-C","Air-C","Chorus-C"]
const EVENTS=["Grass-A","Creak-A","Call-B","Scree-A","Thunder-B","Echo-B"]

func _init():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:
  push_error("Expected the Basin preview folder")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute("res://audio/basin")
 for id in LOOPS+EVENTS:
  var clip=AudioStreamWAV.load_from_file(args[0].path_join(id+".wav"))
  if not clip or clip.stereo or clip.mix_rate!=48000 or clip.format!=AudioStreamWAV.FORMAT_16_BITS:
   push_error("Unexpected clip "+id)
   quit(1)
   return
  clip.resource_name=id
  if id in LOOPS:
   clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
   clip.loop_end=clip.data.size()/2
  var path="res://audio/basin/"+id.get_slice("-",0).to_lower()+".res"
  if ResourceSaver.save(clip,path,ResourceSaver.FLAG_COMPRESS)!=OK:
   quit(1)
   return
  print("BAKED ",id," ",clip.get_length())
 quit()
