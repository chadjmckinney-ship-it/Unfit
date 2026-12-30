extends "res://art/view_bench.gd"
# Pictures of the Brick Forge. Run: godot --path . -s art/view_iron.gd -- <output folder>
func run():
 out=OS.get_cmdline_user_args()[0]
 setup()
 bench.kitchen=kit.kitchen
 view.get_node("Sand").position.y=0.
 view.get_node("Sand").material_override.albedo_color=Color("77604a")
 bench.dress()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://kiln.gdshader")
 var skins=kit.kitchen.pictures()
 mat.set_shader_parameter("chamber",false)
 mat.set_shader_parameter("skin",skins[0])
 mat.set_shader_parameter("relief",skins[1])
 for hot in [0.,1.]:
  clear()
  for p in [["brick_forge",Vector3.ZERO],["brick_forge_bellows",Vector3(-.63,.545,-.03)],["brick_forge_iron",Vector3.ZERO]]:
   var m=MeshInstance3D.new()
   m.mesh=load("res://models/"+p[0]+".res")
   m.mesh.surface_set_material(0,mat)
   m.position=p[1]
   stage.add_child(m)
   m.set_instance_shader_parameter("heat",hot)
  var tag=" hot" if hot else ""
  await shoot("front"+tag,Vector3(1.5,1.75,2.9),Vector3(-.03,1.08,0),46.,Vector2i(1400,1200))
  await shoot("close"+tag,Vector3(.75,1.45,1.35),Vector3(.25,.75,.10),50.,Vector2i(1400,1200))
  if hot: continue
  await shoot("left",Vector3(-2.4,1.5,1.9),Vector3(-.1,1.05,0),46.,Vector2i(1400,1200))
  await shoot("back",Vector3(-1.4,1.7,-2.7),Vector3(-.03,1.1,0),46.,Vector2i(1400,1200))
 quit()
