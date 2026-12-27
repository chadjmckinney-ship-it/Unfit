extends SceneTree
# Turns art/skins.png into models/skins.res.  Run: godot --headless --path . -s art/bake_skins.gd
func _init():
 var im=Image.new()
 im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/skins.png"))
 var n=im.get_width()
 var layers=[]
 for i in 3:
  var one=im.get_region(Rect2i(0,i*n,n,n))
  one.generate_mipmaps()
  layers.append(one)
 # Kept as pictures: a texture array comes out empty when saved without a screen
 var tex=Resource.new()
 tex.set_meta("layers",layers)
 print("BAKED skins ",ResourceSaver.save(tex,"res://models/skins.res",ResourceSaver.FLAG_COMPRESS))
 quit()
