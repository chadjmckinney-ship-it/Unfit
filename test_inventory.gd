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
 g.bag=[110,100,16,4,0,16]
 for id in g.food.pantry: g.food.pantry[id]=0
 g.food.pantry.capfruit=7
 var inv=g.inventory
 inv.restore(null)
 assert(inv.slots.size()==24 and inv.total(inv.slots,"timber")==110)
 assert(inv.slots[0]==["timber",50] and inv.slots[2]==["timber",10])
 var free=inv.slots.find(null)
 assert(inv.move(inv.slots,0,inv.slots,free,25))
 assert(inv.move(inv.slots,free,inv.slots,0) and inv.slots[0][1]==50)
 var shown=b.cat_indices(b.CATS.find("storage"))
 assert(shown.map(func(i): return b.PIECES[i].id)==["chest","large_chest","cupboard","log_rack","stone_pile","outpost_cabinet","outpost_rack","outpost_bin","fired_stack"])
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
 # No Core yet, so only what stands within 20 m counts. The two chests are too far away.
 assert(inv.reachable().size()==3 and inv.stock()==[110,100,0,4,0,0] and g.food.can_cook(g.food.def("roast"),"heater"))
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
 assert(inv.stock()==[110,100,16,4,0,16] and link.active)
 assert(not inv.spend([110,101,0,0,0,0]) and g.bag[0]==10)
 assert(not inv.spend([12,0,0,5,0,0]))
 assert(inv.spend(b.piece_def("chest").cost) and g.bag[0]==4)
 assert(inv.spend(b.piece_def("chest").cost) and g.bag[0]==0 and inv.total(rack.stock,"timber")==98)
 assert(not g.food.press_juice(-1) and g.food.pantry.capfruit==1 and inv.total(food.stock,"capfruit")==6)
 assert(g.food.cook(g.food.def("roast"),"heater",2))
 assert(g.food.pantry.roast==2 and g.food.pantry.capfruit==0 and inv.total(food.stock,"capfruit")==3)
 assert(g.craft_recipe(g.RECIPES.find_custom(func(r): return r.id=="field_pack")))
 assert(inv.used(chest.stock)==0 and g.bag[3]==0 and inv.slots.size()==40)
 assert(inv.unwear("field_pack") and inv.slots.size()==24 and inv.wear("field_pack"))
 assert(inv.assign_key(2,"roast") and not inv.assign_key(3,"timber"))
 g.set_player_pos(p+Vector3.LEFT*140.)
 assert(inv.network().is_empty() and not inv.spend([1,0,0,0,0,0]))
 g.set_player_pos(p)
 g.bag[0]=39*50+17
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
 assert(inv.hotbar[2]=="roast" and inv.slots.size()==40 and g.bag[0]==1950)
 assert(b.containers[2].title=="Outpost" and inv.total(b.containers[0].stock,"timber")==98)
 assert(inv.total(b.containers[1].stock,"stone")==100 and inv.total(b.containers[4].stock,"capfruit")==3)
 assert(inv.drops.size()==1 and inv.total(inv.drops[0].stock,"timber")==17)
 assert(inv.transfer(b.containers[0],false,inv.slots.find(["timber",50])))
 assert(inv.bulk(inv.drops[0],true))
 inv.tidy()
 assert(inv.drops.is_empty() and g.bag[0]==1917)
 verify_outpost(g)
 b=g.builder
 inv=g.inventory
 b.remove_piece(b.cores[0])
 assert(inv.network().is_empty())
 verify_toolbar(g)
 verify_equipment(g)
 verify_older_packs(g)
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

# Isolated from the caller's save. This also exercises a pre-slot save with
# every weapon flagged as equipped and no spare pack space.
static func verify_equipment(g):
 var inv=g.inventory
 var fight=g.combat
 g.gear={"spear":true,"sling":true,"grader":true,"shell_guard":true}
 fight.held=1
 inv.slots=inv.empty(24)
 for i in 24: inv.slots[i]=["hide",20]
 inv.publish()
 assert(g.save_game() and g.load_game())
 inv=g.inventory
 fight=g.combat
 assert(inv.worn("Main hand")=="spear" and fight.guard_active())
 assert(not g.has_gear("sling") and not g.has_gear("grader"))
 var bag=inv.drops.filter(func(d): return inv.total(d.stock,"sling")==1)[0]
 assert(inv.total(bag.stock,"grader")==1 and inv.total(inv.slots,"hide")==480)
 assert(not inv.unwear("spear") and g.has_gear("spear"))
 assert(inv.transfer(bag,false,0) and inv.transfer(bag,true,bag.stock.find(["sling",1])))
 assert(inv.used(inv.slots)==24)
 var weight=inv.weight
 var rows=inv.Gear.compare(inv,"spear","sling")
 assert(rows.has(["Damage",15,10]) and rows.has(["Stamina cost",6,0]))
 assert(inv.use("sling",0) and inv.slots[0]==["spear",1])
 assert(is_equal_approx(weight,inv.weight) and inv.worn("Ammo")=="stone")
 assert(not fight.guard_active() and fight.block_cost()==10 and inv.worn("Off hand")=="shell_guard")
 assert(not inv.use("cutter") and inv.worn("Main hand")=="sling")
 assert(g.save_game() and g.load_game())
 inv=g.inventory
 assert(inv.worn("Main hand")=="sling" and inv.slots[0]==["spear",1])
 assert(inv.use("spear") and g.combat.guard_active() and g.combat.block_cost()==5)
 assert(inv.worn("Ammo")=="" and inv.slots[0]==["sling",1])
 assert(not inv.exchange("Body","sling",0) and inv.slots[0]==["sling",1])
 inv.slots[2]=["hide_vest",1]
 inv.publish()
 assert(inv.wear("hide_vest",2) and inv.worn("Body")=="hide_vest")
 assert(inv.unwear("hide_vest",2) and inv.slots[2]==["hide_vest",1])
 assert(inv.worn("Body")=="" and g.combat.damage_reduction()==0)
 assert(inv.transfer(inv.drops[-1],false,2))
 assert(inv.use("cutter") and inv.total(inv.slots,"spear")==1)
 assert(inv.worn("Main hand")=="cutter" and not inv.unwear("cutter"))
 print("PASS equipment comparisons, full pack exchanges, legacy gear, guard, ammo and reload")

# Packs held 40 and 56 before 2026-12-27. Nothing carried in one may go missing.
static func verify_older_packs(g):
 var keep=g.records.read_slot(g.save_path)
 var load=func(gear,list):
  var d=keep.duplicate(true)
  d.gear=gear
  d.combat.held=0
  d.inventory.slots=list
  d.inventory.drops=[]
  for n in 6: d.bag[n]=g.inventory.total(list,g.inventory.MATERIALS[n])
  for id in d.food.pantry: d.food.pantry[id]=g.inventory.total(list,id)
  assert(g.records.write_slot(g.save_path,d) and g.load_game())
 var inv=g.inventory
 # Spread out, with something in the very last slot: it all closes up, and nothing is set down
 var loose=inv.empty(40)
 for i in 20: loose[i*2+1]=["resin",30] if i%2 else ["hide",20]
 loose[39]=["sling",1]
 load.call({},loose)
 inv=g.inventory
 assert(inv.slots.size()==24 and inv.used(inv.slots)==20 and inv.drops.is_empty() and inv.has_item("sling"))
 assert(inv.total(inv.slots,"resin")==270 and inv.total(inv.slots,"hide")==200 and g.bag[5]==200 and not g.message.contains("holds less"))
 # Stuffed: what cannot fit is in one cargo bag within reach, and the suit says so
 for pack in [[{},40,24],[{"field_pack":true},56,40]]:
  var full=inv.empty(pack[1])
  for i in pack[1]: full[i]=["hide",20] if i%2 else ["resin",30]
  load.call(pack[0],full)
  inv=g.inventory
  assert(inv.slots.size()==pack[2] and inv.used(inv.slots)==pack[2] and inv.drops.size()==1 and g.message.contains("holds less"))
  assert(inv.drops[0].pos.distance_to(g.pos)<2. and inv.used(inv.drops[0].stock)==16)
  for x in [["hide",20],["resin",30]]: assert(inv.total(inv.slots,x[0])+inv.total(inv.drops[0].stock,x[0])==x[1]*pack[1]/2)
  # Saved again at the new size, and the bag is still there next time
  assert(g.save_game() and g.records.read_slot(g.save_path).inventory.slots.size()==pack[2] and g.load_game())
  inv=g.inventory
  assert(inv.used(inv.slots)==pack[2] and inv.drops.size()==1 and inv.used(inv.drops[0].stock)==16 and not g.message.contains("holds less"))
 # Any other size is a damaged save
 for n in [23,25,39,41,56]:
  var d=keep.duplicate(true)
  d.gear={}
  d.inventory.slots=inv.empty(n)
  assert(not g.records.readable(d),str(n))
 assert(g.records.write_slot(g.save_path,keep) and g.load_game())

static func verify_toolbar(g):
 assert(g.save_game())
 var old=g.records.read_slot(g.save_path)
 var keys=["spear","cutter","sling","grader","broth","","roast","coffee"]
 old.inventory.hotbar=keys.duplicate()
 old.inventory.hotbar[5]="reed_heart"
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
 for id in ["roast","stew"]: assert(inv.use(id))
 # Out in the world a third food replaces the one nearest its end, and no menu opens
 f.active[0].left=5.
 assert(inv.use("broth") and g.pack.pending_food.is_empty())
 assert(g.mode=="play" and f.active[0].id=="broth" and f.active[1].id=="stew" and f.pantry.broth==0)
 var held=g.combat.held
 assert(inv.use(inv.hotbar[8]) and inv.hotbar[8]=="juice")
 assert(f.active.size()==2 and f.drinks=={"juice":600.} and g.combat.held==held)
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
 assert(f.drinks=={"coffee":600.} and is_equal_approx(f.recovery(),2.4))
 assert(g.load_game())
 f=g.food
 assert(f.seen.has("last_coffee") and f.first_line("coffee")=="" and f.drinks.size()==1)
 f.tick(571.)
 assert(not f.drinks.has("juice") and f.drinks.coffee==29.)
 assert(f.press_juice(-1) and g.inventory.use(g.inventory.hotbar[8]))
 assert(f.drinks=={"juice":600.} and f.active.size()==2)
 verify_food_slots(g)
 print("PASS 8 to 10 shortcuts, pressing juice, drink timers, stash checks, last coffee and reload")

static func verify_food_slots(g):
 var f=g.food
 var inv=g.inventory
 f.deserialize({"active":[{"id":"mash","left":9},{"id":"roast","left":31},{"id":"stew","left":29}],
  "drinks":{"coffee":17,"juice":90}},g.last_day_num)
 assert(f.active.size()==2 and f.serving(0).id=="roast" and f.serving(1).id=="stew")
 assert(f.drinks=={"coffee":17.})
 f.tick(31.)
 assert(f.active.is_empty() and f.drinks.is_empty())
 f.deserialize({"active":[{"id":"reed_heart","left":4},{"id":"emberroot","left":5}]},g.last_day_num)
 assert(f.max_stamina()==85. and is_equal_approx(f.cold_resist(),.15))
 f.tick(5.)
 f.pantry.merge({"roast":1,"seared":1,"ribs":2,"capfruit":3,"reed_heart":1,"emberroot":1,"haunch":1},true)
 inv.restore(null)
 g.open_screen("pack")
 for id in ["reed_heart","emberroot","haunch"]:
  var slot=inv.slots.find([id,1])
  assert(slot>=0 and not inv.assign_key(5,id) and not inv.use(id) and f.eat(id)=="none")
  assert("Eat" not in g.pack.actions(["pack",slot]))
 g.pack.close()
 assert(f.pantry.reed_heart==1 and f.pantry.emberroot==1 and f.active.is_empty())
 assert(not f.cook(f.def("juice"),"outpost_range") and not f.cook(f.def("ember_tea"),"outpost_hearth"))
 assert(f.cook(f.def("ember_tea"),"outpost_range") and f.pantry.emberroot==0 and f.pantry.capfruit==2)
 assert(inv.use("seared") and inv.use("ribs") and g.combat.max_health()==125.)
 assert(f.serving(0).left==900. and f.serving(1).left==1200.)
 f.tick(14.)
 assert(inv.use("ribs") and f.serving(1).left==1200. and f.serving(0).left==886.)
 assert(inv.use("ember_tea") and is_equal_approx(f.cold_resist(),.35))
 assert(f.max_stamina()==95. and f.serving(2).left==600.)
 g.open_screen("pack")
 var source=inv.slots.find(["capfruit",2])
 assert(not inv.use("capfruit",source) and f.pantry.capfruit==2)
 g.pack.resolve_food(1)
 assert(g.mode=="pack" and f.pantry.capfruit==1 and inv.slots[source]==["capfruit",1])
 assert(f.serving(1).left==300. and f.serving(0).id=="seared" and f.serving(2).id=="ember_tea")
 assert(not inv.use("roast"))
 g.pack.resolve_food(0)
 assert(f.max_stamina()==145. and g.combat.max_health()==70.)
 g.pack.close()
 f.tick(300.)
 assert(f.active.size()==1 and f.serving(0).id=="roast" and f.serving(2).left==300.)
 f.tick(300.)
 assert(f.drinks.is_empty() and f.max_stamina()==110.)
 f.tick(300.)
 assert(f.active.is_empty() and f.max_stamina()==f.BASE_STAMINA)
 print("PASS two health foods, two stamina foods, mixed pair, swap, refresh, tea, legacy timers and expiry")
