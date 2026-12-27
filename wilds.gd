extends Node3D
# All chart and save coordinates are in metres relative to the wreck valley.
const VALLEY=preload("res://basin_land.gd")
const Geo=preload("res://geography.gd")
const WIDTH_KM=30
const SOIL=[Color("523551"),Color("cc925e"),Color("5e938a"),Color("655979")]
const CANOPY=[Color("985565"),Color("8bbccb"),Color("225573"),Color("b5d8e3")]
const LIMIT=WIDTH_KM*500.
const TILE=preload("res://world_layout.gd").TILE
const HALF=86
const STEP=8.6
const CELLS=20
const RADIUS=3
const NAMES=["Landfall Basin","The Capwood","Glass Flats","Drowned Shelf","The High Quiet"]
const ZONES=[["Rain meadows","Sail groves"],["Cinder Canopy","Spore Gardens"],["Copper dunes","Mirror fields"],["Shell banks","Tidal pools"],["Blue moraine","Ice needles"]]
const COLORS=[["28685f","598d77"],["523551","985565"],["cc925e","8bbccb"],["5e938a","225573"],["655979","b5d8e3"]]
const SITES=["Waystation","Survey wreck","Array ruins","Settlement","Cave"]
var layout
var first_cell:Vector2i
var site_seed:int
var scenery_seed:int
var w
var macro=FastNoiseLite.new()
var detail=FastNoiseLite.new()
var tiles={}
var rim_tiles={}
var site_cache={}
var pending=[]
var previews={}
var sector=Vector2i(99999,99999)
var surface=ShaderMaterial.new()
var horizon=MeshInstance3D.new()
var trunk=CylinderMesh.new()
var peak=CylinderMesh.new()
var leaf=SphereMesh.new()
var indices=PackedInt32Array()
var chunks_built=0 # Also invalidates cached navigation when a streamed obstacle changes.
var cap=preload("res://capwood.gd").new()

func setup(basin):
 w=basin
 layout=w.layout
 cap.setup(w)
 first_cell=cell(layout.station)
 site_seed=layout.stream(59731)
 scenery_seed=layout.stream(1091)
 macro.seed=layout.stream(93021)
 macro.frequency=.00094
 macro.fractal_octaves=3
 detail.seed=layout.stream(1034)
 detail.frequency=.008
 detail.fractal_octaves=2
 surface.shader=preload("res://wilds.gdshader")
 w.Surfaces.bind_material(surface,w.Surfaces.SOIL)
 surface.set_shader_parameter("coastal",layout.generator>=2)
 for shape in [peak,trunk]:
  shape.height=1.
  shape.radial_segments=6
  shape.rings=0
  shape.bottom_radius=1.
 peak.top_radius=.13
 trunk.top_radius=.62
 leaf.radial_segments=9
 leaf.rings=4
 for z in CELLS:
  for x in CELLS:
   var k=z*(CELLS+1)+x
   indices.append_array(PackedInt32Array([k,k+1,k+CELLS+2,k,k+CELLS+2,k+CELLS+1]))
 add_child(horizon)
 # The rounded Basin ends before its square collision mesh. These 16
 # border patches live with the permanent floor and its obstacle index.
 for x in range(-2,3):
  for z in range(-2,3):
   if maxi(absi(x),absi(z))==2: fringe(Vector2i(x,z))
 stream(Vector2.ZERO)

# A coarse, visual-only extension meets the outermost row of the loaded
# terrain. The inner ring shares its 8.6 m vertex spacing with live tiles.
func extend_horizon():
 var at=Vector2(sector)*TILE
 horizon.position=Vector3(at.x,0.,at.y)
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var half=(RADIUS+.5)*TILE
 for side in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
  var across=side.orthogonal()
  var step_count=(RADIUS*2+1)*CELLS
  var prev=[]
  for i in step_count+1:
   var strip=[]
   var ray=side+across*(2.*i/step_count-1.)
   for edge in 4:
    var off=ray*(half+edge*145.)
    var color=Color("65556d")
    var h:float
    if layout.terrain:
     var p=at+off
     var geo=layout.terrain.sample(p)
     h=natural_height(p,maxf(absf(p.x),absf(p.y))-430.,geo.x)
     var mix=layout.terrain.blend(p,geo)
     color=Geo.tint(mix,SOIL).lerp(Geo.tint(mix,CANOPY),.5)
     color.a=1.-geo.z
    else: h=raw(at+off)
    strip.append([Vector3(off.x,h-0.04,off.y),color])
   if i>0:
    for k in 3:
     for v in [prev[k],prev[k+1],strip[k+1],prev[k],strip[k+1],strip[k]]:
      mesh.set_color(v[1])
      mesh.set_normal(Vector3.UP)
      mesh.add_vertex(v[0])
   prev=strip
 horizon.mesh=mesh.commit()
 horizon.material_override=surface
 horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func cell(p:Vector2)->Vector2i:
 return Vector2i(((p+Vector2.ONE*HALF)/TILE).floor())

func index_at(p:Vector2)->int:
 if maxf(absf(p.x),absf(p.y))<=400. and VALLEY.distance_left(p)>=0.: return 0
 if layout.terrain: return Geo.dominant(layout.terrain.blend(p,layout.terrain.sample(p)))
 # Legacy only. Warped hexagonal provinces keep the terrain contiguous across tile seams.
 var a=layout.province_point(p)
 var row=roundi(a.y/layout.spacing.y)
 var region=1
 var best=INF
 for j in range(row-1,row+2):
  var sx=(posmod(j,2)*.5)*layout.spacing.x
  var i=roundi((a.x-sx)/layout.spacing.x)
  var province=Vector2(i*layout.spacing.x+sx,j*layout.spacing.y)
  var d=province.distance_squared_to(a)
  if d<best:
   best=d
   region=layout.regions[posmod(i+j*2+floori(j*.5),4)]
 return region

func zone_at(p:Vector2)->int:
 if index_at(p)==1: return int(cap.field(self,p).y>=.5)
 return generic_zone(p)

func generic_zone(p:Vector2)->int:
 return 1 if macro.get_noise_2d(p.x+3210.,p.y-7410.)+detail.get_noise_2d(p.x,p.y)*.22>0 else 0

func lookup(id):
 if not site_cache.has(id):
  if site_cache.size()>384: site_cache.clear()
  site_cache[id]=site(id)
 return site_cache[id]

func pool_at(p:Vector2,forest:float,garden:float)->float:
 if garden<.55 or forest<.01 or layout.on_pass(p,18.,881.): return 0.
 return cap.habitat.pool(p,garden)*forest*smoothstep(465.,526.,maxf(absf(p.x),absf(p.y)))

func water_at(p:Vector2)->float:
 return wetness(p,layout.terrain.sample(p).z if layout.terrain else layout.water(p))

func wetness(p:Vector2,water:float)->float:
 if water<=0.: return 0.
 var site_here=lookup(cell(p))
 if site_here: water*=smoothstep(31.,52.,p.distance_to(site_here.p))
 return water

func raw(p:Vector2)->float:
 var edge=maxf(absf(p.x),absf(p.y))-430.
 if edge<=0.: return 8.
 if layout.terrain: return natural_height(p,edge,layout.terrain.sample(p).x)
 var large=macro.get_noise_2d(p.x,p.y)
 var small=detail.get_noise_2d(p.x,p.y)
 var ridges=macro.get_noise_2d(p.x-4100.,p.y+7650.)
 var h=large*70.+small*7.+38.*ridges*ridges-2.8*water_at(p)
 # Level the immediate footprint without introducing jumps at tile boundaries.
 if edge>95.:
  var id=cell(p)
  var point=lookup(id)
  if point:
   var d=p.distance_to(point.p)
   if d<46. and id!=first_cell:
    var q=point.p
    var m=macro.get_noise_2d(q.x-4100.,q.y+7650.)
    var plateau=macro.get_noise_2d(q.x,q.y)*70.+detail.get_noise_2d(q.x,q.y)*7.+38.*m*m
    h=lerpf(plateau,h,smoothstep(24.,46.,d))
 # A low, wide pass from the valley leads to the first waystation.
 var along=p.dot(layout.pass_axis)
 var pass_width=1.-(1.-smoothstep(10.,76.,absf(p.cross(layout.pass_axis))))*smoothstep(310.,430.,along)
 if along>720.: pass_width=maxf(pass_width,smoothstep(720.,840.,along))
 return 8.+h*smoothstep(0.,190.,edge)*pass_width

func natural_height(p:Vector2,edge:float,h:float)->float:
 var point=lookup(cell(p))
 if point:
  var d=p.distance_to(point.p)
  if d<50. and point.p!=layout.station:
   h=lerpf(layout.terrain.sample(point.p).x,h,smoothstep(24.,50.,d))
 var along=p.dot(layout.pass_axis)
 var pass_blend=1.-smoothstep(10.,82.,absf(p.cross(layout.pass_axis)))
 pass_blend*=smoothstep(310.,430.,along)*(1.-smoothstep(745.,902.,along))
 return lerpf(8.,h,smoothstep(0.,190.,edge)*(1.-pass_blend))

func altitude(p:Vector2)->float:
 var start=Vector2(cell(p))*TILE-Vector2.ONE*HALF
 var q=(p-start)/STEP
 var base=q.floor()
 var frac=q-base
 var a=start+base*STEP
 var b=a+Vector2.ONE*STEP
 var c=Vector2(b.x,a.y) if frac.x>frac.y else Vector2(a.x,b.y)
 return raw(a)*(1.-maxf(frac.x,frac.y))+raw(b)*minf(frac.x,frac.y)+raw(c)*absf(frac.x-frac.y)

# Fill each queued tile with a fan. Match every border vertex to the full
# mesh so distant ridges stay connected even on the first frame of travel.
func preview(id:Vector2i):
 var at=Vector2(id)*TILE
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var centre=Vector3(0.,raw(at),0.)
 var tint=Color(COLORS[index_at(at)][0])
 var previous=Vector3.ZERO
 for side in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
  for i in CELLS+1:
   var off=side*HALF-side.orthogonal()*(i*STEP-HALF)
   var point=Vector3(off.x,raw(at+off),off.y)
   if i>0:
    for vertex in [centre,previous,point]:
     mesh.set_color(tint)
     mesh.set_normal(Vector3.UP)
     mesh.add_vertex(vertex)
   previous=point
 var patch=MeshInstance3D.new()
 patch.position=Vector3(at.x,0.,at.y)
 patch.mesh=mesh.commit()
 patch.material_override=surface
 patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(patch)
 previews[id]=patch

func stream(p:Vector2):
 var centre=cell(p)
 if sector==centre: return
 sector=centre
 extend_horizon()
 pending.clear()
 for patch in previews.values(): patch.queue_free()
 previews.clear()
 for id in tiles.keys():
  var diff=(id-centre).abs()
  if maxi(diff.x,diff.y)>RADIUS:
   w.timber.park(tiles[id])
   remove_child(tiles[id].node)
   tiles[id].node.queue_free()
   tiles.erase(id)
 for ring in RADIUS+1:
  for y in range(-ring,ring+1):
   for x in range(-ring,ring+1):
    if maxi(absi(x),absi(y))!=ring: continue
    var id=centre+Vector2i(x,y)
    if tiles.has(id) or (absi(id.x)<=2 and absi(id.y)<=2): continue
    if ring<=1: generate(id)
    else:
     preview(id)
     pending.append(id)

func _process(_dt):
 if pending.is_empty(): return
 var start=Time.get_ticks_usec()
 while not pending.is_empty():
  var id=pending.pop_front()
  generate(id)
  previews[id].queue_free()
  previews.erase(id)
  if Time.get_ticks_usec()-start>2400: break

func fringe(id):
 var at=Vector2(id)*TILE
 var root=Node3D.new()
 root.position=Vector3(at.x,0.,at.y)
 add_child(root)
 var body=StaticBody3D.new()
 root.add_child(body)
 var data={"node":root,"blocks":[],"crops":[]}
 rim_tiles[id]=data
 cap.scatter(self,id,at,data,body,PackedVector3Array(),[],[])
 var start=w.blockers.size()
 for b in data.blocks:
  w.blockers.append(Vector3(b.x+at.x,b.y,b.z+at.y))
 for tree in data.trees: tree.blocker_idx+=start
 cap.understory(self,id,at,data)
 cap.apply_harvest(self,data)

func generate(id):
 var at=Vector2(id)*TILE
 var root=Node3D.new()
 root.position=Vector3(at.x,0,at.y)
 add_child(root)
 var data={"node":root,"blocks":[],"crops":[]}
 tiles[id]=data
 chunks_built+=1
 var verts=PackedVector3Array()
 var colors=PackedColorArray()
 var cover=PackedVector2Array()
 var water_mask=PackedFloat32Array()
 var normals=PackedVector3Array()
 var n=CELLS+1
 for j in n:
  for i in n:
   var offset=Vector2(i,j)*STEP-Vector2.ONE*HALF
   var p=at+offset
   var geo=layout.terrain.sample(p) if layout.terrain else Vector4.ZERO
   var h=natural_height(p,maxf(absf(p.x),absf(p.y))-430.,geo.x) if layout.terrain else raw(p)
   var tone=clampf(.5+macro.get_noise_2d(p.x+3210.,p.y-7410.)*2.+.4*detail.get_noise_2d(p.x,p.y),0.,1.)
   var tint:Color
   var forest=0.
   if layout.terrain:
    var weights=layout.terrain.blend(p,geo)
    forest=weights.x
    tint=Geo.tint(weights,SOIL).lerp(Geo.tint(weights,CANOPY),tone)
    tint=tint.lerp(Color("e3edf7"),smoothstep(185.,304.,h)*.86*(weights.w if layout.generator>=3 else 1.))
   else:
    var b=index_at(p)
    forest=float(b==1)
    geo=Vector4(64.,0.,layout.water(p),0.)
    tint=Color(COLORS[b][0]).lerp(Color(COLORS[b][1]),tone)
   tint=tint.lerp(Color("72576a"),1.-smoothstep(0.,65.,maxf(absf(p.x),absf(p.y))-430.))
   if layout.on_pass(p,8.,840.): tint=tint.lerp(Color("e9a658"),(1.-smoothstep(1.,8.,absf(p.cross(layout.pass_axis))))*.88)
   var garden=cap.habitat.garden(p,geo) if forest>0. else 0.
   var pool=pool_at(p,forest,garden)
   var water=wetness(p,maxf(geo.z,pool))
   cover.append(Vector2(forest,garden))
   water_mask.append(water)
   tint=tint.lerp(Color("2096af"),water)
   tint.a=1.-water
   verts.append(Vector3(offset.x,h,offset.y))
   colors.append(tint)
 for j in n:
  for i in n:
   var k=j*n+i
   var dx=verts[mini(k+1,j*n+n-1)]-verts[maxi(k-1,j*n)]
   var dz=verts[mini(k+n,(n-1)*n+i)]-verts[maxi(k-n,i)]
   normals.append(dz.cross(dx).normalized())
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=verts
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_COLOR]=colors
 arr[Mesh.ARRAY_TEX_UV]=cover
 arr[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 var ground=MeshInstance3D.new()
 ground.mesh=mesh
 ground.material_override=surface
 root.add_child(ground)
 var body=StaticBody3D.new()
 root.add_child(body)
 var shape=CollisionShape3D.new()
 shape.shape=mesh.create_trimesh_shape()
 body.add_child(shape)
 data.verts=verts
 data.cover=cover
 data.water=water_mask
 cap.scatter(self,id,at,data,body,verts,cover,water_mask)
 scenery(id,at,data,body,verts)
 cap.ore.scatter(self,id,at,data)
 cap.basalt.scatter(self,id,at,data)
 cap.understory(self,id,at,data)
 cap.apply_harvest(self,data)

func site(id:Vector2i):
 if layout.landmarks.has(id): return layout.landmarks[id]
 if absi(id.x)<=3 and absi(id.y)<=3: return {}
 # A reproducible site per five-by-five group, outside the tutorial biome.
 if posmod(id.x,5) in [0,4] or posmod(id.y,5) in [0,4]: return {}
 var q=Vector2i(floori(id.x/5.),floori(id.y/5.))
 var r=RandomNumberGenerator.new()
 r.seed=site_seed+q.x*43771+q.y*17447
 var chosen=q*5+Vector2i(r.randi_range(1,3),r.randi_range(1,3))
 if chosen!=id: return {}
 var p=Vector2(id)*TILE+Vector2(r.randf_range(-30.,30.),r.randf_range(-30.,30.))
 if maxf(absf(p.x),absf(p.y))>LIMIT-45.: return {}
 if layout.terrain:
  var geo=layout.terrain.sample(p)
  if geo.z>.02 or geo.x< -6.: return {}
  for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
   if layout.terrain.sample(p+dir*32.).z>.1: return {}
 if index_at(p)==0: return {}
 return {"p":p,"kind":posmod(q.x+q.y*2,5) if layout.key=="" else r.randi_range(0,4)}

static func code(id:Vector2i):
 return "%d,%d"%[id.x,id.y]

static func decode(s:String):
 var parts=s.split(",")
 if parts.size()!=2: return Vector2i.ZERO
 return Vector2i(parts[0].to_int(),parts[1].to_int())

func obstacle(data,body,p,rise,radius):
 var col=CollisionShape3D.new()
 var shape=CylinderShape3D.new()
 shape.height=rise+1.
 shape.radius=radius
 col.shape=shape
 col.position=p+Vector3.UP*(rise*.5-.5)
 body.add_child(col)
 data.blocks.append(Vector3(p.x,radius,p.z))

func clear(p:Vector3,r:float):
 var id=cell(Vector2(p.x,p.z))
 for x in range(id.x-1,id.x+2):
  for z in range(id.y-1,id.y+2):
   var key=Vector2i(x,z)
   if not tiles.has(key): continue
   var ref=p-tiles[key].node.position
   for b in tiles[key].blocks:
    if Vector2(b.x-ref.x,b.z-ref.z).length_squared()<(b.y+r)*(b.y+r): return false
 return true

func instance(batch,shape,tone,glow,point,size,rot=0.):
 var key=[shape,tone,glow]
 if not batch.has(key): batch[key]=[]
 batch[key].append(Transform3D(Basis(Vector3.UP,rot).scaled_local(size),point))

func plant_height(at:Vector2,verts:PackedVector3Array,q:Vector2)->float:
 if verts.is_empty(): return w.land.height(at.x+q.x,at.y+q.y)
 return tile_height(verts,q)

func tile_height(verts:PackedVector3Array,q:Vector2)->float:
 # Use the very same triangles as the renderer and collision shape for
 # scattering. Avoid recomputing the drainage profile for each plant.
 var uv=(q+Vector2.ONE*HALF)/STEP
 var base=uv.floor()
 var delta=uv-base
 var k=int(base.y)*(CELLS+1)+int(base.x)
 var side=k+(1 if delta.x>delta.y else CELLS+1)
 return verts[k].y*(1.-maxf(delta.x,delta.y))+verts[k+CELLS+2].y*minf(delta.x,delta.y)+verts[side].y*absf(delta.x-delta.y)

func scenery(id,at,data,body,verts):
 var r=RandomNumberGenerator.new()
 r.seed=scenery_seed+id.x*105943+id.y*7207
 var batch={}
 var point=lookup(id)
 var region=index_at(at)
 var grove=generic_zone(at)
 var count=91 if layout.terrain else [32,75,27,31,32][region]+grove*16
 for i in count:
  var q=Vector2(r.randf_range(-82.,82.),r.randf_range(-82.,82.))
  var p=at+q
  var geo=layout.terrain.sample(p) if layout.terrain else Vector4.ZERO
  if layout.on_pass(p,12.,840.) or (geo.z if layout.terrain else water_at(p))>.38: continue
  if point and point.p.distance_to(p)<25.: continue
  var b:int
  if layout.terrain:
   b=layout.terrain.cover(layout.terrain.blend(p,geo),r.randf())
   grove=generic_zone(p)
   if r.randf()*91.>[32,75,27,31,32][b]+grove*16: continue
  else: b=index_at(p)
  var loc=Vector3(q.x,tile_height(verts,q) if layout.terrain else altitude(p),q.y)
  var h=r.randf_range(4.,13.)*(1.+.45*grove)
  var a=r.randf()*TAU
  if b==1: continue
  if b==0:
   instance(batch,trunk,"39304b",0.,loc+Vector3.UP*(h*.5-.65),Vector3(.68,h+1.8,.68),a)
   var top=loc+Vector3.UP*h
   var tint="65b0a7"
   instance(batch,leaf,tint,.09,top,Vector3(h*.86,h*.38,h*.84),a)
   instance(batch,leaf,"7cf5e5",.7,top-Vector3.UP*h*.055,Vector3(h*.89,h*.07,h*.87),a)
   for j in 3:
    var side=Vector3.RIGHT.rotated(Vector3.UP,a+j*TAU/3.)
    instance(batch,leaf,tint,.09,top+side*h*.31-Vector3.UP*h*.16,Vector3(h*.4,h*.17,h*.38),a)
   obstacle(data,body,loc,h,.59)
  elif b==3:
   for j in 4:
    var side=Vector3.RIGHT.rotated(Vector3.UP,a+j*.43)
    instance(batch,peak,"e98c78",.12,loc+side*j*.53+Vector3.UP*h*.19,Vector3(.48,h*(.48+j*.12),.48),a)
   instance(batch,leaf,"58cbcc",.32,loc+Vector3.UP*h*.44,Vector3(2.5,.55,2.5))
   obstacle(data,body,loc,h*.56,1.)
  else:
   var ice=b==4
   var scale=r.randf_range(.8,2.8)
   var tint="a3c7ec" if ice else "54bdcc"
   if ice: h*=1.65
   instance(batch,peak,tint,.13,loc+Vector3.UP*(h*.5-1.),Vector3(scale,h+3.,scale*.79),a)
   instance(batch,peak,"f6e4b4" if not ice else "aaa5e7",.36,loc+Vector3.UP*h*.7,Vector3(scale*.64,h*.08,scale*.57),a)
   obstacle(data,body,loc,h,scale*.9)
 for i in 165:
  var q=Vector2(r.randf_range(-85.,85.),r.randf_range(-85.,85.))
  var p=at+q
  var geo=layout.terrain.sample(p) if layout.terrain else Vector4.ZERO
  if layout.on_pass(p,6.,840.) or (geo.z if layout.terrain else water_at(p))>.38: continue
  if point and point.p.distance_to(p)<23.: continue
  var loc=Vector3(q.x,tile_height(verts,q) if layout.terrain else altitude(p),q.y)
  var a=r.randf()*TAU
  var scale=r.randf_range(.35,1.55)
  var kind=layout.terrain.cover(layout.terrain.blend(p,geo),r.randf()) if layout.terrain else region
  if kind==1: continue
  var tint=tint_for_brush(kind)
  for j in 3:
   var side=Vector3.RIGHT.rotated(Vector3.UP,a+j*TAU/3.)
   instance(batch,peak,tint,.1,loc+side*scale*.37+Vector3.UP*scale*.19,Vector3(.22,scale*(.88-j*.21),.22),a)
 for key in batch:
  var m=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.mesh=key[0]
  m.instance_count=batch[key].size()
  for i in m.instance_count: m.set_instance_transform(i,batch[key][i])
  var group=MultiMeshInstance3D.new()
  group.multimesh=m
  group.material_override=w.paint(key[1],key[2])
  group.visibility_range_end=135. if key[1]==tint_for_brush(region) or (layout.terrain and key[2]==.1) else 435.
  group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  data.node.add_child(group)
 if point: build_site(data,body,at,point)

func tint_for_brush(region):
 return ["54b384","e49377","ffe7a8","68ead6","c3d4f2"][region]

func build_site(data,body,at,point):
 var p=point.p
 var foot=Vector3(p.x-at.x,altitude(p),p.y-at.y)
 var site_root=w.group(data.node,foot)
 var kind=point.kind
 var accent=["61ffd6","ffab59","c19cff","ffdf7b","71bcff"][kind]
 var base="2a3852"
 for i in 3:
  w.taper(site_root,Vector3.UP*(.13-i*.52),2.2+i*.44,2.53+i*.44,.68,base,0.,8)
 w.taper(site_root,Vector3.UP*.46,1.96,2.11,.11,accent,.9,8)
 w.taper(site_root,Vector3.UP*1.36,.61,.96,1.78,"445772")
 w.orb(site_root,Vector3.UP*2.61,Vector3.ONE*1.45,accent,1.65)
 w.rod(site_root,Vector3.UP*3.,Vector3.UP*39.,.063,accent,1.8)
 obstacle(data,body,foot,3.,1.)
 match kind:
  0:
   for i in 5:
    # Align the gap between pillars with the trail from the wreck.
    var a=i*TAU/5.-(layout.pass_axis.angle() if point.p==layout.station else 0.)
    var pos=Vector3.RIGHT.rotated(Vector3.UP,a)*6.8
    w.taper(site_root,pos+Vector3.UP*3.9,.6,1.2,12.,base)
    w.taper(site_root,pos+Vector3.UP*8.25,.97,.97,.35,accent,1.3)
    w.box(site_root,pos+Vector3.UP*8.95,Vector3(5.,.72,7.9),"b8824c").rotation.y=a
    obstacle(data,body,foot+pos,9.,1.)
   w.taper(site_root,Vector3.UP*9.5,2.,7.,1.8,"384860")
   for i in 4:
    w.taper(site_root,Vector3.UP*(11.+i*1.44),.87,.97,.38,accent,1.7,8)
  1:
   var frame=w.group(site_root,Vector3(0,1.,-7.))
   frame.rotation.z=.37
   w.box(frame,Vector3.ZERO,Vector3(18.,4.2,6.),"a9b3bc")
   w.box(frame,Vector3(0,1.,2.8),Vector3(16.,1.1,.8),"b54c30")
   for i in 5:
    w.box(frame,Vector3(2.*i-1.,.39,3.06),Vector3(1.5,1.3,.6),base)
   for side in [-1,1]:
    w.taper(frame,Vector3(side*5.,3.,-1.),.57,1.71,7.,"463c4d")
   for x in range(-8,9,3): obstacle(data,body,foot+Vector3(x,0,-7),5.,2.8)
  2:
   for i in 9:
    var a=i*TAU/9.
    var pos=Vector3.RIGHT.rotated(Vector3.UP,a)*9.8
    var h=8.+5.*sin(a*3.)
    w.box(site_root,pos+Vector3.UP*(h*.5-1.),Vector3(1.9,h+4.,1.9),base).rotation.y=a
    w.orb(site_root,pos+Vector3.UP*(h+1.1),Vector3.ONE*1.8,accent,1.35)
    obstacle(data,body,foot+pos,h+1.1,1.)
   for i in 3:
    var hoop=TorusMesh.new()
    hoop.inner_radius=4.1+i*1.7
    hoop.outer_radius=hoop.inner_radius+.39
    w.part(site_root,hoop,Vector3.UP*(10.+i*2.1),Vector3.ONE,accent,.73).rotation.z=i*.16
  3:
   # A town of survey shelters around a heated public depot.
   for i in 7:
    var a=i*TAU/7.+.34
    var offset=Vector3.RIGHT.rotated(Vector3.UP,a)*(14. if i%2 else 18.)
    var hut=w.group(site_root,offset)
    hut.rotation.y=a-PI/2.
    var height=4.+(i%3)*1.7
    w.taper(hut,Vector3.UP*(height*.5-1.),3.5,4.1,height+2.,"63516a",0.,8)
    w.taper(hut,Vector3.UP*(height+.6),2.6,4.67,1.5,"365763",0.,8)
    w.taper(hut,Vector3.UP*(height-.5),3.66,3.75,.52,accent,.74,8)
    w.box(hut,Vector3(0,1.4,3.8),Vector3(2.2,3.,.39),"1e3546")
    w.box(hut,Vector3(0,2.91,3.99),Vector3(2.31,.27,.33),accent,1.1)
    w.rod(hut,Vector3.UP*height,Vector3.UP*(height+3.+i),.097,"24315b")
    w.orb(hut,Vector3.UP*(height+3.+i),Vector3.ONE*.6,accent,1.7)
    obstacle(data,body,foot+offset,height+1.,3.85)
   for i in 3:
    var a=i*TAU/3.
    var off=Vector3.RIGHT.rotated(Vector3.UP,a)*6.
    w.taper(site_root,off+Vector3.UP*2.6,.16,.27,6.5,base)
    w.orb(site_root,off+Vector3.UP*5.8,Vector3(1.5,2.,1.5),accent,1.)
    w.lamp(site_root,off+Vector3.UP*4.1,accent,1.1,8.)
   w.taper(site_root,Vector3.UP*5.7,1.,7.,1.6,"bf774e")
  4:
   # Open south-facing basalt grotto. Walk through the mouth to the core.
   for j in range(-3,6):
    var z=j*3.1
    var mid=sin(z*.27)*1.4
    for side in [-1,1]:
     var offset=Vector3(mid+side*(7.1+.85*sin(j*1.1)),0,z)
     var h=8.+3.*cos(j*.64)+1.7*side
     w.taper(site_root,offset+Vector3.UP*(h*.5-2.),3.7,5.3,h+5.,"453951",0.,6)
     obstacle(data,body,foot+offset,h,4.)
     var spark=offset-Vector3.RIGHT*side*3.9
     w.taper(site_root,spark+Vector3.UP*1.2,.055,.61,3.+sin(j*2.),accent,.65,6)
    var top=Vector3(mid,7.5+1.6*cos(j*.5),z)
    w.orb(site_root,top,Vector3(22.,7.5,7.),"423650")
    var lid=CollisionShape3D.new()
    lid.shape=BoxShape3D.new()
    lid.shape.size=Vector3(14.,6.,3.2)
    lid.position=foot+top
    body.add_child(lid)
    var tooth=Vector3(mid+1.6*sin(j),top.y-3.5,z)
    w.taper(site_root,tooth,.69,.025,1.88,"534761")
   for x in range(-6,7,3):
    var offset=Vector3(x,0,-11.8)
    w.taper(site_root,offset+Vector3.UP*3.,3.,4.2,12.,"453951")
    obstacle(data,body,foot+offset,9.,3.3)
   w.lamp(site_root,Vector3(0,2.5,1.),accent,3.,9.)
