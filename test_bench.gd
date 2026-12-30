extends RefCounted
# The workbench's levels: what each makes, what it takes to upgrade, what comes back, and Capwood weapons made beside the older ones.
const Model=preload("res://bench_model.gd")
var g
var b
var ids

func pack(rows):
 g.inventory.slots.fill(null)
 g.inventory.publish()
 for x in rows: g.inventory.give(x[0],x[1])
func has(id): return g.inventory.total(g.inventory.slots,id)
func reload():
 b.deserialize(JSON.parse_string(JSON.stringify(b.serialize())))
 return b.pieces[-1]

func run(game):
 g=game
 b=g.builder
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 ids=g.RECIPES.map(func(r): return r.id)
 g.inventory.drops.clear()
 b.clear_all()
 g.creatures.clear_wild()
 g.set_player_pos(g.world.ground(7.,7.))
 g.gear={"hushcap_pack":true}
 g.combat.held=0
 g.inventory.slots=g.inventory.empty(g.inventory.capacity())
 levels()
 await solid()
 upgrades()
 await sling()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())

func levels():
 var d=b.piece_def("workbench")
 assert(d.cost==[10,5,0,0,0,0])
 var rec=b.place_piece("workbench",g.pos+Vector3.FORWARD*1.6,0.)
 assert(rec.level==1 and g.bench_level()==1)
 # Bodd's rescue never waits for a better bench
 for id in ["cutter_mk2","scanner_mk2","grader","spear","sling","hide_vest","hide_cloak","shell_guard","field_pack","wooden_arrow","respirator"]:
  assert(g.shut(g.RECIPES[ids.find(id)])=="",id)
 var higher=g.RECIPES.filter(func(r): return r.get("bench",1)==2)
 var iron=g.RECIPES.filter(func(r): return r.get("bench",1)==3)
 assert(iron.map(func(r): return r.id)==["iron_spear","iron_cleaver","iron_maul","bolt_thrower","iron_bolt","dune_hood","dune_vest","dune_legs","dune_boots","tile_helm","tile_plate","tile_legs","tile_boots","mirror_shield"])
 assert(higher.size()==18,str(higher.size()))
 pack([["cinderwood",50],["blackstone",50],["resin",60],["glowcap",5],["hull_alloy",40],["hide",40],["mycelium_fiber",30],["hardcap",30],["spore_leather",30]])
 for r in higher:
  assert(g.shut(r)=="Needs a Capwood bench" and not g.can_craft(r) and not g.craft_recipe(ids.find(r.id)),r.id)
 assert(not g.craft_recipe(ids.find("canopy_bow")) and g.message=="Needs a Capwood bench.",g.message)
 # The screen shows what it would take, and does it
 g.open_bench()
 var w=g.workbench
 assert(w.upgrade_button.visible and w.shown()==g.RECIPES[w.selected])
 w.improve()
 assert(w.shown().id=="bench_2" and not w.action.disabled and preload("res://item_icons.gd").has("bench_2"))
 w.select(0)
 assert(not w.improving)
 w.improve()
 g.inventory.subtract(g.inventory.slots,"blackstone",25)
 g.inventory.publish()
 w.refresh()
 assert(w.action.disabled and not w.craft() and not g.upgrade_bench() and rec.level==1 and has("cinderwood")==50)
 g.inventory.give("blackstone",25)
 w.refresh()
 assert(w.craft() and rec.level==2 and not w.improving and w.upgrade_button.visible)
 assert(has("cinderwood")==5 and has("blackstone")==20 and has("resin")==60 and has("glowcap")==5 and has("hull_alloy")==32)
 assert(g.bench_upgrade().id=="bench_3" and not g.upgrade_bench() and rec.level==2)
 for r in higher: assert(not g.shut(r).begins_with("Needs"),r.id)
 for r in iron: assert(g.shut(r)=="Needs a Fired bench",r.id)
 g.resume_play()
 # Two reloads keep it, and taking it down gives back everything that went in
 for i in 2: rec=reload()
 assert(rec.level==2 and g.bench_level()==2)
 assert(b.refund_parts(rec)=={"cinderwood":45,"blackstone":30} and b.remove_piece(rec)==[10,5,0,8,0,0])
 # Each has a level of its own
 rec=b.place_piece("workbench",g.pos+Vector3.FORWARD*1.6,0.)
 assert(rec.level==1 and b.refund_parts(rec)=={} and b.remove_piece(rec)==[10,5,0,0,0,0])
 # One from before there were levels can still make Capwood gear, and gives back only what it cost
 var at=g.pos+Vector3.FORWARD*1.6
 b.deserialize([{"id":"workbench","p":[at.x,at.y,at.z],"r":0.}])
 for i in 2:
  rec=reload()
  assert(rec.level==2 and g.bench_level()==2 and b.refund_parts(rec)=={})
 assert(b.remove_piece(rec)==[2,1,0,0,0,0])
 print("PASS Workbench levels: shut recipes, upgrade, refund, two reloads and benches from older saves")

func solid():
 for level in [1,2,3]:
  var rec=b.place_piece("workbench",g.pos+Vector3.FORWARD*1.6,0.)
  b.set_bench(rec,level)
  assert(rec.body.get_child_count()==1 and rec.body.get_child(0).shape==b.bench_model.solid(level) and rec.node.find_children("Bench","MeshInstance3D",false,false).size()==1)
  for i in 3: await g.get_tree().physics_frame
  var space=g.get_world_3d().direct_space_state
  var to=func(v): return rec.node.to_global(v)
  var down=space.intersect_ray(PhysicsRayQueryParameters3D.create(to.call(Vector3(.12,1.3,.30)),to.call(Vector3(.12,.4,.30)),2))
  assert(down and down.collider==rec.body and absf(down.position.y-to.call(Vector3.ZERO).y-.92)<.03)
  # You can see through under the top, and so can everything else
  assert(space.intersect_ray(PhysicsRayQueryParameters3D.create(to.call(Vector3(0,.63,1.2)),to.call(Vector3(0,.63,-1.2)),2)).is_empty())
  b.remove_piece(rec)
 print("PASS Workbench models are solid where you see them, before and after an upgrade")

func upgrades():
 var rec=b.place_piece("workbench",g.pos+Vector3.FORWARD*1.6,0.)
 b.set_bench(rec,2)
 var f=g.combat
 var inv=g.inventory
 var spear=ids.find("alloy_spear")
 var sling_at=ids.find("capwood_sling")
 inv.hotbar=inv.DEFAULT_BAR.duplicate()
 pack([["hull_alloy",16],["cinderwood",45],["mycelium_fiber",12],["resin",8],["spore_leather",4]])
 # Capwood weapons are made fresh. The Basin ones stay yours, and so does their key
 inv.give("spear",1)
 assert(inv.use("spear") and f.held==1)
 assert(g.craft_recipe(spear) and f.held==f.ALLOY_SPEAR and has("spear")==1 and inv.hotbar[1]=="spear" and has("hull_alloy")==0)
 assert(g.craft_recipe(sling_at),g.message)
 assert(f.held==f.CAPWOOD_SLING and has("alloy_spear")==1 and inv.level("capwood_sling")==1)
 for id in ["cinderwood","resin","spore_leather","mycelium_fiber"]: assert(has(id)==0,id)
 assert(not g.craft_recipe(sling_at) and g.message.contains("level 2"),g.message)
 b.remove_piece(rec)
 assert(g.save_game() and g.load_game())
 b=g.builder
 assert(g.combat.held==g.combat.CAPWOOD_SLING and g.inventory.worn("Ammo")=="stone" and g.inventory.has_item("spear"))
 print("PASS Capwood weapons are made fresh, leave the old ones alone and reload")

func sling():
 var f=g.combat
 g.mode="play"
 g.creatures.clear_wild()
 g.set_player_pos(g.world.ground(0.,0.))
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 # Aimed like the first one, with the crosshair midway between the prongs
 for i in 90: f.pose(1./60.)
 var seen=f.arms.FORK.map(func(t): return g.cam.global_transform.affine_inverse()*(f.models[f.CAPWOOD_SLING].global_transform*t))
 var t=seen.map(func(q): return Vector2(q.x,q.y)/-q.z)
 assert(absf(t[0].x+t[1].x)<.012 and absf(t[0].y-t[1].y)<.012 and t[0].x<-.06 and t[1].x>.06,str(t))
 var c=g.creatures.spawn("grimmaw",g.pos+Vector3.FORWARD*6.)
 for i in 3: await g.get_tree().physics_frame
 c.hp=200.
 var mid=c.position+Vector3.UP*g.creatures.MIDDLE[c.kind][1]
 g.pitch=(mid-g.cam.global_position+g.position).normalized().y
 g.update_camera()
 pack([["stone",2]])
 f.cooldown=0.
 assert(f.attack() and not f.attack() and g.bag[1]==1 and is_equal_approx(f.cooldown,.9))
 for i in 30: f.fly(1./60.)
 assert(f.shots.is_empty() and c.hp==186.,str(c.hp))
 g.creatures.clear_wild()
 print("PASS Capwood Sling: aim, one stone a shot, 14 damage")
