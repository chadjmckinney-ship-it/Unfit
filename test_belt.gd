extends RefCounted
# Quick food and healing slots, eating in a fight without a menu, and dividing stacks with the slider
var g
var inv
var f
var q
var P
func bind():
 inv=g.inventory
 f=g.food
 q=g.belt
 P=g.pack
func stomach(foods,drink=""):
 f.active.clear()
 f.drinks.clear()
 for m in foods: f.active.append({"id":m[0],"left":f.lasts(f.def(m[0]))*m[1]})
 if drink!="": f.drinks={drink:f.lasts(f.def(drink))*.2}
func ids(): return f.active.map(func(m): return m.id)
func fill(items):
 inv.slots.fill(null)
 inv.publish()
 for it in items: inv.give(it[0],it[1])
func press(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 return e
func mouse(p,down,ctrl=false,button=MOUSE_BUTTON_LEFT,twice=false):
 var e=InputEventMouseButton.new()
 e.button_index=button
 e.position=P.position+p*P.scale
 e.pressed=down
 e.ctrl_pressed=ctrl
 e.double_click=twice
 P.handle(e)
func motion(p):
 var e=InputEventMouseMotion.new()
 e.position=P.position+p*P.scale
 P.handle(e)
func click(p,ctrl=false):
 mouse(p,true,ctrl)
 mouse(p,false,ctrl)
func spot(ref):
 for r in P.regions:
  if r[1]==ref: return r[0].get_center()
 assert(false,"nothing on screen for "+str(ref))
func draw():
 P.show()
 P.queue_redraw()
 await g.get_tree().process_frame
 await g.get_tree().process_frame

func run(game):
 g=game
 assert(g.save_game())
 var original=g.records.read_slot(g.save_path)
 g.mode="play"
 g.building=false
 g.creatures.clear_wild()
 bind()
 q.reset()
 g.healing.reset()
 meals()
 healing()
 saves()
 await slider()
 g.mode="play"
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Quick slots: one key for a meal, one each for healing, no menu in a fight, saves, and the split slider")

func meals():
 fill([["roast",3],["seared",3],["broth",2],["juice",2],["coffee",1]])
 stomach([])
 assert(not q.meal() and "No food set" in g.message)
 # What you eat by hand takes the empty slots, and never turns anything out
 for id in ["roast","seared","juice"]: assert(inv.use(id))
 assert(q.slots==["roast","seared","juice","",""])
 # A third food out in the world goes straight down, in place of the one nearly gone. No menu
 stomach([["roast",.9],["seared",.1]])
 q.reset()
 assert(inv.use("broth") and g.mode=="play" and P.pending_food.is_empty())
 assert(ids()==["roast","broth"])
 # One key eats and drinks what is missing or more than half gone, and leaves the rest
 q.slots=["roast","seared","juice","",""]
 fill([["roast",3],["seared",3],["broth",2],["juice",2]])
 stomach([])
 assert(q.press(KEY_Z) and ids()==["roast","seared"] and f.drinks.has("juice") and g.mode=="play")
 assert(f.pantry.roast==2 and f.pantry.seared==2 and f.pantry.juice==1)
 assert(not q.meal() and g.message=="Still full." and f.pantry.roast==2)
 stomach([["roast",.6],["seared",.4]],"juice")
 assert(q.meal() and f.pantry.roast==2 and f.pantry.seared==1 and f.pantry.juice==0)
 # Food you keep here pushes out the other kind first, whatever it has left
 stomach([["roast",.2],["broth",.9]],"")
 assert(q.give_way("seared")==1)
 assert(q.meal() and ids()==["roast","seared"] and "Out of "+inv.defs.juice.name.to_lower() in g.message,g.message)
 fill([])
 stomach([])
 assert(not q.meal() and "Out of" in g.message and f.active.is_empty())
 # Each slot takes only its own kind
 assert(q.assign(0,"seared") and q.slots==["seared","roast","juice","",""])
 for wrong in [[0,"juice"],[2,"roast"],[3,"health_drink"],[4,"bandage"],[0,"haunch"],[1,"bandage"],[3,"spear"],[9,"roast"]]: assert(not q.assign(wrong[0],wrong[1]),str(wrong))
 assert(q.assign(4,"antivenom") and q.assign(4,""))

func healing():
 var c=g.combat
 var h=g.healing
 fill([])
 q.reset()
 c.health=5.
 assert(not q.press(KEY_C) and "workbench" in g.message)
 assert(not q.press(KEY_T) and "Outpost stove" in g.message)
 # Works from an empty slot too, and the cure is never the one it finds
 fill([["bandage",2],["health_drink",2],["antivenom",1]])
 assert(q.at(3)=="bandage" and q.at(4)=="health_drink")
 assert(q.press(KEY_T) and c.health==c.max_health() and f.pantry.health_drink==1)
 c.health=20.
 assert(q.press(KEY_C) and h.busy() and f.pantry.bandage==2)
 h.cancel()
 assert(not q.press(KEY_T) and "Next health drink" in g.message)
 h.reset()
 fill([["antivenom",1]])
 assert(q.at(4)=="" and not q.press(KEY_T) and f.pantry.antivenom==1)
 q.offer("bandage")
 assert(q.key("bandage")=="C" and not q.press(KEY_C) and g.message=="Out of bandages.")
 c.health=c.max_health()

func saves():
 q.slots=["roast","seared","juice","bandage","health_drink"]
 assert(g.save_game() and g.load_game())
 bind()
 assert(q.slots==["roast","seared","juice","bandage","health_drink"])
 # Rubbish is dropped, and an older save starts with what was on its number keys
 q.deserialize(["juice","roast","roast",7,"bandage"])
 assert(q.slots==["","roast","","",""])
 inv.hotbar=["cutter","spear","ribs","juice","roast","stew","bandage","antivenom","",""]
 q.deserialize(null)
 assert(q.slots==["ribs","roast","juice","bandage",""] and inv.hotbar[2]=="ribs")
 inv.hotbar=inv.DEFAULT_BAR.duplicate()

func slider():
 q.reset()
 fill([["timber",37],["roast",1],["bandage",4]])
 stomach([])
 g.open_screen("pack")
 await draw()
 var wood=inv.slots.find(["timber",37])
 # Ctrl-click opens it at half. A single one has nothing to divide
 click(spot(["pack",inv.slots.find(["roast",1])]),true)
 assert(P.dividing.is_empty())
 click(spot(["pack",wood]),true)
 assert(P.dividing.n==18)
 await draw()
 # Drag to both ends and past them, then step with wheel and keys
 var a=P.dividing.at+P.TRACK
 mouse(a+Vector2(P.TRACK_W*.5,0),true)
 motion(a+Vector2(P.TRACK_W+400,60))
 assert(P.dividing.n==36)
 motion(a-Vector2(300,0))
 assert(P.dividing.n==1)
 motion(a+Vector2(P.TRACK_W*11./35.,0))
 mouse(a+Vector2(P.TRACK_W*11./35.,0),false)
 assert(P.dividing.n==12)
 motion(a)
 assert(P.dividing.n==12)
 mouse(a,true,false,MOUSE_BUTTON_WHEEL_UP)
 P.handle(press(KEY_LEFT))
 P.handle(press(KEY_LEFT))
 assert(P.dividing.n==11)
 click(spot(["divide","more"]))
 assert(P.dividing.n==12)
 click(spot(["divide","split"]))
 assert(P.dividing.is_empty() and inv.slots[wood]==["timber",25] and inv.slots.has(["timber",12]) and g.bag[0]==37)
 # Escape, right-click and a click outside all leave the stack alone
 for way in 3:
  await draw()
  click(spot(["pack",wood]),true)
  assert(not P.dividing.is_empty())
  if way==0: P.handle(press(KEY_ESCAPE))
  elif way==1: mouse(Vector2(600,300),true,false,MOUSE_BUTTON_RIGHT)
  else: click(Vector2(1240,690))
  assert(P.dividing.is_empty() and P.visible and inv.slots[wood]==["timber",25])
 # The same slider from the right-click menu
 P.selected=["pack",wood]
 P.command("Split")
 assert(P.dividing.n==12)
 P.dividing={}
 # Nowhere to put it: says so and keeps the slider up
 var held=inv.slots.duplicate(true)
 for i in inv.slots.size():
  if inv.slots[i]==null: inv.slots[i]=["stone",50]
 P.divide(["pack",wood])
 P.divide_done()
 assert(not P.dividing.is_empty() and "empty slot" in P.notice and inv.slots[wood]==["timber",25])
 P.dividing={}
 inv.slots.assign(held)
 inv.publish()
 # Quick slots in the pack: drag to set, one click to use, right-click to clear
 await draw()
 var roast=inv.slots.find(["roast",1])
 P.finish_drag(["pack",roast],["belt",2])
 assert(q.slots[2]=="" and "takes a drink" in P.notice)
 P.finish_drag(["pack",roast],["belt",0])
 assert(q.slots[0]=="roast")
 await draw()
 click(spot(["belt",0]))
 assert(ids()==["roast"] and f.pantry.roast==0 and P.visible)
 P.selected=["belt",0]
 P.command("Unbind")
 assert(q.slots[0]=="")
 P.close()
 # One click eats from the grid. A double-click by habit still eats only one, and so do more clicks after it
 g.open_screen("pack")
 stomach([])
 fill([["seared",5],["broth",2],["roast",2],["haunch",3],["timber",25],["juice",2]])
 await draw()
 var p=spot(["pack",inv.slots.find(["seared",5])])
 click(p)
 mouse(p,true,false,MOUSE_BUTTON_LEFT,true)
 mouse(p,false)
 click(p)
 assert(f.pantry.seared==4 and ids()==["seared"] and "just had" in P.notice)
 click(spot(["pack",inv.slots.find(["juice",2])]))
 assert(f.pantry.juice==1 and f.drinks.has("juice"))
 # Things you cannot eat are only picked out
 for it in [["haunch",3],["timber",25]]:
  click(spot(["pack",inv.slots.find(it)]))
  assert(P.selected==["pack",inv.slots.find(it)] and inv.slots.has(it))
 click(spot(["pack",inv.slots.find(["broth",2])]))
 # A third one asks here, and the double-click that opened the question cannot answer it
 p=spot(["pack",inv.slots.find(["roast",2])])
 click(p)
 assert(P.pending_food.id=="roast")
 await draw()
 p=spot(["replace",0])
 mouse(p,true,false,MOUSE_BUTTON_LEFT,true)
 mouse(p,false)
 assert(P.pending_food.id=="roast" and f.pantry.roast==2)
 click(p)
 assert(P.pending_food.is_empty() and f.pantry.roast==1 and ids().has("roast"))
 P.close()
 fill([["timber",25],["roast",2]])
 wood=inv.slots.find(["timber",25])
 # A chest: send some of a stack across, both ways
 var rec=g.builder.place_piece("log_rack",g.pos+Vector3(2,0,0),0.)
 var rack=g.builder.containers.filter(func(b): return b.pos.distance_to(rec.pos)<.5)[0]
 g.mode="pack"
 P.open(rack)
 await draw()
 stomach([])
 click(spot(["pack",inv.slots.find(["roast",2])]))
 assert(f.pantry.roast==2 and P.selected[0]=="pack")
 P.divide(["pack",wood])
 P.divide_to(7)
 P.divide_done(true)
 assert(inv.total(rack.stock,"timber")==7 and inv.slots[wood]==["timber",18] and g.bag[0]==18)
 P.divide(["box",rack.stock.find(["timber",7])])
 P.divide_to(3)
 P.divide_done(true)
 assert(inv.total(rack.stock,"timber")==4 and g.bag[0]==21)
 inv.bulk(rack,true)
 P.close()
 g.builder.remove_piece(rec)
