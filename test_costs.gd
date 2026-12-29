extends RefCounted
# What things cost, and where it comes from. Nothing asks for more than three materials, and
# everything you make or build draws on the storage around you without a Settlement Core.
var g
var inv
var b

func run(game):
 g=game
 b=g.builder
 inv=g.inventory
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 inv.drops.clear()
 b.clear_all()
 g.creatures.clear_wild()
 g.set_player_pos(g.world.ground(7.,7.))
 three()
 nearby()
 # Run on its own there is no earlier save to put back
 if original: assert(g.records.write_slot(g.save_path,original) and g.load_game())

func three():
 var seen=[]
 var check=func(name,kinds):
  seen.append(name)
  assert(kinds>0 and kinds<=3,"%s takes %d materials"%[name,kinds])
 for r in g.RECIPES: check.call(r.name,inv.bill(r).size())
 for d in b.PIECES: check.call(d.name,inv.bill(d).size())
 for d in g.food.FOODS:
  if not d.need.is_empty(): check.call(d.name,d.need.size())
 for level in b.bench_model.NEXT: check.call(b.bench_model.NEXT[level].name,inv.bill(b.bench_model.NEXT[level]).size())
 for cost in g.Settlement.COSTS: check.call("Settlement Core",cost.filter(func(n): return n>0).size())
 # Leveling up asks for the same things again
 for r in g.RECIPES:
  if not inv.Gear.LEVELS.has(r.id): continue
  g.gear={r.id:true}
  assert(inv.bill(g.offer(r)).keys()==inv.bill(r).keys(),r.id)
 g.gear={}
 # What Bodd tells you to bring is what it takes
 var cook=g.rescue.cook
 var stage=cook.stage
 cook.stage=cook.ORGAN
 var said=cook.hint().get_slice("Bring ",1)
 cook.stage=stage
 var bill=inv.bill(g.RECIPES[g.RECIPES.find_custom(func(r): return r.id=="respirator")])
 bill.erase("filter_organ")
 assert(said=="%d alloy and %d mycelium fiber."%[bill.hull_alloy,bill.mycelium_fiber] and bill.size()==2,str(said))
 assert(seen.size()>150,str(seen.size()))
 print("PASS Three materials at most: every recipe, piece, meal, bench and Core upgrade, ",seen.size()," in all")

func hold(items):
 inv.slots.fill(null)
 for id in g.food.pantry: g.food.pantry[id]=0
 inv.publish()
 for x in items: inv.give(x[0],x[1])

func nearby():
 g.gear={"hushcap_pack":true}
 g.combat.held=0
 inv.slots=inv.empty(inv.capacity())
 var p=g.pos
 var bench=b.place_piece("workbench",p+Vector3.FORWARD*1.6,0.)
 var chest=b.place_piece("chest",p+Vector3.RIGHT*(inv.CLOSE-.5),0.)
 var far=b.place_piece("chest",p+Vector3.LEFT*(inv.CLOSE+.5),0.)
 var cabinet=b.place_piece("cupboard",p+Vector3.BACK*6.,0.)
 for box in [chest,far]:
  inv.insert(box.stock,"timber",30)
  inv.insert(box.stock,"stone",30)
  inv.insert(box.stock,"silk_reed",30)
 assert(b.cores.is_empty() and inv.network().is_empty() and inv.reachable()==[chest,cabinet])
 # The pack goes first, then the chest beside you. The one out of reach is left alone.
 hold([["timber",4]])
 var spear=g.RECIPES.find_custom(func(r): return r.id=="spear")
 g.open_bench()
 g.workbench.select(spear)
 assert(g.workbench.linked and not g.workbench.action.disabled and g.workbench.craft())
 assert(inv.has_item("spear") and inv.total(inv.slots,"timber")==0 and inv.total(chest.stock,"timber")==24 and inv.total(chest.stock,"stone")==22 and inv.total(chest.stock,"silk_reed")==26)
 assert(inv.total(far.stock,"timber")==30)
 g.resume_play()
 # Building pays the same way
 var wall=b.piece_def("workbench")
 assert(b.affordable(wall,inv.stock()) and inv.spend(wall.cost,wall.get("parts",{})) and inv.total(chest.stock,"timber")==14)
 # So does the stove
 inv.insert(cabinet.stock,"haunch",4)
 inv.insert(cabinet.stock,"capfruit",4)
 var roast=g.food.def("roast")
 assert(g.food.cook(roast,"heater",1) and inv.total(cabinet.stock,"capfruit")==2)
 # Eating, healing and feeding an animal still only use what you carry
 assert(not inv.pay({"haunch":1},"",0,true) and not inv.pay({"timber":1},"",0,true))
 # Walk away and it stays behind
 g.set_player_pos(p+Vector3.BACK*60.)
 assert(inv.reachable().is_empty() and inv.stock()[0]==0 and not inv.spend([1,0,0,0,0,0]))
 g.set_player_pos(p)
 # A Core that is not running takes nothing away, and one that is running reaches past the 20 m
 var core=b.place_piece("core",p+Vector3.BACK*10.,0.)
 assert(not core.active and inv.reachable()==[chest,cabinet])
 var bed=p+Vector3(0,0,14)
 for x in [["bed",Vector3.ZERO,0.],["roof",Vector3.UP*2.5,0.],["wall",Vector3.FORWARD,0.],["wall",Vector3.LEFT,PI*.5],["heater",Vector3.RIGHT*2.,0.]]: b.place_piece(x[0],bed+x[1],x[2])
 assert(inv.network().size()==3 and core.active and inv.reachable()==[chest,far,cabinet])
 var before=inv.stock()[0]
 assert(before==44 and inv.spend([40,0,0,0,0,0]) and inv.total(far.stock,"timber")==4 and inv.total(chest.stock,"timber")==0)
 print("PASS Crafting, building and cooking use storage within 20 m, pack first, with no Core, and a running Core reaches further")
