extends RefCounted
# World coordinates throughout. Saved keys never depend on the order of streamed tiles.
const DAY=preload("res://planet_clock.gd").DAY
const YIELDS={"ironstone":[6,2],"iron_ore":[6,0],"clay":[6,2],"salt":[3,0],"stormglass":[4,2]}
const AUDIO={"ironstone":"blackstone","iron_ore":"ore","clay":"rock","salt":"rock","stormglass":"ore"}
var forms=preload("res://flats_forms.gd").new()
var weather=preload("res://flats_weather.gd").new()
var seed:int
var pans=FastNoiseLite.new()
var harvested={}
var next_renewal=INF
var protected_ground={}
var landing_clearance=Vector2.INF
var wind=0.
var ready=false

func setup(wild):
 seed=wild.layout.stream(651491)
 pans.seed=seed
 pans.frequency=.00325
 pans.fractal_octaves=2
 wind=float(seed%1000)*.001-.48
 weather.seed=wild.layout.stream(731988)

func prepare():
 if ready: return
 forms.setup()
 ready=true

func pan(p:Vector2)->float:
 return smoothstep(-.17,.12,pans.get_noise_2d(p.x,p.y))

func weight(layout,p:Vector2,geo:Vector4)->float:
 if geo.z>.24: return 0.
 return layout.terrain.blend(p,geo).y*(1.-smoothstep(.02,.24,geo.z))

func height(p:Vector2,amount:float,field:float)->float:
 if amount<.02: return 0.
 var q=p.rotated(wind)
 var phase=q.y*.068+1.24*sin(q.x*.024+q.y*.009)+.34*sin(.044*q.x-.021*q.y)+.46*sin(.024*q.y)
 var crest=1.-sqrt(maxf(0.,.5+.5*cos(phase-.18*sin(phase+.8))))
 var dune=(crest*14.6-2.)*(.86+.19*sin(q.x*.016+q.y*.019))
 var mask=1.
 if not protected_ground.is_empty():
  var key=Vector2i((p/64.).floor())
  for a in protected_ground.get(key,[]): mask=minf(mask,smoothstep(14.,30.,p.distance_to(a)))
 return mask*smoothstep(.1,.92,amount)*dune*(1.-smoothstep(.08,.92,field))

func protect(p:Vector2):
 for i in [-1,0,1]:
  for j in [-1,0,1]:
   var key=Vector2i((p/64.).floor())+Vector2i(i,j)
   if not protected_ground.has(key): protected_ground[key]=[]
   protected_ground[key].append(p)

func serialize():
 var old=[]
 for k in protected_ground:
  for p in protected_ground[k]:
   if Vector2i((p/64.).floor())==k: old.append([p.x,p.y])
 var area=[landing_clearance.x,landing_clearance.y] if landing_clearance.is_finite() else []
 return {"dug":harvested.duplicate(),"heat":weather.heat,"legacy":old,"clearance":area}

func restore(wild,data,pieces,elapsed,spawn=[]):
 harvested.clear()
 protected_ground.clear()
 landing_clearance=Vector2.INF
 if not data is Dictionary:
  if spawn.size()==3: landing_clearance=Vector2(spawn[0],spawn[2])
  for piece in pieces:
   var p=Vector2(piece.p[0],piece.p[2])
   if wild.layout.terrain and wild.layout.terrain.blend(p,wild.layout.terrain.sample(p)).y>.01: protect(p)
 else:
  var spawn_area=data.get("clearance")
  if spawn_area is Array and spawn_area.size()==2 and is_num(spawn_area[0]) and is_num(spawn_area[1]):
   landing_clearance=Vector2(spawn_area[0],spawn_area[1])
  if data.get("legacy") is Array:
   for v in data.legacy:
    if v is Array and v.size()==2 and is_num(v[0]) and is_num(v[1]): protect(Vector2(v[0],v[1]))
  if is_num(data.get("heat")): weather.heat=clampf(data.heat,0.,1.)
  if data.get("dug") is Dictionary:
   for key in data.dug:
    if key is String and key.length()<40 and is_num(data.dug[key]): harvested[key]=float(data.dug[key])
 refresh(wild,elapsed,true)

func is_num(v):
 return (v is int or v is float) and is_finite(v)

func refresh(wild,t,force=false):
 if not force and t<next_renewal: return
 next_renewal=INF
 var changed=force
 for key in harvested.keys():
  if harvested[key]>=0. and harvested[key]<=t:
   harvested.erase(key)
   changed=true
  elif harvested[key]>=0.: next_renewal=minf(next_renewal,harvested[key])
 if changed:
  for tile in wild.tiles.values():
   for item in tile.get("minerals",[]):
    var gone=harvested.has(item.key) or (item.id!="stormglass" and wild.cap.overlaps_build(item.pos))
    if gone!=item.taken: hide_item(wild,tile,item,gone)

func hide_item(wild,tile,item,gone):
 item.taken=gone
 item.body.visible=not gone
 item.body.collision_layer=0 if gone else 1
 if item.id!="stormglass":
  if gone: tile.blocks.erase(item.block)
  else: tile.blocks.append(item.block)
  wild.chunks_built+=1

func label(g,item):
 if item.id=="ironstone": return "Mine  "+g.mixed_text(g.mixed_yield(item))
 return "Mine %s    +%d"%[g.inventory.defs[item.id].name,g.harvest_amount(item)]

func mine(g,item):
 var wild=g.world.wilds
 if item.taken or not is_instance_valid(item.body): return
 var n=g.harvest_amount(item)
 var ok=false
 var msg="+%d %s"%[n,g.inventory.defs[item.id].name]
 if item.id=="ironstone":
  var pair=g.mixed_yield(item)
  ok=g.inventory.gather_pair(pair[0],pair[1],pair[2],pair[3])
  msg=g.mixed_text(pair)
 else: ok=g.inventory.pay({},item.id,n,true)
 if not ok:
  g.say("Pack full. Make room before mining.",3.,"SUIT   /   PACK")
  return
 var due=-1.
 if item.id=="salt": due=g.elapsed+2.*DAY
 if item.id=="stormglass": due=weather.next_storm(g.elapsed)
 harvested[item.key]=due
 if due>=0.: next_renewal=minf(next_renewal,due)
 hide_item(wild,wild.tiles[item.cell],item,true)
 g.harvest_sound(AUDIO[item.id],item.pos)
 g.say(msg,2.8,"SUIT   /   CUTTER")
 g.save_game()

func solid(w,tile,pose,key):
 var body=StaticBody3D.new()
 body.transform=pose
 body.collision_mask=0
 var mesh=forms.meshes[key]
 w.w.SurfaceCollision.attach(body,w.w.surface_shape(mesh))
 if DisplayServer.get_name()!="headless":
  var view=MeshInstance3D.new()
  view.mesh=mesh
  view.visibility_range_end=530. if key is int else 145.
  body.add_child(view)
 tile.node.add_child(body)
 return body

func resource(w,tile,id,index,pose,mesh,kind,radius):
 var body=solid(w,tile,pose,mesh)
 var pos=pose.origin+tile.node.position
 var key=w.code(id)+"/"+kind+str(index)
 var block=Vector3(pose.origin.x,radius,pose.origin.z)
 if kind=="stormglass": pos+=pose.basis*Vector3(0,.7,1.)
 else: tile.blocks.append(block)
 var item={"key":key,"kind":"mineral","cell":id,"id":kind,"amount":YIELDS[kind][0],"bonus":YIELDS[kind][1],
  "pos":pos,"body":body,"block":block,"duration":1.1 if kind in ["clay","salt"] else 2.25,"taken":false}
 tile.minerals.append(item)
 body.set_meta("harvestable",item)
 if harvested.has(key) or (kind!="stormglass" and w.cap.overlaps_build(pos)): hide_item(w,tile,item,true)

func skirt(w,tile,pose,body,index):
 var q=Vector2(pose.origin.x,pose.origin.z)
 var size=pose.basis.x.length()
 var across=pose.basis.x
 var along=pose.basis.z
 var dx=Vector2(across.x,across.z)
 var dz=Vector2(along.x,along.z)
 var sx=w.tile_height(tile.verts,q+dx)-w.tile_height(tile.verts,q-dx)
 var sz=w.tile_height(tile.verts,q+dz)-w.tile_height(tile.verts,q-dz)
 var p=tile.node.position+pose.origin
 var field=pan(Vector2(p.x,p.z))
 body.get_child(1).set_instance_shader_parameter("dune_plane",Vector3(sx,sz,0.)/(2.*pose.basis.y.length())+Vector3(0.,0.,field))
 var r=RandomNumberGenerator.new()
 r.seed=hash(Vector3i(int(p.x),int(p.z),index))
 var gravel=[]
 for j in 36:
  var a=j*2.4+r.randf_range(-.28,.28)
  var shift=dx*(3.22*cos(a))+dz*(2.08*sin(a))
  var b=q+shift*r.randf_range(.94,1.22)
  if maxf(absf(b.x),absf(b.y))>85.: continue
  var x=w.tile_height(tile.verts,b+Vector2(.25,0.))-w.tile_height(tile.verts,b-Vector2(.25,0.))
  var z=w.tile_height(tile.verts,b+Vector2(0.,.25))-w.tile_height(tile.verts,b-Vector2(0.,.25))
  var normal=Vector3(-x,.5,-z).normalized()
  var align=Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,r.randf()*TAU)
  var scale=r.randf_range(.38,1.44)*minf(size,1.12)
  var place=Vector3(b.x,w.tile_height(tile.verts,b),b.y)
  gravel.append(Transform3D(align.scaled(Vector3.ONE*scale),place-pose.origin))
 if gravel.is_empty(): return
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=forms.meshes["gravel"]
 mm.instance_count=gravel.size()
 for i in gravel.size(): mm.set_instance_transform(i,gravel[i])
 var node=MultiMeshInstance3D.new()
 node.multimesh=mm
 node.position=pose.origin
 node.visibility_range_end=32.
 node.visibility_range_end_margin=4.
 node.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 tile.node.add_child(node)

# Keep the original central footprint. Only placement needs the two wider
# shoulders. The actual collider follows the basalt mesh, including its hollow.
const SHOULDER_OFFSET=1.92
const SHOULDER_RADIUS=1.65

func shoulders_blocked(w,pos,axis):
 if not w.cap.wearer: return false
 var radius=SHOULDER_RADIUS*axis.length()
 for piece in w.cap.wearer.g.builder.pieces:
  var delta=piece.pos-pos
  if absf(delta.y)>3.+axis.length(): continue
  var gap=radius+(1.35 if piece.id=="foundation" else .65)
  var d=Vector2(delta.x,delta.z)
  var offset=Vector2(axis.x,axis.z)*SHOULDER_OFFSET
  if minf(d.distance_squared_to(offset),d.distance_squared_to(-offset))<gap*gap: return true
 return false

func spire(w,tile,id,index,pose,variant):
 var size=pose.basis.x.length()
 var pos=tile.node.position+pose.origin
 if shoulders_blocked(w,pos,pose.basis.x): return false
 var body=solid(w,tile,pose,variant)
 if DisplayServer.get_name()!="headless": skirt(w,tile,pose,body,index)
 tile.blocks.append(Vector3(pose.origin.x,2.31*size,pose.origin.z))
 for side in [-1.,1.]:
  var foot=pose.origin+pose.basis.x*(side*SHOULDER_OFFSET)
  tile.blocks.append(Vector3(foot.x,SHOULDER_RADIUS*size,foot.z))
 tile.sails.append({"pos":pos,"tip":tile.node.position+pose*forms.tip[variant],"body":body,"size":size})
 resource(w,tile,id,index,pose,"seam"+str(variant),"stormglass",0.)
 return true

func scatter(w,id,at,tile):
 prepare()
 tile.minerals=[]
 tile.sails=[]
 var rng=RandomNumberGenerator.new()
 var site=w.lookup(id)
 var marks=[]
 var families=[]
 var obstacles=tile.blocks.duplicate()
 var grass=[]
 var chips=[]
 for i in 110:
  # Changes to buildings, cleared trees or mined deposits cannot reroll a cell.
  rng.seed=hash(Vector4i(id.x,id.y,seed,i))
  var q=Vector2(rng.randf_range(-77.,77.),rng.randf_range(-77.,77.))
  var p=at+q
  var geo=w.layout.terrain.sample(p) if w.layout.terrain else Vector4.ZERO
  var strength=weight(w.layout,p,geo) if w.layout.terrain else float(w.index_at(p)==2)
  if p.distance_squared_to(landing_clearance)<36. or strength<.55 or w.water_at(p)>.12: continue
  if site and p.distance_to(site.p)<(57. if site.get("keeper",false) else 29.): continue
  var field=pan(p)
  var is_sail=i<10
  var radius=4.7 if is_sail else 2.25
  if marks.any(func(b): return q.distance_squared_to(b)<pow(radius+3.4,2.)): continue
  if obstacles.any(func(b):return q.distance_squared_to(Vector2(b.x,b.z))<pow(b.y+radius,2.)): continue
  var y=w.tile_height(tile.verts,q)
  var local=Vector3(q.x,y,q.y)
  var pos=local+tile.node.position
  var angle=-wind+rng.randf_range(-.41,.41)
  var s=rng.randf_range(.78,1.2)
  var basis=Basis(Vector3.UP,angle)
  var variant=rng.randi_range(0,3)
  var roll=rng.randf()
  var dx=w.tile_height(tile.verts,q+Vector2.RIGHT)-w.tile_height(tile.verts,q-Vector2.RIGHT)
  var dz=w.tile_height(tile.verts,q+Vector2.DOWN)-w.tile_height(tile.verts,q-Vector2.DOWN)
  var slope=Basis(Quaternion(Vector3.UP,Vector3(-dx,2.,-dz).normalized()))
  if i>=42:
   if roll<.18 or field>.84: chips.append(Transform3D((slope*basis).scaled(Vector3.ONE*s),local))
   else: grass.append(Transform3D((slope*basis).scaled(Vector3.ONE*s),local))
   continue
  if is_sail:
   if field>.75 and roll<.58: continue
   marks.append(q)
   if w.cap.overlaps_build(pos): continue
   var size=s*(1.59 if i%4==0 else 1.)
   var pose=Transform3D(basis.scaled(Vector3(size,s if size<1.3 else 1.+size*.34,size)),local)
   if field>.6 or i%4==0: families.append([i,pose,variant])
   if not spire(w,tile,id,i,pose,variant): continue
   for j in 8:
    var shift=basis*Vector3(cos(j*2.4),0.,sin(j*2.4))*((2.55+.93*absf(cos(j*2.4)))*size+.32*(j%3))
    var detail=local+shift
    detail.y=w.tile_height(tile.verts,Vector2(detail.x,detail.z))
    var pile=Transform3D(slope*Basis(Vector3.UP,j*1.7),detail)
    if j%3==0: chips.append(pile)
    else: grass.append(pile)
  else:
   var kind="salt" if field>.72 else ("clay" if field>.21 else ("iron_ore" if roll<.43 else "ironstone"))
   if kind=="salt" and roll<.52: continue
   var pose=Transform3D((slope*Basis(Vector3.UP,roll*TAU)).scaled(Vector3.ONE*s),local)
   resource(w,tile,id,i,pose,kind,kind,(1.17 if kind=="salt" else 1.76)*s)
   marks.append(q)
 # Small fans of glass follow the same wind as the parent crown.
 for group in families:
  var pose=group[1]
  for j in 2:
   var local=pose*Vector3(-5.3 if j==0 else 6.2,0.,1.55+float(j)*2.5)
   var q=Vector2(local.x,local.z)
   if maxf(absf(q.x),absf(q.y))>77.: continue
   var p=at+q
   if p.distance_squared_to(landing_clearance)<36. or w.index_at(p)!=2 or w.water_at(p)>.12: continue
   if site and p.distance_to(site.p)<(57. if site.get("keeper",false) else 29.): continue
   if marks.any(func(b):return q.distance_squared_to(b)<18.): continue
   if obstacles.any(func(b):return q.distance_squared_to(Vector2(b.x,b.z))<pow(b.y+2.5,2.)): continue
   local.y=w.tile_height(tile.verts,q)
   if absf(local.y-pose.origin.y)>2.1 or w.cap.overlaps_build(tile.node.position+local): continue
   var basis=pose.basis.rotated(Vector3.UP,.19-.37*j).scaled(Vector3.ONE*(.72-.13*j))
   spire(w,tile,id,110+group[0]*2+j,Transform3D(basis,local),(group[2]+1+j)%4)
   marks.append(q)
 preload("res://ribway.gd").place(w,id,tile)
 if DisplayServer.get_name()=="headless": return
 for name in ["chips","tuft"]:
  var batch=chips if name=="chips" else grass
  if batch.is_empty(): continue
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=forms.meshes[name]
  mm.instance_count=batch.size()
  for i in batch.size(): mm.set_instance_transform(i,batch[i])
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm
  node.visibility_range_end=78.
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  tile.node.add_child(node)
