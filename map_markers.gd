extends RefCounted

# One set of screen-space targets for both drawing and hit testing.
const INK=Color("081829")
const GOLD=Color("ffbc74")
const TEAL=Color("76ffe3")
const ROWS=6
const ROW=32
var groups=[]
var choices=[]
var top=0
var box=Rect2()
var player
var bounds
var obstacles=[]
var separation

func safe_point(raw):
 var at=raw.clamp(bounds.position,bounds.end)
 # Keep the outermost cells clickable under the scale and corner buttons.
 for rect in obstacles:
  if rect.has_point(at): at.y=rect.end.y if at.y<bounds.get_center().y else rect.position.y
 return at

func add(chart,loc,kind,title,tone,id=null,ring=false):
 var raw=chart.screen(loc)
 if not chart.BOUNDS.grow(.01).has_point(raw): return
 var at=safe_point(raw)
 if at.distance_to(player)<31.:
  var dir=(at-player).normalized() if at!=player else Vector2.RIGHT
  for i in 8:
   var next=player+dir.rotated(i*PI*.25)*34.
   if bounds.has_point(next) and not obstacles.any(func(r): return r.has_point(next)):
    at=next
    break
 var item={"kind":kind,"loc":loc,"title":title,"tone":tone,"id":id,"ring":ring}
 for group in groups:
  if group.at.distance_squared_to(at)<separation*separation:
   group.items.append(item)
   return
 groups.append({"at":at,"raw":raw,"items":[item]})

func collect(chart,g):
 groups.clear()
 var t=g.trip
 bounds=chart.BOUNDS.grow(-18)
 obstacles=[chart.scale_box().grow(18),chart.BUTTONS[4].grow(18),Rect2(673,632,273,34).grow(18),chart.region_box().grow(18)]
 player=chart.screen(t.here())
 if chart.BOUNDS.grow(.01).has_point(player): player=safe_point(player)
 separation=[30.,32.,36.,41.,46.][chart.zoom]
 # Filter before grouping so invisible markers cannot affect counts or hits.
 var legend=chart.legend
 if legend.visible("pin"):
  for i in t.pins.size():
   var pin=t.pins[i]
   add(chart,pin.p,"pin",pin.title,chart.marks.COLORS[pin.icon],i,pin.show)
 for i in g.builder.transit_pads.size():
  var pad=g.builder.transit_pads[i]
  var base=t.is_base(pad)
  if legend.visible("base" if base else "waystone"):
   add(chart,Vector2(pad.pos.x,pad.pos.z),"pad",pad.title,TEAL,"pad:%d"%i,base)
 if legend.visible("core"):
  for c in g.builder.cores:
   add(chart,chart.Settlement.flat(c.pos),"core",c.title,chart.core_color(g.hud,g,c))
 var walker=g.strider
 if legend.visible("relay") and chart.zoom==0 and walker.alive():
  add(chart,Vector2(walker.p.x,walker.p.z),"site","Strider" if walker.relay else "Your relay",TEAL if walker.relay else g.hud.ORANGE,null,true)
 if legend.visible("wreck"): add(chart,g.world.WRECK,"site","Wreck",g.hud.PALE)
 for key in t.known:
  var s=t.known[key]
  if legend.visible(legend.SITES[s.kind]):
   add(chart,s.p,"site",chart.Wilds.SITES[s.kind],chart.MARKERS[s.kind],null,t.visited.has(key))
 if legend.visible("signal"):
  for s in t.signals.values(): add(chart,s.p,"signal","Signal",GOLD)

func hit(p):
 for group in groups:
  if group.at.distance_squared_to(p)<=225.: return group
 return null

func expand(group):
 choices=group.items
 top=0
 var size=Vector2(304,44+ROW*mini(ROWS,choices.size()))
 var at=group.at+Vector2(21,-size.y*.5)
 if at.x+size.x>bounds.end.x: at.x=group.at.x-21-size.x
 box=Rect2(at.clamp(bounds.position+Vector2(0,38),bounds.end-size-Vector2(0,42)),size)

func scroll(step): top=clampi(top+step,0,maxi(0,choices.size()-ROWS))

func row_at(p):
 var local=p-box.position-Vector2(8,36)
 if not Rect2(0,0,box.size.x-16,ROW*mini(ROWS,choices.size())).has_point(local): return null
 return choices[top+floori(local.y/ROW)]

func icon(h,chart,t,p,item):
 var tone=item.tone
 h.draw_circle(p,11.,INK)
 match item.kind:
  "pin":
   chart.marks.symbol(h,p,t.pins[item.id].icon,9.)
   if item.ring: h.draw_arc(p,13.,0.,TAU,28,tone,1.5,true)
  "signal":
   h.draw_arc(p,10.,0.,TAU,24,GOLD,1.,true)
   h.txt(p+Vector2(-10,6),"?",16,GOLD,h.bold,HORIZONTAL_ALIGNMENT_CENTER,20)
  "pad":
   chart.list.mark(h,p,tone,true,item.ring)
   h.draw_arc(p,10.,0.,TAU,24,tone,1.4,true)
  "core": h.draw_rect(Rect2(p-Vector2.ONE*5,Vector2.ONE*10),tone)
  _:
   chart.pin(h,p,tone)
   if item.ring: h.draw_arc(p,10.,0.,TAU,24,TEAL,1.,true)

func draw(h,chart,t):
 var hot=hit(chart.cursor) if chart.panel=="" and not chart.marks.draft and not chart.drag else null
 var selected=chart.list.key() if chart.panel=="travel" else ""
 for group in groups:
  var p=group.at
  if p.distance_to(group.raw)>5.: h.draw_line(group.raw,p,Color("b1e0f697"),1.5,true)
  var active=selected!="" and group.items.any(func(it): return it.kind=="pad" and it.id==selected)
  var count=group.items.size()
  if count==1: icon(h,chart,t,p,group.items[0])
  else:
   var color=GOLD if group.items.all(func(it):return it.kind=="signal") else TEAL
   h.draw_circle(p,15.,INK)
   h.draw_arc(p,13.,0.,TAU,32,color,1.7,true)
   h.txt(p+Vector2(-15,5),str(count),12 if count>99 else 15,color,h.bold,HORIZONTAL_ALIGNMENT_CENTER,30)
  if active or is_same(hot,group): h.draw_arc(p,16.,0.,TAU,32,GOLD if active else h.PALE,1.6,true)
 if hot!=null:
  var name=hot.items[0].title if hot.items.size()==1 else "%d markers"%hot.items.size()
  var width=h.bold.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+20.
  var pos=(hot.at-Vector2(width*.5,45)).clamp(bounds.position,bounds.end-Vector2(width,25))
  if hot.at.y-pos.y<40 or obstacles.any(func(rect):return rect.intersects(Rect2(pos,Vector2(width,25))) and rect.position.y<bounds.get_center().y): pos.y=hot.at.y+19.
  h.draw_rect(Rect2(pos,Vector2(width,25)),INK)
  h.txt(pos+Vector2(10,18),name,15,h.PALE,h.bold)

func draw_choices(h,chart,t):
 chart.card(h,box)
 var at=box.position
 var num=choices.size()
 h.label(at.x+12,at.y+24,"%d MARKERS"%num)
 if num>ROWS: h.label(at.x+176,at.y+24,"%d–%d / %d"%[top+1,top+ROWS,num],h.DIM)
 var hot=row_at(chart.cursor)
 for i in mini(ROWS,num):
  var it=choices[i+top]
  var p=at+Vector2(8,36+ROW*i)
  h.draw_rect(Rect2(p,Vector2(284,30)),Color("284857" if is_same(hot,it) else "122c3e"))
  icon(h,chart,t,p+Vector2(16,15),it)
  h.txt(p+Vector2(34,20),it.title,15,h.PALE,h.regular,HORIZONTAL_ALIGNMENT_LEFT,178)
  h.txt(p+Vector2(212,20),t.distance_text(t.here().distance_to(it.loc)),13,h.DIM,h.mono,HORIZONTAL_ALIGNMENT_RIGHT,66)
 if num>ROWS: h.rect(at.x+295,at.y+36+ROW*ROWS*float(top)/num,3,ROW*ROWS*float(ROWS)/num,h.ICE)
