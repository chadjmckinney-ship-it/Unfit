extends RefCounted
# Loads painted transparent PNG item icons from res://icons/<id>.png with mipmaps.
# Uses Image.load_from_file so icons work in Play.cmd and --headless without Editor .import passes.
# Any item without a PNG cleanly falls back to the existing vector icon renderer.

static var cache={}

static func texture(id):
 if cache.has(id): return cache[id]
 var path=ProjectSettings.globalize_path("res://icons/%s.png"%id)
 var tex=null
 if FileAccess.file_exists(path):
  var img=Image.load_from_file(path)
  if img and not img.is_empty():
   if img.get_format()!=Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
   img.generate_mipmaps()
   tex=ImageTexture.create_from_image(img)
 cache[id]=tex
 return tex

static func has(id):
 return texture(id)!=null

static func draw(target,id,p,diameter):
 var tex=texture(id)
 if tex==null: return false
 target.draw_set_transform(p,0.,Vector2.ONE)
 var half=diameter*.5
 target.draw_texture_rect(tex,Rect2(-half,-half,diameter,diameter),false)
 target.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
 return true
