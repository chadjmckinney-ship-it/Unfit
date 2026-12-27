extends RefCounted
# The Outpost walls and roofs. art/outpost.gd carves the pieces and bakes their shading into models/outpost_*.res.
# Several looks of a piece keep a long wall from repeating. The spot it stands on picks one, so it survives a reload.
const SurfaceCollision=preload("res://surface_collision.gd")
const LOOKS={"outpost_wall":3,"outpost_doorway":1,"outpost_window":2,"outpost_half_wall":2,"outpost_gable":0,"outpost_slope_l":0,"outpost_slope_r":0,
 "outpost_post":0,"outpost_post_half":0,"outpost_beam":0,"outpost_beam_half":0,"outpost_roof":5,"outpost_roof_ridge":3,"outpost_roof_outer":2,"outpost_roof_inner":2,"outpost_eave":2}
# How far each brace runs in from the end of a wall. Doors and windows leave room for their frames.
const REACH={"outpost_wall":.78,"outpost_doorway":.51,"outpost_window":.51}
var kitchen
var meshes={}
var shapes={}
var body
var glass

# What is solid in each wall, as [middle, size]. The braces and post joints are added by the builder.
const PLATE=[Vector3(0,2.402,0),Vector3(2.,.20,.25)]
const LANTERNS=[[Vector3(.715,1.795,.335),Vector3(.15,.29,.15)],[Vector3(.715,1.795,-.335),Vector3(.15,.29,.15)],
 [Vector3(.715,1.985,0),Vector3(.03,.05,.50)]]
const FRAME={
 "outpost_wall":[[Vector3(0,1.25,0),Vector3(2.,2.5,.18)],PLATE],
 "outpost_doorway":[[Vector3(-.735,1.25,0),Vector3(.53,2.5,.18)],[Vector3(.735,1.25,0),Vector3(.53,2.5,.18)],[Vector3(0,2.31,0),Vector3(2.,.38,.18)],PLATE,
  [Vector3(-.52,1.05,0),Vector3(.125,2.1,.27)],[Vector3(.52,1.05,0),Vector3(.125,2.1,.27)],[Vector3(0,2.18,0),Vector3(1.38,.17,.315)]]+LANTERNS,
 "outpost_window":[[Vector3(0,.52,0),Vector3(2.,1.04,.18)],[Vector3(0,2.2275,0),Vector3(2.,.545,.18)],[Vector3(-.746,1.5,0),Vector3(.508,1.,.18)],[Vector3(.746,1.5,0),Vector3(.508,1.,.18)],PLATE,
  [Vector3(-.55,1.49,0),Vector3(.115,.94,.28)],[Vector3(.55,1.49,0),Vector3(.115,.94,.28)],[Vector3(0,.985,0),Vector3(1.34,.115,.325)],[Vector3(0,2.02,0),Vector3(1.36,.135,.305)],
  [Vector3(0,1.4975,0),Vector3(.99,.92,.024)],[Vector3(0,1.4975,0),Vector3(.056,.92,.13)],[Vector3(0,1.495,0),Vector3(.99,.052,.12)]],
 "outpost_half_wall":[[Vector3(0,.625,0),Vector3(2.,1.25,.18)],[Vector3(0,.07,0),Vector3(2.,.14,.23)],[Vector3(0,1.19,0),Vector3(2.,.12,.262)]],
}

func dress():
 var skins=kitchen.pictures()
 body=ShaderMaterial.new()
 body.shader=preload("res://outpost.gdshader")
 body.set_shader_parameter("skin",skins[0])
 body.set_shader_parameter("relief",skins[1])
 glass=ShaderMaterial.new()
 glass.shader=preload("res://outpost_glass.gdshader")

func mesh(file):
 if body==null: dress()
 if not meshes.has(file):
  var m=load("res://models/"+file+".res")
  m.surface_set_material(0,body)
  if m.get_surface_count()>1: m.surface_set_material(1,glass)
  meshes[file]=m
 return meshes[file]

func show(parent,name,file,at=Vector3.ZERO):
 var m=MeshInstance3D.new()
 m.name=name
 m.mesh=mesh(file)
 m.position=at
 parent.add_child(m)
 return m

static func look(id,seed): return id+("_%d"%(seed%LOOKS[id]) if LOOKS[id]>0 else "")

# What a piece is made of: name, file, place. Parts that a neighbour can stand in for are kept apart.
static func made_of(id,seed):
 var file=look(id,seed)
 var out=[["Outpost",file,Vector3.ZERO]]
 match id:
  "outpost_roof": out.append(["RidgePole","outpost_ridge",Vector3(0,1.38,-1)])
  "outpost_roof_inner": out.append(["Ridge",file+"_ridge",Vector3.ZERO])
  "outpost_roof_outer": out.append(["HipTimber",file+"_hip",Vector3.ZERO])
  "outpost_slope_l": out.append(["RidgePole","outpost_ridge_end",Vector3(-1,1.38,0)])
  "outpost_slope_r": out.append(["RidgePole","outpost_ridge_end",Vector3(1,1.38,0)])
 return out

func create(b,parent,id,preview):
 kitchen=b.kitchen
 for m in made_of(id,b._finish_seed(parent.position)): show(parent,m[0],m[1],m[2])
 if REACH.has(id):
  # The braces are carved into the wall. These mark where their colliders go.
  for side in [-1.,1.]:
   var foot=Vector3(side*.91,1.69,0)
   var top=Vector3(side*(1.-REACH[id]),2.38,0)
   var arm=Node3D.new()
   arm.name="BraceL" if side<0. else "BraceR"
   parent.add_child(arm)
   arm.position=(foot+top)*.5
   arm.rotation.z=atan2(foot.x-top.x,top.y-foot.y)
   arm.scale=Vector3(.19,foot.distance_to(top),.238)
   if preview: upright(b.world.group(parent,Vector3(side,0,0)),"JointL" if side<0. else "JointR")
 if id=="outpost_doorway" and not preview:
  b.world.lamp(parent,Vector3(.715,1.80,.44),"ffb85c",1.8,5.8).name="Lantern"

# The post two walls share
func upright(group,name):
 group.name=name
 show(group,"Post","outpost_post").rotation.y=PI if name=="JointL" else 0.

func post_shape(): return solid("outpost_post")

func solid(file):
 if not shapes.has(file): shapes[file]=SurfaceCollision.from_faces(mesh(file).get_meta("solid"))
 return shapes[file]

# The bake lays plain boxes under the carving, so nobody snags on a rivet
func fit(b,holder,id):
 for m in made_of(id,b._finish_seed(holder.get_parent().position)): SurfaceCollision.attach(holder,solid(m[1])).position=m[2]
