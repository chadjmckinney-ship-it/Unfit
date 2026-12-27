extends RefCounted

# Coordinates are X east, Z south. The rim is a rounded rectangle carved by
# valleys. Its four cardinal points reach the full 800 by 600 metre span.
const HALF=Vector2(400,300)
const TRAIL=.835
const LABELS=["Open meadows","Woodland","Rocky highlands"]
# Packed X = woodland, Y = rock. Meadow is the remaining weight.
var cover=PackedVector2Array()
var places={}
var trees=[]
var spires=[]
var crag_meshes=[]
var stalk_meshes=[]
var axes=PackedFloat32Array()
var samples=PackedFloat32Array()
var points=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var mesh_node
var col_shape
var rng=RandomNumberGenerator.new()
var basin
var batches={}

static func edge_radius(angle:float)->float:
 var a=cos(angle)/HALF.x
 var b=sin(angle)/HALF.y
 var r=1./sqrt(sqrt(a*a*a*a+b*b*b*b))
 var bay=.089+.054*sin(angle*5.+.7)+.028*cos(angle*11.-.4)+.019*sin(angle*17.)
 return r*(1.-bay*pow(sin(2.*angle),2))

static func distance_left(p:Vector2)->float:
 return edge_radius(p.angle())-p.length()

static func at_angle(angle:float)->Vector2:
 return Vector2.from_angle(angle)*edge_radius(angle)*TRAIL

static func shortcut(p:Vector2)->float:
 # Three valley crossings converge near the wreck.
 return minf(absf(p.x*.6288+p.y*.7776),minf(absf(p.y*.9171-p.x*.3986),absf(p.x*.9822+p.y*.1881)))

static func loop_dist(p:Vector2)->float:
 return absf(p.length()-TRAIL*edge_radius(p.angle()))

static func route_dist(p:Vector2)->float:
 return minf(loop_dist(p)*.66,shortcut(p))

func raw(p:Vector2)->float:
 var r=p.length()
 # Match every edge vertex of the original square, including all four corners.
 var extent=maxf(absf(p.x),absf(p.y))
 if extent<=54.: return basin.legacy_height(p.x,p.y)
 var x=p.x
 var z=p.y
 var border=edge_radius(p.angle())
 var phase=basin.layout.phases
 var a=sin(.019*x+.003*z+phase.x)*cos(.022*z-.006*x+phase.y)
 var b=sin(.041*z+.034*x+phase.y)+.65*cos(.029*x-.061*z+phase.x)
 var slopes=5.+8.*a+2.2*b+.45*sin(.137*x+.073*z)
 var valley=absf(z-112.-33.*sin(.022*x))
 slopes-=10.*(1.-smoothstep(4.,32.,valley))
 slopes+=13.*smoothstep(98.,184.,-z)*(.6+.4*cos(x*.052))
 var lane=minf(absf(r-TRAIL*border)*.66,shortcut(p))
 var h=lerpf(4.+1.9*a,slopes,smoothstep(7.,44.,lane))
 # Broad passes through the rim. The final row matches streamed tiles.
 var gap=smoothstep(8.,37.,minf(shortcut(p),absf(z)))
 h+=smoothstep(-24.,20.,r-border)*(22.+6.*b)*gap
 h=lerpf(h,8.,smoothstep(0.,88.,r-border))
 h=lerpf(h,8.,smoothstep(412.,430.,extent))
 var axis=basin.layout.pass_axis
 if basin.layout.key=="":
  if x>0.: h=lerpf(h,8.,smoothstep(270.,385.,x)*(1.-smoothstep(7.,32.,absf(z))))
 elif basin.layout.generator<4 and p.dot(axis)>0.:
  h=lerpf(h,4.+4.*smoothstep(120.,300.,p.dot(axis)),1.-smoothstep(8.,34.,absf(p.cross(axis))))
 h=lerpf(h,4.,1.-smoothstep(7.,23.,p.distance_to(basin.ISSA_SITE)))
 if extent<86.: h=lerpf(basin.legacy_height(x,z),h,smoothstep(54.,86.,extent))
 return h

# Exactly the same 1 m cell boundaries as the old mesh in the middle.
# Sample the same triangle and diagonal as the collision surface elsewhere.
func axis_cell(t:float)->int:
 if t< -54.: return clampi(floori((t+430.)*.25),0,93)
 if t<54.: return floori(t)+148
 return clampi(202+floori((t-54.)*.25),202,295)

func height(x:float,z:float)->float:
 var i=axis_cell(x)
 var j=axis_cell(z)
 var n=axes.size()
 var k=j*n+i
 var u=(x-axes[i])/(axes[i+1]-axes[i])
 var v=(z-axes[j])/(axes[j+1]-axes[j])
 return samples[k]*(1.-maxf(u,v))+samples[k+n+1]*minf(u,v)+samples[k+(1 if u>v else n)]*absf(u-v)

# Stamp the actual seed's tree stands and rock groups onto the terrain grid.
# Geometry, vegetation and survey use the same continuous distribution.
func influence(center:Vector2,radius:float,forest:bool):
 var n=axes.size()
 for j in range(axis_cell(center.y-radius),axis_cell(center.y+radius)+2):
  for i in range(axis_cell(center.x-radius),axis_cell(center.x+radius)+2):
   var k=j*n+i
   var d=center.distance_to(Vector2(axes[i],axes[j]))
   if d>=radius: continue
   var amount=1.-smoothstep(0.,radius,d)
   var weight=cover[k]
   if forest: weight.x+=(1.-weight.x)*amount*.64
   else: weight.y+=(1.-weight.y)*amount*.94
   cover[k]=weight

func paint_land():
 var n=axes.size()
 cover.resize(n*n)
 for p in trees: influence(p,24.,true)
 for p in spires: influence(p,36.,false)
 var candidates=[[],[],[]]
 for j in n:
  for i in n:
   var k=j*n+i
   var p=Vector2(axes[i],axes[j])
   var h=samples[k]
   var edge=distance_left(p)
   var outside=smoothstep(49.,84.,p.length())*smoothstep(-12.,11.,edge)
   var rock=maxf(cover[k].y,smoothstep(10.,23.,h)*.85)*outside
   var wood=cover[k].x*(1.-rock)*outside
   cover[k]=Vector2(wood,rock)
   var variation=sin(.052*p.x+.027*p.y)*cos(.061*p.y+basin.layout.phases.x)
   var grass=Color("356d68").lerp(Color("829653"),.38+.33*variation)
   var tint=grass*(1.-wood-rock)+Color("21494a")*wood+Color("756465")*rock
   colors.append(Color("655069").lerp(tint,smoothstep(54.,74.,maxf(absf(p.x),absf(p.y)))))
   # Label representative stands away from the rescue markers and rim.
   if edge<45. or p.length()<185. or absf(p.x)>312. or absf(p.y)>251.: continue
   var id=dominant(cover[k])
   var weight=[1.-wood-rock,wood,rock][id]
   var score=weight+.13*variation+.09*sin(p.y*.034+basin.layout.phases.y)
   candidates[id].append([score,p])
 # Reserve the SOS callout and separate labels even on tightly packed seeds.
 var pod=basin.ISSA_SITE
 var sos=Rect2(pod+Vector2(21,19 if pod.y>0. else -48),Vector2(126,24))
 var reserved=[sos.grow(9.),Rect2(-401,-299,78,77),Rect2(-401,228,150,72)]
 for id in [2,1,0]:
  var best=-INF
  for sample in candidates[id]:
   if sample[0]<=best: continue
   var box=Rect2(sample[1]-Vector2(83,17),Vector2(166,29))
   if reserved.any(func(r):return r.intersects(box)): continue
   best=sample[0]
   places[LABELS[id]]=sample[1]
  if places.has(LABELS[id]):
   reserved.append(Rect2(places[LABELS[id]]-Vector2(83,17),Vector2(166,29)).grow(5.))

func weights(p:Vector2)->Vector2:
 var i=axis_cell(p.x)
 var j=axis_cell(p.y)
 var n=axes.size()
 var k=j*n+i
 var u=(p.x-axes[i])/(axes[i+1]-axes[i])
 var v=(p.y-axes[j])/(axes[j+1]-axes[j])
 return cover[k].lerp(cover[k+1],u).lerp(cover[k+n].lerp(cover[k+n+1],u),v)

func dominant(pair:Vector2)->int:
 return Vector3(1.-pair.x-pair.y,pair.x,pair.y).max_axis_index()

func chart(p:Vector2,base:Color)->Color:
 var pair=weights(p)
 return base.lerp(Color("194a42"),pair.x*.89).lerp(Color("b39381"),pair.y*.82)

func build(w):
 basin=w
 rng.seed=basin.layout.stream(840116)
 for x in range(-430,-54,4): axes.append(x)
 for x in range(-54,54): axes.append(x)
 for x in range(54,431,4): axes.append(x)
 var n=axes.size()
 samples.resize(n*n)
 points=PackedVector3Array()
 colors=PackedColorArray()
 indices=PackedInt32Array()
 for j in n:
  for i in n:
   var p=Vector2(axes[i],axes[j])
   var h=raw(p)
   var k=j*n+i
   samples[k]=h
   points.append(Vector3(p.x,h,p.y))
   if i==0 or j==0 or (i>94 and i<=202 and j>94 and j<=202): continue
   indices.append_array(PackedInt32Array([k-n-1,k-n,k,k-n-1,k,k-1]))
 scenery()
 paint_land()
 meadows()
 var mesh=_build_mesh()
 mesh_node=MeshInstance3D.new()
 mesh_node.mesh=mesh
 mesh_node.material_override=basin.terrain_mat
 basin.add_child(mesh_node)
 var body=StaticBody3D.new()
 col_shape=CollisionShape3D.new()
 col_shape.shape=mesh.create_trimesh_shape()
 body.add_child(col_shape)
 basin.add_child(body)
 var route=PackedVector3Array()
 for i in 720:
  var p=at_angle(TAU*i/720.)
  route.append(basin.ground(p.x,p.y))
 basin.strider_route=route

func _build_mesh():
 var n=axes.size()
 var normals=PackedVector3Array()
 var grading=PackedVector2Array()
 for j in n:
  for i in n:
   var k=j*n+i
   var dx=points[mini(k+1,j*n+n-1)]-points[maxi(k-1,j*n)]
   var dz=points[mini(k+n,(n-1)*n+i)]-points[maxi(k-n,i)]
   normals.append(dz.cross(dx).normalized())
   grading.append(Vector2(minf(.82,absf(basin.edit_offset(axes[i],axes[j]))*.7),0.))
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_VERTEX]=points
 arr[Mesh.ARRAY_COLOR]=colors
 arr[Mesh.ARRAY_TEX_UV]=grading
 arr[Mesh.ARRAY_TEX_UV2]=cover
 arr[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 return mesh

func refresh_area(min_x,max_x,min_z,max_z):
 if samples.is_empty() or not mesh_node: return
 var n=axes.size()
 var changed=false
 for j in n:
  var z=axes[j]
  if z<min_z-4. or z>max_z+4.: continue
  for i in n:
   var x=axes[i]
   if x<min_x-4. or x>max_x+4.: continue
   var k=j*n+i
   var p=Vector2(x,z)
   var h=raw(p)+basin.edit_offset(x,z)
   if not is_equal_approx(samples[k],h):
    samples[k]=h
    points[k].y=h
    changed=true
 if changed:
  var mesh=_build_mesh()
  mesh_node.mesh=mesh
  col_shape.shape=mesh.create_trimesh_shape()

func batch(kind,point,scale,rot=0.,tree=null):
 return batch_pose(kind,Transform3D(Basis(Vector3.UP,rot).scaled_local(scale),point),tree)

func batch_pose(kind,pose,tree=null):
 if not batches.has(kind): batches[kind]=[]
 batches[kind].append([pose,tree])
 return pose

func populate(kind,mesh,tone,glow=0.,distance=0.,start=0.):
 if not batches.has(kind): return
 # Keep distant stands out of the near shadow cascades.
 var sectors={}
 for entry in batches[kind]:
  var pose=entry[0]
  var tile=Vector2i(floori(pose.origin.x/48.),floori(pose.origin.z/48.))
  if not sectors.has(tile): sectors[tile]=[]
  sectors[tile].append(entry)
 var shared=basin.paint(tone,glow)
 if kind.begins_with("basalt"): shared=basin.flora.rock_mat
 elif kind.begins_with("stem"): shared=basin.forest.bark
 for poses in sectors.values():
  var data=MultiMesh.new()
  data.transform_format=MultiMesh.TRANSFORM_3D
  data.mesh=mesh
  data.instance_count=poses.size()
  var node=MultiMeshInstance3D.new()
  for i in data.instance_count:
   var entry=poses[i]
   data.set_instance_transform(i,entry[0])
   # Remember both detail levels so felling removes only this tree.
   if entry[1]!=null: entry[1].slices.append([node,i,entry[0],start==0.])
  node.multimesh=data
  node.material_override=shared
  # Use identical bounds for the close and distant versions of a stand.
  # Both then switch at exactly the same camera position.
  if start>0. or kind=="sail" or kind.begins_with("stem"):
   var bounds=AABB(poses[0][0].origin,Vector3.ZERO)
   for pose in poses: bounds=bounds.expand(pose[0].origin)
   node.custom_aabb=bounds.grow(14.)
  node.visibility_range_begin=start
  node.visibility_range_end=distance
  node.visibility_range_begin_margin=1.5 if start>0. else 0.
  node.visibility_range_end_margin=1.5 if distance>0. else 0.
  if start>0.: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  basin.add_child(node)

func open_ground(p:Vector2,margin:float)->bool:
 return p.length()>63.+margin and distance_left(p)>margin+9. and route_dist(p)>margin+6. and p.distance_to(basin.ISSA_SITE)>margin+10. and (basin.layout.generator>=4 or p.dot(basin.layout.pass_axis)<0. or absf(p.cross(basin.layout.pass_axis))>margin+9.)

func pillar(p:Vector2,r:float,h:float):
 spires.append(p)
 var foot=basin.ground(p.x,p.y)
 var style=posmod(hash(p),7)
 var center=foot+Vector3.UP*(h*.5-1.5)
 var extent=Vector3(r,h+3.,r)
 var pose=batch("basalt"+str(style),center,extent,p.x)
 basin.register_block(foot,r*.92,basin.surface_shape(crag_meshes[style]),pose)
 # Fallen slabs are confined to the base of the crag.
 for j in 11:
  var offset=Vector2.from_angle(j*2.4+p.x)*r*(.65+.37*absf(sin(p.y+j)))
  var at=basin.ground(p.x+offset.x,p.y+offset.y)
  var size=r*(.11+.155*absf(cos(j*1.68+p.y)))
  batch("basalt_chip",at-Vector3.UP*size*.25,Vector3(size,size*.97,size*.74),j+p.y)

# Split a weathered outcrop into a central stack and leaning buttresses.
# Keep the footprint within the original pillar's clearance.
static func crag(id):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var geology=RandomNumberGenerator.new()
 geology.seed=181+id
 for shaft in 7:
  var main=shaft==0
  var sides=12 if main else 7
  var heading=TAU*shaft/6.+geology.randf_range(-.29,.29)
  var axis=Vector3(cos(heading),0,sin(heading))
  var core=Vector3.ZERO if main else axis*geology.randf_range(.46,.69)
  var span=1. if main else geology.randf_range(.27,.48)
  var height=1. if main else geology.randf_range(.26,.96)
  var shear=Vector3(.14*sin(id*3.),0,.18*cos(id*2.))
  var courses=geology.randi_range(5,8) if main else 4
  var ledge=geology.randf_range(.26,.75)
  var top=geology.randf_range(.21,.56) if main else .42
  var last=[]
  for step in range(courses*3+1):
   var t=float(step)/(courses*3)
   var radius=span*(lerpf(.96,top+.16,pow(t,.61))-.16*smoothstep(ledge,ledge+.074,t))
   radius*=1.-.042*sin(13.*t+id+shaft)
   if step==courses*3: radius*=.83
   var band=[]
   for i in sides:
    var a=i*TAU/sides+.055*sin(step*.43+id+i)
    var r=radius*(.96+.12*sin(a*3.+id)+.09*cos(5.*a+shaft)+.022*sin(i+step*.93))
    var y=t+.023*cos(a+id+.21*step)+.009*sin(4.*a+shaft)
    var center=core*(1.-.37*t)+shear*t*height
    var point=center+Vector3(r*cos(a),y*height-.5,r*sin(a))
    band.append(point)
   if step:
    for i in sides:
     var next=(i+1)%sides
     var verts=[last[i],last[next],band[i],band[next]]
     var normal=(verts[2]-verts[0]).cross(verts[1]-verts[0]).normalized()
     normal.y=clampf(normal.y,-.18,.54)
     for idx in [0,1,2,2,1,3]:
      var radial=verts[idx]-core
      radial.y=0.
      st.set_normal(normal.lerp(radial.normalized(),.21).normalized())
      st.add_vertex(verts[idx])
   last=band
  st.set_normal(Vector3.UP)
  for i in range(1,sides-1):
   for k in [0,i,i+1]: st.add_vertex(last[k])
 st.index()
 return st.commit()

# In existing worlds, six former support footprints affected which scatter
# candidates consumed random draws. Preserve that sequence only while placing
# scenery. No world blocker, body, player movement or building restriction.
func scatter_clear(p:Vector3,r:float,exclusions:Array)->bool:
 if not basin.clear_at(p,r): return false
 for center in exclusions:
  if Vector2(p.x-center.x,p.z-center.y).length()<r+5.4*.92: return false
 return true

func scenery():
 for i in 7: crag_meshes.append(crag(i))
 for i in 3: stalk_meshes.append(basin.forest.stalk(i,true))
 var exclusions=[]
 if basin.layout.generator<=3:
  for pair in [[.41,242.],[-.68,-235.],[1.76,179.]]:
   var center=Vector2.from_angle(pair[0])*pair[1]
   var offset=Vector2.from_angle(pair[0]+PI*.5)*10.
   exclusions.append(center-offset)
   exclusions.append(center+offset)
 # Keep the original random sequence while clearing the skyline for travel.
 for i in 214:
  for j in 3: rng.randf()
 for j in 90:
  var p=Vector2(rng.randf_range(-366,366),rng.randf_range(-277,277))
  if not open_ground(p,17.): continue
  for i in 5:
   var q=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.,16.)
   if not open_ground(q,5.) or not scatter_clear(basin.ground(q.x,q.y),4.,exclusions): continue
   pillar(q,rng.randf_range(1.9,4.6),rng.randf_range(6.,24.))
 # Luminous sail groves use their own silhouette and seed.
 for j in 88:
  var center=Vector2(rng.randf_range(-370,370),rng.randf_range(-284,284))
  if center.x>90. and j%3!=0: continue
  for i in 18:
   var q=center+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.,34.)
   if not open_ground(q,3.): continue
   var pos=basin.ground(q.x,q.y)
   if not scatter_clear(pos,2.3,exclusions): continue
   trees.append(q)
   var h=rng.randf_range(4.,12.)
   var rot=rng.randf()*TAU
   var width=.95+.19*sin(rot*3.+h)
   var style=posmod(hash(q),3)
   var size=Vector3(width,h/8.,width)
   var pose=Transform3D(Basis(Vector3.UP,rot).scaled_local(size),pos)
   var block=basin.register_block(pos,.49,basin.surface_shape(stalk_meshes[style]),pose)
   var tree=basin.timber.register_sail(pos,h,width,block)
   batch_pose("stem"+str(style),pose,tree)
   for k in 6:
    var angle=rot+TAU*k/6.
    var upper=k%2==0
    var axis=Vector3.RIGHT.rotated(Vector3.UP,angle)
    var level=(7.83-.14*floorf(k*.5)-(0. if upper else 1.12))*h/8.
    var length=(4.55 if upper else 3.76)+.72*cos(h+angle)
    var crown=pos+Vector3.UP*(level+.13)+axis*(length*.45)
    batch("sail",crown,Vector3(length,1.79+.72*cos(h+angle),length*.72),angle,tree)
    if upper:
     var drop=crown+axis*(length*.14)-Vector3.UP*.09
     batch("tip",drop,Vector3.ONE*(.88+.29*sin(rot+angle)),angle,tree)
 for i in 7: populate("basalt"+str(i),crag_meshes[i],"483e58")
 populate("basalt_chip",basin.flora.stone(4),"483e58",0.,145.)
 for v in 3:
  populate("stem"+str(v),stalk_meshes[v],"352945",0.,94.)
  populate("stem"+str(v),basin.forest.stalk(v,false),"352945",0.,0.,94.)
 populate("sail",basin.forest.sail(true),"346c85",0.,94.)
 populate("sail",basin.forest.sail(false),"346c85",0.,0.,94.)
 populate("tip",basin.forest.pendant(),"f2b56d",.67,115.)
 batches.clear()

func meadows():
 # One instanced patch per sector. Distance culling keeps the distant grass cheap.
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 19:
  var a=rng.randf()*TAU
  var p=Vector3.RIGHT.rotated(Vector3.UP,a)*rng.randf_range(.02,.56)
  var tip=Color(.043,.31,.22).lerp(Color(.35,.65,.44),rng.randf())
  if i%11==0: tip=Color(.67,.29,.093)
  basin.flora.blade(st,p-Vector3.UP*.115,a,rng.randf_range(.29,.72),.034,tip,.185)
 st.index()
 var mesh=st.commit()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://basin_meadow.gdshader")
 basin.grass.append(mat)
 basin.flora.meadow=mat
 mat.set_shader_parameter("reach",basin.flora.DISTANCES[basin.quality])
 for sx in range(-400,400,50):
  for sz in range(-300,300,50):
   var center=Vector2(sx+25,sz+25)
   if distance_left(center)<-34.: continue
   var poses=[]
   for i in 1020:
    var p=center+Vector2(rng.randf_range(-25,25),rng.randf_range(-25,25))
    if distance_left(p)<0.: continue
    var patch=sin(p.x*.33+p.y*.2)+cos(p.y*.4-p.x*.17)
    var blend=weights(p)
    if patch<-.95+1.61*blend.y: continue
    var h=1.13+patch*.17-.31*blend.y
    poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(1.,h,1.)),basin.ground(p.x,p.y)))
   if poses.is_empty(): continue
   var data=MultiMesh.new()
   data.transform_format=MultiMesh.TRANSFORM_3D
   data.mesh=mesh
   data.instance_count=poses.size()
   for i in poses.size(): data.set_instance_transform(i,poses[i])
   var node=MultiMeshInstance3D.new()
   node.multimesh=data
   node.material_override=mat
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   node.visibility_range_end=137.
   basin.add_child(node)
