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
 "pillar":"Full 2.5m vertical peeled-log post matching the cabin walls. Snaps to deck corners and mid-edges.",
 "pillar_half":"Half-height 1.25m vertical peeled-log post for railings, porches, and low supports. Stacks cleanly to 2.5m.",
 "beam":"Full 2m horizontal peeled-log beam for porch headers, loft framing, and deck rails.",
 "beam_half":"Half-length 1m horizontal peeled-log beam for narrow spans, stair openings, and railing trim.",
 "half_wall":"Low timber wall for railings, balconies, or knee-walls.",
 "roof":"Cover a room with a sloped timber-shingle roof panel. Rotate to change pitch direction.",
 "roof_ridge":"Peaked 2m x 2m A-frame ridge cap. Closes a 2m hall in one piece or caps opposing slopes.",
 "roof_outer":"Hipped outside roof corner that wraps cleanly around rectangular or L-shaped corners.",
 "roof_inner":"Valley inside roof corner for L-shaped or T-shaped roofs.",
 "roof_eave":"1.65 m sloped porch roof with timber knee braces. Snaps onto wall, doorway, or window tops.",
 "gable":"Triangular timber fill that closes the peaked ends under a Roof Ridge.",
 "slope_wall":"Left-hand sloped timber wall fill with outward rake overhang for gable ends.",
 "slope_wall_r":"Right-hand sloped timber wall fill with outward rake overhang for gable ends.",
 "stairs":"Connect two floors with a flight of timber steps.",
 "workbench":"Craft tools, simple weapons and hide clothing. Press E at the bench to use it, or to upgrade it for Capwood gear.",
 "heater":"Warm the area. Press E to cook roast capfruit, seared meat or ember ribs.",
 "core":"Rescue Issa first. Place near a sheltered, heated bed and a workbench. Press E to manage.",
 "bed":"Lashed timber, a reed mattress and a hide cover. Rest after sunset or assign a resident at the Core.",
 "outpost_bed":"Cinderwood, alloy and a hand-stitched quilt. Rest after sunset or assign a resident at the Core.",
 "beacon":"Pick up the survivors’ distress call. Leave Build Mode and press E to listen.",
 "waystone_pad":"Early base portal, three crystals. Step on it to open the map and choose where to go. Outer pads come back to the nearest base.",
 "waystone_field":"Early outer pad, one crystal. Step on it and you are back at your nearest base portal, with no menu. Leave them wherever you explore.",
 "transit_hub":"Metal base portal, three crystal cells. Step on it to open the map and choose where to go. Outer pads come back to the nearest base.",
 "transit_pad":"Metal outer pad, one crystal cell. Step on it and you are back at your nearest base portal, with no menu. Leave them wherever you explore.",
 "table":"Crafted breadboard timber table. Lamps and gear can be placed on top.",
 "chair":"Reclined craftsman chair with a padded hide-and-reed seat.",
 "rug":"Woven reed hearth mat topped with a trimmed predator hide pelt.",
 "lamp":"Caged bronze-and-timber crystal lantern. Sets on tables, floors, or ground.",
 "outpost_wall":"Hewn timber-framed outpost wall with rough plank wainscot, weathered plaster upper panel, and Y knee-braces.",
 "outpost_doorway":"Framed dark-timber outpost doorway with iron corner gussets and a warm hanging porch lantern.",
 "outpost_window":"Timber-and-plaster outpost wall with a deep walnut-framed 2x2 glowing paned window.",
 "outpost_half_wall":"1.25m timber-framed wainscot and plaster knee wall with a heavy walnut cap rail.",
 "outpost_gable":"Peaked timber-truss gable with vertical dark boards, salvaged hull-metal rake overhang, and protruding square ridge beam.",
 "outpost_slope_l":"Left-hand timber-framed sloped gable wall with patched hull-metal rake overhang.",
 "outpost_slope_r":"Right-hand timber-framed sloped gable wall with patched hull-metal rake overhang.",
 "outpost_post":"Full 2.5m square hewn timber post reinforced with riveted iron collar brackets.",
 "outpost_post_half":"Half-height 1.25m square hewn timber post with a riveted iron base collar.",
 "outpost_beam":"Full 2m square hewn horizontal timber beam with riveted iron end straps.",
 "outpost_beam_half":"Half-length 1m square hewn horizontal timber beam with riveted iron end straps.",
 "outpost_roof":"Sloped salvaged-hull roof built from overlapping riveted steel, slate, and oxidized rust metal plates with timber rafters.",
 "outpost_roof_ridge":"Peaked 2m x 2m A-frame salvaged-hull metal roof with riveted ridge flashing and heavy square ridge beam.",
 "outpost_roof_outer":"Hipped outer corner roof clad in salvaged ship-hull steel and slate plating.",
 "outpost_roof_inner":"Valley inner corner roof in salvaged hull metal with a bright alloy flashing trough.",
 "outpost_eave":"1m salvaged-hull metal porch overhang braced by heavy walnut knee-struts.",
 "fired_wall":"Kiln brick on an ironstone course. A brick pier stands wherever walls meet.",
 "fired_half_wall":"1.25m brick wall on an ironstone course, capped with bricks on edge.",
 "fired_half_up":"1.25m of brick for standing on another wall, finished with a band of tile.",
 "fired_half_fan":"1.25m brick panel with a half-round fanlight of Stormglass in an iron fan.",
 "fired_doorway":"Brick doorway under a low arch, with a fan of Stormglass over a Cinderwood lining and a caged lantern.",
 "fired_window":"Four panes of Stormglass under a low brick arch with a small fan, between Cinderwood shutters.",
 "fired_arch":"An open brick arch from pier to pier for a porch. Its piers stand in iron shoes.",
 "fired_gable":"Curved brick closing for the end of a tile roof ridge, under the roof's overhang.",
 "fired_gable_fan":"The curved gable with a small fan of Stormglass set in the brick.",
 "fired_slope_l":"Left-hand brick wedge under a tile roof slope, with a Cinderwood barge board.",
 "fired_slope_r":"Right-hand brick wedge under a tile roof slope, with a Cinderwood barge board.",
 "fired_roof":"Pale flat tiles in lapped courses on Cinderwood boards and rafters.",
 "fired_roof_ridge":"The top of a tile roof: a low curved bay of tile that a slope runs up to on each side.",
 "fired_roof_outer":"Outer corner of a tile roof, turning in a rounded hip.",
 "fired_roof_inner":"Inner corner of a tile roof, turning in a rounded valley.",
 "fired_floor":"Clay pavers bedded on Cinderwood boards over three joists.",
 "fired_chimney":"A squat brick stack under an iron cowl. Set it on a roof or the ground."
}

const COLUMNS=5
const ROWS=3
const CARD=Vector2(134,117)
const GAP=Vector2(8,8)
const GRID_SIZE=Vector2(COLUMNS,ROWS)*(CARD+GAP)-GAP
var filters=HBoxContainer.new()
var filter_strip=ScrollContainer.new()
var remembered={}
var subcategory="All"
var tabs=HBoxContainer.new()
var scroll=ScrollContainer.new()
var previews={}
var category=0
var items=[]
var inspecting=-1
var supply=[]
var linked=false
var close_button

func setup(g):
 setup_grid(g,Rect2(Vector2(94,224),GRID_SIZE),Vector2(1172,664))
 setup_strip(scroll,tabs,Vector2(94,116),56)
 setup_strip(filter_strip,filters,Vector2(94,171),49)
 for i in game.builder.CATS.size():
  var title=game.builder.CAT_NAMES[i].capitalize()
  if title=="Structure": title="Structures"
  var button=add_tab(tabs,title+"   ·   "+str(game.builder.cat_indices(i).size()),true)
  button.pressed.connect(browse.bind(i))
 close_button=hit(1060,58,126,42,game.close_catalog.bind(false))

func setup_strip(strip,row,at,height):
 strip.position=at
 strip.size=Vector2(1092,height)
 strip.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
 strip.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 strip.follow_focus=true
 add_child(strip)
 strip.add_child(row)
 row.add_theme_constant_override("separation",8)

func add_tab(row,title,primary):
 var button=Button.new()
 button.text=title
 button.custom_minimum_size=Vector2(174,42) if primary else Vector2(60,34)
 button.add_theme_font_override("font",hud.bold)
 button.add_theme_font_size_override("font_size",18 if primary else 16)
 button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 button.focus_mode=Control.FOCUS_NONE
 row.add_child(button)
 return button

func style_tab(button,active,primary):
 for state in ["normal","hover","pressed"]:
  var style=StyleBoxFlat.new()
  style.bg_color=Color("183e49" if primary else "174640") if active else Color("102936")
  if state!="normal": style.bg_color=Color("245361")
  if primary: style.border_width_bottom=3 if active else 1
  else:
   style.set_corner_radius_all(5)
   style.set_border_width_all(1)
  style.border_color=ICE if active else LINE
  style.content_margin_left=16 if primary else 12
  style.content_margin_right=style.content_margin_left
  button.add_theme_stylebox_override(state,style)
 button.add_theme_color_override("font_color",ICE if active else DIM)
 button.add_theme_color_override("font_hover_color",WHITE)

func open():
 show()
 browse(game.builder.active_cat)
 scroll.ensure_control_visible(tabs.get_child(category))
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func browse(which):
 category=which
 supply=game.inventory.stock()
 linked=not game.inventory.reachable().is_empty()
 for i in tabs.get_child_count(): style_tab(tabs.get_child(i),i==category,true)
 for button in filters.get_children():
  filters.remove_child(button)
  button.queue_free()
 var groups=["All"]
 for idx in game.builder.cat_indices(category):
  var group=game.builder.PIECES[idx].get("subcategory","Other")
  if group not in groups: groups.append(group)
 for group in groups:
  var button=add_tab(filters,group,false)
  button.pressed.connect(filter_by.bind(group))
 var previous=remembered.get(category,"All")
 filter_by(previous if previous in groups else "All")

func filter_by(group):
 subcategory=group
 remembered[category]=group
 for button in filters.get_children():
  var active=button.text==group
  style_tab(button,active,false)
 reveal_filter.call_deferred()
 var builder=game.builder
 items=[]
 for idx in builder.cat_indices(category):
  if group=="All" or builder.PIECES[idx].get("subcategory","Other")==group:
   items.append(idx)
 inspecting=-1
 populate([category,group],items.size(),COLUMNS,CARD,GAP,choose)
 var slot=items.find(builder.selected)
 if slot>=0 and grid.get_global_rect().intersects(cards[slot].get_global_rect()):
  inspecting=builder.selected
 queue_redraw()

# A tab change can replace the buttons before the container finishes layout.
func reveal_filter():
 for button in filters.get_children():
  if button.text==subcategory:
   filter_strip.ensure_control_visible(button)
   break

func scroll_to(offset):
 super.scroll_to(offset)
 if items.is_empty(): return
 var first=floori(bar.value/row_height)*COLUMNS
 var last=mini(items.size(),ceili((bar.value+bar.page)/row_height)*COLUMNS)
 var slot=items.find(inspecting)
 if slot<first or slot>=last:
  inspecting=items[mini(ceili(bar.value/row_height)*COLUMNS,items.size()-1)]
 for i in range(first,last):
  var id=game.builder.PIECES[items[i]].id
  if not previews.has(id): make_preview(id)
 sheet.queue_redraw()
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
 # What a slope would show of a pad's footing stays off its card
 if model.has_node("Base"): model.get_node("Base").free()
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 view.add_child(camera)
 var direction=Vector3(.54,.58,1.).normalized()
 if id in ["foundation","floor","roof","roof_ridge","roof_outer","roof_inner","roof_eave","outpost_roof","outpost_roof_ridge","outpost_roof_outer","outpost_roof_inner","outpost_eave","stairs","rug","fired_roof","fired_roof_ridge","fired_roof_outer","fired_roof_inner","fired_floor"] or id in game.builder.TRANSIT_PADS: direction=Vector3(.76,.72,1.).normalized()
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
 tag(95,63,"BUILD MODE    /    KHEPRI IX")
 text_at(92,99,"Build catalog",32,WHITE,hud.bold)
 draw_button(close_button,"Close   ×")
 if inspecting>=0: draw_details(game.builder.PIECES[inspecting])
 else: text_at(94,252,"No pieces in this category yet.",20,DIM)
 box(94,605,714,1,LINE)
 text_at(94,633,"Click a piece to preview it in the world. Left-click again to place it.",18,WHITE,hud.bold)
 tag(94,660,("WHEEL   SCROLL      " if bar.visible else "")+"{pack} / ESC   BACK TO PLACEMENT      {build}   EXIT BUILD MODE".format(game.bindings.labels),DIM)

func draw_card(slot):
 var b=cards[slot]
 if b.position.y+b.size.y<=bar.value or b.position.y>=bar.value+bar.page: return
 var idx=items[slot]
 var d=game.builder.PIECES[idx]
 var x=b.position.x
 var y=b.position.y
 var on=inspecting==idx
 var equipped=game.builder.selected==idx
 var enough=game.builder.locked(d)==""
 enough=enough and game.builder.affordable(d,supply)
 canvas.draw_rect(b.get_rect(),Color("183e4b" if on else "102937"))
 if on: canvas.draw_rect(b.get_rect().grow(-1),ICE,false,2.)
 if equipped: box(x+1,y+1,4,22,ICE)
 if slot<9: tag(x+9,y+18,game.bindings.slot(slot),ICE if equipped else DIM)
 if not enough: canvas.draw_circle(Vector2(x+119,y+13),4,RED,true,-1,true)
 picture(d.id,x+9,y+7,116)
 var font_size=16
 var label=d.name
 var available=b.size.x-12
 while font_size>13 and hud.bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>available:
  font_size-=1
 if hud.bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>available:
  label=d.short.capitalize()
 text_at(x+6,y+105,label,font_size,WHITE if enough else RED,hud.bold,available,HORIZONTAL_ALIGNMENT_CENTER)

func draw_details(d):
 box(830,224,356,430,Color("0d2532"))
 box(830,224,356,2,LINE)
 picture(d.id,903,231,210)
 text_at(853,395,d.name,26,WHITE,hud.bold,310)
 var desc=d.get("description",DETAILS.get(d.id,"Select to start placing this piece."))
 draw_multiline_string(hud.regular,Vector2(853,427),game.bindings.instructions(desc),HORIZONTAL_ALIGNMENT_LEFT,308,17,3,DIM)
 box(853,496,309,1,LINE)
 tag(853,521,"PACK + STORAGE" if linked else "MATERIALS")
 tag(1066,521,"HAVE / NEED",DIM)
 var rows=[]
 for k in d.cost.size():
  if d.cost[k]>0: rows.append([game.LABELS[k],Color(game.TINT[k]),supply[k],d.cost[k]])
 for key in d.get("parts",{}):
  rows.append([game.inventory.defs[key].name,ICE,game.inventory.stash(key),d.parts[key]])
 var step=mini(28,78/maxi(1,rows.size()-1))
 var quantity=-1
 for i in rows.size():
  var row=rows[i]
  var available=int(row[2]/row[3])
  quantity=available if quantity<0 else mini(quantity,available)
  var y=545+i*step
  box(854,y-11,9,9,RED if available==0 else row[1])
  text_at(874,y,row[0],16,RED if available==0 else WHITE)
  text_at(1037,y,"%d / %d"%[row[2],row[3]],16,RED if available==0 else ICE,hud.mono,123,HORIZONTAL_ALIGNMENT_RIGHT)
 if game.builder.locked(d)!="": tag(853,645,"LOCKED    /    "+game.builder.locked(d).to_upper(),RED)
 elif quantity>=0: tag(853,645,"CAN BUILD    ×%d"%quantity,ICE if quantity>0 else RED)
