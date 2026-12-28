extends SceneTree
# Packs the pictures from art/kitchen_textures.py and art/outpost_textures.py into models/<set>_skins.res.
# Run: godot --headless --path . -s art/kitchen_bake.gd -- <folder of pictures> [kitchen] [outpost]
# The game stacks the sets in this order, so a layer's number is its place in both lists together.
const SETS={"kitchen":["walnut","honey","hood","iron","copper","stone","brick","plain","brass","coal","cut","gloss"],"outpost":["plaster","daub","hull","paint","hewn"],"fired":["kiln","buff","tile","ironstone","mortar"]}
func _init():
 var from=OS.get_cmdline_user_args()[0]
 for set in Array(OS.get_cmdline_user_args()).slice(1):
  var out=Resource.new()
  for part in ["c","r"]:
   var list=[]
   for name in SETS[set]:
    var im=Image.new()
    im.load_png_from_buffer(FileAccess.get_file_as_bytes("%s/%s_%s.png"%[from,name,part]))
    if part=="c":
     im.generate_mipmaps()
    else: im.generate_mipmaps()
    im.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC)
    list.append(im)
   # Kept as pictures: a texture array comes out empty when saved without a screen
   out.set_meta(part,list)
   print(part," ",list[0].get_format()," ",list[0].get_size()," mips ",list[0].has_mipmaps())
  print("BAKED ",ResourceSaver.save(out,"res://models/%s_skins.res"%set,ResourceSaver.FLAG_COMPRESS)," ",FileAccess.get_file_as_bytes("res://models/%s_skins.res"%set).size()/1048576.," MB")
 quit()
