extends RefCounted

# Every place you can travel to, on the map's side panel: nearest first, with names you can change.
const X=909.
const WIDE=314.
const ROW=25.
const LONGEST=24
const INK=Color("081829")
const GOLD=Color("ffbc74")
var stops=[]
var chosen=0
var top=0
var rows=9
var y=250.
var typing=null

func open(t):
 typing=null
 top=0
 chosen=0
 # The valley map has less room beside it
 y=250. if t.g.world.rescued else 488.
 rows=9 if t.g.world.rescued else 4
 stops=t.stations()
 var here=t.here()
 var far={}
 for key in stops: far[key]=t.pad(key).distance_to(here)
 stops.sort_custom(func(a,b): return far[a]<far[b])
 # Back out to where you came from, or else the nearest
 for i in stops.size():
  if t.came_from and is_same(t.pad_record(stops[i]),t.came_from) and not is_here(t,stops[i]):
   chosen=i
   break
  if is_here(t,stops[chosen]): chosen=i
 reveal()

func is_here(t,key): return t.pad(key).distance_to(t.here())<t.min_jump_dist(key)
func key(): return stops[chosen] if chosen<stops.size() else ""
func pick(name):
 var i=stops.find(name)
 if i>=0:
  chosen=i
  reveal()
 return i>=0
func step(n):
 if stops.is_empty(): return
 chosen=posmod(chosen+n,stops.size())
 reveal()
func reveal(): slide(clampi(top,chosen-rows+1,chosen))
func slide(to): top=clampi(to,0,maxi(0,stops.size()-rows))

func area(): return Rect2(X,y,WIDE,ROW*rows)
func go(): return Rect2(X,493.,WIDE,46.) if rows>4 else Rect2(X,591.,WIDE,34.)
func rename_spot(): return Rect2(X+WIDE-110.,y-27.,110.,24.)
func row_at(p):
 var i=top+int((p.y-y)/ROW)
 return i if area().has_point(p) and i<stops.size() else -1

func start(t):
 var rec=t.pad_record(key())
 if rec: typing=rec.title
func finish(t,keep=true):
 var rec=t.pad_record(key())
 var name=typing.strip_edges() if typing!=null else ""
 typing=null
 if not keep or not rec or name=="" or name==rec.title: return
 rec.title=name
 t.g.save_game()

# True when a key belonged to the list
func press(t,event):
 if typing!=null:
  if not event.pressed: return true
  if event.keycode in [KEY_ENTER,KEY_KP_ENTER]: finish(t)
  elif event.keycode==KEY_ESCAPE: finish(t,false)
  elif event.keycode==KEY_BACKSPACE: typing=typing.left(-1)
  elif event.unicode>=32 and event.unicode!=127 and typing.length()<LONGEST: typing+=char(event.unicode)
  return true
 if not event.pressed: return false
 match event.keycode:
  KEY_UP,KEY_LEFT: step(-1)
  KEY_DOWN,KEY_RIGHT: step(1)
  KEY_R: if not event.echo: start(t)
  KEY_ENTER,KEY_KP_ENTER: if not event.echo: t.travel(key())
  _: return false
 return true

# True when a click or the wheel belonged to the list
func click(t,event,p):
 var wheel=event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]
 if wheel and event.pressed and typing==null and area().grow(8.).has_point(p):
  slide(top+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1))
  return true
 if event.button_index!=MOUSE_BUTTON_LEFT or not event.pressed: return false
 var i=row_at(p)
 if typing!=null:
  if i==chosen: return true
  finish(t)
 if rename_spot().has_point(p): start(t)
 elif go().has_point(p): t.travel(key())
 elif i>=0:
  chosen=i
  if event.double_click: t.travel(key())
 else: return area().has_point(p)
 return true

func draw(h,t,cursor):
 var rec=t.pad_record(key())
 h.label(X,y-10.,"WHERE TO   /   %d"%stops.size(),h.ICE)
 if rec:
  var hot=rename_spot().has_point(cursor)
  h.txt(Vector2(X,y-10.),"ENTER  SAVE" if typing!=null else "R  RENAME",15,GOLD if typing!=null or hot else h.DIM,h.mono,HORIZONTAL_ALIGNMENT_RIGHT,WIDE)
 for n in mini(rows,stops.size()-top):
  var i=top+n
  var key=stops[i]
  var it=t.pad_record(key)
  var at=y+n*ROW
  var on=i==chosen
  var tone=GOLD if on else (h.ICE if it else h.PALE)
  h.rect(X,at,WIDE,ROW-2.,Color("284857") if on else (Color("1b3a4c") if row_at(cursor)==i else Color("112a3a")))
  mark(h,Vector2(X+15.,at+11.5),tone,it!=null,it!=null and t.is_base(it))
  if on and typing!=null:
   h.rect(X+28.,at+1.,WIDE-30.,ROW-4.,INK)
   h.txt(Vector2(X+34.,at+17.),typing+("|" if Time.get_ticks_msec()%900<520 else ""),16,h.PALE,h.bold,HORIZONTAL_ALIGNMENT_LEFT,WIDE-40.)
   continue
  h.txt(Vector2(X+34.,at+17.),t.station_label(key),16,h.PALE,h.bold if on else h.regular,HORIZONTAL_ALIGNMENT_LEFT,204.)
  h.txt(Vector2(X,at+17.),"HERE" if is_here(t,key) else t.distance_text(t.here().distance_to(t.pad(key))),14,tone if on else h.DIM,h.mono,HORIZONTAL_ALIGNMENT_RIGHT,WIDE-10.)
 if stops.size()>rows:
  h.rect(X+WIDE+5.,y,3.,ROW*rows-2.,Color("153041"))
  h.rect(X+WIDE+5.,y+(ROW*rows-2.)*top/stops.size(),3.,(ROW*rows-2.)*rows/stops.size(),h.ICE)
 var ready=not is_here(t,key())
 var spot=go()
 var away=t.here().distance_to(t.pad(key()))
 h.draw_rect(spot,h.ICE if ready else Color("284857"))
 h.txt(Vector2(X,spot.get_center().y+6.),"Travel   /   Trip "+h.clock(ceili(away/t.DRIVE_SPEED)) if ready else "You are here",18,INK if ready else h.DIM,h.bold,HORIZONTAL_ALIGNMENT_CENTER,WIDE)

# Three dots for a base portal, a diamond for an outer pad, one dot for anywhere else
func mark(h,p,tone,pad,base):
 if base: for a in 3: h.draw_circle(p+Vector2.from_angle(TAU*a/3.-PI/2.)*4.8,3.,tone)
 elif pad: h.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-6),p+Vector2(6,0),p+Vector2(0,6),p+Vector2(-6,0)]),tone)
 else: h.draw_circle(p,4.,tone)
