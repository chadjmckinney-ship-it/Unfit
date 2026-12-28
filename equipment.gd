extends RefCounted

# Slot order is independent of the number of craftable items in each slot.
const WORN=["Head","Body","Legs","Boots","Cape","Pack"]
const HANDS=["Main hand","Off hand","Ammo"]
const SUIT=["Visor","Cutter mod","Relay"]
const SLOT={
 "scout_hood":"Head","scout_vest":"Body","scout_legs":"Legs","scout_boots":"Boots","canopy_buckler":"Off hand",
 "amber_helm":"Head","amber_plate":"Body","amber_legs":"Legs","amber_boots":"Boots","amber_shield":"Off hand",
 "cutter_mk2":"Cutter mod","scanner_mk2":"Visor","hide_vest":"Body",
 "hide_cloak":"Cape","field_pack":"Pack","hushcap_pack":"Pack","shell_guard":"Off hand",
 "canopy_bow":"Main hand","alloy_spear":"Main hand","cinder_hatchet":"Main hand","breaker_maul":"Main hand","mothers_thorn":"Main hand",
 "spear":"Main hand","sling":"Main hand","grader":"Main hand"}
# The bowstring and the maul swing need a completely bare off arm.
const CLEAR_ARM=["canopy_bow","breaker_maul","mothers_thorn"]
const TWO_HANDED=["sling","grader","canopy_bow","breaker_maul","mothers_thorn"]
# "arrow" is the alloy stack in existing saves.
const ARROWS={"wooden_arrow":{"label":"Wooden","min":8,"max":22},"arrow":{"label":"Alloy","min":12,"max":32}}
const STATS={
 "scout_hood":{"Damage reduction":3,"Spore resistance":20},
 "scout_vest":{"Damage reduction":20,"Spore resistance":15},
 "scout_legs":{"Damage reduction":5,"Spore resistance":10},
 "scout_boots":{"Damage reduction":2,"Spore resistance":5},
 "canopy_buckler":{"Damage reduction":2,"Block strength":85,"Block cost":4,"Parry window":0.4},
 "amber_helm":{"Damage reduction":5,"Knockback resist":3},
 "amber_plate":{"Damage reduction":25,"Knockback resist":8},
 "amber_legs":{"Damage reduction":8,"Knockback resist":6},
 "amber_boots":{"Damage reduction":4,"Knockback resist":8},
 "amber_shield":{"Damage reduction":4,"Block strength":95,"Block cost":6,"Parry window":0.25},
 "canopy_bow":{"Damage":ARROWS.arrow.max,"Stamina cost":7,"Attack delay":.48},
 "alloy_spear":{"Damage":28,"Stamina cost":8,"Attack delay":.62},
 "cinder_hatchet":{"Damage":22,"Stamina cost":5,"Attack delay":.4},
 "breaker_maul":{"Damage":55,"Stamina cost":16,"Attack delay":1.1},
 "mothers_thorn":{"Damage":26,"Stamina cost":12,"Attack delay":.85},
 "hide_vest":{"Damage reduction":20,"Cold protection":25},
 "hide_cloak":{"Cold protection":40},
 "scanner_mk2":{"Scan range":55},
 "field_pack":{"Pack slots":40,"Carry limit":400},
 "hushcap_pack":{"Pack slots":56,"Carry limit":500},
 "cutter_mk2":{"Gather speed":2,"Bonus yield":2},
 "shell_guard":{"Block strength":90,"Block cost":5,"Parry window":.25},
 "grader":{"Stamina cost":preload("res://grader.gd").STAMINA_COST},
 "spear":{"Damage":15,"Stamina cost":6,"Attack delay":.6},
 "sling":{"Damage":10,"Stamina cost":0,"Attack delay":.9},
}
# Values on an unmodified suit, used when comparing against an empty slot.
const BASE={"Scan range":32,"Pack slots":24,"Carry limit":300,"Gather speed":1,
 "Block strength":75,"Block cost":10,"Parry window":.25}
const UNITS={"Parry window":" s","Spore resistance":"%","Knockback resist":"%","Damage reduction":"%","Cold protection":"%","Block strength":"%",
 "Scan range":" m","Carry limit":" kg","Weight":" kg","Gather speed":"x","Attack delay":" s"}
const LOWER=["Weight","Block cost","Stamina cost","Attack delay"]

# Only worn pieces contribute, including mixed sets. Above 50 points
# each additional point buys less protection, with a hard ceiling at 80%.
static func protection(points):
 if points<=50: return points
 return mini(80,50+roundi(30.*(points-50)/(points-20.)))

static func bonus(inv,key):
 var total=0
 for part in ["Head","Body","Legs","Boots","Off hand"]:
  var id=inv.worn(part)
  if id!="": total+=STATS[id].get(key,0)
 return total

static func slot(id):
 if id=="cutter": return "Main hand"
 if id=="relay": return "Relay"
 return SLOT.get(id,"")

static func rating(inv,id):
 if id=="canopy_bow": return STATS.canopy_bow.merged({"Damage":ARROWS[inv.arrow_type()].max},true)
 return STATS.get(id,{})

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
