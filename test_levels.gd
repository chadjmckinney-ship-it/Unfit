extends RefCounted
# Three levels for every weapon, shield and piece of armor: what each costs, what it does, that it is kept, and that armor never runs away.
var g
var inv
var Gear
var ids

func has(id): return inv.total(inv.slots,id)
func index(id): return ids.find(id)
func recipe(id): return g.RECIPES[index(id)]
func fill(r):
 for i in r.cost.size():
  if r.cost[i]>0: inv.give(inv.MATERIALS[i],r.cost[i])
 for id in r.get("parts",{}): inv.give(id,r.parts[id])
func empty():
 inv.slots.fill(null)
 inv.publish()

func run(game):
 g=game
 inv=g.inventory
 Gear=inv.Gear
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 assert(g.save_game())
 var original=g.records.read_slot(g.save_path)
 ids=g.RECIPES.map(func(r): return r.id)
 numbers()
 inv.drops.clear()
 g.builder.clear_all()
 g.creatures.clear_wild()
 g.set_player_pos(g.world.ground(7.,7.))
 g.gear={"hushcap_pack":true}
 g.combat.held=0
 inv.levels={}
 inv.slots=inv.empty(inv.capacity())
 g.mother.won=true
 var rec=g.builder.place_piece("workbench",g.pos+Vector3.FORWARD*1.6,0.)
 g.builder.set_bench(rec,3)
 every()
 screen()
 bow()
 kept(rec)
 old_saves()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())

func numbers():
 for id in Gear.LEVELS:
  assert(recipe(id).id==id)
  for key in Gear.LEVELS[id]:
   var v=Gear.LEVELS[id][key]
   var way=-1 if key in Gear.LOWER else 1
   assert(v.size()==3 and v[0]==Gear.STATS[id][key] and (v[1]-v[0])*way>0 and (v[2]-v[1])*way>0,id+" "+key)
 # A new area starts between the old second and third, and its second beats the old third
 for pair in [["spear","alloy_spear","Damage"],["sling","capwood_sling","Damage"],["hide_vest","scout_vest","Armor"],["hide_vest","amber_plate","Armor"],
  ["alloy_spear","iron_spear","Damage"],["cinder_hatchet","iron_cleaver","Damage"],["breaker_maul","iron_maul","Damage"],
  ["scout_vest","dune_vest","Armor"],["amber_plate","tile_plate","Armor"]]:
  var a=Gear.LEVELS[pair[0]][pair[2]]
  var b=Gear.LEVELS[pair[1]][pair[2]]
  assert(b[0]>a[1] and b[0]<a[2] and b[1]>a[2],str(pair))
 # No amount of armor gets anywhere near stopping everything
 var last=0
 for p in 3000:
  var now=Gear.protection(p)
  assert(now>=last and now<70)
  last=now
 var sums=func(set_,level):
  var n=0
  for id in set_: n+=Gear.stat(id,"Armor",level,0)
  return n
 var scout=["scout_hood","scout_vest","scout_legs","scout_boots"]
 var amber=["amber_helm","amber_plate","amber_legs","amber_boots","amber_shield"]
 assert([1,2,3].map(func(n): return Gear.protection(sums.call(scout,n)))==[12,17,22],str([1,2,3].map(func(n): return Gear.protection(sums.call(scout,n)))))
 assert([1,2,3].map(func(n): return Gear.protection(sums.call(amber,n)))==[14,21,28],str([1,2,3].map(func(n): return Gear.protection(sums.call(amber,n)))))
 var dune=["dune_hood","dune_vest","dune_legs","dune_boots"]
 var tile=["tile_helm","tile_plate","tile_legs","tile_boots","mirror_shield"]
 assert([1,2,3].map(func(n): return Gear.protection(sums.call(dune,n)))==[19,26,32],str([1,2,3].map(func(n): return Gear.protection(sums.call(dune,n)))))
 assert([1,2,3].map(func(n): return Gear.protection(sums.call(tile,n)))==[24,31,38],str([1,2,3].map(func(n): return Gear.protection(sums.call(tile,n)))))
 for id in Gear.LEVELS:
  assert(Gear.stat(id,"Block strength",3,0)<98)
 # Carried on at this pace, the tenth biome's best set still lets four hits in ten through
 assert(Gear.protection(28+8*10)<60)
 # Tools, packs and arrows have no levels
 for id in ["cutter_mk2","scanner_mk2","grader","field_pack","hushcap_pack","wooden_arrow","arrow","iron_bolt","respirator"]: assert(not Gear.LEVELS.has(id))
 print("PASS Level numbers: every step helps, areas overlap as planned, armor stops short of 70%")

# Make each one, take it to the top, and pay exactly what the rule says
func every():
 for id in Gear.LEVELS:
  var r=recipe(id)
  g.gear={"hushcap_pack":true}
  g.combat.held=0
  empty()
  assert(g.offer(r)==r)
  fill(r)
  assert(g.craft_recipe(index(id)) and inv.level(id)==1,id+" "+g.message)
  for level in [2,3]:
   var up=g.offer(r)
   assert(up.to==level)
   for i in 6: assert(up.cost[i]==(r.cost[i] if level==3 else ceili(r.cost[i]/2.)))
   for part in r.get("parts",{}): assert(up.parts[part]==(r.parts[part] if level==3 else ceili(r.parts[part]/2.)))
   # One thing short of enough does nothing
   fill(up)
   var short="hide" if up.cost[5]>0 else ("timber" if up.cost[0]>0 else up.parts.keys()[0])
   assert(inv.subtract(inv.slots,short,1)==0)
   inv.publish()
   var before=inv.slots.duplicate(true)
   assert(not g.craft_recipe(index(id)) and inv.level(id)==level-1 and inv.slots==before and g.message.contains("level %d"%level),id+" "+g.message)
   inv.give(short,1)
   assert(g.craft_recipe(index(id)) and inv.level(id)==level,id+" "+g.message)
   for s in inv.slots: assert(s==null or s[0] in inv.EQUIP,id+" left "+str(s))
   if id!="canopy_bow": # Its damage is the arrow's, checked below
    for key in Gear.LEVELS[id]: assert(Gear.rating(inv,id)[key]==Gear.LEVELS[id][key][level-1])
  assert(not g.can_craft(g.offer(r)) and not g.craft_recipe(index(id)) and g.message.contains("highest"))
  assert(not inv.info(id).contains("{"),inv.info(id))
 for r in g.RECIPES: assert(not inv.info(r.id).contains("{"),inv.info(r.id))
 # Worn, it counts
 g.gear={"hushcap_pack":true,"amber_plate":true,"amber_shield":true,"hide_cloak":true}
 g.combat.held=1
 g.gear.spear=true
 assert(Gear.bonus(inv,"Armor")==17 and g.combat.damage_reduction()==17 and g.combat.block_cost()==4 and g.combat.block_strength()==97)
 assert(is_equal_approx(g.cold_mult(),.4) and g.combat.power()==25)
 inv.levels={}
 assert(Gear.bonus(inv,"Armor")==9 and g.combat.block_cost()==6 and is_equal_approx(g.cold_mult(),.6) and g.combat.power()==15)
 print("PASS Every weapon, shield and piece of armor: made, then half again, then the full price, and it counts when worn")

func screen():
 g.gear={"hushcap_pack":true}
 g.combat.held=0
 inv.levels={}
 empty()
 var r=recipe("spear")
 fill(r)
 g.open_bench()
 var w=g.workbench
 w.select(index("spear"))
 assert(not w.action.disabled and w.standing(r)[0]=="Ready to craft" and w.craft())
 assert(w.shown().to==2 and w.action.disabled and w.standing(r)[0]=="Level 1")
 # A second click right after making it does not run on into the upgrade
 fill(g.offer(r))
 w.refresh()
 assert(not w.action.disabled and not w.craft() and inv.level("spear")==1)
 w.settled=-1000
 assert(w.standing(r)[0]=="Ready for level 2" and w.craft() and inv.level("spear")==2)
 # In a chest beside the bench it is still yours: no second one, and it goes up where it lies
 var chest=g.builder.place_piece("chest",g.pos+Vector3(2.2,0,0),0.)
 g.gear.erase("spear")
 g.combat.held=0
 assert(inv.insert(chest.stock,"spear",1)==0 and not inv.has_item("spear"))
 fill(g.offer(r))
 w.settled=-1000
 w.refresh()
 assert(inv.network().is_empty() and w.linked and w.standing(r)[0]=="Ready for level 3" and w.craft() and inv.level("spear")==3 and inv.total(chest.stock,"spear")==1 and not inv.has_item("spear"))
 inv.subtract(chest.stock,"spear",1)
 assert(g.builder.remove_piece(chest)!=null)
 w.refresh()
 assert(w.standing(r)[0]!="Level 3")
 g.gear.spear=true
 w.refresh()
 assert(w.action.disabled and w.standing(r)[0]=="Level 3" and not w.shown().has("to"))
 g.resume_play()
 print("PASS Workbench offers the next level, and says when there is none")

func bow():
 g.gear={"hushcap_pack":true,"canopy_bow":true}
 empty()
 inv.give("arrow",12)
 inv.give("wooden_arrow",12)
 g.combat.equip("canopy_bow")
 for level in [1,2,3]:
  inv.levels={"canopy_bow":level}
  for id in Gear.ARROWS:
   assert(inv.select_arrow(id) and Gear.rating(inv,"canopy_bow").Damage==[[17,22,27],[25,32,39]][int(id=="arrow")][level-1])
   assert(inv.info(id).contains("%d damage"%Gear.ARROWS[id].max[level-1]))
   g.combat.drawing=true
   g.combat.tension=1.
   g.stamina=70.
   g.mode="play"
   assert(g.combat.loose() and g.combat.shots[-1].damage==Gear.ARROWS[id].max[level-1])
 for s in g.combat.shots: s.node.queue_free()
 g.combat.shots.clear()
 print("PASS Canopy Bow: both arrows hit harder with the bow's level")

func kept(rec):
 g.gear={"hushcap_pack":true,"spear":true,"hide_vest":true}
 g.combat.equip("spear")
 inv.levels={"spear":3,"hide_vest":2}
 empty()
 assert(g.save_game() and g.load_game())
 inv=g.inventory
 assert(inv.levels=={"spear":3,"hide_vest":2} and inv.levels.spear is int and g.combat.power()==25 and g.combat.damage_reduction()==7)
 # Taken off and put back, it is the same one
 assert(inv.unwear("hide_vest") and inv.level("hide_vest")==2 and inv.wear("hide_vest"))
 # One left in a bag keeps its level. One that is gone for good does not hand it on
 var r=recipe("hide_vest")
 g.gear.erase("hide_vest")
 fill(r)
 assert(g.craft_recipe(index("hide_vest")) and inv.level("hide_vest")==1)
 inv.levels.hide_vest=2
 g.gear.erase("hide_vest")
 inv.leave("hide_vest",1)
 fill(r)
 assert(g.craft_recipe(index("hide_vest")) and inv.level("hide_vest")==2)
 inv.drops.clear()
 # Nonsense in a save is turned away
 var data=g.records.read_slot(g.save_path)
 assert(data.inventory.has("levels") and inv.valid_save(data))
 for bad in [{"spear":4},{"spear":0},{"spear":1.5},{"spear":"2"},{"rope":2},{"cutter_mk2":2},[1]]:
  var d=data.duplicate(true)
  d.inventory.levels=bad
  assert(not inv.valid_save(d),str(bad))
 print("PASS Levels are saved, stay with the item, start over on a new one, and a broken save is refused")

# From before there were levels: weapons made then keep hitting at least as hard as they did
func old_saves():
 g.gear={"hushcap_pack":true,"alloy_spear":true,"amber_plate":true}
 g.combat.equip("alloy_spear")
 empty()
 inv.give("canopy_bow",1)
 inv.give("mothers_thorn",1)
 inv.give("spear",1)
 assert(g.save_game())
 var data=g.records.read_slot(g.save_path)
 data.inventory.erase("levels")
 assert(g.records.write_slot(g.save_path,data) and g.load_game())
 inv=g.inventory
 assert(inv.levels=={"canopy_bow":2,"alloy_spear":2},str(inv.levels))
 assert(g.combat.power()==29 and g.combat.damage_reduction()==8 and inv.level("mothers_thorn")==1 and inv.level("spear")==1)
 print("PASS Older saves: Capwood weapons arrive at level 2 and hit no softer")
