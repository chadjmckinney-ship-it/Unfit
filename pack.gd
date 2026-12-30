extends Control
const ICE=Color("85ffe1")
const TEXT=Color("ecf7f7")
const DIM=Color("a2bfc8")
const GOLD=Color("ffc786")
const RED=Color("ff957e")
const INK=Color("071a25")
const TILE=Color("102c3b")
const EDGE=Color("234553")
const FILTERS=["All","Materials","Food","Drinks","Gear","Special"]
const TABS=["Inventory","Character","Crafting","Field journal","Equipment"]
const PREVIEW=Rect2(51,106,443,505)
var preview
var turning=false
var rack_offset=0
var rack_items=[]
var g
var inv
var hud
var box
var search=LineEdit.new()
var title=LineEdit.new()
var scroll=VScrollBar.new()
var tab=0
var filter=0
var query=""
var regions=[]
var selected=[]
var binding=""
var pending_food={}
# The stack being divided: where it is, how many to take from it, and whether the slider is held
var dividing={}
const Gear=preload("res://equipment.gd")
var pressed=[]
var press_point=Vector2.ZERO
var pointer=Vector2.ZERO
var double_press=false
var dragging=false
var options=[]
var anchor=Vector2.ZERO
var notice=""
var left=0.
var focus_recipe=0
var recipe_page=0

func setup(game):
 g=game
 hud=g.hud
 hide()
 size=Vector2(1280,720)
 mouse_filter=MOUSE_FILTER_IGNORE
 get_viewport().size_changed.connect(layout)
 layout()
 for field in [search,title]:
  add_child(field)
  field.max_length=26
  field.add_theme_font_override("font",hud.regular)
  field.add_theme_font_size_override("font_size",17)
  field.add_theme_color_override("font_color",TEXT)
  field.add_theme_color_override("font_placeholder_color",DIM)
  field.add_theme_color_override("caret_color",ICE)
  for state in ["normal","focus"]:
   var style=StyleBoxFlat.new()
   style.bg_color=Color("102d3b")
   style.content_margin_left=12
   style.border_width_bottom=2
   style.border_color=ICE if state=="focus" else EDGE
   field.add_theme_stylebox_override(state,style)
 search.position=Vector2(52,103)
 search.size=Vector2(247,37)
 search.placeholder_text="Search pack"
 search.clear_button_enabled=true
 search.text_changed.connect(search_items)
 search.text_submitted.connect(func(_s): search.release_focus())
 title.position=Vector2(748,110)
 title.size=Vector2(360,40)
 title.text_submitted.connect(func(_s): title.release_focus())
 title.focus_exited.connect(rename_box)
 add_child(scroll)
 scroll.position=Vector2(696,202)
 scroll.size=Vector2(14,304)
 scroll.focus_mode=FOCUS_NONE
 scroll.step=1
 scroll.page=5
 scroll.value_changed.connect(func(_n): queue_redraw())
 for state in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
  var style=StyleBoxFlat.new()
  style.bg_color=Color("193949" if state=="scroll" else "59c4b0")
  style.set_corner_radius_all(4)
  style.set_content_margin_all(4)
  scroll.add_theme_stylebox_override(state,style)

func layout():
 hud.layout_panel(self,Vector2(1244,700))

func open(storage=null):
 pending_food={}
 dividing={}
 search.show()
 inv=g.inventory
 inv.sync()
 box=storage
 if g.weather.audio: g.weather.audio.workshop.lid(box,true)
 turning=false
 tab=0
 filter=0
 selected=[]
 pressed=[]
 options=[]
 dragging=false
 notice=""
 left=0.
 pointer=Vector2(-1,-1)
 title.visible=box!=null and box.id!="drop"
 if box: title.text=box.title
 search.text=""
 search_items("")
 show()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 queue_redraw()

func rename_box():
 if not box or box.id=="drop": return
 var value=title.text.strip_edges()
 if value!="" and value!=box.title:
  box.title=value
  save("Container renamed")
 title.text=box.title

func search_items(value):
 binding=""
 query=value.strip_edges().to_lower()
 scroll.value=0
 options=[]
 selected=[]
 queue_redraw()

func save(msg=""):
 inv.publish()
 if box: inv.refresh_model(box)
 if msg!="": notify(msg)
 if not g.save_game(): notify("Could not save. Check disk space.")
 queue_redraw()

func notify(msg):
 notice=msg
 left=3.

func close():
 title.release_focus()
 search.release_focus()
 if g.weather.audio: g.weather.audio.workshop.lid(box,false)
 box=null
 inv.tidy()
 hide()
 g.resume_play()

func _process(dt):
 if not visible: return
 left=maxf(0.,left-dt)
 queue_redraw()

func at(p):
 for i in range(regions.size()-1,-1,-1):
  if regions[i][0].has_point(p): return regions[i][1]
 return []

func stack(ref) -> Variant:
 if ref.is_empty(): return null
 var key=ref[1]
 match ref[0]:
  "pack": return inv.slots[key] if key<inv.slots.size() else null
  "box": return box.stock[key] if box and key<box.stock.size() else null
  "gear","quest": return [key,1]
  "belt":
   var own=g.belt.at(key)
   if own!="": return [own,g.food.pantry[own]]
  "ammo": return [key,inv.total(inv.slots,key)]
  "hot":
   var id=inv.hotbar[key]
   if id!="": return [id,g.food.pantry.get(id,1 if inv.has_item(id) else 0)]
 return null

func choose_food(id,source,from_play):
 pending_food={"id":id,"source":source,"from_play":from_play}
 options=[]
 pressed=[]
 dragging=false
 binding=""
 left=0.
 search.release_focus()
 title.release_focus()
 search.hide()
 title.hide()
 scroll.hide()
 queue_redraw()

func resolve_food(index):
 if pending_food.is_empty(): return
 var request=pending_food
 pending_food={}
 pressed=[]
 search.visible=tab!=4
 title.visible=box!=null and box.id!="drop"
 if index>=0 and index<g.food.active.size():
  var d=g.food.def(request.id)
  if g.eat_food(d,request.source,index):
   selected=[]
   meal_notice(d.id)
  else: notify("No "+d.name.to_lower()+" in your pack.")
 if request.from_play: close()
 queue_redraw()

func preview_mode():
 return tab==4 and not box and pending_food.is_empty()

func preview_input(e):
 if not preview_mode() or not options.is_empty() or binding!="": return false
 if e is InputEventMouseMotion:
  if turning:
   preview.spin((pointer.x-press_point.x)*.013)
   press_point=pointer
   return true
  return false
 if not e is InputEventMouseButton: return false
 if turning and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
  turning=false
  return true
 if not e.pressed or pressed or dragging: return false
 var wheel=int(e.button_index==MOUSE_BUTTON_WHEEL_UP)-int(e.button_index==MOUSE_BUTTON_WHEEL_DOWN)
 if wheel and Rect2(496,140,218,476).has_point(pointer):
  rack_offset=clampi(rack_offset-wheel,0,maxi(0,ceili(rack_items.size()/3.)-6))
  return true
 if not PREVIEW.has_point(pointer): return false
 if wheel: preview.magnify(preview.zoom+wheel*.15)
 elif e.button_index==MOUSE_BUTTON_LEFT:
  turning=true
  press_point=pointer
 elif e.button_index==MOUSE_BUTTON_RIGHT: preview.reset()
 return true

func swap_input(e):
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_1: resolve_food(0)
   KEY_2: resolve_food(1)
   KEY_ESCAPE,KEY_TAB: resolve_food(-1)
 elif e is InputEventMouseMotion or e is InputEventMouseButton:
  pointer=(e.position-position)/scale
  if e is InputEventMouseButton:
   var ref=at(pointer)
   # Not the tail of the double-click that opened this
   if e.pressed and e.double_click: return true
   if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed: resolve_food(-1)
   elif e.button_index==MOUSE_BUTTON_LEFT:
    if e.pressed: pressed=ref
    elif ref and ref==pressed and ref[0]=="replace": resolve_food(ref[1])
    else: pressed=[]
 return true

# ---- dividing a stack ----

const TRACK=Vector2(28,104)
const TRACK_W=314.
func divide_panel(): return Rect2(dividing.at,Vector2(370,206))

func divide(ref):
 var s=stack(ref)
 if not s or s[1]<2 or ref[0] not in ["pack","box"]: return false
 if ref[0]=="box" and inv.over_capacity(box):
  notify("Take whole stacks out of this one first.")
  return false
 dividing={"ref":ref,"n":int(s[1]/2),"held":false,"at":(pointer+Vector2(-150,24)).clamp(Vector2(40,152),Vector2(870,480))}
 selected=ref
 options=[]
 pressed=[]
 dragging=false
 binding=""
 search.release_focus()
 title.release_focus()
 return true

func divide_to(n): dividing.n=clampi(n,1,stack(dividing.ref)[1]-1)
func divide_at(p): divide_to(1+roundi((p.x-dividing.at.x-TRACK.x)/TRACK_W*(stack(dividing.ref)[1]-2)))

# Into an empty slot beside it, or across to the other side
func divide_done(across=false):
 var ref=dividing.ref
 var n=dividing.n
 if across:
  dividing={}
  transfer(ref,-1,n)
  return
 var list=box.stock if ref[0]=="box" else inv.slots
 var free=list.find(null)
 if free<0:
  notify("An empty slot is needed to split a stack.")
  return
 dividing={}
 if inv.move(list,ref[1],list,free,n):
  selected=[ref[0],free]
  save("Split off %d"%n)

func divide_input(e):
 if e is InputEventKey and e.pressed:
  match e.keycode:
   KEY_LEFT,KEY_A,KEY_DOWN,KEY_S,KEY_MINUS: divide_to(dividing.n-1)
   KEY_RIGHT,KEY_D,KEY_UP,KEY_W,KEY_EQUAL: divide_to(dividing.n+1)
   KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
    if not e.echo: divide_done()
   KEY_ESCAPE,KEY_TAB: dividing={}
  return true
 if e is InputEventMouseMotion:
  pointer=(e.position-position)/scale
  if dividing.held: divide_at(pointer)
  return true
 if not e is InputEventMouseButton: return true
 pointer=(e.position-position)/scale
 if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  if e.pressed: divide_to(dividing.n+(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1))
  return true
 if e.button_index==MOUSE_BUTTON_RIGHT:
  if e.pressed: dividing={}
  return true
 if e.button_index!=MOUSE_BUTTON_LEFT: return true
 var ref=at(pointer)
 if not e.pressed:
  var on=pressed
  pressed=[]
  dividing.held=false
  if ref and ref==on and ref[0]=="divide":
   match ref[1]:
    "less": divide_to(dividing.n-1)
    "more": divide_to(dividing.n+1)
    "split": divide_done()
    "across": divide_done(true)
    "cancel": dividing={}
  return true
 if not divide_panel().has_point(pointer):
  dividing={}
  return true
 pressed=ref
 if Rect2(dividing.at+TRACK-Vector2(12,16),Vector2(TRACK_W+24,32)).has_point(pointer):
  dividing.held=true
  divide_at(pointer)
 return true

func draw_divide():
 var s=stack(dividing.ref)
 regions.clear()
 var p=dividing.at
 panel(divide_panel(),INK,ICE,8)
 icon(s[0],p+Vector2(42,40),.9)
 txt(p.x+78,p.y+34,inv.defs[s[0]].name,18,TEXT,hud.bold,276)
 txt(p.x+78,p.y+58,"%d in this stack"%s[1],15,DIM)
 var part=float(dividing.n-1)/maxi(1,s[1]-2)
 var y=p.y+TRACK.y
 draw_rect(Rect2(p.x+TRACK.x,y-3,TRACK_W,6),EDGE)
 draw_rect(Rect2(p.x+TRACK.x,y-3,TRACK_W*part,6),ICE)
 draw_circle(Vector2(p.x+TRACK.x+TRACK_W*part,y),11,ICE,true,-1,true)
 draw_circle(Vector2(p.x+TRACK.x+TRACK_W*part,y),5,INK,true,-1,true)
 button(Rect2(p.x+16,y+15,34,28),"–",["divide","less"])
 button(Rect2(p.x+320,y+15,34,28),"+",["divide","more"])
 txt(p.x+58,y+36,"Take %d"%dividing.n,17,ICE,hud.bold,124,HORIZONTAL_ALIGNMENT_CENTER)
 txt(p.x+188,y+36,"Leave %d"%(s[1]-dividing.n),17,TEXT,hud.bold,124,HORIZONTAL_ALIGNMENT_CENTER)
 var choices=[["Split","split"]]
 if box: choices.append(["Take" if dividing.ref[0]=="box" else "Store","across"])
 choices.append(["Cancel","cancel"])
 var step=344./choices.size()
 for i in choices.size(): button(Rect2(p.x+16+i*step,p.y+157,step-6,38),choices[i][0],["divide",choices[i][1]],i==0)

func handle(e):
 if not pending_food.is_empty(): return swap_input(e)
 if not dividing.is_empty(): return divide_input(e)
 if e is InputEventKey and e.pressed:
  if e.keycode==KEY_ESCAPE:
   if binding!="": binding=""
   elif not options.is_empty(): options=[]
   elif search.has_focus() or title.has_focus():
    search.release_focus()
    title.release_focus()
   else: close()
   return true
  var action=g.bindings.action(e)
  if (action=="pack" and not search.has_focus() and not title.has_focus()) or e.keycode==KEY_TAB and (search.has_focus() or title.has_focus()):
   close()
   return true
  if search.has_focus() or title.has_focus(): return false
  if e.echo: return true
  if box and action=="use": close()
  elif action.begins_with("slot"):
   var key=int(action.trim_prefix("slot"))-1
   var ref=at(pointer)
   if binding!="": finish_binding(key)
   elif stack(ref) and ref[0] in ["gear","pack","hot","belt"]: bind_key(ref,key)
   else: activate(["hot",key])
  elif action in ["meal","wrap","drink"] and not e.ctrl_pressed: quick(func(): return g.belt.press(g.bindings.defaults[action]))
  elif e.keycode==KEY_F and e.ctrl_pressed and search.visible: search.grab_focus()
  return true
 if e is InputEventMouseMotion:
  pointer=(e.position-position)/scale
  if preview_input(e): return true
  if not pressed.is_empty() and pointer.distance_to(press_point)>5 and stack(pressed): dragging=true
  return dragging
 if not e is InputEventMouseButton: return false
 pointer=(e.position-position)/scale
 if preview_input(e): return true
 if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
  if tab==2 and pointer.x>=728 and g.RECIPES.size()>8:
   if e.pressed: change_page(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
   return true
  if e.pressed and scroll.visible: scroll.value+=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
  return true
 var ref=at(pointer)
 if e.pressed and binding!="":
  if ref and ref[0]=="hot" and e.button_index==MOUSE_BUTTON_LEFT: finish_binding(ref[1])
  else: binding=""
  pressed=[]
  return true
 if e.pressed and not options.is_empty():
  if ref and ref[0]=="option": command(ref[1])
  options=[]
  return true
 if not e.pressed and not dragging and pressed.is_empty(): return false
 if not dragging and ((title.visible and title.get_rect().has_point(pointer)) or (search.visible and search.get_rect().has_point(pointer)) or (scroll.visible and scroll.get_rect().has_point(pointer))):
  if not e.pressed: pressed=[]
  return false
 if e.pressed:
  title.release_focus()
  search.release_focus()
  if e.button_index==MOUSE_BUTTON_RIGHT:
   if stack(ref): context(ref)
  elif e.button_index==MOUSE_BUTTON_LEFT:
   if e.shift_pressed and box and ref and ref[0] in ["pack","box"] and stack(ref):
    transfer(ref)
   elif e.ctrl_pressed and ref and ref[0] in ["pack","box"] and stack(ref):
    if not divide(ref) and stack(ref)[1]<2: notify("There is only one.")
   else:
    double_press=e.double_click
    pressed=ref
    press_point=pointer
 elif e.button_index==MOUSE_BUTTON_LEFT:
  if dragging: finish_drag(pressed,ref)
  elif pressed and pressed==ref: click(ref,double_press)
  pressed=[]
  dragging=false
 return true

func finish_binding(key):
 if inv.assign_key(key,binding): save("Assigned to key "+inv.key_label(key))
 binding=""

func bind_key(ref,key):
 var item=stack(ref)
 if not item or ref[0] not in ["pack","gear","hot","belt"]: return
 if inv.assign_key(key,item[0]): save("Assigned to key "+inv.key_label(key))
 else: notify("Choose food, a drink, a tool or wearable.")

func finish_drag(src,dst):
 if not dst or not stack(src) or src==dst: return
 if dst[0]=="hot":
  bind_key(src,dst[1])
  return
 if dst[0]=="belt":
  if src[0] not in ["pack","hot","belt"]: return
  var item=stack(src)[0]
  if g.belt.assign(dst[1],item): save("Press %s for %s"%[g.belt.label(dst[1]),inv.defs[item].name])
  else: notify("That slot takes a %s."%["food","food","drink","bandage","health drink or antivenom"][dst[1]])
  return
 if dst[0] in ["equip","gear","ammo","quest"]:
  var id=stack(src)[0]
  var slot=dst[1] if dst[0]=="equip" else ("Ammo" if dst[0]=="ammo" else Gear.slot(dst[1]))
  if slot=="Ammo":
   if inv.worn("Ammo") in Gear.LOADS.values(): notify("The sling uses stone straight from your pack." if inv.worn("Ammo")=="stone" else "The Bolt Thrower loads iron bolts straight from your pack.")
   elif src[0]=="pack" and id in Gear.ARROWS: choose_arrow(id)
   else: notify("Drag wooden or alloy arrows here.")
  elif not inv.accepts_gear(slot,id):
   notify("Switch to a one-handed item first." if slot=="Off hand" and inv.off_hand_busy() else "That item does not fit this slot.")
  elif src[0] in ["pack","hot","gear"]: activate(src)
  return
 if dst[0] not in ["pack","box"]: return
 if src[0]=="gear" and dst[0]=="pack":
  if src[1]=="cutter":
   notify("The cutter is built into your suit.")
  elif inv.unwear(src[1],dst[1]):
   selected=[]
   save()
  else: notify("Make room in your pack first.")
  return
 if src[0] not in ["pack","box"]: return
 if dst[0]!=src[0]:
  transfer(src,dst[1])
  return
 var list=inv.slots if src[0]=="pack" else box.stock
 if inv.move(list,src[1],list,dst[1]):
  selected=dst
  save()

func transfer(ref,j=-1,qty=0):
 if ref[0]=="pack" and box.id in inv.CHESTS and stack(ref):
  var item=stack(ref)[0]
  if not inv.accepts(box.id,item):
   notify("Use a log rack for this wood." if item in ["timber","cinderwood"] else "Use a stone pile or bin.")
   return
 if inv.transfer(box,ref[0]=="box",ref[1],j,qty):
  if ref[0]=="pack" and g.weather.audio: g.weather.audio.workshop.deposit(box)
  selected=[]
  save()
 else: notify("No room or incompatible storage.")

func click(ref,double_click):
 var key=ref[1]
 match ref[0]:
  "close": close()
  "rotate":
   if key==0: preview.reset()
   else: preview.spin(key*PI/4.)
  "rack":
   rack_offset=clampi(rack_offset+key,0,maxi(0,ceili(rack_items.size()/3.)-6))
  "tab":
   tab=key
   turning=false
   search.visible=tab!=4
   if tab==4:
    search.release_focus()
    scroll.hide()
    rack_offset=0
    if preview==null:
     preview=preload("res://armor_preview.gd").new()
     add_child(preview)
     preview.setup()
    preview.reset()
   selected=[]
   if tab==2 and g.builder.nearest_piece(g.pos,"workbench",3.2):
    close()
    g.open_bench()
  "filter":
   filter=key
   search_items(search.text)
  "sort":
   inv.sort_slots(box.stock if key=="box" else inv.slots)
   selected=[]
   save("Stacks sorted and merged")
  "bulk":
   var changed=inv.bulk(box,key=="take")
   if changed and key=="store" and g.weather.audio: g.weather.audio.workshop.deposit(box)
   selected=[]
   save("Transferred what fits" if changed else "No matching stacks or room")
  "distress": g.trip.radio.select(key)
  "search_area":
   var area=g.trip.radio.layout().area(key)
   close()
   g.show_map()
   g.rescue.chart.view=area.center
  "recipe": focus_recipe=key
  "page": change_page(key)
  "rename": title.grab_focus(); title.select_all()
  "action": command(key)
  "hot": activate(ref)
  "belt": quick(func(): return g.belt.use(key))
  "pick_arrow": choose_arrow(key)
  "ammo":
   selected=ref
  "equip":
   selected=[]
   if key=="Off hand" and inv.off_hand_busy(): notify("Both hands are busy. Switch weapons to use a guard.")
   elif key=="Ammo": selected=["ammo",inv.arrow_type()]
   elif key=="Relay": notify("Recover the relay from the Strider.")
   else: notify("Drag compatible gear here or double-click it in your pack.")
  "gear","pack","box","quest":
   if ref[0]=="pack" and one_click(ref):
    # The second half of a double-click is habit, not hunger
    if not double_click: eat_clicked(ref)
    return
   selected=ref if stack(ref) else []
   if double_click and selected:
    if ref[0]=="gear" and key!="cutter": command("Unequip")
    else: activate(ref)

# From the keys or a click. A bandage closes the pack, because it goes on out in the world
func quick(use):
 g.message=""
 use.call()
 selected=[]
 if visible and pending_food.is_empty() and g.message!="": notify(g.message)

func choose_arrow(id):
 if not inv.select_arrow(id):
  notify("Craft more at the workbench or take some from storage.")
  return
 selected=["ammo",id] if tab in [0,4] and not box and inv.worn("Ammo") not in Gear.LOADS.values() else []
 save(Gear.ARROWS[id].label+" arrows selected for the Canopy Bow")

# Food, drink and healing go down on one click. With a chest open a click only picks them out,
# because that is when they are being put away.
func one_click(ref):
 var s=stack(ref)
 return s and not box and s[0] in g.food.pantry and not g.food.is_ingredient(s[0])

func eat_clicked(ref):
 var id=stack(ref)[0]
 if g.belt.running(id)>.9: notify("You just had that.")
 else: activate(ref)

func meal_notice(id):
 if g.food.def(id).has("heals"): notify(g.message)
 elif g.message==g.food.LAST_COFFEE or g.message in g.food.FIRST.values():
  notify(g.message)
  left=7.
 else: notify(("Drank " if g.food.is_drink(id) else "Ate ")+inv.defs[id].name)

func activate(ref):
 var item=stack(ref)
 if not item: return
 var id=item[0]
 if ref[0]=="box":
  transfer(ref)
  return
 if id in Gear.ARROWS:
  choose_arrow(id)
  return
 if inv.defs[id].group in ["Materials","Special"] or g.food.is_ingredient(id): return
 if inv.use(id,ref[1] if ref[0]=="pack" else -1):
  selected=[]
  if id in g.food.pantry: meal_notice(id)
  else: save(inv.defs[id].name+" equipped")
 elif pending_food.is_empty(): notify(g.message)

func actions(ref):
 var s=stack(ref)
 var list=[]
 if not s: return list
 var id=s[0]
 if ref[0]=="hot": return ["Use","Unbind"]
 if ref[0]=="belt": return ["Use","Unbind"] if g.belt.slots[ref[1]]!="" else ["Use"]
 if ref[0] in ["quest","ammo"]: return []
 if ref[0]=="gear":
  if id in ["cutter","cutter_mk2","scanner_mk2"]: list.append("Use")
  if id!="cutter": list.append("Unequip")
  return list
 if ref[0]=="pack":
  if id in Gear.ARROWS: list.append("Select")
  if id in inv.EQUIP: list.append("Equip")
  if id in g.food.pantry and not g.food.is_ingredient(id): list.append("Drink" if g.food.is_drink(id) else ("Use" if g.food.def(id).has("heals") else "Eat"))
  if g.belt.place(id)>=0 and id not in g.belt.slots: list.append("Quick slot")
  if id=="capfruit": list.append("Press juice")
 if box: list.append("Take" if ref[0]=="box" else "Store")
 if s[1]>1 and (ref[0]!="box" or not inv.over_capacity(box)): list.append("Split")
 if ref[0]=="pack": list.append("Drop")
 return list

func context(ref):
 selected=ref
 options=actions(ref)
 anchor=pointer.clamp(Vector2(44,40),Vector2(1040,659-options.size()*37))

func command(action):
 var s=stack(selected)
 if not s: return
 var id=s[0]
 var i=selected[1]
 match action:
  "Bind to toolbar":
   left=0.
   binding=id
   return
  "Select": choose_arrow(id); return
  "Split":
   divide(selected)
   return
  "Quick slot":
   var to=g.belt.place(id)
   g.belt.assign(to,id)
   save("Press %s for %s"%[g.belt.label(to),inv.defs[id].name])
  "Eat","Drink","Equip","Use":
   if selected[0]=="belt": quick(func(): return g.belt.use(i))
   else: activate(selected)
  "Press juice":
   if g.food.pantry.capfruit<g.food.def("juice").need.capfruit: notify("You need 2 capfruits in your pack.")
   elif g.food.press_juice(i): save("Pressed 2 capfruits into 1 juice. Find it under Drinks.")
   else: notify("Make room in your pack for juice.")
  "Unbind":
   if selected[0]=="belt": g.belt.slots[i]=""
   else: inv.hotbar[i]=""
   save()
  "Unequip":
   if inv.unwear(id): save("Moved to pack")
   else: notify("Make room in your pack first.")
  "Take","Store": transfer(selected)
  "Drop":
   inv.leave(id,s[1])
   inv.slots[i]=null
   save("Dropped nearby. Use %s to recover it."%g.bindings.label("use"))
 selected=[]

func panel(r,color,border=Color.TRANSPARENT,radius=5):
 var style=StyleBoxFlat.new()
 style.bg_color=color
 style.set_corner_radius_all(radius)
 if border.a>0:
  style.set_border_width_all(1)
  style.border_color=border
 draw_style_box(style,r)

func txt(x,y,value,px=16,ink=TEXT,font=null,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
 draw_string(font if font else hud.regular,Vector2(x,y),str(value),align,width,px,ink)

func tag(x,y,value,ink=DIM,width=-1):
 txt(x,y,value,14,ink,hud.mono,width)

func button(r,text,ref,on=false):
 regions.append([r,ref])
 var hover=r.has_point(pointer) and options.is_empty()
 panel(r,Color("245062") if hover else (Color("164442") if on else TILE),ICE if on else EDGE)
 txt(r.position.x,r.position.y+r.size.y*.5+6,text,16,ICE if on else TEXT,hud.bold,r.size.x,HORIZONTAL_ALIGNMENT_CENTER)

const ItemIcons=preload("res://item_icons.gd")
func icon(id,p,s=1.):
 if ItemIcons.draw(self,id,p,56.*s): return
 if id in g.food.pantry or id in inv.EQUIP or id in ["cutter","respirator","filter_organ"]:
  hud.draw_item(self,id,p,s)
 elif id in ["timber","alloy_ore","hull_alloy"]:
  draw_material(self,id,p,s)
 else:
  draw_set_transform(p,0.,Vector2.ONE*s)
  match id:
   "resin":
    poly([-14,7,0,-22,13,3,11,12,2,18,-9,15],"d86b19")
    poly([-11,6,0,-19,4,3,-1,12,-8,12],"ffc457")
    draw_circle(Vector2(-5,4),3,Color("ffefaf"))
   "hardcap","spore_leather":
    for j in 3:
     var y=9-j*9
     var violet=id=="spore_leather"
     poly([-20,y+3,-13,y-5,2,y-8,14,y-5,20,y+2,6,y+5,-9,y+6],"a85292" if violet else "cc432c")
     poly([-19,y+3,-6,y,5,y,18,y+2,4,y+6,-10,y+6],"e6abd6" if violet else "ffb957")
   "shell_plate":
    for j in 3:
     var y=11-j*9
     poly([-21+j*2,y+4,-13,y-8,2,y-11,17-j,y-6,21-j*2,y+3,6,y+8,-9,y+6],"4d443c")
     poly([-20+j*2,y+3,-13,y-8,2,y-11,17-j,y-6,5,y-1,-9,y+2],"9a8b7b" if j%2 else "877868")
    poly([-6,-17,2,-18,6,-14,-2,-12],"b08a3c")
   "stone":
    poly([-21,9,-16,-7,1,-16,13,-11,21,6,11,15,-10,17],"577384")
    poly([-20,8,-16,-7,1,-16,13,-11,1,0,-11,3],"acbfcd")
    poly([-11,3,1,0,13,-11,17,2,5,12,-7,12],"839daa")
   "silk_reed":
    for i in range(-2,3):
     draw_line(Vector2(i*3,19),Vector2(i*7,-15),Color("aec878"),3,true)
     draw_line(Vector2(i*7,-10),Vector2(i*7,-17),Color("e5ee87"),4,true)
    draw_line(Vector2(-9,5),Vector2(10,1),Color("ce8354"),6,true)
   "flux_crystal":
    for j in [-1,1,0]:
     var x=j*11
     var y=abs(j)*8
     poly([x-8,y-3,x,y-22,x+8,y-3,x,y+13],"58c5ec")
     poly([x-8,y-3,x,y-22,x,y+13],"a0fffa")
     poly([x,y-22,x+8,y-3,x,y+13],"3391c9")
   "hide":
    poly([-18,-18,-6,-12,6,-12,18,-18,13,-2,19,14,5,11,0,19,-8,12,-19,15,-12,0],"b35d41")
    poly([-13,-12,0,-7,13,-12,8,1,12,9,0,6,-13,10,-7,-1],"d8925e")
   "relay":
    draw_circle(Vector2.ZERO,16,Color("df8351"),false,4,true)
    draw_circle(Vector2.ZERO,8,GOLD,true,-1,true)
    draw_line(Vector2(0,-21),Vector2(0,21),ICE,3)
  draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func draw_material(target,id,p,s=1.):
 if ItemIcons.draw(target,id,p,56.*s): return
 target.draw_set_transform(p,0.,Vector2.ONE*s)
 match id:
  "timber":
   for j in 3:
    var a=Vector2(-12,9-j*9)
    target.draw_line(a,a+Vector2(24,-6),Color("854731"),10,true)
    target.draw_line(a,a+Vector2(24,-6),Color("d68746"),6,true)
    target.draw_circle(a,5,Color("f9c47b"),true,-1,true)
    target.draw_circle(a,2.7,Color("a7643f"),false,1.,true)
  "alloy_ore":
   poly([-21,5,-14,-12,2,-18,15,-12,21,8,10,17,-13,14],"696079",target)
   poly([-21,5,-14,-12,2,-18,15,-12,0,-5,-7,7],"ac9da0",target)
   poly([-19,0,-6,-5,2,0,14,-13,17,-6,3,6,-7,1,-21,6],"ff9253",target)
   poly([2,3,6,4,-2,15,-6,14],"ffbf70",target)
  "hull_alloy":
   for j in 3:
    var y=9-9*j
    poly([-20,y,-6,y-5,20,y-3,18,y+5,7,y+8,-20,y+5],"bd6d46",target)
    poly([-20,y,-6,y-5,20,y-3,8,y+2],"ffcf85",target)
    poly([8,y+2,20,y-3,18,y+5,7,y+8],"865244",target)
 target.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func poly(points,tone,target=self):
 var pts=PackedVector2Array()
 for i in range(0,points.size(),2): pts.append(Vector2(points[i],points[i+1]))
 target.draw_colored_polygon(pts,Color(tone))

func tile(rect,ref,key="",caption=""):
 regions.append([rect,ref])
 var s=stack(ref)
 var hover=rect.has_point(pointer) and options.is_empty()
 var chosen=ref==selected
 panel(rect,Color("1c4353") if hover or chosen else (TILE if s else Color("0c2532")),ICE if chosen or hover else EDGE)
 if key!="" and (binding!="" or (s and s[0]==inv.worn("Main hand"))):
  draw_rect(rect,ICE,false,1.5)
 if s:
  var id=s[0]
  var tone={"Materials":GOLD,"Food":Color("c8df86"),"Drinks":Color("68cfff"),"Gear":ICE,"Special":GOLD}[inv.defs[id].group]
  var p=rect.get_center()
  icon(id,p-Vector2(0,4 if caption!="" else 2),minf(1.1,rect.size.y/65.))
  if inv.owned_level(id): hud.pips(self,id,Vector2(p.x,rect.end.y-(20 if caption!="" else 7)))
  if inv.defs[id].limit>1:
   txt(rect.end.x-43,rect.end.y-6,str(s[1]),15,TEXT,hud.bold,36,HORIZONTAL_ALIGNMENT_RIGHT)
  if key=="": draw_rect(Rect2(rect.position+Vector2(6,6),Vector2(3,11)),tone)
  if s[1]==0: panel(rect,Color("061722a3"))
 if key!="": tag(rect.position.x+10,rect.position.y+17,key,ICE)
 if caption!="": txt(rect.position.x,rect.end.y-5,caption,12,DIM,hud.bold,rect.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func matches(id):
 return query.is_empty() or inv.defs[id].name.to_lower().contains(query)

func visible_items():
 var refs=[]
 for i in inv.slots.size():
  var s=inv.slots[i]
  if s and (filter==0 or inv.defs[s[0]].group==FILTERS[filter]) and matches(s[0]): refs.append(["pack",i])
 if filter==0 or FILTERS[filter]=="Gear":
  for id in inv.equipped():
   if (FILTERS[filter]=="Gear" or query!="") and matches(id): refs.append(["gear",id])
 if FILTERS[filter]=="Special" or (filter==0 and query!=""):
  if g.strider.relay and matches("relay"): refs.append(["quest","relay"])
  var item=g.rescue.cook.carried()
  if item!="" and matches(item): refs.append(["quest",item])
 if filter==0 and query=="":
  refs.clear()
  for i in inv.slots.size(): refs.append(["pack",i])
 return refs

func _draw():
 if not visible: return
 regions.clear()
 var area=get_viewport_rect().size/scale
 draw_rect(Rect2((size-area)*.5,area),Color("020e1bd4"))
 panel(Rect2(26,18,1228,684),Color("071924fc"),EDGE,10)
 draw_rect(Rect2(54,18,135,3),ICE)
 tag(53,50,"AUTUMN STAR   /   FIELD KIT",ICE)
 txt(51,85,"Equipment" if tab==4 else "Your pack",31,TEXT,hud.bold)
 if box:
  tag(751,74,"CARGO TRANSFER   /   "+("NEARBY" if box.id=="drop" else "SETTLEMENT" if box in inv.network() else "LOCAL"),ICE)
 else:
  var x=322
  for i in TABS.size():
   var index=[0,4,1,2,3][i]
   button(Rect2(x+i*158,42,149,42),TABS[index],["tab",index],tab==index)
 button(Rect2(1126,42,100,42),"Close  ×",["close",0])
 if preview_mode(): fitting_room()
 else: draw_pack()
 panel(Rect2(728,98,499,580),Color("0c2330"),EDGE,7)
 if box: draw_box()
 elif tab==1: character()
 elif tab==2: recipes()
 elif tab==3: journal()
 else: equipment()
 overlays()

func draw_pack():
 button(Rect2(312,103,89,37),"Sort",["sort","pack"])
 var kg=inv.max_kg()
 var col=RED if inv.weight>kg else ICE
 txt(403,120,"%d / %d slots     %.1f / %d kg"%[inv.used(inv.slots),inv.slots.size(),inv.weight,kg],15,col,hud.mono,284,HORIZONTAL_ALIGNMENT_RIGHT)
 draw_rect(Rect2(433,131,253,5),EDGE)
 draw_rect(Rect2(433,131,253*minf(1.,inv.weight/kg),5),col)
 for i in FILTERS.size(): button(Rect2(52+i*106,152,100,36),FILTERS[i],["filter",i],filter==i)
 var refs=visible_items()
 scroll.max_value=maxi(5,ceili(refs.size()/8.))
 scroll.visible=pending_food.is_empty() and dividing.is_empty() and refs.size()>40
 var start=int(scroll.value)*8
 for i in 40:
  var r=Rect2(52+(i%8)*80,202+(i/8)*62,73,57)
  if start+i<refs.size(): tile(r,refs[start+i])
  elif not refs.is_empty() and (filter!=0 or query!=""): panel(r,Color("0a202c"))
  elif not refs.is_empty(): draw_rect(r.grow(-1.),Color("12303d70"),false,1.)
 if filter==0 and query=="" and refs.size()<40:
  var y=202+(refs.size()/8+5)*62*.5
  txt(52,y-7,"A bigger pack holds more",18,DIM,hud.bold,630,HORIZONTAL_ALIGNMENT_CENTER)
  txt(52,y+17,"Craft one under Armor at a workbench",15,DIM,hud.regular,630,HORIZONTAL_ALIGNMENT_CENTER)
 if refs.is_empty():
  txt(52,362,"No matching items",22,DIM,hud.bold,630,HORIZONTAL_ALIGNMENT_CENTER)
  if FILTERS[filter]=="Special" and not g.strider.relay: txt(52,394,"Quest items have their own space here.",16,DIM,hud.regular,630,HORIZONTAL_ALIGNMENT_CENTER)
 var hint="Click food to eat  •  Ctrl-click to split  •  Drag to bind  •  Right-click for more"
 if box: hint="Shift-click to transfer   •   Ctrl-click to split or move some"
 if inv.weight>kg: hint="Heavy pack    /    Walking speed reduced. Store or drop cargo."
 if binding!="": hint="Choose a toolbar slot or press its key     •     Esc cancels"
 for i in g.belt.slots.size():
  tile(Rect2(52+i*64+maxi(0,i-2)*8,519,58,58),["belt",i],g.belt.label(i),"" if g.belt.at(i)!="" else ["Food","Food","Drink","Bandage","Health"][i])
 txt(400,540,g.bindings.label("meal")+"  eats and drinks these three",15,TEXT)
 txt(400,560,"{wrap}  bandage     {drink}  health drink".format(g.bindings.labels),15,TEXT)
 tag(52,598,hint,ICE if binding!="" else (RED if inv.weight>kg else DIM),647)
 for i in inv.hotbar.size(): tile(Rect2(52+i*64,610,58,66),["hot",i],inv.key_label(i))

func overlays():
 if not pending_food.is_empty():
  draw_food_choice()
  return
 if not dividing.is_empty():
  if stack(dividing.ref) and stack(dividing.ref)[1]>1:
   draw_divide()
   return
  dividing={}
 var ref=at(pointer)
 if options:
  panel(Rect2(anchor-Vector2(5,5),Vector2(190,10+options.size()*37)),INK,ICE)
  for i in options.size(): button(Rect2(anchor+Vector2(0,i*37),Vector2(180,35)),options[i],["option",options[i]])
 elif dragging and stack(pressed):
  icon(stack(pressed)[0],pointer,1.1)
 elif binding=="" and ref!=selected and stack(ref): tooltip(stack(ref))
 if left>0.:
  if notice==g.food.LAST_COFFEE or notice in g.food.FIRST.values():
   panel(Rect2(52,513,638,91),INK,ICE)
   tag(68,537,"MARA   /   SHIP AI",ICE)
   draw_multiline_string(hud.regular,Vector2(68,562),notice,HORIZONTAL_ALIGNMENT_LEFT,602,16,2,TEXT)
  else:
   panel(Rect2(52,571,638,34),INK,EDGE)
   txt(61,594,notice,15,GOLD,hud.bold,615)

func draw_food_choice():
 regions.clear()
 draw_rect(Rect2(0,0,1280,720),Color("020e1bda"))
 panel(Rect2(320,148,640,424),INK,EDGE,10)
 draw_rect(Rect2(348,148,125,3),ICE)
 var d=g.food.def(pending_food.id)
 tag(353,186,"REPLACE A FOOD",ICE)
 icon(d.id,Vector2(388,240),1.23)
 txt(436,225,d.name,24,TEXT,hud.bold,478)
 draw_multiline_string(hud.regular,Vector2(437,251),g.food.effect_text(d),HORIZONTAL_ALIGNMENT_LEFT,475,16,2,DIM)
 txt(353,310,"Choose which food to replace. Its remaining time will be lost.",17,TEXT)
 for i in g.food.SLOTS:
  var m=g.food.serving(i)
  var r=Rect2(351,329+i*79,578,70)
  var hot=r.has_point(pointer)
  regions.append([r,["replace",i]])
  panel(r,Color("164442") if hot else TILE,ICE if hot else EDGE)
  var y=r.position.y
  txt(365,y+41,i+1,17,ICE,hud.mono)
  icon(m.id,Vector2(415,y+35),.86)
  var current=g.food.def(m.id)
  txt(454,y+27,current.name,18,TEXT,hud.bold,390)
  txt(454,y+52,g.food.effect_text(current).get_slice("  /  ",0),15,DIM,hud.regular,406)
  txt(863,y+41,hud.clock(ceili(m.left)),17,GOLD,hud.mono)
 tag(353,530,"1 OR 2   REPLACE     /     ESC   CANCEL")
 button(Rect2(780,502,149,44),"Cancel",["replace",-1])

func draw_box():
 if box.id=="drop": txt(750,143,box.title,24,TEXT,hud.bold)
 else: button(Rect2(1117,110,92,40),"Rename",["rename",0])
 var info="%d / %d slots"%[inv.used(box.stock),box.stock.size()]
 if box.id in inv.BULK:
  var id=inv.BULK[box.id]
  var extra=inv.SPECIAL[id]
  var a=inv.total(box.stock,id)
  var b=inv.total(box.stock,extra)
  info="%d/%d   %d %s   %d %s"%[a+b,inv.bulk_capacity(box.id),a,id,b,extra]
  if inv.over_capacity(box): info="%d / %d   Withdraw only"%[a+b,inv.bulk_capacity(box.id)]
 elif inv.over_capacity(box):
  info="Remove extra stacks    /    %d of %d"%[inv.used(box.stock),inv.STORAGE[box.id]]
 elif box.id in inv.CHESTS: info+="     /     No wood or stone"
 elif box.id in inv.CABINETS: info+="     /     Food and drinks"
 tag(750,181,info,ICE)
 button(Rect2(1120,156,89,33),"Sort",["sort","box"])
 var columns=9 if box.stock.size()==36 else 8
 var step=459/columns
 var height=mini(72,360/ceili(float(box.stock.size())/columns))
 for i in box.stock.size():
  tile(Rect2(751+(i%columns)*step,202+(i/columns)*height,step-6,height-6),["box",i])
 button(Rect2(750,581,166,43),"Take All",["bulk","take"])
 button(Rect2(928,581,279,43),"Store Both Types" if box.id in inv.BULK else "Deposit Matching",["bulk","store"])
 tag(750,653,"{use} / Esc   CLOSE     •     SHIFT-CLICK   TRANSFER".format(g.bindings.labels))

func fitting_room():
 var ids=[]
 for slot in preview.SLOTS: ids.append(inv.worn(slot))
 preview.dress(ids)
 panel(PREVIEW,Color("102b38"),EDGE,8)
 for i in 14:
  draw_circle(PREVIEW.get_center()-Vector2(0,18),210-i*12,Color("51879608"))
 draw_set_transform(Vector2(273,576),0.,Vector2(1.,.1))
 draw_circle(Vector2.ZERO,140,Color("07151f96"))
 draw_set_transform(Vector2.ZERO)
 draw_texture_rect(preview.get_texture(),PREVIEW,false)
 tag(66,132,"TITAN",ICE)
 button(Rect2(61,625,48,40),"‹",["rotate",-1])
 button(Rect2(116,625,78,40),"Reset",["rotate",0])
 button(Rect2(201,625,48,40),"›",["rotate",1])
 txt(260,651,"Drag to rotate  /  Wheel to zoom",14,DIM)
 rack_items=[]
 for i in inv.slots.size():
  var s=inv.slots[i]
  if s and s[0] in inv.EQUIP: rack_items.append(["pack",i])
 tag(508,129,"GEAR IN PACK",ICE)
 txt(652,129,rack_items.size(),14,DIM,hud.mono,54,HORIZONTAL_ALIGNMENT_RIGHT)
 var limit=maxi(0,ceili(rack_items.size()/3.)-6)
 rack_offset=mini(rack_offset,limit)
 for i in 18:
  var r=Rect2(507+(i%3)*69,148+(i/3)*74,63,67)
  var index=rack_offset*3+i
  if index<rack_items.size(): tile(r,rack_items[index])
  else: panel(r,Color("0b2230"),EDGE)
 if limit>0:
  button(Rect2(508,599,96,32),"Up",["rack",-1])
  button(Rect2(611,599,96,32),"Down",["rack",1])
 if binding!="": tag(508,651,"Pick a slot",GOLD)
 else: txt(507,653,"Double-click to swap",15,DIM)

func equipment():
 var count=0
 for slot in Gear.WORN:
  if inv.worn(slot)!="": count+=1
 tag(750,127,"WORN",ICE)
 txt(1138,127,"%d / %d"%[count,Gear.WORN.size()],14,DIM,hud.mono,68,HORIZONTAL_ALIGNMENT_RIGHT)
 tag(750,262,"HANDS & AMMO",ICE)
 tag(986,262,"SUIT",ICE)
 draw_line(Vector2(977,244),Vector2(977,367),EDGE)
 var s=stack(selected)
 var focus=stack(pressed) if dragging else s
 var highlight=Gear.slot(focus[0]) if focus else ""
 if focus and focus[0] in Gear.ARROWS and inv.worn("Ammo") not in Gear.LOADS.values(): highlight="Ammo"
 var choosing=selected and selected[0]=="ammo" and selected[1] in Gear.ARROWS
 var labels=Gear.WORN+Gear.HANDS+Gear.SUIT
 for i in labels.size():
  var slot=labels[i]
  var r=Rect2(749+i%6*77,141+i/6*135,71,91)
  var id=inv.worn(slot)
  var busy=slot=="Off hand" and inv.off_hand_busy()
  var ref=["equip",slot]
  if id!="":
   ref=["gear",id]
   if slot=="Relay": ref=["quest",id]
   if slot=="Ammo": ref=["ammo",id]
  regions.append([r,ref])
  var lit=slot==highlight or (r.has_point(pointer) and not dragging)
  var switchable=slot=="Ammo" and id not in Gear.LOADS.values()
  if switchable and choosing: lit=true
  var border=ICE if lit else EDGE
  if busy and lit: border=GOLD
  panel(r,Color("164442") if lit and not busy else (TILE if id!="" else Color("0a1f2c")),border)
  if id!="":
   icon(id,r.get_center()-Vector2(0,11),.94)
   hud.pips(self,id,Vector2(r.get_center().x,r.end.y-28))
   if slot=="Ammo":
    var amount=inv.total(inv.slots,id)
    txt(r.position.x+4,r.position.y+61,amount,15,TEXT if amount else RED,hud.bold,61,HORIZONTAL_ALIGNMENT_RIGHT)
  elif not busy:
   txt(r.position.x,r.position.y+44,"+" if slot not in ["Relay","Ammo"] else "–",28,Color("547480"),hud.regular,71,HORIZONTAL_ALIGNMENT_CENTER)
  if busy:
   panel(r.grow(-1),Color("071924bd"))
   txt(r.position.x,r.position.y+41,"Paused",14,GOLD,hud.bold,71,HORIZONTAL_ALIGNMENT_CENTER)
  if switchable:
   var v=r.position+Vector2(57,74)
   draw_colored_polygon(PackedVector2Array([v,v+Vector2(9,0),v+Vector2(4.5,5)]),ICE)
  txt(r.position.x,r.end.y-10,slot,13,ICE if lit or switchable else TEXT,hud.bold,71,HORIZONTAL_ALIGNMENT_CENTER)
 draw_line(Vector2(750,385),Vector2(1205,385),EDGE)
 if choosing: arrow_picker()
 elif not s: summary()
 elif selected[0]=="pack" and s[0] in inv.EQUIP: comparison(s[0])
 else: details(s)

func arrow_picker():
 tag(751,414,"CANOPY BOW   /   AMMUNITION",ICE)
 txt(1044,414,"IN PACK",14,DIM,hud.mono,158,HORIZONTAL_ALIGNMENT_RIGHT)
 var y=432
 for id in Gear.ARROWS:
  var r=Rect2(750,y,456,79)
  var count=inv.total(inv.slots,id)
  var active=inv.arrow_type()==id
  var hover=r.has_point(pointer) and count>0
  regions.append([r,["pick_arrow",id]])
  panel(r,Color("164442") if active else (Color("205062") if hover else TILE),ICE if active or hover else EDGE)
  icon(id,Vector2(791,y+39),1.12)
  txt(836,y+32,inv.defs[id].name+"s",19,TEXT,hud.bold)
  txt(836,y+58,"%d damage at full draw"%Gear.ARROWS[id].max[inv.level("canopy_bow")-1],15,DIM)
  txt(1060,y+32,"×%d"%count,19,TEXT if count else RED,hud.bold,127,HORIZONTAL_ALIGNMENT_RIGHT)
  var status="Empty" if not count else ("Selected" if active else "Select")
  txt(1060,y+58,status,15,ICE if active or hover else DIM,hud.bold,127,HORIZONTAL_ALIGNMENT_RIGHT)
  y+=88
 txt(751,634,"Click a row to choose which arrows the bow uses.",16,TEXT)
 txt(751,657,"When you run out, switch here or craft more.",15,DIM)

func summary():
 if preview_mode():
  tag(751,414,"ARMOR & DEFENSE",ICE)
  var f=g.combat
  readout([["Damage reduction","%d%%"%f.damage_reduction()],
   ["Spore resistance","%d%%"%roundi(100*g.world.wilds.cap.spore_resistance())],
   ["Knockback   /   lightning","%d%%   /   %d%%"%[Gear.bonus(inv,"Knockback resist"),Gear.bonus(inv,"Lightning resistance")]],
   ["Cold   /   heat",weathering()],["Block strength","%d%%"%f.block_strength()],
   ["Block cost","%d stamina"%f.block_cost()],["Parry window","%.2f s"%f.parry_window()]],444)
  txt(751,650,"Shield unavailable with this weapon." if inv.off_hand_busy() else "Select gear in your pack to compare.",16,DIM)
  return
 tag(751,414,"SUIT READOUT",ICE)
 var rows=[["Health","%d / %d"%[g.combat.health,g.combat.max_health()]],["Stamina","%d / %d"%[g.stamina,g.food.max_stamina()]],["Damage reduction","%d%%"%g.combat.damage_reduction()],["Cold resistance",cold_rating()],["Scan range","%d m"%g.scan_range()]]
 readout(rows,446)
 if inv.off_hand_busy():
  txt(751,607,"Switch to a one-handed weapon to use a shield.",16,GOLD)
 else:
  txt(751,607,"Select gear in your pack to compare its stats.",16,DIM)
 txt(751,640,"Double-click to equip or remove gear.",16,DIM)

func cold_rating():
 return "%d%%"%roundi(100*(1.-(1.-g.food.cold_resist())*g.cold_mult()))

func weathering(): return cold_rating()+"   /   %d%%"%Gear.bonus(inv,"Heat resistance")

func readout(rows,y):
 for i in rows.size():
  if i%2==0: panel(Rect2(748,y+i*29-19,460,27),TILE)
  txt(757,y+i*29,rows[i][0],16,TEXT)
  txt(966,y+i*29,rows[i][1],16,ICE,hud.mono,232,HORIZONTAL_ALIGNMENT_RIGHT)

func comparison(id):
 var slot=Gear.slot(id)
 var current=inv.worn(slot)
 var busy=slot=="Off hand" and inv.off_hand_busy()
 tag(750,414,slot.to_upper()+"   /   COMPARE",ICE)
 if id in Gear.TWO_HANDED: tag(750,444,"TWO HANDS",GOLD)
 if id in Gear.CLEAR_ARM and inv.worn("Off hand")!="": tag(750,468,"Stows shield",GOLD)
 elif id=="canopy_bow": tag(750,468,Gear.ARROWS[inv.arrow_type()].label+" arrows",DIM)
 elif Gear.LOADS.has(id): tag(750,468,"Uses stone" if Gear.LOADS[id]=="stone" else "Uses iron bolts",DIM)
 for col in 2:
  var item=current if col==0 else id
  var x=993+col*150
  var ink=DIM if col==0 else GOLD
  txt(x-74,414,"EQUIPPED" if col==0 else "IN PACK",14,ink,hud.mono,148,HORIZONTAL_ALIGNMENT_CENTER)
  if item!="":
   icon(item,Vector2(x,444),.78)
   hud.pips(self,item,Vector2(x+42,446),.9)
  else: txt(x-74,451,"–",22,DIM,hud.regular,148,HORIZONTAL_ALIGNMENT_CENTER)
  var title_text=inv.defs[item].name if item!="" else "Empty"
  var px=16
  while px>12 and hud.bold.get_string_size(title_text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>147: px-=1
  txt(x-74,484,title_text,px,ink if col else TEXT,hud.bold,148,HORIZONTAL_ALIGNMENT_CENTER)
 var rows=Gear.compare(inv,current,id)
 var pitch=mini(26,114/rows.size())
 for i in rows.size():
  var line=rows[i]
  var y=509+i*pitch
  if i%2==0: panel(Rect2(748,y-18,460,pitch-1),TILE)
  txt(755,y,line[0],15,TEXT)
  var delta=0.
  if line[1]!=null and line[2]!=null:
   delta=signf(line[2]-line[1])*(-1 if line[0] in Gear.LOWER else 1)
  txt(919,y,Gear.value(line[0],line[1]),16,DIM,hud.mono,148,HORIZONTAL_ALIGNMENT_CENTER)
  txt(1069,y,Gear.value(line[0],line[2]),16,ICE if delta>0 else (RED if delta<0 else TEXT),hud.mono,148,HORIZONTAL_ALIGNMENT_CENTER)
 if busy:
  txt(750,636,"Free your off hand first",16,GOLD,hud.bold,216,HORIZONTAL_ALIGNMENT_CENTER)
 else:
  button(Rect2(750,610,216,46),"Equip",["action","Equip"],true)
 button(Rect2(977,610,229,46),"Bind to toolbar",["action","Bind to toolbar"],binding!="")

func details(s):
 var id=s[0]
 var d=inv.defs[id]
 icon(id,Vector2(792,441),1.45)
 hud.pips(self,id,Vector2(792,485),1.2)
 tag(850,427,d.group.to_upper(),ICE)
 txt(849,458,d.name,23,TEXT,hud.bold,346)
 var info=inv.info(id)
 if g.food.is_drink(id):
  var drink=g.food.serving(g.food.SLOTS)
  info=g.food.effect_text(g.food.def(id))
  if drink and g.food.def(id).secs>0.:
   var effect="Refreshes " if drink.id==id else "Replaces "
   info+="\n"+effect+g.food.def(drink.id).name+"  /  "+hud.clock(ceili(drink.left))+" left"
 if selected[0]=="ammo": info="The sling uses one stone per shot directly from your pack."
 if Gear.slot(id)=="Off hand" and inv.off_hand_busy(): info="Blocking paused while both hands are busy. "+inv.info(id)
 draw_multiline_string(hud.regular,Vector2(751,507),info,HORIZONTAL_ALIGNMENT_LEFT,445,17,4,DIM)
 tag(751,590,"%.2f kg each     /     %d per stack"%[d.kg,d.limit])
 var choices=actions(selected)
 if selected[0]=="gear": choices.append("Bind to toolbar")
 var step=454/maxi(1,choices.size())
 for i in choices.size():
  button(Rect2(751+i*step,610,step-7,46),choices[i],["action",choices[i]],i==0 and choices[i]!="Drop")

func character():
 tag(751,133,"CHARACTER   /   SUIT READOUT",ICE)
 var rows=[["Health","%d / %d"%[g.combat.health,g.combat.max_health()]],["Stamina","%d / %d"%[g.stamina,g.food.max_stamina()]],
  ["Health recovery","%.2f / s"%g.combat.recovering()],
  ["Stamina recovery","%.1f / s"%(15.*g.food.stamina_recovery()*g.world.wilds.cap.recovery())],
  ["Spore exposure","%d%%"%roundi(100*g.world.wilds.cap.exposure)],["Cold   /   heat resistance",weathering()],
  ["Damage reduction","%d%%"%g.combat.damage_reduction()],["Block stamina","%d"%g.combat.block_cost()],
  ["Scan range","%d m"%g.scan_range()],["Carry limit","%d kg"%inv.max_kg()]]
 readout(rows,163)
 tag(751,451,"ACTIVE FOOD & DRINK",ICE)
 for i in g.food.SLOTS+1:
  var x=750+i*154
  var m=g.food.serving(i)
  var drink=i==g.food.SLOTS
  var ink=GOLD if drink else ICE
  panel(Rect2(x,466,146,130),TILE,EDGE)
  txt(x,487,"DRINK" if drink else "FOOD %d"%(i+1),14,ink,hud.mono,146,HORIZONTAL_ALIGNMENT_CENTER)
  if not m:
   txt(x,547,"Empty",16,DIM,hud.regular,146,HORIZONTAL_ALIGNMENT_CENTER)
   continue
  var d=g.food.def(m.id)
  icon(m.id,Vector2(x+73,515),.82)
  txt(x,557,d.name,12 if d.name.length()>15 else 14,TEXT,hud.bold,146,HORIZONTAL_ALIGNMENT_CENTER)
  txt(x,579,hud.clock(ceili(m.left)),15,ink,hud.mono,146,HORIZONTAL_ALIGNMENT_CENTER)
  draw_rect(Rect2(x+8,587,130,3),EDGE)
  draw_rect(Rect2(x+8,587,130*clampf(m.left/g.food.lasts(d),0.,1.),3),ink)
 button(Rect2(751,610,455,46),"Manage equipment",["tab",4])

func change_page(direction):
 recipe_page=clampi(recipe_page+direction,0,(g.RECIPES.size()-1)/8)
 focus_recipe=recipe_page*8

func recipes():
 tag(750,128,"WORKBENCH   /   RECIPES",ICE)
 if g.RECIPES.size()>8:
  button(Rect2(1050,108,70,32),"Prev",["page",-1])
  button(Rect2(1128,108,70,32),"Next",["page",1])
 for i in mini(8,g.RECIPES.size()-recipe_page*8):
  var index=recipe_page*8+i
  var r=g.RECIPES[index]
  button(Rect2(751+(i%2)*228,147+(i/2)*45,220,39),r.name,["recipe",index],index==focus_recipe)
 var item=g.offer(g.RECIPES[focus_recipe])
 var made=g.owned(item) and not item.has("to")
 txt(751,373,item.name+("  /  level %d"%item.to if item.has("to") else ""),24,TEXT,hud.bold)
 draw_multiline_string(hud.regular,Vector2(752,402),inv.info(item.id),HORIZONTAL_ALIGNMENT_LEFT,435,16,3,DIM)
 var stock=inv.stock()
 var y=481
 if made:
  txt(752,y,"Already at its highest level." if Gear.LEVELS.has(item.id) else "Already crafted.",17,GOLD)
  return
 for i in item.cost.size():
  if item.cost[i]==0: continue
  txt(752,y,"%s    %d / %d"%[g.LABELS[i],stock[i],item.cost[i]],17,ICE if stock[i]>=item.cost[i] else RED)
  y+=26
 for id in item.get("parts",{}):
  var held=inv.stash(id)
  txt(752,y,"%s    %d / %d"%[inv.defs[id].name,held,item.parts[id]],17,ICE if held>=item.parts[id] else RED)
  y+=26
 txt(752,633,"Press {use} at a %s to %s.".format(g.bindings.labels)%["Capwood bench" if item.get("bench",1)>1 else "workbench","upgrade" if item.has("to") else "craft"],17,DIM)

func journal():
 if g.trip.radio.journal(self): return
 tag(751,130,"LANDFALL   /   FIELD JOURNAL",ICE)
 var objective=g.rescue.objective()
 txt(751,181,objective[0],24,TEXT,hud.bold,445)
 draw_multiline_string(hud.regular,Vector2(752,217),g.bindings.instructions(objective[1]),HORIZONTAL_ALIGNMENT_LEFT,429,18,3,DIM)
 var steps=[["Find Issa",g.rescue.known()],["Bring her to warmth",g.world.rescued],["Recover the long-range relay",g.strider.relay]]
 for i in steps.size():
  var y=310+i*54
  draw_circle(Vector2(766,y-5),6,ICE if steps[i][1] else EDGE)
  txt(790,y,steps[i][0],18,TEXT if steps[i][1] else DIM,hud.bold)
 if g.trip.powered():
  tag(751,465,g.bindings.label("drive")+"   /   EMERGENCY OVERDRIVE",ICE)
  txt(752,501,"3 minutes of speed. One day to recharge.",17,TEXT)
  txt(752,527,"Attacking or blocking ends it early.",17,DIM)
  txt(752,553,"{scan} scans for signals. {map} opens your map.".format(g.bindings.labels),17,DIM)
 tag(751,596,"QUEST ITEMS   /   PROTECTED")
 txt(751,634,"Long-range relay online" if g.strider.relay else "No relay installed",17,ICE if g.strider.relay else DIM)

func tooltip(s):
 var d=inv.defs[s[0]]
 var p=pointer+Vector2(18,18)
 if p.x>882: p.x=pointer.x-376
 if p.y>505: p.y=pointer.y-177
 panel(Rect2(p,Vector2(358,165)),Color("061a25fc"),Color("4e898d"))
 txt(p.x+16,p.y+30,d.name,19,ICE,hud.bold,324)
 tag(p.x+16,p.y+54,"%s   /   %.2f kg   /   ×%d"%[d.group,d.kg*s[1],s[1]])
 draw_multiline_string(hud.regular,p+Vector2(16,82),inv.info(s[0]),HORIZONTAL_ALIGNMENT_LEFT,324,16,4,TEXT)
