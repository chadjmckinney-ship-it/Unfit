extends Node3D

signal terrain_graded(area: Rect2)

var rng=RandomNumberGenerator.new()
var mats={}
var blockers=[]
const SurfaceCollision=preload("res://surface_collision.gd")
var surface_shapes={}
var nodes=[]
var harvestables=[]
var timber=preload("res://woodcutting.gd").new()
var rack_timber
var pile_stones
var lights=[]
var birds=[]
var sky_mat
var sun
var env
var world_time=0.
const Surfaces=preload("res://landing_surfaces.gd")
var quality=2
var inside_basin=true

func apply_lighting(level,local):
 quality=level
 inside_basin=local
 sun.shadow_enabled=level>0
 env.glow_enabled=level>0
 var ultra=local and level==3
 env.ssil_enabled=ultra
 env.ssil_radius=2.6
 env.ssil_intensity=1.65
 env.ssao_enabled=local and level>=2
 flora.set_quality(level)
 env.ambient_light_color=Color("c4d7fa" if local else "aec9ff")
 sun.rotation_degrees=Vector3(-32,-63,0) if local else Vector3(-35,-42,0)
 env.ssao_radius=.84 if ultra else 1.18
 env.ssao_intensity=3.6 if ultra else 2.4
 env.ssao_power=1.45
 env.ssao_detail=.72
 env.ssao_light_affect=.48 if ultra else .22
 sun.shadow_blur=1.78 if local else 1.
 sun.directional_shadow_blend_splits=local and level>0
 sun.directional_shadow_max_distance=115. if ultra else (85. if local and level==2 else 72.)
 sun.shadow_normal_bias=1.1 if local else 2.
 sky_mat.set_shader_parameter("basin",float(local))

const Landscape=preload("res://basin_land.gd")
const Wilds=preload("res://wilds.gd")
const MAP_SIZE=Vector2.ONE*Wilds.LIMIT*2.
const VALLEY_SIZE=Landscape.HALF*2.
var wilds=Wilds.new()
const Layout=preload("res://world_layout.gd")
const WRECK=Layout.WRECK
const TETHER=150.
var layout=Layout.new()
var ISSA_SITE:Vector2:
 get: return layout.pod
var land=Landscape.new()
var strider_route=PackedVector3Array()
var rescued=false

func margin(p:Vector2)->float:
 return Wilds.LIMIT-maxf(absf(p.x),absf(p.y))

func confine(p:Vector2,inset=0.)->Vector2:
 return p.clampf(inset-Wilds.LIMIT,Wilds.LIMIT-inset)

func player_limit(p:Vector2)->Vector2:
 if not rescued: return WRECK+(p-WRECK).limit_length(TETHER)
 return confine(p)

func build_limit(p:Vector2)->String:
 if not rescued and p.distance_to(WRECK)>TETHER-1.5: return "Outside the crash tether"
 if margin(p)<2.: return "Beyond the survey boundary"
 var encounter=wilds.distress.cells.get(Wilds.cell(p))
 if encounter and p.distance_to(encounter.p)<(15. if encounter.keeper else 6.): return "Leave this area clear"
 var site=wilds.site(Wilds.cell(p))
 if site and site.p.distance_to(p)<10.: return "Keep the survey site clear"
 if p.distance_to(ISSA_SITE)<5.: return "Keep the escape hatch clear"
 return ""
var grass=[]
var salvage=preload("res://basin_salvage.gd").new()
const CHUNK_SIZE=18
var land_revision=0
var terrain_edits={}
var terrain_chunks={}
var terrain_mat=ShaderMaterial.new()
var forest=preload("res://basin_forest.gd").new()
var flora=preload("res://basin_flora.gd").new()
static var grain:ImageTexture

func relief_texture():
 if grain==null:
  var noise=FastNoiseLite.new()
  noise.seed=29436
  noise.frequency=.047
  noise.fractal_octaves=5
  var image=noise.get_seamless_image(512,512)
  image.generate_mipmaps()
  grain=ImageTexture.create_from_image(image)
 return grain

func paint(tone,glow=0.0):
 var k=str(tone)+str(glow)
 if not mats.has(k):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(tone)
  m.roughness=.84
  if glow>0:
   m.emission_enabled=true
   m.emission=Color(tone)
   m.emission_energy_multiplier=glow
  mats[k]=m
 return mats[k]

func part(parent,mesh,pos,sz,tone,glow=0.0):
 var o=MeshInstance3D.new()
 o.mesh=mesh
 o.material_override=paint(tone,glow)
 parent.add_child(o)
 o.position=pos
 o.scale=sz
 return o

var cube=BoxMesh.new()
var ball=SphereMesh.new()
func box(parent,pos,sz,tone,glow=0.):
 return part(parent,cube,pos,sz,tone,glow)
func orb(parent,pos,sz,tone,glow=0.):
 return part(parent,ball,pos,sz,tone,glow)
func taper(parent,pos,high,low,len_y,tone,glow=0.,sides=8):
 var m=CylinderMesh.new()
 m.radial_segments=sides
 m.rings=0
 m.top_radius=high
 m.bottom_radius=low
 m.height=len_y
 return part(parent,m,pos,Vector3.ONE,tone,glow)
func rod(parent,a,b,r,tone,glow=0.):
 var d=b-a
 var obj=taper(parent,(a+b)/2,r,r,d.length(),tone,glow,6)
 obj.quaternion=Quaternion(Vector3.UP,d.normalized())
 return obj
func group(parent,pos):
 var g=Node3D.new()
 parent.add_child(g)
 g.position=pos
 return g
func lamp(parent,pos,tone,energy,r):
 var l=OmniLight3D.new()
 parent.add_child(l)
 l.position=pos
 l.light_color=Color(tone)
 l.light_energy=energy
 l.omni_range=r
 return l

func natural_height(x,z):
 if maxf(absf(x),absf(z))<=54. or land.samples.is_empty(): return legacy_height(x,z)
 if maxf(absf(x),absf(z))>430.: return wilds.altitude(Vector2(x,z))
 return land.raw(Vector2(x,z))

func edit_offset(x,z):
 if terrain_edits.is_empty(): return 0.
 var ix=floori(x)
 var iz=floori(z)
 var fx=x-float(ix)
 var fz=z-float(iz)
 var h00=float(terrain_edits.get(Vector2i(ix,iz),0.))
 var h10=float(terrain_edits.get(Vector2i(ix+1,iz),0.))
 var h01=float(terrain_edits.get(Vector2i(ix,iz+1),0.))
 var h11=float(terrain_edits.get(Vector2i(ix+1,iz+1),0.))
 return lerpf(lerpf(h00,h10,fx),lerpf(h01,h11,fx),fz)

func height(x,z):
 if maxf(absf(x),absf(z))<=54. or land.samples.is_empty(): return legacy_height(x,z)+edit_offset(x,z)
 if maxf(absf(x),absf(z))>430.: return wilds.altitude(Vector2(x,z))
 return land.height(x,z)

func legacy_height(x,z):
 var r=sqrt(x*x+z*z)
 var h=1.45*sin(.165*x-.11*z)+.73*cos(.33*z+.07*x)+.77*sin(.19*x+.17*z)
 return h*smoothstep(9.,26.,r)+.10*sin(.5*x)*cos(.51*z)+smoothstep(33.,49.,r)*4.
func ground(x,z):
 return Vector3(x,height(x,z),z)
func clear_at(p,r):
 if maxf(absf(p.x),absf(p.z))>421. and not wilds.clear(p,r): return false
 if maxf(absf(p.x),absf(p.z))>445.: return true
 for b in blockers:
  if b.y<=0.: continue
  if Vector2(p.x-b.x,p.z-b.z).length()<r+b.y: return false
 return true
func clear_for_build(p,r):
 return clear_at(p,r)
func footprint(p,r):
 # The order and radii also determine seeded scatter and saved resource IDs.
 var idx=blockers.size()
 blockers.append(Vector3(p.x,r,p.z))
 return idx

func surface_shape(mesh):
 if not surface_shapes.has(mesh):
  surface_shapes[mesh]=SurfaceCollision.from_faces(mesh.get_faces())
 return surface_shapes[mesh]

func solid(shape,pose):
 var sb=StaticBody3D.new()
 sb.collision_layer=1
 sb.collision_mask=0
 SurfaceCollision.attach(sb,shape)
 sb.transform=pose
 add_child(sb)
 return sb

func register_block(p,r,shape,pose):
 return {"body":solid(shape,pose),"idx":footprint(p,r)}

func terrain():
 terrain_mat.shader=preload("res://basin_ground.gdshader")
 terrain_mat.set_shader_parameter("strata",relief_texture())
 Surfaces.bind_material(terrain_mat,Surfaces.SOIL)
 # Preserve the original two terrain draws per cell for saved pickup IDs.
 for i in 108*108*2: rng.randf()
 for cx in 6:
  for cz in 6:
   rebuild_terrain_chunk(cx,cz)

func rebuild_terrain_chunk(cx,cz):
 var key=Vector2i(cx,cz)
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var x0=-54+cx*CHUNK_SIZE
 var z0=-54+cz*CHUNK_SIZE
 for x in range(x0,x0+CHUNK_SIZE):
  for z in range(z0,z0+CHUNK_SIZE):
   var a=ground(x,z)
   var b=ground(x+1,z)
   var c=ground(x+1,z+1)
   var d=ground(x,z+1)
   for point in [a,b,c,a,c,d]:
    var x1=point.x
    var z1=point.z
    var dx=height(x1-1,z1)-height(x1+1,z1)
    var dz=height(x1,z1-1)-height(x1,z1+1)
    st.set_normal(Vector3(dx,2.,dz).normalized())
    st.set_color(Color("655069"))
    st.set_uv(Vector2(minf(absf(edit_offset(x1,z1))*.7,.82),0.))
    st.set_uv2(Vector2.ZERO)
    st.add_vertex(point)
 var mesh=st.commit()
 if not terrain_chunks.has(key):
  var o=MeshInstance3D.new()
  o.material_override=terrain_mat
  add_child(o)
  var tb=StaticBody3D.new()
  tb.collision_layer=1
  tb.collision_mask=0
  var tcs=CollisionShape3D.new()
  tb.add_child(tcs)
  add_child(tb)
  terrain_chunks[key]={"mesh":o,"body":tb,"shape":tcs}
 var ch=terrain_chunks[key]
 ch.mesh.mesh=mesh
 ch.shape.shape=mesh.create_trimesh_shape()

func refresh_terrain_area(min_x,max_x,min_z,max_z):
 land_revision+=1
 if max_x>=-54. and min_x<=54. and max_z>=-54. and min_z<=54.:
  var cx0=clampi(floori((min_x+54.)/float(CHUNK_SIZE)),0,5)
  var cx1=clampi(floori((max_x+54.)/float(CHUNK_SIZE)),0,5)
  var cz0=clampi(floori((min_z+54.)/float(CHUNK_SIZE)),0,5)
  var cz1=clampi(floori((max_z+54.)/float(CHUNK_SIZE)),0,5)
  for cx in range(cx0,cx1+1):
   for cz in range(cz0,cz1+1):
    rebuild_terrain_chunk(cx,cz)
 if maxf(absf(min_x),absf(max_x))>52. or maxf(absf(min_z),absf(max_z))>52.:
  land.refresh_area(min_x,max_x,min_z,max_z)
 flora.refresh(self,Rect2(min_x-1.,min_z-1.,max_x-min_x+2.,max_z-min_z+2.))
 terrain_graded.emit(Rect2(min_x,min_z,max_x-min_x,max_z-min_z))

func preserve_grass_stream():
 # Legacy scatter consumed a color and four randoms per blade.
 for i in 17000:
  var x=rng.randf_range(-39,39)
  var z=rng.randf_range(-39,39)
  if abs(x+.4*z-1.4*sin(.38*z))<1.9 or sin(.5*x+.27*z)+cos(.6*z)<-.6: continue
  for j in 17: rng.randf()

func tree(p,s):
 var g=group(self,p)
 g.scale=Vector3.ONE*s
 g.rotation.y=rng.randf()*TAU
 # Only the woody trunk, fork and branches are solid. The crown moves in wind.
 forest.plant(self,g,harvestables.size())
 var blk=register_block(p,.52*s,surface_shape(g.get_child(0).mesh),g.transform)
 var hrec={"id":harvestables.size(),"kind":"tree","height":5.36*s,"root":g,"body":blk.body,"blocker_idx":blk.idx,"pos":p,"scale":s,"taken":false,"duration":1.15}
 blk.body.set_meta("harvestable",hrec)
 harvestables.append(hrec)
 # Preserve six legacy pod draws per crown. Variants use a private stream.
 for k in 18: rng.randf()

func wreck():
 salvage.grain=grain
 var g=group(self,Vector3(-5.9,.25,-4.9))
 g.rotation=Vector3(-.21,-.52,-.23)
 for j in range(-3,4):
  var z=j*1.36
  var rad=1.68 if j<2 else 1.68-(j-1)*.32
  salvage.section(self,g,j,z,rad)
  footprint(g.transform*Vector3(0,1.2,z),rad+.1)
 salvage.panel(g,Vector3(0,1.81,4.96),Vector3(1.46,.38,.52),"27333c",.14).rotation.x=.42
 for i in [-1,1]:
  var wing=group(g,Vector3(i*1.35,.83,-1))
  wing.rotation.z=i*.39
  wing.rotation.y=i*.48
  salvage.panel(wing,Vector3(i*1.6,0,0),Vector3(3.65,.29,2.6),"556574")
  salvage.panel(wing,Vector3(i*3.32,0,0),Vector3(.42,.38,2.65),"e95627")
  for k in 3:
   salvage.panel(wing,Vector3(i*1.65,.17,-.75+.72*k),Vector3(2.5,.05,.09),"1b3441")
  for k in 4: footprint(g.transform*wing.transform*Vector3(i*k,0,0),1.14)
 for x in [-.95,.95]:
  var eng=group(g,Vector3(x,2.85,-3.3))
  for j in 3:
   var tone=["29303c","fb6229","4d5261"][j]
   var ring=taper(eng,Vector3(0,0,-j*.72),.58,.6,.68,tone,0,24)
   ring.rotation.x=PI/2
   ring.material_override=salvage.finish(tone)
  for k in 4:
   var radius=.61-.083*k
   var bezel=taper(eng,Vector3(0,0,.36+.041*k),radius,radius,.068,"27333c",0,32)
   bezel.rotation.x=PI*.5
   bezel.material_override=salvage.finish(["606c70","27333c","39414a","101d25"][k])
  for k in 12:
   var a=k*TAU/12.
   salvage.panel(eng,Vector3(.215*cos(a),.215*sin(a),.554),Vector3(.27,.031,.09),"606c70").rotation.z=a+.38
   salvage.panel(eng,Vector3(.573*cos(a),.573*sin(a),-.15),Vector3(.091,.033,.89),"39414a").rotation.z=a
  taper(eng,Vector3(0,0,-1.82),.39,.39,.1,"fa481c",2.).rotation.x=PI/2
 rod(g,Vector3(0,2.6,-1.),Vector3(.6,4.75,-1),.04,"17232e")
 orb(g,Vector3(.6,4.75,-1),Vector3.ONE*.18,"ff5632",4.)
 # Keep the wreck's original random budget for old saves.
 for i in 36: rng.randf()
 salvage.fire(self,g)
 salvage.combine(g)
 solid(SurfaceCollision.from_model(g),g.transform)

func resource_node(p,type):
 var g=group(self,p)
 g.rotation.y=rng.randf()*TAU
 if type==0:
  salvage.crate(self,g)
 elif type==1:
  flora.sprout(self,g,9,false)
 else:
  flora.sprout(self,g,5,true)
 var marker=group(g,Vector3.UP*[1.17,1.92,2.18][type])
 var tone=["ffbd62","eafa8c","70eaff"][type]
 for i in 4:
  var v=Vector3(0,.115,0).rotated(Vector3.FORWARD,i*PI/2)
  rod(marker,v,v.rotated(Vector3.FORWARD,PI/2),.018,tone,2.)
 nodes.append({"root":g,"type":type,"marker":marker,"taken":false})

func build(key="",revision=Layout.VERSION):
 layout=Layout.new(key,revision)
 rng.seed=layout.stream(91214)
 ball.radial_segments=10
 ball.rings=5
 var world=WorldEnvironment.new()
 add_child(world)
 env=Environment.new()
 world.environment=env
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 sky_mat=ShaderMaterial.new()
 sky_mat.shader=load("res://sky.gdshader")
 env.sky.sky_material=sky_mat
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("aec9ff")
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=.84
 env.tonemap_white=4.0
 env.fog_enabled=true
 env.fog_density=.0038
 env.fog_sky_affect=.05
 env.glow_enabled=true
 env.glow_intensity=.52
 sun=DirectionalLight3D.new()
 add_child(sun)
 sun.rotation_degrees=Vector3(-35,-42,0)
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=72.
 sun.light_color=Color("ffe2b8")
 apply_lighting(quality,true)
 terrain()
 forest.setup(grain)
 flora.rock_mat.shader=preload("res://basin_rock.gdshader")
 flora.rock_mat.set_shader_parameter("strata",grain)
 Surfaces.bind_material(flora.rock_mat,Surfaces.BASALT)
 Surfaces.bind_material(forest.bark,Surfaces.BARK)
 preserve_grass_stream()
 wreck()
 # Consume the original decoration draws to keep old save indices.
 for i in 86*5: rng.randf()
 for v in [Vector2(-10,1),Vector2(8,-6),Vector2(14,3),Vector2(-14,-18),Vector2(-6,9)]:
  if layout.clear_lane(v): tree(ground(v.x,v.y),1.29)
 var seeded=layout.key!=""
 for i in (1200 if seeded else 90):
  if seeded and harvestables.size()>=62: break
  var p=ground(rng.randf_range(-36.,36.),rng.randf_range(-36.,36.))
  if p.length()>13 and layout.clear_lane(Vector2(p.x,p.z)) and clear_at(p,2.4): tree(p,rng.randf_range(.66,1.6))
 # Share the seven local hulls. Each rock keeps its own scale and tilt.
 var rock_hulls={}
 for i in (1500 if seeded else 138):
  if seeded and harvestables.size()>=152: break
  var p=ground(rng.randf_range(-36.,36.),rng.randf_range(-36.,36.))
  if p.length()<10. or not layout.clear_lane(Vector2(p.x,p.z)) or not clear_at(p,1.6): continue
  if seeded and p.length()<13.: continue
  var radius=rng.randf_range(.39,1.55)
  var stone=part(self,flora.stone(i%7),p,Vector3.ONE*radius,"3e4f64")
  stone.material_override=flora.rock_mat
  stone.rotation.z=rng.randf_range(-.46,.46)
  if not rock_hulls.has(stone.mesh):
   rock_hulls[stone.mesh]=stone.mesh.create_convex_shape()
  var blk=register_block(p,radius*.82,rock_hulls[stone.mesh],stone.transform)
  var hrec={"id":harvestables.size(),"kind":"rock","root":stone,"body":blk.body,"blocker_idx":blk.idx,"pos":p,"scale":radius,"taken":false,"duration":1.35,"bag_idx":1,"amount":4}
  blk.body.set_meta("harvestable",hrec)
  harvestables.append(hrec)
 for info in [[-1.8,2,0],[2.4,-1,0],[-1.9,-4.3,0],[4.4,2.3,1],[1.4,-5.,1],[-2.,-8.,1],[5.,-5.,2],[.4,-11.,2]]:
  resource_node(ground(info[0],info[1]),info[2])
 # The eight guaranteed pickups stay by the wreck. Relocate the rest
 # without changing the starting resource budget or saved index order.
 for i in (1500 if seeded else 62):
  if seeded and nodes.size()>=42: break
  var p=ground(rng.randf_range(-30.,30.),rng.randf_range(-30.,30.))
  if p.length()<=12. or not clear_at(p,1.25): continue
  if seeded and nodes.any(func(n):return n.root.position.distance_to(p)<1.8): continue
  var k=nodes.size()-8
  resource_node(p,(0 if k<14 else (1 if k<23 else 2)) if seeded else i%3)
 for i in 10:
  var animal=group(self,Vector3.ZERO)
  orb(animal,Vector3.ZERO,Vector3(.21,.22,.9),"261d3c")
  for side in [-1,1]:
   var wing=orb(animal,Vector3(side*.69,0,.13),Vector3(1.48,.075,.59),"201b39")
   wing.rotation.y=side*-.34
  birds.append(animal)
 add_child(timber)
 timber.setup(self)
 land.build(self)
 flora.setup(self)
 add_child(wilds)
 wilds.setup(self)
 set_day(1.)

var last_origin=Vector3.ZERO

func sync_landscape_origin():
 # Keep shader coordinates stable across 512 m physics origin shifts.
 var offset=-global_position
 if offset==last_origin: return
 last_origin=offset
 wilds.surface.set_shader_parameter("origin_offset",Vector2(offset.x,offset.z))
 for mat in grass+[flora.rock_mat]:
  mat.set_shader_parameter("origin_offset",Vector2(offset.x,offset.z))

func set_day(day):
 sky_mat.set_shader_parameter("day",day)
 sun.light_energy=.17+day*1.02
 env.ambient_light_energy=.31+day*.26
 env.fog_light_color=Color("283077").lerp(Color("cdada8"),day)
 env.fog_light_energy=.55+day*.25
 for mat in grass: mat.set_shader_parameter("light_level",day)

func set_grass_decks(decks):
 var arr=[]
 var count=mini(decks.size(),64)
 for i in 64:
  arr.append(decks[i] if i<count else Vector4(1000.,1000.,0.,0.))
 for mat in grass:
  mat.set_shader_parameter("deck_count",count)
  mat.set_shader_parameter("decks",arr)

func harvest_item(idx):
 var rec=timber.source(idx)
 if not rec or rec.taken: return null
 rec.taken=true
 if rec.has("slices"):
  for slice in rec.slices:
   var hidden=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),slice[2].origin-Vector3.UP*25.)
   slice[0].multimesh.set_instance_transform(slice[1],hidden)
 else:
  rec.root.visible=false
 rec.body.collision_layer=0
 blockers[rec.blocker_idx].y=-1.0
 return rec

func regrow_reeds():
 var regrown=0
 for n in nodes:
  if n.type==1 and n.taken:
   n.taken=false
   n.root.visible=true
   regrown+=1
 return regrown

func _process(delta):
 world_time+=delta
 salvage.firelight.light_energy=3.7+.48*sin(world_time*14.)+.31*sin(world_time*33.)
 for n in nodes:
  if not n.taken:
   n.marker.global_rotation.y=world_time*1.65
 for i in birds.size():
  var bird=birds[i]
  var a=world_time*.113+i*.155
  bird.position=Vector3(27*sin(a),12+cos(a*3)+i*.48,20*cos(a)-14)
  bird.rotation.y=a-PI/2
  bird.get_child(1).rotation.z=sin(world_time*3.+i)*.39
  bird.get_child(2).rotation.z=-bird.get_child(1).rotation.z

