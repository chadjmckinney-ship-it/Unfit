extends Control

const ICE=Color("88ffe2")
const WHITE=Color("edf6f6")
const DIM=Color("abc4cd")
const RED=Color("ff977f")
const LINE=Color("2b4c59")
const PAGE_SIZE=8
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

var game
var hud
var tabs=HBoxContainer.new()
var scroll=ScrollContainer.new()
var cards=[]
var previews={}
var category=0
var items=[]
var page=0
var inspecting=-1
var close_button
var prev_button
var next_button

func setup(g):
 game=g
 hud=g.hud
 hide()
 size=Vector2(1280,720)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 get_viewport().size_changed.connect(layout)
 layout()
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
  b.pressed.connect(browse.bind(i,0))
  tabs.add_child(b)
 close_button=hit(1060,65,126,45,game.close_catalog.bind(false))
 prev_button=hit(908,591,114,43,turn.bind(-1))
 next_button=hit(1032,591,126,43,turn.bind(1))
 for i in PAGE_SIZE:
  var b=hit(94+(i%4)*181,201+(i/4)*190,171,180,choose.bind(i))
  b.mouse_entered.connect(inspect.bind(i))
  cards.append(b)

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
 var builder=game.builder
 var slot=builder.cat_indices().find(builder.selected)
 show()
 browse(builder.active_cat,maxi(0,slot)/PAGE_SIZE)
 scroll.ensure_control_visible(tabs.get_child(category))
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func browse(which,number):
 category=which
 var builder=game.builder
 var ids=builder.cat_indices(category)
 page=clampi(number,0,maxi(0,ids.size()-1)/PAGE_SIZE)
 items=ids.slice(page*PAGE_SIZE,(page+1)*PAGE_SIZE)
 inspecting=builder.selected if builder.selected in items else (-1 if items.is_empty() else items[0])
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
 prev_button.visible=page>0
 next_button.visible=(page+1)*PAGE_SIZE<ids.size()
 for i in cards.size():
  cards[i].visible=i<items.size()
  if cards[i].visible:
   var wide=items.size()<=3
   cards[i].position=Vector2(94+i*242,201) if wide else Vector2(94+(i%4)*181,201+(i/4)*190)
   cards[i].size=Vector2(230,370) if wide else Vector2(171,180)
   var d=builder.PIECES[items[i]]
   if not previews.has(d.id): make_preview(d.id)
 queue_redraw()

func turn(direction):
 browse(category,page+direction)

func inspect(slot):
 if slot<items.size():
  inspecting=items[slot]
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

func _process(_dt):
 if visible: queue_redraw()

func box(x,y,w,h,tint):
 draw_rect(Rect2(x,y,w,h),tint)

func text_at(x,y,s,px=16,c=WHITE,font=null,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
 draw_string(font if font else hud.regular,Vector2(x,y),s,align,w,px,c)

func tag(x,y,s,c=ICE):
 text_at(x,y,s,14,c,hud.mono)

func draw_button(b,caption):
 if not b.visible: return
 draw_rect(b.get_rect(),Color("295163" if b.is_hovered() else "163744"))
 text_at(b.position.x,b.position.y+b.size.y/2+6,caption,18,WHITE,hud.bold,b.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func picture(id,x,y,w):
 if previews.has(id):
  draw_texture_rect(previews[id],Rect2(x,y,w,w/1.5),false)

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
 for i in items.size(): draw_card(i)
 if inspecting>=0: draw_details(game.builder.PIECES[inspecting])
 else: text_at(94,252,"No pieces in this category yet.",20,DIM)
 box(94,592,714,1,LINE)
 text_at(94,621,"Click a piece to preview it in the world. Left-click again to place it.",18,WHITE,hud.bold)
 tag(94,653,"TAB / ESC   BACK TO PLACEMENT      B   EXIT BUILD MODE",DIM)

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
 draw_rect(b.get_rect(),Color("183e4b" if on else "102937"))
 if on: draw_rect(b.get_rect(),ICE,false,2.)
 if equipped: tag(x+11,y+21,"ACTIVE")
 var num=slot+1+page*PAGE_SIZE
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
  picture(d.id,x+10,y+17,151)
  text_at(x+3,y+138,d.name,16,WHITE,hud.bold,165,HORIZONTAL_ALIGNMENT_CENTER)
  text_at(x+3,y+162,"Rescue Issa" if d.id=="core" and not game.world.rescued else game.builder.cost_text(d.cost),14,ICE if enough else RED,hud.mono,165,HORIZONTAL_ALIGNMENT_CENTER)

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
 if not prev_button.visible and not next_button.visible and row<=3:
  var count=-1
  for k in d.cost.size():
   if d.cost[k]<=0: continue
   var available=int(game.bag[k]/d.cost[k])
   count=available if count<0 else mini(count,available)
  box(853,604,309,1,LINE)
  if d.id=="core" and not game.world.rescued: tag(853,632,"LOCKED    /    RESCUE ISSA",RED)
  elif count>=0: tag(853,632,"CAN BUILD    ×%d"%count,ICE if count>0 else RED)
 draw_button(prev_button,"Previous")
 draw_button(next_button,"Next")
