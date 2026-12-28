extends RefCounted

# Generated after all original forest, ore and forage rolls. No survey slots,
# persistent nodes or global spawn list. The tile owns everything it draws.
const Amber=preload("res://cinder_amber.gd")
const Forms=preload("res://cinder_forms.gd")
const Skull=preload("res://models/leviathan_skull.res")
const PERIOD=19.
const WARNING=2.5
const BURST=4.
const Footprints={
 "fallen":[Vector3(0,3.2,-7),Vector3(0,3.3,-4),Vector3(0,3.3,-1),Vector3(-4,4.3,5),Vector3(4,4.3,5),Vector3(0,4.,5)],
 "bones":[Vector3(0,4.,-7),Vector3(0,5.85,-2),Vector3(0,5.85,3),Vector3(0,4.7,7)],
 "grove":[Vector3(0,6.1,0)],
 "pool":[Vector3(0,3.,0)],
 "vent":[Vector3(0,2.,0)]
}
var models={}
var paint=ShaderMaterial.new()
var amber=ShaderMaterial.new()
var spray
var hiss=0.
var heard=false
var protected_cells={}

func setup(w):
 if DisplayServer.get_name()=="headless": return
 amber.shader=preload("res://cinder_amber.gdshader")
 amber.set_shader_parameter("grit",w.relief_texture())
 amber.set_shader_parameter("cycle",Amber.PERIOD)
 for i in Amber.FEEDS.size():
  var feed=Amber.FEEDS[i]-Amber.CENTER
  amber.set_shader_parameter("feed" if i==0 else "drip",Vector2(feed.x,feed.z))
 paint.shader=preload("res://cinder_relic.gdshader")
 paint.set_shader_parameter("grit",w.relief_texture())

# Only legacy buildings need an exclusion. Persist it so constructing a
# cabin under new ribs doesn't make them disappear on the next load.
func prepare(w,saved,pieces):
 protected_cells.clear()
 var state=saved.get("discoveries") if saved is Dictionary else null
 if state is Dictionary:
  heard=state.get("heard")==true
  var cells=state.get("legacy",[])
  if cells is Array:
   for key in cells:
    if key is String and key.length()<12: protected_cells[key]=true
 else:
  for piece in pieces:
   protected_cells[w.code(w.cell(Vector2(piece.p[0],piece.p[2])))]=true

func serialize():
 return {"heard":heard,"legacy":protected_cells.keys()}

func candidate(w,id,tile,kind,q,angle):
 var centre=Vector2(id)*w.TILE
 var h=w.tile_height(tile.verts,q)
 for part in Footprints[kind]:
  var pt=q+Vector2(part.x,part.z).rotated(-angle)
  var p=centre+pt
  var radius=part.y
  var uv=(pt+Vector2.ONE*w.HALF)/w.STEP
  var k=roundi(uv.y)*(w.CELLS+1)+roundi(uv.x)
  if tile.cover[k].x<.68 or tile.water[k]>.09 or w.layout.on_pass(p,radius+7.,840.): return {}
  if kind=="grove" and tile.cover[k].y<.52: return {}
  if kind=="fallen" and tile.cover[k].y>.6: return {}
  if kind=="fallen" and part.z==-7.:
   for depth in [-5.,-2.,1.,4.,6.,7.]:
    var trail=q+Vector2(0,depth).rotated(-angle)
    if absf(w.tile_height(tile.verts,trail)-h)>.41: return {}
   var lip=q+Vector2(0,-7.).rotated(-angle)
   for edge in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
    if absf(w.tile_height(tile.verts,lip+edge*2.8)-h)>.48: return {}
  for b in tile.blocks:
   if pt.distance_squared_to(Vector2(b.x,b.z))<(radius+b.y)*(radius+b.y): return {}
  # Even mined deposits keep their space in the immutable layout.
  for ore in tile.deposits:
   if pt.distance_to(Vector2(ore.block.x,ore.block.z))<radius+ore.block.y: return {}
  for crop in tile.crops:
   if p.distance_squared_to(Vector2(crop.pos.x,crop.pos.z))<(radius+.54)*(radius+.54): return {}
  for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
   var sample=pt+dir*radius
   var delta=absf(w.tile_height(tile.verts,sample)-h)
   if delta>(1.45 if kind=="grove" else (.82 if kind in ["fallen","bones"] else .51)): return {}
   var grid=(sample+Vector2.ONE*w.HALF)/w.STEP
   if tile.water[roundi(grid.y)*(w.CELLS+1)+roundi(grid.x)]>.15: return {}
 return {"kind":kind,"pose":Transform3D(Basis(Vector3.UP,angle),Vector3(q.x,h,q.y))}

func scatter(w,id,tile):
 if w.lookup(id) or protected_cells.has(w.code(id)): return
 var rng=RandomNumberGenerator.new()
 rng.seed=hash(Vector3i(id.x,id.y,w.cap.seed^0x7236dd))
 var roll=rng.randf()
 if roll>.59: return
 var forest=false
 for cover in tile.cover:
  if cover.x>=.68:
   forest=true
   break
 if not forest: return
 var major=roll<.26
 var kind="bones" if roll<.044 else ("pool" if rng.randf()<.5 else "vent")
 for i in (48 if major else 9):
  var q=Vector2(rng.randf_range(-67.,67.),rng.randf_range(-67.,67.))
  if major and kind!="bones":
   var uv=(q+Vector2.ONE*w.HALF)/w.STEP
   kind="grove" if tile.cover[roundi(uv.y)*(w.CELLS+1)+roundi(uv.x)].y>.52 else "fallen"
  var site=candidate(w,id,tile,kind,q,rng.randf()*TAU)
  if site.is_empty(): continue
  tile.discovery=site
  site.vents=[]
  site.root=Node3D.new()
  site.root.name="Cindercap_"+kind
  site.root.transform=site.pose
  tile.node.add_child(site.root)
  site.pos=tile.node.position+site.pose.origin
  var height=func(pt):
   var local=site.pose*pt
   return w.tile_height(tile.verts,Vector2(local.x,local.z))-site.pose.origin.y
  var crops=[]
  match kind:
   "bones":
    solid(w,site,"bones")
    solid(w,site,"skull",Vector3(0,-.17,-6.))
    for s in [-1.,1.]:
     block(tile,site,Vector3(s*1.25,0,-6.),1.62)
     for j in 8:
      var r=4.76-.091*pow(j-2.,2.)
      block(tile,site,Vector3(s*r*.95,0,-3.+j*1.76),.48)
    block(tile,site,Vector3(0,0,-9.),1.75)
    if paint.shader:
     decor(site,"shelves",w.cap.material)
     for s in [-1.,1.]:
      for z in [-6.56,-4.64]:
       var light=mesh_node(site.root,model("trumpets"),w.cap.paint,78.)
       light.position=Vector3(s*1.92,1.42,z)
       light.scale=Vector3.ONE*.53
    for j in 6:
     crops.append(["glowcap",Vector3((-1. if j%2 else 1.)*3.1,0.,-1.+(j/2)*3.),.84])
   "fallen":
    solid(w,site,"fallen")
    solid(w,site,"shards")
    for s in [-1.,1.]:
     for j in 6: block(tile,site,Vector3(s*1.96,0,-5.+j*1.41),.59)
    for j in range(-5,6):
     if abs(j)>1: block(tile,site,Vector3(j*1.39,0,5.75),1.24)
     elif j!=0: block(tile,site,Vector3(j*1.92,0,5.75),.6)
    pool(site,height,Amber.CENTER,crops)
   "pool": pool(site,height,Vector3.ZERO,crops)
   "grove":
    if paint.shader: mesh_node(site.root,Forms.new().threads(height),paint,62.)
    for j in 3:
     vent(w,tile,site,height,Vector3(2.75,0,(j-1)*2.53),rng.randf()*3.+j*5.8)
    for j in 22:
     var a=j*2.4
     var r=sqrt(j+1.)*1.18
     var pt=Vector3(cos(a)*r,0.,sin(a)*r)
     if pt.x>1.16 and absf(pt.z)<4.: continue
     crops.append(["mycelium_fiber" if j%5==1 else "glowcap",pt,rng.randf_range(.94,1.68)])
   "vent":
    vent(w,tile,site,height,Vector3.ZERO,rng.randf()*PERIOD)
    var dust=site.pose*Vector3(-1.38,0.,0.)+tile.node.position
    if w.zone_at(Vector2(dust.x,dust.z))==1:
     crops.append(["spore_powder",Vector3(-1.38,0.,0.),1.])
  harvest(w,id,tile,site,height,crops)
  return

func harvest(w,id,tile,site,height,crops):
 var batch={}
 var added=[]
 for j in crops.size():
  var kind=crops[j][0]
  var point=crops[j][1]
  point.y=height.call(point)
  var pose=site.pose*Transform3D(Basis(Vector3.UP,j*2.41).scaled(Vector3.ONE*crops[j][2]),point)
  var key=w.code(id)+("/amber" if kind=="resin" else "/cap_site")+str(j)
  w.cap.add(batch,kind,pose)
  var item={"key":key,"id":kind,"pos":tile.node.position+pose.origin,"pose":pose,"group":null,
   "slot":batch[kind].size()-1,"amount":w.cap.Forage.YIELD.get(kind,2),"taken":false}
  tile.crops.append(item)
  added.append(item)
 var groups={}
 if paint.shader:
  for kind in batch:
   var bounds=AABB(site.pose.origin-Vector3.ONE*14.,Vector3.ONE*28.)
   if kind=="resin" and not models.has("amber"):
    models.amber=Amber.new().nuggets()
    models.amber.surface_set_material(0,amber)
   groups[kind]=w.cap.group(tile.node,kind,batch[kind],bounds,models.amber if kind=="resin" else null)
  if groups.has("glowcap"):
   var flowers=model("trumpets")
   if not flowers.surface_get_material(0): flowers.surface_set_material(0,w.cap.paint)
   groups.glowcap.mesh=flowers
 for item in added:
  item.group=groups.get(item.id)
  if w.cap.picked.has(item.key) or w.cap.overlaps_build(item.pos): w.cap.set_taken(item,true)

func block(tile,site,point,r):
 var q=site.pose*point
 tile.blocks.append(Vector3(q.x,r,q.z))

func mesh_node(parent,mesh,material,distance):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.material_override=material
 node.visibility_range_end=distance
 parent.add_child(node)
 return node

func model(kind):
 if not models.has(kind):
  models[kind]=Skull if kind=="skull" else Forms.new().call(kind)
 return models[kind]

func solid(w,site,kind,point=Vector3.ZERO):
 var body=StaticBody3D.new()
 body.name=kind
 body.position=point
 body.collision_mask=0
 var mesh=model(kind)
 w.w.SurfaceCollision.attach(body,w.w.surface_shape(mesh))
 if paint.shader:
  mesh_node(body,mesh,w.cap.material if kind in ["fallen","shards"] else paint,225.).name="Skin"
 site.root.add_child(body)
 return body

func decor(site,kind,mat):
 var node=mesh_node(site.root,model(kind),mat,100.)
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pool(site,height,point,crops):
 site.pool=point
 if paint.shader:
  var surface=Amber.new().pool(func(p): return height.call(p+point))
  var pool_node=mesh_node(site.root,surface,amber,105.)
  if site.kind=="fallen":
   pool_node.set_instance_shader_parameter("flowing",1.)
   var drops=mesh_node(site.root,Amber.new().drops(height),amber,80.)
   drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   drops.extra_cull_margin=4.
  pool_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  pool_node.position=point
 for a in [.28,2.88,4.28]:
  crops.append(["resin",point+Vector3(cos(a),0,sin(a))*(Amber.radius(a)+.14),.88])

func vent(w,tile,site,height,point,offset):
 point.y=height.call(point)
 var body=solid(w,site,"puffball",point)
 block(tile,site,point,.92)
 var v={"offset":offset,"pos":tile.node.position+site.pose*point,"body":body}
 if paint.shader:
  if not spray:
   spray=MultiMesh.new()
   spray.transform_format=MultiMesh.TRANSFORM_3D
   spray.use_custom_data=true
   var quad=QuadMesh.new()
   quad.size=Vector2.ONE
   quad.material=ShaderMaterial.new()
   quad.material.shader=preload("res://cinder_plume.gdshader")
   spray.mesh=quad
   spray.instance_count=960
   var rng=RandomNumberGenerator.new()
   rng.seed=9932
   for i in spray.instance_count:
    spray.set_instance_transform(i,Transform3D.IDENTITY)
    spray.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
  var plume=MultiMeshInstance3D.new()
  plume.multimesh=spray
  plume.position=Vector3(.218,1.5,0)
  plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  plume.custom_aabb=AABB(Vector3(-5,-2,-5),Vector3(10,6,10))
  plume.visible=false
  body.add_child(plume)
  v.plume=plume
  v.skin=body.get_node("Skin")
 site.vents.append(v)

func bare(w,pos):
 var tile=w.tiles.get(w.cell(Vector2(pos.x,pos.z)))
 if not tile or not tile.has("discovery"): return false
 var site=tile.discovery
 if site.kind=="grove": return pos.distance_squared_to(site.pos)<22.
 if not site.has("pool"): return false
 var p=site.pose.basis.transposed()*(pos-site.pos)
 if site.kind=="fallen" and absf(p.x)<2.1 and absf(p.z)<5.65: return true
 return (p-site.pool).length_squared()<8.9

func traction(w,pos):
 var tile=w.tiles.get(w.cell(Vector2(pos.x,pos.z)))
 if not tile or not tile.has("discovery"): return 1.
 var site=tile.discovery
 if not site.has("pool"): return 1.
 var p=site.pose.basis.transposed()*(pos-site.pos)-site.pool
 var q=Vector2(p.x,p.z)
 if q.length()>Amber.radius(q.angle()): return 1.
 var at=pos-tile.node.position
 var gap=pos.y-w.tile_height(tile.verts,Vector2(at.x,at.z))
 return .6 if absf(gap)<.12 else 1.

func tick(g,dt):
 var w=g.world.wilds
 var cloud=0.
 hiss=0.
 if paint.shader:
  amber.set_shader_parameter("clock",g.elapsed)
  amber.set_shader_parameter("night",1.-g.day)
  paint.set_shader_parameter("clock",g.elapsed)
  paint.set_shader_parameter("night",1.-g.day)
 for tile in w.tiles.values():
  if not tile.has("discovery"): continue
  var site=tile.discovery
  if site.kind=="bones" and not heard and dt>0. and g.message_time<=0. and g.pos.distance_to(site.pos)<16.:
   heard=true
   g.say("Based on the dimensions of this rib cage, I would prefer to believe this species is extinct.",6.)
  for v in site.vents:
   var dist=v.pos.distance_to(g.pos)
   if dist>86.:
    if v.get("near",false):
     v.near=false
     v.body.scale=Vector3.ONE
     if paint.shader:
      v.plume.hide()
      v.skin.set_instance_shader_parameter("pressure",0.)
    continue
   v.near=true
   var age=fposmod(g.elapsed+v.offset,PERIOD)-WARNING
   var pressure=smoothstep(-WARNING,0.,age)*(1.-smoothstep(.3,BURST,age))
   # A uniform scale keeps the cached trimesh and skin together.
   var swell=1.+.105*pressure
   if absf(v.body.scale.x-swell)>.001: v.body.scale=Vector3.ONE*swell
   hiss=maxf(hiss,pressure*(1.-smoothstep(2.,20.,dist)))
   if paint.shader:
    v.skin.set_instance_shader_parameter("pressure",pressure)
    v.plume.visible=age>=0. and age<BURST
    if v.plume.visible: v.plume.set_instance_shader_parameter("age",age)
   if age>0. and age<BURST:
    var reach=.85+2.87*smoothstep(0.,1.5,age)
    cloud=maxf(cloud,(1.-smoothstep(reach-.68,reach,dist))*(1.-smoothstep(2.9,BURST,age)))
 return cloud
