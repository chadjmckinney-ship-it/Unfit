extends RefCounted

enum { SOIL, BARK, BASALT, PAINT }
const ATLAS="res://landfall_materials.png"
static var surfaces=[]

# Play.cmd launches directly from source. Packaged projects use the imported texture.
static func bind_material(mat,index):
 if surfaces.is_empty():
  var atlas:Image
  if FileAccess.file_exists(ATLAS):
   atlas=Image.new()
   if atlas.load_png_from_buffer(FileAccess.get_file_as_bytes(ATLAS))!=OK: return
  else:
   atlas=load(ATLAS).get_image()
   if atlas.is_compressed(): atlas.decompress()
  var side=atlas.get_width()>>1
  for i in 4:
   var color=atlas.get_region(Rect2i((i%2)*side+5,(i>>1)*side+5,side-11,side-11))
   color.convert(Image.FORMAT_RGB8)
   var relief=color.duplicate()
   relief.bump_map_to_normal_map([3.2,4.2,3.4,2.2][i])
   relief.generate_mipmaps(true)
   color.generate_mipmaps()
   surfaces.append([ImageTexture.create_from_image(color),ImageTexture.create_from_image(relief)])
 mat.set_shader_parameter("albedo_map",surfaces[index][0])
 mat.set_shader_parameter("relief_map",surfaces[index][1])
