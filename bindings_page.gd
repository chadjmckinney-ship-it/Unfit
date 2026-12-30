extends RefCounted
# The keyboard page shares the settings panel, fonts, scale and focus styles.
var menu
var controls
var tab="Combat"
var listening=""
var proposal={}
var question=""
var confirm_label=""
var feedback=""
var failed=false
const HELP={
 "Movement":"Hold a direction when dodging. With no direction held, you hop back.",
 "World":"Esc pauses or closes a screen. F11 toggles fullscreen.",
 "Building":"The wheel also rotates pieces. Construction has separate mouse and placement controls.",
 "Toolbar":"These slots also select building pieces. Drag items to the toolbar in your pack."
}

func open(m):
 menu=m
 controls=m.game.bindings
 tab="Combat"
 reset_state()
 if controls.invalid:
  feedback="Saved keys conflicted. Using defaults until you save a change."
  failed=true
 draw()

func reset_state():
 listening=""
 proposal={}
 question=""
 feedback=""
 failed=false

func select_tab(group):
 reset_state()
 tab=group
 draw()

func listen(id):
 reset_state()
 listening=id
 draw()

func cancel():
 reset_state()
 draw()

func ask_reset():
 reset_state()
 proposal=controls.defaults.duplicate()
 question="Restore all keyboard and mouse bindings to their defaults?"
 confirm_label="Restore"
 draw()

func commit():
 var ok=controls.save(proposal,menu.prefs,menu.store.CONFIG)
 reset_state()
 failed=not ok
 feedback="Bindings saved." if ok else "Could not save your changes. Previous bindings kept."
 draw()

func choose(code):
 var id=listening
 if code==controls.keys[id]:
  cancel()
  return
 var hits=controls.clashes(id,code,controls.keys)
 proposal=controls.keys.duplicate()
 proposal[id]=code
 if hits.is_empty():
  commit()
  return
 if hits.size()==1: proposal[hits[0]]=controls.keys[id]
 var old=controls.keys[id]
 if not controls.valid_layout(proposal):
  # If one binding spans both modes, swap the complete pair of keys. Disclose
  # every affected action, including any on a different tab, before saving.
  for a in controls.keys:
   if controls.keys[a]==code: proposal[a]=old
   elif controls.keys[a]==old: proposal[a]=code
 var from=[]
 var to=[]
 for a in controls.keys:
  if proposal[a]!=controls.keys[a]:
   if controls.keys[a]==old: from.append(controls.titles[a])
   else: to.append(controls.titles[a])
 question="Swap %s (%s) with %s (%s)?"%[controls.name_of(old),", ".join(from),controls.name_of(code),", ".join(to)]
 confirm_label="Swap"
 listening=""
 draw()

# Capture before fullscreen, pause navigation and the GUI receive the same press.
func handle(event):
 if listening=="" and question=="": return false
 if not (event is InputEventKey or event is InputEventMouseButton): return false
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
  cancel()
  return true
 if listening=="": return false
 if not event.pressed or (event is InputEventKey and event.echo): return true
 var code=controls.code_of(event)
 if not controls.valid(code):
  feedback="Choose another key or mouse button. Esc cancels."
  failed=true
  draw()
 else: choose(code)
 return true

func small(text,x,y,w,h,callback,active=false,enabled=true):
 var b=menu.button(text,x,y,w,h,callback,active,false,enabled)
 b.add_theme_font_size_override("font_size",16)
 b.clip_text=true
 for state in ["normal","hover","pressed","disabled"]:
  var box=b.get_theme_stylebox(state)
  box.content_margin_left=6
  box.content_margin_right=6
 return b

func draw():
 menu.start_page("controls")
 menu.heading("SYSTEM   /   KEYBOARD & MOUSE","Key Bindings")
 var busy=listening!="" or question!=""
 var hint="ESC   CANCEL" if busy else "CHANGES SAVE AUTOMATICALLY"
 menu.words(hint,695,139,291,14,menu.ICE,menu.game.hud.mono,HORIZONTAL_ALIGNMENT_RIGHT)
 var i=0
 for group in controls.GROUPS:
  var btn=small(group,292+i*140,208,134,38,select_tab.bind(group),tab==group,not busy)
  for style_name in ["normal","hover","pressed","disabled"]:
   btn.get_theme_stylebox(style_name).content_margin_left=30
  btn.draw.connect(tab_icon.bind(btn,group,tab==group))
  i+=1
 var rows=controls.GROUPS[tab]
 for n in rows.size():
  var row=rows[n]
  var id=row[0]
  var x=292+int(n%2)*359
  var y=266+floori(n/2.)*46
  var selected=listening==id
  var swapped=proposal.has(id) and proposal[id]!=controls.keys[id]
  var color=menu.ORANGE if swapped else (menu.ICE if selected else menu.WHITE)
  menu.words(row[1],x,y+5,176,17,color,menu.game.hud.regular)
  var label="Press a key" if selected else controls.name_of(controls.keys[id])
  var b=small(label,x+181,y,154,36,listen.bind(id),selected or swapped,question=="")
  b.name="Key_"+id
  b.tooltip_text="" if busy else "Rebind "+row[1].to_lower()+"    /    "+label
  if swapped: b.add_theme_color_override("font_disabled_color",menu.ORANGE)
 var msg=HELP.get(tab,"")
 if tab=="Combat": msg="Tap %s to dodge, or hold %s and press %s."%[controls.name_of(controls.keys.dodge),controls.label("block"),controls.label("jump")]
 if feedback!="": msg=feedback
 if listening!="" and not failed: msg="Press a key or mouse button for %s. Esc cancels."%controls.titles[listening]
 if question!="": msg=question
 var color=menu.ORANGE if question!="" or failed else (menu.ICE if feedback!="" or listening!="" else menu.SOFT)
 var l=menu.words(msg,292,508,694,16,color)
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.size.y=50
 if question!="":
  menu.button("Cancel",292,574,148,48,cancel)
  menu.button(confirm_label,778,574,208,48,commit,true)
 elif listening!="":
  menu.words("Mouse buttons 1–5 supported",292,577,694,16,menu.SOFT,menu.game.hud.mono)
 else:
  menu.button("Back",292,574,148,48,menu.back)
  menu.button("Restore defaults",778,574,208,48,ask_reset)

# Local 20 px symbols share the line weight and color states of the title menu.
func tab_icon(button,group,active):
 var ink=menu.INK if active or button.is_hovered() else menu.WHITE
 if button.disabled: ink=Color("78919c")
 var p=Vector2(21,19)
 var paths=[]
 match group:
  "Combat":
   paths=[[[0,-9],[8,-6],[7,2],[4,6],[0,9],[-4,6],[-7,2],[-8,-6],[0,-9]],[[0,-5],[0,5]]]
  "Movement":
   paths=[[[-8,-7],[-1,0],[-8,7]],[[0,-7],[7,0],[0,7]]]
  "World":
   button.draw_arc(p,8.5,0.,TAU,40,ink,1.6,true)
   paths=[[[4,-4],[1,1],[-4,4],[-1,-1],[4,-4]]]
  "Building":
   paths=[[[-9,0],[0,-8],[9,0]],[[-7,-2],[-7,7],[-2,7],[-2,1],[2,1],[2,7],[7,7],[7,-2]]]
  "Toolbar":
   for x in [-8,2]:
    for y in [-8,2]: button.draw_rect(Rect2(p+Vector2(x,y),Vector2(6,6)),ink,false,1.5,true)
 for path in paths:
  var points=PackedVector2Array()
  for v in path: points.append(p+Vector2(v[0],v[1]))
  button.draw_polyline(points,ink,1.7,true)
