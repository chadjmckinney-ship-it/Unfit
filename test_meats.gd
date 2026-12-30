extends RefCounted
# Every animal with meat on it has meat of its own, and every meat has something it is for.

func run(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.builder.clear_all()
 var f=g.food
 var inv=g.inventory
 g.gear={"hushcap_pack":true}
 g.creatures.clear_wild()
 for id in f.pantry: f.pantry[id]=0
 f.seen={}
 f.active=[]
 f.drinks={}
 inv.slots=inv.empty(inv.capacity())
 inv.publish()
 var p=g.world.ground(17.,9.)
 g.builder.place_piece("heater",p,0.)
 g.set_player_pos(p+Vector3(0,.05,1.5))
 # The names line up, and nothing is left without a use
 assert(f.MEAT.values().all(func(id): return f.PARTS.has(id) and f.CUTS.has(id)) and f.PARTS.size()==f.MEAT.size())
 for id in f.PARTS:
  assert(f.FOODS.any(func(d): return d.need.has(id)),"Nothing to do with "+id)
  assert(f.is_ingredient(id) and f.eat(id)=="none" and inv.defs[id].name==f.PARTS[id])
  assert(inv.accepts("cupboard",id) and inv.accepts("chest",id) and inv.valid_slots([[id,20]],1,"cupboard") and not inv.valid_slots([[id,21]],1,"chest"))
 for d in f.FOODS:
  assert(d.need.size()<=3,d.id+" takes too many things")
  # One animal to a dish
  assert(d.need.keys().filter(func(k): return k in f.PARTS).size()<=1,d.id)
  assert(d.tag=="" or f.FIRST.has(d.tag),d.id)
  assert(d.short.length()<=6 and not d.name.contains("haunch"))
 # Ribs come off the grazers
 assert(f.def("ribs").need.has(f.MEAT.fleetling) and f.def("spore_ribs").need.has(f.MEAT.lanternback) and f.def("salt_ribs").need.has(f.MEAT.saltbill))
 # You see a plain cut of something once you have had some
 for station in ["heater","outpost_range"]: assert(not f.cooked(station).any(func(d): return d.id in f.SEARS or d.id in f.FLATS))
 assert(f.cooked("heater").any(func(d): return d.id=="seared"))
 var cook=g.rescue.cook
 cook.product=cook.SPECIAL
 assert(cook.products().has("seared_strider") and not cook.menu().has("seared_strider") and cook.menu().has("ribs"))
 for kind in f.MEAT:
  if kind=="fleetling": continue
  var id=f.MEAT[kind]
  var dish=f.def("seared_"+kind)
  assert(not f.shown(dish) and f.pantry[id]==0)
  assert(f.butchered(kind,2)==f.PARTS[id]+" +2" and f.pantry[id]==2)
  inv.sync()
  assert(inv.stash(id)==2 and f.shown(dish) and cook.menu().has(dish.id))
  g.open_screen("cook")
  var ui=g.provisions
  var row=ui.rows.find_custom(func(d): return d.id==dish.id)
  assert(ui.station=="heater" and row>=0 and not ui.rows.any(func(d): return d.id in f.FLATS))
  ui.select(row)
  # Only its own will do
  assert(not f.can_cook(f.def("seared"),"heater") and not f.can_cook(f.def("ribs"),"heater"))
  ui.action.pressed.emit()
  assert(f.pantry[dish.id]==1 and f.pantry[id]==1 and "Cooked" in g.message,g.message)
  g.resume_play()
  f.active=[]
  var before=g.combat.max_health()
  assert(f.eat(dish.id)=="ok" and g.combat.max_health()==before+dish.health and f.max_stamina()==f.BASE_STAMINA+dish.stamina)
  assert(f.first_line(dish.id)!="" and f.first_line(dish.id)=="")
  # The last of it goes, and you still know how
  f.pantry[id]=0
  inv.sync()
  assert(f.shown(dish))
 assert(f.cooked("outpost_range").any(func(d): return d.id=="salt_sicklefin") and not f.cooked("heater").any(func(d): return d.id=="salt_sicklefin"))
 inv.give("sicklefin_meat",2)
 inv.give("salt",3)
 inv.give("emberroot",1)
 assert(f.cook(f.def("salt_sicklefin"),"outpost_range") and f.pantry.salt_sicklefin==1 and f.pantry.sicklefin_meat==0 and inv.stash("salt")==0)
 f.butchered("saltbill",2)
 inv.give("salt",2)
 inv.give("capfruit",2)
 inv.sync()
 assert(not f.cook(f.def("salt_ribs"),"heater") and f.cook(f.def("salt_ribs"),"outpost_range") and f.pantry.salt_ribs==1 and f.pantry.saltbill_meat==0 and inv.stash("salt")==0)
 assert(f.def("salt_ribs").health>f.def("spore_ribs").health and f.first_line("salt_ribs")!="")
 # The best of each is better than the last one's
 assert(f.def("salt_sicklefin").health>f.def("breakwater_roast").health)
 # Seasoning is a remark about meat, whichever meat it is
 assert(f.cooking_line(f.def("glowcap_nectar"))=="" and f.cooking_line(f.def("spore_ribs"))==f.SEASONING and f.cooking_line(f.def("hunter_stew"))=="")
 # Kept, and known
 f.butchered("grimmaw",3)
 inv.sync()
 assert(g.save_game() and g.load_game())
 f=g.food
 assert(f.pantry.grimmaw_meat==3 and f.shown(f.def("seared_strider")) and f.pantry.salt_sicklefin==1)
 # A save from when it was all one kind: what you had is Fleetling, and there is nothing you know about the rest
 var old=f.serialize().duplicate(true)
 for id in f.PARTS: if id!="haunch": old.pantry.erase(id)
 old.pantry.haunch=7
 old.seen={"capfruit":true}
 var day=g.day if "day" in g else 1
 f.deserialize(JSON.parse_string(JSON.stringify(old)),day)
 assert(f.pantry.haunch==7 and f.pantry.grimmaw_meat==0 and f.SEARS.all(func(id): return not f.shown(f.def(id))))
 # The pack page leaves out what you have never met
 g.open_screen("pack")
 if g.provisions.visible and not g.provisions.cooking: assert(not g.provisions.rows.any(func(d): return d.id=="sicklefin_meat"))
 g.resume_play()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS each animal its own meat, ribs from the grazers, a use for all of it, menus that wait for it, Bodd's list, old saves")
