extends "res://scroll_menu.gd"

const ICE=Color("88ffe2")
const WHITE=Color("edf6f6")
const DIM=Color("abc4cd")
const RED=Color("ff9884")
const GOLD=Color("ffc482")
const LINE=Color("30515e")
const INK=Color("071b24")
var groups=["All"]
var category="All"
var selected=0
var supply=[]
var linked=false
var filtered=[]
var tabs=[]
var action
var close_button
var upgrade_button
# Looking at what the bench itself could become, in place of a recipe
var improving=false
# When the last piece of gear was made or raised. A double click must not also buy the next level
var settled=-1000
var made=""
const SETTLE=600

func setup(g):
 setup_grid(g,Rect2(99,205,592,315),Vector2(1152,664))
 for recipe in game.RECIPES:
  var group=recipe.get("group","Other")
  if not groups.has(group): groups.append(group)
 var width=600./groups.size()
 for i in groups.size():
  tabs.append(hit(99+i*width,147,width-7,44,browse.bind(groups[i])))
 close_button=hit(1050,69,125,45,game.resume_play)
 upgrade_button=hit(842,69,196,45,improve)
 action=hit(751,516,396,53,craft)

func open():
 show()
 improving=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 browse(category)

func improve():
 improving=not improving and not game.bench_upgrade().is_empty()
 refresh()

# The recipe on the right: the one picked, or the bench's own upgrade
func shown(): return game.bench_upgrade() if improving else game.offer(game.RECIPES[selected])

func browse(group):
 improving=false
 category=group
 filtered.clear()
 for i in game.RECIPES.size():
  if group=="All" or game.RECIPES[i].get("group","Other")==group:
   filtered.append(i)
 var height=315 if filtered.size()<=2 else 99
 populate(group,filtered.size(),2,Vector2(292,height),Vector2(8,9),pick)
 if selected not in filtered: selected=filtered[0]
 refresh()

func select(index):
 if index<0 or index>=game.RECIPES.size(): return
 selected=index
 improving=false
 if index not in filtered: browse(game.RECIPES[index].get("group","Other"))
 reveal(filtered.find(index))
 refresh()

func refresh():
 supply=game.inventory.stock()
 linked=not game.inventory.network().is_empty()
 upgrade_button.visible=not game.bench_upgrade().is_empty()
 action.disabled=not game.can_craft(shown())
 action.mouse_default_cursor_shape=Control.CURSOR_ARROW if action.disabled else Control.CURSOR_POINTING_HAND
 sheet.queue_redraw()
 queue_redraw()

func pick(slot):
 if slot>=0 and slot<filtered.size(): select(filtered[slot])

func craft():
 if game.mode!="bench" or action.disabled: return false
 var id=shown().id
 if id==made and shown().has("to") and Time.get_ticks_msec()-settled<SETTLE: return false
 var result=game.upgrade_bench() if improving else game.craft_recipe(selected)
 if improving and result: improving=false
 if result:
  made=id
  settled=Time.get_ticks_msec()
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
 var level=maxi(1,game.bench_level())
 tag(105,75,"FABRICATION    /    LEVEL %d"%level)
 text_at(102,117,game.builder.bench_model.NAMES[level-1],37,WHITE,hud.bold)
 button(upgrade_button,"Upgrade bench",improving)
 button(close_button,"Close   ×")
 for i in tabs.size():
  var tab=tabs[i]
  var active=groups[i]==category
  var bg=Color("183f4a" if active else "102735")
  draw_rect(tab.get_rect(),Color("225064") if tab.is_hovered() else bg)
  if active: box(tab.position.x,188,tab.size.x,3,ICE)
  text_at(tab.position.x,175,groups[i],18,ICE if active else WHITE,hud.bold,tab.size.x,HORIZONTAL_ALIGNMENT_CENTER)
 var keys="1–%d  SELECT     W / S  BROWSE     ENTER  CRAFT"%mini(9,game.RECIPES.size())
 tag(99,562,("WHEEL  SCROLL     " if bar.visible else "")+keys,DIM)
 details(shown())
 box(105,595,1070,1,LINE)
 if game.message_time>0. and (game.channel=="WORKBENCH" or game.channel=="MARA   /   SHIP AI"):
  tag(105,619,game.channel)
  draw_multiline_string(hud.regular,Vector2(105,642),game.message,HORIZONTAL_ALIGNMENT_LEFT,1068,16,2,WHITE)
 else:
  tag(105,622,"PACK + SETTLEMENT STORAGE" if linked else "IN PACK")
  for k in game.bag.size():
   var x=105+k*180
   box(x,641,9,9,Color(game.TINT[k]))
   text_at(x+17,653,game.LABELS[k],16,DIM)
   text_at(x+108,653,str(supply[k]),17,WHITE,hud.bold,47,HORIZONTAL_ALIGNMENT_RIGHT)

func draw_card(slot):
 var b=cards[slot]
 var index=filtered[slot]
 var r=game.RECIPES[index]
 var x=b.position.x
 var y=b.position.y
 var active=index==selected and not improving
 var state=standing(r)
 var bg=Color("173e49" if active else "102735")
 canvas.draw_rect(b.get_rect(),Color("215062") if b.is_hovered() else bg)
 if active: canvas.draw_rect(b.get_rect().grow(-1),ICE,false,2.)
 if b.size.y>100:
  tag(x+18,y+29,"%d   /   %s"%[index+1,r.get("group","Other").to_upper()],DIM)
  canvas.draw_circle(Vector2(x+146,y+124),79,Color("081d2b"),true,-1,true)
  illustration(r.id,Vector2(x+146,y+124),1.52)
  text_at(x+5,y+246,r.name,22,WHITE,hud.bold,282,HORIZONTAL_ALIGNMENT_CENTER)
  text_at(x+5,y+282,state[0],17,state[1],hud.bold,282,HORIZONTAL_ALIGNMENT_CENTER)
  return
 canvas.draw_circle(Vector2(x+50,y+50),37,Color("081d2b"),true,-1,true)
 illustration(r.id,Vector2(x+50,y+50),.74)
 tag(x+99,y+25,"%d   /   %s"%[index+1,r.get("group","Other").to_upper()],DIM)
 text_at(x+98,y+54,r.name,18,WHITE,hud.bold,190)
 text_at(x+99,y+80,state[0],15,state[1],hud.bold)
 if game.owned(r): hud.pips(canvas,r.id,Vector2(x+50,y+87))

# What a card says under the name, and its colour
func standing(r):
 var next=game.offer(r)
 var ready=game.can_craft(next)
 if next.has("to"): return ["Ready for level %d"%next.to if ready else "Level %d"%(next.to-1),ICE if ready else GOLD]
 if game.owned(r): return ["Level %d"%game.inventory.level(r.id) if game.inventory.Gear.LEVELS.has(r.id) else "Crafted",GOLD]
 if ready: return ["Ready to craft",ICE]
 return ["Missing materials" if game.shut(r)=="" else game.shut(r),RED]

func details(r):
 box(722,147,453,432,Color("0d2735"))
 box(722,147,453,2,LINE)
 draw_circle(Vector2(809,230),62,Color("081d2b"),true,-1,true)
 draw_arc(Vector2(809,230),62,0,TAU,64,LINE,1.5,true)
 illustration(r.id,Vector2(809,230),1.25)
 var Gear=game.inventory.Gear
 var rising=r.has("to")
 tag(891,190,r.get("group","Other").to_upper()+("   /   LEVEL %d TO %d"%[r.to-1,r.to] if rising else ""))
 text_at(890,222,r.name,24,WHITE,hud.bold,269)
 if rising:
  hud.pips(self,r.id,Vector2(809,281),1.3)
  var gains=Gear.gains(r.id,r.to-1)
  for i in gains.size():
   var y=251+i*23
   text_at(891,y,gains[i][0],16,DIM)
   text_at(1000,y,Gear.value(gains[i][0],gains[i][1]),17,WHITE,hud.mono,66,HORIZONTAL_ALIGNMENT_RIGHT)
   draw_colored_polygon(PackedVector2Array([Vector2(1080,y-11),Vector2(1088,y-6),Vector2(1080,y-1)]),GOLD)
   text_at(1096,y,Gear.value(gains[i][0],gains[i][2]),17,ICE,hud.bold,60)
 else:
  if game.owned(r): hud.pips(self,r.id,Vector2(809,281),1.3)
  draw_multiline_string(hud.regular,Vector2(891,250),game.inventory.info(r.id) if game.inventory.defs.has(r.id) else r.desc,HORIZONTAL_ALIGNMENT_LEFT,258,16,3,DIM)
 box(751,312,396,1,LINE)
 var owned=game.owned(r) and not rising
 var full=owned and Gear.LEVELS.has(r.id)
 tag(751,341,"MATERIALS USED" if owned else ("PACK + STORAGE" if linked else "MATERIALS"))
 if owned:
  text_at(1035,341,"COST",14,DIM,hud.mono,112,HORIZONTAL_ALIGNMENT_RIGHT)
 else:
  for i in 3:
   text_at(921+i*79,341,["HAVE","NEED","SHORT"][i],14,DIM,hud.mono,68,HORIZONTAL_ALIGNMENT_RIGHT)
 var row=0
 # The six pack counters, then anything else it is made of: name, colour, have, need
 var rows=[]
 for k in r.cost.size():
  if r.cost[k]>0: rows.append([game.LABELS[k],game.TINT[k],supply[k],r.cost[k]])
 for id in r.get("parts",{}): rows.append([game.inventory.defs[id].name,"9a8b7b",game.inventory.stash(id),r.parts[id]])
 for line in rows:
  var count=line[2]
  var want=line[3]
  var shortfall=0 if owned else maxi(0,want-count)
  var y=377+row*mini(38,92/maxi(1,rows.size()-1))
  box(751,y-12,10,10,Color(line[1]))
  text_at(771,y,line[0],18,RED if shortfall else WHITE,hud.bold)
  if owned:
   text_at(1035,y,str(want),18,WHITE,hud.mono,112,HORIZONTAL_ALIGNMENT_RIGHT)
  else:
   for i in 3:
    var value=[str(count),str(want),str(shortfall) if shortfall else "—"][i]
    text_at(921+i*79,y,value,18,RED if shortfall else (ICE if i==0 else WHITE),hud.mono,68,HORIZONTAL_ALIGNMENT_RIGHT)
  row+=1
 if owned: tag(751,495,"HIGHEST LEVEL" if full else "ALREADY CRAFTED",GOLD)
 elif game.shut(r)!="": tag(751,495,game.shut_text(r).to_upper(),RED)
 elif action.disabled: tag(751,495,"MISSING MATERIALS",RED)
 else: tag(751,495,"ALL MATERIALS AVAILABLE")
 button(action,("Level %d"%Gear.TOP if full else "Crafted") if owned else ("Upgrade to level %d"%r.to if rising else ("Upgrade" if improving else "Craft")),true)

# Small vector equipment illustrations for the recipe list and inspection pane.
func shape(coords,color):
 var polygon=PackedVector2Array()
 for i in range(0,coords.size(),2): polygon.append(Vector2(coords[i],coords[i+1]))
 canvas.draw_colored_polygon(polygon,Color(color))

func stroke(a,b,c,d,color,width=2.):
 canvas.draw_line(Vector2(a,b),Vector2(c,d),Color(color),width,true)

const ItemIcons=preload("res://item_icons.gd")
func illustration(id,p,s):
 if ItemIcons.draw(canvas,id,p,88.*s): return
 if id in game.provisions.TONES:
  game.provisions.icon(id,p,s*2.,canvas)
  canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
  return
 canvas.draw_set_transform(p,0,Vector2.ONE*s)
 match id:
  "filter_organ":
   for i in range(-2,3):
    var x=i*11.
    var pith=Vector2(x,-14.+absf(i)*6.)
    canvas.draw_line(pith,Vector2(x*.25,26),Color("713934"),14,true)
    canvas.draw_circle(pith,9,Color("cf6b34"),true,-1,true)
    canvas.draw_circle(pith,5,Color("ffdf8e"),true,-1,true)
    canvas.draw_line(pith,Vector2(x*.25,25),Color("ffb74d"),3,true)
   stroke(-8,24,8,24,"73d9b9",6)
  "respirator":
   shape([-32,-13,0,-32,32,-13,23,17,0,32,-23,17],"688b92")
   shape([-28,-10,0,-27,28,-10,18,16,0,26,-18,16],"162d37")
   for x in [-23,23,0]:
    var at=Vector2(x,5 if x else -5)
    for ring in [[15,"201d22"],[13,"ad7051"],[10,"3a3030"],[7,"ee9b4b"]]:
     canvas.draw_circle(at,ring[0],Color(ring[1]),true,-1,true)
    for dy in [-4,0,4]:
     stroke(x-6,at.y+dy,x+6,at.y+dy,"593728",2.)
   stroke(-5,15,5,15,"78ffe0",3.)
  "field_pack":
   shape([-24,-22,-11,-33,11,-33,24,-22,28,26,18,33,-18,33,-28,26],"644539")
   box(-22,-22,44,48,Color("b6673b"))
   box(-25,-24,50,16,Color("df9951"))
   for x in [-16,10]:
    box(x,-24,6,50,Color("413e40"))
    box(x,-11,6,6,Color("a6b7bf"))
   box(-9,6,18,11,Color("354851"))
   box(-5,10,10,3,ICE)
  "grader":
   stroke(0,-34,0,22,"7b949b",9.)
   stroke(-15,-32,15,-32,"79d5c9",6.)
   shape([-30,3,30,3,34,26,0,35,-34,26],"54778a")
   stroke(-29,23,0,30,"97f0dd",4.)
   stroke(0,30,29,23,"97f0dd",4.)
  "cutter_mk2":
   shape([-29,-15,9,-23,30,-15,30,13,-8,24,-29,14],"425e6b")
   shape([-29,-15,9,-23,30,-15,-9,-6],"ffd598")
   shape([-29,-15,-9,-6,-9,24,-29,14],"a85c34")
   shape([-9,-6,30,-15,30,13,-9,24],"d88849")
   for x in [-2,7,16]: stroke(x,0,x,12,"573d36",4.)
   stroke(-23,-3,-16,1,"74ffed",4.)
   stroke(-23,5,-16,9,"74ffed",4.)
  "cutter":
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
  "shell_guard":
   shape([-30,-20,-8,-34,18,-31,31,-12,28,14,8,34,-17,31,-32,8],"3f3730")
   shape([-28,-19,-8,-32,17,-29,24,-14,2,-8,-24,-8],"a08f7d")
   shape([-31,-6,-3,-12,29,-13,29,3,4,8,-28,8],"857565")
   shape([-28,8,3,3,28,3,25,16,7,32,-16,29],"6f6153")
   stroke(-24,-8,2,-8,"d0bfab",2.)
   stroke(-28,8,4,8,"c2b19d",2.)
   shape([-18,-22,-9,-27,-3,-22,-12,-18],"b08a3c")
   shape([10,18,18,14,20,20,12,25],"b08a3c")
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
   canvas.draw_circle(Vector2(0,-15),8,Color("8da5b4"),true,-1,true)
   shape([-7,-18,0,-23,6,-19,0,-15],"c0d5de")
   stroke(-9,-11,9,-11,"81492e",5.)
  "hide_vest":
   for side in [-1,1]:
    canvas.draw_set_transform(p,0,Vector2(s*side,s))
    shape([2,-16,12,-32,25,-28,21,-8,29,1,25,32,3,35],"a46042")
    shape([2,-16,12,-32,25,-28,22,-13,4,-1],"dd9c64")
    shape([4,2,19,-7,24,1,20,14,4,18],"b9764c")
    stroke(24,-28,21,-10,"ffd199",2.)
    stroke(4,27,24,25,"553539",7.)
   canvas.draw_set_transform(p,0,Vector2.ONE*s)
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
  _: canvas.draw_circle(Vector2.ZERO,14,ICE)
 canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
