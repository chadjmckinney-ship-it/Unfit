extends RefCounted

# The pack and each physical container use the same slots: null or [item ID, count].
# The six material counters and food pantry remain compatible with older saves,
# combat, wildlife and salvage rewards. Reconcile those deltas before transactions.
const LIMITS=[50,50,40,20,20,20]
const MATERIALS=["timber","stone","silk_reed","hull_alloy","flux_crystal","hide"]
const BAR_KEYS=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0]
const DEFAULT_BAR=["cutter","spear","sling","grader","","","","","",""]
# Capacities are slots. Outpost storage adds half the Frontier capacity.
const STORAGE={"chest":16,"large_chest":24,"cupboard":24,"log_rack":24,"stone_pile":24,
 "outpost_cabinet":36,"outpost_rack":36,"outpost_bin":36,"fired_stack":36}
const LEGACY_SLOTS={"log_rack":2,"stone_pile":2,"large_chest":32,
 "outpost_cabinet":40,"outpost_rack":48,"outpost_bin":48}
# Packs held this many more slots before 2026-12-27. Those saves still load
const ROOMIER=16
const BULK={"log_rack":"timber","stone_pile":"stone","outpost_rack":"timber","outpost_bin":"stone"}
const SPECIAL={"timber":"cinderwood","stone":"blackstone"}
const CABINETS=["cupboard","outpost_cabinet"]
const CHESTS=["chest","large_chest"]
# Glass Flats materials and how many make a stack. Clay, brick and roof tile are kept in the brick stack, not in chests.
const FIRED={"clay":50,"salt":30,"stormglass":30,"ironstone":50,"iron_ore":30,"brick":50,"roof_tile":50,"stormglass_pane":30,"iron":20}
const STACKED=["clay","brick","roof_tile"]
const Gear=preload("res://equipment.gd")
const EQUIP=Gear.SLOT
const GEAR_KG={
 "scout_hood":0.8,"scout_vest":2.4,"scout_legs":1.6,"scout_boots":1.1,"canopy_buckler":1.5,
 "amber_helm":1.8,"amber_plate":5.8,"amber_legs":3.4,"amber_boots":2.1,"amber_shield":4.5,
 "dune_hood":1.,"dune_vest":3.,"dune_legs":2.,"dune_boots":1.4,
 "tile_helm":2.4,"tile_plate":7.,"tile_legs":4.2,"tile_boots":2.8,"mirror_shield":4.2,
 "canopy_bow":1.2,"alloy_spear":2.,"capwood_sling":.6,"cinder_hatchet":1.4,"breaker_maul":5.,"mothers_thorn":3.5,"iron_spear":2.4,"iron_cleaver":1.8,"iron_maul":6.5,"bolt_thrower":4.,"cutter_mk2":.8,"scanner_mk2":.3,"hide_vest":3.,"hide_cloak":2.,"field_pack":1.,"hushcap_pack":2.,"shell_guard":2.5,"spear":1.5,"sling":.4,"grader":3.}
var g
var defs={}
var slots=[]
var hotbar=[]
var drops=[]
var weight=0.
var message=""
var snapshot=[]
var chosen_arrow=""

func setup(game):
 g=game
 slots=empty(Gear.BASE["Pack slots"])
 hotbar=DEFAULT_BAR.duplicate()
 var info=[
  [1.,"Cut fallen logs and stumps. Used for structures, stations and storage."],
  [1.5,"Mine boulders. Used for foundations, terrain grading and sling ammunition."],
  [.2,"Gather silk reeds. Used for tools, field beds and storage."],
  [1.,"Salvage wrecks or smelt Capwood ore at a Frontier Field Forge. Used for gear, buildings and stations."],
  [.25,"Gather luminous crystals to power heaters, beacons and suit upgrades."],
  [.6,"Skin hunted animals. Used to craft clothing and a larger pack."]]
 for i in MATERIALS.size():
  define(MATERIALS[i],g.LABELS[i],"Materials",info[i][0],LIMITS[i],info[i][1])
 describe()
 define("heart_amber","Heart amber","Materials",.5,20,"Living amber from Old Mother Cap’s heart. Used for a Living Filter, a Heartbed, a Breathing Post and Mother’s Thorn. If she still lives, she makes another every 3 days.")
 define("cinderwood","Cinderwood","Materials",1.2,50,"Dark heartwood from Cinder logs and stumps. Store in a log rack.")
 define("blackstone","Blackstone","Materials",1.8,50,"Dense volcanic stone from the Capwood. Store in a stone pile or bin.")
 define("resin","Amber resin","Materials",.25,30,"Collect the golden sap at the roots of Cinder trees.")
 define("alloy_ore","Alloy ore","Materials",1.,30,"Mine rusty seams in the Capwood. Smelt 3 ore with 2 timber at a Frontier Field Forge.")
 define("hardcap","Hardcap","Materials",.55,30,"Tough, red fruiting bodies gathered beneath the Cinder Canopy.")
 define("spore_leather","Spore leather","Materials",.4,30,"Flexible violet plates from the margins of Spore Gardens.")
 define("mycelium_fiber","Mycelium fiber","Materials",.1,30,"Pull from Cinder tree roots. Regrows in 3 days.")
 define("glowcap","Glowcap","Materials",.15,30,"Luminous caps for Outpost cooking and construction. Regrow in 2 days.")
 define("spore_powder","Spore powder","Materials",.08,30,"Golden dust for seasoning, tonics and armor. Bulbs refill in 3 days.")
 define("shell_plate","Shell plate","Materials",.6,20,"Living slate from a Shardback's back. Used to make a Shell Guard and a Feeding Trough.")
 define("hushcap_crown","Hushcap crown","Materials",1.5,20,"The hollow cap cut from a Hushcap. Light and watertight. Two make a Hushcap Pack. One makes a Heartbed.")
 define("clay","Clay","Materials",1.5,50,"Dug from red banks where the dunes meet the pan. Fire it into brick and roof tile at a kiln.")
 define("salt","Salt","Materials",.2,30,"Crust from the pan of the Glass Flats. It fires roof tile pale.")
 define("stormglass","Stormglass","Materials",.5,30,"Glass cut from the seam of a spire. The next electrical storm grows it back.")
 define("ironstone","Ironstone","Materials",2.,50,"Dark stone from outcrops in the dunes. Used for footings and stations.")
 define("iron_ore","Iron ore","Materials",1.2,30,"Rust bands in ironstone outcrops. Smelt 3 ore with 1 Cinderwood at a Brick Forge.")
 define("brick","Brick","Materials",1.,50,"Fired clay. Walls, arches, chimneys and paving. Store in a brick stack.")
 define("roof_tile","Roof tile","Materials",.6,50,"Pale fired tile for roofs. Store in a brick stack.")
 define("stormglass_pane","Stormglass pane","Materials",.4,30,"Stormglass fired flat for windows and fanlights.")
 define("iron","Iron","Materials",1.5,20,"Smelted at a Brick Forge. Door straps, window frames, pier shoes and lightning rods.")
 for id in Food.PARTS: define(id,Food.PARTS[id],"Food",1.,20,"Cook it at a heater or range. "+Food.CUTS[id])
 for r in g.RECIPES:
  if defs.has(r.id): continue # a bandage is described with the food
  if r.id=="respirator":
   define(r.id,r.name,"Special",0.,1,r.desc)
  elif r.id in Gear.ARROWS:
   define(r.id,Gear.ARROWS[r.id].label+" Arrow","Materials",.06,50,r.desc)
  elif r.id=="iron_bolt": define(r.id,"Iron Bolt","Materials",.1,50,r.desc)
  else: define(r.id,r.name,"Gear",GEAR_KG.get(r.id,1.),1,r.desc)
 define("cutter","Suit cutter","Gear",0.,1,"Built into your suit. Hold the left mouse button to cut or mine.")
 define("filter_organ","Filter organ","Special",0.,1,"Old Mother Cap's living filter. Build the Orrun Respirator under Tools at a workbench.")
 define("relay","Long-range relay","Special",0.,1,"Recovered from the Strider. V activates overdrive for 3 minutes. One day to recharge. Q detects distant signals.")

# Again when food starts to last longer
func describe():
 for f in g.food.FOODS:
  var desc=g.food.effect_text(f)
  if f.id=="reed_heart": desc="Cooking ingredient. Use in broth, Deathworld stew or Glowcap medley at the Outpost stove."
  elif f.id=="emberroot": desc="Cooking ingredient. Make ember ribs at a heater or stove. Also used in Cindercap meals and drinks at the Outpost stove."
  elif f.has("heals"): desc+=". Press %s to use one."%("C" if f.wrap>0. else "T")
  elif f.get("cures",false): desc+=". Cut from a Drape, or cooked from amber resin and Glowcaps at a heater. Keep one on a number key."
  elif f.get("drink",false): desc+=". Replaces the current drink."
  elif f.need.is_empty(): desc+=". Eat raw or cook at a heater or range."
  if f.id=="capfruit": desc+=" Juice requires 2 capfruits."
  define(f.id,f.name,"Drinks" if f.get("drink",false) else ("Gear" if f.has("heals") else "Food"),.25 if f.need.is_empty() else .5,most(f),desc)

# How many of a food make a stack
static func most(f): return f.get("stack",20 if f.need.is_empty() else 10)

func define(id,title,group,kg,limit,desc):
 defs[id]={"id":id,"name":title,"group":group,"kg":kg,"limit":limit,"desc":desc,"icon":id}

static func bulk_capacity(kind):
 return STORAGE[kind]*LIMITS[MATERIALS.find(BULK[kind])]

# Legacy containers keep occupied extra rows until the contents fit.
static func over_capacity(box):
 return box.id in STORAGE and box.stock.size()>STORAGE[box.id]

static func fit_storage(box):
 if box.id not in STORAGE: return
 var n=STORAGE[box.id]
 if box.stock.size()==n: return
 if used(box.stock)>n:
  # A rack can have split stacks but still fit within the new material limit.
  if box.id not in BULK: return
  var primary=BULK[box.id]
  var limit=LIMITS[MATERIALS.find(primary)]
  var packed=[]
  for id in [primary,SPECIAL[primary]]:
   var qty=total(box.stock,id)
   for i in ceili(float(qty)/limit):
    packed.append([id,mini(limit,qty-i*limit)])
  if packed.size()>n: return
  box.stock.assign(packed)
  box.stock.resize(n)
  return
 for i in range(n,box.stock.size()):
  if box.stock[i]: box.stock[box.stock.find(null)]=box.stock[i]
 box.stock.resize(n)

static func empty(count):
 var result=[]
 result.resize(count)
 return result

func capacity():
 return pack_slots(worn("Pack"))

func max_kg():
 return Gear.STATS.get(worn("Pack"),Gear.BASE)["Carry limit"]

static func pack_slots(id):
 return Gear.STATS.get(id,Gear.BASE)["Pack slots"]

func equipped():
 var ids=["cutter"]
 for id in EQUIP:
  if g.has_gear(id): ids.append(id)
 return ids

# Gear goes up at the bench that makes it. The level belongs to the item, wherever it is kept.
var levels={}
func level(id): return levels.get(id,1)
func owned_level(id): return level(id) if Gear.LEVELS.has(id) else 0

# Its description, with the numbers it has now
func info(id):
 var row={}
 if id in Gear.ARROWS: row.Damage=Gear.ARROWS[id].max[level("canopy_bow")-1]
 elif id=="iron_bolt": row.Damage=Gear.stat("bolt_thrower","Damage",level("bolt_thrower"))
 elif id in EQUIP: row=Gear.stats(id,level(id))
 return g.bindings.instructions(defs[id].desc.format(row))

func raise_gear(r):
 if not pay(bill(r)): return false
 levels[r.id]=r.to
 return true

func bill(r):
 var need=r.get("parts",{}).duplicate()
 for i in r.cost.size():
  if r.cost[i]>0: need[MATERIALS[i]]=r.cost[i]
 return need

func accepts(kind,id):
 if not defs.has(id) or defs[id].group=="Special" or id=="cutter": return false
 if kind in CABINETS: return defs[id].group in ["Food","Drinks"]
 if kind=="fired_stack": return id in STACKED
 if kind in CHESTS: return not SPECIAL.has(id) and not SPECIAL.values().has(id) and id not in STACKED
 if kind in BULK: return id in [BULK[kind],SPECIAL[BULK[kind]]]
 return true

static func total(list,id):
 var n=0
 for s in list:
  if s and s[0]==id: n+=s[1]
 return n

static func used(list):
 return list.size()-list.count(null)

func insert(list,id,qty):
 if qty<=0: return 0
 var left=qty
 for i in list.size():
  var s=list[i]
  if s and s[0]==id:
   var n=mini(left,defs[id].limit-s[1])
   s[1]+=n
   left-=n
   if left==0: return 0
 for i in list.size():
  if list[i]!=null: continue
  var n=mini(left,defs[id].limit)
  list[i]=[id,n]
  left-=n
  if left==0: break
 return left

func subtract(list,id,qty):
 for i in range(list.size()-1,-1,-1):
  var s=list[i]
  if not s or s[0]!=id: continue
  var n=mini(qty,s[1])
  s[1]-=n
  qty-=n
  if s[1]==0: list[i]=null
  if qty==0: break
 return qty

func counts(list):
 var out={}
 for s in list:
  if s: out[s[0]]=out.get(s[0],0)+s[1]
 return out

func sync():
 var now=[g.bag,g.food.pantry,g.gear]
 if now==snapshot: return
 if slots.size()<capacity(): slots.resize(capacity())
 var delta={}
 for i in MATERIALS.size(): delta[MATERIALS[i]]=int(g.bag[i])
 for id in g.food.pantry: delta[id]=int(g.food.pantry[id])
 for s in slots:
  if s and delta.has(s[0]): delta[s[0]]-=s[1]
 for id in delta:
  if delta[id]<0: subtract(slots,id,-delta[id])
 for id in delta:
  if delta[id]<=0: continue
  var extra=insert(slots,id,delta[id])
  if extra>0:
   leave(id,extra)
   message="Pack full. Extra supplies are in a cargo bag at your feet."
   g.say(message,5.,"SUIT   /   PACK")
 publish()

func publish():
 var amounts=counts(slots)
 # Pick the first ammunition acquired. Once set, never spend the other stack silently.
 if chosen_arrow=="":
  for id in Gear.ARROWS:
   if amounts.has(id):
    chosen_arrow=id
    break
 for i in MATERIALS.size(): g.bag[i]=amounts.get(MATERIALS[i],0)
 for id in g.food.pantry: g.food.pantry[id]=amounts.get(id,0)
 weight=0.
 for id in amounts: weight+=defs[id].kg*amounts[id]
 for id in equipped(): weight+=defs[id].kg
 snapshot=[g.bag.duplicate(),g.food.pantry.duplicate(),g.gear.duplicate()]

func has_item(id):
 if id=="respirator": return g.rescue.cook.stage>=g.rescue.cook.READY
 return id=="cutter" or g.has_gear(id) or total(slots,id)>0

# In your hand, in the pack or in storage within reach
func at_hand(id): return g.has_gear(id) or stash(id)>0

func arrow_type():
 return chosen_arrow if chosen_arrow!="" else "wooden_arrow"

func select_arrow(id):
 if id not in Gear.ARROWS or total(slots,id)==0: return false
 chosen_arrow=id
 return true

func worn(slot):
 if slot=="Main hand": return g.combat.WEAPONS[g.combat.held].id
 if slot=="Ammo":
  var weapon=worn("Main hand")
  return arrow_type() if weapon=="canopy_bow" else Gear.LOADS.get(weapon,"")
 if slot=="Relay": return "relay" if g.strider.relay else ""
 for id in EQUIP:
  if EQUIP[id]==slot and g.has_gear(id): return id
 return ""

func off_hand_busy():
 return worn("Main hand") in Gear.TWO_HANDED

func accepts_gear(slot,id):
 return Gear.slot(id)==slot and slot!="" and slot!="Relay" and not (slot=="Off hand" and off_hand_busy())

func displaced_guard(id):
 return worn("Off hand") if id in Gear.CLEAR_ARM else ""

# Only commit the exchange once the old item and any displaced cargo fit.
func exchange(slot,id,source=-1,destination=-1):
 var old=worn(slot)
 if old==id or (id!="" and not accepts_gear(slot,id)): return false
 if id=="" and old not in EQUIP: return false
 var next=slots.duplicate(true)
 if id!="" and id!="cutter":
  if source<0: source=next.find([id,1])
  if source<0 or source>=next.size() or next[source]!=[id,1]: return false
  next[source]=null
 if slot=="Pack":
  var n=pack_slots(id)
  var displaced=next.slice(n)
  next.resize(n)
  for s in displaced:
   if s and insert(next,s[0],s[1])>0: return false
 if old in EQUIP:
  var target=destination if destination>=0 else source
  if target>=0 and target<next.size() and not next[target]: next[target]=[old,1]
  elif insert(next,old,1)>0: return false
 var shield=displaced_guard(id)
 if shield!="":
  if insert(next,shield,1)>0: return false
  g.gear.erase(shield)
 slots.assign(next)
 g.gear.erase(old)
 if id in EQUIP: g.gear[id]=true
 if slot=="Main hand": g.combat.equip(id if id!="" else "cutter")
 publish()
 return true

func wear(id,slot=-1):
 if id not in EQUIP and id!="cutter": return false
 return exchange(Gear.slot(id),id,slot)

func unwear(id,destination=-1):
 if id not in EQUIP or worn(EQUIP[id])!=id: return false
 return exchange(EQUIP[id],"",-1,destination)

# Workbench output can replace the held item even when crafting from linked
# storage. Check space for the displaced item in the same payment transaction.
func craft_gear(r):
 var need=bill(r)
 if r.id=="respirator":
  return g.rescue.cook.fabricate(need)
 if r.has("quantity"):
  if pay(need,r.id,r.quantity): return true
  g.say("Make room in your pack for %s."%("the arrows" if r.id in Gear.ARROWS else "the bolts" if r.id=="iron_bolt" else "them"),3.,"WORKBENCH")
  return false
 var slot=EQUIP[r.id]
 var old=worn(slot)
 # Never swap a pack for a smaller one here: what no longer fits would be lost
 var stow=not accepts_gear(slot,r.id) or (slot=="Pack" and pack_slots(r.id)<capacity())
 var output=r.id if stow else (old if old in EQUIP else "")
 var shield=displaced_guard(r.id)
 if not pay(need,output,1 if output!="" else 0,false,-1,shield):
  g.say("Make room in your pack for the gear swap.",3.,"WORKBENCH")
  return false
 # A new one starts over, unless the last one is still lying around somewhere
 if not stored_anywhere(r.id): levels.erase(r.id)
 if not stow:
  if shield!="": g.gear.erase(shield)
  g.gear.erase(old)
  g.gear[r.id]=true
  if slot=="Main hand": g.combat.equip(r.id)
  slots.resize(capacity())
  publish()
 return true

# Legacy saves marked each crafted weapon equipped. Keep the saved hand and
# stow extra weapons and incompatible shields, using a cargo bag if full.
func restore_equipment():
 var overflow=false
 var active=worn("Main hand")
 for id in EQUIP:
  if not g.has_gear(id): continue
  var spare=EQUIP[id]=="Main hand" and id!=active
  var incompatible=EQUIP[id]=="Off hand" and active in Gear.CLEAR_ARM
  if not spare and not incompatible: continue
  g.gear.erase(id)
  if insert(slots,id,1)>0:
   leave(id,1)
   overflow=true
 publish()
 return overflow

func use(id,slot=-1):
 sync()
 if id=="": return false
 if id=="cutter_mk2" and g.has_gear(id): id="cutter"
 if id in EQUIP or id=="cutter":
  if not has_item(id):
   g.say("No "+defs[id].name.to_lower()+" in your pack.",2.5,"SUIT   /   PACK")
   return false
  var target=Gear.slot(id)
  if target=="Off hand" and off_hand_busy():
   g.say("Switch to a one-handed item first.",3.,"SUIT   /   PACK")
   return false
  if worn(target)!=id and not wear(id,slot):
   g.say("Make room in your pack first.",3.,"SUIT   /   PACK")
   return false
  if id=="scanner_mk2": g.scanner=8.
  return true
 if g.food.is_ingredient(id):
  g.say(defs[id].desc,3.,"SUIT   /   PACK")
  return false
 if id in g.food.pantry and g.food.pantry[id]>0:
  return g.eat_food(g.food.def(id),slot)
 g.say("No "+defs[id].name.to_lower()+" in your pack.",2.5,"SUIT   /   PACK")
 return false

func key_label(index):
 return g.bindings.slot(index)

# The first one of something you will want in a hurry takes an empty number key
func keep_handy(id):
 if id in hotbar: return
 var spare=hotbar.find("")
 if spare>=0: assign_key(spare,id)

func assign_key(key,id):
 if key<0 or key>=hotbar.size(): return false
 if id!="" and (not defs.has(id) or defs[id].group not in ["Food","Drinks","Gear"] or g.food.is_ingredient(id)): return false
 var previous=hotbar.find(id)
 if id!="" and previous>=0: hotbar[previous]=hotbar[key]
 hotbar[key]=id
 return true

func move(a,i,b,j,qty=0):
 if is_same(a,b) and i==j: return false
 var s=a[i]
 if not s or qty<0 or qty>s[1]: return false
 var n=qty if qty>0 else s[1]
 if j<0:
  if is_same(a,b): return false
  n-=insert(b,s[0],n)
 elif b[j]==null:
  b[j]=[s[0],n]
 elif b[j][0]==s[0]:
  n=mini(n,defs[s[0]].limit-b[j][1])
  b[j][1]+=n
 elif n==s[1] and is_same(a,b):
  a[i]=b[j]
  b[j]=s
  return true
 else: return false
 s[1]-=n
 if s[1]==0: a[i]=null
 return n>0

func transfer(box,from_box,i,j=-1,qty=0,refresh=true):
 if not from_box and over_capacity(box): return false
 var src=box.stock if from_box else slots
 var dest=slots if from_box else box.stock
 if not src[i] or not accepts("pack" if from_box else box.id,src[i][0]): return false
 if not move(src,i,dest,j,qty): return false
 publish()
 if refresh: refresh_model(box)
 return true

func bulk(box,take):
 var src=box.stock if take else slots
 var match_ids=counts(box.stock)
 var changed=false
 for i in src.size():
  if not src[i] or (not take and box.id not in BULK and not match_ids.has(src[i][0])): continue
  if transfer(box,take,i,-1,0,false): changed=true
 # Resize old containers and rebuild pile geometry only after iterating the slots.
 if changed: refresh_model(box)
 return changed

func sort_slots(list):
 var amounts=counts(list)
 var keys=amounts.keys()
 keys.sort_custom(func(a,b): return defs[a].group+defs[a].name<defs[b].group+defs[b].name)
 list.fill(null)
 for id in keys: insert(list,id,amounts[id])

func leave(id,qty):
 var p=g.pos+g.aim*.85
 p.y=maxf(g.pos.y,g.world.height(p.x,p.z))
 for box in drops:
  if box.pos.distance_to(p)<1.5:
   qty=insert(box.stock,id,qty)
   if qty==0: return
 while qty>0:
  var box=spawn_drop(p)
  qty=insert(box.stock,id,qty)

func spawn_drop(p):
 var node=g.world.group(g.world,p)
 g.world.box(node,Vector3(0,.24,0),Vector3(.55,.4,.43),"776052")
 for sign_x in [-1,1]:
  g.world.box(node,Vector3(sign_x*.17,.24,0),Vector3(.053,.43,.46),"243a47")
 g.world.box(node,Vector3(0,.45,0),Vector3(.24,.026,.24),"76ffdf",1.6)
 g.world.rod(node,Vector3.UP*.45,Vector3.UP*1.14,.015,"75ffd6",1.3)
 var box={"id":"drop","title":"Dropped cargo","pos":p,"node":node,"stock":empty(40)}
 drops.append(box)
 return box

func tidy():
 for box in drops.duplicate():
  if used(box.stock)==0 and not (g.mode=="pack" and is_same(g.pack.box,box)):
   box.node.queue_free()
   drops.erase(box)

func refresh_model(box):
 fit_storage(box)
 if box.id!="drop": g.builder.Storage.update_fill(g.world,box)

# Everything you make, cook, smelt or build draws on the storage around you, Core or no Core
const CLOSE=20.
func reachable():
 if g.builder.containers.is_empty(): return []
 var linked=network()
 var boxes=[]
 var k=0
 # The settlement's own are in the same order, so one walk through finds them all
 for box in g.builder.containers:
  var shared=k<linked.size() and is_same(linked[k],box)
  if shared: k+=1
  if shared or box.pos.distance_to(g.pos)<=CLOSE: boxes.append(box)
 return boxes

# A settlement's own storage follows active Core links, and is all its residents use. Wildlife protection is a separate difficulty rule.
func network(origin=g.pos):
 var b=g.builder
 if b.cores.is_empty() or b.containers.is_empty(): return []
 g.Settlement.refresh(b)
 var active=[]
 var point=g.Settlement.flat(origin)
 for c in b.cores:
  if c.active and point.distance_to(g.Settlement.flat(c.pos))<=g.Settlement.RADII[c.tier]: active.append(c)
 if active.is_empty(): return []
 var k=0
 while k<active.size():
  var c=active[k]
  k+=1
  for other in b.cores:
   if not other.active or other in active: continue
   if g.Settlement.flat(c.pos).distance_to(g.Settlement.flat(other.pos))<=g.Settlement.RADII[maxi(c.tier,other.tier)]: active.append(other)
 var boxes=[]
 for box in b.containers:
  for c in active:
   if g.Settlement.flat(box.pos).distance_to(g.Settlement.flat(c.pos))<=g.Settlement.RADII[c.tier]:
    boxes.append(box)
    break
 return boxes

func stock():
 var result=g.bag.duplicate()
 for box in reachable():
  for s in box.stock:
   if not s: continue
   var i=MATERIALS.find(s[0])
   if i>=0: result[i]+=s[1]
 return result

func ingredient(id):
 var amount=g.food.pantry[id] if id in g.food.pantry else total(slots,id)
 for box in reachable(): amount+=total(box.stock,id)
 return amount

# How many of something you hold or have stored within reach
func stash(id):
 if id=="filter_organ": return int(g.rescue.cook.stage==g.rescue.cook.ORGAN)
 var amount=total(slots,id)
 for box in reachable(): amount+=total(box.stock,id)
 return amount

# A mixed harvest is indivisible. Leave the source intact if either stack would overflow.
func gather_pair(base,amount,extra,qty):
 sync()
 var next=slots.duplicate(true)
 if insert(next,base,amount)>0 or insert(next,extra,qty)>0: return false
 slots.assign(next)
 publish()
 return true

func give(id,qty):
 sync()
 var extra=insert(slots,id,qty)
 if extra>0: leave(id,extra)
 publish()

func spend(cost,parts={}):
 var need=parts.duplicate()
 for i in cost.size():
  if cost[i]>0: need[MATERIALS[i]]=cost[i]
 return pay(need)

# Check every physical stash, including offline settlements and dropped bags.
func stored_anywhere(id):
 for box in g.builder.containers:
  if total(box.stock,id)>0: return true
 for box in drops:
  if total(box.stock,id)>0: return true
 return false

func pay(need,output="",quantity=0,pack_only=false,preferred=-1,displaced=""):
 sync()
 var boxes=[] if pack_only else reachable()
 var next=slots.duplicate(true)
 var rest={}
 for id in need:
  var left=need[id]
  if preferred>=0 and preferred<next.size() and next[preferred] and next[preferred][0]==id:
   var n=mini(left,next[preferred][1])
   next[preferred][1]-=n
   left-=n
   if next[preferred][1]==0: next[preferred]=null
  if left>0: left=subtract(next,id,left)
  if left>0:
   var available=0
   for box in boxes: available+=total(box.stock,id)
   if left>available: return false
   rest[id]=left
 if quantity>0 and insert(next,output,quantity)>0: return false
 if displaced!="" and insert(next,displaced,1)>0: return false
 for id in rest:
  var left=rest[id]
  for box in boxes:
   var n=subtract(box.stock,id,left)
   if n!=left: refresh_model(box)
   left=n
   if left==0: break
 slots.assign(next)
 publish()
 return true

func serialize():
 sync()
 tidy()
 var loose=[]
 for box in drops:
  if used(box.stock)>0: loose.append({"p":[box.pos.x,box.pos.y,box.pos.z],"stock":box.stock})
 return {"slots":slots,"hotbar":hotbar,"drops":loose,"chosen_arrow":chosen_arrow,"levels":levels}

# True when something had to be left in a cargo bag
func restore(data):
 var spilled=false
 chosen_arrow=data.get("chosen_arrow","") if data else ""
 hotbar=DEFAULT_BAR.duplicate()
 slots=empty(capacity())
 snapshot=[]
 levels={}
 if data:
  # Keep old stacks and timers, clearing only shortcuts to ingredients.
  for i in data.hotbar.size():
   var id=data.hotbar[i]
   hotbar[i]="" if g.food.is_ingredient(id) else id
  slots.assign(decode(data.slots))
  var beyond=slots.slice(capacity())
  slots.resize(capacity())
  for box in data.drops:
   var p=box.p
   spawn_drop(Vector3(p[0],p[1],p[2])).stock=decode(box.stock)
  # A pack that has shrunk since the save: close the gaps, and set down only what is left
  for s in beyond:
   if not s: continue
   var extra=insert(slots,s[0],s[1])
   if extra>0:
    leave(s[0],extra)
    spilled=true
  publish()
 else: sync()
 if data and data.has("levels"):
  for id in data.levels: levels[id]=int(data.levels[id])
 else:
  # Made before there were levels. Capwood weapons hit then as they do at level 2 now
  for id in ["canopy_bow","alloy_spear","capwood_sling","cinder_hatchet","breaker_maul"]:
   if has_item(id) or stored_anywhere(id): levels[id]=2
 return spilled

static func decode(list):
 var result=[]
 for s in list: result.append([s[0],int(s[1])] if s else null)
 return result

const Food=preload("res://food.gd")
static func valid_slots(list,n,kind):
 # Chest deposit rules apply on transfer. Older saves can still contain timber and stone.
 if not list is Array: return false
 if list.size()!=n and list.size()!=LEGACY_SLOTS.get(kind,-1): return false
 for s in list:
  if s==null: continue
  if not s is Array or s.size()!=2 or not s[0] is String: return false
  var id=s[0]
  if not (s[1] is int or s[1] is float) or not is_finite(s[1]) or s[1]<1 or s[1]!=floor(s[1]): return false
  if kind in BULK and id not in [BULK[kind],SPECIAL[BULK[kind]]]: return false
  if kind=="fired_stack" and id not in STACKED: return false
  if id in SPECIAL.values():
   if kind in CABINETS or kind in CHESTS or s[1]>50: return false
  elif id in MATERIALS:
   if kind in CABINETS or s[1]>LIMITS[MATERIALS.find(id)]: return false
  elif id in Gear.ARROWS or id=="iron_bolt":
   if kind in CABINETS or s[1]>50: return false
  elif id=="alloy_ore" or id in preload("res://capwood.gd").ITEMS:
   if kind in CABINETS or s[1]>30: return false
  elif id in FIRED:
   if kind in CABINETS or s[1]>FIRED[id]: return false
  elif id in EQUIP:
   if kind in CABINETS or s[1]!=1: return false
  elif id in Food.PARTS:
   if s[1]>20: return false
  elif id in ["shell_plate","hushcap_crown","heart_amber"]:
   if s[1]>20 or kind in CABINETS: return false
  else:
   var row=Food.FOODS.find_custom(func(d): return d.id==id)
   if row<0 or s[1]>most(Food.FOODS[row]): return false
   if kind in CABINETS and id=="bandage": return false
 return true

static func valid_save(d):
 if not d.has("inventory"): return true
 var v=d.inventory
 if not v is Dictionary or not v.get("hotbar") is Array or v.hotbar.size() not in [8,BAR_KEYS.size()]: return false
 var choice=v.get("chosen_arrow","")
 if not choice is String or (choice!="" and choice not in Gear.ARROWS): return false
 var steps=v.get("levels",{})
 if not steps is Dictionary: return false
 for id in steps:
  if not Gear.LEVELS.has(id) or not (steps[id] is int or steps[id] is float) or steps[id]!=floor(steps[id]) or steps[id]<1 or steps[id]>Gear.TOP: return false
 for id in v.hotbar:
  if not id is String: return false
  if id not in ["","cutter"] and id not in EQUIP and not Food.FOODS.any(func(f): return f.id==id): return false
 var pack=""
 for id in EQUIP:
  if EQUIP[id]=="Pack" and d.get("gear",{}).get(id,false):
   pack=id
   break
 var room=pack_slots(pack)
 if not valid_slots(v.get("slots"),room,"pack") and not valid_slots(v.get("slots"),room+ROOMIER,"pack"): return false
 if not v.get("drops") is Array: return false
 for box in v.drops:
  if not box is Dictionary or not box.get("p") is Array or box.p.size()!=3 or not valid_slots(box.get("stock"),40,"drop"): return false
  for x in box.p:
   if not (x is int or x is float) or not is_finite(x): return false
 return true
