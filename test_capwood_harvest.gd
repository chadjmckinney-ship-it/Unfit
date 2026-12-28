extends RefCounted

# Run in a throwaway world so streaming, save migration and capacity use real code.
static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.mode="play"
 g.gear={}
 g.bag=[0,0,0,0,0,0]
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 var inv=g.inventory
 inv.restore(null)
 var w=g.world
 var wild=w.wilds
 var p=w.ground(822,28)
 g.set_player_pos(p)
 var cell=wild.cell(Vector2(p.x,p.z))
 var tile=wild.tiles[cell]
 assert(tile.blackstone.size()>0 and tile.trees.size()>0)
 var tree=tile.trees[0]
 var tree_key=tree.key
 var rock=tile.blackstone[0]
 var rock_key=rock.key
 var ore_keys=tile.deposits.map(func(item):return item.key)
 for h in [rock,tree]:
  g.set_player_pos(h.pos+Vector3.BACK*3.)
  await g.get_tree().physics_frame
  await g.get_tree().physics_frame
  g.cam.look_at_from_position(g.to_global(g.pos+Vector3.UP*1.5),g.to_global(h.pos+Vector3.UP*.67))
  g.find_target()
  assert(g.harvest_target==h,g.prompt+" "+h.key)
  assert(wild.cap.nearby(g,32.,true).any(func(row):return row[1].key==h.key))
  assert(not w.clear_at(h.pos,.1))
  assert(preload("res://item_icons.gd").has(h.id))
  if h==rock:
   assert(rock.body.get_child(1).shape==w.surface_shape(rock.body.get_child(0).mesh))
   assert(g.cut_label().contains("Blackstone"))
   g.gear.cutter_mk2=true
   assert(g.mixed_yield(h)==["stone",8,"blackstone",4])
   g.gear.clear()
   inv.slots.fill(["hide",20])
   inv.slots[0]=null
   inv.publish()
   g.complete_harvest(rock)
   assert(not rock.taken and inv.slots[0]==null)
   inv.slots.fill(null)
   inv.publish()
   g.complete_harvest(rock)
   g.complete_harvest(rock)
   assert(rock.taken and w.clear_at(h.pos,.1) and g.creatures.clear_at(h.pos,.1))
   assert(inv.stash("stone")==6 and inv.stash("blackstone")==3)
 var born=g.elapsed
 var site=tree.pos
 g.complete_harvest(tree)
 assert(tree.taken and w.timber.stumps.has(tree_key) and inv.stash("timber")==0)
 assert(g.load_game())
 w=g.world
 inv=g.inventory
 assert(w.timber.falls.size()==1)
 for i in 145:
  if w.timber.falls.is_empty(): break
  await g.get_tree().physics_frame
 assert(w.timber.logs.size()==4)
 await g.get_tree().create_timer(.8).timeout
 for log_piece in w.timber.logs:
  var xyz=log_piece.body.position
  assert(xyz.y>=w.height(xyz.x,xyz.z)-.3)
 var first=w.timber.logs[0]
 g.gear.cutter_mk2=true
 assert(g.mixed_yield(first)==["timber",3,"cinderwood",2])
 g.gear.clear()
 g.complete_harvest(first)
 g.complete_harvest(first)
 assert(inv.stash("timber")==2 and inv.stash("cinderwood")==1)
 var home=w.ground(-3100,1600)
 g.set_player_pos(home)
 assert(w.timber.logs.is_empty() and w.timber.parked[tree_key].size()==3)
 assert(g.save_game() and g.load_game())
 w=g.world
 wild=w.wilds
 inv=g.inventory
 g.set_player_pos(site+Vector3.BACK*3.)
 tile=wild.tiles[cell]
 assert(tile.deposits.map(func(item):return item.key)==ore_keys)
 assert(tile.blackstone.any(func(a):return a.key==rock_key and a.taken and a.body.collision_layer==0))
 assert(tile.trees.any(func(a):return a.key==tree_key and a.taken and a.body.collision_layer==0))
 assert(w.timber.logs.size()==3 and w.timber.stumps.has(tree_key))
 for item in w.timber.logs.duplicate(): g.complete_harvest(item)
 assert(inv.stash("timber")==8 and inv.stash("cinderwood")==4)
 g.complete_harvest(w.timber.stumps[tree_key])
 assert(inv.stash("timber")==10 and inv.stash("cinderwood")==5 and w.clear_at(site,.12))
 var growing=tile.trees[1]
 var second=tile.trees[2]
 g.complete_harvest(second)
 for i in 160:
  if w.timber.falls.is_empty(): break
  await g.get_tree().physics_frame
 assert(w.timber.logs.size()==4)
 g.complete_harvest(growing)
 var later=growing.key
 g.set_player_pos(home)
 g.elapsed=born+g.Clock.DECAY-1.
 assert(g.save_game() and g.load_game())
 g.set_player_pos(site)
 w=g.world
 assert(w.timber.falls.size()==1 and w.timber.stumps.has(later) and w.timber.logs.size()==4)
 g.elapsed+=2.
 w.timber.expire()
 assert(w.timber.falls.is_empty() and w.timber.stumps.has(later))
 assert(w.timber.logs.is_empty() and not w.timber.stumps.has(tree_key))
 assert(g.inventory.stash("timber")==10 and g.inventory.stash("cinderwood")==5)
 # Old Landfall saves have no timer. Give them one full grace period.
 var older=w.harvestables.filter(func(h):return h.kind=="tree")[0]
 g.complete_harvest(older)
 var legacy=g.records.read_slot(g.save_path)
 legacy.woodcutting.falls[0].pop_back()
 assert(g.records.write_slot(g.save_path,legacy) and g.load_game())
 w=g.world
 assert(w.timber.falls[0].expires==g.elapsed+g.Clock.DECAY)
 for i in 160:
  if w.timber.falls.is_empty(): break
  await g.get_tree().physics_frame
 assert(w.timber.logs.size()>=2)
 g.elapsed+=g.Clock.DECAY
 assert(g.save_game() and w.timber.logs.is_empty() and w.timber.stumps.has(older.id))
 var bench=g.builder
 inv=g.inventory
 # Filling a rack in one go takes more than the 24 slots you start with
 g.gear.field_pack=true
 inv.slots.resize(inv.capacity())
 for id in inv.BULK:
  var base=inv.BULK[id]
  var special=inv.SPECIAL[base]
  assert(inv.accepts(id,special))
  for bad in ["chest","large_chest","cupboard","outpost_cabinet","stone_pile" if base=="timber" else "log_rack"]:
   assert(not inv.accepts(bad,special) and not inv.valid_slots([[special,1]],1,bad))
  var box=bench.place_piece(id,site+Vector3.RIGHT*bench.containers.size()*3.,.5)
  var limit=inv.bulk_capacity(id)
  inv.slots.fill(null)
  assert(inv.insert(inv.slots,base,limit/2)==0 and inv.insert(inv.slots,special,limit/2+1)==0)
  inv.publish()
  assert(inv.bulk(box,false))
  assert(inv.total(box.stock,special)==limit/2 and inv.total(box.stock,base)==limit/2)
  assert(inv.total(inv.slots,special)==1 and box.shown_special>0 and box.shown_special<box.shown_count)
 assert(g.save_game() and g.load_game())
 inv=g.inventory
 assert(g.builder.containers.size()==4)
 for box in g.builder.containers:
  var base=inv.BULK[box.id]
  assert(inv.total(box.stock,inv.SPECIAL[base])==inv.bulk_capacity(box.id)/2)
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Cinder trees and Blackstone, mixed yields, scanner, full pack, streaming, decay, bulk storage and reload")
