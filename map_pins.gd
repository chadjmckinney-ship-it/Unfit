extends RefCounted

# Pins belong to the journey. The editor holds a draft until Save.
const INK=Color("081829")
const GOLD=Color("ffbc74")
const COLORS=[Color("76ffe3"),Color("9cbfff"),Color("b1dc83"),Color("ff8876"),GOLD]
const LIST=Rect2(909,360,320,192)
const ROW=32
const ROWS=6
const NAME=Rect2(909,272,320,40)
const SHOW=Rect2(909,405,320,34)
const SAVE=Rect2(909,456,155,40)
const CANCEL=Rect2(1074,456,155,40)
const DELETE=Rect2(909,511,320,36)
var index=-1
var draft={}
var top=0
var selected=false
var confirming=false

func reset():
 draft={}
 index=-1
 selected=false
 confirming=false

func edit(t,p,i=-1):
 index=i
 confirming=false
 selected=true
 draft=t.pins[i].duplicate() if i>=0 else {"p":p,"title":"","icon":4,"show":true}

func finish(t):
 var name=draft.title.strip_edges()
 if name=="": name=t.PIN_ICONS[draft.icon]+" "+str(t.pins.size()+1 if index<0 else index+1)
 draft.title=name
 if index<0:
  t.pins.append(draft)
  top=maxi(0,t.pins.size()-ROWS)
 else: t.pins[index]=draft
 reset()
 t.g.save_game()

func key(t,event):
 if not draft: return false
 if not event.pressed: return true
 match event.keycode:
  KEY_ESCAPE: reset()
  KEY_ENTER,KEY_KP_ENTER:
   if not event.echo: finish(t)
  KEY_BACKSPACE,KEY_DELETE:
   draft.title="" if selected else draft.title.left(-1)
   selected=false
  KEY_A:
   if event.ctrl_pressed or event.meta_pressed:
    selected=true
    return true
   type_letter(t,event)
  _:
   type_letter(t,event)
 return true

func type_letter(t,event):
 if event.unicode<32 or event.unicode==127 or event.ctrl_pressed or event.meta_pressed: return
 if selected: draft.title=""
 selected=false
 confirming=false
 if draft.title.length()<t.PIN_LIMIT: draft.title+=char(event.unicode)

func icon_box(i):
 return Rect2(909+i*65,332,60,60)

func handle(chart,t,event,p):
 if not event.pressed: return false
 if draft:
  if event.button_index==MOUSE_BUTTON_RIGHT: reset()
  elif event.button_index==MOUSE_BUTTON_LEFT:
   if NAME.has_point(p): selected=true
   if CANCEL.has_point(p): reset()
   elif SAVE.has_point(p): finish(t)
   elif SHOW.has_point(p): draft.show=not draft.show
   elif index>=0 and DELETE.has_point(p):
    if confirming:
     t.pins.remove_at(index)
     top=mini(top,maxi(0,t.pins.size()-ROWS))
     reset()
     t.g.save_game()
    else: confirming=true
   else:
    confirming=false
    for i in t.PIN_ICONS.size():
     if icon_box(i).has_point(p): draft.icon=i
  return true
 if t.can_jump() or not LIST.has_point(p): return false
 if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
  top=clampi(top+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,maxi(0,t.pins.size()-ROWS))
  return true
 var i=top+int((p.y-LIST.position.y)/ROW)
 if i>=t.pins.size(): return true
 var pin=t.pins[i]
 if event.button_index==MOUSE_BUTTON_LEFT:
  if p.x>=1174:
   pin.show=not pin.show
   t.g.save_game()
  else:
   chart.view=pin.p
   chart.atlas=null
   edit(t,pin.p,i)
 return true

static func symbol(h,p,id,r=10.):
 var tone=COLORS[id]
 h.draw_circle(p,r+3.,INK)
 var points=PackedVector2Array()
 match id:
  0:
   points=PackedVector2Array([p+Vector2(-r,r*.7),p+Vector2(0,-r),p+Vector2(r,r*.7),p+Vector2(r*.25,r*.7),p,p+Vector2(-r*.25,r*.7)])
  1:
   for i in 6: points.append(p+Vector2.from_angle(i*TAU/6.-PI/2.)*r)
  2:
   h.draw_circle(p+Vector2(0,r*.25),r*.68,tone)
   h.draw_line(p,p+Vector2(r*.6,-r),tone,2.,true)
   return
  3:
   h.draw_line(p-Vector2(0,r*.88),p+Vector2(0,r*.22),tone,3.,true)
   h.draw_circle(p+Vector2(0,r*.72),r*.19,tone)
   return
  4:
   for i in 10: points.append(p+Vector2.from_angle(i*TAU/10.-PI/2.)*r*(1. if i%2==0 else .45))
 h.draw_colored_polygon(points,tone)
 if id==1: h.draw_line(p+Vector2(0,-r),p+Vector2(0,r),INK,1.5,true)

func draw_world(h,chart,t):
 for s in t.signals.values():
  var p=chart.screen(s.p)
  if not chart.BOUNDS.has_point(p): continue
  h.draw_circle(p,11.,INK)
  h.draw_arc(p,10.,0.,TAU,24,GOLD,1.,true)
  h.txt(p+Vector2(-10,6),"?",16,GOLD,h.bold,HORIZONTAL_ALIGNMENT_CENTER,20)
 for i in t.pins.size():
  if i==index: continue
  var pin=t.pins[i]
  var p=chart.screen(pin.p)
  if not chart.BOUNDS.has_point(p): continue
  symbol(h,p,pin.icon)
  if pin.show: h.draw_arc(p,14.,0.,TAU,28,COLORS[pin.icon],1.5,true)
  if (chart.zoom==0 and chart.screen(t.here()).distance_to(p)>50.) or chart.cursor.distance_to(p)<15.:
   var width=h.mono.get_string_size(pin.title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+16.
   var pos=Vector2(clampf(p.x-width*.5,50.,848.-width),p.y-40. if p.y>101. else p.y+17.)
   h.draw_rect(Rect2(pos,Vector2(width,22)),INK)
   h.txt(pos+Vector2(8,16),pin.title,14,COLORS[pin.icon],h.mono)
 if draft:
  var p=chart.screen(draft.p)
  symbol(h,p,draft.icon,12.)
  h.draw_arc(p,18.,0.,TAU,36,h.PALE,2.,true)

func button(h,r,caption,cursor,tone,primary=false):
 var hot=r.has_point(cursor)
 h.draw_rect(r,tone if primary else Color("284857" if hot else "153041"))
 if hot: h.draw_rect(r,tone,false,1.)
 h.txt(r.position+Vector2(0,r.size.y*.5+6),caption,16,INK if primary else tone,h.bold,HORIZONTAL_ALIGNMENT_CENTER,r.size.x)

func draw_editor(h,t,cursor):
 h.label(909,252,"EDIT PIN" if index>=0 else "NEW PIN",h.ICE)
 h.txt(Vector2(909,252),t.distance_text(t.here().distance_to(draft.p)),15,h.DIM,h.mono,HORIZONTAL_ALIGNMENT_RIGHT,320)
 h.draw_rect(NAME,Color("254457" if selected else "142e40"))
 h.draw_rect(NAME,h.ICE,false,1.)
 var title=draft.title
 if title=="": title="Type a name"
 elif not selected and Time.get_ticks_msec()%900<480: title+="|"
 h.txt(Vector2(921,298),title,18,h.DIM if draft.title=="" else h.PALE,h.mono)
 for i in t.PIN_ICONS.size():
  var rect=icon_box(i)
  h.draw_rect(rect,Color("274558") if rect.has_point(cursor) or draft.icon==i else Color("112a3a"))
  if draft.icon==i: h.draw_rect(rect,COLORS[i],false,2.)
  symbol(h,rect.get_center()-Vector2(0,9),i)
  h.txt(rect.position+Vector2(0,51),t.PIN_ICONS[i],13,COLORS[i],h.bold,HORIZONTAL_ALIGNMENT_CENTER,60)
 button(h,SHOW,"Show on compass    /    "+("ON" if draft.show else "OFF"),cursor,h.ICE if draft.show else h.DIM)
 button(h,SAVE,"Save pin",cursor,h.ICE,true)
 button(h,CANCEL,"Cancel",cursor,h.PALE)
 if index>=0: button(h,DELETE,"Click again to delete" if confirming else "Delete pin",cursor,COLORS[3])

func draw_list(h,t,cursor):
 h.label(909,348,"MY PINS   /   %d"%t.pins.size(),h.ICE)
 h.txt(Vector2(909,348),"COMPASS",13,h.DIM,h.mono,HORIZONTAL_ALIGNMENT_RIGHT,320)
 if t.pins.is_empty():
  h.txt(Vector2(909,399),"Click the map to add a pin.",18,h.PALE,h.bold)
  h.txt(Vector2(909,430),"Name it and choose its icon.",16,h.DIM)
  h.txt(Vector2(909,456),"Toggle each pin on your compass.",16,h.DIM)
  return
 for n in mini(ROWS,t.pins.size()-top):
  var pin=t.pins[top+n]
  var y=LIST.position.y+ROW*n
  var row=Rect2(909,y,320,30)
  h.draw_rect(row,Color("224357" if row.has_point(cursor) else "102738"))
  symbol(h,Vector2(926,y+15),pin.icon,8.)
  h.txt(Vector2(944,y+20),pin.title,14,h.PALE,h.mono,HORIZONTAL_ALIGNMENT_LEFT,158)
  h.txt(Vector2(1101,y+20),t.distance_text(t.here().distance_to(pin.p)),13,h.DIM,h.mono,HORIZONTAL_ALIGNMENT_RIGHT,67)
  h.rect(1174,y,55,30,Color("23505a" if pin.show else "162f40"))
  h.txt(Vector2(1174,y+20),"ON" if pin.show else "OFF",14,h.ICE if pin.show else h.DIM,h.bold,HORIZONTAL_ALIGNMENT_CENTER,55)
 if t.pins.size()>ROWS:
  h.rect(1235,360,3,192,Color("153041"))
  h.rect(1235,360+192.*top/t.pins.size(),3,192.*ROWS/t.pins.size(),h.ICE)

# Show bearings together, with one label for whichever pin is most directly ahead.
func compass(h,t):
 var g=t.g
 var left=h.compass_min()+12.
 var right=h.compass_max()-12.
 var chosen=null
 var best=INF
 var at=0.
 var bearing=0.
 for pin in t.pins:
  if not pin.show: continue
  var d=pin.p-t.here()
  if d.length_squared()<12.25: continue
  var angle=atan2(g.aim.x*d.y-g.aim.z*d.x,g.aim.x*d.x+g.aim.z*d.y)
  var x=clampf(640.+angle*270.,left,right)
  if absf(angle)<best:
   chosen=pin
   best=absf(angle)
   bearing=angle
   at=x
  symbol(h,Vector2(x,70),pin.icon,6.)
 if chosen==null: return false
 symbol(h,Vector2(at,70),chosen.icon,8.)
 var arrow="< " if bearing<-.12 else ""
 var suffix=" >" if bearing>.12 else ""
 var name=chosen.title
 var width=right-left+18.
 var dist=" "+t.distance_text(chosen.p.distance_to(t.here()))
 var limit=maxi(2,int(width/9.)-dist.length()-arrow.length()-suffix.length()-2)
 if name.length()>limit: name=name.left(limit-1)+"…"
 var text=arrow+name+dist+suffix
 var wide=minf(width,h.mono.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+20.)
 var x=clampf(at,left-9.+wide*.5,right+9.-wide*.5)
 h.rect(x-wide*.5,81,wide,24,h.PANEL)
 h.txt(Vector2(x-wide*.5,99),text,15,COLORS[chosen.icon],h.mono,HORIZONTAL_ALIGNMENT_CENTER,wide)
 return true
