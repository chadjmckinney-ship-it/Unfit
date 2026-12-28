extends SceneTree
# Run with the Harvesting/Previews folder after --. Keep one resource per pick.
const PICKS=["Cutter-B","Trunk-A","Impact-C","Log-C","Stump-C","Stone-C","Blackstone-A","Ore-C",
 "Plant-C","Fiber-B","Glowcap-C","Powder-C","Hide-C","Shell-A","Butcher-B"]

func _init():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:
  push_error("Expected the harvesting preview folder")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute("res://audio/harvesting")
 for id in PICKS:
  var clip=AudioStreamWAV.load_from_file(args[0].path_join(id+".wav"))
  if not clip or clip.stereo or clip.mix_rate!=48000 or clip.format!=AudioStreamWAV.FORMAT_16_BITS:
   push_error("Unexpected clip "+id)
   quit(1)
   return
  clip.resource_name=id
  if id=="Cutter-B": loop_wire(clip)
  var path="res://audio/harvesting/"+id.get_slice("-",0).to_lower()+".res"
  if ResourceSaver.save(clip,path,ResourceSaver.FLAG_COMPRESS)!=OK:
   quit(1)
   return
  print("BAKED ",id," ",clip.get_length())
 quit()

func loop_wire(clip):
 # In Hot Wire these two segments are phase aligned. Blend the last
 # 100 ms into the lead-in so the ignition plays only on the first pull.
 var pcm=clip.data
 clip.loop_begin=18000
 clip.loop_end=49690
 clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
 for i in 4800:
  var at=(clip.loop_end-4800+i)*2
  var lead=(clip.loop_begin-4800+i)*2
  pcm.encode_s16(at,roundi(lerpf(pcm.decode_s16(at),pcm.decode_s16(lead),smoothstep(0.,4799.,i))))
 clip.data=pcm
