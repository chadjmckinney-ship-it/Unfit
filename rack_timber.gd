extends RefCounted
const Surfaces=preload("res://landing_surfaces.gd")
const SIDES=24
# Cross sections packed bottom first, in millimetres (offset, height, radius).
# Every entry rests on the deck or earlier entries, including partial fills.
# Frontier offsets run back to front, Outpost offsets run left to right.
const FRONTIER=[
 Vector3(-304,292,82),Vector3(-156,276,66),Vector3(-13,287,77),Vector3(135,282,72),
 Vector3(273,276,66),Vector3(217,411,81),Vector3(-105,400,69),Vector3(49,442,90),
 Vector3(-250,450,85),Vector3(-82,543,76),Vector3(167,558,75),Vector3(-225,619,86),
 Vector3(37,639,77),Vector3(-94,695,66),Vector3(-204,773,70),Vector3(12,789,76),
 Vector3(-111,910,96),Vector3(166,699,66),Vector3(147,830,66),Vector3(67,962,89),
]
const OUTPOST=[
 Vector3(-686,307,102),Vector3(-467,322,117),Vector3(-216,338,133),Vector3(45,333,128),
 Vector3(283,314,109),Vector3(525,338,133),Vector3(-606,516,122),Vector3(198,516,109),
 Vector3(696,483,92),Vector3(-361,555,127),Vector3(-78,523,98),Vector3(428,581,129),
 Vector3(649,687,117),Vector3(56,704,127),Vector3(-192,741,124),Vector3(-525,759,135),
 Vector3(276,751,99),Vector3(470,822,108),Vector3(684,905,104),Vector3(154,914,105),
 Vector3(-340,935,120),Vector3(-53,919,102),Vector3(-677,951,111),Vector3(351,1008,113),
 Vector3(561,1078,108),Vector3(-173,1105,119),Vector3(-507,1119,129),Vector3(79,1142,135),
 Vector3(392,1252,133),Vector3(-324,1313,138),
]
var material=ShaderMaterial.new()
var logs={}
var cinder

func _init():
 material.shader=preload("res://rack_timber.gdshader")
 Surfaces.bind_material(material,Surfaces.BARK)
 cinder=material.duplicate()
 cinder.set_shader_parameter("cinderwood",true)

func fill(parent,id,count,special=0):
 var longwise=id=="log_rack"
 var layout=FRONTIER if longwise else OUTPOST
 if not logs.has(id): logs[id]=[]
 var cache=logs[id]
 for i in count:
  var section=layout[i]*.001
  if cache.size()<=i: cache.append(_billet(section,i,longwise))
  var node=MeshInstance3D.new()
  node.mesh=cache[i]
  if i>=count-special: node.material_override=cinder
  node.position=Vector3(section.x,section.y,0.)
  if longwise:
   node.position=Vector3(0.,section.y,section.x)
   node.rotation.y=PI*.5
  parent.add_child(node)

# Build in local Z. The bark lip and end grain share the same irregular
# boundary so the rings stay inside the wood even on slanted cuts.
func _billet(section,index,longwise):
 var radius=section.z
 var rng=RandomNumberGenerator.new()
 rng.seed=8123+index*1171+(31 if longwise else 0)
 var seed=rng.randf_range(1.,97.)
 var ends=Vector2(-1,1)
 for k in 2: ends[k]*=rng.randf_range(.669,.778) if longwise else rng.randf_range(.382,.532)
 # Outer logs lean against the posts. Extend them to the collars.
 var against_post=not longwise and absf(section.x)+radius>=.787
 var offset=signf(section.x)*.024 if against_post else 0.
 if against_post: ends=Vector2(-.506,.51)
 var bow=Vector2(rng.randf_range(-.063,.063),rng.randf_range(-.035,.035))
 var taper=rng.randf_range(-.055,.055)
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_material(material)
 var steps=[0.,.013,.22,.5,.73,.987,1.]
 var caps=[]
 for k in steps.size():
  var t=steps[k]
  var edge=k==0 or k==steps.size()-1
  var rim=[]
  for i in SIDES+1:
   var u=float(i)/SIDES
   var a=u*TAU
   var dir=Vector2(cos(a),sin(a))
   var lobe=.033*sin(a*3.+seed+t)+.024*cos(5.*a+seed*3.-t)+.016*sin(9.*a+seed*2.+2.*t)
   # Keep the bearing section at the rack centre round and in contact.
   var centre=t==.5
   var size=radius*(1.019 if centre else 1.006+lobe+taper*(2.*t-1.)-(.042 if edge else 0.))
   var xy=dir*size+radius*bow*sin(TAU*t)
   xy.x+=offset*pow(absf(2.*t-1.),3.)
   var cut=.114*sin(a+seed+3.*t)+.024*cos(5.*a+seed)+.016*cos(9.*a+seed)
   var z=ends.x*(1.-2.*t) if t<.5 else ends.y*(2.*t-1.)
   var p=Vector3(xy.x,xy.y,z+radius*cut*absf(2.*t-1.))
   rim.append(p)
   st.set_uv(Vector2(u,t))
   st.set_uv2(Vector2(seed,-1. if longwise else 0.))
   st.set_normal(Vector3(dir.x,dir.y,(2.*t-1.)*.55 if edge else 0.).normalized())
   st.add_vertex(p)
   if k>0 and i>0:
    var b=k*(SIDES+1)+i
    var j=b-SIDES-1
    for v in [j-1,b-1,j,j,b-1,b]: st.add_index(v)
  if edge: caps.append(rim)
 var start=steps.size()*(SIDES+1)
 for end in 2:
  var sign_z=end*2.-1.
  var normal=Vector3(-.114*sin(seed+end*3.),-.114*cos(seed+end*3.),1.).normalized()*sign_z
  for i in range(-1,SIDES):
   var p=Vector3(offset,0.,ends[end]) if i<0 else caps[end][i]
   st.set_normal(normal)
   st.set_uv(Vector2(p.x-offset,p.y)/radius)
   st.set_uv2(Vector2(seed+end*7.37,1.))
   st.add_vertex(p)
  for i in SIDES:
   var a=start+1+i
   var b=start+1+(i+1)%SIDES
   for v in ([start,a,b] if end==0 else [start,b,a]): st.add_index(v)
  start+=SIDES+1
 return st.commit()
