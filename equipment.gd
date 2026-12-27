extends RefCounted

# Slot order is independent of the number of craftable items in each slot.
const WORN=["Head","Body","Legs","Boots","Cape","Pack"]
const HANDS=["Main hand","Off hand","Ammo"]
const SUIT=["Visor","Cutter mod","Relay"]
const SLOT={"cutter_mk2":"Cutter mod","scanner_mk2":"Visor","hide_vest":"Body",
 "hide_cloak":"Cape","field_pack":"Pack","shell_guard":"Off hand",
 "canopy_bow":"Main hand","alloy_spear":"Main hand","cinder_hatchet":"Main hand","breaker_maul":"Main hand",
 "spear":"Main hand","sling":"Main hand","grader":"Main hand"}
const TWO_HANDED=["sling","grader","canopy_bow","breaker_maul"]
const AMMO={"sling":"stone","canopy_bow":"arrow"}
const STATS={
 "canopy_bow":{"Damage":32,"Stamina cost":7,"Attack delay":.48},
 "alloy_spear":{"Damage":28,"Stamina cost":8,"Attack delay":.62},
 "cinder_hatchet":{"Damage":22,"Stamina cost":5,"Attack delay":.4},
 "breaker_maul":{"Damage":55,"Stamina cost":16,"Attack delay":1.1},
 "hide_vest":{"Damage reduction":20,"Cold protection":25},
 "hide_cloak":{"Cold protection":40},
 "scanner_mk2":{"Scan range":55},
 "field_pack":{"Pack slots":56,"Carry limit":400},
 "cutter_mk2":{"Gather speed":2,"Bonus yield":2},
 "shell_guard":{"Block strength":90,"Block cost":5},
 "grader":{"Stamina cost":preload("res://grader.gd").STAMINA_COST},
 "spear":{"Damage":15,"Stamina cost":6,"Attack delay":.6},
 "sling":{"Damage":10,"Stamina cost":0,"Attack delay":.9},
}
# Values on an unmodified suit, used when comparing against an empty slot.
const BASE={"Scan range":32,"Pack slots":40,"Carry limit":300,"Gather speed":1,
 "Block strength":75,"Block cost":10}
const UNITS={"Damage reduction":"%","Cold protection":"%","Block strength":"%",
 "Scan range":" m","Carry limit":" kg","Weight":" kg","Gather speed":"x","Attack delay":" s"}
const LOWER=["Weight","Block cost","Stamina cost","Attack delay"]

static func slot(id):
 if id=="cutter": return "Main hand"
 if id=="relay": return "Relay"
 return SLOT.get(id,"")

static func compare(inv,current,candidate):
 var a=STATS.get(current,{})
 var b=STATS.get(candidate,{})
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
