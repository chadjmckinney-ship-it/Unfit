extends RefCounted
# Seven's Kiln. art/kiln.gd lays it and bakes models/kiln*.res. It stands on its own centre, mouth to +Z,
# with the ledge for finished work on its right.
const SurfaceCollision=preload("res://surface_collision.gd")
const ID="kiln"
const ROOM=AABB(Vector3(-1.13,0.,-.74),Vector3(2.23,2.36,1.62))
const LOADS={"brick":"kiln_brick","roof_tile":"kiln_tile","stormglass_pane":"kiln_pane"}
const MOUTH=Vector3(-.38,.80,.76)
const FLUE=Vector3(-.38,2.18,0.)
var kitchen
var body
var glass
var shapes={}

func mesh(file):
 if body==null:
  var skins=kitchen.pictures()
  body=ShaderMaterial.new()
  body.shader=preload("res://kiln.gdshader")
  body.set_shader_parameter("skin",skins[0])
  body.set_shader_parameter("relief",skins[1])
  glass=ShaderMaterial.new()
  glass.shader=preload("res://fired_glass.gdshader")
 var m=load("res://models/"+file+".res")
 m.surface_set_material(0,body)
 if m.get_surface_count()>1: m.surface_set_material(1,glass)
 return m

func show(parent,name,file):
 var m=MeshInstance3D.new()
 m.name=name
 m.mesh=mesh(file)
 parent.add_child(m)
 return m

func solid(file):
 if not shapes.has(file): shapes[file]=SurfaceCollision.from_faces(mesh(file).get_meta("solid"))
 return shapes[file]

func create(b,parent,preview):
 kitchen=b.kitchen
 show(parent,"Kiln","kiln")
 if preview: return
 for id in LOADS: show(parent,id,LOADS[id]).visible=false
 var fire=Node3D.new()
 fire.name="Fire"
 fire.visible=false
 parent.add_child(fire)
 # Its own glow is baked into the brick. This lights the ground and whoever is working there.
 var glow=b.world.lamp(fire,MOUTH+Vector3(0,.02,.42),"ff8f3c",0.,5.)
 glow.name="Glow"
 # No mirror image of a lamp on glassy ground
 glow.light_specular=0.
 for f in [[Vector3(MOUTH.x,.20,.66),.17,.21],[Vector3(MOUTH.x-.07,.63,.34),.24,.25],[Vector3(MOUTH.x+.08,.63,.22),.24,.32]]:
  var q=MeshInstance3D.new()
  q.name="Flame"
  q.mesh=QuadMesh.new()
  q.mesh.size=Vector2(f[1],f[2])
  if kitchen.fire==null: kitchen.dress()
  q.material_override=kitchen.fire
  q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  fire.add_child(q)
  q.position=f[0]+Vector3.UP*f[2]*.5
 b.forge_model.plume(fire,true)
 fire.get_child(-1).position=FLUE

# A load on the ledge is only in the way while it is there
func fit(rec):
 for id in LOADS:
  var part=rec.node.get_node(id)
  var hull=StaticBody3D.new()
  hull.name="Solid"
  hull.collision_layer=0
  hull.collision_mask=0
  hull.set_meta("piece",rec)
  part.add_child(hull)
  SurfaceCollision.attach(hull,solid(LOADS[id]))
