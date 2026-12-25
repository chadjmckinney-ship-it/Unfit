extends "res://scroll_menu.gd"

const ICE=Color("88ffe2")
const WHITE=Color("edf6f6")
const DIM=Color("abc4cd")
const RED=Color("ff977f")
const LINE=Color("2b4c59")
const DETAILS={
 "foundation":"Start a level stone deck on the ground. Snap more foundations to its edges.",
 "floor":"Extend a deck or add an upper floor above your walls.",
 "wall":"Enclose a room with a solid timber panel for shelter.",
 "doorway":"Leave a walkable opening in a timber wall.",
 "window":"Look outside through a framed opening in the wall.",
 "pillar":"Add a vertical post at a corner or along a deck.",
 "roof":"Cover a room with sloped reed panels. Rotate to change the pitch direction.",
 "stairs":"Connect two floors with a flight of timber steps.",
 "workbench":"Craft weapons, clothing and tool upgrades. Leave Build Mode and press E at the bench.",
 "heater":"Warm the area and cook meals. Leave Build Mode and press E nearby to cook.",
 "core":"Rescue Issa first. Place near a sheltered, heated bed and a workbench. Press E to manage.",
 "bed":"Rest after sunset. Add a roof, walls and a nearby heater to house a settlement.",
 "beacon":"Pick up the survivors’ distress call. Leave Build Mode and press E to listen."
}

var tabs=HBoxContainer.new()
var scroll=ScrollContainer.new()
var previews={}
var category=0
var items=[]
var inspecting=-1
var close_button

func setup(g):
 setup_grid(g,Rect2(94,201,702,370))
 scroll.position=Vector2(94,134)
 scroll.size=Vector2(1092,61)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
 scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.follow_focus=true
 add_child(scroll)
 scroll.add_child(tabs)
 tabs.add_theme_constant_override("separation",8)
 for i in game.builder.CATS.size():
  var b=Button.new()
  var title=game.builder.CAT_NAMES[i].capitalize()
  if title=="Structure": title="Structures"
  b.text=title+"   ·   "+str(game.builder.cat_indices(i).size())
  b.custom_minimum_size=Vector2(174,44)
  b.add_theme_font_override("font",hud.bold)
  b.add_theme_font_size_override("font_size",18)
  b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
  b.focus_mode=Control.FOCUS_NONE
  b.pressed.connect(browse.bind(i))
  tabs.add_child(b)
 close_button=hit(1060,65,126,45,game.close_catalog.bind(false))

func open():
 var builder=game.builder
 show()
 browse(builder.active_cat)
 scroll.ensure_control_visible(tabs.get_child(category))
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func browse(which):
 category=which
 var builder=game.builder
 items=builder.cat_indices(category)
 var wide=items.size()<=3
 if wide: populate(which,items.size(),3,Vector2(230,370),Vector2(6,10),choose)
 else: populate(which,items.size(),4,Vector2(168,180),Vector2(10,10),choose)
 var first=ceili(bar.value/row_height)*4
 inspecting=-1
 if not items.is_empty():
  var slot=items.find(builder.selected)
  if slot<0 or not grid.get_global_rect().intersects(cards[slot].get_global_rect()):
   slot=mini(first,items.size()-1)
  inspecting=items[slot]
 for i in tabs.get_child_count():
  var tab=tabs.get_child(i)
  var active=i==category
  for state in ["normal","hover","pressed"]:
   var style=StyleBoxFlat.new()
   style.bg_color=Color("183e49" if active else "102936")
   if state!="normal": style.bg_color=Color("245361")
   style.border_width_bottom=3 if active else 1
   style.border_color=ICE if active else LINE
   style.content_margin_left=16
   style.content_margin_right=16
   tab.add_theme_stylebox_override(state,style)
  tab.add_theme_color_override("font_color",ICE if active else DIM)
  tab.add_theme_color_override("font_hover_color",WHITE)
 for idx in items:
  var id=builder.PIECES[idx].id
  if not previews.has(id): make_preview(id)
 queue_redraw()

func hover_card(slot):
 if slot<items.size():
  inspecting=items[slot]
  sheet.queue_redraw()
  queue_redraw()

func choose(slot):
 if game.mode!="catalog" or slot<0 or slot>=items.size(): return
 game.builder.select_piece(items[slot])
 game.close_catalog(false)

# Render each real model once, in an isolated world with no colliders or game lights.
func make_preview(id):
 if DisplayServer.get_name()=="headless": return
 var view=SubViewport.new()
 view.size=Vector2i(480,320)
 view.transparent_bg=true
 view.own_world_3d=true
 view.msaa_3d=Viewport.MSAA_4X
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 add_child(view)
 var model=Node3D.new()
 view.add_child(model)
 game.builder.build_visuals(model,id,true)
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 view.add_child(camera)
 var direction=Vector3(.54,.58,1.).normalized()
 if id in ["foundation","floor","roof","stairs"]: direction=Vector3(.76,.72,1.).normalized()
 camera.look_at_from_position(direction*12.,Vector3.ZERO,Vector3.UP)
 var bounds=AABB()
 var first=true
 for mesh in model.find_children("*","MeshInstance3D",true,false):
  var tr=camera.global_transform.affine_inverse()*mesh.global_transform
  var part=tr*mesh.get_aabb()
  bounds=part if first else bounds.merge(part)
  first=false
 camera.size=maxf(.5,maxf(bounds.size.y,bounds.size.x/1.5)*1.14)
 var center=camera.global_transform*bounds.get_center()
 camera.position=center+direction*12.
 camera.current=true
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color.TRANSPARENT
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d7eaff")
 env.ambient_light_energy=.64
 camera.environment=env
 for i in 2:
  var light=DirectionalLight3D.new()
  view.add_child(light)
  light.rotation_degrees=Vector3(-43,-35,0) if i==0 else Vector3(-24,135,0)
  light.light_energy=1.75 if i==0 else 1.25
  light.light_color=Color("fff2df" if i==0 else "8ae7ff")
 previews[id]=view.get_texture()

func draw_button(b,caption):
 if not b.visible: return
 draw_rect(b.get_rect(),Color("295163" if b.is_hovered() else "163744"))
 text_at(b.position.x,b.position.y+b.size.y/2+6,caption,18,WHITE,hud.bold,b.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func picture(id,x,y,w):
 if previews.has(id):
  canvas.draw_texture_rect(previews[id],Rect2(x,y,w,w/1.5),false)

func _draw():
 if not visible: return
 var area=get_viewport_rect().size/scale
 draw_rect(Rect2((size-area)*.5,area),Color("020d18b8"))
 box(62,36,1156,648,Color("071925fb"))
 box(62,36,1156,2,LINE)
 box(62,36,152,3,ICE)
 tag(95,73,"BUILD MODE    /    KHEPRI IX")
 text_at(92,113,"Build catalog",35,WHITE,hud.bold)
 draw_button(close_button,"Close   ×")
 if inspecting>=0: draw_details(game.builder.PIECES[inspecting])
 else: text_at(94,252,"No pieces in this category yet.",20,DIM)
 box(94,592,714,1,LINE)
 text_at(94,621,"Click a piece to preview it in the world. Left-click again to place it.",18,WHITE,hud.bold)
 tag(94,653,("WHEEL   SCROLL      " if bar.visible else "")+"TAB / ESC   BACK TO PLACEMENT      B   EXIT BUILD MODE",DIM)

func draw_card(slot):
 var idx=items[slot]
 var d=game.builder.PIECES[idx]
 var b=cards[slot]
 var x=b.position.x
 var y=b.position.y
 var on=inspecting==idx
 var equipped=game.builder.selected==idx
 var enough=d.id!="core" or game.world.rescued
 for k in d.cost.size():
  if game.bag[k]<d.cost[k]: enough=false
 canvas.draw_rect(b.get_rect(),Color("183e4b" if on else "102937"))
 if on: canvas.draw_rect(b.get_rect().grow(-1),ICE,false,2.)
 if equipped: tag(x+11,y+21,"ACTIVE")
 var num=slot+1
 if num<10: tag(x+b.size.x-24,y+21,str(num),DIM)
 if b.size.x>200:
  picture(d.id,x+9,y+38,212)
  text_at(x+16,y+209,d.name,21,WHITE,hud.bold,201)
  box(x+16,y+228,198,1,LINE)
  tag(x+16,y+256,"MATERIALS READY" if enough else "MISSING MATERIALS",ICE if enough else RED)
  var line=0
  for k in d.cost.size():
   if d.cost[k]<=0: continue
   var color=DIM if game.bag[k]>=d.cost[k] else RED
   text_at(x+16,y+286+line*24,"%d  %s"%[d.cost[k],game.LABELS[k]],17,color)
   line+=1
 else:
  picture(d.id,x+9,y+17,150)
  text_at(x+2,y+138,d.name,16,WHITE,hud.bold,164,HORIZONTAL_ALIGNMENT_CENTER)
  text_at(x+2,y+162,"Rescue Issa" if d.id=="core" and not game.world.rescued else game.builder.cost_text(d.cost),14,ICE if enough else RED,hud.mono,164,HORIZONTAL_ALIGNMENT_CENTER)

func draw_details(d):
 box(830,201,356,453,Color("0d2532"))
 box(830,201,356,2,LINE)
 picture(d.id,891,212,234)
 text_at(853,395,d.name,26,WHITE,hud.bold,310)
 var desc=d.get("description",DETAILS.get(d.id,"Select to start placing this piece."))
 draw_multiline_string(hud.regular,Vector2(853,427),desc,HORIZONTAL_ALIGNMENT_LEFT,308,17,3,DIM)
 box(853,496,309,1,LINE)
 tag(853,521,"MATERIALS")
 tag(1066,521,"HAVE / NEED",DIM)
 var row=0
 for k in d.cost.size():
  var need=d.cost[k]
  if need<=0: continue
  var count=game.bag[k]
  var missing=count<need
  var y=550+row*28
  box(854,y-12,9,9,RED if missing else Color(game.TINT[k]))
  text_at(874,y,game.LABELS[k],17,RED if missing else WHITE)
  text_at(1037,y,"%d / %d"%[count,need],16,RED if missing else ICE,hud.mono,123,HORIZONTAL_ALIGNMENT_RIGHT)
  row+=1
 if row<=3:
  var count=-1
  for k in d.cost.size():
   if d.cost[k]<=0: continue
   var available=int(game.bag[k]/d.cost[k])
   count=available if count<0 else mini(count,available)
  box(853,604,309,1,LINE)
  if d.id=="core" and not game.world.rescued: tag(853,632,"LOCKED    /    RESCUE ISSA",RED)
  elif count>=0: tag(853,632,"CAN BUILD    ×%d"%count,ICE if count>0 else RED)
