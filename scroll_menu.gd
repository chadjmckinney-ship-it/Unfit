extends Control

# Keep the cards and their hit targets on the same clipped canvas. Tabs,
# details and action buttons stay in the unscrolled menu coordinate system.
var hud
var game
var grid=Control.new()
var sheet=Control.new()
var bar=VScrollBar.new()
var cards=[]
var offsets={}
var current_tab=null
var row_height=0
var canvas:Control=self

func setup_grid(g,area):
 game=g
 hud=g.hud
 hide()
 size=Vector2(1280,720)
 mouse_filter=MOUSE_FILTER_IGNORE
 get_viewport().size_changed.connect(layout)
 layout()
 grid.position=area.position
 grid.size=area.size
 grid.clip_contents=true
 add_child(grid)
 sheet.mouse_filter=MOUSE_FILTER_IGNORE
 grid.add_child(sheet)
 sheet.draw.connect(draw_cards)
 add_child(bar)
 bar.position=Vector2(area.end.x+8,area.position.y)
 bar.size=Vector2(14,area.size.y)
 bar.focus_mode=FOCUS_NONE
 bar.mouse_default_cursor_shape=CURSOR_POINTING_HAND
 for state in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
  var style=StyleBoxFlat.new()
  style.bg_color=Color("143442" if state=="scroll" else ("56bba9" if state=="grabber" else "88ffe2"))
  style.set_corner_radius_all(5)
  style.set_content_margin_all(5)
  bar.add_theme_stylebox_override(state,style)
 bar.value_changed.connect(scroll_to)
 bar.hide()

func layout():
 var area=get_viewport_rect().size
 var factor=minf(area.x/1280.,area.y/720.)
 scale=Vector2.ONE*factor
 position=(area-size*factor)*.5

func hit(x,y,w,h,callback,parent=self):
 var b=Button.new()
 b.position=Vector2(x,y)
 b.size=Vector2(w,h)
 b.focus_mode=FOCUS_NONE
 b.flat=true
 for state in ["normal","hover","pressed","disabled","focus"]:
  b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
 b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
 b.pressed.connect(callback)
 parent.add_child(b)
 return b

func populate(tab,count,columns,card_size,gap,choose_card):
 if current_tab!=null: offsets[current_tab]=bar.value
 current_tab=tab
 row_height=card_size.y+gap.y
 var rows=ceili(float(count)/columns)
 sheet.size=Vector2(grid.size.x,maxf(grid.size.y,rows*row_height-gap.y))
 while cards.size()<count:
  var i=cards.size()
  var button=hit(0,0,1,1,choose_card.bind(i),sheet)
  button.mouse_entered.connect(hover_card.bind(i))
  button.mouse_exited.connect(sheet.queue_redraw)
  cards.append(button)
 for i in cards.size():
  var b=cards[i]
  b.visible=i<count
  if b.visible:
   b.position=Vector2(i%columns,i/columns)*(card_size+gap)
   b.size=card_size
 bar.max_value=sheet.size.y
 bar.page=grid.size.y
 bar.visible=sheet.size.y>grid.size.y
 bar.value=offsets.get(tab,0.)
 scroll_to(bar.value)
 sheet.queue_redraw()
 queue_redraw()

func scroll_to(offset):
 sheet.position.y=-roundf(offset)

func reveal(slot):
 if slot<0 or slot>=cards.size(): return
 if not cards[slot].visible: return
 var rect=cards[slot].get_rect()
 if rect.position.y<bar.value: bar.value=rect.position.y
 elif rect.end.y>bar.value+bar.page: bar.value=rect.end.y-bar.page

func page_step():
 return row_height*maxi(1,roundi(bar.page/row_height))

func scroll_input(event):
 if not bar.visible: return false
 if event is InputEventMouseButton and event.pressed:
  if event.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: return false
  var direction=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
  bar.value+=direction*row_height*(event.factor if event.factor>0. else 1.)
 elif event is InputEventPanGesture:
  bar.value+=event.delta.y*row_height*.25
 elif event is InputEventKey and event.pressed:
  match event.keycode:
   KEY_PAGEUP: bar.value-=page_step()
   KEY_PAGEDOWN: bar.value+=page_step()
   KEY_HOME: bar.value=0
   KEY_END: bar.value=bar.max_value
   _: return false
 else: return false
 return true

func hover_card(_slot):
 sheet.queue_redraw()

func draw_cards():
 canvas=sheet
 for slot in cards.size():
  if cards[slot].visible: draw_card(slot)
 canvas=self

func draw_card(_slot):
 pass

func _process(_delta):
 if visible: queue_redraw()

func text_at(x,y,s,px=16,c=Color("edf6f6"),font=null,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
 canvas.draw_string(font if font else hud.regular,Vector2(x,y),s,align,w,px,c)

func tag(x,y,s,c=Color("88ffe2")):
 text_at(x,y,s,14,c,hud.mono)

func box(x,y,w,h,c):
 canvas.draw_rect(Rect2(x,y,w,h),c)
