extends RefCounted
# The workbench at each of its three levels. art/benches.gd carves them into models/bench_1.res to bench_3.res.
const SurfaceCollision=preload("res://surface_collision.gd")
const NAMES=["Field bench","Capwood bench","Fired bench"]
# What the next level up costs, by the level it takes you to, and what has to stand near it.
const NEXT={2:{"id":"bench_2","group":"Bench","name":"Capwood bench","desc":"Makes Capwood weapons, shields, armor and alloy arrows, and takes them up in level.","cost":[0,0,0,8,0,0],
 "parts":{"cinderwood":45,"blackstone":30},"line":"You have built a better table to build better things to hit things with. I see the pattern now."},
 3:{"id":"bench_3","group":"Bench","name":"Fired bench","desc":"Makes the iron weapons of the Glass Flats, and takes them up in level. A Brick Forge has to stand within 12 m of it.","cost":[0,0,0,0,0,0],
 "parts":{"brick":40,"iron":12,"stormglass_pane":4},"near":"brick_forge","line":"Brick, iron and glass. You are three bad decisions away from a village."}}
const NEAR=12.
# Where MARA's slate sits: middle of its foot, turn, width and height of the picture
const SLATE=[[Vector3(.38,.932,-.055),-.16],[Vector3(.50,.932,-.085),-.20],[Vector3(.275,.932,-.030),-.16]]
const LAMPS=[null,Vector3(.80,1.33,-.16),null]
var kitchen
var meshes={}
var shapes={}
var body
var glass
var screen

func dress():
 var skins=kitchen.pictures()
 body=ShaderMaterial.new()
 body.shader=preload("res://outpost.gdshader")
 body.set_shader_parameter("skin",skins[0])
 body.set_shader_parameter("relief",skins[1])
 glass=ShaderMaterial.new()
 glass.shader=preload("res://fired_glass.gdshader")
 screen=ShaderMaterial.new()
 screen.shader=preload("res://bench_screen.gdshader")

func mesh(level):
 if body==null: dress()
 if not meshes.has(level):
  var m=load("res://models/bench_%d.res"%level)
  m.surface_set_material(0,body)
  if m.get_surface_count()>1: m.surface_set_material(1,glass)
  meshes[level]=m
 return meshes[level]

# What has been paid for a bench since it was put down. One from before there were levels was given its second.
static func paid(rec):
 var cost=[0,0,0,0,0,0]
 var parts={}
 for level in range(3 if rec.get("legacy_cost",false) else 2,rec.level+1):
  if not NEXT.has(level): continue
  for i in 6: cost[i]+=NEXT[level].cost[i]
  for id in NEXT[level].parts: parts[id]=parts.get(id,0)+NEXT[level].parts[id]
 return [cost,parts]

func lights(world,parent,level):
 world.lamp(parent,SLATE[level-1][0]+Vector3(0,.35,.15),"6cf7ff",.28,1.8)
 if LAMPS[level-1]: world.lamp(parent,LAMPS[level-1]+Vector3(0,0,.12),"ffc070",1.5,4.5)

func show(parent,level):
 var m=MeshInstance3D.new()
 m.name="Bench"
 m.mesh=mesh(level)
 parent.add_child(m)
 var s=SLATE[level-1]
 var q=MeshInstance3D.new()
 q.name="Slate"
 q.mesh=QuadMesh.new()
 q.mesh.size=Vector2(.325,.215)
 q.material_override=screen
 q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 q.transform=Transform3D(Basis(Vector3.UP,s[1])*Basis(Vector3.RIGHT,-.42),s[0])*Transform3D(Basis.IDENTITY,Vector3(0,.125,.0112))
 parent.add_child(q)
 return m

func solid(level):
 if not shapes.has(level): shapes[level]=SurfaceCollision.from_faces(mesh(level).get_meta("solid"))
 return shapes[level]
