extends SceneTree
# Pass the soundboard's Steps directory after --. Package only Chad's picks
# as native resources so Play.cmd and exported builds use the same audio.
const PICKS={
 "Grass":"AA", "Dirt":"AA", "Stone":"CA",
 "Timber":"BA", "Mud":"BB", "Water":"CC"
}

func _init():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:
  push_error("Expected the footstep WAV folder")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute("res://audio/footsteps")
 for surface in PICKS:
  for pace in ["Walk","Sprint"]:
   var letter=PICKS[surface][int(pace=="Sprint")]
   var bank=AudioStreamRandomizer.new()
   bank.playback_mode=AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
   for i in 4:
    var id="%s-%s-%s-%d"%[surface,letter,pace,i+1]
    var clip=AudioStreamWAV.load_from_file(args[0].path_join(id+".wav"))
    if not clip or clip.stereo or clip.mix_rate!=48000 or clip.format!=AudioStreamWAV.FORMAT_16_BITS:
     push_error("Unexpected audio format for "+id)
     quit(1)
     return
    clip.resource_name=id
    bank.add_stream(i,clip)
   var path="res://audio/footsteps/"+surface.to_lower()+"_"+pace.to_lower()+".res"
   if ResourceSaver.save(bank,path,ResourceSaver.FLAG_COMPRESS)!=OK:
    quit(1)
    return
   print("BAKED ",path," ",letter," x ",bank.streams_count)
 quit()
