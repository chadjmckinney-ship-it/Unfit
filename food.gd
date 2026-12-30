extends Node3D
# Ingredients, cooking, active meals and the plants they come from.
# Plants keep their own list and random seed so the saved world.nodes order never shifts.

const BASE_STAMINA=75.
const SLOTS=2
const RAW=5.*60.
const COOKED=15.*60.
const PREPARED=20.*60.
const DRINK=10.*60.
const CINDER_MEAL=25.*60.
const CINDER_DRINK=15.*60.
const COLD_CAP=.6
const LAST_COFFEE="That was the last coffee on this planet. I've recorded the date for historical purposes."

const BASIC=["roast","seared","ribs"]
const CINDERCAP=["cinder_steak","spore_ribs","glowcap_medley","stuffed_capfruit","hunter_stew","glowcap_nectar","spore_tonic","ember_rush"]
# One plain cut of each animal, over any heat. You see one once you have had some of the meat
const SEARS=["seared_grimmaw","seared_shardback","seared_cinderling","seared_lanternback","seared_ambermaw","seared_strider","seared_sicklefin","seared_saltbill","seared_glarewing"]
const FLATS=["salt_sicklefin","salt_ribs"]
# Not a meal: it takes up no plate and no cup, and does one thing
const CURE="antivenom"
const RECIPES={"heater":BASIC+[CURE]+SEARS,"outpost_range":BASIC+["stew","broth","mash","ember_tea"]+CINDERCAP+["health_drink",CURE]+FLATS+SEARS}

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
 {"id":"seared","name":"Seared Fleetling","short":"SEARED","need":{"haunch":1},"stamina":0,"health":40,"recovery":0.,"cold":0.,"secs":COOKED,"tag":""},
 {"id":"ribs","name":"Ember ribs","short":"RIBS","need":{"haunch":1,"emberroot":1},"stamina":0,"health":25,"recovery":0.,"cold":.15,"secs":PREPARED,"tag":"emberroot"},
 {"id":"seared_grimmaw","name":"Seared Grimmaw","short":"GRIMMA","need":{"grimmaw_meat":1},"stamina":0,"health":45,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"grimmaw"},
 {"id":"seared_shardback","name":"Seared Shardback","short":"SHARDB","need":{"shardback_meat":1},"stamina":20,"health":30,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"shardback"},
 {"id":"seared_cinderling","name":"Seared Cinderling","short":"CINDER","need":{"cinderling_meat":1},"stamina":0,"health":45,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"cinderling"},
 {"id":"seared_lanternback","name":"Seared Lanternback","short":"LANTER","need":{"lanternback_meat":1},"stamina":0,"health":48,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"lanternback"},
 {"id":"seared_ambermaw","name":"Seared Ambermaw","short":"AMBERM","need":{"ambermaw_meat":1},"stamina":0,"health":55,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"ambermaw"},
 {"id":"seared_strider","name":"Seared Strider","short":"STRIDE","need":{"strider_meat":1},"stamina":0,"health":60,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"strider"},
 {"id":"seared_sicklefin","name":"Seared Sicklefin","short":"SICKLE","need":{"sicklefin_meat":1},"stamina":0,"health":65,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"sicklefin"},
 {"id":"seared_saltbill","name":"Seared Saltbill","short":"SALTBI","need":{"saltbill_meat":1},"stamina":15,"health":52,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"saltbill"},
 {"id":"seared_glarewing","name":"Seared Glarewing","short":"GLAREW","need":{"glarewing_meat":1},"stamina":30,"health":45,"recovery":0.,"cold":0.,"secs":COOKED,"tag":"glarewing"},
 {"id":"salt_ribs","name":"Salt-crusted ribs","short":"SALTRB","need":{"saltbill_meat":2,"salt":2,"capfruit":2},"health":60,"stamina":45,"secs":CINDER_MEAL,"tag":"salt_ribs"},
 {"id":"salt_sicklefin","name":"Salt-baked Sicklefin","short":"SALTED","need":{"sicklefin_meat":2,"salt":3,"emberroot":1},"stamina":15,"health":85,"secs":CINDER_MEAL,"tag":"salted"},
 {"id":"ember_tea","name":"Emberroot tea","short":"TEA","drink":true,"need":{"emberroot":1,"capfruit":1},"stamina":20,"recovery":0.,"cold":.2,"secs":DRINK,"tag":""},
 {"id":"cinder_steak","name":"Cinder-seared steak","short":"STEAK","need":{"ambermaw_meat":2,"glowcap":2,"emberroot":1},"health":65,"stamina":10,"secs":CINDER_MEAL,"tag":"cinder_steak"},
 {"id":"spore_ribs","name":"Spore-crusted ribs","short":"CRUST","need":{"lanternback_meat":2,"spore_powder":2,"emberroot":1},"health":55,"stamina":20,"secs":CINDER_MEAL,"tag":"spice"},
 {"id":"glowcap_medley","name":"Glowcap medley","short":"MEDLEY","need":{"glowcap":3,"capfruit":2,"reed_heart":1},"health":15,"stamina":55,"secs":CINDER_MEAL,"tag":"glowcap"},
 {"id":"stuffed_capfruit","name":"Stuffed capfruit","short":"STUFF","need":{"capfruit":2,"glowcap":2,"emberroot":1},"health":10,"stamina":60,"secs":CINDER_MEAL,"tag":"glowcap"},
 {"id":"hunter_stew","name":"Hunter’s stew","short":"HUNTER","need":{"cinderling_meat":1,"glowcap":2,"spore_powder":1},"health":40,"stamina":40,"secs":CINDER_MEAL,"tag":"spice"},
 {"id":"glowcap_nectar","name":"Glowcap nectar","short":"NECTAR","drink":true,"need":{"glowcap":3,"capfruit":2},"stamina":50,"stamina_recovery":.30,"secs":CINDER_DRINK,"tag":"nectar"},
 {"id":"spore_tonic","name":"Spore tonic","short":"TONIC","drink":true,"need":{"spore_powder":2,"glowcap":1,"emberroot":1},"stamina":25,"spore_resist":.40,"secs":CINDER_DRINK,"tag":"tonic"},
 {"id":"breakwater_roast","name":"Breakwater Roast","short":"FEAST","need":{"lanternback_meat":6,"glowcap":8,"spore_powder":4},"health":80,"stamina":50,"secs":1800.,"tag":"feast"},
 {"id":"ember_rush","name":"Ember rush","short":"RUSH","drink":true,"need":{"emberroot":2,"capfruit":2,"spore_powder":1},"stamina":35,"stamina_recovery":.60,"secs":CINDER_DRINK,"tag":"rush"},
 {"id":CURE,"name":"Antivenom","short":"CURE","drink":true,"cures":true,"need":{"resin":3,"glowcap":2},"stamina":0,"secs":0.,"tag":""},
 # Neither of these is a meal either. "heals" is how much, "over" how many seconds it takes, "wrap" how long to put on, "wait" how long before another
 {"id":"bandage","name":"Bandage","short":"WRAP","need":{},"stamina":0,"secs":0.,"tag":"","heals":40.,"over":8.,"wrap":3.,"wait":60.,"stack":10},
 {"id":"health_drink","name":"Health drink","short":"HEAL","drink":true,"need":{"glowcap":3,"resin":2,"spore_powder":1},"stamina":0,"secs":0.,"tag":"","heals":60.,"over":0.,"wrap":0.,"wait":120.,"stack":5}]
# Carried but never eaten as they are: what each animal is made of. A Fleetling's is still called what all of it was once
const PARTS={"haunch":"Fleetling meat","grimmaw_meat":"Grimmaw meat","shardback_meat":"Shardback meat","strider_meat":"Strider meat","cinderling_meat":"Cinderling meat","lanternback_meat":"Lanternback meat","ambermaw_meat":"Ambermaw meat","sicklefin_meat":"Sicklefin meat","saltbill_meat":"Saltbill meat","glarewing_meat":"Glarewing meat"}
const MEAT={"fleetling":"haunch","grimmaw":"grimmaw_meat","shardback":"shardback_meat","strider":"strider_meat","cinderling":"cinderling_meat","lanternback":"lanternback_meat","ambermaw":"ambermaw_meat","sicklefin":"sicklefin_meat","saltbill":"saltbill_meat","glarewing":"glarewing_meat"}
const CUTS={"haunch":"Ember ribs need it, and so does a Grimmaw you mean to make friends with.","grimmaw_meat":"Dark and tough.","shardback_meat":"Pale and sweet, like shellfish.","strider_meat":"Long, lean muscle, all of it for running.",
 "cinderling_meat":"Small and hot. Hunter’s stew starts with it.","lanternback_meat":"Tender, and faintly lit. For Spore-crusted ribs and Breakwater Roast.","ambermaw_meat":"Heavy and rich, and it smells of resin. For a Cinder-seared steak.","sicklefin_meat":"White, firm and salty already. Bake it in more salt at a Salvaged Range.","saltbill_meat":"Dark, and brined from the inside. For Salt-crusted ribs.","glarewing_meat":"There is not much on it, and all of it is wing."}
const SEASONING="That substance is classified as a respiratory toxin. You’ve added it to the meat."
const FIRST={
 "feast":"Bodd called that a family roast. I told him you were eating alone. He started another one.",
 "spice":"You’re reaching for the shaker again. I’ll amend the incident report to read ‘season to taste.’",
 "cinder_steak":"Your steak is glowing. You’ve finally found a way to grill in the dark.",
 "glowcap":"You picked the brightest fungus in the forest. Apparently that means ‘ripe’ on Earth.",
 "nectar":"I can follow the drink all the way down. I wish I couldn’t.",
 "tonic":"You’ve swallowed the spores to help you breathe them. Somehow, it’s working.",
 "rush":"You asked if it tastes like coffee. It doesn’t. Your heart seems convinced, though.",
 "grimmaw":"You are eating the apex predator. I would like the record to show that it had the same plan.",
 "shardback":"You cracked open a rock and ate what was inside. I had not considered that there would be an inside.",
 "cinderling":"It came at you with four friends and an ambush. You came back with a side dish.",
 "lanternback":"It is still glowing. So are your teeth. I have dimmed the display.",
 "ambermaw":"Four tonnes of livestock, and you have asked whether there is any more.",
 "strider":"The survey lists that animal as terrain. You have described it as ‘a bit chewy.’",
 "sicklefin":"It spent its whole life waiting under the sand for something to walk past. I believe this is called irony, medium rare.",
 "saltbill":"It licked rocks for a living. You can taste the career.",
 "glarewing":"It came out of the sun to kill you, and now it’s lunch. Chew smugly.",
 "salt_ribs":"Salted ribs, off a salted bird, from a salt flat. Your kidneys have asked me to pass something on.",
 "salted":"You have baked an ambush predator in the ground it was hiding from. It smells wonderful. I am unsettled by both.",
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
 for id in RECIPES.get(station,[]):
  # Nobody plans for something they have never met
  if id==CURE and not (inventory and inventory.g.creatures.life.drape.met()): continue
  if not shown(def(id)): continue
  recipes.append(def(id))
 return recipes
# A plain cut of something is no use to you until you have had some of it. The rest tell you what to go looking for
func shown(d): return not (d.id in SEARS or d.id in FLATS) or d.need.keys().all(func(k): return not k in PARTS or seen.has(k) or available(k)>0)
# Off the bone and into your pack
func butchered(kind,n):
 var id=MEAT[kind]
 pantry[id]+=n
 seen[id]=true
 return "%s +%d"%[PARTS[id],n]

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

func ingredient_name(id):
 if id in PARTS: return PARTS[id]
 if inventory: return inventory.defs[id].name
 return id.replace("_"," ").capitalize()

func available(id):
 return inventory.ingredient(id) if inventory else pantry.get(id,0)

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

# Once her spores are nothing to you, food with the Capwood in it lasts half as long again
func tainted(d): return d.need.has("glowcap") or d.need.has("spore_powder")
func lasts(d):
 if inventory and inventory.g.mother.won and tainted(d): return d.secs*inventory.g.mother.gift.LONGER
 return d.secs

func eat(id,replace_index=-1):
 var d=def(id)
 if d.is_empty() or is_ingredient(id) or pantry.get(id,0)<1: return "none"
 if d.has("heals"): return "none" # healing.gd uses these up
 if d.get("cures",false): inventory.g.combat.cure()
 elif is_drink(id):
  drinks={id:lasts(d)}
 else:
  var current=active.find_custom(func(m): return m.id==id)
  var serving_data={"id":id,"left":lasts(d)}
  if current>=0: active[current]=serving_data
  elif replace_index>=0 and replace_index<active.size(): active[replace_index]=serving_data
  elif active.size()<SLOTS: active.append(serving_data)
  else: return "full"
 pantry[id]-=1
 return "ok"
func cooking_line(d):
 if not d.need.has("spore_powder") or not d.need.keys().any(func(k): return k in PARTS) or seen.has("seasoning"): return ""
 seen.seasoning=true
 return SEASONING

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
func recovery(): return 1.+total("recovery")+(inventory.g.comfort.bonus() if inventory else 0.)
func meal_healing(d):
 if d.id=="breakwater_roast": return .15
 return .10 if (d.id in CINDERCAP or d.id in FLATS) and not d.get("drink",false) else 0.

func health_recovery():
 var rate=recovery()
 for meal in active: rate+=meal_healing(def(meal.id))
 return rate

func stamina_recovery(): return recovery()+total("stamina_recovery")+(inventory.g.air.stamina() if inventory else 0.)
func cold_resist(): return min(COLD_CAP,total("cold"))

func effects(d):
 var out=[]
 if d.get("health",0)>0: out.append("+%d health"%d.health)
 if d.stamina>0: out.append("+%d stamina"%d.stamina)
 if meal_healing(d)>0.: out.append("+%d%% health recovery"%roundi(meal_healing(d)*100))
 if d.get("recovery",0.)>0.: out.append("+%d%% recovery"%roundi(d.recovery*100))
 if d.get("stamina_recovery",0.)>0.: out.append("+%d%% stamina recovery"%roundi(d.stamina_recovery*100))
 if d.get("spore_resist",0.)>0.: out.append("%d%% slower spore buildup"%roundi(d.spore_resist*100))
 if d.get("cold",0.)>0.: out.append("%d%% cold resist"%roundi(d.cold*100))
 return out

func effect_text(d):
 if d.get("cures",false): return "Stops Drape venom at once"
 if d.has("heals"):
  if d.wrap>0.: return "Heals %d over %d seconds. Takes %d seconds to put on, at half speed"%[d.heals,d.over,d.wrap]
  return "Heals %d at once. %d minutes before the next"%[d.heals,d.wait/60.]
 return ", ".join(effects(d))+"  /  %d min"%roundi(lasts(d)/60.)
func need_text(d):
 var out=[]
 for k in d.need: out.append("%d %s"%[d.need[k],ingredient_name(k) if k in PARTS else ingredient_name(k).to_lower()])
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
   if not is_drink(id) or def(id).secs<=0. or data.drinks[id]<=0.: continue
   # Preserve finite crash rations when an old save stacked juice and coffee.
   if drinks.is_empty() or id=="coffee" or (not drinks.has("coffee") and data.drinks[id]>serving(SLOTS).left):
    drinks={id:float(data.drinks[id])}
 refresh(day_num)
