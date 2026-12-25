extends RefCounted

# Coordinates are X east, Z south. The rim is a rounded rectangle carved by
# valleys. Its four cardinal points reach the full 800 by 600 metre span.
const HALF=Vector2(400,300)
const TRAIL=.835
const NAMES={
 "The Needles":Vector2(-244,-172),
 "Amber Reach":Vector2(212,-151),
 "Split Gate":Vector2(266,118),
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
 if p.x>42.: base=base.lerp(Color("cf8753"),smoothstep(42.,170.,p.x)*(.68+.31*a))
 if p.y>82.: base=base.lerp(Color("714a70"),smoothstep(82.,165.,p.y)*.75)
 base=base.lerp(Color("5c4961"),smoothstep(7.,20.,h)*.92)
 var lane=route_dist(p)
 if p.dot(basin.layout.pass_axis)>55.: lane=minf(lane,absf(p.cross(basin.layout.pass_axis)))
 base=base.lerp(Color("e4ab73"),(1.-smoothstep(1.5,6.,lane))*.77)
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
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://basin_ground.gdshader")
 mesh_node.material_override=mat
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
 var data=MultiMesh.new()
 data.transform_format=MultiMesh.TRANSFORM_3D
 data.mesh=mesh
 data.instance_count=batches[kind].size()
 for i in data.instance_count: data.set_instance_transform(i,batches[kind][i])
 var node=MultiMeshInstance3D.new()
 node.multimesh=data
 node.material_override=basin.paint(tone,glow)
 if kind in ["cliffs","light","strata"]: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.visibility_range_end=distance
 basin.add_child(node)

func cone(top,bottom,sides=7):
 var mesh=CylinderMesh.new()
 mesh.height=1.
 mesh.top_radius=top
 mesh.bottom_radius=bottom
 mesh.radial_segments=sides
 mesh.rings=0
 return mesh

func open_ground(p:Vector2,margin:float)->bool:
 return p.length()>63.+margin and distance_left(p)>margin+9. and route_dist(p)>margin+6. and p.distance_to(basin.ISSA_SITE)>margin+10. and (p.dot(basin.layout.pass_axis)<0. or absf(p.cross(basin.layout.pass_axis))>margin+9.)

func pillar(p:Vector2,r:float,h:float):
 var foot=basin.ground(p.x,p.y)
 batch("basalt",foot+Vector3.UP*(h*.5-1.5),Vector3(r,h+3.,r),p.x)
 for band in [.45,.51,.74]:
  var width=r*(1.09-.69*band)
  batch("strata",foot+Vector3.UP*(h*band),Vector3(width,h*.022,width),p.x)
 basin.block(foot,r*.92,h+.5)

func gate(p:Vector2,course:float):
 var side=Vector2.from_angle(course+PI*.5)
 var left=basin.ground(p.x-side.x*10.,p.y-side.y*10.)
 var right=basin.ground(p.x+side.x*10.,p.y+side.y*10.)
 var y=maxf(left.y,right.y)+16.
 for end in [left,right]:
  pillar(Vector2(end.x,end.z),5.4,y-end.y+3.)
 var beam=basin.box(basin,Vector3(p.x,y,p.y),Vector3(24,3.5,5.2),"55445b")
 beam.rotation.y=-course-PI*.5
 var cross=basin.box(basin,beam.position+Vector3.UP*1.9,Vector3(22,.4,4.9),"e29b61",.3)
 cross.rotation.y=beam.rotation.y
 for side_sign in [-1,1]:
  var offset=Vector3(side.x,0,side.y)*side_sign
  for i in 4:
   var rib=basin.box(basin,beam.position+offset*(10.-i*.93)+Vector3.DOWN*(1.6+i*.7),Vector3(3.6,.81,4.8-i*.58),"493852")
   rib.rotation.y=beam.rotation.y
   var inlay=basin.box(basin,rib.position+Vector3.UP*.24,Vector3(3.7,.12,4.95-i*.58),"ffab68",1.2)
   inlay.rotation.y=rib.rotation.y
 for i in range(-2,3):
  var mark=basin.box(basin,beam.position+Vector3(side.x,0,side.y)*i*1.48,Vector3(.68,1.+(2-abs(i))*.55,5.28),"ffbd65",1.7)
  mark.rotation.y=beam.rotation.y
 var body=StaticBody3D.new()
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=Vector3(24,3.8,5.2)
 body.add_child(shape)
 basin.add_child(body)
 body.transform=beam.transform

func scenery():
 for pair in [[.41,242.],[-.68,-235.],[1.76,179.]]:
  gate(Vector2.from_angle(pair[0])*pair[1],pair[0])
 # Keep the original random sequence while clearing the skyline for travel.
 for i in 214:
  for j in 3: rng.randf()
 for j in 90:
  var p=Vector2(rng.randf_range(-366,366),rng.randf_range(-277,277))
  if not open_ground(p,17.): continue
  for i in 5:
   var q=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.,16.)
   if not open_ground(q,5.) or not basin.clear_at(basin.ground(q.x,q.y),4.): continue
   pillar(q,rng.randf_range(1.9,4.6),rng.randf_range(6.,24.))
 # Non-harvestable, luminous sail groves use their own silhouette and seed.
 for j in 88:
  var center=Vector2(rng.randf_range(-370,370),rng.randf_range(-284,284))
  if center.x>90. and j%3!=0: continue
  for i in 18:
   var q=center+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.,34.)
   if not open_ground(q,3.): continue
   var pos=basin.ground(q.x,q.y)
   if not basin.clear_at(pos,2.3): continue
   var h=rng.randf_range(4.,12.)
   var rot=rng.randf()*TAU
   batch("stem",pos+Vector3.UP*(h*.46-.39),Vector3(.55,h+1.4,.55),rot)
   for k in 3:
    var angle=rot+TAU*k/3.
    var crown=pos+Vector3.UP*(h-.6*k)+Vector3.RIGHT.rotated(Vector3.UP,angle)*1.28
    batch("sail",crown,Vector3(4.1,1.44,2.45),angle)
    batch("light",crown+Vector3.UP*.42,Vector3(3.7,.74,2.32),angle)
    batch("tip",crown+Vector3.UP*.82,Vector3(.57,1.18,.57),angle)
   basin.block(pos,.49,h+.9)
 populate("basalt",cone(.24,1.),"483e58")
 populate("strata",cone(.9,1.),"ac7768")
 populate("stem",cone(.31,1.),"352945")
 populate("sail",basin.ball,"346c85")
 populate("light",basin.ball,"55cdd4",.47)
 populate("tip",cone(.08,.86,5),"f2b56d",.67)
 batches.clear()
 meadows()

func meadows():
 # One instanced patch per sector. Distance culling keeps the distant grass cheap.
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 12:
  var a=rng.randf()*TAU
  var p=Vector3.RIGHT.rotated(Vector3.UP,a)*rng.randf_range(.04,.58)
  var w=Vector3(.066,0,0).rotated(Vector3.UP,a)
  st.set_color(Color("17334a"))
  st.add_vertex(p-w-Vector3.UP*.16)
  st.add_vertex(p+w-Vector3.UP*.16)
  st.set_color(Color("84c7aa") if i%5 else Color("ff996b"))
  st.add_vertex(p+Vector3(rng.randf_range(-.19,.19),rng.randf_range(.19,.61),.16))
 var mesh=st.commit()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://basin_meadow.gdshader")
 basin.grass.append(mat)
 for sx in range(-400,400,50):
  for sz in range(-300,300,50):
   var center=Vector2(sx+25,sz+25)
   if distance_left(center)<-34.: continue
   var poses=[]
   for i in 470:
    var p=center+Vector2(rng.randf_range(-25,25),rng.randf_range(-25,25))
    if maxf(absf(p.x),absf(p.y))<39. or distance_left(p)<0. or route_dist(p)<2.4 or (p.dot(basin.layout.pass_axis)>55. and absf(p.cross(basin.layout.pass_axis))<3.): continue
    var patch=sin(p.x*.33+p.y*.2)+cos(p.y*.4-p.x*.17)
    if patch<-.8: continue
    var h=.85+patch*.24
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
   node.visibility_range_end=104.
   basin.add_child(node)
