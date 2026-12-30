extends RefCounted

# Slot order is independent of the number of craftable items in each slot.
const WORN=["Head","Body","Legs","Boots","Cape","Pack"]
const HANDS=["Main hand","Off hand","Ammo"]
const SUIT=["Visor","Cutter mod","Relay"]
const SLOT={
 "scout_hood":"Head","scout_vest":"Body","scout_legs":"Legs","scout_boots":"Boots","canopy_buckler":"Off hand",
 "amber_helm":"Head","amber_plate":"Body","amber_legs":"Legs","amber_boots":"Boots","amber_shield":"Off hand",
 "dune_hood":"Head","dune_vest":"Body","dune_legs":"Legs","dune_boots":"Boots",
 "tile_helm":"Head","tile_plate":"Body","tile_legs":"Legs","tile_boots":"Boots","mirror_shield":"Off hand",
 "cutter_mk2":"Cutter mod","scanner_mk2":"Visor","hide_vest":"Body",
 "hide_cloak":"Cape","field_pack":"Pack","hushcap_pack":"Pack","shell_guard":"Off hand",
 "canopy_bow":"Main hand","alloy_spear":"Main hand","cinder_hatchet":"Main hand","breaker_maul":"Main hand","mothers_thorn":"Main hand",
 "iron_spear":"Main hand","iron_cleaver":"Main hand","iron_maul":"Main hand","bolt_thrower":"Main hand",
 "spear":"Main hand","sling":"Main hand","capwood_sling":"Main hand","grader":"Main hand"}
# The bowstring, the crossbow and the maul swing need a completely bare off arm.
const CLEAR_ARM=["canopy_bow","breaker_maul","mothers_thorn","iron_maul","bolt_thrower"]
const TWO_HANDED=["sling","capwood_sling","grader","canopy_bow","breaker_maul","mothers_thorn","iron_maul","bolt_thrower"]
# "arrow" is the alloy stack in existing saves.
# Damage by the level of the bow that shoots them.
const ARROWS={"wooden_arrow":{"label":"Wooden","min":[6,8,10],"max":[17,22,27]},"arrow":{"label":"Alloy","min":[9,12,15],"max":[25,32,39]}}
# Weapons that shoot one thing only, and what
const LOADS={"sling":"stone","capwood_sling":"stone","bolt_thrower":"iron_bolt"}
const TOP=3
# What each level changes; everything else about an item stays as STATS has it.
# The first level of a new area sits between the second and third of the area before,
# and its second beats the old third, so time spent in one area makes the next one easier to start.
const LEVELS={
 "spear":{"Damage":[15,20,25]},"sling":{"Damage":[10,13,16]},
 "alloy_spear":{"Damage":[22,29,36]},"capwood_sling":{"Damage":[14,18,22]},
 "cinder_hatchet":{"Damage":[17,22,27]},"breaker_maul":{"Damage":[43,55,67]},
 "canopy_bow":{"Damage":ARROWS.arrow.max},"mothers_thorn":{"Damage":[26,34,42]},
 "iron_spear":{"Damage":[32,41,50]},"iron_cleaver":{"Damage":[24,31,38]},
 "iron_maul":{"Damage":[61,77,93]},"bolt_thrower":{"Damage":[60,75,90]},
 "hide_vest":{"Armor":[5,7,9]},"hide_cloak":{"Cold protection":[40,50,60]},
 "scout_hood":{"Armor":[1,2,3]},"scout_vest":{"Armor":[8,10,12]},"scout_legs":{"Armor":[2,3,4]},"scout_boots":{"Armor":[1,2,3]},
 "amber_helm":{"Armor":[2,3,4]},"amber_plate":{"Armor":[8,11,14]},"amber_legs":{"Armor":[2,3,4]},"amber_boots":{"Armor":[1,2,3]},
 "dune_hood":{"Armor":[2,3,4]},"dune_vest":{"Armor":[11,14,17]},"dune_legs":{"Armor":[4,5,6]},"dune_boots":{"Armor":[2,4,5]},
 "tile_helm":{"Armor":[4,5,6]},"tile_plate":{"Armor":[12,15,18]},"tile_legs":{"Armor":[4,5,6]},"tile_boots":{"Armor":[3,4,5]},
 "mirror_shield":{"Armor":[1,2,3],"Block strength":[93,94,95],"Block cost":[5,4,3]},
 "shell_guard":{"Block strength":[90,91,92],"Block cost":[5,4,3]},
 "canopy_buckler":{"Block strength":[85,86,87],"Block cost":[4,3,2]},
 "amber_shield":{"Armor":[1,2,3],"Block strength":[95,96,97],"Block cost":[6,5,4]}}
const STATS={
 "scout_hood":{"Armor":1,"Spore resistance":20},
 "scout_vest":{"Armor":8,"Spore resistance":15},
 "scout_legs":{"Armor":2,"Spore resistance":10},
 "scout_boots":{"Armor":1,"Spore resistance":5},
 "canopy_buckler":{"Armor":1,"Block strength":85,"Block cost":4,"Parry window":0.4},
 "amber_helm":{"Armor":2,"Knockback resist":3},
 "amber_plate":{"Armor":8,"Knockback resist":8},
 "amber_legs":{"Armor":2,"Knockback resist":6},
 "amber_boots":{"Armor":1,"Knockback resist":8},
 "amber_shield":{"Armor":1,"Block strength":95,"Block cost":6,"Parry window":0.25},
 # Heat builds this much slower, and under tile, faster
 "dune_hood":{"Armor":2,"Heat resistance":20},
 "dune_vest":{"Armor":11,"Heat resistance":15},
 "dune_legs":{"Armor":4,"Heat resistance":10},
 "dune_boots":{"Armor":2,"Heat resistance":5},
 "tile_helm":{"Armor":4,"Knockback resist":3,"Lightning resistance":8,"Heat resistance":-5},
 "tile_plate":{"Armor":12,"Knockback resist":8,"Lightning resistance":16,"Heat resistance":-10},
 "tile_legs":{"Armor":4,"Knockback resist":6,"Lightning resistance":8,"Heat resistance":-6},
 "tile_boots":{"Armor":3,"Knockback resist":8,"Lightning resistance":8,"Heat resistance":-4},
 # Whatever it parries is dazzled, and stays open this much longer
 "mirror_shield":{"Armor":1,"Block strength":93,"Block cost":5,"Parry window":.32,"Dazzle":1.},
 "canopy_bow":{"Damage":ARROWS.arrow.max[0],"Stamina cost":7,"Attack delay":.48},
 "alloy_spear":{"Damage":22,"Stamina cost":8,"Attack delay":.62},
 "cinder_hatchet":{"Damage":17,"Stamina cost":5,"Attack delay":.4},
 "breaker_maul":{"Damage":43,"Stamina cost":16,"Attack delay":1.1},
 "mothers_thorn":{"Damage":26,"Stamina cost":12,"Attack delay":.85},
 "iron_spear":{"Damage":32,"Stamina cost":8,"Attack delay":.62},
 "iron_cleaver":{"Damage":24,"Stamina cost":5,"Attack delay":.4},
 "iron_maul":{"Damage":61,"Stamina cost":18,"Attack delay":1.1},
 "bolt_thrower":{"Damage":60,"Stamina cost":8,"Attack delay":2.2},
 "hide_vest":{"Armor":5,"Cold protection":25},
 "hide_cloak":{"Cold protection":40},
 "scanner_mk2":{"Scan range":55},
 "field_pack":{"Pack slots":40,"Carry limit":400},
 "hushcap_pack":{"Pack slots":56,"Carry limit":500},
 "cutter_mk2":{"Gather speed":2,"Bonus yield":2},
 "shell_guard":{"Block strength":90,"Block cost":5,"Parry window":.25},
 "grader":{"Stamina cost":preload("res://grader.gd").STAMINA_COST},
 "spear":{"Damage":15,"Stamina cost":6,"Attack delay":.6},
 "sling":{"Damage":10,"Stamina cost":0,"Attack delay":.9},
 "capwood_sling":{"Damage":14,"Stamina cost":0,"Attack delay":.9},
}
# Values on an unmodified suit, used when comparing against an empty slot.
const BASE={"Scan range":32,"Pack slots":24,"Carry limit":300,"Gather speed":1,
 "Block strength":75,"Block cost":10,"Parry window":.25}
const UNITS={"Parry window":" s","Spore resistance":"%","Knockback resist":"%","Cold protection":"%","Block strength":"%","Heat resistance":"%","Lightning resistance":"%","Dazzle":" s",
 "Scan range":" m","Carry limit":" kg","Weight":" kg","Gather speed":"x","Attack delay":" s"}
const LOWER=["Weight","Block cost","Stamina cost","Attack delay"]

# Armor is points, and this is the share of a hit they stop: one percent each up to SOFT, then less and
# less, never reaching CEILING. It starts small because ten biomes have to fit. A Hide Vest is 5, a full
# Amberguard set 14 to 28, and growing at that pace a full set in the tenth biome stops a little under 60%.
const SOFT=45.
const CEILING=70.
const EASE=55.
static func protection(points):
 if points<=SOFT: return roundi(points)
 var over=points-SOFT
 return mini(int(CEILING)-1,roundi(SOFT+(CEILING-SOFT)*over/(over+EASE)))

static func bonus(inv,key):
 var total=0
 for part in ["Head","Body","Legs","Boots","Off hand"]:
  var id=inv.worn(part)
  if id!="": total+=stat(id,key,inv.level(id),0)
 return total

static func slot(id):
 if id=="cutter": return "Main hand"
 if id=="relay": return "Relay"
 return SLOT.get(id,"")

# One number, and all of them, at a given level
static func stat(id,key,level,missing=null):
 var steps=LEVELS.get(id,{}).get(key)
 return steps[level-1] if steps else STATS.get(id,{}).get(key,missing)

static func stats(id,level):
 var row=STATS.get(id,{}).duplicate()
 for key in LEVELS.get(id,{}): row[key]=LEVELS[id][key][level-1]
 return row

static func rating(inv,id):
 var row=stats(id,inv.level(id))
 if id=="canopy_bow": row.Damage=ARROWS[inv.arrow_type()].max[inv.level(id)-1]
 return row

# What going up a level does: name, before, after
static func gains(id,level):
 if id=="canopy_bow":
  var rows=[]
  for a in ARROWS: rows.append([ARROWS[a].label+" arrows",ARROWS[a].max[level-1],ARROWS[a].max[level]])
  return rows
 return LEVELS[id].keys().map(func(key): return [key,LEVELS[id][key][level-1],LEVELS[id][key][level]])

# The whole recipe makes it, half of it again (rounded up) is level 2, and all of it again level 3
static func price(n,level): return ceili(n*.5) if level==2 else n

static func compare(inv,current,candidate):
 var a=rating(inv,current)
 var b=rating(inv,candidate)
 var result=[]
 for key in b.merged(a):
  # A tool has no attack interval or combat damage rating.
  if key in ["Attack delay","Damage"] and (not a.has(key) or not b.has(key)):
   result.append([key,a.get(key),b.get(key)])
   continue
  var base=BASE.get(key,0)
  result.append([key,a.get(key,base),b.get(key,base)])
 result.append(["Weight",inv.defs[current].kg if current!="" else 0.,inv.defs[candidate].kg])
 return result

static func value(key,amount):
 if amount==null: return "–"
 return str(snappedf(amount,.01)).trim_suffix(".0")+UNITS.get(key,"")
