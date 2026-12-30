extends "res://test_kiln.gd"
# The Brick Forge, iron, and the Fired bench that needs both.

func run(game):
 g=game
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 g.builder.clear_all()
 g.creatures.clear_wild()
 g.elapsed=g.Clock.DAY*4.+200.
 g.gear={"hushcap_pack":true}
 g.combat.held=0
 g.forge.first_iron=false
 g.forge.first_ingot=false
 bare()
 await smelting()
 await bench()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())

func smelting():
 var b=g.builder
 var inv=g.inventory
 var d=b.piece_def("brick_forge")
 assert(d.cost==[0,0,0,4,0,0] and d.parts=={"brick":24,"ironstone":6} and b.locked(d)=="")
 var p=site()
 g.set_player_pos(p+Vector3(0,.02,3.4))
 inv.give("hull_alloy",4)
 for item in d.parts: inv.give(item,d.parts[item])
 await settle()
 assert(b.validate_placement(d,p,0.,g.pos,inv.stock()),b.preview_reason)
 assert(not b.validate_placement(d,p,0.,p+Vector3(0,0,.8),inv.stock()) and b.preview_reason=="Too close to you",b.preview_reason)
 var crate=b.place_piece("chest",p+Vector3(.8,0,.3),0.)
 await settle()
 assert(not b.validate_placement(d,p,0.,g.pos,inv.stock()) and b.preview_reason=="Leave space for the forge",b.preview_reason)
 b.remove_piece(crate)
 await settle()
 assert(inv.spend(d.cost,d.parts) and count("brick")==0 and count("ironstone")==0 and g.bag[3]==0)
 var rec=b.place_piece("brick_forge",p,0.)
 await settle()
 assert(b.forges==[rec] and b.kilns.is_empty() and not rec.fire.visible)
 # Fitted collision: the slab, the anvil and the leathers stop you. The hearth, the ash hole and under the hood stay open.
 var up=g.global_position+p
 var ray=func(a,c): return g.creatures.ray(p+a,p+c,2)
 var slab=ray.call(Vector3(.25,1.3,.10),Vector3(.25,.1,.10))
 assert(slab and absf(slab.position.y-up.y-.78)<.03,str(slab))
 assert(ray.call(Vector3(.28,1.2,.32),Vector3(.28,.795,.32)).is_empty(),"Something lies on the lip with no iron made")
 var hearth=ray.call(Vector3(-.05,1.25,3),Vector3(-.05,1.25,-3))
 assert(hearth and hearth.position.z-up.z<-.12,"The fire is walled up: %s"%str(hearth))
 var hole=ray.call(Vector3(-.05,.22,3),Vector3(-.05,.22,-3))
 assert(hole and hole.position.z-up.z<.25,"The ash hole is walled up: %s"%str(hole))
 var anvil=ray.call(Vector3(.80,2.,.10),Vector3(.80,0,.10))
 assert(anvil and anvil.position.y-up.y>.55 and anvil.position.y-up.y<.95,str(anvil))
 assert(not ray.call(Vector3(-.95,.7,3),Vector3(-.95,.7,-3)).is_empty(),"You can walk through the leathers")
 assert(ray.call(Vector3(.85,1.5,3),Vector3(.85,1.5,-3)).is_empty())
 # Its screen
 see(p+Vector3(.2,.6,.4))
 g.find_target()
 assert(is_same(g.forge_target,rec) and g.prompt=="E    Brick Forge",g.prompt)
 inv.give("iron_ore",60)
 inv.give("cinderwood",30)
 inv.give("alloy_ore",9)
 inv.give("timber",9)
 g.interact()
 var f=g.forge
 assert(g.mode=="forge" and f.visible and f.station==rec and f.available==20)
 await g.shot("Brick-Forge-Screen")
 f.one.pressed.emit()
 assert(rec.queued==1 and rec.fire.visible and count("iron_ore")==57 and count("cinderwood")==29 and count("alloy_ore")==9 and g.bag[0]==9)
 f.cancel.pressed.emit()
 assert(rec.queued==0 and not rec.fire.visible and count("iron_ore")==60 and count("cinderwood")==30)
 f.all.pressed.emit()
 assert(rec.queued==20 and count("iron_ore")==0 and count("cinderwood")==10 and f.available==0)
 assert(b.remove_piece(rec)==null)
 for i in 90: f.tick(g,1./30.)
 assert(rec.heat==1.)
 g.resume_play()
 var left=rec.due-g.elapsed
 assert(absf(left-57.)<.1,str(left))
 g.elapsed+=30.
 assert(g.save_game() and g.load_game())
 b=g.builder
 inv=g.inventory
 f=g.forge
 rec=b.forges[0]
 assert(rec.id=="brick_forge" and rec.queued==20 and rec.ready==0 and is_equal_approx(rec.due-g.elapsed,left-30.) and rec.fire.visible)
 g.elapsed+=147.5
 f.tick(g)
 assert(rec.queued==17 and rec.ready==3,"%d %d"%[rec.queued,rec.ready])
 assert(rec.ingot.visible and rec.ingot.get_node("Solid").collision_layer==2)
 await settle()
 assert(not g.creatures.ray(p+Vector3(.28,1.2,.32),p+Vector3(.28,.795,.32),2).is_empty(),"The iron on the lip isn't solid")
 g.elapsed+=5000.
 f.tick(g)
 assert(rec.queued==0 and rec.ready==20 and not rec.fire.visible)
 for i in 200:
  g.elapsed+=1./30.
  f.tick(g)
 assert(rec.heat==0. and rec.bellows.scale.y==1.)
 # A full pack takes what fits
 g.open_screen("forge")
 f.open(rec)
 inv.slots.fill(["stone",50])
 inv.publish()
 f.take.pressed.emit()
 assert(rec.ready==20 and "iron" in f.notice,f.notice)
 inv.slots[0]=null
 inv.publish()
 f.take.pressed.emit()
 assert(rec.ready==0 and count("iron")==20 and f.first_iron and not f.first_ingot and g.message==f.WORKS.brick_forge.line)
 g.resume_play()
 var data=g.records.read_slot(g.save_path)
 var at=data.pieces.find_custom(func(o): return o.id=="brick_forge")
 for junk in [{"queued":-1},{"queued":"x"},{"ready":21},{"queued":15,"ready":15},{"due":-1}]:
  var bad=data.duplicate(true)
  bad.pieces[at].merge(junk,true)
  assert(not g.records.readable(bad),str(junk))
 # The field forge beside it still makes alloy, and neither takes the other's ore
 bare()
 inv.give("alloy_ore",3)
 inv.give("iron_ore",3)
 inv.give("timber",2)
 inv.give("cinderwood",1)
 var field=b.place_piece("forge",g.world.ground(p.x+3.5,p.z),0.)
 g.open_screen("forge")
 f.open(field)
 assert(f.available==1)
 f.all.pressed.emit()
 assert(count("alloy_ore")==0 and count("iron_ore")==3 and g.bag[0]==0 and count("cinderwood")==1)
 f.open(rec)
 f.all.pressed.emit()
 g.resume_play()
 g.elapsed+=61.
 f.tick(g)
 assert(field.ready==1 and rec.ready==1)
 g.building=true
 b.aim_dismantle=rec
 g.dismantle_aimed()
 assert(b.forges.size()==2 and "iron" in g.message,g.message)
 rec.ready=0
 g.open_screen("forge")
 f.open(field)
 f.take.pressed.emit()
 assert(g.bag[3]==1 and f.first_ingot)
 g.resume_play()
 bare()
 g.building=true
 b.aim_dismantle=rec
 g.dismantle_aimed()
 g.building=false
 assert(b.forges==[field] and count("brick")==24 and count("ironstone")==6 and g.bag[3]==4)
 b.clear_all()
 print("PASS Brick Forge price, placement, fitted collision, iron, refunds, clock, reload, full pack, damaged saves, and the field forge beside it")

func bench():
 var b=g.builder
 var inv=g.inventory
 bare()
 var p=site()
 g.set_player_pos(p+Vector3(0,.02,1.8))
 var rec=b.place_piece("workbench",p,0.)
 b.set_bench(rec,2)
 var up=g.bench_upgrade()
 assert(up.id=="bench_3" and up.parts=={"brick":40,"iron":12,"stormglass_pane":4} and preload("res://item_icons.gd").has("bench_3"))
 for id in up.parts: inv.give(id,up.parts[id])
 g.open_bench()
 var w=g.workbench
 w.improve()
 assert(w.action.disabled and not w.craft() and not g.upgrade_bench() and g.message=="Needs a Brick Forge within 12 m." and count("brick")==40,g.message)
 # Far off is no help
 var far=b.place_piece("brick_forge",g.world.ground(p.x+14.,p.z),0.)
 w.refresh()
 assert(w.action.disabled)
 b.remove_piece(far)
 var forge=b.place_piece("brick_forge",g.world.ground(p.x+7.,p.z),0.)
 w.refresh()
 assert(not w.action.disabled)
 await g.shot("Fired-Bench-Upgrade")
 assert(w.craft() and rec.level==3 and g.bench_level()==3 and count("brick")==0 and count("iron")==0 and count("stormglass_pane")==0)
 assert(not w.upgrade_button.visible and g.bench_upgrade().is_empty() and not g.upgrade_bench())
 g.resume_play()
 for r in g.RECIPES: assert(not g.shut(r).begins_with("Needs"),r.id)
 # It goes on working if the forge is moved, and gives everything back
 b.remove_piece(forge)
 assert(g.bench_level()==3 and g.save_game() and g.load_game())
 b=g.builder
 inv=g.inventory
 rec=b.nearest_piece(g.pos,"workbench",3.2)
 assert(rec.level==3 and b.refund_parts(rec)=={"cinderwood":45,"blackstone":30,"brick":40,"iron":12,"stormglass_pane":4})
 assert(b.remove_piece(rec)==[10,5,0,8,0,0])
 b.clear_all()
 print("PASS Fired bench: needs a Brick Forge within 12 m, price, refund and reload")
