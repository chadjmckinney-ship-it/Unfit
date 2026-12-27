extends Control

# Native buttons handle focus, mouse capture and release. All positions use the
# same 1280 x 720 design space as the HUD so the drawings and hit areas scale together.
const ICE=Color("88ffe2")
const WHITE=Color("edf6f6")
const DIM=Color("abc4cd")
const RED=Color("ff947c")
const DARK=Color("071c25")
const LINE=Color("284854")
const TONES={"capfruit":"ffac53","reed_heart":"c1ef80","emberroot":"ff7554","coffee":"f4ca98","juice":"ffad49","roast":"ffb866","broth":"d7e589","mash":"ff8b52","stew":"ffc574","seared":"ed9176","ribs":"ff966b","haunch":"ee9a86"}
var game
var hud
var pantry
var cooking=false
var linked=false
var rows=[]
var selected=0
var buttons=[]
var close_button
var action
var batch
var station=""
var previous={}

func setup(g):
 game=g
 hud=g.hud
 size=Vector2(1280,720)
 mouse_filter=MOUSE_FILTER_IGNORE
 get_viewport().size_changed.connect(layout)
 layout()
 hide()

func layout():
 hud.layout_panel(self,Vector2(1068,656))

func make_button(x,y,w,h,callback):
 var b=Button.new()
 b.position=Vector2(x,y)
 b.size=Vector2(w,h)
 b.focus_mode=Control.FOCUS_NONE
 b.flat=true
 for state in ["normal","hover","pressed","disabled","focus"]:
  b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 b.pressed.connect(callback)
 add_child(b)
 return b

func open(which):
 cooking=which=="cook"
 linked=not game.inventory.network().is_empty()
 pantry=game.food
 station=game.near_fixture() if cooking else ""
 rows=pantry.cooked(station) if cooking else pantry.FOODS.duplicate()
 if rows.is_empty():
  game.resume_play()
  return
 if not cooking:
  for id in pantry.PARTS:
   rows.append({"id":id,"name":pantry.PARTS[id].capitalize(),"raw":true})
 for child in get_children():
  remove_child(child)
  child.queue_free()
 buttons.clear()
 var first=-1
 var remembered=-1
 var stride=mini(59,360/(rows.size() if cooking else ceili(rows.size()/2.)))
 for i in rows.size():
  var d=rows[i]
  if d.id==previous.get(station,""): remembered=i
  if first<0 and (pantry.can_cook(d,station) if cooking else pantry.pantry[d.id]>0): first=i
  var col=0 if cooking else i%2
  var row=i if cooking else i/2
  buttons.append(make_button(146+col*270,177+row*stride,532 if cooking else 262,stride-5,select.bind(i)))
 selected=remembered if remembered>=0 else maxi(first,0)
 close_button=make_button(1012,73,119,43,game.resume_play)
 action=make_button(733,521,182 if cooking else 369,50,use_selected.bind(false))
 batch=make_button(925,521,177,50,use_selected.bind(true))
 batch.visible=cooking
 show()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 refresh()

func select(i):
 selected=i
 previous[station]=rows[i].id
 refresh()

func blocked(d):
 if cooking: return "" if pantry.can_cook(d,station) else "Missing ingredients"
 if d.get("raw",false): return "Cook this ingredient first"
 if pantry.pantry[d.id]<=0: return "None in pack"
 return ""

func refresh():
 var unavailable=blocked(rows[selected])!=""
 for b in [action,batch]:
  b.disabled=unavailable
  b.mouse_default_cursor_shape=Control.CURSOR_ARROW if unavailable else Control.CURSOR_POINTING_HAND
 queue_redraw()

func shortcut(index):
 if index<0 or index>=rows.size() or rows[index].get("raw",false): return
 select(index)
 use_selected(false)

func use_selected(all):
 var d=rows[selected]
 if blocked(d)!="": return
 if cooking: game.cook_food(d,pantry.servings(d,station) if all else 1)
 else: game.eat_food(d)
 refresh()

func _process(_dt):
 if not visible: return
 if game.mode not in ["pack","cook"]:
  hide()
  return
 queue_redraw()

func text_at(x,y,s,px=16,c=WHITE,font=null,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
 draw_string(font if font else hud.regular,Vector2(x,y),s,align,w,px,c)

func tag(x,y,s,c=ICE):
 text_at(x,y,s,14,c,hud.mono)

func box(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),c)

func draw_action(b,caption,primary=false):
 var hot=b.is_hovered() and not b.disabled
 var bg=ICE if primary else Color("1b3a49")
 if hot: bg=Color("baffef")
 if b.button_pressed: bg=Color("5cc7b4")
 if b.disabled: bg=Color("17303b")
 var ink=DARK if primary or hot else WHITE
 if b.disabled: ink=Color("91aab5")
 draw_rect(b.get_rect(),bg)
 text_at(b.position.x,b.position.y+b.size.y*.5+6,caption,18,ink,hud.bold,b.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func _draw():
 if not visible: return
 var bounds=get_viewport_rect().size/scale
 draw_rect(Rect2((size-bounds)*.5,bounds),Color("020d18ae"))
 box(114,40,1052,640,Color("071925fa"))
 box(114,40,1052,2,Color("426773"))
 box(114,40,149,3,ICE)
 tag(146,81,("OUTPOST STOVE    /    SALVAGED RANGE" if station=="outpost_range" else "FRONTIER HEATER")+"    /    RECIPES" if cooking else "FIELD KIT    /    PROVISIONS")
 text_at(144,123,"Cooking" if cooking else "Your pack",36,WHITE,hud.bold)
 draw_action(close_button,"Close   ×")
 box(146,139,985,1,LINE)
 tag(146,165,"SELECT A RECIPE" if cooking else "SELECT AN ITEM",DIM)
 text_at(422,165,"IN PACK     CAN COOK" if cooking else "QUANTITY",14,DIM,hud.mono,256,HORIZONTAL_ALIGNMENT_RIGHT)
 for i in rows.size(): draw_row(i)
 if station=="heater":
  box(146,397,532,1,LINE)
  tag(146,427,"OUTPOST KITCHEN")
  text_at(146,456,"Build a Salvaged Range to cook stew, broth and mash",17,DIM)
  text_at(146,480,"and brew emberroot tea.",17,DIM)
 draw_details(rows[selected])
 draw_status()
 box(146,601,985,1,LINE)
 if game.message_time>0:
  tag(146,625,game.channel)
  draw_multiline_string(hud.regular,Vector2(146,648),game.message,HORIZONTAL_ALIGNMENT_LEFT,983,16,2,WHITE)
 else:
  tag(146,640,"CLICK TO SELECT     /     %s     /     TAB OR ESC TO CLOSE"%("1–%d  COOK ONE"%rows.size() if cooking else "1–0  QUICK USE"),DIM)

func draw_row(i):
 var d=rows[i]
 var b=buttons[i]
 var x=b.position.x
 var y=b.position.y
 var owned=pantry.pantry[d.id]
 var ready=pantry.can_cook(d,station) if cooking else owned>0
 var on=i==selected
 var hot=b.is_hovered()
 var color=WHITE if ready or on or hot else Color("91a8b6")
 var bg=Color("173f49") if on else Color("102735")
 if hot: bg=Color("225064" if on else "193c50")
 draw_rect(b.get_rect(),bg)
 if on or hot: box(x,y,3,b.size.y,ICE if on else DIM)
 y+=b.size.y*.5-26
 if not d.get("raw",false):
  tag(x+12,y+31,str((i+1)%10),ICE if on else DIM)
 icon(d.id,Vector2(x+49,y+26),.83)
 text_at(x+73,y+32,d.name,17,color,hud.bold,253 if cooking else 151)
 var end=397 if cooking else 249
 text_at(x+end-53,y+32,"×%d"%owned,16,ICE if owned else DIM,hud.mono,53,HORIZONTAL_ALIGNMENT_RIGHT)
 if cooking:
  text_at(x+424,y+32,str(pantry.servings(d,station)) if ready else "Missing",16,ICE if ready else RED,hud.mono,94,HORIZONTAL_ALIGNMENT_RIGHT)

func draw_details(d):
 box(704,154,427,436,Color("0e2735"))
 box(704,154,427,2,Color("345662"))
 var amount=pantry.pantry[d.id]
 icon(d.id,Vector2(764,209),1.72)
 tag(820,198,"IN PACK   ×%d"%amount)
 text_at(819,231,d.name,26,WHITE,hud.bold,297)
 box(733,255,369,1,LINE)
 var raw=d.get("raw",false)
 if raw:
  tag(733,289,"COOKING INGREDIENT")
  text_at(733,322,"Used in these recipes",18)
  var y=360
  for recipe in pantry.cooked("outpost_range"):
   if recipe.need.has(d.id):
    text_at(733,y,recipe.name,19,WHITE,hud.bold)
    y+=32
 else:
  tag(733,285,"EFFECTS    /    %d MIN"%roundi(d.secs/60.))
  var effects=pantry.effect_text(d).get_slice("  /  ",0)
  draw_multiline_string(hud.regular,Vector2(733,313),effects,HORIZONTAL_ALIGNMENT_LEFT,369,18,2,WHITE)
  if cooking: draw_ingredients(d)
  else:
   tag(733,376,"MEAL STATUS")
   var description="Either food slot accepts any dish."
   if pantry.is_drink(d.id): description="Replaces your current drink."
   elif pantry.active.any(func(m): return m.id==d.id): description="Eating again refreshes the timer."
   draw_multiline_string(hud.regular,Vector2(733,405),description,HORIZONTAL_ALIGNMENT_LEFT,369,18,2,WHITE)
 var reason=blocked(d)
 if reason!="": text_at(733,504,reason,16,RED if not raw else DIM,hud.bold)
 if cooking:
  var verb="Brew" if pantry.is_drink(d.id) else "Cook"
  draw_action(action,verb,true)
  draw_action(batch,verb+" All  ×%d"%pantry.servings(d,station))
 else:
  draw_action(action,"Ingredient only" if raw else ("Drink" if pantry.is_drink(d.id) else "Eat"),true)

func draw_ingredients(d):
 tag(733,367,"INGREDIENTS")
 tag(1008,367,"HAVE / NEED",DIM)
 var y=398
 for id in d.need:
  var qty=pantry.available(id)
  var name=pantry.PARTS[id].capitalize() if pantry.PARTS.has(id) else pantry.def(id).name
  var ink=RED if qty<d.need[id] else WHITE
  icon(id,Vector2(747,y-6),.68)
  text_at(773,y,name,17,ink)
  text_at(990,y,"%d / %d"%[qty,d.need[id]],17,RED if qty<d.need[id] else ICE,hud.mono,110,HORIZONTAL_ALIGNMENT_RIGHT)
  y+=31

func draw_status():
 tag(146,552,("PACK + SETTLEMENT STORAGE" if linked else "INGREDIENTS ON HAND") if cooking else "ACTIVE MEALS    /    %d OF %d"%[pantry.active.size(),pantry.SLOTS],DIM)
 if cooking:
  var x=146
  for id in ["capfruit","reed_heart","emberroot","haunch"]:
   if not rows.any(func(recipe): return recipe.need.has(id)): continue
   var name=pantry.PARTS[id].capitalize() if pantry.PARTS.has(id) else pantry.def(id).name
   text_at(x,580,name+"  ×"+str(pantry.available(id)),16,WHITE,hud.bold)
   x+=138
  return
 for i in pantry.SLOTS+1:
  var x=146+i*135
  var value="Empty"
  var ratio=0.
  var m=pantry.serving(i)
  if m:
   var d=pantry.def(m.id)
   value=d.short+" "+hud.clock(ceili(m.left))
   ratio=m.left/d.secs
  elif i==pantry.SLOTS: value="NO DRINK"
  tag(x,577,value,WHITE if ratio>0 else DIM)
  box(x,586,119,3,LINE)
  box(x,586,119*clampf(ratio,0.,1.),3,ICE if i<pantry.SLOTS else hud.ORANGE)

const ItemIcons=preload("res://item_icons.gd")
# All icons share a 40-unit canvas for the rows, detail panel and ingredient list.
func icon(id,p,s,canvas=self):
 if ItemIcons.draw(canvas,id,p,42.*s): return
 canvas.draw_set_transform(p,0,Vector2.ONE*s)
 var tint=Color(TONES.get(id,"88ffe2"))
 var edge=tint.darkened(.41)
 var lit=tint.lightened(.35)
 canvas.draw_circle(Vector2.ZERO,19,Color("061921"),true,-1,true)
 match id:
  "capfruit":
   for v in [Vector2(-6,-3),Vector2(6,-3),Vector2(0,6)]:
    canvas.draw_circle(v,6.5,edge,true,-1,true)
    canvas.draw_circle(v+Vector2(-1,-1),5.4,tint,true,-1,true)
    canvas.draw_circle(v+Vector2(-2,-3),1.6,lit,true,-1,true)
   canvas.draw_colored_polygon(PackedVector2Array([Vector2(0,-8),Vector2(4,-15),Vector2(12,-14),Vector2(7,-9)]),Color("bced8b"))
  "reed_heart","emberroot":
   for i in range(-1,2):
    var top=Vector2(i*11,abs(i)*7-15)
    var foot=Vector2(i*3,13-abs(i)*3)
    var center=(top+foot)*.5
    canvas.draw_colored_polygon(PackedVector2Array([foot,center+Vector2(-5,0),top,center+Vector2(5,0)]),tint if i==0 else edge)
    canvas.draw_line(foot,top,lit,1.4,true)
  "juice":
   canvas.draw_rect(Rect2(-5,-16,10,4),Color("65cdb4"))
   canvas.draw_colored_polygon(PackedVector2Array([Vector2(-4,-12),Vector2(4,-12),Vector2(4,-8),Vector2(10,-3),Vector2(10,11),Vector2(7,14),Vector2(-7,14),Vector2(-10,11),Vector2(-10,-3),Vector2(-4,-8)]),Color("b5dde0"))
   canvas.draw_rect(Rect2(-8,-2,16,14),edge)
   canvas.draw_rect(Rect2(-8,-2,16,11),tint)
   canvas.draw_line(Vector2(-5,-5),Vector2(-5,6),Color("fff3bc"),2,true)
   canvas.draw_circle(Vector2(4,4),3,lit,true,-1,true)
  "ember_tea":
   # Fired clay cup, amber infusion and a curl of emberroot.
   canvas.draw_arc(Vector2(10,2),6,-PI*.55,PI*.55,18,Color("b5683c"),3.,true)
   canvas.draw_colored_polygon(PackedVector2Array([Vector2(-13,-4),Vector2(10,-4),Vector2(8,11),Vector2(3,14),Vector2(-7,14),Vector2(-11,10)]),Color("84422e"))
   canvas.draw_colored_polygon(PackedVector2Array([Vector2(-12,-3),Vector2(5,-3),Vector2(2,11),Vector2(-8,10)]),Color("cf7040"))
   canvas.draw_line(Vector2(-11,3),Vector2(9,3),Color("f3bd79"),2.3,true)
   canvas.draw_set_transform(p,0,Vector2(s,s*.36))
   canvas.draw_circle(Vector2(-1,-11),12,Color("ffd998"),true,-1,true)
   canvas.draw_circle(Vector2(-1,-11),10,Color("952c18"),true,-1,true)
   canvas.draw_set_transform(p,0,Vector2.ONE*s)
   canvas.draw_arc(Vector2(-4,-4),3,.1,PI,10,Color("ffae3a"),1.6,true)
   canvas.draw_line(Vector2(3,-4),Vector2(10,-15),Color("fb874f"),2.7,true)
   for x in [-7,-2]: canvas.draw_line(Vector2(x,-10),Vector2(x+2,-15),Color("f6dfb9"),1.3,true)
  "coffee":
   canvas.draw_arc(Vector2(8,3),5,-PI*.6,PI*.6,15,tint,2.6,true)
   canvas.draw_colored_polygon(PackedVector2Array([Vector2(-11,-4),Vector2(8,-4),Vector2(6,11),Vector2(-8,11)]),tint)
   canvas.draw_rect(Rect2(-10,-1,17,4),edge)
   for i in [-5,1]: canvas.draw_line(Vector2(i,-8),Vector2(i+2,-13),lit,1.6,true)
  "haunch","seared","ribs":
   if id=="ribs":
    for i in [-7,0,7]:
     canvas.draw_line(Vector2(i-3,11),Vector2(i+3,-11),WHITE,3.,true)
     canvas.draw_line(Vector2(i-1,5),Vector2(i+2,-6),tint,6.,true)
   else:
    canvas.draw_line(Vector2.ZERO,Vector2(9,9),WHITE,4.,true)
    for v in [Vector2(10,7),Vector2(7,10)]: canvas.draw_circle(v,2.6,WHITE,true,-1,true)
    canvas.draw_circle(Vector2(-4,-4),10,edge,true,-1,true)
    canvas.draw_circle(Vector2(-5,-5),8,tint,true,-1,true)
    if id=="seared":
     for i in [-3,2]: canvas.draw_line(Vector2(i-7,-1),Vector2(i-1,-9),edge,2.,true)
    else: canvas.draw_circle(Vector2(-6,-6),3,lit,true,-1,true)
  _:
   canvas.draw_colored_polygon(PackedVector2Array([Vector2(-14,-2),Vector2(14,-2),Vector2(8,9),Vector2(4,11),Vector2(-4,11),Vector2(-8,9)]),edge)
   for i in [-7,0,7]: canvas.draw_circle(Vector2(i,-3),4.4,tint if i!=0 or id!="stew" else Color("caef9a"),true,-1,true)
   canvas.draw_line(Vector2(-14,-2),Vector2(14,-2),lit,2.6,true)
   for i in [-5,2]: canvas.draw_line(Vector2(i,-10),Vector2(i+2,-14),lit,1.4,true)
 canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
