extends RefCounted
# What Old Mother Cap's heart amber is spent on: Mother's Thorn, the Heartbed and the Breathing Post. The Feeding Trough
# is in test_pets.gd, with the animals. Run from landing.gd verify().
const STEP=.1
const Model=preload("res://yard_model.gd")
var g
var b
var y
var p

func run(game):
 g=game
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 b=g.builder
 y=g.yard
 p=Vector3(16.,74.,7.)
 locks()
 await thorn()
 bed()
 post()
 collision()
 wipe()
 # Run on its own there is no earlier save to put back
 if original: assert(g.records.write_slot(g.save_path,original) and g.load_game())

func def(id): return b.PIECES[b.PIECES.find_custom(func(q): return q.id==id)]
func wipe():
 while not b.pieces.is_empty(): b.remove_piece(b.pieces[-1])
func empty_pack():
 for i in g.inventory.slots.size(): g.inventory.slots[i]=null
 g.inventory.publish()
 for id in ["capfruit","emberroot","haunch"]: g.food.pantry[id]=0
func face(at,off=Vector3(0,0,1.4)):
 g.set_player_pos(at+off+Vector3.UP*.05)
 g.yaw=0.
 g.pitch=-.3
 g.update_camera()
 g.aim=-off.normalized()

func locks():
 var recipe=g.RECIPES[g.RECIPES.find_custom(func(r): return r.id=="mothers_thorn")]
 empty_pack()
 g.inventory.give("heart_amber",2)
 g.inventory.give("cinderwood",40)
 g.inventory.give("mycelium_fiber",18)
 g.inventory.give("hull_alloy",12)
 assert(not g.mother.won and g.shut(recipe)=="Beat Old Mother Cap" and not g.can_craft(recipe))
 var index=g.RECIPES.find(recipe)
 assert(not g.craft_recipe(index) and g.message.contains("Old Mother Cap") and g.inventory.stash("heart_amber")==2)
 for id in [Model.BED,Model.POST]: assert(b.locked(def(id)).contains("Old Mother Cap"))
 assert(b.locked(def(Model.TROUGH)).contains("animal"))
 g.mother.won=true
 for id in [Model.BED,Model.POST]: assert(b.locked(def(id))=="")
 assert(g.can_craft(recipe) and g.craft_recipe(index))
 for id in ["heart_amber","cinderwood","mycelium_fiber","hull_alloy"]: assert(g.inventory.stash(id)==0,id)
 assert(g.combat.WEAPONS[g.combat.held].id=="mothers_thorn")
 # Nothing the story needs may cost heart amber
 for r in g.RECIPES: assert(not r.get("parts",{}).has("heart_amber") or r.id=="mothers_thorn")
 assert(def(Model.BED).parts=={"heart_amber":1,"hushcap_crown":1,"cinderwood":2} and def(Model.POST).parts=={"heart_amber":2,"cinderwood":4,"mycelium_fiber":4} and def(Model.TROUGH).parts=={"shell_plate":2,"cinderwood":2})
 print("PASS Mother's Thorn, Heartbed and Breathing Post open when Old Mother Cap is beaten")

func thorn():
 var f=g.combat
 var h=g.creatures
 h.clear_wild()
 g.set_player_pos(g.world.ground(0.,0.))
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 g.inventory.give("shell_guard",1)
 assert(not g.inventory.wear("shell_guard"))
 var here=g.pos
 var make=func(kind,x,z):
  var c=h.spawn(kind,g.world.ground(here.x+x,here.z+z))
  c.max_hp=200.
  c.hp=200.
  return c
 var front=[make.call("grimmaw",0.,-2.2),make.call("fleetling",-2.,-1.6),make.call("cinderling",1.9,-1.5)]
 var safe=[make.call("grimmaw",0.,2.),make.call("fleetling",.4,-4.4),make.call("cinderling",2.4,1.)]
 var mine=make.call("grimmaw",.9,-1.8)
 mine.pet=true
 var gone=make.call("fleetling",-.8,-1.7)
 gone.state="dead"
 for i in 2: await g.get_tree().physics_frame
 g.stamina=11.
 f.cooldown=0.
 assert(not f.attack())
 g.stamina=70.
 assert(f.attack() and not f.attack() and g.stamina==58.)
 f.tick(f.MELEE[f.THORN].hit-.01)
 for c in front: assert(c.hp==200.,"early")
 f.tick(.02)
 for c in front: assert(c.hp==174.,str([c.kind,c.hp]))
 for c in safe+[mine,gone]: assert(c.hp==200.,"hit what it shouldn't: "+c.kind)
 assert(mine.push==Vector3.ZERO and f.strike<0. and f.freeze>.1 and f.freeze<=.12)
 # Turn round and it is the other three
 g.yaw=PI
 g.update_camera()
 g.aim=Vector3.BACK
 for c in front+[mine]: c.position=here+Vector3(0,0,-9.)
 f.cooldown=0.
 f.freeze=0.
 assert(f.attack())
 f.tick(f.MELEE[f.THORN].hit+.01)
 assert(safe[0].hp==174. and safe[2].hp==174. and safe[1].hp==200. and mine.hp==200.)
 # Standing on top of your own animal, with nothing else there
 h.clear_wild()
 mine=make.call("ambermaw",0.,1.5)
 mine.pet=true
 for i in 2: await g.get_tree().physics_frame
 f.cooldown=0.
 assert(f.attack())
 f.tick(f.MELEE[f.THORN].hit+.01)
 assert(mine.hp==200. and mine.push==Vector3.ZERO)
 h.all.erase(mine)
 mine.queue_free()
 h.clear_wild()
 # Both hands stay on it all the way through, and the picture ends where it began
 g.yaw=0.
 g.update_camera()
 f.swing=0.
 for i in 40: f.pose(1./60.)
 var rest=f.view.quaternion
 for i in 51:
  f.swing=1.-i/50.
  f.pose(1./60.)
  assert(f.arms.arms.r.visible and f.arms.arms.l.visible)
 f.swing=0.
 f.pose(1./60.)
 assert(rest.angle_to(f.view.quaternion)<.05)
 print("PASS Mother's Thorn goes through everything in front, and never your own animals")

func bed():
 empty_pack()
 g.elapsed=g.Clock.DAY*8.+200.
 var rec=b.place_piece(Model.BED,p,.3)
 y.tick(STEP)
 face(rec.pos)
 assert(y.prompt().contains("Bring") and y.aimed()==rec and not y.use())
 # Three wild plants' worth, in the time the wild one takes
 for id in y.CROPS:
  var wild=[y.Forage.YIELD.get(id,2),y.Forage.REGROW_DAYS.get(id,0)]
  if wild[1]==0: wild[1]=g.food.KINDS.values().filter(func(k): return k.food==id)[0].days
  assert(y.CROPS[id]==[wild[0]*3,wild[1]],str([id,wild]))
 for id in y.CROPS:
  empty_pack()
  g.inventory.give(id,1)
  assert(y.seeds()==[id] and y.prompt().contains("Plant "+y.label(id)))
  assert(y.use() and y.carried(id)==0 and rec.crop==id and rec.node.has_node("Crop"))
  assert(not y.use() and y.prompt().contains("Ready") and y.prompt().contains("Dig it up"))
  for n in y.CROPS[id][1]-1:
   g.elapsed+=g.Clock.DAY
   y.tick(STEP)
   assert(not y.ripe(rec) and not y.use())
  g.elapsed+=g.Clock.DAY
  y.tick(STEP)
  assert(y.ripe(rec) and y.grown(rec)==1. and y.prompt().contains("Gather"))
  # Left alone it waits for you, and does not pile up
  g.elapsed+=g.Clock.DAY*4.
  assert(y.use() and y.carried(id)==y.CROPS[id][0] and not y.ripe(rec) and rec.crop==id)
  assert(not y.use())
  # It comes back from a save as it was
  var due=rec.due
  b.deserialize(JSON.parse_string(JSON.stringify(b.serialize())))
  rec=b.pieces[0]
  y.tick(STEP)
  assert(rec.crop==id and rec.due==due and rec.node.has_node("Crop"))
  assert(y.aimed()==rec)
  y.turn()
  assert(rec.crop=="" and y.carried(id)==y.CROPS[id][0]+1 and not rec.node.has_node("Crop"))
 # Two kinds on you: the other key goes round them
 empty_pack()
 g.inventory.give("glowcap",2)
 g.inventory.give("emberroot",2)
 y.prompt()
 var first=y.pick
 assert(y.prompt().contains("Next crop"))
 y.turn()
 assert(y.pick!=first and y.prompt().contains(y.label(y.pick)))
 y.turn()
 assert(y.pick==first)
 # Pulled down, it gives back what was in it
 y.use()
 var left=y.carried(first)
 y.give_back(rec)
 assert(y.carried(first)==left+1)
 # A save that has been tampered with is an empty bed
 for bad in [{"crop":5,"due":2},{"crop":"stone","due":2},{"crop":"glowcap","due":"x"},{}]:
  b.deserialize([{"id":Model.BED,"p":[p.x,p.y,p.z],"r":0.}.merged(bad)])
  assert(b.pieces[0].crop=="")
 # Out of reach, or behind you
 y.tick(STEP)
 face(p,Vector3(0,0,3.2))
 assert(y.prompt()=="")
 face(p)
 g.aim=Vector3.BACK
 assert(y.prompt()=="")
 wipe()
 print("PASS Heartbed grows three wild plants' worth of each crop, again and again, through a save")

func post():
 var cap=g.world.wilds.cap
 var rec=b.place_piece(Model.POST,p,0.)
 y.tick(STEP)
 for q in [[0.,2.,true],[11.7,0.,true],[8.,8.4,true],[12.3,0.,false],[9.,9.,false]]: assert(y.clear(p+Vector3(q[0],.05,q[1]))==q[2],str(q))
 assert(y.clear(p+Vector3(0,6.,3.)) and not y.clear(p+Vector3(0,9.,3.)))
 # Spores out of your lungs beside it, storm or no storm. Past its reach they come back. It is not a room, so no Clean Air
 g.air.reset()
 var was=[cap.exposure,g.world.wilds.weather if "weather" in g.world.wilds else null]
 g.set_player_pos(p+Vector3(3.,.05,0.))
 cap.exposure=1.
 for i in 300:
  g.air.tick(STEP)
  cap.tick(g,STEP)
 assert(cap.exposure==0. and cap.concentration==0. and not g.air.clean and g.air.fresh==0. and g.air.stamina()==0.)
 # In a storm at full strength
 var bloom=Storm.new()
 var air={"bloom":bloom}
 for near in [true,false]:
  g.set_player_pos(p+Vector3(3. if near else 14.,.05,0.))
  cap.exposure=0.
  for i in 100: cap.tick(g,STEP,air)
  assert((cap.exposure==0. and cap.concentration==0. and y.held)==near,str([near,cap.exposure]))
  assert(y.hud_line().contains("BREATHING POST")==near and g.air.hud_line()==y.hud_line())
 cap.exposure=was[0]
 b.remove_piece(rec)
 y.tick(STEP)
 assert(not y.clear(p) and not y.hud_line().contains("x"))
 wipe()
 print("PASS Breathing Post keeps spores and storms off for 12 m, and gives no Clean Air")
class Storm:
 var storm_dose=1.
 func tick(_w,_c,_dt): pass

func collision():
 for id in Model.ROOM:
  var rec=b.place_piece(id,p,0.)
  var box=AABB()
  for s in rec.node.find_children("*","CollisionShape3D",true,false):
   for q in s.shape.get_faces(): box=box.expand(q)
  var seen=load("res://models/"+id+".res").get_aabb()
  assert(box.position.distance_to(seen.position)<.05 and box.end.distance_to(seen.end)<.05,id)
  assert(seen.size.x<=Model.ROOM[id].x+.35 and seen.size.z<=Model.ROOM[id].z+.45,id+str(seen))
  wipe()
 print("PASS Heartbed, Breathing Post and Feeding Trough are as solid as they look")
