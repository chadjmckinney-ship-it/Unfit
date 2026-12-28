extends RefCounted

# Independent streams for the visual layers, including after terrain grading.
const TILE=12
var patches={}
var meshes=[]
var materials=[]
var scatter=RandomNumberGenerator.new()

func blade(st,base,angle,h,w,tip,bend):
 var dir=Vector3(cos(angle),0,sin(angle))
 var across=dir.cross(Vector3.UP)*w
 var mid=base+Vector3.UP*h*.62+dir*bend*.29
 var end=base+Vector3.UP*h+dir*bend
 var root=Color(.012,.042,.044)
 var half=root.lerp(tip,.61)
 var normal=(Vector3.UP-dir*.47).normalized()
 st.set_normal(normal)
 for v in [base-across,base+across,mid+across*.71,base-across,mid+across*.71,mid-across*.71,mid-across*.71,mid+across*.71,end]:
  var t=clampf((v.y-base.y)/h,0.,1.)
  st.set_uv(Vector2(t,0.))
  st.set_color(root if t<.1 else (half if t<.8 else tip))
  st.add_vertex(v)

var quality=2
var meadow:ShaderMaterial
const DISTANCES=[22.,29.,37.,46.]

func set_quality(level):
 quality=level
 if materials.is_empty(): return
 for mat in [materials[0],meadow]: mat.set_shader_parameter("reach",DISTANCES[level])
 for tile in patches:
  configure(patches[tile])

func configure(layers):
 for k in layers.size():
  var node=layers[k]
  var mm=node.multimesh
  var density=[.38,.57,.78,1.][quality] if k!=2 else [.48,.64,.86,1.][quality]
  mm.visible_instance_count=int(mm.instance_count*density)
  var reach=DISTANCES[quality]
  node.visibility_range_end=reach+[0.,5.,-3.,5.,8.][k]
  if k==0 or k==4:
   var split=[9.,13.,17.,22.][quality]
   if k==0: node.visibility_range_end=split
   else: node.visibility_range_begin=split
  var shadow=(quality>=2 and k in [1,3]) or (quality==3 and k==0)
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# One curved rachis with paired, tapered leaflets. Wind weight is based
# on distance from the root, shared by the stem and its leaflets.
func strip(st,a,b,u,v,low,high,t,dt):
 for idx in [0,1,2,2,1,3]:
  var start=idx<2
  var offset=u if start else v
  var p=a if start else b
  st.set_uv(Vector2(t if start else t+dt,0.))
  st.set_color(low if start else high)
  st.set_normal((Vector3.UP+offset.normalized()*(.25 if idx%2 else -.25)).normalized())
  st.add_vertex(p+offset*(1. if idx%2 else -1.))

func fronds(flowers):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in (5 if flowers else 8):
  var d=Vector3(cos(i*2.4),0,sin(i*2.4))
  var across=d.cross(Vector3.UP)
  var h=.42+.14*sin(i*2.)+.075*float(flowers)
  var radius=.19 if flowers else .55+.15*cos(i*2.)
  var old=Vector3.DOWN*.044
  var tip=Color(.19,.56,.29) if not flowers else Color(.81,.63,.24)
  var root=Color(.018,.089,.073)
  for j in range(1,10):
   var t=j/9.
   var p=d*radius*t+Vector3.UP*h*(t if flowers else sin(t*2.54))
   var color=root.lerp(tip,t)
   strip(st,old,p,across*.012,across*.009,root.lerp(tip,t-.11),color,t-.11,.11)
   old=p
   if j<2: continue
   if flowers:
    if j<6: continue
    for k in 3:
     var out=d.rotated(Vector3.UP,k*TAU/3.+t*9.)
     var bud=p+out*.032+Vector3.UP*.034
     var width=out.cross(Vector3.UP)*.021
     strip(st,p,bud,width*.07,width,Color(.6,.16,.023),Color(1.,.58,.092),t,.02)
     strip(st,bud,bud+Vector3.UP*.035,width,width*.04,Color(1.,.58,.092),Color(1.,.89,.42),t+.02,.02)
   else:
    for side in [-1,1]:
     var end=p+(side*across+d*(.4+t)+Vector3.UP*.34)*(.159*sin(t*2.91))
     strip(st,p,end,(d+Vector3.UP*.47)*.038,d*.004,color*.58,color.lerp(tip,.49),t,.06)
 st.index()
 return st.commit()

func tuft(far_lod):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in (8 if far_lod else 30):
  var angle=i*2.4
  var r=scatter.randf_range(.01,.39)
  var origin=Vector3(cos(angle)*r,-.063,sin(angle)*r)
  var h=scatter.randf_range(.22,.53)
  var tip=Color(.031,.19,.16).lerp(Color(.185,.46,.39),scatter.randf())
  if i%9==0: tip=Color(.48,.57,.32)
  blade(st,origin,angle,h,.061 if far_lod else .016,tip,r*.48+.104)
 st.index()
 return st.commit()

func setup(w):
 scatter.seed=71148
 meshes=[tuft(false),fronds(false),stone(2),fronds(true),tuft(true)]
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://grass.gdshader")
 w.grass.append(mat)
 materials=[mat,mat,rock_mat,mat,mat]
 mat.set_shader_parameter("reach",DISTANCES[quality])
 stream(w,Vector2.ZERO)
 # The title and descent cameras are active before the first weather tick.
 while not pending.is_empty(): add_tile(w,pending.pop_back())

# A fixed-size pool follows the player. Build incoming tiles nearest first.
# A normal crossing only needs the distant edge updated, one tile per frame.
var anchor=Vector2i(9999,9999)
var pending=[]
var spare=[]
var last_quality=-1

func stream(w,p:Vector2):
 var tile=Vector2i((p/TILE).floor())
 if tile!=anchor or quality!=last_quality:
  var radius=ceili((DISTANCES[quality]+23.)/TILE)
  var jump=absi(tile.x-anchor.x)>2 or absi(tile.y-anchor.y)>2
  anchor=tile
  last_quality=quality
  pending.clear()
  var needed={}
  if w.Landscape.distance_left(p)>-95. or w.wilds.cap.habitat:
   for x in range(-radius,radius+1):
    for z in range(-radius,radius+1):
     var key=anchor+Vector2i(x,z)
     var center=(Vector2(key)+Vector2(.5,.5))*TILE
     if center.distance_to(p)>DISTANCES[quality]+23.: continue
     if w.Landscape.distance_left(center)<-10. and (not w.wilds.cap.habitat or w.wilds.cap.field(w.wilds,center).x<.04): continue
     needed[key]=true
     if not patches.has(key): pending.append(key)
  for old in patches.keys():
   if needed.has(old): continue
   var group=patches[old]
   for node in group: node.visible=false
   spare.append(group)
   patches.erase(old)
  pending.sort_custom(func(a,b): return a.distance_squared_to(tile)>b.distance_squared_to(tile))
  if jump:
   while not pending.is_empty() and pending.back().distance_squared_to(tile)<=5:
    add_tile(w,pending.pop_back())
 if not pending.is_empty(): add_tile(w,pending.pop_back())

func add_tile(w,key):
 patches[key]=[] if spare.is_empty() else spare.pop_back()
 scatter_tile(w,key)
 for node in patches[key]: node.visible=true

func refresh(w,area):
 for tile in patches:
  if area.grow(4.).intersects(Rect2(Vector2(tile*TILE),Vector2.ONE*TILE)):
   scatter_tile(w,tile)

func scatter_tile(w,tile):
 var layers=patches[tile]
 var grass_poses=[]
 var rng=RandomNumberGenerator.new()
 rng.seed=hash(Vector3i(tile.x,tile.y,w.layout.stream(3741)))
 var outer=tile.x< -4 or tile.y< -4 or tile.x>=4 or tile.y>=4
 var center=(Vector2(tile)+Vector2(.5,.5))*TILE
 var rim=w.Landscape.distance_left(center)<20.
 # Keep the cook's doorstep clear without changing the seeded scatter rolls.
 var camp=Vector2.INF
 if rim and w.wilds.distress.pods.has(1):
  camp=w.wilds.distress.pods[1].p
 # Issa's pod ploughed its own ground bare, hatch side most of all.
 var crash=preload("res://escape_pod.gd").resting(w)
 var hatch=crash.lerp(w.ISSA_SITE,.8)
 var mix_at=w.land.weights(center) if not rim else Vector2.ZERO
 var counts=[870,26,170,36]
 if outer:
  counts=[870,26+roundi(39.*mix_at.x),170+roundi(97.*mix_at.y),53]
 for k in 4:
  var poses=[]
  for i in counts[k]:
   var p=(Vector2(tile)+Vector2(rng.randf(),rng.randf()))*TILE
   var edge=absf(p.x+.4*p.y-1.4*sin(.38*p.y))
   var age=sin(.51*p.x+.27*p.y)+cos(.6*p.y)
   var scale=rng.randf_range(.55,1.23)
   var rot=rng.randf()*TAU
   var frontier=rim and w.Landscape.distance_left(p)<0.
   var pos:Vector3
   var cover=Vector2.ZERO
   if frontier:
    var wild=w.wilds
    if not wild.cap.habitat: continue
    var id=wild.cell(p)
    var cell=wild.tiles.get(id)
    if cell:
     var local=p-Vector2(id)*wild.TILE
     var uv=(local+Vector2.ONE*wild.HALF)/wild.STEP
     var ix=roundi(uv.y)*(wild.CELLS+1)+roundi(uv.x)
     var f=cell.cover[ix]
     if rng.randf()>f.x or cell.water[ix]>.26: continue
     cover=Vector2((1.-f.y)*.76,.29)
     pos=Vector3(p.x,wild.tile_height(cell.verts,local),p.y)
    else:
     pos=w.ground(p.x,p.y)
   elif outer: cover=w.land.weights(p)
   var wood=cover.x
   var rock=cover.y
   if outer:
    var scatter_roll=rng.randf()
    var patch=sin(.16*p.x+.079*p.y+w.layout.phases.x)+cos(.21*p.y+.034*p.x)
    if k==0:
     if scatter_roll<rock*.76+wood*.24-.12*patch: continue
     scale*=1.15+.15*patch-.25*rock
    if k==1:
     if scatter_roll<.47*rock+.081*patch: continue
     scale*=1.+.27*wood-.4*rock
    if k==2: scale*=1.+rock*(.68+.38*patch)
    if k==3 and scatter_roll<.82*wood+.84*rock: continue
   if k!=2:
    if (edge<rng.randf_range(.95,2.58) and p.length()<rng.randf_range(12.,21.)) or age< -1.7 or absf(w.edit_offset(p.x,p.y))>.065: continue
    scale*=.99+.14*age
   else:
    scale*=rng.randf_range(.022,.095) if not outer and edge<1.53 else rng.randf_range(.04,.19)
   if k==1: scale*=1.22
   if k==3 and age<(.44 if outer else .71): continue
   if frontier and camp.is_finite():
    var rel=p-camp
    if rel.distance_squared_to(preload("res://bodd.gd").OFFSET)<(1. if k==2 else 5.): continue
    if rel.x> -1.83 and rel.x<4.88 and absf(rel.y)<1.67: continue
   if p.distance_squared_to(crash)<(1.6 if k==2 else 5.) or (k!=2 and p.distance_squared_to(hatch)<1.7): continue
   if not frontier: pos=w.ground(p.x,p.y)
   elif w.wilds.cap.discoveries.bare(w.wilds,pos): continue
   if k==2 and outer: pos.y-=scale*.085
   var basis=Basis(Vector3.UP,rot).scaled_local(Vector3(scale,scale*(.68 if k==2 else 1.),scale))
   poses.append(Transform3D(basis,pos))
  if layers.size()<=k:
   var node=MultiMeshInstance3D.new()
   var data=MultiMesh.new()
   data.transform_format=MultiMesh.TRANSFORM_3D
   data.mesh=meshes[k]
   node.multimesh=data
   node.material_override=materials[k]
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   node.visibility_range_end_margin=.8
   w.add_child(node)
   layers.append(node)
  if k==0: grass_poses=poses
  var mm=layers[k].multimesh
  mm.visible_instance_count=-1
  mm.instance_count=poses.size()
  for i in poses.size(): mm.set_instance_transform(i,poses[i])

 # Reuse the same transforms at a distance, swapping 30 blades for eight.
 if layers.size()==4:
  var far_node=layers[0].duplicate()
  far_node.multimesh=MultiMesh.new()
  far_node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  far_node.multimesh.mesh=meshes[4]
  far_node.visibility_range_begin_margin=.8
  w.add_child(far_node)
  layers.append(far_node)
 var far_data=layers[4].multimesh
 far_data.visible_instance_count=-1
 far_data.instance_count=grass_poses.size()
 for i in grass_poses.size(): far_data.set_instance_transform(i,grass_poses[i])
 configure(layers)

var growth_materials={}

# The tips of both collectible species light the way in the dark.
# Keep one batched rosette per pickup and preserve its harvest marker.
func sprout(w,root,count,mineral):
 if not growth_materials.has(mineral):
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://basin_reed.gdshader")
  mat.set_shader_parameter("mineral",mineral)
  mat.set_shader_parameter("strata",w.relief_texture())
  growth_materials[mineral]=mat
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in count:
  var h=w.rng.randf_range(.72 if mineral else .64,1.4)
  var d=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/count)
  var across=d.cross(Vector3.UP)
  var sides=6 if mineral else 10
  var steps=4 if mineral else 14
  var first=j*(steps+1)*(sides+1)
  for k in range(steps+1):
   var t=float(k)/steps
   var y=[0.,.18,.68,.83,1.][k] if mineral else t
   var radius=[.184,.215,.182,.152,.001][k] if mineral else .008+.143*pow(maxf(0.,sin(PI*t)),.78)
   var rise=y*(h+.3 if mineral else h)
   var center=d*(y*j*.19 if mineral else .58*y*y+.095*y)+Vector3.UP*rise
   for q in range(sides+1):
    var u=float(q)/sides
    var a=u*TAU
    var p=center
    if mineral: p+=radius*(cos(a)*across+sin(a)*d)
    else:
     var width=sin(a)
     p+=radius*(width*across+d*(.19*cos(a)+.58*width*width))
     p+=across*.044*sin(5.*t+j)*t
     u=.5+.5*width
    st.set_uv(Vector2(u,y))
    st.add_vertex(p)
    if k and q:
     var idx=first+(k-1)*(sides+1)+q-1
     for off in [0,1,sides+1,sides+1,1,sides+2]: st.add_index(idx+off)
 # Split the crystal facets but interpolate the blade surfaces.
 if mineral: st.deindex()
 st.generate_normals()
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 node.material_override=growth_materials[mineral]
 root.add_child(node)

var rock_mat=ShaderMaterial.new()
var stones={}

func stone(id):
 if stones.has(id): return stones[id]
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Offset, sheared bands leave flat fracture faces and narrow broken lips.
 var previous=[]
 var sides=9
 for ring in 6:
  var points=[]
  for k in sides:
   var a=TAU*k/sides+.11*sin(k*3.+id)
   var radius=[0.,.89,1.,.82,.75,0.][ring]
   radius*=.97+.13*cos(k*2.+id)+.052*sin(7.*a+ring)
   var y=[-.73,-.46,.17,.48,.545,.59][ring]
   y+=.16*cos(a+id)*radius+.054*sin(a*4.)*radius
   var p=Vector3(cos(a)*radius+.13*y,y,sin(a)*radius*.86)
   if ring==0 or ring==5: p=Vector3(0,y,0)
   points.append(p)
  if ring:
   for k in sides:
    var next=(k+1)%sides
    var verts=[previous[k],previous[next],points[k],points[next]]
    var n=(verts[2]-verts[0]).cross(verts[1]-verts[0]).normalized()
    if ring==1: n=(verts[2]-verts[0]).cross(verts[3]-verts[0]).normalized()
    for idx in ([2,0,3] if ring==1 else ([0,1,2] if ring==5 else [0,1,2,2,1,3])):
     st.set_normal(n.lerp(verts[idx].normalized(),.18).normalized())
     st.add_vertex(verts[idx])
  previous=points
 st.index()
 var mesh=st.commit()
 stones[id]=mesh
 return mesh
