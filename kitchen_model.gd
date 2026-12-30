extends RefCounted
# The Outpost kitchen. art/kitchen.gd carves the pieces and bakes their shading into models/kitchen_*.res.
# Wall pieces have their origin on the floor at the wall and come out along +Z. The press stands on its own centre.
const SurfaceCollision=preload("res://surface_collision.gd")
const FILE={"outpost_hearth":"kitchen_hearth","outpost_range":"kitchen_range","juice_press":"kitchen_press","prep_counter":"kitchen_counter","kitchen_rack":"kitchen_rack"}
# Clear space each needs: half width, bottom, top, back, front
const ROOM={"outpost_hearth":[.735,0.,2.2,0.,.87],"outpost_range":[.61,0.,2.2,0.,.76],"juice_press":[.43,0.,1.36,-.37,.38],"prep_counter":[.80,0.,.98,0.,.75],"kitchen_rack":[.69,1.06,2.05,0.,.27]}
const CALLED={"outpost_hearth":"hearth","outpost_range":"range","juice_press":"press","prep_counter":"counter","kitchen_rack":"rack"}
# Flames: middle of the foot, width, height
const FLAMES={"outpost_hearth":[[Vector3(0,.475,.27),.46,.40],[Vector3(-.09,.47,.35),.24,.26],[Vector3(.12,.47,.37),.22,.21]],"outpost_range":[[Vector3(-.04,.405,.50),.27,.21],[Vector3(.05,.405,.54),.24,.16]]}
const LAMP={"outpost_hearth":[Vector3(0,.78,.95),2.6,8.],"outpost_range":[Vector3(0,.62,1.),1.3,5.5]}
# A piece's own fire is baked into it, so its lamp only lights the room
const OWN=1<<17
var meshes={}
var shapes={}
var stack=[]
var body
var glass
var fire

static func box_of(id):
 var r=ROOM[id]
 return AABB(Vector3(-r[0],r[1],r[3]),Vector3(r[0]*2.,r[2]-r[1],r[4]-r[3]))

# How far a point on the floor is from a placed piece
static func gap(rec,p,box=null):
 if box==null: box=box_of(rec.id)
 var at=(p-rec.pos).rotated(Vector3.UP,-rec.rot_y)
 if at.y<box.position.y-1.6 or at.y>box.end.y: return INF
 return Vector2(maxf(box.position.x-at.x,at.x-box.end.x),maxf(box.position.z-at.z,at.z-box.end.z)).max(Vector2.ZERO).length()

# One stack of surfaces serves the kitchen and the Outpost walls: colours, then reliefs.
# The order is art/kitchen_bake.gd's.
func pictures():
 if stack.is_empty():
  var sets=["kitchen_skins","outpost_skins","fired_skins"].map(func(f): return load("res://models/"+f+".res"))
  for part in ["c","r"]:
   var tex=Texture2DArray.new()
   var list=[]
   for s in sets: list.append_array(s.get_meta(part))
   tex.create_from_images(list)
   stack.append(tex)
 return stack

func dress():
 body=ShaderMaterial.new()
 body.shader=preload("res://kitchen.gdshader")
 var skins=pictures()
 body.set_shader_parameter("skin",skins[0])
 body.set_shader_parameter("relief",skins[1])
 glass=ShaderMaterial.new()
 glass.shader=preload("res://kitchen_glass.gdshader")
 fire=ShaderMaterial.new()
 fire.shader=preload("res://kitchen_fire.gdshader")

func mesh(file):
 if body==null: dress()
 if not meshes.has(file):
  var m=load("res://models/"+file+".res")
  m.surface_set_material(0,body)
  if m.get_surface_count()>1: m.surface_set_material(1,glass)
  meshes[file]=m
 return meshes[file]

func show(parent,name,file):
 var m=MeshInstance3D.new()
 m.name=name
 m.mesh=mesh(file)
 parent.add_child(m)
 return m

func create(b,parent,id,preview):
 var m=show(parent,"Kitchen",FILE[id])
 if id=="juice_press": show(parent,"Screw","kitchen_press_screw")
 if preview: return
 if LAMP.has(id):
  m.layers=OWN
  var l=LAMP[id]
  var lamp=b.world.lamp(parent,l[0],"ff9a48",l[1],l[2])
  lamp.name="Glow"
  lamp.light_cull_mask=0xFFFFFFFF&~OWN
  # and the room throws a little of it back
  var bounce=b.world.lamp(parent,Vector3(0,1.5,2.3),"ffb27a",l[1]*.42,4.6)
  bounce.name="Bounce"
  bounce.light_cull_mask=OWN
  bounce.light_specular=.6
 for f in FLAMES.get(id,[]):
  var q=MeshInstance3D.new()
  q.name="Flame"
  q.mesh=QuadMesh.new()
  q.mesh.size=Vector2(f[1],f[2])
  q.material_override=fire
  q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(q)
  q.position=f[0]+Vector3.UP*f[2]*.5

# The bake keeps the plain shape without rivets, coals or jar fillings
func solids(id):
 var files=[FILE[id]]
 if id=="juice_press": files.append("kitchen_press_screw")
 for file in files:
  if not shapes.has(file): shapes[file]=SurfaceCollision.from_faces(mesh(file).get_meta("solid"))
 return files.map(func(file): return shapes[file])

# Wind the press down on the fruit and back up while the juice runs into the jug
func squeeze(piece):
 var screw=piece.get_node_or_null("Screw")
 if screw==null: return
 if screw.has_meta("turning"): screw.get_meta("turning").kill()
 screw.position=Vector3.ZERO
 screw.rotation=Vector3.ZERO
 var run=piece.get_node_or_null("Juice")
 if run==null:
  run=MeshInstance3D.new()
  run.name="Juice"
  run.mesh=CylinderMesh.new()
  run.mesh.top_radius=.0065
  run.mesh.bottom_radius=.0045
  run.mesh.height=.27
  run.mesh.radial_segments=10
  var m=StandardMaterial3D.new()
  m.albedo_color=Color("c9781a")
  m.roughness=.12
  m.emission_enabled=true
  m.emission=Color("6b2f04")
  run.material_override=m
  run.position=Vector3(0,.311,.317)
  piece.add_child(run)
 run.visible=false
 var t=screw.create_tween()
 screw.set_meta("turning",t)
 t.tween_property(screw,"rotation:y",-TAU*2.,1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 t.parallel().tween_property(screw,"position:y",-.042,1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 t.parallel().tween_callback(func(): run.visible=true).set_delay(.55)
 t.tween_interval(.5)
 t.tween_callback(func(): run.visible=false)
 t.tween_property(screw,"rotation:y",0.,.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 t.parallel().tween_property(screw,"position:y",0.,.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
