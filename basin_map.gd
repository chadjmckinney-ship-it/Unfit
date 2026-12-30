extends RefCounted

# One screen pixel per metre at the HUD's reference resolution.
const ORIGIN=Vector2(449,360)
const GOLD=Color("ffbc74")
const INK=Color("081829")
var terrain
var rim=PackedVector2Array()

func survey(w):
 var img=Image.create(400,300,false,Image.FORMAT_RGB8)
 img.fill(Color("0b1d2d"))
 for j in 300:
  for i in 400:
   var p=Vector2(2*i-399,2*j-299)
   if w.Landscape.distance_left(p)<0: continue
   var altitude=w.height(p.x,p.y)
   var gradient=w.height(p.x-2.,p.y-2.)-altitude
   var c=Color("194451").lerp(Color("458681"),smoothstep(-5.,8.,altitude))
   c=c.lerp(Color("b4b288"),smoothstep(8.,23.,altitude))
   c=c.lerp(Color("e4e2ce"),smoothstep(23.,36.,altitude))
   c=w.land.chart(p,c)
   c*=clampf(.91+.24*gradient,.56,1.23)
   if fposmod(altitude,3.)<.28: c*=.8
   img.set_pixel(i,j,c)
 terrain=ImageTexture.create_from_image(img)
 for i in 721:
  var a=TAU*i/720.
  rim.append(ORIGIN+Vector2.from_angle(a)*w.Landscape.edge_radius(a))

func pin(h,p,col):
 h.draw_circle(p,8.,INK)
 h.draw_circle(p,5.,col)

func draw_transit_pads(h,g):
 var t=g.trip
 var sel_key=list.key()
 for i in g.builder.transit_pads.size():
  var rec=g.builder.transit_pads[i]
  var loc=Vector2(rec.pos.x,rec.pos.z)
  var p=ORIGIN+loc
  var key="pad:%d"%i
  var chosen=t.can_jump() and sel_key==key
  var col=Color("5ef7ec")
  var d=PackedVector2Array([p+Vector2(0,-9),p+Vector2(9,0),p+Vector2(0,9),p+Vector2(-9,0)])
  h.draw_colored_polygon(d,INK)
  var inner=PackedVector2Array([p+Vector2(0,-6),p+Vector2(6,0),p+Vector2(0,6),p+Vector2(-6,0)])
  h.draw_colored_polygon(inner,GOLD if chosen else col)
  h.draw_arc(p,12. if chosen else 9.5,0.,TAU,24,GOLD if chosen else col,2. if chosen else 1.2,true)
  # Three crystals mark a base portal
  if t.is_base(rec):
   for a in 3:
    h.draw_circle(p+Vector2.from_angle(TAU*a/3.-PI/2.)*15.,5.,INK)
    h.draw_circle(p+Vector2.from_angle(TAU*a/3.-PI/2.)*15.,3.2,GOLD if chosen else col)
  var title=rec.title.to_upper()
  var wide=h.mono.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+14.
  var label_at=p-Vector2(wide*.5,37 if t.is_base(rec) else 29)
  h.rect(label_at.x,label_at.y-14,wide,20,INK)
  h.txt(label_at,title,13,GOLD if chosen else col,h.mono,HORIZONTAL_ALIGNMENT_CENTER,wide)

func draw_map(h,r):
 if r.w.rescued:
  atlas_map(h,r)
  return
 var w=r.w
 if not terrain: survey(w)
 var wreck=ORIGIN+w.WRECK
 var here=ORIGIN+r.here()
 h.rect(-2048,-2048,5376,4816,Color("061320"))
 h.rect(29,40,840,640,Color("0b1d2d"))
 h.draw_texture_rect(terrain,Rect2(ORIGIN-w.Landscape.HALF,w.VALLEY_SIZE),false)
 for i in range(-4,5): h.rect(449+i*100,40,1,640,Color("dcffff19"))
 for i in range(-3,4): h.rect(29,360+i*100,840,1,Color("dcffff19"))
 h.draw_polyline(rim,Color("93c4bc"),1.7,true)
 for place in w.land.places:
  if not r.game.trip.local_names.has(place): continue
  var p=ORIGIN+w.land.places[place]
  var text=place.to_upper()
  var width=h.mono.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
  h.rect(p.x-width*.5-8,p.y-16,width+16,23,Color("061628b6"))
  h.label(p.x-width*.5,p.y+1,text,h.PALE)
 h.label(61,77,"N")
 h.draw_colored_polygon(PackedVector2Array([Vector2(65,86),Vector2(57,109),Vector2(65,104),Vector2(73,109)]),h.PALE)
 h.rect(59,644,100,2,h.PALE)
 for i in 3: h.rect(59+50*i,639,2,7,h.PALE)
 h.label(59,632,"100 m",h.PALE)
 if not w.rescued:
  for i in 90:
   h.draw_arc(wreck,w.TETHER,i*TAU/90.,(i+.64)*TAU/90.,4,GOLD,2.,true)
 h.draw_line(wreck,wreck+Vector2(-32,29),h.PALE,1.6,true)
 h.rect(wreck.x-98,wreck.y+24,68,23,INK)
 h.label(wreck.x-86,wreck.y+40,"WRECK",h.PALE)
 pin(h,wreck,h.PALE)
 var heater=r.game.builder.nearest_heat(r.game.pos)
 if heater:
  var heat=ORIGIN+Vector2(heater.pos.x,heater.pos.z)
  h.draw_rect(Rect2(heat-Vector2(6,6),Vector2(12,12)),INK)
  h.draw_rect(Rect2(heat-Vector2(4,4),Vector2(8,8)),Color("ff835c"))
 draw_transit_pads(h,r.game)
 if r.stage==r.STRANDED:
  var pod=ORIGIN+w.ISSA_SITE
  var label_x=pod.x+21
  var label_y=pod.y+19 if w.ISSA_SITE.y>0. else pod.y-48
  h.draw_line(pod,Vector2(label_x+7,label_y+12),GOLD,1.6,true)
  h.rect(label_x,label_y,126,24,INK)
  h.label(label_x+12,label_y+17,"ISSA  /  POD" if r.known() else "SOS SIGNAL",GOLD)
  pin(h,pod,GOLD)
  h.draw_arc(pod,13.,0.,TAU,32,GOLD,1.4,true)
 var front=Vector2(r.game.aim.x,r.game.aim.z)
 var side=front.orthogonal()
 h.draw_circle(here,12.,INK)
 h.draw_colored_polygon(PackedVector2Array([here+front*13.,here-front*7.+side*7.,here-front*4.,here-front*7.-side*7.]),h.ICE)
 h.label(909,76,"KHEPRI IX    /    SURFACE SURVEY")
 h.txt(Vector2(907,122),"Crash Valley",37,h.PALE,h.bold)
 h.label(909,155,"LANDFALL   /   800 × 600 m",h.DIM)
 var col=GOLD
 h.panel(909,191,326,77,col)
 h.label(926,220,"CRASH TETHER   /   %d m"%w.TETHER,col)
 h.txt(Vector2(926,248),"%d m to range limit"%maxi(0,roundi(r.remaining())),18,h.PALE,h.bold)
 var title="Distress signal"
 var lines=["Follow the signal "+w.layout.bearing(),"of the wreck. Press %s near the"%h.game.bindings.label("use"),"survivor to carry her to safety."]
 if r.known(): title="Rescue Issa"
 if r.stage==r.CARRYING:
  title="Get Issa warm"
  lines=["Take her to a heater or the","warm hull of your wreck.","Press %s to set her down."%h.game.bindings.label("use")]
 h.txt(Vector2(909,322),title,24,h.PALE,h.bold)
 for i in lines.size(): h.txt(Vector2(909,356+i*26),lines[i],19,h.PALE)
 h.rect(909,450,320,1,Color("254053"))
 var x=roundi(r.here().x)
 var z=roundi(r.here().y)
 var t=r.game.trip
 if t.can_jump():
  list.draw(h,t,cursor)
 else:
  h.label(909,492,"POSITION   /   %d %s   %d %s"%[absi(x),"E" if x>=0 else "W",absi(z),"N" if z<=0 else "S"],h.DIM)
  pin(h,Vector2(917,527),h.ICE)
  h.txt(Vector2(938,533),"You",17,h.PALE)
  h.rect(1038,523,9,9,Color("ff835c"))
  h.txt(Vector2(1058,533),"Nearest heater",17,h.PALE)
  h.rect(909,565,7,2,GOLD)
  h.rect(921,565,7,2,GOLD)
  h.txt(Vector2(938,572),"Crash tether",17,h.PALE)
 h.label(909,648,h.game.bindings.label("map")+"  /  ESC     CLOSE MAP",h.ICE)

const Wilds=preload("res://wilds.gd")
# The survey mask is per save. A pin or radio bearing is never a survey.
const FOG=Color("10283a")
const SCALES=[2400.,4800.,9200.,16000.,Wilds.LIMIT*2.]
const GRID=[500,1000,2000,3000,5000]
const BOUNDS=Rect2(320,40,640,640)
const PIVOT=Vector2(640,360)
const MARKERS=[Color("76ffe3"),Color("ffb666"),Color("ceafff"),Color("ffdf7b"),Color("71bcff")]
var zoom=0:
 set(value):
  zoom=clampi(value,0,SCALES.size()-1)
  view=clamped_center(view)
var view=Vector2.ZERO:
 set(value):
  view=clamped_center(value)
var atlas
var preview=null
const Settlement=preload("res://settlement.gd")
var labels={}
var list=preload("res://pad_list.gd").new()
var marks=preload("res://map_pins.gd").new()
var drag=false
var anchor=Vector2.ZERO
var start=Vector2.ZERO
var cursor=Vector2.ZERO
var moved=false

const BUTTONS=[Rect2(673,632,39,34),Rect2(712,632,77,34),Rect2(789,632,39,34),Rect2(828,632,118,34),Rect2(853,54,93,32)]
var legend=preload("res://map_legend.gd").new()
const TRAVEL=Rect2(478,513,324,106)
const PREV=Rect2(487,523,32,31)
const NEXT=Rect2(761,523,32,31)
const RENAME=Rect2(487,567,92,40)
const GO=Rect2(585,567,208,40)
var panel=""
var markers=preload("res://map_markers.gd").new()

func open(g,links):
 var t=g.trip
 t.discover(t.here())
 marks.reset()
 marks.top=0
 legend.top=0
 if g.menu: legend.read(g.menu.prefs)
 zoom=0
 view=t.here()
 drag=false
 atlas=null
 panel="travel" if links and g.world.rescued and t.can_jump() else ""
 list.open(t)
 if panel=="travel": focus_stop(t)

func focus_stop(t):
 var p=t.pad(list.key())
 if not BOUNDS.grow(-24).has_point(screen(p)) or TRAVEL.has_point(screen(p)): view=p

func clamped_center(point):
 var edge=Wilds.LIMIT-SCALES[zoom]*.5
 return point.clampf(-edge,edge)

func scale_factor():
 return BOUNDS.size.x/SCALES[zoom]

func screen(p):
 return PIVOT+(p-view)*scale_factor()

func ground_at(pt):
 return view+(pt-PIVOT)/scale_factor()

func change_zoom(step,at=PIVOT):
 var target=ground_at(at)
 zoom=clampi(zoom+step,0,SCALES.size()-1)
 view=target-(at-PIVOT)/scale_factor()

func button_rect(i): return BUTTONS[i]

func editor_offset():
 return Vector2(321 if screen(marks.draft.p).x>PIVOT.x else 613,194)

func pin_box(t):
 var height=47+marks.ROW*clampi(t.pins.size(),1,marks.ROWS)
 return Rect2(600,624-height,346,height)

func key_input(g,e):
 var t=g.trip
 if marks.key(t,e): return
 if panel=="cluster" and e.pressed and e.keycode in [KEY_UP,KEY_DOWN]:
  markers.scroll(1 if e.keycode==KEY_DOWN else -1)
  return
 if (not g.world.rescued or panel=="travel") and t.can_jump():
  var was=list.key()
  if list.press(t,e):
   if g.world.rescued and was!=list.key(): focus_stop(t)
   return
 if not e.pressed or e.echo: return
 if e.keycode==KEY_ESCAPE and panel!="":
  panel=""
  return
 if e.keycode==KEY_ESCAPE or g.bindings.action(e) in ["map","pack"]:
  g.resume_play()
  return
 if not g.world.rescued: return
 match e.keycode:
  KEY_MINUS,KEY_KP_SUBTRACT: change_zoom(1)
  KEY_EQUAL,KEY_KP_ADD: change_zoom(-1)
  KEY_HOME,KEY_C: view=t.here()
  _: return
 if panel=="cluster": panel=""

func valley_click(g,event):
 var t=g.trip
 if t.can_jump() and list.click(t,event,cursor): return
 if event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  if t.can_jump():
   for i in g.builder.transit_pads.size():
    var rec=g.builder.transit_pads[i]
    if (ORIGIN+Vector2(rec.pos.x,rec.pos.z)).distance_to(cursor)<18. and list.pick("pad:%d"%i): return
  g.resume_play()

func choose(t,item):
 panel=""
 match item.kind:
  "pin": marks.edit(t,item.loc,item.id)
  "pad":
   if t.can_jump() and list.pick(item.id):
    panel="travel"
    focus_stop(t)
   else:
    zoom=0
    view=item.loc
  _: marks.edit(t,item.loc)

func select_at(g,at):
 var t=g.trip
 markers.collect(self,g)
 var group=markers.hit(at)
 if group==null:
  marks.edit(t,g.world.confine(ground_at(at)))
 elif group.items.size()==1:
  choose(t,group.items[0])
 else:
  markers.expand(group)
  panel="cluster"

func travel_click(t):
 if list.typing!=null:
  if RENAME.has_point(cursor): list.finish(t)
 elif PREV.has_point(cursor) or NEXT.has_point(cursor):
  list.step(1 if NEXT.has_point(cursor) else -1)
  focus_stop(t)
 elif RENAME.has_point(cursor): list.start(t)
 elif GO.has_point(cursor): t.travel(list.key())

func handle(g,event):
 if event is InputEventKey:
  key_input(g,event)
  return
 if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
 g.hud.map_layout()
 cursor=(event.position-g.hud.offset_hud)/g.hud.factor
 if event is InputEventMouseMotion:
  if drag:
   moved=moved or cursor.distance_to(anchor)>5.
   if moved: view=start-(cursor-anchor)/scale_factor()
  return
 if not g.world.rescued:
  valley_click(g,event)
  return
 var t=g.trip
 var left=event.button_index==MOUSE_BUTTON_LEFT
 if drag:
  if left and not event.pressed:
   drag=false
   if moved or cursor.distance_to(anchor)>5.: view=start-(cursor-anchor)/scale_factor()
   else: select_at(g,anchor)
  return
 if not event.pressed: return
 if marks.draft:
  marks.handle(self,t,event,cursor-editor_offset())
  return
 if list.typing!=null:
  if left: travel_click(t)
  return
 var wheel=event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]
 var step=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
 if left:
  for i in BUTTONS.size():
   if not BUTTONS[i].has_point(cursor): continue
   var old=panel
   panel=""
   match i:
    0: change_zoom(1)
    1: view=t.here()
    2: change_zoom(-1)
    3: if old!="pins": panel="pins"
    4: if old!="legend": panel="legend"
   return
 if panel=="pins" and pin_box(t).has_point(cursor):
  marks.handle(self,t,event,cursor-pin_box(t).position)
  if marks.draft: panel=""
  return
 if panel=="legend" and legend.handle(g.menu,event,cursor): return
 if panel=="travel" and TRAVEL.has_point(cursor):
  if left: travel_click(t)
  return
 if panel=="cluster" and markers.box.has_point(cursor):
  if wheel: markers.scroll(step)
  elif left:
   var item=markers.row_at(cursor)
   if item!=null: choose(t,item)
  return
 if wheel and BOUNDS.has_point(cursor):
  if panel=="cluster": panel=""
  change_zoom(step,cursor)
 elif left:
  if panel!="":
   var was_travel=panel=="travel"
   panel=""
   if not was_travel or markers.hit(cursor)==null: return
  if BOUNDS.has_point(cursor) and not scale_box().has_point(cursor) and not region_box().has_point(cursor):
   anchor=cursor
   start=view
   drag=true
   moved=false

func place_labels(t):
 labels.clear()
 if zoom>=2:
  # Label only visited ground. A nearby radio signal cannot name a whole biome.
  var placed=[]
  for region in t.discoveries:
   var best=INF
   for point in t.discoveries[region]:
    var pos=screen(point)-Vector2(0,35)
    if not BOUNDS.grow(-65).has_point(pos): continue
    if placed.any(func(at):return absf(at.x-pos.x)<144. and absf(at.y-pos.y)<29.): continue
    var d=point.distance_squared_to(view)
    if d<best:
     best=d
     labels[region]=point
   if labels.has(region): placed.append(screen(labels[region])-Vector2(0,35))

# One north-up image per loaded world. A survey cell always occupies the
# same pixels. Only newly mapped cells and graded ground need repainting.
const DOTS=8
const FOG_EDGE=.65
var surface:Image
var texture:ImageTexture
var backlog={}
var coarse=[]
var detail=[]
var last_upload=-1000
var dirty=false

func reset_survey():
 surface=null
 texture=null
 backlog.clear()
 coarse.clear()
 detail.clear()
 dirty=false
 last_upload=-1000
 atlas=null

func in_world(t,id):
 var half=roundi(Wilds.LIMIT/t.ATLAS_CELL)
 return id.x>=-half and id.y>=-half and id.x<half and id.y<half

func schedule(id):
 if not backlog.has(id):
  backlog[id]=true
  detail.append(id)

func queue_cell(t,id):
 if not in_world(t,id): return
 coarse.append(id)
 schedule(id)
 # Soften only the surveyed side. Remove the old fade wherever the survey grows.
 for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
  if in_world(t,id+step) and t.scanned.has(id+step): schedule(id+step)

func graded(area,t):
 if not surface: return
 var lo=Vector2i((area.position/t.ATLAS_CELL).floor())
 var hi=Vector2i((area.end/t.ATLAS_CELL).floor())
 for y in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   var id=Vector2i(x,y)
   if in_world(t,id) and t.scanned.has(id): schedule(id)

func pixel_origin(t,id):
 var half=roundi(Wilds.LIMIT/t.ATLAS_CELL)
 return (id+Vector2i.ONE*half)*DOTS

func paint_cell(t,id,quick):
 var world=t.g.world
 var origin=pixel_origin(t,id)
 var n=1 if quick else DOTS
 var density=t.ATLAS_CELL/n
 var left=t.scanned.has(id+Vector2i.LEFT)
 var right=t.scanned.has(id+Vector2i.RIGHT)
 var top=t.scanned.has(id+Vector2i.UP)
 var bottom=t.scanned.has(id+Vector2i.DOWN)
 for y in n:
  for x in n:
   var uv=(Vector2(x,y)+Vector2.ONE*.5)/n
   var p=(Vector2(id)+uv)*t.ATLAS_CELL
   var tint
   if world.layout.terrain and (p.length()>410. or world.Landscape.distance_left(p)<0.):
    var geo=world.layout.terrain.sample(p,density)
    tint=world.layout.terrain.chart_color(p,geo,0.,true)
    var mix=world.layout.terrain.blend(p,geo)
    if geo.z<.5 and mix.max_axis_index()==0:
     var garden=world.wilds.cap.habitat.garden(p,geo)
     tint=tint.lerp(Color("56afab")*.95,garden*.89)
     var pool=world.wilds.pool_at(p,mix.x,garden)
     if pool>.0: tint=tint.lerp(Color("4589c5"),world.wilds.wetness(p,pool))
   else:
    var region=world.wilds.index_at(p)
    var altitude=world.height(p.x,p.y)
    tint=Color(Wilds.COLORS[region][0]).lerp(Color(["48907b","aa5879","f8ac55","328aba","b8aed9"][region]),clampf(.45+altitude*.015,.07,.94))
    if region==0: tint=world.land.chart(p,tint)
    if region==1: tint=tint.lerp(Color("56afab"),world.wilds.cap.field(world.wilds,p).y)
    if fposmod(altitude,6.)<.85: tint*=.82
    if world.wilds.water_at(p)>.5: tint=Color("40cbe1")
   var edge=minf(minf(1. if left else uv.x,1. if right else 1.-uv.x),minf(1. if top else uv.y,1. if bottom else 1.-uv.y))
   tint=FOG.lerp(tint,smoothstep(0.,FOG_EDGE,edge))
   if quick: surface.fill_rect(Rect2i(origin,Vector2i.ONE*DOTS),tint)
   else: surface.set_pixelv(origin+Vector2i(x,y),tint)

# Budget terrain work separately from map input. No world queries on zoom.
func advance(t,budget):
 if not surface:
  var side=roundi(Wilds.LIMIT*2./t.ATLAS_CELL)*DOTS
  surface=Image.create(side,side,false,Image.FORMAT_RGBA8)
  surface.fill(FOG)
  for id in t.scanned:
   if in_world(t,id):
    coarse.append(id)
    schedule(id)
  dirty=true
 if backlog.is_empty(): return
 var stop=Time.get_ticks_usec()+budget
 while not backlog.is_empty() and Time.get_ticks_usec()<stop:
  if not coarse.is_empty():
   paint_cell(t,coarse.pop_back(),true)
  else:
   var id=detail.pop_back()
   backlog.erase(id)
   paint_cell(t,id,false)
  dirty=true

func draw_ground(h,t):
 if atlas==null or atlas!=Vector3(view.x,view.y,zoom):
  place_labels(t)
  atlas=Vector3(view.x,view.y,zoom)
 advance(t,2400)
 var now=Time.get_ticks_msec()
 if dirty and (not texture or backlog.is_empty() or now-last_upload>=180):
  if texture: texture.update(surface)
  else: texture=ImageTexture.create_from_image(surface)
  dirty=false
  last_upload=now
 var size=Vector2.ONE*2.*Wilds.LIMIT*scale_factor()
 var frame=Rect2(screen(-Vector2.ONE*Wilds.LIMIT),size)
 var visible=frame.intersection(BOUNDS)
 if visible.has_area():
  var source=Rect2((visible.position-frame.position)/size*Vector2(surface.get_size()),visible.size/size*Vector2(surface.get_size()))
  h.draw_texture_rect_region(texture,visible,source)

# Use only the compass reading returned by the radio. The fixed length is
# independent of zoom and target range, so the arrow cannot pinpoint a pod.
func sos_direction(t):
 var radio=t.radio
 if radio.listening<=t.g.elapsed or radio.bearing=="" or radio.contacted.has(radio.received): return Vector2.ZERO
 var i=radio.layout().BEARINGS.find(radio.bearing.to_lower())
 return Vector2.from_angle(i*PI*.25) if i>=0 else Vector2.ZERO

func draw_bearing(h,t,dir):
 var from=markers.player
 if BOUNDS.has_point(from):
  var length=116.
  while length>36. and not BOUNDS.grow(-10).has_point(from+dir*length): length-=4.
  if length<=36.: return
  var tip=from+dir*length
  var side=dir.orthogonal()*8.
  var tail=tip-dir*16.
  h.draw_dashed_line(from+dir*19.,tail,INK,5.,8.)
  h.draw_dashed_line(from+dir*19.,tail,GOLD,2.5,8.)
  h.draw_colored_polygon(PackedVector2Array([tip,tail+side,tail-side]),GOLD)

func core_color(h,g,c):
 if c.has("preview"): return GOLD
 if not c.active: return h.ORANGE
 return h.ICE if Settlement.eligible(g.difficulty,c.region) else h.PALE

# The square is surrounded by live scenery. Clip overlay geometry at its edges.
func fill_disk(h,p,r,tone):
 if BOUNDS.encloses(Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.)):
  h.draw_circle(p,r,tone)
  return
 var points=PackedVector2Array()
 for i in 72: points.append(p+Vector2.from_angle(TAU*i/72.)*r)
 var a=BOUNDS.position
 var b=BOUNDS.end
 for part in Geometry2D.intersect_polygons(points,PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])):
  if part.size()>=3: h.draw_colored_polygon(part,tone)

func ring(h,p,r,start_angle,end_angle,segments,tone,width):
 if BOUNDS.encloses(Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.)):
  h.draw_arc(p,r,start_angle,end_angle,segments,tone,width,true)
  return
 var last=p+Vector2.from_angle(start_angle)*r
 for i in range(1,segments+1):
  var next=p+Vector2.from_angle(lerpf(start_angle,end_angle,float(i)/segments))*r
  if BOUNDS.has_point(last) and BOUNDS.has_point(next): h.draw_line(last,next,tone,width,true)
  last=next

func draw_cores(h,g):
 var builder=g.builder
 Settlement.refresh(builder)
 if zoom>2 and preview==null: return
 var cores=builder.cores.duplicate() if legend.visible("core") else []
 if preview!=null:
  cores.append({"pos":preview,"tier":0,"active":true,"region":g.world.wilds.index_at(Settlement.flat(preview)),"preview":true})
 for c in cores:
  var loc=Settlement.flat(c.pos)
  var p=screen(loc)
  var radius=Settlement.RADII[c.tier]
  var extent=radius*scale_factor()
  if not BOUNDS.grow(extent+45.).has_point(p): continue
  var color=core_color(h,g,c)
  if zoom<=2:
   fill_disk(h,p,extent,Color(color,.12))
   ring(h,p,extent,0.,TAU,72,color,2.)
   if c.active and Settlement.eligible(g.difficulty,c.region):
    for buffer in Settlement.BUFFER.values():
     var edge=extent+buffer*scale_factor()
     for i in 48:
      var a=TAU*i/48.
      if g.difficulty=="Normal" and g.world.Landscape.distance_left(loc+Vector2.from_angle(a)*(radius+buffer))<0.: continue
      ring(h,p,edge,a,a+.069,3,Color(color,.68),1.)
  if c.has("preview") and BOUNDS.grow(-6).has_point(p): h.draw_rect(Rect2(p-Vector2.ONE*5,Vector2.ONE*10),GOLD)

func card(h,rect):
 h.draw_rect(rect,Color("071a28fa"))
 h.draw_rect(rect,Color("386076"),false,1.)

func scale_box(): return Rect2(334,54,GRID[zoom]*scale_factor()+24,40)
func region_box(): return Rect2(334,632,173,34)

func draw_travel(h,t):
 card(h,TRAVEL)
 var editing=list.typing!=null
 var text=list.typing+"|" if editing else t.station_label(list.key())
 if editing: h.draw_rect(Rect2(487,523,306,31),Color("254457"))
 else:
  marks.button(h,PREV,"‹",cursor,h.PALE)
  marks.button(h,NEXT,"›",cursor,h.PALE)
 h.txt(Vector2(487 if editing else 520,544),text,16,h.PALE,h.bold,HORIZONTAL_ALIGNMENT_CENTER,306 if editing else 240)
 marks.button(h,RENAME,"Save" if editing else "Rename",cursor,h.PALE)
 var ready=not list.is_here(t,list.key())
 var dist=t.here().distance_to(t.pad(list.key()))
 var go="Travel   /   "+h.clock(ceili(dist/t.DRIVE_SPEED)) if ready else "You are here"
 if editing: h.txt(Vector2(600,593),"Esc to cancel",15,h.DIM)
 else: marks.button(h,GO,go,cursor,h.ICE if ready else h.DIM,ready)

func draw_controls(h,g,bearing):
 var t=g.trip
 h.draw_rect(BOUNDS,Color("376075"),false,1.)
 h.label(320,30,"KHEPRI IX")
 h.label(421,30,"%d × %d km"%[Wilds.WIDTH_KM,Wilds.WIDTH_KM],h.DIM)
 h.label(932,30,"N ↑",h.PALE)
 if bearing!=Vector2.ZERO:
  h.label(619,30,t.radio.layout().BAND[t.radio.received].to_upper()+" SOS  /  "+t.radio.bearing,GOLD)
 elif preview!=null: h.label(619,30,"CORE PREVIEW   /   100 m",GOLD)
 var scale=scale_box()
 card(h,scale)
 h.label(346,71,t.distance_text(GRID[zoom]).replace(".0 km"," km"),h.PALE)
 h.rect(346,83,scale.size.x-24,1.5,h.PALE)
 for x in [346,scale.end.x-12]: h.rect(x,78,1.5,7,h.PALE)
 var region=Wilds.NAMES[g.world.wilds.index_at(t.here())]
 h.draw_rect(region_box(),Color("071a28e6"))
 h.txt(Vector2(334,654),region.to_upper(),15,h.PALE,h.mono,HORIZONTAL_ALIGNMENT_CENTER,173)
 card(h,Rect2(673,632,273,34))
 card(h,BUTTONS[4])
 for i in BUTTONS.size():
  var b=BUTTONS[i]
  var active=(i==3 and panel=="pins") or (i==4 and panel=="legend")
  if active or b.has_point(cursor): h.draw_rect(b,Color("234457"))
  if i in [1,2,3]: h.rect(b.position.x,639,1,20,Color("376075"))
  var tone=h.ICE if active else h.PALE
  if (i==0 and zoom==4) or (i==2 and zoom==0): tone=Color("668493")
  var label=["−","Center","+","My pins  %d"%t.pins.size(),"Legend"][i]
  if i==4:
   var color=h.ICE if legend.hidden.is_empty() else GOLD
   for n in 3:
    h.rect(862,64+n*5,3,2,color)
    h.rect(867,64+n*5,8,2,color)
   b.position.x+=18
   b.size.x-=18
  h.txt(b.position+Vector2(0,23 if i in [0,2] else 22),label,21 if i in [0,2] else 16,tone,h.regular,HORIZONTAL_ALIGNMENT_CENTER,b.size.x)
 h.label(320,700,"Wheel to zoom    Drag to pan    Click to pin",h.DIM)
 h.txt(Vector2(733,700),h.game.bindings.label("map")+" / Esc   "+("Back to build" if preview!=null else "Close"),15,h.DIM,h.mono,HORIZONTAL_ALIGNMENT_RIGHT,227)
 if marks.draft or panel=="pins":
  var offset=editor_offset() if marks.draft else pin_box(t).position
  var box=Rect2(offset,Vector2(346,335 if marks.index>=0 else 284)) if marks.draft else pin_box(t)
  card(h,box)
  h.draw_set_transform(h.offset_hud+offset*h.factor,0,Vector2.ONE*h.factor)
  if marks.draft: marks.draw_editor(h,t,cursor-offset)
  else: marks.draw_list(h,t,cursor-offset)
  h.draw_set_transform(h.offset_hud,0,Vector2.ONE*h.factor)
 elif panel=="legend": legend.draw(h,self,t)
 elif panel=="travel": draw_travel(h,t)
 elif panel=="cluster": markers.draw_choices(h,self,t)

func atlas_map(h,r):
 var g=r.game
 var t=g.trip
 h.draw_rect(Rect2(-h.offset_hud/h.factor,h.get_viewport_rect().size/h.factor),Color("03101e98"))
 card(h,Rect2(306,8,668,704))
 draw_ground(h,t)
 var interval=GRID[zoom]*scale_factor()
 var center=screen(Vector2.ZERO)-BOUNDS.position
 for i in ceili(BOUNDS.size.x/interval):
  var x=BOUNDS.position.x+fposmod(center.x,interval)+i*interval
  var y=BOUNDS.position.y+fposmod(center.y,interval)+i*interval
  if x<BOUNDS.end.x: h.rect(x,BOUNDS.position.y,1,BOUNDS.size.y,Color("badce71e"))
  if y<BOUNDS.end.y: h.rect(BOUNDS.position.x,y,BOUNDS.size.x,1,Color("badce71e"))
 t.radio.draw_search(self,h)
 draw_cores(h,g)
 markers.collect(self,g)
 for region in labels:
  var p=screen(labels[region])
  var caption=Wilds.NAMES[region].to_upper()
  for dy in [-38,45,-73,80]:
   var label_at=p+Vector2(-80,dy)
   var box=Rect2(label_at-Vector2(0,14),Vector2(160,20))
   if not BOUNDS.encloses(box) or box.grow(15).has_point(markers.player): continue
   if markers.groups.any(func(group):return box.grow(15).has_point(group.at)): continue
   h.txt(label_at+Vector2(1,1),caption,13,INK,h.mono,HORIZONTAL_ALIGNMENT_CENTER,160)
   h.txt(label_at,caption,13,h.PALE,h.mono,HORIZONTAL_ALIGNMENT_CENTER,160)
   break
 var bearing=sos_direction(t)
 if bearing!=Vector2.ZERO: draw_bearing(h,t,bearing)
 markers.draw(h,self,t)
 var pos=markers.player
 if BOUNDS.has_point(pos):
  var aim=Vector2(g.aim.x,g.aim.z).normalized()
  var side=aim.orthogonal()
  h.draw_circle(pos,12.,INK)
  h.draw_colored_polygon(PackedVector2Array([pos+aim*14.,pos-aim*8.+side*7.,pos-aim*4.,pos-aim*8.-side*7.]),h.ICE)
 if marks.draft:
  var pt=markers.safe_point(screen(marks.draft.p))
  marks.symbol(h,pt,marks.draft.icon,12.)
  h.draw_arc(pt,18.,0.,TAU,36,h.PALE,2.,true)
 draw_controls(h,g,bearing)
