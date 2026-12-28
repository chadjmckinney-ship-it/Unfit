extends RefCounted
# The Glass Flats brick set. art/fired.gd lays the pieces and bakes their shading into models/fired_*.res.
# Walls are panels between piers. A pier belongs to the joint, not to either wall, so two walls never draw it twice.
const SurfaceCollision=preload("res://surface_collision.gd")
# Piece: model. The lightning rod is not one of them: lightning_rod.gd has the rod the Stormback fight uses.
# models/fired_rod.res is this set's look for it, should that rod want one.
const FILE={"fired_wall":"fired_wall","fired_half_wall":"fired_half_wall","fired_half_up":"fired_half_up","fired_half_fan":"fired_fanlight",
 "fired_doorway":"fired_doorway","fired_window":"fired_window","fired_arch":"fired_arch","fired_gable":"fired_gable","fired_gable_fan":"fired_gable_fan",
 "fired_slope_l":"fired_slope_l","fired_slope_r":"fired_slope_r","fired_roof":"fired_roof","fired_roof_ridge":"fired_roof_ridge",
 "fired_roof_outer":"fired_roof_outer","fired_roof_inner":"fired_roof_inner","fired_floor":"fired_floor","fired_chimney":"fired_chimney",
 "fired_stack":"fired_stack"}
const LOOKS={"fired_wall":2}
# The pier each piece wants where it ends. Where pieces meet, the highest wins: an arch brings its iron shoe.
const RANK=["fired_pier_half","fired_pier","fired_pier_shod"]
const PIER={"fired_half_wall":0,"fired_wall":1,"fired_doorway":1,"fired_window":1,"fired_arch":2}
const ROOFS=["fired_roof","fired_roof_ridge","fired_roof_outer","fired_roof_inner"]
# The parts of a roof shown only where no roof carries on: name, model, turn, and where a roof would make it needless
const EDGES={"fired_roof":[["Eave","fired_roof_eave",0.,Vector3(0,-1.25,2)],["Top","fired_roof_top",0.,Vector3(0,1.25,-2)]],
 "fired_roof_ridge":[["EaveA","fired_roof_eave",0.,Vector3(0,-1.25,2)],["EaveB","fired_roof_eave",PI,Vector3(0,-1.25,-2)]]}
# What the brick stack shows for each material it holds. storage.gd turns them on and off.
const LOADS=[["LoadBrick","fired_stack_brick"],["LoadTile","fired_stack_tile"],["LoadClay","fired_stack_clay"]]
const TOLERANCE=.01
var kitchen
var meshes={}
var shapes={}
var body
var glass

func dress():
 var skins=kitchen.pictures()
 body=ShaderMaterial.new()
 body.shader=preload("res://outpost.gdshader")
 body.set_shader_parameter("skin",skins[0])
 body.set_shader_parameter("relief",skins[1])
 glass=ShaderMaterial.new()
 glass.shader=preload("res://fired_glass.gdshader")

func mesh(file):
 if body==null: dress()
 if not meshes.has(file):
  var m=load("res://models/"+file+".res")
  m.surface_set_material(0,body)
  if m.get_surface_count()>1: m.surface_set_material(1,glass)
  meshes[file]=m
 return meshes[file]

func show(parent,name,file,at=Vector3.ZERO,yaw=0.):
 var m=MeshInstance3D.new()
 m.name=name
 m.mesh=mesh(file)
 m.position=at
 m.rotation.y=yaw
 parent.add_child(m)
 return m

func solid(file):
 if not shapes.has(file): shapes[file]=SurfaceCollision.from_faces(mesh(file).get_meta("solid"))
 return shapes[file]

func model_of(b,id,at):
 return FILE[id]+("_%d"%(b._finish_seed(at)%LOOKS[id]) if LOOKS.has(id) else "")

func create(b,parent,id,preview):
 kitchen=b.kitchen
 show(parent,"Fired",model_of(b,id,parent.position))
 for e in EDGES.get(id,[]): show(parent,e[0],e[1],Vector3.ZERO,e[2])
 if id=="fired_stack":
  for l in LOADS: show(parent,l[0],l[1]).visible=preview
 if PIER.has(id) and preview:
  for side in [-1.,1.]: pier(b.world.group(parent,Vector3(side,0,0)),"JointL" if side<0. else "JointR",RANK[PIER[id]])
 if id=="fired_doorway" and not preview:
  b.world.lamp(parent,Vector3(.69,1.74,.255),"ffb85c",1.6,5.5).name="Lantern"

# The bake stores plain shapes with each model, so nobody snags on a brick
func fit(b,holder,id):
 kitchen=b.kitchen
 SurfaceCollision.attach(holder,solid(model_of(b,id,holder.get_parent().position)))
 for e in EDGES.get(id,[]):
  var col=SurfaceCollision.attach(holder,solid(e[1]))
  col.name=e[0]
  col.rotation.y=e[2]
 if id=="fired_stack":
  for l in LOADS:
   var col=SurfaceCollision.attach(holder,solid(l[1]))
   col.name=l[0]
   col.disabled=true

func pier(group,name,file):
 group.name=name
 show(group,"Pier",file)

# Which end of a piece lies on a point, -1 or 1, or 0 if neither does
func end_of(rec,point):
 if not PIER.has(rec.id) or rec.pos.distance_squared_to(point)>1.05: return 0.
 var axis=Basis(Vector3.UP,rec.rot_y).x
 var side=1. if axis.dot(point-rec.pos)>0. else -1.
 return side if (rec.pos+axis*side).distance_to(point)<TOLERANCE else 0.

# One pier where pieces meet, held by the first of them. Says whether anything ends there.
func sync_joint(b,point,preview=false):
 var ends=[]
 var want=-1
 for rec in b.pieces:
  var side=end_of(rec,point)
  if side==0.: continue
  if preview: return true
  ends.append([rec,side])
  want=maxi(want,PIER[rec.id])
 var held=false
 for e in ends:
  var rec=e[0]
  var key="JointL" if e[1]<0. else "JointR"
  var node=rec.node.get_node_or_null(key)
  if node and (held or node.get_meta("pier")!=want):
   node.free()
   node=null
  if held: continue
  held=true
  if node: continue
  node=b.world.group(rec.node,Vector3(e[1],0,0))
  pier(node,key,RANK[want])
  node.set_meta("pier",want)
  # A body of its own: the pier is not part of the wall when a house is measured
  var post=StaticBody3D.new()
  post.collision_layer=2
  post.collision_mask=0
  post.set_meta("piece",rec)
  SurfaceCollision.attach(post,solid(RANK[want]))
  node.add_child(post)
 return held

func roof_edges(b,rec):
 if not is_instance_valid(rec.node): return
 var turn=Basis(Vector3.UP,rec.rot_y)
 for e in EDGES.get(rec.id,[]):
  var at=rec.pos+turn*e[3]
  var covered=b.pieces.any(func(o): return o!=rec and o.id in ROOFS and o.pos.distance_to(at)<.15)
  var part=rec.node.get_node_or_null(e[0])
  if part: part.visible=not covered
  var col=rec.body.get_node_or_null(e[0])
  if col: col.disabled=covered

# Call after a piece is placed or removed
func changed(b,rec):
 if PIER.has(rec.id):
  var axis=Basis(Vector3.UP,rec.rot_y).x
  sync_joint(b,rec.pos-axis)
  sync_joint(b,rec.pos+axis)
 if rec.id in ROOFS:
  for o in b.pieces:
   if EDGES.has(o.id) and o.pos.distance_squared_to(rec.pos)<16.: roof_edges(b,o)
