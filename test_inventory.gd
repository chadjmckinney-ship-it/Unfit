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
 assert(shown.map(func(i): return b.PIECES[i].id)==["chest","large_chest","cupboard","log_rack","stone_pile","outpost_cabinet","outpost_rack","outpost_bin"])
 var rack=b.place_piece("log_rack",p+Vector3.LEFT*3.,0.)
 var pile=b.place_piece("stone_pile",p+Vector3.LEFT*6.,0.)
 var chest=b.place_piece("chest",p+Vector3.RIGHT*165.,0.)
 var large=b.place_piece("large_chest",p+Vector3.LEFT*250.,0.)
 var food=b.place_piece("cupboard",p+Vector3.BACK*4.,0.)
 chest.title="Outpost"
 assert(not inv.transfer(food,false,0) and not inv.transfer(pile,false,0))
 for box in [chest,large]:
  for item in ["timber","stone"]:
   var source=inv.slots.find([item,50])
   assert(not inv.transfer(box,false,source) and not inv.transfer(box,false,source,0))
   box.stock[0]=[item,1]
   assert(not inv.bulk(box,false) and box.stock[0]==[item,1])
   assert(inv.transfer(box,true,0) and inv.total(box.stock,item)==0)
   assert(inv.subtract(inv.slots,item,1)==0)
   inv.publish()
 assert(inv.transfer(rack,false,0) and inv.bulk(rack,false))
 assert(inv.transfer(rack,true,2))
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
 assert(inv.transfer(b.containers[0],false,inv.slots.find(["timber",50])))
 assert(inv.bulk(inv.drops[0],true))
 inv.tidy()
 assert(inv.drops.is_empty() and g.bag[0]==2717)
 verify_outpost(g)
 b=g.builder
 inv=g.inventory
 b.remove_piece(b.cores[0])
 assert(inv.network().is_empty())
 verify_toolbar(g)
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS pack, overflow, 8 storage types, Core links, atomic building/cooking/crafting, saves")

static func verify_outpost(g):
 var b=g.builder
 var inv=g.inventory
 var p=g.pos+Vector3.BACK*9.
 var large=b.place_piece("large_chest",p,0.)
 var pantry=b.place_piece("outpost_cabinet",p+Vector3.RIGHT*3.,0.)
 var rack=b.place_piece("outpost_rack",p+Vector3.RIGHT*6.,0.)
 var bin=b.place_piece("outpost_bin",p+Vector3.RIGHT*9.,0.)
 for pair in [["chest","large_chest"],["cupboard","outpost_cabinet"],["log_rack","outpost_rack"],["stone_pile","outpost_bin"]]:
  assert(inv.STORAGE[pair[1]]*2==inv.STORAGE[pair[0]]*3)
 assert(large.stock.size()==24 and pantry.stock.size()==36)
 # The overflow test filled every pack slot. Leave room for the transfer.
 g.bag[0]=50
 g.bag[3]=2
 inv.sync()
 var alloy=inv.slots.find(["hull_alloy",2])
 assert(alloy>=0 and inv.transfer(large,false,alloy,23))
 assert(not inv.transfer(pantry,false,inv.slots.find(["timber",50])))
 assert(inv.accepts(pantry.id,"juice") and inv.accepts(pantry.id,"capfruit"))
 assert(not inv.valid_slots([["hull_alloy",1]],1,pantry.id))
 pantry.stock[35]=["juice",3]
 pantry.title="Drinks"
 for box in [rack,bin]:
  var material=inv.BULK[box.id]
  var other="stone" if material=="timber" else "timber"
  assert(not inv.accepts(box.id,other) and not inv.valid_slots([[other,1]],1,box.id))
  assert(inv.bulk_capacity(box.id)==1800 and inv.insert(box.stock,material,1801)==1)
  inv.refresh_model(box)
  assert(box.shown_count==30 and not b.remove_piece(box))
 assert(inv.ingredient("juice")>=3 and inv.stock()[1]==1900)
 assert(g.save_game())
 var old=g.records.read_slot(g.save_path)
 for piece in old.pieces:
  if piece.id=="stone_pile": piece.stock.resize(2)
  if piece.id=="outpost_cabinet":
   piece.stock.resize(40)
   piece.stock[39]=["capfruit",4]
  if piece.id=="outpost_bin":
   piece.stock.resize(48)
   for i in range(36,48): piece.stock[i]=["stone",50]
  if piece.id=="outpost_rack":
   piece.stock.resize(48)
   for i in 48: piece.stock[i]=["timber",37]
  if piece.id=="large_chest":
   piece.stock.resize(32)
   if piece.stock[0]:
    for i in 32: piece.stock[i]=["hide",20]
   else:
    piece.stock[31]=piece.stock[23]
    piece.stock[23]=null
 assert(g.records.write_slot(g.save_path,old) and g.load_game())
 b=g.builder
 inv=g.inventory
 assert(b.containers[0].stock.size()==24 and inv.total(b.containers[0].stock,"timber")==148)
 assert(b.containers[1].stock.size()==24 and inv.total(b.containers[1].stock,"stone")==100)
 assert(b.containers[-4].stock.size()==24 and inv.total(b.containers[-4].stock,"hull_alloy")==2)
 assert(b.containers[-3].title=="Drinks" and b.containers[-3].stock[35]==["juice",3])
 assert(b.containers[-3].stock.size()==36 and inv.total(b.containers[-3].stock,"capfruit")==4)
 assert(b.containers[-2].stock.size()==36 and inv.total(b.containers[-2].stock,"timber")==1776)
 assert(b.containers[-2].shown_count==30 and b.containers[-1].shown_count==30)
 assert(inv.over_capacity(b.containers[-1]) and inv.total(b.containers[-1].stock,"stone")==2400)
 g.bag[1]=1
 inv.sync()
 assert(not inv.transfer(b.containers[-1],false,inv.slots.find(["stone",1])))
 # Crafting spends 1 carried, 100 Frontier and 680 from the overfull bin.
 assert(inv.spend([0,781,0,0,0,0]) and inv.total(b.containers[-1].stock,"stone")==1720)
 assert(b.containers[-1].stock.size()==36)
 assert(b.containers[-1].shown_count==29)
 # All items remain reachable. The chest shrinks as soon as 24 stacks fit.
 var legacy=b.containers[3]
 assert(inv.over_capacity(legacy) and inv.total(legacy.stock,"hide")==640)
 g.bag[2]=1
 inv.sync()
 assert(not inv.transfer(legacy,false,inv.slots.find(["silk_reed",1])))
 g.bag.fill(0)
 inv.sync()
 for i in 8: assert(inv.transfer(legacy,true,i))
 assert(legacy.stock.size()==24 and inv.total(legacy.stock,"hide")==480)
 assert(inv.bulk(legacy,true) and inv.total(inv.slots,"hide")==640)
 assert(inv.transfer(legacy,false,inv.slots.find(["hide",20]),23))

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
