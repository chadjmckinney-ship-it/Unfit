extends Node3D

# Stable world-space columns. Resample on movement, edits, or construction.
# Each drop ends on the topmost deck, sloping roof or hillside in its column.
const SIZE=34
const COUNT=SIZE*SIZE*3
var g
var layers=[]
var anchor=Vector2i(99999,99999)
var revision=-1
var piece_count=-1
var had_rain=false
var ceiling={}
const COVER=["Foundations","Floors","Roofs","Stairs"]
var lids={}
var crowns=[]

func setup(game):
 g=game
 for i in 4:
  var node=MultiMeshInstance3D.new()
  var data=MultiMesh.new()
  data.transform_format=MultiMesh.TRANSFORM_3D
  data.use_custom_data=true
  data.mesh=QuadMesh.new()
  data.instance_count=[COUNT,COUNT/3,256,256][i]
  node.multimesh=data
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://basin_air.gdshader")
  mat.set_shader_parameter("kind",i)
  node.material_override=mat
  node.visible=false
  add_child(node)
  layers.append(node)
 # Share one wind material across all sectors for each sail component.
 var shared={}
 for node in g.world.get_children():
  if not node is MultiMeshInstance3D: continue
  for pair in [["346c85",0.],["f2b56d",.67]]:
   if node.material_override!=g.world.paint(pair[0],pair[1]): continue
   if not shared.has(pair[0]):
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://basin_crown.gdshader")
    mat.set_shader_parameter("tint",Color(pair[0]))
    mat.set_shader_parameter("strata",g.world.relief_texture())
    mat.set_shader_parameter("glow",pair[1])
    shared[pair[0]]=mat
    crowns.append(mat)
   node.material_override=shared[pair[0]]
   break

# What rain lands on, in any building style: the fitted collider of every piece
# in these catalogue groups. Null for walls, furniture and stations.
func lid(rec):
 # The run and rise vary with local terrain and can change after grading.
 if rec.has("step_cover"): return rec.step_cover
 if rec.has("deck_cover"): return rec.deck_cover
 if lids.has(rec.id): return lids[rec.id]
 var d=g.builder.piece_def(rec.id)
 var out=null
 if d.id==rec.id and d.get("subcategory","") in COVER:
  var faces=PackedVector3Array()
  for col in rec.body.get_children():
   if not col is CollisionShape3D: continue
   var part=col.shape
   if part is BoxShape3D:
    var box=BoxMesh.new()
    box.size=part.size
    faces.append_array(col.transform*box.get_faces())
   elif part is ConcavePolygonShape3D: faces.append_array(col.transform*part.get_faces())
  if not faces.is_empty():
   var bounds=AABB(faces[0],Vector3.ZERO)
   for v in faces: bounds=bounds.expand(v)
   var mesh=TriangleMesh.new()
   mesh.create_from_faces(faces)
   out={"mesh":mesh,"low":bounds.position,"high":bounds.end}
 lids[rec.id]=out
 return out

func roof_index():
 ceiling.clear()
 for rec in g.builder.pieces:
  var pt=Vector2i(floori(rec.pos.x),floori(rec.pos.z))
  if (pt-anchor).length()>30.: continue
  var top=lid(rec)
  if top==null: continue
  # Only the metre squares under its turned footprint
  var wide=Vector2(maxf(-top.low.x,top.high.x),maxf(-top.low.z,top.high.z))
  var turn=Vector2(absf(cos(rec.rot_y)),absf(sin(rec.rot_y)))
  var reach=Vector2(wide.dot(turn),wide.dot(Vector2(turn.y,turn.x)))
  for x in range(floori(rec.pos.x-reach.x),floori(rec.pos.x+reach.x)+1):
   for z in range(floori(rec.pos.z-reach.y),floori(rec.pos.z+reach.y)+1):
    var k=Vector2i(x,z)
    if not ceiling.has(k): ceiling[k]=[]
    ceiling[k].append(rec)

func surface(p):
 var high=g.world.height(p.x,p.y)
 for rec in ceiling.get(Vector2i(floori(p.x),floori(p.y)),[]):
  var top=lid(rec)
  if rec.pos.y+top.high.y<=high: continue
  var local=Vector3(p.x-rec.pos.x,top.high.y+1.,p.y-rec.pos.z).rotated(Vector3.UP,-rec.rot_y)
  if local.x<top.low.x or local.x>top.high.x or local.z<top.low.z or local.z>top.high.z: continue
  if rec.has("deck_cover"):
   high=rec.pos.y
   continue
  if rec.has("step_cover"):
   var tread=g.builder.stone_steps.TREAD
   var index=floorf(minf(local.z,top.high.z-.001)/tread)
   high=maxf(high,rec.pos.y-(index+.5)*top.rise)
   continue
  var hit=top.mesh.intersect_ray(local,Vector3.DOWN)
  if hit: high=maxf(high,rec.pos.y+hit.position.y)
 return high

# Wrap the grid as we walk so only newly visible rows need height queries.
func populate(index,previous,reset):
 var data=layers[index].multimesh
 var size=SIZE if index==0 else 16
 var stride=size*size
 var rng=RandomNumberGenerator.new()
 var bounds=AABB(g.pos-Vector3(23,65,23),Vector3(46,140,46))
 data.custom_aabb=bounds
 var splashes=layers[1].multimesh
 if index==0: splashes.custom_aabb=bounds
 var center=Vector2i(size/2,size/2)
 var old=Rect2i(previous-center,Vector2i(size,size))
 for j in data.instance_count:
  var cell=anchor+Vector2i(j%size,(j/size)%size)-center
  if not reset and old.has_point(cell): continue
  var level=j/stride
  var i=posmod(cell.x,size)+posmod(cell.y,size)*size+level*stride
  rng.seed=hash(Vector3i(cell.x,cell.y,index*4+level))
  var pt=Vector2(cell)+Vector2(rng.randf(),rng.randf())
  var floor_y=surface(pt)
  var pos=Vector3(pt.x,floor_y,pt.y)
  var xf=Transform3D(Basis.IDENTITY,pos)
  var seed_data=Color(rng.randf(),rng.randf(),rng.randf(),rng.randf())
  data.set_instance_transform(i,xf)
  data.set_instance_custom_data(i,seed_data)
  # Share impact position and phase with the first layer of drops.
  if index==0 and i<splashes.instance_count:
   splashes.set_instance_transform(i,xf)
   splashes.set_instance_custom_data(i,seed_data)

func update_field(s):
 var at=Vector2i(floori(g.pos.x),floori(g.pos.z))
 var wet=s.rain>.015
 var reset=revision!=g.world.land_revision or piece_count!=g.builder.pieces.size()
 if reset or (at-anchor).length_squared()>=9 or (wet and not had_rain):
  var previous=anchor
  anchor=at
  revision=g.world.land_revision
  piece_count=g.builder.pieces.size()
  roof_index()
  if wet:
   populate(0,previous,reset or not had_rain)
  populate(2,previous,reset)
  populate(3,previous,reset)
 had_rain=wet
 var cap=g.world.wilds.cap
 var drifting=cap.density*(.18+.15*cap.garden+.67*cap.concentration) if not s.sheltered else 0.
 var strength=[s.rain,s.rain,maxf(drifting,s.twilight*(1.-s.rain)),maxf(0.,s.flurry-.13)*.34*s.zone]
 for i in layers.size():
  var layer=layers[i]
  layer.visible=strength[i]>.015 and (s.zone>0. or i==2)
  if not layer.visible: continue
  var mat=layer.material_override
  if i==2: mat.set_shader_parameter("spores",cap.density)
  mat.set_shader_parameter("climate",Vector4(strength[i],s.flurry,g.day,fposmod(g.elapsed,3600.)))
 for mat in crowns:
  mat.set_shader_parameter("gust",s.flurry*s.zone)
  mat.set_shader_parameter("wet",s.wet)
