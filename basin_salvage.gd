extends RefCounted

# Visuals only. The original hull and wing footprints remain in basin.gd.
var paint={}
var shapes={}
var plumes=[]
const Surfaces=preload("res://landing_surfaces.gd")
var grain
var firelight
var cargo_mesh

func finish(tone):
 if not paint.has(tone):
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://basin_alloy.gdshader")
  mat.set_shader_parameter("strata",grain)
  Surfaces.bind_material(mat,Surfaces.PAINT)
  mat.set_shader_parameter("base",Color(tone))
  mat.set_shader_parameter("metal",.46 if tone in ["39414a","27333c","606c70"] else .17)
  paint[tone]=mat
 return paint[tone]

# Project six inset grids onto a rounded rectangular shell. Use real
# bevel normals so seams catch the sun from a grazing angle.
func shell(size,bevel):
 var key=Vector4(size.x,size.y,size.z,bevel)
 if shapes.has(key): return shapes[key]
 var half_size=size*.5
 var radius=minf(bevel,half_size[half_size.min_axis_index()]*.86)
 var inner=half_size-Vector3.ONE*radius
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var start=0
 for n in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
  var u=Vector3.RIGHT if n.x==0. else Vector3.UP
  var v=u.cross(n)
  for y in [-half_size,-inner,inner,half_size]:
   for x in [-half_size,-inner,inner,half_size]:
    var out=n*half_size+u*x+v*y
    var core=out.clamp(-inner,inner)
    var normal=(out-core).normalized()
    st.set_normal(normal)
    st.add_vertex(core+normal*radius)
  for y in 3:
   for x in 3:
    var k=start+4*y+x
    for idx in [k,k+1,k+4,k+4,k+1,k+5]: st.add_index(idx)
  start+=16
 shapes[key]=st.commit()
 return shapes[key]

func panel(parent,p,size,tone,bevel=.034):
 var node=MeshInstance3D.new()
 node.mesh=shell(size,bevel)
 node.material_override=finish(tone)
 parent.add_child(node)
 node.position=p
 return node

func crate(w,parent):
 if not cargo_mesh:
  var root=Node3D.new()
  panel(root,Vector3(0,.34,0),Vector3(1.32,.67,.92),"e76528",.108)
  panel(root,Vector3(0,.51,0),Vector3(1.34,.055,.94),"27333c")
  panel(root,Vector3(0,.61,0),Vector3(1.34,.153,.94),"ee762d",.064)
  for side in [-1,1]:
   panel(root,Vector3(side*.44,.35,0),Vector3(.125,.739,.986),"27333c",.052)
   panel(root,Vector3(side*.656,.33,0),Vector3(.046,.23,.49),"39414a")
   panel(root,Vector3(side*.676,.38,0),Vector3(.041,.05,.4),"606c70")
   panel(root,Vector3(0,.33,side*.459),Vector3(.652,.265,.075),"27333c")
   panel(root,Vector3(0,.324,side*.50),Vector3(.407,.127,.049),"101d25")
   w.box(root,Vector3(0,.33,side*.527),Vector3(.333,.071,.014),"ffac38",1.68)
   for x in [-.44,.44]:
    panel(root,Vector3(x,.487,side*.496),Vector3(.147,.179,.047),"606c70",.02)
    panel(root,Vector3(x,.51,side*.523),Vector3(.08,.094,.039),"27333c")
    panel(root,Vector3(x,.114,side*.489),Vector3(.154,.128,.038),"39414a")
   for x in [-.21,-.07,.07,.21]:
    panel(root,Vector3(x,.69,side*.275),Vector3(.085,.024,.21),"bb4823")
  # One shared mesh per case with one surface per finish.
  var batches={}
  for child in root.get_children():
   var mat=child.material_override
   if not batches.has(mat): batches[mat]=SurfaceTool.new()
   batches[mat].append_from(child.mesh,0,child.transform)
  cargo_mesh=ArrayMesh.new()
  for mat in batches:
   batches[mat].set_material(mat)
   batches[mat].commit(cargo_mesh)
  root.free()
 var cargo=MeshInstance3D.new()
 cargo.mesh=cargo_mesh
 parent.add_child(cargo)

# Revolved cladding sits above a recessed pressure vessel. Around the
# rupture each longitudinal strip ends at a different torn, lifted lip.
func cladding(hull,center,aft,nose,skin,j):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var split=j in [-1,0]
 for k in 48:
  var crash=split and k>=3 and k<13
  var tear=[0,0,0,3,6,9,7,10,8,11,8,7,4][k] if crash else 0
  if j==0: tear=roundi(tear*.71)
  for row in 12:
   var depth=row if j==0 else 11-row
   if depth<tear: continue
   for corner in [0,1,2,2,1,3]:
    var a=TAU*(k+(corner>>1))/48.
    var t=(row+corner%2)/12.
    var r=lerpf(aft,nose,t)
    var axis=Vector3(cos(a),sin(a),0)
    var rad=r-.022*absf(sin(3.*a))-.009*(k%3)
    var lip=0.
    if crash:
     var remaining=(t if j==0 else 1.-t)*12.-tear
     lip=pow(maxf(0.,1.-remaining/2.6),2.)*(.078+.32*absf(sin(2.*k+j)))
    var at=center+axis*(rad+lip)+Vector3.BACK*((t-.5)*1.358+lip*.34*sin(5.*k))
    var normal=axis.lerp(Vector3(cos((k+.5)*TAU/48.),sin((k+.5)*TAU/48.),0),.43)
    normal.z=(aft-nose)/1.36+lip*(4. if j==0 else -4.)
    st.set_normal(normal.normalized())
    st.add_vertex(at)
 st.index()
 var body=MeshInstance3D.new()
 body.mesh=st.commit()
 body.material_override=finish(skin)
 hull.add_child(body)

func breach(w,hull):
 # Bent ribs, severed hydraulic lines and the exposed power bus.
 for i in 5:
  var z=-1.63+.441*i
  var old=Vector3(1.53,1.52,z)
  for k in 7:
   var a=.31+k*.192
   var r=1.43+.13*sin(4.*z+a)
   var end=Vector3(r*cos(a),1.2+r*sin(a),z+.096*sin(3.*a+i))
   var rib=w.rod(hull,old,end,.053 if i%2 else .075,"39414a")
   rib.material_override=finish("606c70")
   old=end
 for i in 8:
  var a=.4+.121*i
  var previous=Vector3(1.51*cos(a),1.2+1.51*sin(a),-1.91)
  for k in 11:
   if k==7 and i%3==0: break
   var t=(k+1)/11.
   var r=1.49+(.14+.26*cos(i*4.))*sin(PI*t)
   var drop=(.04+.235*absf(sin(i)))*sin(t*PI)
   var end=Vector3(r*cos(a),1.2+r*sin(a)-drop,-1.91+t*2.38)
   var tint=["101d25","ce491e","606c70","ffc566"][i%4]
   var wire=w.rod(hull,previous,end,.019 if i%2 else .036,tint,1.43 if i%4==3 else 0.)
   if i%4!=3: wire.material_override=finish(tint)
   previous=end
 w.lamp(hull,Vector3(1.37,2.34,-.73),"ff5720",1.9,1.54)

# Collapse the fixed hull and its fittings into one draw per finish.
# Lamps and moving effects keep their own nodes.
func combine(hull):
 var batches={}
 var pending=hull.get_children()
 while not pending.is_empty():
  var item=pending.pop_back()
  if item is MeshInstance3D:
   var mat=item.material_override
   if not batches.has(mat): batches[mat]=SurfaceTool.new()
   batches[mat].append_from(item.mesh,0,hull.global_transform.affine_inverse()*item.global_transform)
   item.free()
  else:
   pending.append_array(item.get_children())
 for mat in batches:
  var part=MeshInstance3D.new()
  part.mesh=batches[mat].commit()
  part.material_override=mat
  hull.add_child(part)

func section(w,hull,j,z,r):
 var skin="d1d5cc" if j!=0 else "da4e20"
 var center=Vector3(0,1.2,z)
 # Taper the nose across seams so adjacent sections meet.
 var nose=r-.16 if j in [1,2] else (.88 if j==3 else r)
 var aft=r+.16 if j in [2,3] else r
 cladding(hull,center,aft,nose,skin,j)
 var tube=w.taper(hull,center,nose*.74,aft*.74,1.36,"27333c",0,32)
 tube.material_override=finish("101d25")
 if j==-1: breach(w,hull)
 tube.rotation.x=PI/2
 var band=w.taper(hull,center+Vector3.BACK*.678,nose+.011,nose+.011,.05,"39414a",0,28)
 band.material_override=finish("39414a")
 band.rotation.x=PI/2
 for side in [-1,1]:
  # Rotate the window frames onto the tapered hull.
  var x=side*(nose+aft)*.5
  var frame=w.group(hull,Vector3(x,1.2,z))
  frame.rotation.y=side*atan((nose-aft)/1.35)
  panel(frame,Vector3(0,.22,0),Vector3(.158,.554,1.34),"27333c",.065)
  panel(frame,Vector3(side*.077,.21,0),Vector3(.047,.269,1.166),"101d25")
  w.box(frame,Vector3(side*.104,.223,0),Vector3(.015,.063,.924),"8cd8e4",1.44)
  if side<0 or j not in [-1,0]:
   var strip=panel(frame,Vector3(-x*.31,r*.73,0),Vector3(.15,.39,1.32),"39414a")
   strip.rotation.z=side*.71
   for slat in 5:
    panel(frame,Vector3(-x*.31+side*.081,r*.73,-.49+.24*slat),Vector3(.092,.302,.037),"101d25").rotation.z=side*.71
  panel(frame,Vector3(-x*.046,-.47,0),Vector3(.067,.078,1.22),"606c70").rotation.z=-side*.27
  for k in [-.53,.53]:
   for y in [-.74,-.22,.54]:
    var a=asin(y/absf(x))
    panel(frame,Vector3(x*(cos(a)-1.),y,k),Vector3(.044,.046,.063),"606c70",.009).rotation.z=side*a
   panel(frame,Vector3(side*.09,.004,k),Vector3(.036,.042,.042),"606c70")
  if j in [-2,1]:
   for k in 7:
    panel(frame,Vector3(-x*.098,r*.45,-.4+.123*k),Vector3(.07,.22,.059),"27333c").rotation.z=side*.42
  if j<1 and (j< -1 or side<0):
   panel(hull,Vector3(.39*side,1.2+r,z),Vector3(.68,.092,1.23),"39414a").rotation.z=-side*.21
 if j==3:
  for k in 3:
   var size=[.882,.77,.64][k]
   var hatch=w.taper(hull,center+Vector3.BACK*(.73+.086*k),size,size,.105,"27333c",0,24)
   hatch.rotation.x=PI/2
   hatch.material_override=finish(["39414a","606c70","27333c"][k])
  for k in 8:
   panel(hull,center+Vector3(.726*cos(k*PI/4.),.726*sin(k*PI/4.),.89),Vector3(.11,.11,.1),"d1d5cc")
  panel(hull,center+Vector3.BACK*.975,Vector3(.82,.111,.055),"da4e20")

func fire(w,hull):
 firelight=w.lamp(hull,Vector3(0,3.82,-1.58),"ff712b",4,6.)
 # Collapsed heat shield below the raised nose.
 for i in 5:
  var foot=hull.position+hull.basis*Vector3(.045,.07,2.+.49*i)
  var r=.93-.05*i
  var rubble=w.part(hull.get_parent(),w.flora.stone(i),w.ground(foot.x,foot.z),Vector3(r,1.12,r),"39414a")
  rubble.material_override=w.flora.rock_mat
  rubble.rotation.y=.83*i
  w.solid(w.surface_shape(rubble.mesh),rubble.transform)
  var plate=panel(hull,Vector3(.24,-.18,1.79+.51*i),Vector3(1.7,.18,.66),"39414a")
  plate.rotation=Vector3(.31*sin(i*4.),.14*i,-.24)
 var base=hull.position+hull.basis*Vector3(.51,2.71,-1.17)
 for j in 7:
  var debris=panel(hull,Vector3(.57*cos(j*2.),2.94,-1.5+.62*sin(j*2.)),Vector3(.47,.12,.81),"27333c")
  debris.rotation=Vector3(.44*sin(j),j*1.3,.73*cos(j*2.))
 for flame in [false,true]:
  var node=MultiMeshInstance3D.new()
  var data=MultiMesh.new()
  data.transform_format=MultiMesh.TRANSFORM_3D
  data.use_custom_data=true
  data.mesh=QuadMesh.new()
  data.instance_count=24 if flame else 37
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://basin_plume.gdshader")
  mat.set_shader_parameter("strata",grain)
  mat.set_shader_parameter("flame",flame)
  mat.render_priority=2 if flame else 1
  plumes.append(mat)
  for i in data.instance_count:
   var offset=Vector3(.39*sin(i*2.),.0 if flame else .46,.44*cos(i*2.7))
   data.set_instance_transform(i,Transform3D(Basis.IDENTITY,base+offset))
   data.set_instance_custom_data(i,Color(float(i)/data.instance_count,fposmod(i*.61803,1.),0.))
  data.custom_aabb=AABB(base-Vector3(4,2,10),Vector3(18,18,14))
  node.multimesh=data
  node.material_override=mat
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  w.add_child(node)

func weather(wet,rain,gust,sun):
 for mat in paint.values(): mat.set_shader_parameter("wet",wet)
 for mat in plumes:
  mat.set_shader_parameter("gust",gust)
  mat.set_shader_parameter("rain",rain)
  mat.set_shader_parameter("sunlight",sun)
