extends Node3D
# Ingredients, cooking, active meals and the plants they come from.
# Plants keep their own list and random seed so the saved world.nodes order never shifts.

const BASE_STAMINA=75.
const SLOTS=2
const RAW=5.*60.
const COOKED=15.*60.
const PREPARED=20.*60.
const DRINK=10.*60.
const COLD_CAP=.6
const LAST_COFFEE="That was the last coffee on this planet. I've recorded the date for historical purposes."

const BASIC=["roast","seared","ribs"]
const RECIPES={"heater":BASIC,"outpost_range":BASIC+["stew","broth","mash","ember_tea"]}

# Raw ingredients retain their old effects for timers already running in older saves.
# "tag" picks MARA's first-taste line.
const FOODS=[
 {"id":"capfruit","name":"Capfruit","short":"FRUIT","need":{},"stamina":15,"recovery":0.,"cold":0.,"secs":RAW,"tag":"capfruit"},
 {"id":"reed_heart","name":"Reed heart","short":"HEART","raw":true,"need":{},"stamina":10,"recovery":0.,"cold":0.,"secs":RAW,"tag":""},
 {"id":"emberroot","name":"Emberroot","short":"EMBER","raw":true,"need":{},"stamina":0,"recovery":0.,"cold":.15,"secs":RAW,"tag":"emberroot"},
 {"id":"roast","name":"Roast capfruit","short":"ROAST","need":{"capfruit":2},"health":10,"stamina":35,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"capfruit"},
 {"id":"broth","name":"Reed broth","short":"BROTH","need":{"reed_heart":2},"health":10,"stamina":20,"recovery":.25,"cold":0.,"secs":COOKED,"tag":""},
 {"id":"mash","name":"Emberroot mash","short":"MASH","need":{"emberroot":2},"stamina":0,"recovery":0.,"cold":.35,"secs":COOKED,"tag":"emberroot"},
 {"id":"stew","name":"Deathworld stew","short":"STEW","need":{"capfruit":1,"reed_heart":1,"emberroot":1},"health":25,"stamina":30,"recovery":.15,"cold":.2,"secs":PREPARED,"tag":""},
 {"id":"coffee","name":"Coffee","short":"COFFEE","drink":true,"need":{},"stamina":15,"recovery":1.,"cold":0.,"secs":DRINK,"tag":"coffee"},
 {"id":"juice","name":"Capfruit juice","short":"JUICE","drink":true,"press":true,"need":{"capfruit":2},"stamina":35,"recovery":.25,"cold":0.,"secs":DRINK,"tag":""},
 {"id":"seared","name":"Seared haunch","short":"SEARED","need":{"haunch":1},"stamina":0,"health":40,"recovery":0.,"cold":0.,"secs":COOKED,"tag":""},
 {"id":"ribs","name":"Ember ribs","short":"RIBS","need":{"haunch":1,"emberroot":1},"stamina":0,"health":25,"recovery":0.,"cold":.15,"secs":PREPARED,"tag":"emberroot"},
 {"id":"ember_tea","name":"Emberroot tea","short":"TEA","drink":true,"need":{"emberroot":1,"capfruit":1},"stamina":20,"recovery":0.,"cold":.2,"secs":DRINK,"tag":""}]
# Carried but never eaten as they are
const PARTS={"haunch":"haunch"}
const FIRST={
 "capfruit":"That compound is lethal to eleven registered species. You’ve gone back for seconds.",
 "emberroot":"It is chemically identical to an industrial irritant. You’re calling it spicy.",
 "coffee":"You are voluntarily drinking a plant’s nerve agent. Because it’s morning."}
# Plant types carry on from world.nodes types 0-2 so the scanner can list both.
const KINDS={3:{"food":"capfruit","label":"Capfruit","tint":"ffd489","days":1},
 4:{"food":"emberroot","label":"Emberroot","tint":"ff7a45","days":2},
 5:{"food":"coffee","label":"Coffee tins","tint":"e3d4b1","days":0}}

var world
var inventory
var plants=[]
var pantry={}
var active=[] # {id, left}
var drinks={} # At most one entry. Retain the original save format.
var picked={} # plant index -> day it was gathered
var seen={}
var rng=RandomNumberGenerator.new()

func setup(basin):
 world=basin
 for d in FOODS: pantry[d.id]=0
 for k in PARTS: pantry[k]=0
 rng.seed=world.layout.stream(40417)
 for h in world.harvestables:
  if world.layout.key!="" and plants.size()>=51: break
  if h.kind=="tree": plant_by_tree(h)
 if world.layout.key!="" and plants.size()<51:
  # Trees near the scatter boundary can miss a fruit on the first pass.
  for h in world.harvestables:
   if plants.size()>=51: break
   if h.kind=="tree": plant_by_tree(h)
 var wreck=Vector3(-5.9,0,-4.9)
 for i in 2: scatter(4,1,wreck,3.5,8.)
 scatter(5,3,wreck,3.5,8.)
 for i in 12: scatter(4,2,Vector3.ZERO,18.,34.,true)

func def(id) -> Dictionary:
 for d in FOODS:
  if d.id==id: return d
 return {}
func is_ingredient(id):
 return PARTS.has(id) or def(id).get("raw",false)

func cooked(station):
 var recipes=[]
 for id in RECIPES.get(station,[]): recipes.append(def(id))
 return recipes

func is_drink(id):
 return def(id).get("drink",false)

func press_juice(slot):
 var d=def("juice")
 if not inventory or pantry.capfruit<d.need.capfruit: return false
 return inventory.pay(d.need,d.id,1,true,slot)

func free_spot(p):
 if Vector2(p.x,p.z).length()>35. or not world.clear_at(p,.4): return false
 for n in world.nodes+plants:
  if n.root.position.distance_to(p)<1.7: return false
 return true

func plant_by_tree(h):
 var start=rng.randf()*TAU
 for i in 12:
  var off=Vector3(.52*h.scale+1.,0,0).rotated(Vector3.UP,start+i*TAU/12.)
  var p=world.ground(h.pos.x+off.x,h.pos.z+off.z)
  if free_spot(p):
   add_plant(3,2,p,h.id)
   return

func scatter(type,amount,center,near,far,by_rock=false):
 for i in 600:
  var off=Vector3(rng.randf_range(near,far),0,0).rotated(Vector3.UP,rng.randf()*TAU)
  var p=world.ground(center.x+off.x,center.z+off.z)
  if not free_spot(p): continue
  if by_rock and not world.harvestables.any(func(h): return h.kind=="rock" and h.pos.distance_to(p)<3.2): continue
  add_plant(type,amount,p,-1)
  return

func add_plant(type,amount,p,tree):
 var g=world.group(self,p)
 g.rotation.y=rng.randf()*TAU
 var tone=KINDS[type].tint
 if type==3:
  for i in 3:
   var v=Vector3(.2,.16,0).rotated(Vector3.UP,i*TAU/3.)
   world.orb(g,v,Vector3(.3,.36,.3),"e8902c",.3)
   world.rod(g,v+Vector3.UP*.12,v+Vector3(.03,.34,0),.02,"df707f",.26)
 elif type==4:
  for i in 6:
   var root=world.group(g,Vector3.ZERO)
   root.rotation.y=i*TAU/6.
   root.rotation.z=-.55
   world.taper(root,Vector3(0,.3,0),.02,.09,.62,"8c3327",.25,5)
   world.orb(root,Vector3(0,.62,0),Vector3(.11,.17,.11),tone,1.9)
 else:
  for v in [Vector3(-.17,.15,0),Vector3(.17,.15,.04),Vector3(0,.45,.02)]:
   world.taper(g,v,.15,.15,.29,"5b3a2a",0.,10)
   world.taper(g,v,.155,.155,.12,tone,.25,10)
 var marker=world.group(g,Vector3.UP*1.05)
 for i in 4:
  var v=Vector3(0,.09,0).rotated(Vector3.FORWARD,i*PI/2)
  world.rod(marker,v,v.rotated(Vector3.FORWARD,PI/2),.015,tone,2.)
 plants.append({"root":g,"type":type,"marker":marker,"taken":false,"plant":plants.size(),"tree":tree,"amount":amount})

# A plant is gone while regrowing, and for good once its tree is felled.
func refresh(day_num):
 for p in plants:
  var gone=p.tree>=0 and world.harvestables[p.tree].taken
  if picked.has(p.plant):
   var days=KINDS[p.type].days
   if days>0 and day_num>=picked[p.plant]+days: picked.erase(p.plant)
   else: gone=true
  p.taken=gone
  p.root.visible=not gone

func gather(p,day_num):
 picked[p.plant]=day_num
 pantry[KINDS[p.type].food]+=p.amount
 refresh(day_num)

func available(id):
 return inventory.ingredient(id) if inventory else pantry[id]

func servings(d,station):
 if d.get("id","") not in RECIPES.get(station,[]): return 0
 var count=-1
 for k in d.need:
  var portion=int(available(k)/d.need[k])
  count=portion if count<0 else mini(count,portion)
 return maxi(0,count)

func can_cook(d,station):
 return servings(d,station)>0

func cook(d,station,count=1):
 if count<1 or count>servings(d,station): return false
 if inventory:
  var needs={}
  for id in d.need: needs[id]=d.need[id]*count
  return inventory.pay(needs,d.id,count)
 for k in d.need: pantry[k]-=d.need[k]*count
 pantry[d.id]+=count
 return true

# The HUD, Character tab and swap prompt all read the same two foods and drink.
func serving(index):
 if index==SLOTS:
  if drinks.is_empty(): return null
  var id=drinks.keys()[0]
  return {"id":id,"left":drinks[id]}
 return active[index] if index>=0 and index<active.size() else null

func eat(id,replace_index=-1):
 var d=def(id)
 if d.is_empty() or is_ingredient(id) or pantry.get(id,0)<1: return "none"
 if is_drink(id):
  drinks={id:d.secs}
 else:
  var current=active.find_custom(func(m): return m.id==id)
  var serving_data={"id":id,"left":d.secs}
  if current>=0: active[current]=serving_data
  elif replace_index>=0 and replace_index<active.size(): active[replace_index]=serving_data
  elif active.size()<SLOTS: active.append(serving_data)
  else: return "full"
 pantry[id]-=1
 return "ok"
func first_line(id):
 if id=="coffee" and pantry.coffee==0 and not seen.has("last_coffee"):
  var remaining=plants.any(func(p): return p.type==5 and not p.taken)
  if not remaining and inventory and not inventory.stored_anywhere(id):
   seen.last_coffee=true
   return LAST_COFFEE
 var tag=def(id).tag
 if tag=="" or seen.has(tag): return ""
 seen[tag]=true
 return FIRST[tag]

func tick(dt):
 for id in drinks.keys():
  drinks[id]-=dt
  if drinks[id]<=0.: drinks.erase(id)
 for m in active: m.left-=dt
 active=active.filter(func(m): return m.left>0.)

func total(stat):
 var t=0.
 for m in active: t+=def(m.id).get(stat,0)
 for id in drinks: t+=def(id).get(stat,0)
 return t
func max_stamina(): return BASE_STAMINA+total("stamina")
func recovery(): return 1.+total("recovery")
func cold_resist(): return min(COLD_CAP,total("cold"))

func effect_text(d):
 var out=[]
 if d.get("health",0)>0: out.append("+%d health"%d.health)
 if d.stamina>0: out.append("+%d stamina"%d.stamina)
 if d.recovery>0.: out.append("+%d%% recovery"%roundi(d.recovery*100))
 if d.cold>0.: out.append("%d%% cold resist"%roundi(d.cold*100))
 return ", ".join(out)+"  /  %d min"%roundi(d.secs/60.)
func need_text(d):
 var out=[]
 for k in d.need: out.append("%d %s"%[d.need[k],PARTS[k] if PARTS.has(k) else def(k).name.to_lower()])
 return ", ".join(out)

func serialize():
 var p={}
 for k in picked: p[str(k)]=picked[k]
 return {"pantry":pantry,"active":active,"drinks":drinks,"picked":p,"seen":seen}
func deserialize(data,day_num):
 active=[]
 picked={}
 seen={}
 drinks={}
 for d in FOODS: pantry[d.id]=0
 for k in PARTS: pantry[k]=0
 if data is Dictionary:
  for k in data.get("pantry",{}):
   if pantry.has(k): pantry[k]=int(data.pantry[k])
  for m in data.get("active",[]):
   if def(m.id) and not is_drink(m.id) and m.left>0.:
    active.append({"id":str(m.id),"left":float(m.left)})
  # Old saves allowed three foods. Keep the two with most time left.
  if active.size()>SLOTS:
   active.sort_custom(func(a,b): return a.left>b.left)
   active.resize(SLOTS)
  for k in data.get("picked",{}): picked[int(k)]=int(data.picked[k])
  for k in data.get("seen",{}): seen[k]=true
  if data.get("coffee_left",0.)>0.: drinks.coffee=float(data.coffee_left)
  for id in data.get("drinks",{}):
   if not is_drink(id) or data.drinks[id]<=0.: continue
   # Preserve finite crash rations when an old save stacked juice and coffee.
   if drinks.is_empty() or id=="coffee" or (not drinks.has("coffee") and data.drinks[id]>serving(SLOTS).left):
    drinks={id:float(data.drinks[id])}
 refresh(day_num)
