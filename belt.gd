extends RefCounted
# What you eat, drink and heal with, kept apart from the number keys so a fight never needs a menu.
# Two foods and a drink all go down on one key. A bandage has a key, and so does a health drink.
const NAMES=["Food","Food","Drink","Bandage","Health drink"]
const MEAL=3
const WRAP=3
const FLASK=4
const KEYS=[KEY_Z,KEY_Z,KEY_Z,KEY_C,KEY_T]
func label(i): return g.bindings.label(["meal","meal","meal","wrap","drink"][i])
# Z leaves alone anything with more than this much of its time still to run
const FRESH=.5
var g
var slots=["","","","",""]

func setup(game): g=game
func reset(): slots=["","","","",""]

func accepts(i,id):
 var d=g.food.def(id)
 if d.is_empty() or g.food.is_ingredient(id): return false
 if d.get("cures",false): return i==FLASK
 if d.has("heals"): return i==(WRAP if d.wrap>0. else FLASK)
 return i==2 if g.food.is_drink(id) else i<2

# Where it would go without being told: an empty slot, or the last one that takes it
func place(id):
 var last=-1
 for i in slots.size():
  if not accepts(i,id): continue
  last=i
  if slots[i]=="": return i
 return last

func assign(i,id):
 if i<0 or i>=slots.size() or (id!="" and not accepts(i,id)): return false
 var before=slots.find(id) if id!="" else -1
 if before>=0: slots[before]=slots[i]
 slots[i]=id
 return true

# Fills an empty slot, and never turns anything out of a full one
func offer(id):
 if id in slots: return
 var i=place(id)
 if i>=0 and slots[i]=="": slots[i]=id

func key(id):
 var i=slots.find(id)
 return label(i) if i>=0 else ""

# An empty healing slot still finds what you are carrying. The cure is never used up by accident.
func at(i):
 if slots[i]!="" or i<MEAL: return slots[i]
 for d in g.food.FOODS:
  if d.has("heals") and accepts(i,d.id) and g.food.pantry[d.id]>0: return d.id
 return ""

# The food to give up for a new one: not one you keep here if it can be helped, then the one nearly gone
func give_way(id):
 var eaten=g.food.active
 var pick=-1
 for i in eaten.size():
  if eaten[i].id==id: return i
  if pick<0: pick=i
  else:
   var kept=eaten[i].id in slots
   var best=eaten[pick].id in slots
   if (best and not kept) or (best==kept and eaten[i].left<eaten[pick].left): pick=i
 return pick

func running(id):
 for i in g.food.SLOTS+1:
  var m=g.food.serving(i)
  if m and m.id==id: return m.left/g.food.lasts(g.food.def(id))
 return 0.

func said(text):
 g.say(text,2.5,"SUIT   /   PACK")
 return false

# One key for the whole meal
func meal():
 var had=[]
 var out=[]
 var ate=[]
 var line=""
 if slots.slice(0,MEAL).all(func(id): return id==""): return said("No food set. Drag some to your quick slots in the pack.")
 for i in [2,0,1]:
  var id=slots[i]
  if id=="" or running(id)>FRESH: continue
  var title=g.inventory.defs[id].name
  if g.food.pantry[id]<1: out.append(title.to_lower())
  elif g.eat_food(g.food.def(id),-1,give_way(id) if i<2 and g.food.active.size()>=g.food.SLOTS else -1,true):
   had.append(title)
   ate.append(id)
 if had.is_empty(): return said("Out of %s."%" and ".join(out) if out else "Still full.")
 # What MARA makes of it waits for a meal with nothing missing
 if out.is_empty():
  for id in ate:
   if line=="": line=g.food.first_line(id)
 if line!="": g.say(line,7.)
 else: said("Had  /  "+"  +  ".join(had)+("   /   Out of "+" and ".join(out) if out else ""))
 g.save_game()
 return true

func heal(i):
 var id=at(i)
 if id=="": return said("No bandages. Make some at a workbench." if i==WRAP else "No health drinks. Brew some at an Outpost stove.")
 if g.food.pantry[id]<1: return said("Out of %s."%{"bandage":"bandages","health_drink":"health drinks"}.get(id,g.inventory.defs[id].name.to_lower()))
 return g.eat_food(g.food.def(id))

func press(code):
 if code==KEY_Z: return meal()
 return heal(KEYS.find(code))

# A click on one slot in the pack uses just that one
func use(i):
 if i>=MEAL: return heal(i)
 var id=slots[i]
 if id=="": return false
 if g.food.pantry[id]<1: return said("Out of %s."%g.inventory.defs[id].name.to_lower())
 return g.eat_food(g.food.def(id),-1,give_way(id) if i<2 and g.food.active.size()>=g.food.SLOTS else -1)

func serialize(): return slots
func deserialize(d):
 reset()
 if d is Array and d.size()==slots.size():
  for i in slots.size():
   if d[i] is String and d[i]!="" and accepts(i,d[i]) and d[i] not in slots: slots[i]=d[i]
  return
 # Saved before there were any: start with what was on the number keys, which keep theirs
 for id in g.inventory.hotbar:
  if id!="" and not g.food.def(id).get("cures",false): offer(id)
