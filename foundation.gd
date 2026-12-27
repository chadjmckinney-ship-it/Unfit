extends RefCounted

const Atlas=preload("res://landing_surfaces.gd")
const STEP=.235
const EDGES=[Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]
const TOP=[Color("969496"),Color("84858a"),Color("9d9187"),Color("97979c"),Color("8b8887"),Color("969194")]
const FACE=[Color("6e686a"),Color("7c736f"),Color("79777d"),Color("857e78"),Color("696d75"),Color("7d7679")]
const BED=Color("463e40")
var material=ShaderMaterial.new()
var world
var cells={}
var sample_mesh
var preview_meshes={}
var rng=RandomNumberGenerator.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var coords=PackedVector2Array()

func create(basin,parent,ghost):
 if world==null:
  world=basin
  material.shader=preload("res://foundation.gdshader")
  material.set_shader_parameter("strata",world.relief_texture())
  Atlas.bind_material(material,Atlas.BASALT)
 var model=MeshInstance3D.new()
 model.name="Masonry"
 parent.add_child(model)
 if ghost:
  if not sample_mesh: sample_mesh=make(Vector3.ZERO,2,0,0)
  model.mesh=sample_mesh

# One index for locally rebuilding adjacent edges on place, removal or grading.
func key(p):
 return Vector3i(roundi(p.x*100.),roundi(p.y*100.),roundi(p.z*100.))

func add(rec,loading):
 cells[key(rec.pos)]=rec
 if not loading: around(rec)

func remove(rec):
 cells.erase(key(rec.pos))
 around(rec)

func clear():
 cells.clear()

func rebuild_all():
 for rec in cells.values(): refresh(rec)

func graded(area):
 for rec in cells.values():
  if area.grow(2.).has_point(Vector2(rec.pos.x,rec.pos.z)): refresh(rec)

# Snap coordinates in saves are rounded to millimetres. Use a coarser
# spatial bucket, checking neighbouring buckets when near a rounding edge.
func lookup(p):
 var k=key(p)
 if cells.has(k): return cells[k]
 for dx in [-1,0,1]:
  for dz in [-1,0,1]:
   var other=cells.get(k+Vector3i(dx,0,dz))
   if other and other.pos.distance_squared_to(p)<.0001: return other
 return null

func around(rec):
 var axes=Basis(Vector3.UP,rec.rot_y)
 for x in range(-1,2):
  for z in range(-1,2):
   var neighbor=lookup(rec.pos+axes*Vector3(x*2.,0.,z*2.))
   if neighbor: refresh(neighbor)

func course_count(p,axes):
 var drop=.0
 for x in [-1.,0.,1.]:
  for z in [-1.,0.,1.]:
   var q=p+axes*Vector3(x,0,z)
   drop=maxf(drop,p.y-world.height(q.x,q.z))
 # The last course beds into the soil. The cap is 14 cm thick.
 return clampi(ceili((drop+.10-.14)/STEP),1,40)

func preview(parent,p,angle):
 var courses=course_count(p,Basis(Vector3.UP,angle))
 if not preview_meshes.has(courses):
  preview_meshes[courses]=make(Vector3.ZERO,courses,0,0)
 parent.get_node("Masonry").mesh=preview_meshes[courses]

func refresh(rec):
 # Across a quarter-turn snap use the same paving axes on both tiles.
 var angle=snappedf(fposmod(rec.rot_y+.0005,PI*.5)-.0005,.001)
 var axes=Basis(Vector3.UP,angle)
 var joined=0
 var corners=0
 for i in 4:
  var adjacent=lookup(rec.pos+axes*EDGES[i]*2.)
  if adjacent and absf(sin((adjacent.rot_y-rec.rot_y)*2.))<.004:
   joined|=1<<i
  if lookup(rec.pos+axes*(EDGES[i]+EDGES[(i+1)%4])*2.): corners|=1<<i
 var count=course_count(rec.pos,axes)
 if rec.get("courses",0)==count and rec.get("joined",-1)==joined and rec.corners==corners: return
 rec.courses=count
 rec.joined=joined
 rec.corners=corners
 var model=rec.node.get_node("Masonry")
 model.rotation.y=angle-rec.rot_y
 model.mesh=make(rec.pos,count,joined,corners)
 # A single smooth solid spans the full footprint down to the buried course.
 # Individual bevels and mortar grooves must not catch feet or loose logs.
 var col=rec.body.get_child(0)
 var depth=.14+count*STEP
 # A millimetre of overlap on each shared edge covers save rounding.
 # Leave exposed edges exactly at the footprint, even on rotated pieces.
 var size=Vector3(2.,depth,2.)
 var center=Vector3.DOWN*depth*.5
 var turns=roundi((angle-rec.rot_y)/(PI*.5))
 for i in 4:
  if joined & (1<<i):
   var overlap=EDGES[posmod(i+turns,4)]*.001
   size+=overlap.abs()
   center+=overlap*.5
 col.shape.size=size
 col.position=center

func make(p,count,joined,corners):
 var salt=hash(Vector3i(roundi(p.x*1000.),roundi(p.y*1000.),roundi(p.z*1000.)))
 rng.seed=salt
 var point=Vector3(0.,-.024,0.)
 var extent=Vector3(.97,0.,.97)
 for i in 4:
  if joined & (1<<i):
   point+=EDGES[i]*.015
   extent+=EDGES[i].abs()*.015
 quad(point,Vector3.RIGHT,Vector3.BACK,extent.x,extent.z,BED)
 paving(joined)
 for i in 4:
  if joined & (1<<i): continue
  var front=EDGES[i]
  var right=Vector3.UP.cross(front)
  var depth=.14+count*STEP
  var backing=front*.945+right*point.dot(right)-Vector3.UP*(depth+.024)*.5
  quad(backing,right,Vector3.DOWN,absf(extent.dot(right)),(depth-.024)*.5,BED)
  var left_join=(joined & (1<<posmod(i-1,4))) and not (corners & (1<<posmod(i-1,4)))
  var right_join=(joined & (1<<posmod(i+1,4))) and not (corners & (1<<i))
  for row in count:
   rng.seed=hash(Vector3i(salt,i,row))
   var n=4 if rng.randf()<.59 else 5
   var a=-1.
   var tilt=Vector2.ZERO
   for j in n:
    var b=-1.+2.*(j+1)/n+rng.randf_range(-.079,.079)+(.066 if row%2 else -.066)
    if j==n-1:
     b=1.
     if right_join: b+=joint(row)
    if j==0 and left_join: a+=joint(row)
    var center=front*.989+right*((a+b)*.5)-Vector3.UP*(.14+(row+.5)*STEP)
    var h=STEP*.5
    var w=(b-a)*.5
    var next=Vector2(rng.randf_range(-.041,.041),rng.randf_range(-.04,.04)) if j<n-1 else Vector2.ZERO
    var polygon=[Vector2(-w+tilt.x,-h),Vector2(w+next.x,-h),Vector2(w+next.y,h),Vector2(-w+tilt.y,h)]
    tilt=next
    flag(center,right,Vector3.DOWN,polygon,.11,FACE[rng.randi()%FACE.size()],false)
    a=b
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TEX_UV]=coords
 arrays[Mesh.ARRAY_COLOR]=colors
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,material)
 vertices.clear()
 normals.clear()
 coords.clear()
 colors.clear()
 return mesh

func joint(row):
 return [-.085,.112,-.04,.08,-.108,.026][row%6]

func paving(joined):
 # At a shared side both pieces sample the very same edge offsets. The
 # resulting stones interlock across the snap line, including rotated decks.
 var grid=[]
 for j in 5:
  var row=[]
  for i in 4:
   var edge_x=i==0 or i==3
   var edge_z=j==0 or j==4
   var pt=Vector2(i*2./3.-1.,j*.5-1.)
   if not (edge_x and edge_z):
    var shift=Vector2(rng.randf_range(-.125,.125),rng.randf_range(-.087,.087))
    if edge_x:
     shift.x=0.
     if joined & (2 if i==3 else 8):
      shift=Vector2([0.,.124,-.119,.081][j],.035*sin(j*3.7))
    if edge_z:
     shift.y=0.
     if joined & (1 if j==4 else 4):
      shift=Vector2(.06*cos(i*4.5),.104 if i==1 else -.126)
    pt+=shift
   row.append(pt)
  grid.append(row)
 for j in 4:
  for i in 3:
   var corners=[grid[j][i],grid[j][i+1],grid[j+1][i+1],grid[j+1][i]]
   flag(Vector3.ZERO,Vector3.RIGHT,Vector3.BACK,corners,.143,TOP[rng.randi()%TOP.size()],true)

func quad(origin,u,v,w,h,tone):
 var a=origin-u*w-v*h
 var b=origin+u*w-v*h
 var c=origin+u*w+v*h
 var d=origin-u*w+v*h
 tri(a,b,c,tone,u,v,Vector2.ZERO)
 tri(a,c,d,tone,u,v,Vector2.ZERO)

func tri(a,b,c,tone,u,v,offset):
 var normal=(c-a).cross(b-a).normalized()
 var linear=tone.srgb_to_linear()
 for vertex in [a,b,c]:
  vertices.append(vertex)
  normals.append(normal)
  colors.append(linear)
  coords.append(Vector2(vertex.dot(u),vertex.dot(v)).rotated(offset.x)+offset)

# Clip each corner by a different amount. A second inset bevel lights the
# broken arris, with a dark shoulder between the face and the mortar bed.
func flag(origin,u,v,polygon,depth,tone,top):
 var n=v.cross(u)
 var center=Vector2.ZERO
 for corner in polygon: center+=corner*.25
 var tex=Vector2(rng.randf()*13.,rng.randf()*13.)
 var high=rng.randf_range(-.004,0.) if top else rng.randf_range(-.009,.011)
 var ring=[]
 for i in 4:
  var at=polygon[i]
  for idx in [i-1,(i+1)%4]:
   var to_next=(polygon[idx]-at).normalized()
   var cut=rng.randf_range(.018,.078) if top else rng.randf_range(.02,.061)
   var corner=at+to_next*cut
   var inset=(center-corner).normalized()
   var outside=corner+inset*rng.randf_range(.003,.012)
   var inside=outside+inset*rng.randf_range(.017,.039)
   var shoulder=origin+u*outside.x+v*outside.y
   var face=origin+u*inside.x+v*inside.y
   var rise=high+rng.randf_range(-.004,0.) if top else high+rng.randf_range(-.011,.007)
   ring.append([shoulder-n*depth,shoulder+n*(rise-rng.randf_range(.013,.026)),face+n*rise])
 var middle=origin+u*center.x+v*center.y+n*high
 for j in ring.size():
  var a=ring[j-1]
  var b=ring[j]
  tri(middle,a[2],b[2],tone,u,v,tex)
  var along=(b[0]-a[0]).normalized()
  var shade=tone.darkened(.19)
  tri(a[0],b[0],b[1],shade,along,n,tex)
  tri(a[0],b[1],a[1],shade,along,n,tex)
  tri(a[1],b[1],b[2],tone,u,v,tex)
  tri(a[1],b[2],a[2],tone,u,v,tex)
