extends RefCounted

const Habitat=preload("res://capwood_habitat.gd")
const Forms=preload("res://capwood_mesh.gd")
const Atlas=preload("res://landing_surfaces.gd")
const Forage=preload("res://capwood_forage.gd")
const ORIGINAL=["resin","hardcap","spore_leather"]
const ITEMS=ORIGINAL+Forage.ITEMS
var discoveries=preload("res://cinder_sites.gd").new()
var habitat
var seed:int
var paint=ShaderMaterial.new()
var remark=0
var material=ShaderMaterial.new()
var meshes={}
var picked={}
var regrow_on={} # World day by stable patch key, including unloaded tiles.
var basalt=preload("res://blackstone.gd").new()
var trunks=[]
var ore=preload("res://alloy_deposits.gd").new()
# Both the ambient haze and local spore clouds add to this meter.
# Resist only incoming doses. Purging and save restoration are unmodified.
var wearer
var dose=0.
var exposure:
 get: return dose
 set(value):
  if value>dose and wearer:
   value=dose+(value-dose)*(1.-spore_resistance())
  dose=clampf(value,0.,1.)
var concentration=0.
var density=0.
var garden=0.
var announced=false

func setup(w):
 habitat=Habitat.new(w.layout)
 seed=w.layout.stream(551777)
 basalt.setup(w)
 discoveries.setup(w)
 var forms=Forms.new()
 for i in 4: trunks.append(w.surface_shape(forms.tree(i>=2,false,i%2,true)))
 if DisplayServer.get_name()=="headless": return
 material.shader=preload("res://capwood.gdshader")
 material.set_shader_parameter("strata",w.relief_texture())
 Atlas.bind_material(material,Atlas.BARK)
 for i in 4:
  for far in [false,true]: meshes[i+(4 if far else 0)]=forms.tree(i>=2,far,i%2)
 for id in ORIGINAL+["cup"]: meshes[id]=forms.cluster(id)
 var forage=Forage.new()
 paint.shader=preload("res://capwood_forage.gdshader")
 for id in Forage.ITEMS: meshes[id]=forage.build(id,paint)

func field(wild,p:Vector2)->Vector2:
 var layout=wild.layout
 if layout.terrain:
  var geo=layout.terrain.sample(p)
  return Vector2(layout.terrain.blend(p,geo).x,habitat.garden(p,geo))
 return Vector2(float(wild.index_at(p)==1),habitat.garden(p,Vector4(64.,0.,layout.water(p),0.)))

# A single sample drives air, sound and the player's exposure. Dense golden
# clouds slow recovery, never do direct damage. Clear air purges the dose.
func tick(g,dt,weather=null):
 var w=g.world
 var p=Vector2(g.pos.x,g.pos.z)
 var fringe=smoothstep(0.,48.,-w.Landscape.distance_left(p))
 var f=field(w.wilds,p) if fringe>0. else Vector2.ZERO
 density=fringe*smoothstep(.16,.96,f.x)
 garden=f.y
 var mist=habitat.banks.get_noise_2d(p.x+115.,p.y+337.)
 concentration=density*garden*smoothstep(-.09,.32,mist)
 var storm=0.
 if weather:
  weather.bloom.tick(weather,self,dt)
  storm=weather.bloom.storm_dose
  concentration=maxf(concentration,storm)
 var plume=discoveries.tick(g,dt)
 concentration=maxf(concentration,plume)
 if g.shelter.sheltered:
  plume=0.
  concentration=0.
  storm=0.
 var posted=g.yard.clear(g.pos)
 g.yard.held=posted and (concentration>.05 or plume>0. or exposure>.015)
 if g.air.clean or posted:
  plume=0.
  concentration=0.
  storm=0.
  exposure-=dt*g.air.CLEAR
 exposure+=dt*maxf(lerpf(-.043,.048,concentration)+.032*storm,lerpf(-.043,.21,plume))
 if exposure>.16 and not announced and g.message_time<=0. and (remark!=1 or storm==0.):
  announced=true
  g.say("These spores would shut down an Orrun’s lungs. Yours are irritated. Step out of the gold haze to catch your breath.",7.)

func spore_resistance():
 if not wearer: return 0.
 var armor=wearer.Gear.bonus(wearer,"Spore resistance")*.01
 var used_to_it=wearer.g.mother.gift.RESIST if wearer.g.mother.won else 0.
 return 1.-(1.-armor)*(1.-wearer.g.food.total("spore_resist"))*(1.-used_to_it)

func recovery():
 return 1.-.42*smoothstep(.08,.94,exposure)

func serialize():
 return {"picked":picked.keys(),"regrow_on":regrow_on.duplicate(),"dose":exposure,"warned":announced,"night_remark":remark,"discoveries":discoveries.serialize()}

func expire_patches(day):
 for key in regrow_on.keys():
  if day>=regrow_on[key]:
   regrow_on.erase(key)
   picked.erase(key)

func refresh(wild,day):
 expire_patches(day)
 for tile in wild.tiles.values()+wild.rim_tiles.values():
  for item in tile.crops:
   if item.id in Forage.ITEMS and item.taken and not picked.has(item.key) and not overlaps_build(item.pos):
    set_taken(item,false)

func restore(wild,data,day=0):
 picked.clear()
 regrow_on.clear()
 exposure=0.
 announced=false
 remark=0
 if data is Dictionary:
  var heard=data.get("night_remark",0)
  if heard is float or heard is int: remark=clampi(int(heard),0,2)
  var keys=data.get("picked")
  if keys is Array:
   for key in keys:
    if key is String and key.length()<32: picked[key]=true
  # Pre-timer saves did not record the harvest day. Reopen only the
  # understory keys. Numeric crops, trees and ore stay depleted.
  var timers=data.get("regrow_on",{})
  for key in picked.keys():
   var token=key.get_slice("/",1)
   if not (token.begins_with("cap") or token.begins_with("fiber")): continue
   var due=timers.get(key) if timers is Dictionary else null
   if (due is float or due is int) and is_finite(due) and due>day:
    regrow_on[key]=int(due)
   else: picked.erase(key)
  var saved=data.get("dose",0.)
  if (saved is float or saved is int) and is_finite(saved): dose=clampf(saved,0.,1.)
  announced=data.get("warned") is bool and data.warned
 for tile in wild.tiles.values()+wild.rim_tiles.values():
  for item in tile.crops:
   set_taken(item,picked.has(item.key) or ((item.id in Forage.ITEMS or item.key.contains("/amber")) and overlaps_build(item.pos)))
  for item in tile.get("deposits",[]):
   ore.set_mined(wild,item,picked.has(item.key))
  apply_harvest(wild,tile)

# Roll the understory last so adding a new species never moves an existing
# crop or ore seam. Each candidate owns its roll even if a neighbor is gone.
func understory(wild,id,at,tile):
 var rng=RandomNumberGenerator.new()
 rng.seed=hash(Vector3i(id.x,id.y,seed^0x41af8))
 var site=wild.lookup(id)
 var batch={}
 var fresh=[]
 var fringe=not tile.has("verts")
 var verts=tile.get("verts",PackedVector3Array())
 var base=tile.node.position
 # Roots follow the mature trees. The other candidates use a jittered grid
 # so a garden can still bear spores and lights in gaps between trees.
 for i in tile.trees.size()+81:
  var q:Vector2
  var kind:String
  var token:String
  if i<81:
   q=Vector2(i%9-4,i/9-4)*18.+Vector2(rng.randf_range(-8.,8.),rng.randf_range(-8.,8.))
   token="/cap"+str(i)
   kind=""
  else:
   var tree=tile.trees[i-81]
   if rng.randf()>.18: continue
   var loc=tree.pose.origin
   q=Vector2(loc.x,loc.z)+Vector2.from_angle(rng.randf()*TAU)*tree.scale*3.38
   kind="mycelium_fiber"
   token="/fiber"+tree.key.get_slice("/tree",1)
  var roll=rng.randf()
  var angle=rng.randf()*TAU
  var size=rng.randf_range(.83,1.21)
  if maxf(absf(q.x),absf(q.y))>=84.: continue
  var p=at+q
  if wild.layout.on_pass(p,4.,840.) or (site and site.p.distance_to(p)<14.): continue
  if fringe and wild.VALLEY.distance_left(p)>-12.: continue
  var uv=(q+Vector2.ONE*wild.HALF)/wild.STEP
  var k=roundi(uv.y)*(wild.CELLS+1)+roundi(uv.x)
  if not fringe and (tile.cover[k].x<.30 or tile.water[k]>.12): continue
  if wild.index_at(p)!=1: continue
  if kind=="":
   var garden=field(wild,p).y
   if garden>=.5:
    if roll>.52: continue
    kind="spore_powder" if roll<.30 else "glowcap"
   else:
    if roll>.115: continue
    kind="glowcap"
  if tile.blocks.any(func(b):return Vector2(b.x,b.z).distance_squared_to(q)<(b.y+1.03)*(b.y+1.03)): continue
  var h=wild.plant_height(at,verts,q)
  var pos=Vector3(p.x,h,p.y)
  if tile.crops.any(func(c):return c.pos.distance_squared_to(pos)<8.): continue
  if tile.get("deposits",[]).any(func(c):return c.pos.distance_squared_to(pos)<9.): continue
  var dx=wild.plant_height(at,verts,q+Vector2.RIGHT*.6)-wild.plant_height(at,verts,q-Vector2.RIGHT*.6)
  var dz=wild.plant_height(at,verts,q+Vector2.DOWN*.6)-wild.plant_height(at,verts,q-Vector2.DOWN*.6)
  if absf(dx)+absf(dz)>.85: continue
  var normal=Vector3(-dx,1.2,-dz).normalized()
  var basis=Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,angle)
  var pose=Transform3D(basis.scaled(Vector3.ONE*size),pos-base)
  add(batch,kind,pose)
  var item={"key":wild.code(id)+token,"id":kind,"pos":pos,"pose":pose,"group":null,
   "slot":batch[kind].size()-1,"amount":Forage.YIELD[kind],"taken":false}
  tile.crops.append(item)
  fresh.append(item)
 var groups={}
 if not meshes.is_empty():
  for kind in batch:
   var bounds=AABB(batch[kind][0].origin,Vector3.ZERO)
   for pose in batch[kind]: bounds=bounds.expand(pose.origin)
   groups[kind]=group(tile.node,kind,batch[kind],bounds.grow(2.))
 for item in fresh:
  item.group=groups.get(item.id)
  if picked.has(item.key) or overlaps_build(item.pos): set_taken(item,true)

# Roll every original obstacle before removing harvested ones. Otherwise a
# missing trunk could change where an alloy seam appears on the next visit.
func apply_harvest(wild,tile):
 for item in tile.get("blackstone",[]):
  if not item.taken and (picked.has(item.key) or overlaps_build(item.pos)):
   ore.set_mined(wild,item,true)
 for tree in tile.trees:
  if not tree.taken and picked.has(tree.key): fell(wild,tree,true)

func overlaps_build(pos):
 if not wearer: return false
 for piece in wearer.g.builder.pieces:
  if piece.pos.distance_squared_to(pos)<14.: return true
 return false

func fell(wild,tree,restoring=false):
 if tree.taken or not is_instance_valid(tree.body): return
 tree.taken=true
 picked[tree.key]=true
 tree.body.collision_layer=0
 for group_mesh in tree.groups:
  group_mesh.set_instance_transform(tree.slot,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),tree.pose.origin-Vector3.UP*35.))
 var wood=wild.w.timber
 if not picked.has(tree.key+"/clear"):
  wood.stump(tree)
  footprint(wild,tree,wood.stump_radius(tree))
 else: footprint(wild,tree,0.)
 if restoring: wood.resume_tree(tree)
 else: wood.fell(tree)

func footprint(wild,tree,radius):
 if tree.blocker_idx>=0:
  wild.w.blockers[tree.blocker_idx].y=radius
 else:
  var blocks=wild.tiles[tree.cell].blocks
  blocks.erase(tree.block)
  tree.block.y=radius
  if radius>0.: blocks.append(tree.block)
 wild.chunks_built+=1

func set_taken(item,taken):
 item.taken=taken
 if item.group:
  var pose=item.pose
  if taken:
   pose.basis=Basis.IDENTITY.scaled(Vector3.ONE*.0001)
   pose.origin.y-=30.
  item.group.set_instance_transform(item.slot,pose)

func nearby(g,reach:float,scan=false):
 var wild=g.world.wilds
 var p=Vector2(g.pos.x,g.pos.z)
 var lo=wild.cell(p-Vector2.ONE*reach)
 var hi=wild.cell(p+Vector2.ONE*reach)
 var found=[]
 for y in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   var id=Vector2i(x,y)
   var tile=wild.tiles.get(id,wild.rim_tiles.get(id))
   if not tile: continue
   var candidates=tile.crops+tile.get("deposits",[])+tile.get("blackstone",[])+tile.trees+tile.get("minerals",[]) if scan else tile.crops
   for item in candidates:
    if item.taken: continue
    var diff=item.pos-g.pos
    var d=diff.length()
    if d>reach: continue
    diff.y=0.
    var facing=g.aim.dot(diff.normalized())
    if not scan and facing<.64 and d>1.24: continue
    found.append([d if scan else d-facing*1.48,item])
 found.sort_custom(func(a,b):return a[0]<b[0])
 return found

func mine(g,item):
 if item.taken or not is_instance_valid(item.body): return
 var amount=g.harvest_amount(item)
 if not g.inventory.pay({},item.id,amount,true):
  g.say("Pack full. Make room for the ore.",3.,"SUIT   /   PACK")
  return
 picked[item.key]=true
 ore.set_mined(g.world.wilds,item,true)
 g.harvest_sound("ore",item.pos)
 g.say("Alloy ore +%d. Smelt it with timber at a Frontier Field Forge."%amount,4.,"SUIT   /   CUTTER")
 g.save_game()

func collect(g,item):
 if item.taken or picked.has(item.key): return
 if not g.inventory.pay({},item.id,item.amount,true):
  g.say("Pack full. Make room before gathering.",3.,"SUIT   /   PACK")
  return
 picked[item.key]=true
 if item.id in Forage.REGROW_DAYS:
  regrow_on[item.key]=int(g.elapsed/g.Clock.DAY)+Forage.REGROW_DAYS[item.id]
 set_taken(item,true)
 g.harvest_sound(item.id,item.pos)
 if item.id=="resin": g.creatures.life.maw.robbed(item.pos)
 g.say("+%d   %s"%[item.amount,g.inventory.defs[item.id].name],2.,"SUIT   /   PACK")
 g.save_game()

func group(parent,kind,poses,bounds,custom_mesh=null):
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=custom_mesh if custom_mesh else meshes[kind]
 mm.instance_count=poses.size()
 for i in poses.size(): mm.set_instance_transform(i,poses[i])
 var node=MultiMeshInstance3D.new()
 node.multimesh=mm
 if not custom_mesh and kind not in Forage.ITEMS: node.material_override=material
 node.custom_aabb=bounds
 if kind is int:
  node.visibility_range_begin=0. if kind<4 else 83.
  node.visibility_range_end=83. if kind<4 else 289.
  node.visibility_range_begin_margin=0.
  node.visibility_range_end_margin=0.
 else: node.visibility_range_end=79. if kind=="cup" else 146.
 if kind not in Forage.ITEMS and (not kind is int or kind>=4): node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return mm

func add(batch,kind,pose):
 if not batch.has(kind): batch[kind]=[]
 batch[kind].append(pose)

# Stand spacing, mushroom variety and harvest IDs are independent of graphics
# quality and the order that neighboring sectors finish loading.
func scatter(wild,id,at,data,body,verts,cover,water):
 var rng=RandomNumberGenerator.new()
 rng.seed=hash(Vector3i(id.x,id.y,seed))
 var site=wild.lookup(id)
 var batch={}
 var base=Vector3(at.x,0.,at.y)
 data.trees=[]
 var tree_at={}
 var spots=[]
 var stones=[]
 var width=wild.TILE
 var fringe=verts.is_empty()
 for i in 144+200:
  var tree=i<144
  var q=Vector2(rng.randf(),rng.randf())
  if tree: q=(Vector2(i%12,i/12)+q*.86+Vector2(.07,.07))/12.
  q=(q-Vector2(.5,.5))*(width-2.)
  var p=at+q
  if wild.layout.on_pass(p,9. if tree else 3.,840.) or (site and site.p.distance_to(p)<(24. if tree else 12.)): continue
  var uv=(q+Vector2.ONE*wild.HALF)/wild.STEP
  var k=roundi(uv.y)*(wild.CELLS+1)+roundi(uv.x)
  var edge=-wild.VALLEY.distance_left(p) if fringe else 100.
  if edge<10.: continue
  var f=field(wild,p) if fringe else cover[k]
  if f.x<.01 or rng.randf()>f.x*smoothstep(10.,42.,edge): continue
  var wetness=0. if fringe else water[k]
  if wetness>.37: continue
  var wet=rng.randf()<f.y
  var h=wild.plant_height(at,verts,q)
  var loc=Vector3(q.x,h,q.y)
  var a=rng.randf()*TAU
  if not tree and wet and (wetness>.04 or i%4==0):
   var size=.71+1.28*absf(sin(a*6.))
   for j in 4:
    var off=Vector2.from_angle(a+j*.67)*(j*size*.53)
    var uv_stone=q+off
    if absf(uv_stone.x)>=85. or absf(uv_stone.y)>=85.: continue
    var rock=Vector3(uv_stone.x,wild.plant_height(at,verts,uv_stone)-.083,uv_stone.y)
    stones.append(Transform3D(Basis(Vector3.UP,a+j*.24).scaled_local(Vector3(size,.37*size,.72*size)),rock))
    size*=.81
  if tree:
   if fringe:
    var rise=wild.w.land.height(p.x+1.,p.y)-wild.w.land.height(p.x-1.,p.y)
    var slope=wild.w.land.height(p.x,p.y+1.)-wild.w.land.height(p.x,p.y-1.)
    if absf(rise)+absf(slope)>1.35: continue
   if rng.randf()>(.27 if wet else .89): continue
   if spots.any(func(v):return v.distance_squared_to(q)<40.): continue
   spots.append(q)
   var size=rng.randf_range(.72,1.39)
   var stretch=rng.randf_range(.78,1.23)
   var pose=Transform3D(Basis(Vector3.UP,a).scaled_local(Vector3(size,size*stretch,size)),loc)
   var kind=rng.randi_range(0,1)+(2 if wet else 0)
   add(batch,kind,pose)
   # Only the solid trunk stops movement. Roots, tendrils and caps are foliage.
   var solid=StaticBody3D.new()
   solid.transform=pose
   solid.collision_mask=0
   wild.w.SurfaceCollision.attach(solid,trunks[kind])
   data.node.add_child(solid)
   var block=Vector3(loc.x,1.61*size,loc.z)
   var record={"key":wild.code(id)+"/tree"+str(i),"id":"cinderwood","kind":"tree","cell":id,
    "pos":base+loc,"pose":pose,"scale":size,"height":(10. if wet else 13.)*size*stretch,
    "body":solid,"duration":2.25,"taken":false,"variant":kind,"block":block,
    "blocker_idx":data.blocks.size() if fringe else -1,"groups":[]}
   data.blocks.append(block)
   solid.set_meta("harvestable",record)
   data.trees.append(record)
   tree_at[loc]=record
   if rng.randf()>.19 or wet: continue
   q+=Vector2.from_angle(a)*size*2.11
   if absf(q.x)>=85. or absf(q.y)>=85.: continue
   loc=Vector3(q.x,wild.plant_height(at,verts,q),q.y)
  elif wet and rng.randf()<.78:
   add(batch,"cup",Transform3D(Basis(Vector3.UP,a).scaled(rng.randf_range(.75,2.45)*Vector3.ONE),loc))
   continue
  elif rng.randf()>.18: continue
  if not tree and spots.any(func(v):return v.distance_squared_to(q)<8.): continue
  var item_id="resin" if tree else ("spore_leather" if wet else "hardcap")
  var item_pose=Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*1.38),loc)
  add(batch,item_id,item_pose)
  data.crops.append({"key":wild.code(id)+"/"+str(i),"id":item_id,"pos":base+loc,"pose":item_pose,
   "group":null,"slot":batch[item_id].size()-1,"amount":1 if wet else 2,"taken":false})
 if not stones.is_empty() and not meshes.is_empty():
  var rocks=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=wild.w.flora.meshes[2]
  mm.instance_count=stones.size()
  for j in stones.size(): mm.set_instance_transform(j,stones[j])
  rocks.multimesh=mm
  rocks.material_override=wild.w.flora.rock_mat
  rocks.visibility_range_end=155.
  data.node.add_child(rocks)
 var groups={}
 if not meshes.is_empty():
  for kind in batch:
   var sectors={}
   for pose in batch[kind]:
    var key=Vector2i.ZERO
    if kind is int or kind=="cup":
     key=Vector2i(floori(pose.origin.x/52.),floori(pose.origin.z/52.))
    if not sectors.has(key): sectors[key]=[]
    sectors[key].append(pose)
   for poses in sectors.values():
    var bounds=AABB(poses[0].origin,Vector3.ZERO)
    for xf in poses: bounds=bounds.expand(xf.origin)
    bounds=bounds.grow(26. if kind is int else 3.)
    groups[kind]=group(data.node,kind,poses,bounds)
    if kind is int:
     var far=group(data.node,kind+4,poses,bounds)
     for j in poses.size():
      var tree=tree_at[poses[j].origin]
      tree.groups=[groups[kind],far]
      tree.slot=j
 for item in data.crops:
  item.group=groups.get(item.id)
  if picked.has(item.key): set_taken(item,true)
