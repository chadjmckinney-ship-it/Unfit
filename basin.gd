extends Node3D

var rng=RandomNumberGenerator.new()
var mats={}
var blockers=[]
var nodes=[]
var harvestables=[]
var stumps=[]
var lights=[]
var birds=[]
var sky_mat
var sun
var env
var world_time=0.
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
 var site=wilds.lookup(Wilds.cell(p))
 if site and site.p.distance_to(p)<10.: return "Keep the survey site clear"
 if p.distance_to(ISSA_SITE)<5.: return "Keep the escape hatch clear"
 return ""
var grass=[]
var smoke=[]
const CHUNK_SIZE=18
var land_revision=0
var terrain_edits={}
var terrain_chunks={}
var terrain_colors=PackedColorArray()
var terrain_mat=StandardMaterial3D.new()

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
func block(p,r,h=6.):
 var idx=blockers.size()
 blockers.append(Vector3(p.x,r,p.z))
 var sb=StaticBody3D.new()
 sb.collision_layer=1
 sb.collision_mask=0
 var cs=CollisionShape3D.new()
 var sh=CylinderShape3D.new()
 sh.radius=r
 sh.height=h
 cs.shape=sh
 sb.add_child(cs)
 sb.position=Vector3(p.x,height(p.x,p.z)+h*.5-.5,p.z)
 add_child(sb)
 return {"body":sb,"idx":idx}

func terrain():
 terrain_mat.vertex_color_use_as_albedo=true
 terrain_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 terrain_colors.resize(108*108)
 for x in range(-54,54):
  for z in range(-54,54):
   var a_y=legacy_height(x,z)
   var ridge=.5+.22*sin(x*.23+z*.41)+.18*sin(x*.5-z*.21)+.11*sin(z*.78)+rng.randf_range(-.065,.065)
   var col=Color("21434e").lerp(Color("4b9891"),ridge)
   var strip=abs(x+.4*z-1.4*sin(.38*z))
   col=col.lerp(Color("cf8a64"),(1.-smoothstep(1.,3.8,strip+rng.randf()))*.70)
   col=col.lerp(Color("655069"),smoothstep(1.,4.,a_y)*.85)
   terrain_colors[(x+54)*108+(z+54)]=col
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
   var col=terrain_colors[(x+54)*108+(z+54)]
   var ed=maxf(absf(edit_offset(x,z)),absf(edit_offset(x+1,z+1)))
   if ed>.06:
    col=col.lerp(Color("8a6d58"),clampf(ed*.65,0.,.72))
   for point in [a,b,c,a,c,d]:
    st.set_color(col)
    st.add_vertex(point)
 st.generate_normals()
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

func grassland():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 17000:
  var x=rng.randf_range(-39,39)
  var z=rng.randf_range(-39,39)
  if abs(x+.4*z-1.4*sin(.38*z))<1.9 or sin(.5*x+.27*z)+cos(.6*z)<-.6: continue
  var tone=Color("3cc8a6").lerp(Color("91b4be"),rng.randf())
  if sin(x*.4+z*.35)>.82: tone=Color("fb9660")
  for blade in 4:
   var p=ground(x+rng.randf_range(-.17,.17),z+rng.randf_range(-.17,.17))
   p.y-=.055
   var h=rng.randf_range(.14,.49)
   var w=Vector3(.048,0,0).rotated(Vector3.UP,rng.randf()*TAU)
   st.set_color(Color("1d4856"))
   st.add_vertex(p-w)
   st.add_vertex(p+w)
   st.set_color(tone)
   st.add_vertex(p+Vector3(.16,h,0)+w*2)
 st.generate_normals()
 var o=MeshInstance3D.new()
 o.mesh=st.commit()
 var mat=ShaderMaterial.new()
 mat.shader=load("res://grass.gdshader")
 o.material_override=mat
 o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 grass.append(mat)
 add_child(o)

func tree(p,s):
 var g=group(self,p)
 g.scale=Vector3.ONE*s
 g.rotation.y=rng.randf()*TAU
 var blk=block(p,.52*s)
 var hrec={"id":harvestables.size(),"kind":"tree","root":g,"body":blk.body,"blocker_idx":blk.idx,"pos":p,"scale":s,"taken":false,"duration":1.15,"bag_idx":0,"amount":4}
 blk.body.set_meta("harvestable",hrec)
 harvestables.append(hrec)
 var fork=Vector3(.46,2.6,0)
 rod(g,Vector3.DOWN*.3,fork,.32,"342940")
 for i in 4:
  var a=Vector3(.95,-.18,0).rotated(Vector3.UP,i*1.571)
  rod(g,a,Vector3(.16,1.35,0),.15,"473453")
 for i in 3:
  var top=[Vector3(0,5.6,0),Vector3(1.95,4.,.4),Vector3(-1.2,3.3,-.6)][i]
  var r=[2.18,1.31,.92][i]
  rod(g,fork,top,.16,"402844")
  var cap=group(g,top)
  cap.rotation.z=.15*(i-1)
  taper(cap,Vector3.ZERO,r,.29,.72,"9d3556",0,12)
  taper(cap,Vector3(0,.38,0),r*.98,r,.09,"ff9969",.50,12)
  taper(cap,Vector3(0,.65,0),r*.64,r,.49,"eb5860",.08,12)
  taper(cap,Vector3(0,.97,0),.16,r*.65,.2,"ff8564",.13,12)
  for k in 6:
   var pt=Vector3(.78*r,.18,0).rotated(Vector3.UP,k*TAU/6)
   var end=pt+Vector3.DOWN*rng.randf_range(.42,1.52)
   rod(cap,pt,end,.017,"df707f",.26)
   orb(cap,end,Vector3(.085,.18,.085),"ffd489",1.9)

func wreck():
 var g=group(self,Vector3(-5.9,.25,-4.9))
 g.rotation=Vector3(-.21,-.52,-.23)
 for j in range(-3,4):
  var z=j*1.36
  var rad=1.68 if j<2 else 1.68-(j-1)*.32
  var hull=taper(g,Vector3(0,1.2,z),rad,rad,1.31,"c6ccc5" if j!=0 else "db522c",0,8)
  hull.rotation.x=PI/2
  for side in [-1,1]:
   box(g,Vector3(side*rad*.935,1.48,z),Vector3(.15,.49,1.28),"1a2730")
   box(g,Vector3(side*(rad*.94+.08),1.5,z),Vector3(.04,.06,.96),"a2ffef",1.2)
   box(g,Vector3(side*rad*.67,2.18,z),Vector3(.19,.37,1.4),"263b47").rotation.z=side*.65
  block(g.to_global(Vector3(0,1.2,z)),rad+.1)
 box(g,Vector3(0,1.95,4.84),Vector3(1.35,.69,.78),"102938").rotation.x=.51
 for i in [-1,1]:
  var wing=group(g,Vector3(i*1.35,.83,-1))
  wing.rotation.z=i*.39
  wing.rotation.y=i*.48
  box(wing,Vector3(i*1.6,0,0),Vector3(3.65,.29,2.6),"556574")
  box(wing,Vector3(i*3.32,0,0),Vector3(.42,.38,2.65),"e95627")
  for k in 3:
   box(wing,Vector3(i*1.65,.17,-.75+.72*k),Vector3(2.5,.05,.09),"1b3441")
  for k in 4: block(wing.to_global(Vector3(i*k,0,0)),1.14)
 for x in [-.95,.95]:
  var eng=group(g,Vector3(x,2.85,-3.3))
  for j in 3:
   taper(eng,Vector3(0,0,-j*.72),.58,.6,.68,["29303c","fb6229","4d5261"][j]).rotation.x=PI/2
  taper(eng,Vector3(0,0,-1.82),.39,.39,.1,"fa481c",2.).rotation.x=PI/2
 rod(g,Vector3(0,2.6,-1.),Vector3(.6,4.75,-1),.04,"17232e")
 orb(g,Vector3(.6,4.75,-1),Vector3.ONE*.18,"ff5632",4.)
 for i in 12:
  var ember=Vector3(rng.randf_range(-.45,.45),3.,rng.randf_range(-2.,-1.))
  taper(g,ember,0,.26,rng.randf_range(.6,1.9),"ff6a27",1.3)
 lamp(g,Vector3(0,3.8,-1.6),"ff5924",4,7)
 for j in 17:
  var puff=orb(self,Vector3.ZERO,Vector3.ONE,"534e60")
  var m=paint("534e60").duplicate()
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  puff.material_override=m
  puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  smoke.append(puff)

func resource_node(p,type):
 var g=group(self,p)
 g.rotation.y=rng.randf()*TAU
 if type==0:
  box(g,Vector3(0,.33,0),Vector3(1.32,.63,.91),"e65725")
  box(g,Vector3(0,.67,0),Vector3(1.28,.10,.88),"e3d4b1")
  for side in [-1,1]:
   box(g,Vector3(side*.44,.35,0),Vector3(.12,.76,.99),"192d39")
   box(g,Vector3(0,.34,side*.46),Vector3(.52,.27,.06),"2e3642")
   box(g,Vector3(0,.34,side*.51),Vector3(.32,.09,.03),"ffba4e",2.)
 elif type==1:
  for j in 9:
   var root=group(g,Vector3.ZERO)
   root.rotation.y=j*TAU/9
   var tip=Vector3(.63,rng.randf_range(.64,1.4),0)
   rod(root,Vector3.ZERO,tip,.034,"39c995")
   var leaf=orb(root,tip*.7,Vector3(.28,.93,.077),"6fe6ad",.18)
   leaf.rotation.z=-.61
   orb(root,tip,Vector3(.16,.32,.16),"dfef77",1.35)
 else:
  for j in 5:
   var rock=group(g,Vector3.ZERO)
   rock.rotation.y=j*TAU/5
   rock.rotation.z=-j*.19
   var h=rng.randf_range(.72,1.4)
   taper(rock,Vector3(0,h*.5,0),.16,.22,h,"19aada",.55,5)
   taper(rock,Vector3(0,h+.15,0),0,.16,.31,"83faff",1.9,5)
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
 terrain()
 grassland()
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
 for i in (1500 if seeded else 138):
  if seeded and harvestables.size()>=152: break
  var p=ground(rng.randf_range(-36.,36.),rng.randf_range(-36.,36.))
  if p.length()<10. or not layout.clear_lane(Vector2(p.x,p.z)) or not clear_at(p,1.6): continue
  if seeded and p.length()<13.: continue
  var radius=rng.randf_range(.39,1.55)
  var stone=taper(self,p,radius*.56,radius,radius*1.54,"3e4f64",0,6)
  stone.rotation.z=rng.randf_range(-.46,.46)
  var blk=block(p,radius*.82)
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
 land.build(self)
 add_child(wilds)
 wilds.setup(self)
 set_day(1.)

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
 if idx<0 or idx>=harvestables.size(): return null
 var rec=harvestables[idx]
 if rec.taken: return null
 rec.taken=true
 rec.root.visible=false
 rec.body.collision_layer=0
 blockers[rec.blocker_idx].y=-1.0
 if rec.kind=="tree":
  var stump=taper(self,rec.pos+Vector3.UP*.12,.22*rec.scale,.30*rec.scale,.28,"3a2a42",0,7)
  stumps.append(stump)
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
 for i in smoke.size():
  var age=fmod(world_time*.135+i/17.,1.)
  var puff=smoke[i]
  puff.position=Vector3(-5.05+sin(age*15+i)*.38+age*age*3.,3.56+age*8.,-6.-age*4.)
  puff.scale=Vector3.ONE*(.64+age*2.9)
  puff.material_override.albedo_color=Color(.21,.16,.22,.62*(1.-age))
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

