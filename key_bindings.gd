extends RefCounted
# Positive values are physical keys. Mouse buttons are stored as negative indices.
# Two contexts let a single key have a different job during construction.
const PLAY=1
const BUILD=2
const BOTH=3
const LEFT=-MOUSE_BUTTON_LEFT
const RIGHT=-MOUSE_BUTTON_RIGHT
const MOUSE={LEFT:"Left mouse",RIGHT:"Right mouse",-MOUSE_BUTTON_MIDDLE:"Middle mouse",-MOUSE_BUTTON_XBUTTON1:"Mouse 4",-MOUSE_BUTTON_XBUTTON2:"Mouse 5"}
const SHORT={LEFT:"LMB",RIGHT:"RMB",-MOUSE_BUTTON_MIDDLE:"MMB",-MOUSE_BUTTON_XBUTTON1:"M4",-MOUSE_BUTTON_XBUTTON2:"M5",KEY_ALT:"L Alt"}
const GROUPS={
 "Combat":[
  ["attack","Attack / cut",LEFT,PLAY],["block","Block / cancel",RIGHT,PLAY],
  ["dodge","Dodge",KEY_ALT,PLAY],["meal","Eat and drink",KEY_Z,BOTH],
  ["wrap","Bandage",KEY_C,BOTH],["drink","Health drink",KEY_T,BOTH]],
 "Movement":[
  ["forward","Move forward",KEY_W,BOTH],["back","Move back",KEY_S,BOTH],
  ["left","Strafe left",KEY_A,BOTH],["right","Strafe right",KEY_D,BOTH],
  ["sprint","Sprint",KEY_SHIFT,BOTH],["jump","Jump",KEY_SPACE,BOTH],
  ["drive","Overdrive",KEY_V,PLAY],["sit","Sit",KEY_X,BOTH]],
 "World":[
  ["use","Interact",KEY_E,BOTH],["pack","Pack / catalog",KEY_TAB,BOTH],
  ["scan","Scan",KEY_Q,BOTH],["lamp","Lamp",KEY_F,BOTH],
  ["map","Map",KEY_M,BOTH],["mini","Minimap",KEY_N,BOTH],
  ["rest","Rest",KEY_R,PLAY],["order","Pet / crops",KEY_G,PLAY],
  ["save","Quick save",KEY_F5,BOTH]],
 "Building":[
  ["build","Build mode",KEY_B,BOTH],["rotate","Rotate",KEY_R,BUILD],
  ["place","Place",LEFT,BUILD],["remove","Dismantle",RIGHT,BUILD],
  ["free","Free placement",KEY_ALT,BUILD]],
 "Toolbar":[
  ["slot1","Slot 1",KEY_1,BOTH],["slot2","Slot 2",KEY_2,BOTH],
  ["slot3","Slot 3",KEY_3,BOTH],["slot4","Slot 4",KEY_4,BOTH],
  ["slot5","Slot 5",KEY_5,BOTH],["slot6","Slot 6",KEY_6,BOTH],
  ["slot7","Slot 7",KEY_7,BOTH],["slot8","Slot 8",KEY_8,BOTH],
  ["slot9","Slot 9",KEY_9,BOTH],["slot10","Slot 10",KEY_0,BOTH]]
}
var defaults={}
var titles={}
var contexts={}
var keys={}
var play={}
var build={}
var labels={}
var invalid=false
var customized=false

func _init():
 for group in GROUPS.values():
  for row in group:
   defaults[row[0]]=row[2]
   titles[row[0]]=row[1]
   contexts[row[0]]=row[3]
 apply(defaults)

func valid(code):
 if typeof(code)!=TYPE_INT: return false
 if MOUSE.has(code): return true
 if code<=0 or code>KEY_CODE_MASK or code in [KEY_ESCAPE,KEY_F11,KEY_META,KEY_UNKNOWN]: return false
 return OS.get_keycode_string(code)!=""

func clashes(id,code,layout):
 var hits=[]
 for other in layout:
  if id!=other and layout[other]==code and (contexts[id]&contexts[other])!=0: hits.append(other)
 return hits

func valid_layout(layout):
 if layout.size()!=defaults.size(): return false
 for id in defaults:
  if not valid(layout.get(id)) or not clashes(id,layout[id],layout).is_empty(): return false
 return true

func apply(layout):
 keys=layout.duplicate()
 customized=layout!=defaults
 play.clear()
 build.clear()
 labels.clear()
 for id in keys:
  var code=keys[id]
  if contexts[id]&PLAY: play[code]=id
  if contexts[id]&BUILD: build[code]=id
  labels[id]=name_of(code,true)

func restore(prefs):
 var layout=defaults.duplicate()
 for id in defaults: layout[id]=prefs.get_value("bindings",id,defaults[id])
 invalid=not valid_layout(layout)
 apply(defaults if invalid else layout)

func save(layout,prefs,path):
 if not valid_layout(layout): return false
 # A failed write leaves the active controls and the menu's settings intact.
 var prior={}
 if prefs.has_section("bindings"):
  for id in prefs.get_section_keys("bindings"): prior[id]=prefs.get_value("bindings",id)
  prefs.erase_section("bindings")
 for id in layout:
  if layout[id]!=defaults[id]: prefs.set_value("bindings",id,layout[id])
 if prefs.save(path)!=OK:
  if prefs.has_section("bindings"): prefs.erase_section("bindings")
  for id in prior: prefs.set_value("bindings",id,prior[id])
  return false
 apply(layout)
 invalid=false
 return true

func name_of(code,short=false):
 if short and SHORT.has(code): return SHORT[code]
 if MOUSE.has(code): return MOUSE[code]
 if code==KEY_ALT: return "Left Alt"
 var local=code if DisplayServer.get_name()=="headless" else DisplayServer.keyboard_get_keycode_from_physical(code)
 return OS.get_keycode_string(local if local else code)

func label(id): return labels[id]
func slot(i): return label("slot"+str(i+1))

func code_of(event):
 if event is InputEventMouseButton: return -event.button_index
 if event is InputEventKey:
  var code=event.physical_keycode if event.physical_keycode else event.keycode
  if code==KEY_ALT and event.location==KEY_LOCATION_RIGHT: return 0
  return code
 return 0

func action(event,building=false):
 return (build if building else play).get(code_of(event),"")

func held(id):
 var code=keys[id]
 if code<0: return Input.is_mouse_button_pressed(-code)
 return Input.is_physical_key_pressed(code)

func combat_hint():
 return "Hold %s to block. Tap %s to dodge in the direction you’re moving."%[label("block"),name_of(keys.dodge)]

# Only fixed instructional phrases are translated. Do not change the target strings
# used by interaction logic, or replace loose letters in names or dialogue.
const PHRASES={
 "Press E ":"Press {use} ","press E ":"press {use} ","Hold E ":"Hold {use} ","hold E ":"hold {use} ",
 "Press Q ":"Press {scan} ","Press M ":"Press {map} ","Press B":"Press {build}",
 "then E at":"then {use} at","mode (B)":"mode ({build})","B, then Tab":"{build}, then {pack}",
 "then Tab":"then {pack}","Press Tab":"Press {pack}","Press X ":"Press {sit} ",
 "V gives":"{drive} gives"," Q   Scan":" {scan}   Scan","E near her":"{use} near her",
 "E to carry":"{use} to carry","E at Workbench":"{use} at Workbench","B to build":"{build} to build",
 "Hold the left mouse button":"Hold {attack}","LMB":"{attack}","RMB":"{block}",
 "wheel or R":"wheel or {rotate}","Hold Alt":"Hold {free}"
}
const LEGACY_DEFENSE="Hold right mouse to block. With it held, Space dodges the way you’re moving."
func instructions(text):
 if text.ends_with(LEGACY_DEFENSE):
  return text.trim_suffix(LEGACY_DEFENSE)+combat_hint()
 if text.contains("{dodge}"): return text.format(labels)
 if not customized: return text
 for term in PHRASES:
  if text.contains(term): text=text.replace(term,PHRASES[term])
 return text.format(labels) if text.contains("{") else text

func target(text):
 if not customized: return text
 if text.begins_with("LMB / E "): text="{place} / {use} "+text.substr(8)
 elif text.begins_with("E / R "): text="{use} / {rest} "+text.substr(6)
 elif text.begins_with("E "): text="{use} "+text.substr(2)
 elif text.begins_with("HOLD E "): text="HOLD {use} "+text.substr(7)
 elif text.begins_with("HOLD LMB "): text="HOLD {attack} "+text.substr(9)
 return text.replace("    G    ","    {order}    ").replace("    X by a fire","    {sit} by a fire").replace("    M  Preview","    {map}  Preview").format(labels)
