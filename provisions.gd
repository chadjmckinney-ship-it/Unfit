extends "res://scroll_menu.gd"

# Native buttons handle focus, mouse capture and release. All positions use the
# same 1280 x 720 design space as the HUD so the drawings and hit areas scale together.
const ICE=Color("88ffe2")
const WHITE=Color("edf6f6")
const DIM=Color("abc4cd")
const RED=Color("ff947c")
const DARK=Color("071c25")
const LINE=Color("284854")
const TONES={"capfruit":"ffac53","reed_heart":"c1ef80","emberroot":"ff7554","coffee":"f4ca98","juice":"ffad49","roast":"ffb866","broth":"d7e589","mash":"ff8b52","stew":"ffc574","seared":"ed9176","ribs":"ff966b","haunch":"ee9a86","antivenom":"c6e04f","bandage":"f0dfc4","health_drink":"ff6a4d"}
var pantry
var cooking=false
var linked=false
var rows=[]
var selected=0
var close_button
var action
var batch
var station=""
var previous={}

func setup(g):
 setup_grid(g,Rect2(146,177,520,346),Vector2(1068,656))
 close_button=hit(1012,73,119,43,game.resume_play)
 action=hit(733,521,182,50,use_selected.bind(false))
 batch=hit(925,521,177,50,use_selected.bind(true))

func open(which):
 cooking=which=="cook"
 linked=not game.inventory.reachable().is_empty()
 pantry=game.food
 station=game.near_fixture() if cooking else ""
 rows=pantry.cooked(station) if cooking else pantry.FOODS.filter(func(d): return pantry.pantry[d.id]>0 or pantry.shown(d))
 if rows.is_empty():
  game.resume_play()
  return
 if not cooking:
  for id in pantry.PARTS:
   if id=="haunch" or pantry.seen.has(id) or pantry.pantry[id]>0: rows.append({"id":id,"name":pantry.PARTS[id],"raw":true})
 var first=-1
 var remembered=-1
 populate(station,rows.size(),1 if cooking else 2,Vector2(520 if cooking else 256,45),Vector2(8,5),select)
 for i in rows.size():
  var d=rows[i]
  if d.id==previous.get(station,""): remembered=i
  if first<0 and (pantry.can_cook(d,station) if cooking else pantry.pantry[d.id]>0): first=i
 selected=remembered if remembered>=0 else maxi(first,0)
 reveal(selected)
 action.size.x=182 if cooking else 369
 batch.visible=cooking
 show()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 refresh()

func select(i):
 selected=i
 previous[station]=rows[i].id
 reveal(i)
 refresh()

func blocked(d):
 if cooking: return "" if pantry.can_cook(d,station) else "Missing ingredients"
 if d.get("raw",false): return "Cook this ingredient first"
 if pantry.pantry[d.id]<=0: return "None in pack"
 return ""

func refresh():
 sheet.queue_redraw()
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
 # While the list leaves room for it
 if station=="heater" and rows.size()<5:
  box(146,397,532,1,LINE)
  tag(146,427,"OUTPOST KITCHEN")
  text_at(146,456,"Build a Salvaged Range for stews, teas and Cindercap",17,DIM)
  text_at(146,480,"specialties made with Glowcaps and spore powder.",17,DIM)
 draw_details(rows[selected])
 draw_status()
 box(146,601,985,1,LINE)
 if game.message_time>0:
  tag(146,625,game.channel)
  draw_multiline_string(hud.regular,Vector2(146,648),game.message,HORIZONTAL_ALIGNMENT_LEFT,983,16,2,WHITE)
 else:
  var verb="BREW" if pantry.is_drink(rows[selected].id) else "COOK"
  var hint="SCROLL   /   ↑ ↓ SELECT   /   ENTER "+verb+" ONE" if bar.visible else "CLICK TO SELECT   /   1–3 COOK ONE"
  tag(146,640,hint+"   /   ESC TO CLOSE",DIM)

func draw_card(i):
 var d=rows[i]
 var b=cards[i]
 var x=b.position.x
 var y=b.position.y
 var owned=pantry.pantry[d.id]
 var portions=pantry.servings(d,station) if cooking else 0
 var ready=portions>0 if cooking else owned>0
 var on=i==selected
 var hot=b.is_hovered()
 var color=WHITE if ready or on or hot else Color("91a8b6")
 var bg=Color("173f49") if on else Color("102735")
 if hot: bg=Color("225064" if on else "193c50")
 canvas.draw_rect(b.get_rect(),bg)
 if on or hot: box(x,y,3,b.size.y,ICE if on else DIM)
 y+=b.size.y*.5-26
 if i<10 and not d.get("raw",false):
  tag(x+12,y+31,str((i+1)%10),ICE if on else DIM)
 icon(d.id,Vector2(x+49,y+26),.91,canvas)
 text_at(x+73,y+32,d.name,17,color,hud.bold,253 if cooking else 151)
 var end=397 if cooking else 249
 text_at(x+end-53,y+32,"×%d"%owned,16,ICE if owned else DIM,hud.mono,53,HORIZONTAL_ALIGNMENT_RIGHT)
 if cooking:
  text_at(x+413,y+32,str(portions) if ready else "Missing",16,ICE if ready else RED,hud.mono,94,HORIZONTAL_ALIGNMENT_RIGHT)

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
  tag(733,285,"EFFECTS    /    %d MIN"%roundi(pantry.lasts(d)/60.) if d.secs>0. else "EFFECTS")
  var effects=pantry.effects(d) if d.secs>0. else [pantry.effect_text(d)]
  if pantry.meal_healing(d)>0.:
   text_at(733,313,", ".join(effects.slice(0,2)),18)
   text_at(733,338,effects[2],17,ICE)
  else:
   draw_multiline_string(hud.regular,Vector2(733,313),", ".join(effects),HORIZONTAL_ALIGNMENT_LEFT,369,18,2,WHITE)
  if cooking: draw_ingredients(d)
  else:
   tag(733,376,"MEAL STATUS")
   var description="Either food slot accepts any dish."
   if d.secs<=0.: description="Takes no food or drink slot."
   elif pantry.is_drink(d.id): description="Replaces your current drink."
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
 var y=392
 for id in d.need:
  var qty=pantry.available(id)
  var name=pantry.ingredient_name(id)
  var ink=RED if qty<d.need[id] else WHITE
  icon(id,Vector2(747,y-6),.68)
  text_at(773,y,name,17,ink)
  text_at(990,y,"%d / %d"%[qty,d.need[id]],17,RED if qty<d.need[id] else ICE,hud.mono,110,HORIZONTAL_ALIGNMENT_RIGHT)
  y+=28

func draw_status():
 tag(146,552,("PACK + STORAGE" if linked else "INGREDIENTS ON HAND") if cooking else "ACTIVE MEALS    /    %d OF %d"%[pantry.active.size(),pantry.SLOTS],DIM)
 if cooking:
  var x=146
  # What you have that goes into something here, as much of it as fits under the list
  var wanted=(["capfruit","reed_heart","emberroot","glowcap","spore_powder","salt"]+pantry.PARTS.keys()).filter(func(id): return pantry.available(id)>0 and rows.any(func(recipe): return recipe.need.has(id)))
  var room=mini(wanted.size(),8 if wanted.size()<=8 else 7)
  if room==0: text_at(x,584,"None yet",16,DIM)
  elif wanted.size()>room: text_at(x+room*66,584,"+%d more"%(wanted.size()-room),16,DIM)
  for id in wanted.slice(0,room):
   icon(id,Vector2(x+14,578),.70)
   text_at(x+33,584,"×"+str(pantry.available(id)),16,WHITE,hud.bold)
   x+=88 if room<7 else 66
  return
 for i in pantry.SLOTS+1:
  var x=146+i*135
  var value="Empty"
  var ratio=0.
  var m=pantry.serving(i)
  if m:
   var d=pantry.def(m.id)
   value=d.short+" "+hud.clock(ceili(m.left))
   ratio=m.left/pantry.lasts(d)
  elif i==pantry.SLOTS: value="NO DRINK"
  tag(x,577,value,WHITE if ratio>0 else DIM)
  box(x,586,119,3,LINE)
  box(x,586,119*clampf(ratio,0.,1.),3,ICE if i<pantry.SLOTS else hud.ORANGE)

const ItemIcons=preload("res://item_icons.gd")
# All icons share a 40-unit canvas for the rows, detail panel and ingredient list.
func icon(id,p,s,target=self):
 if ItemIcons.draw(target,id,p,42.*s): return
 if id in REGIONAL:
  regional_icon(target,id,p,s)
  return
 target.draw_set_transform(p,0,Vector2.ONE*s)
 var tint=Color(TONES.get(id,"88ffe2"))
 var edge=tint.darkened(.41)
 var lit=tint.lightened(.35)
 target.draw_circle(Vector2.ZERO,19,Color("061921"),true,-1,true)
 match id:
  "capfruit":
   for v in [Vector2(-6,-3),Vector2(6,-3),Vector2(0,6)]:
    target.draw_circle(v,6.5,edge,true,-1,true)
    target.draw_circle(v+Vector2(-1,-1),5.4,tint,true,-1,true)
    target.draw_circle(v+Vector2(-2,-3),1.6,lit,true,-1,true)
   target.draw_colored_polygon(PackedVector2Array([Vector2(0,-8),Vector2(4,-15),Vector2(12,-14),Vector2(7,-9)]),Color("bced8b"))
  "reed_heart","emberroot":
   for i in range(-1,2):
    var top=Vector2(i*11,abs(i)*7-15)
    var foot=Vector2(i*3,13-abs(i)*3)
    var center=(top+foot)*.5
    target.draw_colored_polygon(PackedVector2Array([foot,center+Vector2(-5,0),top,center+Vector2(5,0)]),tint if i==0 else edge)
    target.draw_line(foot,top,lit,1.4,true)
  "antivenom":
   # A stoppered vial, until it has a painting of its own
   target.draw_rect(Rect2(-4,-17,8,6),Color("8a5a3c"))
   target.draw_rect(Rect2(-6,-11,12,3),Color("d5e6e4"))
   target.draw_colored_polygon(PackedVector2Array([Vector2(-5,-8),Vector2(5,-8),Vector2(8,-3),Vector2(8,11),Vector2(5,15),Vector2(-5,15),Vector2(-8,11),Vector2(-8,-3)]),Color("a9cfcf"))
   target.draw_colored_polygon(PackedVector2Array([Vector2(-6.5,-1),Vector2(6.5,-1),Vector2(6.5,10.5),Vector2(4.2,13.4),Vector2(-4.2,13.4),Vector2(-6.5,10.5)]),edge)
   target.draw_colored_polygon(PackedVector2Array([Vector2(-6.5,-1),Vector2(3,-1),Vector2(3,12),Vector2(-4.2,13.4),Vector2(-6.5,10.5)]),tint)
   target.draw_line(Vector2(-4,1),Vector2(-4,9),lit,1.8,true)
  "bandage":
   # A roll of woven reed with its end hanging loose, until it has a painting of its own
   target.draw_colored_polygon(PackedVector2Array([Vector2(-3,8),Vector2(14,8),Vector2(16,14),Vector2(0,14.5)]),edge)
   target.draw_colored_polygon(PackedVector2Array([Vector2(-4,-12),Vector2(8,-12),Vector2(8,11),Vector2(-4,11)]),tint)
   target.draw_set_transform(p+Vector2(8,-.5)*s,0,Vector2(s*.5,s))
   target.draw_circle(Vector2.ZERO,11.5,tint.darkened(.16),true,-1,true)
   target.draw_set_transform(p+Vector2(-4,-.5)*s,0,Vector2(s*.5,s))
   target.draw_circle(Vector2.ZERO,11.5,lit,true,-1,true)
   for r in [8.5,5.5,2.5]: target.draw_arc(Vector2.ZERO,r,0,TAU,24,edge,1.5,true)
   target.draw_set_transform(p,0,Vector2.ONE*s)
   for y in [-6.,0.,6.]: target.draw_line(Vector2(3,y),Vector2(12,y),tint.darkened(.22),1.1,true)
   target.draw_rect(Rect2(5,-3,3.4,6),Color("e0503f"))
   target.draw_rect(Rect2(3.7,-1.7,6,3.4),Color("e0503f"))
  "health_drink":
   # A round flask of red amber
   target.draw_rect(Rect2(-4,-18,8,5),Color("8a5a3c"))
   target.draw_rect(Rect2(-3.4,-13,6.8,8),Color("a9cfcf"))
   target.draw_circle(Vector2(0,4),11.5,Color("a9cfcf"),true,-1,true)
   target.draw_circle(Vector2(0,4),10,edge,true,-1,true)
   target.draw_circle(Vector2(-1,3.4),8.6,tint,true,-1,true)
   target.draw_rect(Rect2(-1.8,-1.5,3.6,11),Color("fff0dc"))
   target.draw_rect(Rect2(-5.5,2.2,11,3.6),Color("fff0dc"))
   target.draw_arc(Vector2(0,4),8.6,PI*.95,PI*1.3,10,lit,1.8,true)
  "juice":
   target.draw_rect(Rect2(-5,-16,10,4),Color("65cdb4"))
   target.draw_colored_polygon(PackedVector2Array([Vector2(-4,-12),Vector2(4,-12),Vector2(4,-8),Vector2(10,-3),Vector2(10,11),Vector2(7,14),Vector2(-7,14),Vector2(-10,11),Vector2(-10,-3),Vector2(-4,-8)]),Color("b5dde0"))
   target.draw_rect(Rect2(-8,-2,16,14),edge)
   target.draw_rect(Rect2(-8,-2,16,11),tint)
   target.draw_line(Vector2(-5,-5),Vector2(-5,6),Color("fff3bc"),2,true)
   target.draw_circle(Vector2(4,4),3,lit,true,-1,true)
  "ember_tea":
   # Fired clay cup, amber infusion and a curl of emberroot.
   target.draw_arc(Vector2(10,2),6,-PI*.55,PI*.55,18,Color("b5683c"),3.,true)
   target.draw_colored_polygon(PackedVector2Array([Vector2(-13,-4),Vector2(10,-4),Vector2(8,11),Vector2(3,14),Vector2(-7,14),Vector2(-11,10)]),Color("84422e"))
   target.draw_colored_polygon(PackedVector2Array([Vector2(-12,-3),Vector2(5,-3),Vector2(2,11),Vector2(-8,10)]),Color("cf7040"))
   target.draw_line(Vector2(-11,3),Vector2(9,3),Color("f3bd79"),2.3,true)
   target.draw_set_transform(p,0,Vector2(s,s*.36))
   target.draw_circle(Vector2(-1,-11),12,Color("ffd998"),true,-1,true)
   target.draw_circle(Vector2(-1,-11),10,Color("952c18"),true,-1,true)
   target.draw_set_transform(p,0,Vector2.ONE*s)
   target.draw_arc(Vector2(-4,-4),3,.1,PI,10,Color("ffae3a"),1.6,true)
   target.draw_line(Vector2(3,-4),Vector2(10,-15),Color("fb874f"),2.7,true)
   for x in [-7,-2]: target.draw_line(Vector2(x,-10),Vector2(x+2,-15),Color("f6dfb9"),1.3,true)
  "coffee":
   target.draw_arc(Vector2(8,3),5,-PI*.6,PI*.6,15,tint,2.6,true)
   target.draw_colored_polygon(PackedVector2Array([Vector2(-11,-4),Vector2(8,-4),Vector2(6,11),Vector2(-8,11)]),tint)
   target.draw_rect(Rect2(-10,-1,17,4),edge)
   for i in [-5,1]: target.draw_line(Vector2(i,-8),Vector2(i+2,-13),lit,1.6,true)
  "haunch","seared","ribs":
   if id=="ribs":
    for i in [-7,0,7]:
     target.draw_line(Vector2(i-3,11),Vector2(i+3,-11),WHITE,3.,true)
     target.draw_line(Vector2(i-1,5),Vector2(i+2,-6),tint,6.,true)
   else:
    target.draw_line(Vector2.ZERO,Vector2(9,9),WHITE,4.,true)
    for v in [Vector2(10,7),Vector2(7,10)]: target.draw_circle(v,2.6,WHITE,true,-1,true)
    target.draw_circle(Vector2(-4,-4),10,edge,true,-1,true)
    target.draw_circle(Vector2(-5,-5),8,tint,true,-1,true)
    if id=="seared":
     for i in [-3,2]: target.draw_line(Vector2(i-7,-1),Vector2(i-1,-9),edge,2.,true)
    else: target.draw_circle(Vector2(-6,-6),3,lit,true,-1,true)
  _:
   target.draw_colored_polygon(PackedVector2Array([Vector2(-14,-2),Vector2(14,-2),Vector2(8,9),Vector2(4,11),Vector2(-4,11),Vector2(-8,9)]),edge)
   for i in [-7,0,7]: target.draw_circle(Vector2(i,-3),4.4,tint if i!=0 or id!="stew" else Color("caef9a"),true,-1,true)
   target.draw_line(Vector2(-14,-2),Vector2(14,-2),lit,2.6,true)
   for i in [-5,2]: target.draw_line(Vector2(i,-10),Vector2(i+2,-14),lit,1.4,true)
 target.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

# Use the painted pantry art at every scale. Garnishes and flask bands
# distinguish the regional dishes even at toolbar size.
const REGIONAL={
 "breakwater_roast":["seared","ffaf65","ffcf53"],
 "cinder_steak":["seared","ffebe1","5ceaff"],"spore_ribs":["ribs","ffdfac","ffc32e"],"salt_ribs":["ribs","fff4ea","f4efe8"],
 "glowcap_medley":["broth","88eecf","62edff"],"stuffed_capfruit":["roast","ffbda1","80fff4"],
 "hunter_stew":["stew","ffdcc8","ffb030"],"glowcap_nectar":["juice","63faff","6fffff"],
 "spore_tonic":["juice","d2fa62","c4ff59"],"ember_rush":["juice","ff8451","ff6030"]}

func regional_icon(target,id,p,s):
 var style=REGIONAL[id]
 var accent=Color(style[2])
 var flask=style[0]=="juice"
 target.draw_set_transform(p,0.,Vector2.ONE*s)
 var tex=ItemIcons.texture(style[0])
 if tex:
  var tint=Color(style[1])
  if flask:
   # Compensate for the amber glass of the original juice bottle.
   tint={"glowcap_nectar":Color(.16,1.65,6.),"spore_tonic":Color(.56,1.55,.65),"ember_rush":Color(1.2,.45,.55)}[id]
  target.draw_texture_rect(tex,Rect2(-21,-21,42,42),false,tint)
 if flask:
  target.draw_line(Vector2(-11,0),Vector2(11,0),Color("311d16"),5.,true)
  target.draw_line(Vector2(-11,-1),Vector2(11,-1),accent,1.4,true)
  var glyph={"glowcap_nectar":"glowcap","spore_tonic":"spore_powder","ember_rush":"emberroot"}[id]
  var badge=ItemIcons.texture(glyph)
  target.draw_circle(Vector2(0,5),8.,Color("19262a"),true,-1.,true)
  target.draw_arc(Vector2(0,5),8.,0,TAU,24,Color("f3c37b"),1.,true)
  if badge: target.draw_texture_rect(badge,Rect2(-7,-2,14,14),false)
 else:
  var garnish=ItemIcons.texture("glowcap")
  if garnish and not id in ["spore_ribs","salt_ribs"]:
   var r=Rect2(-14,-18,26,22) if id=="glowcap_medley" else Rect2(1,-9,16,15)
   if id=="cinder_steak": r.position=Vector2(-19,1)
   target.draw_texture_rect(garnish,r,false)
  if id in ["hunter_stew","spore_ribs","salt_ribs","stuffed_capfruit"]:
   for v in [Vector2(-10,-4),Vector2(-6,4),Vector2(-3,-7),Vector2(-7,0),Vector2(0,7),Vector2(4,4),Vector2(8,-4)]:
    target.draw_circle(v,1.5,Color("532304"),true,-1.,true)
    target.draw_circle(v,1.,accent.lightened(.33),true,-1.,true)
 target.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
