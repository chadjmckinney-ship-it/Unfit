extends RefCounted

# Shared batches independent of the number of trees or creatures in view.
const SOURCES=12
const TRAILS=12
var banks
var motes
var next_scan=-1.
var origin=Vector3.INF
var emitters=PackedVector4Array()
var branches=PackedVector4Array()
var trails=PackedVector4Array()
var tracks={}
var cursor=0
var next_step=-1.

func reset():
 tracks.clear()
 trails.resize(TRAILS)
 trails.fill(Vector4.ZERO)
 next_step=-1.
 next_scan=-1.
 origin=Vector3.INF
 if daylight: daylight.hide()
 if banks:
  banks.hide()
  motes.hide()

func batch(w,shader,count,seed_value):
 var node=MultiMeshInstance3D.new()
 var data=MultiMesh.new()
 data.transform_format=MultiMesh.TRANSFORM_3D
 data.use_custom_data=true
 data.mesh=QuadMesh.new()
 data.instance_count=count
 data.custom_aabb=AABB(Vector3(-64,-48,-64),Vector3(128,96,128))
 var rng=RandomNumberGenerator.new()
 rng.seed=seed_value
 for i in count:
  data.set_instance_transform(i,Transform3D.IDENTITY)
  data.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
 node.multimesh=data
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.material_override=ShaderMaterial.new()
 node.material_override.shader=shader
 if shader==preload("res://cinder_banks.gdshader"):
  data.mesh.subdivide_width=18
  node.material_override.set_shader_parameter("grain",w.relief_texture())
 w.add_child(node)
 return node

func sources(g):
 var wild=g.world.wilds
 var c=wild.cell(Vector2(g.pos.x,g.pos.z))
 var near=[]
 for y in range(-1,2):
  for x in range(-1,2):
   var id=c+Vector2i(x,y)
   var tile=wild.tiles.get(id,wild.rim_tiles.get(id))
   if not tile: continue
   for tree in tile.trees:
    if tree.taken or tree.pos.distance_squared_to(g.pos)>43.*43.: continue
    near.append(tree)
 near.sort_custom(func(a,b):return a.pos.distance_squared_to(g.pos)<b.pos.distance_squared_to(g.pos))
 emitters.resize(SOURCES)
 emitters.fill(Vector4.ZERO)
 branches.resize(SOURCES)
 branches.fill(Vector4.ZERO)
 for i in mini(near.size(),SOURCES):
  var tree=near[i]
  var lean=Vector2.from_angle((tree.variant%2)*2.31+.71)*(2.73 if tree.variant>=2 else 1.76)
  var at=tree.pos+tree.pose.basis*Vector3(lean.x,0.,lean.y)
  emitters[i]=Vector4(at.x,at.y+tree.height,at.z,tree.scale)
  # Match the first low fan on the branching mesh.
  if tree.variant!=0:
   var side=Vector2.from_angle((tree.variant%2)*2.31+1.71)*5.6
   var branch=tree.pos+tree.pose.basis*Vector3(side.x,7.,side.y)
   branches[i]=Vector4(branch.x,branch.y,branch.z,tree.scale*.46)
 if banks:
  for node in [banks,motes]:
   node.material_override.set_shader_parameter("caps",emitters)
   node.material_override.set_shader_parameter("branches",branches)

func track(id,p,t):
 var pt=Vector2(p.x,p.z)
 var d=pt.distance_squared_to(tracks.get(id,pt))
 if d>0. and d<.50: return
 tracks[id]=pt
 if d==0. or d>6.: return
 trails[cursor]=Vector4(pt.x,pt.y,t,1.)
 cursor=(cursor+1)%TRAILS

func footsteps(g,t):
 if t<next_step and next_step-t<.15: return
 next_step=t+.10
 if trails.is_empty(): trails.resize(TRAILS)
 if g.player.is_on_floor() and absf(g.pos.y-g.world.height(g.pos.x,g.pos.z))<.45:
  track(0,g.pos,t)
 else: tracks.erase(0)
 var present={0:true}
 for c in g.creatures.all:
  if c.hp<=0. or c.position.distance_squared_to(g.pos)>19.*19.: continue
  var id=c.get_instance_id()
  present[id]=true
  track(id,c.position,t)
 for id in tracks.keys():
  if not present.has(id): tracks.erase(id)
 g.world.wilds.surface.set_shader_parameter("steps",trails)

# One depth-aware pass over the daylight forest. Cache a small patch
# of the streamed terrain grid, rebuilding only at a cell crossing.
const GRID=13
var ground_map
var patch=Vector2.INF
var daylight
var night_quad
var spray_mesh

func day_banks(s,b):
 var g=s.g
 var w=s.w
 var amount=b.strength*g.day
 if amount<.001:
  if daylight: daylight.hide()
  return
 if not daylight:
  daylight=MeshInstance3D.new()
  daylight.name="DaylightSpores"
  daylight.mesh=QuadMesh.new()
  daylight.mesh.size=Vector2(2.,2.)
  daylight.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  daylight.extra_cull_margin=64.
  var paint=ShaderMaterial.new()
  paint.shader=preload("res://cinder_daylight.gdshader")
  paint.render_priority=-5
  paint.set_shader_parameter("grid_span",GRID*w.wilds.STEP)
  paint.set_shader_parameter("grain",w.relief_texture())
  daylight.material_override=paint
  w.add_child(daylight)
 daylight.show()
 daylight.position=g.pos
 var mat=daylight.material_override
 var wild=w.wilds
 var center=Vector2(g.pos.x,g.pos.z).snapped(Vector2.ONE*wild.STEP)
 if center!=patch:
  patch=center
  var heights=Image.create(GRID,GRID,false,Image.FORMAT_RF)
  for y in GRID:
   for x in GRID:
    var p=patch+Vector2(x-GRID/2,y-GRID/2)*wild.STEP
    var cell=wild.cell(p)
    var tile=wild.tiles.get(cell)
    var h
    if tile:
     var uv=((p-Vector2(cell)*wild.TILE+Vector2.ONE*wild.HALF)/wild.STEP).round().clampf(0.,wild.CELLS)
     h=tile.verts[int(uv.y)*(wild.CELLS+1)+int(uv.x)].y
    else: h=w.height(p.x,p.y)
    heights.set_pixel(x,y,Color(h,0,0))
  if not ground_map:
   ground_map=ImageTexture.create_from_image(heights)
   mat.set_shader_parameter("terrain",ground_map)
  else: ground_map.update(heights)
  mat.set_shader_parameter("grid_origin",patch)
 mat.set_shader_parameter("sunlight",w.sun.global_basis.z)
 mat.set_shader_parameter("slices",[6,9,14,20][w.quality])
 mat.set_shader_parameter("amount",amount)
 mat.set_shader_parameter("observer",g.pos)
 mat.set_shader_parameter("clock",g.elapsed)

func draw(s,b):
 day_banks(s,b)
 var g=s.g
 var w=s.w
 var t=g.elapsed
 var active=maxf(b.wind,b.night)
 if active<.001:
  if next_step>=0. or next_scan>=0.: reset()
  return
 if b.night>0.: footsteps(g,t)
 if not banks:
  banks=batch(w,preload("res://cinder_banks.gdshader"),60,1489)
  motes=batch(w,preload("res://cinder_motes.gdshader"),14400,1729)
  spray_mesh=banks.multimesh.mesh
  night_quad=QuadMesh.new()
 if b.wind>.001 and (t>=next_scan or next_scan-t>.52 or origin.distance_squared_to(g.pos)>16.):
  next_scan=t+.5
  origin=g.pos
  sources(g)
 banks.visible=b.wind>.001
 if banks.visible:
  var mesh=spray_mesh if g.day>.5 else night_quad
  if banks.multimesh.mesh!=mesh: banks.multimesh.mesh=mesh
 motes.visible=not s.sheltered
 banks.multimesh.visible_instance_count=[22,32,46,60][w.quality]
 motes.multimesh.visible_instance_count=[2400,4800,8400,14400][w.quality] if b.wind>.001 else [360,720,1080,1440][w.quality]
 for node in [banks,motes]:
  if not node.visible: continue
  node.position=g.pos
  var mat=node.material_override
  mat.set_shader_parameter("observer",g.pos)
  mat.set_shader_parameter("weather",Vector4(1.-g.day,b.strength,b.wind,t))
  mat.set_shader_parameter("calm",b.night)
