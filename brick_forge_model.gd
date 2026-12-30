extends RefCounted
# The Brick Forge. art/brick_forge.gd lays it and bakes models/brick_forge*.res. It stands with its working side
# to +Z, the bellows on its left and the anvil on its right. field_forge.gd runs it.
const SurfaceCollision=preload("res://surface_collision.gd")
const ID="brick_forge"
const ROOM=AABB(Vector3(-1.17,0.,-.48),Vector3(2.17,2.51,1.04))
# What moves, or comes and goes: the file it is baked in, and where it sits
const MOVING={"Bellows":["brick_forge_bellows",Vector3(-.63,.545,-.03)],"Ingot":["brick_forge_iron",Vector3.ZERO]}
const FIRE=Vector3(-.05,.84,-.03)
const FLUE=Vector3(-.05,2.36,-.22)
var kitchen
var body
var shapes={}

func mesh(file):
 if body==null:
  var skins=kitchen.pictures()
  body=ShaderMaterial.new()
  body.shader=preload("res://kiln.gdshader")
  body.set_shader_parameter("chamber",false)
  body.set_shader_parameter("skin",skins[0])
  body.set_shader_parameter("relief",skins[1])
 var m=load("res://models/"+file+".res")
 m.surface_set_material(0,body)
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
 show(parent,"Shell",ID)
 for part in MOVING: show(parent,part,MOVING[part][0]).position=MOVING[part][1]
 parent.get_node("Ingot").visible=false
 if preview: return
 var fire=Node3D.new()
 fire.name="Fire"
 fire.visible=false
 parent.add_child(fire)
 # Its glow on the brick is baked in. This lights the ground and whoever is working there
 var glow=b.world.lamp(fire,FIRE+Vector3(0,.30,.55),"ff8f3c",0.,5.)
 glow.name="Glow"
 glow.light_specular=0.
 if kitchen.fire==null: kitchen.dress()
 for f in [[Vector3(-.13,0,.03),.18,.24],[Vector3(.02,0,-.04),.24,.34],[Vector3(.09,0,.05),.15,.20]]:
  var q=MeshInstance3D.new()
  q.name="Flame"
  q.mesh=QuadMesh.new()
  q.mesh.size=Vector2(f[1],f[2])
  q.material_override=kitchen.fire
  q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  fire.add_child(q)
  q.position=FIRE+f[0]+Vector3.UP*(f[2]*.5-.04)
 b.forge_model.plume(fire,false)
 fire.get_child(-1).position=FIRE
 b.forge_model.plume(fire,true)
 fire.get_child(-1).position=FLUE

# The leathers are always there. The iron is only in the way while it lies on the lip
func fit(rec):
 for part in MOVING:
  var node=rec.node.get_node(part)
  var hull=StaticBody3D.new()
  hull.name="Solid"
  hull.collision_layer=2 if node.visible else 0
  hull.collision_mask=0
  hull.set_meta("piece",rec)
  node.add_child(hull)
  SurfaceCollision.attach(hull,solid(MOVING[part][0]))
