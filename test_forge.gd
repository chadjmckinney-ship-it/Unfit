extends RefCounted

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.mode="play"
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 g.gear={}
 g.bag=[10,20,0,0,0,0]
 var inv=g.inventory
 inv.restore(null)
 var w=g.world
 var wild=w.wilds
 g.set_player_pos(w.ground(822.,28.))
 var cell=wild.cell(Vector2(822.,28.))
 var tile=wild.tiles[cell]
 assert(tile.deposits.size()>0)
 for data in wild.tiles.values():
  for ore in data.deposits:
   assert(wild.index_at(Vector2(ore.pos.x,ore.pos.z))==1)
   assert(ore.body.get_child(1).shape==w.surface_shape(ore.body.get_child(0).mesh))
 var sample=tile.deposits[0]
 var key=sample.key
 g.set_player_pos(sample.pos+Vector3.BACK*2.4)
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 g.cam.look_at_from_position(g.to_global(g.pos+Vector3.UP*1.52),g.to_global(sample.pos+Vector3.UP*.56))
 g.find_target()
 assert(g.harvest_target==sample and g.prompt.contains("Alloy ore"),g.prompt)
 assert(wild.cap.nearby(g,32.,true).any(func(pair):return pair[1].key==key))
 assert(not wild.clear(sample.pos,.05) and not g.creatures.clear_at(sample.pos,.05))
 var before=inv.slots.duplicate(true)
 inv.slots.fill(["stone",50])
 inv.publish()
 g.complete_harvest(sample)
 assert(not sample.taken and not wild.cap.picked.has(key))
 inv.slots.assign(before)
 inv.publish()
 g.complete_harvest(sample)
 g.complete_harvest(sample)
 assert(inv.stash("alloy_ore")==6 and sample.taken and not sample.body.visible)
 assert(sample.body.collision_layer==0 and wild.clear(sample.pos,.05) and g.creatures.clear_at(sample.pos,.05))
 assert(inv.valid_slots([["alloy_ore",30]],1,"chest") and not inv.valid_slots([["alloy_ore",1]],1,"cupboard"))
 assert(g.load_game())
 tile=g.world.wilds.tiles[cell]
 assert(tile.deposits.any(func(item): return item.key==key and item.taken and item.body.collision_layer==0))
 var b=g.builder
 inv=g.inventory
 var d=b.piece_def("forge")
 assert(d.cost==[6,20,0,0,0,0] and d.parts=={"resin":4,"spore_leather":2})
 var p=Vector3(0.,.32,6.5)
 g.set_player_pos(p+Vector3.BACK*2.65)
 b.place_piece("foundation",p,0.)
 b.select_piece(b.PIECES.find(d))
 g.building=true
 inv.give("resin",4)
 inv.give("spore_leather",1)
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 g.cam.look_at_from_position(g.to_global(g.pos+Vector3.UP*1.6),g.to_global(p))
 g.interact()
 assert(b.forges.is_empty() and inv.stash("resin")==4 and g.bag[1]==20)
 inv.give("spore_leather",1)
 g.interact()
 assert(b.forges.size()==1,b.preview_reason)
 var rec=b.forges[0]
 assert(rec.pos.is_equal_approx(p) and inv.stash("resin")==0 and inv.stash("spore_leather")==0)
 assert(g.bag==[4,0,0,0,0,0] and not rec.fire.visible)
 g.building=false
 b.set_ghost_visible(false)
 await g.get_tree().physics_frame
 g.cam.look_at_from_position(g.to_global(g.pos+Vector3.UP*1.6),g.to_global(p+Vector3(.33,.83,0.)))
 g.interact()
 assert(g.mode=="forge",g.prompt)
 var f=g.forge
 f.one.pressed.emit()
 assert(rec.queued==1 and rec.fire.visible and inv.stash("alloy_ore")==3 and g.bag[0]==2)
 f.cancel.pressed.emit()
 assert(rec.queued==0 and inv.stash("alloy_ore")==6 and g.bag[0]==4)
 f.all.pressed.emit()
 assert(rec.queued==2 and inv.stash("alloy_ore")==0 and g.bag[0]==0)
 assert(b.remove_piece(rec)==null)
 f.tick(g,17.)
 g.resume_play()
 g.elapsed+=42.
 f.tick(g)
 assert(not rec.ready)
 assert(g.save_game() and g.load_game())
 b=g.builder
 rec=b.forges[0]
 assert(rec.queued==2 and is_equal_approx(rec.due-g.elapsed,1.))
 g.elapsed+=1.1
 f.tick(g)
 assert(rec.queued==1 and rec.ready==1 and rec.ingot.visible)
 g.elapsed+=180.
 f.tick(g)
 assert(rec.queued==0 and rec.ready==2 and not rec.fire.visible and b.remove_piece(rec)==null)
 assert(g.save_game() and g.load_game())
 b=g.builder
 rec=b.forges[0]
 inv=g.inventory
 g.open_screen("forge")
 f.open(rec)
 before=inv.slots.duplicate(true)
 inv.slots.fill(["stone",50])
 inv.publish()
 f.take.pressed.emit()
 assert(rec.ready==2 and g.bag[3]==0)
 inv.slots.assign(before)
 inv.publish()
 f.take.pressed.emit()
 f.collect()
 assert(rec.ready==0 and g.bag[3]==2 and not rec.ingot.visible and f.first_ingot)
 g.resume_play()
 inv.give("timber",12)
 assert(inv.spend(b.piece_def("large_chest").cost) and g.bag[3]==0)
 g.building=true
 b.aim_dismantle=rec
 g.dismantle_aimed()
 assert(b.forges.is_empty() and inv.stash("resin")==4 and inv.stash("spore_leather")==2)
 assert(g.bag==d.cost)
 g.building=false
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Capwood mining, forge costs, placement, queue, refunds, full packs, sleep, alloy spending and reloads")
