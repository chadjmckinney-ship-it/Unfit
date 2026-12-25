extends Control

const ICE=Color("88ffe2")
const WHITE=Color("edf6f6")
const DIM=Color("abc4cd")
const RED=Color("ff9884")
const GOLD=Color("ffc482")
const LINE=Color("30515e")
const INK=Color("071b24")
const PAGE_SIZE=6
var game
var hud
var groups=["All"]
var category="All"
var selected=0
var filtered=[]
var page=0
var tabs=[]
var cards=[]
var action
var close_button
var prev_button
var next_button

func setup(g):
 game=g
 hud=g.hud
 hide()
 size=Vector2(1280,720)
 mouse_filter=MOUSE_FILTER_IGNORE
 get_viewport().size_changed.connect(layout)
 layout()
 for recipe in game.RECIPES:
  var group=recipe.get("group","Other")
  if not groups.has(group): groups.append(group)
 var width=600./groups.size()
 for i in groups.size():
  tabs.append(hit(105+i*width,147,width-7,44,browse.bind(groups[i])))
 for i in PAGE_SIZE:
  cards.append(hit(105+i%2*300,205+i/2*108,292,99,pick.bind(i)))
 close_button=hit(1050,69,125,45,game.resume_play)
 action=hit(751,516,396,53,craft)
 prev_button=hit(507,531,90,40,turn.bind(-1))
 next_button=hit(605,531,92,40,turn.bind(1))

func layout():
 var area=get_viewport_rect().size
 var factor=minf(area.x/1280.,area.y/720.)
 scale=Vector2.ONE*factor
 position=(area-size*factor)*.5

func hit(x,y,w,h,callback):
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

func open():
 show()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 browse(category)

func browse(group):
 category=group
 filtered.clear()
 for i in game.RECIPES.size():
  if group=="All" or game.RECIPES[i].get("group","Other")==group:
   filtered.append(i)
 select(selected if selected in filtered else filtered[0])

func select(index):
 if index<0 or index>=game.RECIPES.size(): return
 selected=index
 if not index in filtered:
  browse(game.RECIPES[index].get("group","Other"))
  return
 page=filtered.find(index)/PAGE_SIZE
 for i in cards.size():
  cards[i].visible=page*PAGE_SIZE+i<filtered.size()
  cards[i].size.y=315 if filtered.size()<=2 else 99
 prev_button.visible=page>0
 next_button.visible=(page+1)*PAGE_SIZE<filtered.size()
 refresh()

func refresh():
 action.disabled=not game.can_craft(game.RECIPES[selected])
 action.mouse_default_cursor_shape=Control.CURSOR_ARROW if action.disabled else Control.CURSOR_POINTING_HAND
 queue_redraw()

func turn(direction):
 var index=(page+direction)*PAGE_SIZE
 if index>=0 and index<filtered.size(): select(filtered[index])

func pick(slot):
 var index=page*PAGE_SIZE+slot
 if index<filtered.size(): select(filtered[index])

func craft():
 if game.mode!="bench" or action.disabled: return false
 var result=game.craft_recipe(selected)
 refresh()
 return result

func shortcut(key):
 if key in [KEY_ESCAPE,KEY_E,KEY_B,KEY_TAB]:
  game.resume_play()
 elif key in [KEY_ENTER,KEY_SPACE]:
  craft()
 elif key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
  var step=-1 if key in [KEY_W,KEY_UP] else 1
  select(filtered[posmod(filtered.find(selected)+step,filtered.size())])
 elif key>=KEY_1 and key<=KEY_9:
  select(key-KEY_1)

func _process(_delta):
 if visible: queue_redraw()

func text_at(x,y,s,px=16,c=WHITE,font=null,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
 draw_string(font if font else hud.regular,Vector2(x,y),s,align,w,px,c)

func tag(x,y,s,c=ICE):
 text_at(x,y,s,14,c,hud.mono)

func box(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),c)

func button(b,title,primary=false):
 if not b.visible: return
 var bg=ICE if primary else Color("183847")
 var ink=INK if primary else WHITE
 if b.is_hovered():
  bg=Color("c2fff1")
  ink=INK
 if b.disabled:
  bg=Color("173340")
  ink=DIM
 draw_rect(b.get_rect(),bg)
 text_at(b.position.x,b.position.y+b.size.y*.5+6,title,18,ink,hud.bold,b.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func _draw():
 if not visible: return
 var area=get_viewport_rect().size/scale
 draw_rect(Rect2((size-area)*.5,area),Color("020e1abe"))
 box(72,36,1136,648,Color("071925fb"))
 box(72,36,1136,2,LINE)
 box(72,36,146,3,ICE)
 tag(105,75,"FIELD GEAR    /    FABRICATION")
 text_at(102,117,"Workbench",37,WHITE,hud.bold)
 button(close_button,"Close   ×")
 for i in tabs.size():
  var tab=tabs[i]
  var active=groups[i]==category
  var bg=Color("183f4a" if active else "102735")
  draw_rect(tab.get_rect(),Color("225064") if tab.is_hovered() else bg)
  if active: box(tab.position.x,188,tab.size.x,3,ICE)
  text_at(tab.position.x,175,groups[i],18,ICE if active else WHITE,hud.bold,tab.size.x,HORIZONTAL_ALIGNMENT_CENTER)
 for i in cards.size():
  if cards[i].visible: card(cards[i],filtered[page*PAGE_SIZE+i])
 button(prev_button,"Prev")
 button(next_button,"Next")
 tag(105,562,"1–6  SELECT     W / S  BROWSE     ENTER  CRAFT",DIM)
 details(game.RECIPES[selected])
 box(105,595,1070,1,LINE)
 if game.message_time>0. and (game.channel=="WORKBENCH" or game.channel=="MARA   /   SHIP AI"):
  tag(105,619,game.channel)
  draw_multiline_string(hud.regular,Vector2(105,642),game.message,HORIZONTAL_ALIGNMENT_LEFT,1068,16,2,WHITE)
 else:
  tag(105,622,"IN PACK")
  for k in game.bag.size():
   var x=105+k*180
   box(x,641,9,9,Color(game.TINT[k]))
   text_at(x+17,653,game.LABELS[k],16,DIM)
   text_at(x+108,653,str(game.bag[k]),17,WHITE,hud.bold,47,HORIZONTAL_ALIGNMENT_RIGHT)

func card(b,index):
 var r=game.RECIPES[index]
 var x=b.position.x
 var y=b.position.y
 var active=index==selected
 var owned=game.has_gear(r.id)
 var ready=game.can_craft(r)
 var bg=Color("173e49" if active else "102735")
 draw_rect(b.get_rect(),Color("215062") if b.is_hovered() else bg)
 if active: draw_rect(b.get_rect(),ICE,false,2.)
 if b.size.y>100:
  tag(x+18,y+29,"%d   /   %s"%[index+1,r.get("group","Other").to_upper()],DIM)
  draw_circle(Vector2(x+146,y+124),79,Color("081d2b"),true,-1,true)
  illustration(r.id,Vector2(x+146,y+124),1.52)
  text_at(x+5,y+246,r.name,22,WHITE,hud.bold,282,HORIZONTAL_ALIGNMENT_CENTER)
  var state="Crafted" if owned else ("Ready to craft" if ready else "Missing materials")
  text_at(x+5,y+282,state,17,GOLD if owned else (ICE if ready else RED),hud.bold,282,HORIZONTAL_ALIGNMENT_CENTER)
  return
 draw_circle(Vector2(x+50,y+50),37,Color("081d2b"),true,-1,true)
 illustration(r.id,Vector2(x+50,y+50),.74)
 tag(x+99,y+25,"%d   /   %s"%[index+1,r.get("group","Other").to_upper()],DIM)
 text_at(x+98,y+54,r.name,18,WHITE,hud.bold,190)
 var status="Crafted" if owned else ("Ready to craft" if ready else "Missing materials")
 text_at(x+99,y+80,status,15,GOLD if owned else (ICE if ready else RED),hud.bold)

func details(r):
 box(722,147,453,432,Color("0d2735"))
 box(722,147,453,2,LINE)
 draw_circle(Vector2(809,230),62,Color("081d2b"),true,-1,true)
 draw_arc(Vector2(809,230),62,0,TAU,64,LINE,1.5,true)
 illustration(r.id,Vector2(809,230),1.25)
 tag(891,190,r.get("group","Other").to_upper())
 text_at(890,222,r.name,24,WHITE,hud.bold,269)
 draw_multiline_string(hud.regular,Vector2(891,250),r.desc,HORIZONTAL_ALIGNMENT_LEFT,258,16,3,DIM)
 box(751,312,396,1,LINE)
 var owned=game.has_gear(r.id)
 tag(751,341,"MATERIALS USED" if owned else "MATERIALS")
 if owned:
  text_at(1035,341,"COST",14,DIM,hud.mono,112,HORIZONTAL_ALIGNMENT_RIGHT)
 else:
  for i in 3:
   text_at(921+i*79,341,["HAVE","NEED","SHORT"][i],14,DIM,hud.mono,68,HORIZONTAL_ALIGNMENT_RIGHT)
 var row=0
 for k in r.cost.size():
  if r.cost[k]==0: continue
  var count=game.bag[k]
  var want=r.cost[k]
  var shortfall=0 if owned else maxi(0,want-count)
  var y=377+row*38
  box(751,y-12,10,10,Color(game.TINT[k]))
  text_at(771,y,game.LABELS[k],18,RED if shortfall else WHITE,hud.bold)
  if owned:
   text_at(1035,y,str(want),18,WHITE,hud.mono,112,HORIZONTAL_ALIGNMENT_RIGHT)
  else:
   for i in 3:
    var value=[str(count),str(want),str(shortfall) if shortfall else "—"][i]
    text_at(921+i*79,y,value,18,RED if shortfall else (ICE if i==0 else WHITE),hud.mono,68,HORIZONTAL_ALIGNMENT_RIGHT)
  row+=1
 if owned: tag(751,495,"ALREADY CRAFTED",GOLD)
 elif action.disabled: tag(751,495,"MISSING MATERIALS",RED)
 else: tag(751,495,"ALL MATERIALS AVAILABLE")
 button(action,"Crafted" if owned else "Craft",true)

# Small vector equipment illustrations for the recipe list and inspection pane.
func shape(coords,color):
 var polygon=PackedVector2Array()
 for i in range(0,coords.size(),2): polygon.append(Vector2(coords[i],coords[i+1]))
 draw_colored_polygon(polygon,Color(color))

func stroke(a,b,c,d,color,width=2.):
 draw_line(Vector2(a,b),Vector2(c,d),Color(color),width,true)

func illustration(id,p,s):
 draw_set_transform(p,0,Vector2.ONE*s)
 match id:
  "cutter_mk2":
   shape([-26,2,-5,8,-14,35,-28,31],"51697a")
   shape([-23,7,-11,11,-17,30,-26,28],"283c4c")
   shape([-35,-16,0,-22,16,-14,8,6,-19,13,-35,4],"859fab")
   shape([-35,-16,0,-22,16,-14,-17,-6],"cededc")
   shape([-35,-16,-17,-6,-19,13,-35,4],"4c6577")
   shape([-10,-11,11,-15,8,5,-12,9],"d67743")
   for x in [-6,-1,4]: stroke(x,-7,x-1,3,"60362a",2.5)
   shape([10,-14,32,-19,32,-4,9,3],"476577")
   shape([10,-14,27,-21,32,-19,16,-12],"a3bbc1")
   stroke(28,-17,28,-4,"74ffed",4.)
   stroke(33,-12,42,-15,"94ffef",2.2)
   stroke(-30,-6,-23,-2,"88ffe2",3.)
  "scanner_mk2":
   shape([-41,-11,-22,-22,17,-24,40,-12,35,15,11,22,2,13,-12,14,-24,21,-37,15],"617786")
   shape([-38,-11,-19,-19,18,-20,35,-11,31,10,13,17,3,8,-12,9,-23,16,-33,10],"145366")
   shape([-31,-9,-15,-15,20,-16,29,-10,5,3,-9,3,-25,10],"29aeaf")
   shape([-15,-15,2,-15,-16,6,-24,10,-28,0],"8efbea")
   stroke(-35,-11,-18,-19,"ddecf2",3.)
   stroke(-18,-19,18,-21,"ddecf2",3.)
   for x in [-39,35]: box(x,-5,6,14,GOLD)
   stroke(10,-3,22,-3,"baffee",1.7)
   stroke(16,-9,16,3,"baffee",1.7)
  "spear":
   stroke(-32,34,21,-19,"754435",6.)
   stroke(-34,33,20,-21,"eab37e",2.)
   shape([10,-16,16,-29,36,-38,28,-16,18,-9],"86a7b3")
   shape([10,-16,16,-29,36,-38,15,-14],"daedef")
   stroke(15,-14,34,-36,"98ffea",1.7)
   for n in 4: stroke(5+n*2,-10-n*2,12+n*2,-3-n*2,"ffc97d",2.)
   for n in 4: stroke(-22+n*2,18-n*2,-17+n*2,23-n*2,"633c35",2.)
  "sling":
   stroke(-5,35,0,2,"865744",11.)
   stroke(-2,5,-18,-9,"d9a26c",8.)
   stroke(-18,-8,-24,-29,"b07952",8.)
   stroke(0,5,16,-7,"d9a26c",8.)
   stroke(16,-7,25,-29,"b07952",8.)
   for x in [-25,25]:
    stroke(x,-27,0,-11,"f2cd91",2.7)
    stroke(x-4,-27,x+4,-27,"7cf6de",4.)
   for n in 5: stroke(-9,13+n*4,2,15+n*4,"ffc075",2.)
   draw_circle(Vector2(0,-15),8,Color("8da5b4"),true,-1,true)
   shape([-7,-18,0,-23,6,-19,0,-15],"c0d5de")
   stroke(-9,-11,9,-11,"81492e",5.)
  "hide_vest":
   for side in [-1,1]:
    draw_set_transform(p,0,Vector2(s*side,s))
    shape([2,-16,12,-32,25,-28,21,-8,29,1,25,32,3,35],"a46042")
    shape([2,-16,12,-32,25,-28,22,-13,4,-1],"dd9c64")
    shape([4,2,19,-7,24,1,20,14,4,18],"b9764c")
    stroke(24,-28,21,-10,"ffd199",2.)
    stroke(4,27,24,25,"553539",7.)
   draw_set_transform(p,0,Vector2.ONE*s)
   for y in [-9,3,15]: stroke(-6,y,6,y,"ffe3af",2.6)
   box(-6,23,12,7,ICE)
  "hide_cloak":
   shape([0,-37,18,-27,21,-12,35,28,10,36,-34,29,-22,-13,-15,-28],"854636")
   shape([-8,-14,-17,32,-33,28,-21,-11],"d68d57")
   shape([10,-12,24,31,34,27,21,-12],"b66a46")
   shape([1,-7,10,36,-14,32],"bd754f")
   shape([-26,-11,-17,-29,0,-38,18,-29,26,-10,2,2],"e6a972")
   shape([-16,-17,-9,-28,1,-31,11,-25,16,-16,0,-8],"492e32")
   shape([-6,-8,0,-14,6,-8,0,-1],"8bffe1")
   stroke(-30,24,-14,28,"f6c28a",2.)
   stroke(12,31,32,23,"f6c28a",2.)
  _: draw_circle(Vector2.ZERO,14,ICE)
 draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
