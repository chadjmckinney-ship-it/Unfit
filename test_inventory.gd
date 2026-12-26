extends RefCounted

# Disposable verification landing only. Restore the preceding test's save afterwards.
static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 var b=g.builder
 b.clear_all()
 var p=g.world.ground(7.,7.)
 g.set_player_pos(p)
 g.gear={}
 g.bag=[110,100,4,1,0,4]
 for id in g.food.pantry: g.food.pantry[id]=0
 g.food.pantry.capfruit=7
 var inv=g.inventory
 inv.restore(null)
 assert(inv.slots.size()==40 and inv.total(inv.slots,"timber")==110)
 assert(inv.slots[0]==["timber",50] and inv.slots[2]==["timber",10])
 var free=inv.slots.find(null)
 assert(inv.move(inv.slots,0,inv.slots,free,25))
 assert(inv.move(inv.slots,free,inv.slots,0) and inv.slots[0][1]==50)
 var shown=b.cat_indices(b.CATS.find("storage"))
 assert(shown.map(func(i): return b.PIECES[i].id)==["chest","cupboard","log_rack","stone_pile"])
 var rack=b.place_piece("log_rack",p+Vector3.LEFT*3.,0.)
 var pile=b.place_piece("stone_pile",p+Vector3.LEFT*6.,0.)
 var chest=b.place_piece("chest",p+Vector3.RIGHT*165.,0.)
 # A pre-existing large chest can still load, even though its recipe is deferred.
 var large=b.place_piece("large_chest",p+Vector3.LEFT*250.,0.)
 var food=b.place_piece("cupboard",p+Vector3.BACK*4.,0.)
 chest.title="Outpost"
 assert(not inv.transfer(food,false,0) and not inv.transfer(pile,false,0))
 assert(inv.transfer(rack,false,0) and inv.bulk(rack,false))
 assert(g.bag[0]==10 and inv.total(rack.stock,"timber")==100)
 assert(not b.remove_piece(rack) and rack.node.get_node("Contents").get_child_count()>0)
 for i in inv.slots.size():
  var s=inv.slots[i]
  if not s: continue
  match s[0]:
   "stone": assert(inv.transfer(pile,false,i))
   "capfruit": assert(inv.transfer(food,false,i,-1,6))
   "hide","silk_reed": assert(inv.transfer(chest,false,i))
 assert(pile.node.get_node("Contents").get_child_count()>0)
 assert(inv.insert(large.stock,"hide",20)==0)
 assert(inv.stock()==[10,0,0,1,0,0] and not g.food.can_cook(g.food.def("roast")))
 b.place_piece("core",p,0.)
 var link=b.place_piece("core",p+Vector3.RIGHT*90.,0.)
 assert(inv.network().is_empty())
 var bed=p+Vector3.RIGHT*2.
 b.place_piece("bed",bed,0.)
 b.place_piece("roof",bed+Vector3.UP*2.5,0.)
 b.place_piece("wall",bed+Vector3.FORWARD,0.)
 b.place_piece("wall",bed+Vector3.LEFT,PI*.5)
 b.place_piece("heater",bed+Vector3.RIGHT*2.,0.)
 b.place_piece("workbench",bed+Vector3.RIGHT*4.,0.)
 assert(inv.stock()==[110,100,4,1,0,4] and link.active)
 assert(not inv.spend([110,101,0,0,0,0]) and g.bag[0]==10)
 assert(not inv.spend([12,0,0,2,0,0]))
 assert(inv.spend(b.piece_def("chest").cost) and g.bag[0]==4)
 assert(inv.spend(b.piece_def("chest").cost) and g.bag[0]==0 and inv.total(rack.stock,"timber")==98)
 assert(not g.food.press_juice(-1) and g.food.pantry.capfruit==1 and inv.total(food.stock,"capfruit")==6)
 assert(g.food.cook(g.food.def("roast"),2))
 assert(g.food.pantry.roast==2 and g.food.pantry.capfruit==0 and inv.total(food.stock,"capfruit")==3)
 assert(g.craft_recipe(g.RECIPES.find_custom(func(r): return r.id=="field_pack")))
 assert(inv.used(chest.stock)==0 and g.bag[3]==0 and inv.slots.size()==56)
 assert(inv.unwear("field_pack") and inv.slots.size()==40 and inv.wear("field_pack"))
 assert(inv.assign_key(2,"roast") and not inv.assign_key(3,"timber"))
 g.set_player_pos(p+Vector3.LEFT*140.)
 assert(inv.network().is_empty() and not inv.spend([1,0,0,0,0,0]))
 g.set_player_pos(p)
 g.bag[0]=55*50+17
 inv.sync()
 assert(inv.weight>inv.max_kg() and inv.drops.size()==1 and inv.total(inv.drops[0].stock,"timber")==17)
 assert(not inv.unwear("field_pack") and not inv.bulk(rack,true))
 assert(not inv.pay({"capfruit":1},"stew",1) and inv.total(food.stock,"capfruit")==3)
 assert(g.save_game())
 var invalid=g.records.read_slot(g.save_path)
 invalid.inventory.slots[0]=["timber",51]
 assert(not g.records.readable(invalid))
 assert(g.load_game())
 inv=g.inventory
 b=g.builder
 assert(inv.hotbar[2]=="roast" and inv.slots.size()==56 and g.bag[0]==2750)
 assert(b.containers[2].title=="Outpost" and inv.total(b.containers[0].stock,"timber")==98)
 assert(inv.total(b.containers[1].stock,"stone")==100 and inv.total(b.containers[4].stock,"capfruit")==3)
 assert(inv.drops.size()==1 and inv.total(inv.drops[0].stock,"timber")==17)
 assert(inv.transfer(b.containers[2],false,inv.slots.find(["timber",50])))
 assert(inv.bulk(inv.drops[0],true))
 inv.tidy()
 assert(inv.drops.is_empty() and g.bag[0]==2717)
 b.remove_piece(b.cores[0])
 assert(inv.network().is_empty())
 verify_toolbar(g)
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS pack, overflow, 5 storage types, Core links, atomic building/cooking/crafting, saves")

static func verify_toolbar(g):
 assert(g.save_game())
 var old=g.records.read_slot(g.save_path)
 var keys=["spear","cutter","sling","grader","broth","","roast","coffee"]
 old.inventory.hotbar=keys
 old.food.erase("drinks")
 old.food.coffee_left=42.
 assert(g.records.write_slot(g.save_path,old) and g.load_game())
 var inv=g.inventory
 var f=g.food
 assert(inv.hotbar==keys+["",""] and f.drinks.coffee==42.)
 assert(inv.assign_key(9,"coffee") and inv.assign_key(8,"juice") and inv.hotbar[7]=="")
 assert(inv.key_label(9)=="0" and inv.key_label(8)=="9")
 g.bag.fill(0)
 f.active=[]
 f.seen={}
 f.drinks={}
 for id in f.pantry: f.pantry[id]=0
 for plant in f.plants:
  if plant.type==5 and not plant.taken: f.gather(plant,0)
 f.pantry.merge({"capfruit":6,"coffee":3,"roast":1,"stew":1,"broth":1},true)
 inv.sync()
 var cupboard=g.builder.containers[4]
 var fruit=inv.slots.find(["capfruit",6])
 assert(f.press_juice(fruit) and f.pantry.capfruit==4 and f.pantry.juice==1)
 assert(inv.transfer(cupboard,false,inv.slots.find(["juice",1])))
 assert(not inv.use("juice") and inv.transfer(cupboard,true,cupboard.stock.find(["juice",1])))
 for id in ["roast","stew","broth"]: assert(inv.use(id))
 var held=g.combat.held
 assert(inv.use(inv.hotbar[8]) and inv.hotbar[8]=="juice")
 assert(f.active.size()==3 and f.drinks.juice==120. and g.combat.held==held)
 f.tick(30.)
 assert(inv.transfer(cupboard,false,inv.slots.find(["coffee",3]),-1,1))
 inv.leave("coffee",1)
 f.pantry.coffee-=1
 inv.sync()
 assert(inv.use(inv.hotbar[9]) and not f.seen.has("last_coffee"))
 assert(inv.transfer(cupboard,true,cupboard.stock.find(["coffee",1])))
 assert(inv.use("coffee") and not f.seen.has("last_coffee"))
 assert(inv.bulk(inv.drops[0],true))
 assert(inv.use("coffee") and g.message==f.LAST_COFFEE)
 assert(f.drinks.juice==90. and f.drinks.coffee==120. and is_equal_approx(f.recovery(),2.65))
 assert(g.load_game())
 f=g.food
 assert(f.seen.has("last_coffee") and f.first_line("coffee")=="" and f.drinks.size()==2)
 f.tick(91.)
 assert(not f.drinks.has("juice") and f.drinks.coffee==29.)
 assert(f.press_juice(-1) and g.inventory.use(g.inventory.hotbar[8]))
 print("PASS 8 to 10 shortcuts, pressing juice, drink timers, stash checks, last coffee and reload")
