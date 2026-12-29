extends RefCounted

# Stable keys are shared with the map filters. A new row defaults to visible.
const SECTION="map_markers"
const TYPES={
 "signal":"Signals",
 "wreck":"Crash site",
 "relay":"Relay",
 "survey":"Survey wrecks",
 "array":"Array ruins",
 "cave":"Caves",
 "waystone":"Waystones",
 "base":"Base Waystones",
 "core":"Settlement cores",
 "pin":"Personal pins",
}
const SITES={1:"survey",2:"array",4:"cave"}
const ROW=29
const MAX_ROWS=10
const ORIGIN=Vector2(700,93)
const WIDTH=246
var hidden={}
var top=0
var save_failed=false

func visible(key): return not hidden.has(key)

func read(prefs):
 hidden.clear()
 for key in TYPES:
  var on=prefs.get_value(SECTION,key,true)
  if on is bool and not on: hidden[key]=true

func persist(menu):
 if not menu: return
 for key in TYPES: menu.prefs.set_value(SECTION,key,visible(key))
 save_failed=menu.prefs.save(menu.store.CONFIG)!=OK

func rows(): return mini(MAX_ROWS,TYPES.size())
func box(): return Rect2(ORIGIN,Vector2(WIDTH,ROW*rows()+92))
func row(i): return Rect2(ORIGIN+Vector2(8,8+ROW*i),Vector2(WIDTH-16,ROW))
func action(show):
 return Rect2(ORIGIN+Vector2(10 if show else 126,ROW*rows()+48),Vector2(110,34))

func handle(menu,event,p):
 if not box().has_point(p): return false
 if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  top=clampi(top+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,TYPES.size()-rows())
 elif event.button_index==MOUSE_BUTTON_LEFT:
  if action(true).has_point(p): hidden.clear()
  elif action(false).has_point(p):
   for key in TYPES: hidden[key]=true
  else:
   var i=floori((p.y-ORIGIN.y-8)/ROW)
   if i<0 or i>=rows() or not row(i).has_point(p): return true
   var key=TYPES.keys()[top+i]
   if visible(key): hidden[key]=true
   else: hidden.erase(key)
  persist(menu)
 return true

func draw(h,chart,t):
 var cursor=chart.cursor
 chart.card(h,box())
 var keys=TYPES.keys()
 for i in rows():
  var key=keys[top+i]
  var on=visible(key)
  var area=row(i)
  if area.has_point(cursor): h.draw_rect(area,Color("234457"))
  var p=area.position+Vector2(15,ROW*.5)
  var label=TYPES[key]
  var tone=h.ICE
  var kind=key
  var ring=false
  if key in SITES.values():
   tone=chart.MARKERS[SITES.find_key(key)]
   kind="site"
  elif key in ["waystone","base"]:
   kind="pad"
   ring=key=="base"
  elif key=="wreck": tone=h.PALE
  elif key=="relay":
   ring=true
   if t.g.strider.relay: label="Strider"
   else: tone=h.ORANGE
  if key=="pin": chart.marks.symbol(h,p,4,9.)
  else: chart.markers.icon(h,chart,t,p,{"kind":kind,"tone":tone,"ring":ring})
  h.txt(p+Vector2(20,5),label,16,h.PALE if on else h.DIM)
  var at=area.end-Vector2(25,22)
  var check=Rect2(at,Vector2(16,16))
  h.draw_rect(check,h.ICE if on else Color("648393"),on)
  if on:
   h.draw_polyline(PackedVector2Array([at+Vector2(3,8),at+Vector2(7,12),at+Vector2(13,4)]),chart.INK,2.3,true)
 if TYPES.size()>rows():
  var height=rows()*ROW
  h.rect(box().end.x-6,ORIGIN.y+8+float(height)*top/TYPES.size(),3,float(height)*rows()/TYPES.size(),h.ICE)
 var foot=ORIGIN+Vector2(15,ROW*rows()+18)
 h.rect(foot.x-4,foot.y-8,WIDTH-22,1,Color("254457"))
 if save_failed: h.txt(foot+Vector2(0,15),"Couldn't save settings",15,h.ORANGE)
 else:
  h.draw_rect(Rect2(foot,Vector2(16,16)),chart.FOG)
  h.draw_rect(Rect2(foot,Vector2(16,16)),h.DIM,false,1.)
  h.txt(foot+Vector2(28,13),"Unsurveyed",15,h.DIM)
 chart.marks.button(h,action(true),"Show All",cursor,h.ICE)
 chart.marks.button(h,action(false),"Hide All",cursor,h.PALE)
