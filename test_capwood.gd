extends RefCounted

const Layout=preload("res://world_layout.gd")
const Habitat=preload("res://capwood_habitat.gd")

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 for key in ["ASH","AUTUMN","KESTREL","ISSARESCUE"]:
  var layout=Layout.new(key)
  var hab=Habitat.new(layout)
  var forest=0
  var gardens=0
  for y in range(-44,45):
   for x in range(-44,45):
    var p=Vector2(x,y)*333.
    if p.length()<430.: continue
    var geo=layout.terrain.sample(p)
    if layout.terrain.blend(p,geo).max_axis_index()!=0: continue
    if hab.garden(p,geo)>=.5: gardens+=1
    else: forest+=1
  assert(absf(float(gardens)/(gardens+forest)-.30)<.035)
 g.select_world("ASH",Layout.VERSION,true)
 g.mode="play"
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 var w=g.world
 var wild=w.wilds
 var cap=wild.cap
 for id in wild.rim_tiles:
  for b in wild.rim_tiles[id].blocks:
   var pos=wild.rim_tiles[id].node.position+Vector3(b.x,0.,b.z)
   assert(not w.clear_at(pos,.5) and not g.creatures.clear_at(pos,.5))
 var inv=g.inventory
 inv.restore(null)
 var counts={}
 var samples={}
 var cloud=null
 for bearing in 32:
  var p=Vector2.from_angle(bearing*2.4)*(820.+(bearing%4)*163.)
  g.set_player_pos(w.ground(p.x,p.y))
  assert(wild.index_at(p)==1)
  assert(wild.zone_at(p)==int(cap.field(wild,p).y>=.5))
  for tile in wild.tiles.values():
   for item in tile.crops:
    if not samples.has(item.id) and w.clear_at(item.pos,.19): samples[item.id]=item
  for i in range(-10,11):
   var pt=p+Vector2(i*9,49)
   g.pos=w.ground(pt.x,pt.y)
   cap.tick(g,0.)
   if cap.concentration>.9: cloud=g.pos
  if samples.size()==cap.ITEMS.size() and cloud!=null: break
 assert(samples.size()==cap.ITEMS.size() and cloud!=null)
 for kind in cap.ITEMS:
  var sample=samples[kind]
  g.set_player_pos(sample.pos+Vector3.UP*.06)
  g.trip.tick()
  g.find_target()
  assert(g.cap_target and g.cap_target.key==sample.key)
  assert(cap.nearby(g,35.,true).any(func(row): return row[1].key==sample.key))
  if kind in cap.Forage.ITEMS:
   assert(preload("res://item_icons.gd").has(kind))
   assert(g.prompt.contains(inv.defs[kind].name) and g.prompt.contains(cap.Forage.VERB[kind]))
   assert(inv.defs[kind].limit==30 and inv.defs[kind].group=="Materials")
   assert(inv.accepts("chest",kind) and inv.accepts("large_chest",kind))
   for destination in ["cupboard","outpost_cabinet","stone_pile","log_rack","outpost_bin","outpost_rack"]:
    assert(not inv.accepts(destination,kind))
   if kind=="spore_powder": assert(wild.zone_at(Vector2(sample.pos.x,sample.pos.z))==1)
   if kind=="mycelium_fiber":
    var tile=wild.tiles[wild.cell(Vector2(sample.pos.x,sample.pos.z))]
    assert(tile.trees.any(func(tree):return tree.pos.distance_to(sample.pos)<5.5))
  var prior=inv.slots.duplicate(true)
  inv.slots.fill(["stone",50])
  cap.collect(g,g.cap_target)
  assert(not cap.picked.has(sample.key))
  inv.slots=prior
  g.interact()
  assert(cap.picked.has(sample.key))
  assert(not cap.nearby(g,35.,true).any(func(row): return row[1].key==sample.key))
  cap.collect(g,sample)
  counts[kind]=inv.total(inv.slots,kind)
  assert(counts[kind]==sample.amount)
  assert(inv.valid_slots([[kind,30]],1,"chest") and not inv.valid_slots([[kind,31]],1,"pack"))
  assert(not inv.valid_slots([[kind,1]],1,"cupboard"))
 var box=g.builder.place_piece("chest",w.ground(8.,-6.),0.)
 for id in cap.Forage.ITEMS:
  assert(counts[id]==cap.Forage.YIELD[id])
  assert(inv.transfer(box,false,inv.slots.find([id,counts[id]])))
 g.set_player_pos(w.ground(-3500.,-1450.))
 for id in cap.Forage.ITEMS:
  var sample=samples[id]
  g.set_player_pos(sample.pos)
  var tile=wild.tiles[wild.cell(Vector2(sample.pos.x,sample.pos.z))]
  assert(tile.crops.any(func(c):return c.key==sample.key and c.taken and c.pos.is_equal_approx(sample.pos)))
 # There is no forced path or station at the previous tutorial destination.
 assert(w.layout.landmarks.is_empty() and not w.layout.on_pass(Vector2(680,0),8.,840.))
 g.set_player_pos(cloud)
 g.trip.tick()
 g.shelter.sheltered=false
 cap.tick(g,14.)
 assert(cap.exposure>.4 and cap.recovery()<.9)
 var dose=cap.exposure
 assert(g.save_game() and g.load_game())
 assert(g.world.layout.key=="ASH")
 wild=g.world.wilds
 cap=wild.cap
 assert(is_equal_approx(cap.exposure,dose))
 g.shelter.sheltered=true
 cap.tick(g,32.)
 assert(cap.recovery()==1.)
 var restored=g.builder.containers[0]
 for id in cap.Forage.ITEMS:
  assert(g.inventory.transfer(restored,true,restored.stock.find([id,counts[id]])))
 print("PASS mycelium roots, Glowcaps and spore bulbs, prompts, icons, scanner, chest transfers and persistence")
 for kind in counts:
  assert(g.inventory.total(g.inventory.slots,kind)==counts[kind])
  var sample=samples[kind]
  g.set_player_pos(sample.pos)
  var tile=wild.tiles[wild.cell(Vector2(g.pos.x,g.pos.z))]
  assert(tile.crops.any(func(item):return item.key==sample.key and item.taken))
  assert(wild.tiles.size()<=49)
 g.set_player_pos(g.world.ground(0.,0.))
 g.shelter.sheltered=false
 cap.tick(g,2.)
 assert(cap.density==0. and cap.concentration==0.)
 preload("res://test_cinder_food.gd").patches(g,samples)
 preload("res://test_exploration.gd").verify_radio(g)
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Capwood seed balance, gathering, full packs, storage, spores, shelter, unload and save/reload")
