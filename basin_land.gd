extends RefCounted

# Coordinates are X east, Z south. The rim is a rounded rectangle carved by
# valleys. Its four cardinal points reach the full 800 by 600 metre span.
const HALF=Vector2(400,300)
const TRAIL=.835
const NAMES={
 "The Needles":Vector2(-244,-172),
 "Amber Reach":Vector2(212,-151),
 "Sunward Flats":Vector2(266,118),
 "Driftwood":Vector2(-207,124),
 "The Narrows":Vector2(-36,211),
 "Glass Spine":Vector2(28,-220)}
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
 elif p.dot(axis)>0.:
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

func tone(p:Vector2,h:float)->Color:
 var a=sin(.052*p.x+.027*p.y)*cos(.061*p.y)
 var b=.5+.35*a+.15*sin(.24*p.x-.15*p.y)
 var base=Color("245665").lerp(Color("52a69c"),b)
 if p.x>42.: base=base.lerp(Color("cf8753"),smoothstep(42.,170.,p.x)*(.58+.36*a))
 if p.y>82.: base=base.lerp(Color("714a70"),smoothstep(82.,165.,p.y)*.75)
 base=base.lerp(Color("5c4961"),smoothstep(7.,20.,h)*.92)
 # Only the first waystation has a worn approach. Natural valleys and
 # the Strider's patrol remain traversable without marking a road.
 if p.dot(basin.layout.pass_axis)>55.:
  var lane=absf(p.cross(basin.layout.pass_axis))
  var worn=.22+.15*sin(p.x*.071+p.y*.13)+.09*cos(p.y*.22)
  base=base.lerp(Color("bf956e"),(1.-smoothstep(.5,4.6,lane))*maxf(.04,worn))
 return base.lerp(Color("655069"),1.-smoothstep(54.,74.,maxf(absf(p.x),absf(p.y))))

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
   colors.append(tone(p,h))
   if i==0 or j==0 or (i>94 and i<=202 and j>94 and j<=202): continue
   indices.append_array(PackedInt32Array([k-n-1,k-n,k,k-n-1,k,k-1]))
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
 scenery()

func _build_mesh():
 var n=axes.size()
 var normals=PackedVector3Array()
 for j in n:
  for i in n:
   var k=j*n+i
   var dx=points[mini(k+1,j*n+n-1)]-points[maxi(k-1,j*n)]
   var dz=points[mini(k+n,(n-1)*n+i)]-points[maxi(k-n,i)]
   normals.append(dz.cross(dx).normalized())
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_VERTEX]=points
 arr[Mesh.ARRAY_COLOR]=colors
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

func batch(kind,point,scale,rot=0.):
 if not batches.has(kind): batches[kind]=[]
 batches[kind].append(Transform3D(Basis(Vector3.UP,rot).scaled_local(scale),point))

func populate(kind,mesh,tone,glow=0.,distance=0.):
 if not batches.has(kind): return
 # Keep distant stands out of the near shadow cascades.
 var sectors={}
 for pose in batches[kind]:
  var tile=Vector2i(floori(pose.origin.x/96.),floori(pose.origin.z/96.))
  if not sectors.has(tile): sectors[tile]=[]
  sectors[tile].append(pose)
 var shared=basin.paint(tone,glow)
 if kind.begins_with("basalt"): shared=basin.flora.rock_mat
 elif kind=="stem": shared=basin.forest.bark
 for poses in sectors.values():
  var data=MultiMesh.new()
  data.transform_format=MultiMesh.TRANSFORM_3D
  data.mesh=mesh
  data.instance_count=poses.size()
  for i in data.instance_count: data.set_instance_transform(i,poses[i])
  var node=MultiMeshInstance3D.new()
  node.multimesh=data
  node.material_override=shared
  node.visibility_range_end=distance
  basin.add_child(node)

func open_ground(p:Vector2,margin:float)->bool:
 return p.length()>63.+margin and distance_left(p)>margin+9. and route_dist(p)>margin+6. and p.distance_to(basin.ISSA_SITE)>margin+10. and (p.dot(basin.layout.pass_axis)<0. or absf(p.cross(basin.layout.pass_axis))>margin+9.)

func pillar(p:Vector2,r:float,h:float):
 var foot=basin.ground(p.x,p.y)
 var style=posmod(hash(p),4)
 batch("basalt"+str(style),foot+Vector3.UP*(h*.5-1.5),Vector3(r,h+3.,r),p.x)
 basin.block(foot,r*.92,h+.5)

static func crag(id):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var sides=13
 var bands=[[0.,1.04],[.22,.99],[.34,.81],[.38,.84],[.41,.71],[.58,.67],[.65,.62],[.68,.54],[.8,.52],[.84,.43],[.94,.41],[.995,.31],[1.,.001]]
 for k in bands.size():
  var t=bands[k][0]
  var radius=bands[k][1]
  for i in sides+1:
   var a=TAU*i/sides
   var ripple=sin(3.*a+id)+.32*cos(6.*a+id)
   var r=radius*(.96+.12*ripple+.056*sin(k*3.+i%sides))
   var x=cos(a)*r+t*.19*sin(id*1.4)
   var z=sin(a)*r+.19*t*t*cos(id*2.6)
   var y=t-.5+minf(radius,.45)*(.056*sin(a+.5*k)+.024*ripple)
   st.add_vertex(Vector3(x,y,z))
   if i>0 and k>0:
    var j=(k-1)*(sides+1)+i-1
    for index in [j,j+1,j+sides+1,j+sides+1,j+1,j+sides+2]: st.add_index(index)
 st.generate_normals()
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
 # Non-harvestable, luminous sail groves use their own silhouette and seed.
 for j in 88:
  var center=Vector2(rng.randf_range(-370,370),rng.randf_range(-284,284))
  if center.x>90. and j%3!=0: continue
  for i in 18:
   var q=center+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.,34.)
   if not open_ground(q,3.): continue
   var pos=basin.ground(q.x,q.y)
   if not scatter_clear(pos,2.3,exclusions): continue
   var h=rng.randf_range(4.,12.)
   var rot=rng.randf()*TAU
   batch("stem",pos+Vector3.UP*(h*.46-.39),Vector3(.55,h+1.4,.55),rot)
   for k in 3:
    var angle=rot+TAU*k/3.
    var crown=pos+Vector3.UP*(h-.6*k)+Vector3.RIGHT.rotated(Vector3.UP,angle)*1.28
    var length=3.82+.54*sin(angle+h)
    batch("sail",crown,Vector3(length,1.96+.66*cos(h+angle),2.71),angle)
    var fan=angle+1.06
    var lower=pos+Vector3.UP*(h-.51*k-.43)+Vector3.RIGHT.rotated(Vector3.UP,fan)*1.07
    batch("sail",lower,Vector3(3.45,1.34,2.14),fan)
    batch("tip",crown+Vector3.RIGHT.rotated(Vector3.UP,angle)*.72+Vector3.UP*.18,Vector3(.28,.87,.28),angle)
   basin.block(pos,.49,h+.9)
 for i in 4: populate("basalt"+str(i),crag(i),"483e58")
 populate("stem",basin.forest.stalk(),"352945")
 populate("sail",basin.forest.sail(),"346c85")
 populate("tip",basin.ball,"f2b56d",.67)
 batches.clear()
 meadows()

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
 for sx in range(-400,400,50):
  for sz in range(-300,300,50):
   var center=Vector2(sx+25,sz+25)
   if distance_left(center)<-34.: continue
   var poses=[]
   for i in 1420:
    var p=center+Vector2(rng.randf_range(-25,25),rng.randf_range(-25,25))
    if maxf(absf(p.x),absf(p.y))<47. or distance_left(p)<0.: continue
    var patch=sin(p.x*.33+p.y*.2)+cos(p.y*.4-p.x*.17)
    if patch<-.8: continue
    var h=.92+patch*.17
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
   node.visibility_range_end=69.
   basin.add_child(node)
