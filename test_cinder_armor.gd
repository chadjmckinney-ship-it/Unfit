extends RefCounted
# Exercise real workbench payments, protection and save migration in a diagnostic world.
const Gear=preload("res://equipment.gd")
const SCOUT=["scout_hood","scout_vest","scout_legs","scout_boots"]
const AMBER=["amber_helm","amber_plate","amber_legs","amber_boots"]

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 var ids=g.RECIPES.map(func(r): return r.id)
 var f=g.combat
 var inv=g.inventory
 g.gear={}
 # Room for it all
 g.gear.hushcap_pack=true
 f.held=0
 f.blocking=false
 f.dodging=0.
 g.bag=[0,0,0,0,0,0]
 inv.slots=inv.empty(inv.capacity())
 inv.publish()
 g.builder.clear_all()
 for id in SCOUT+AMBER+["canopy_buckler","amber_shield"]:
  assert(ids.has(id) and not g.can_craft(g.RECIPES[ids.find(id)]))
  assert(preload("res://item_icons.gd").has(id))
 for x in [["hardcap",93],["resin",116],["spore_leather",60],["hull_alloy",72],["timber",30],["cinderwood",50],["mycelium_fiber",130],["blackstone",30],["spore_powder",30]]: inv.give(x[0],x[1])
 # Each set is one shopping list. Scout also needs ordinary hide, and Amberguard none.
 for id in SCOUT: assert(not g.can_craft(g.RECIPES[ids.find(id)]))
 for id in AMBER: assert(g.can_craft(g.RECIPES[ids.find(id)]))
 for list in [SCOUT,AMBER+["amber_shield"]]:
  var kinds={}
  for id in list: kinds.merge(inv.bill(g.RECIPES[ids.find(id)]))
  assert(kinds.size()==3,str(kinds))
 inv.give("hide",70)
 var weight=inv.weight
 for id in SCOUT:
  assert(g.craft_recipe(ids.find(id)) and inv.worn(Gear.slot(id))==id)
  assert(not g.can_craft(g.RECIPES[ids.find(id)]))
 assert(f.damage_reduction()==12 and Gear.bonus(inv,"Spore resistance")==50)
 assert(inv.weight<weight and inv.total(inv.slots,"spore_leather")==28 and inv.stash("hide")==4 and inv.stash("mycelium_fiber")==40)
 var cap=g.world.wilds.cap
 cap.exposure=0.
 cap.exposure+=.4
 assert(is_equal_approx(cap.exposure,.2))
 cap.exposure-=.05
 assert(is_equal_approx(cap.exposure,.15))
 assert(g.craft_recipe(ids.find("canopy_buckler")))
 assert(f.damage_reduction()==13 and f.block_strength()==85 and f.block_cost()==4)
 var front=g.pos+g.aim*3.
 f.health=60.
 g.stamina=70.
 assert(f.take(10.,front)=="hit" and is_equal_approx(f.health,51.3))
 f.guard_age=.35
 f.blocking=true
 assert(f.take(10.,front)=="parried")
 f.guard_age=.41
 assert(f.take(10.,front)=="blocked" and is_equal_approx(f.health,49.995) and g.stamina==66.)
 assert(g.save_game() and g.load_game())
 assert(is_equal_approx(g.world.wilds.cap.exposure,.15))
 f=g.combat
 inv=g.inventory
 for id in AMBER: assert(g.craft_recipe(ids.find(id)))
 for id in SCOUT: assert(inv.total(inv.slots,id)==1)
 assert(f.damage_reduction()==14 and is_equal_approx(f.shove_scale(),.75))
 # The two armor sets and buckler used 92 of the 93 hardcaps.
 assert(inv.stash("hardcap")==1 and not g.can_craft(g.RECIPES[ids.find("amber_shield")]))
 inv.give("hardcap",23)
 assert(g.craft_recipe(ids.find("amber_shield")))
 assert(inv.stash("resin")==0 and inv.stash("hardcap")==0)
 assert(f.damage_reduction()==14 and f.block_cost()==6 and f.block_strength()==95)
 f.health=60.
 f.blocking=true
 g.stamina=60.
 f.guard_age=.35
 assert(f.take(20.,front)=="blocked" and is_equal_approx(f.health,59.14) and g.stamina==54.)
 f.guard_age=.08
 assert(f.take(20.,front,true,f.GUARD_LEAK)=="blocked" and is_equal_approx(f.health,58.28) and g.stamina==42.)
 f.blocking=false
 assert(inv.use("scout_hood") and f.damage_reduction()==13)
 assert(Gear.bonus(inv,"Spore resistance")==20 and Gear.bonus(inv,"Knockback resist")==22)
 assert(inv.assign_key(8,"amber_shield") and inv.assign_key(9,"canopy_buckler"))
 assert(g.save_game() and g.load_game())
 inv=g.inventory
 assert(g.combat.damage_reduction()==13 and inv.worn("Head")=="scout_hood")
 assert(inv.use(inv.hotbar[9]) and g.combat.damage_reduction()==13)
 assert(inv.use(inv.hotbar[8]) and g.combat.damage_reduction()==13)
 assert(Gear.protection(2000)<70 and Gear.protection(75)<75)
 for x in [["hull_alloy",28],["cinderwood",130],["mycelium_fiber",44],["resin",12],["blackstone",15]]: inv.give(x[0],x[1])
 assert(g.craft_recipe(ids.find("alloy_spear")))
 # One of them is only made once Old Mother Cap is beaten, out of her heart
 g.mother.won=true
 inv.give("heart_amber",6)
 # And two take iron
 for weapon in Gear.CLEAR_ARM:
  if g.RECIPES[ids.find(weapon)].get("bench",1)==3:
   for id in g.RECIPES[ids.find(weapon)].parts: inv.give(id,g.RECIPES[ids.find(weapon)].parts[id])
  assert(g.craft_recipe(ids.find(weapon)) and inv.worn("Off hand")=="",weapon+" "+g.message)
  assert(not inv.use("amber_shield") and g.combat.damage_reduction()==12)
  assert(inv.use("alloy_spear") and inv.use("amber_shield"))
  var original_slots=inv.slots.duplicate(true)
  for i in inv.slots.size():
   if inv.slots[i]==null: inv.slots[i]=["hide",20]
  inv.publish()
  var full=inv.slots.duplicate(true)
  assert(not inv.use(weapon) and inv.slots==full and g.has_gear("amber_shield"))
  inv.slots=original_slots
  inv.publish()
  assert(inv.use(weapon) and inv.worn("Off hand")=="" and inv.total(inv.slots,"amber_shield")==1)
  assert(inv.use("alloy_spear") and inv.use("amber_shield"))
 assert(inv.use("canopy_bow"))
 assert(inv.subtract(inv.slots,"amber_shield",1)==0)
 g.gear.amber_shield=true
 inv.publish()
 assert(g.save_game() and g.load_game())
 assert(g.inventory.worn("Off hand")=="" and g.inventory.total(g.inventory.slots,"amber_shield")==1)
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Scout and Amberguard armor, mixed sets, both shields, passive defense, parry, stow and reload")
