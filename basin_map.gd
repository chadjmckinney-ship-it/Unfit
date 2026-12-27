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

func draw_transit_pads(h,g,is_atlas):
 var t=g.trip
 var sel_key=list.key()
 for i in g.builder.transit_pads.size():
  var rec=g.builder.transit_pads[i]
  var loc=Vector2(rec.pos.x,rec.pos.z)
  var p=screen(loc) if is_atlas else ORIGIN+loc
  if is_atlas and not BOUNDS.has_point(p): continue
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
  if not is_atlas or zoom==0:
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
 draw_transit_pads(h,r.game,false)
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
 var lines=["Follow the signal "+w.layout.bearing(),"of the wreck. Press E near the","survivor to carry her to safety."]
 if r.known(): title="Rescue Issa"
 if r.stage==r.CARRYING:
  title="Get Issa warm"
  lines=["Take her to a heater or the","warm hull of your wreck.","Press E to set her down."]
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
 h.label(909,648,"M  /  ESC     CLOSE MAP",h.ICE)

const Wilds=preload("res://wilds.gd")
const SCALES=[2400.,4800.,9200.,16000.,32000.]
const GRID=[500,1000,2000,3000,5000]
const BOUNDS=Rect2(49,60,800,600)
const PIVOT=Vector2(449,360)
const MARKERS=[Color("76ffe3"),Color("ffb666"),Color("ceafff"),Color("ffdf7b"),Color("71bcff")]
var zoom=0
var view=Vector2.ZERO
var atlas
var preview=null
const Settlement=preload("res://settlement.gd")
var labels={}
var list=preload("res://pad_list.gd").new()
var drag=false
var anchor=Vector2.ZERO
var start=Vector2.ZERO
var cursor=Vector2.ZERO
var pan=Vector2.ZERO

func open(g,links):
 zoom=0
 view=g.trip.here()
 drag=false
 pan=Vector2.ZERO
 atlas=null
 list.open(g.trip)

# Move the map to the chosen stop when it is out of view
func follow(t,was):
 if list.key()==was: return
 atlas=null
 var p=t.pad(list.key())
 if not BOUNDS.grow(-24).has_point(screen(p)): view=p

func scale_factor():
 return 600./SCALES[zoom]

func screen(p):
 return PIVOT+(p-view)*scale_factor()+pan

func button_rect(i):
 return Rect2(909+107*i,177,100,40)

func handle(g,event):
 var t=g.trip
 var was=list.key()
 if event is InputEventKey and t.can_jump() and list.press(t,event):
  follow(t,was)
  return
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode in [KEY_M,KEY_ESCAPE,KEY_TAB]:
   g.resume_play()
   return
  if not g.world.rescued: return
  match event.keycode:
   KEY_MINUS,KEY_KP_SUBTRACT: zoom=mini(zoom+1,4)
   KEY_EQUAL,KEY_KP_ADD: zoom=maxi(zoom-1,0)
   KEY_HOME,KEY_C: view=t.here()
   KEY_BACKSPACE: t.has_pin=false
  atlas=null
  return
 if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
 g.hud.map_layout()
 cursor=(event.position-g.hud.offset_hud)/g.hud.factor
 if event is InputEventMouseMotion:
  if drag: pan=cursor-anchor
  return
 if t.can_jump() and not drag and list.click(t,event,cursor):
  follow(t,was)
  return
 if not g.world.rescued:
  if event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
   if t.can_jump():
    for i in g.builder.transit_pads.size():
     var rec=g.builder.transit_pads[i]
     var pt=ORIGIN+Vector2(rec.pos.x,rec.pos.z)
     if pt.distance_to(cursor)<18.:
      if list.pick("pad:%d"%i): return
   g.resume_play()
  return
 if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and drag:
  drag=false
  if pan.length()>5.:
   view=g.world.confine(start-pan/scale_factor())
  else:
   var p=view+(anchor-PIVOT)/scale_factor()
   var closest=14.
   for s in t.known.values():
    var d=screen(s.p).distance_to(anchor)
    if d<closest:
     closest=d
     p=s.p
   for c in g.builder.cores:
    var d=screen(Settlement.flat(c.pos)).distance_to(anchor)
    if d<closest:
     closest=d
     p=Settlement.flat(c.pos)
   var picked_pad=-1
   for i in g.builder.transit_pads.size():
    var loc=Vector2(g.builder.transit_pads[i].pos.x,g.builder.transit_pads[i].pos.z)
    var d=screen(loc).distance_to(anchor)
    if d<closest:
     closest=d
     p=loc
     picked_pad=i
   if picked_pad>=0 and t.can_jump(): list.pick("pad:%d"%picked_pad)
   t.set_pin(p)
  pan=Vector2.ZERO
  atlas=null
  return
 if not event.pressed or drag: return
 if event.button_index==MOUSE_BUTTON_RIGHT:
  t.has_pin=false
 elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  zoom=clampi(zoom+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,4)
 elif event.button_index==MOUSE_BUTTON_LEFT:
  if BOUNDS.has_point(cursor):
   anchor=cursor
   start=view
   drag=true
  elif button_rect(0).has_point(cursor): zoom=maxi(0,zoom-1)
  elif button_rect(1).has_point(cursor): view=t.here()
  elif button_rect(2).has_point(cursor): zoom=mini(4,zoom+1)
  elif Rect2(909,610,322,54).has_point(cursor): g.resume_play()
 atlas=null

func bake(t):
 var image=Image.create(360,270,false,Image.FORMAT_RGB8)
 image.fill(Color("050e19"))
 var density=SCALES[zoom]/270.
 var world=t.g.world
 labels.clear()
 if zoom>=2:
  # Pick label anchors within the actual generated provinces, away from
  # boundaries and other labels, instead of sampling the original map.
  var scores={}
  var candidates={}
  var radius=42./scale_factor()
  for y in range(-9,10):
   for x in range(-9,10):
    var point=Vector2(x,y)*1560.
    var region=world.wilds.index_at(point)
    if world.margin(point)<radius or not BOUNDS.grow(-61).has_point(screen(point)): continue
    var score=0.
    for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
     if world.wilds.index_at(point+axis*radius)==region: score+=1.
    score-=point.distance_to(view)/SCALES[zoom]
    if not candidates.has(region): candidates[region]=[]
    candidates[region].append([score,point])
  var placed=[]
  for id in range(5):
   for option in candidates.get(id,[]):
    var point=option[1]
    var offset=screen(point)-Vector2(0,35 if id==0 else 0)
    if placed.any(func(at):return absf(at.x-offset.x)<128. and absf(at.y-offset.y)<36.): continue
    if option[0]>scores.get(id,-INF):
     scores[id]=option[0]
     labels[id]=point
   if labels.has(id): placed.append(screen(labels[id])-Vector2(0,35 if id==0 else 0))
 var elevation=PackedFloat32Array()
 elevation.resize(360)
 for j in 270:
  var west=0.
  for i in 360:
   var p=view+Vector2(i-179.5,j-134.5)*density
   if world.margin(p)<0.:
    west=0.
    elevation[i]=0.
    continue
   var key=Vector2i((p/t.ATLAS_CELL).floor())
   var explored=t.scanned.has(key)
   if world.layout.terrain and (p.length()>410. or world.Landscape.distance_left(p)<0.):
    var s=world.layout.terrain.sample(p,density)
    var light=clampf((west+elevation[i]-2.*s.x)*1.65/density,-.31,.27)
    if i==0 or j==0 or world.margin(p)<density: light=0.
    elevation[i]=s.x
    west=s.x
    var tint=world.layout.terrain.chart_color(p,s,light,explored)
    if explored and s.z<.5 and world.layout.terrain.blend(p,s).max_axis_index()==0:
     var garden=world.wilds.cap.habitat.garden(p,s)
     tint=tint.lerp(Color("56afab")*(.95+light),garden*.89)
     var pool=world.wilds.pool_at(p,world.layout.terrain.blend(p,s).x,garden)
     if pool>.0: tint=tint.lerp(Color("4589c5"),world.wilds.wetness(p,pool))
    if explored and world.layout.on_pass(p,6.,world.layout.station.length()+4.): tint=GOLD
    image.set_pixel(i,j,tint)
    continue
   var region=world.wilds.index_at(p)
   var c=Color(["48907b","aa5879","f8ac55","328aba","b8aed9"][region])
   if explored:
    var altitude=world.height(p.x,p.y)
    c=Color(Wilds.COLORS[region][0]).lerp(c,clampf(.45+altitude*.015,.07,.94))
    if region==0: c=world.land.chart(p,c)
    if region==1: c=c.lerp(Color("56afab"),world.wilds.cap.field(world.wilds,p).y)
    if fposmod(altitude,6.)<.85: c*=.82
    if world.layout.on_pass(p,6.,world.layout.station.length()+4.): c=GOLD
    if world.wilds.water_at(p)>.5: c=Color("40cbe1")
   else:
    c=Color("07182b").lerp(c,.44 if zoom>=2 else .21)
    if (i+j)%11==0: c*=.86
   image.set_pixel(i,j,c)
 atlas=ImageTexture.create_from_image(image)

func draw_cores(h,g):
 var builder=g.builder
 Settlement.refresh(builder)
 var list=builder.cores.duplicate()
 if preview!=null:
  list.append({"pos":preview,"tier":0,"title":"PROPOSED CORE","active":true,"region":g.world.wilds.index_at(Settlement.flat(preview)),"preview":true})
 for c in list:
  var loc=Settlement.flat(c.pos)
  var p=screen(loc)
  var radius=Settlement.RADII[c.tier]
  var extent=radius*scale_factor()
  if not BOUNDS.grow(extent+45.).has_point(p): continue
  var guarded=c.active and Settlement.eligible(g.difficulty,c.region)
  var color=GOLD if c.has("preview") else (h.ICE if guarded else (h.PALE if c.active else h.ORANGE))
  if zoom<=2:
   h.draw_circle(p,extent,Color(color,.12))
   h.draw_arc(p,extent,0.,TAU,72,color,2.,true)
   if guarded:
    for buffer in Settlement.BUFFER.values():
     var edge=extent+buffer*scale_factor()
     for i in 48:
      var a=TAU*i/48.
      if g.difficulty=="Normal" and g.world.Landscape.distance_left(loc+Vector2.from_angle(a)*(radius+buffer))<0.: continue
      h.draw_arc(p,edge,a,a+.069,3,Color(color,.68),1.,true)
  h.draw_rect(Rect2(p-Vector2.ONE*6.,Vector2.ONE*12.),INK)
  h.draw_rect(Rect2(p-Vector2.ONE*4.,Vector2.ONE*8.),color)
  if zoom==0:
   var label_at=p-Vector2(100,extent+18.)
   h.draw_rect(Rect2(label_at-Vector2(0,15),Vector2(200,21)),INK)
   h.txt(label_at,c.title,14,color,h.bold,HORIZONTAL_ALIGNMENT_CENTER,200)

func atlas_map(h,r):
 var t=r.game.trip
 if not atlas: bake(t)
 h.rect(-2048,-2048,5376,4816,Color("061320"))
 h.draw_texture_rect(atlas,Rect2(BOUNDS.position+pan,BOUNDS.size),false)
 var spacing=GRID[zoom]
 var interval=spacing*scale_factor()
 var center=screen(Vector2.ZERO)
 for i in 10:
  h.rect(49+fposmod(center.x-49,interval)+i*interval,60,1,600,Color("badce71e"))
  h.rect(49,60+fposmod(center.y-60,interval)+i*interval,800,1,Color("badce71e"))
 if zoom>=2:
  for region in labels:
   var p=screen(labels[region])
   if not BOUNDS.grow(-52).has_point(p): continue
   var label_at=p-Vector2(80,30 if region==0 else -4)
   var caption=Wilds.NAMES[region].to_upper()
   h.txt(label_at+Vector2(1,1),caption,13,INK,h.mono,HORIZONTAL_ALIGNMENT_CENTER,160)
   h.txt(label_at,caption,13,h.PALE,h.mono,HORIZONTAL_ALIGNMENT_CENTER,160)
 if t.has_pin:
  var dest=screen(t.direction)
  var origin=screen(t.here())
  if origin.distance_to(dest)<5200.:
   h.draw_dashed_line(origin,dest,GOLD,1.65,6.,true)
  h.draw_arc(dest,12.,0.,TAU,32,GOLD,2.,true)
 draw_cores(h,r.game)
 var walker=r.game.strider
 if walker.alive() and r.w.rescued:
  var at=screen(Vector2(walker.p.x,walker.p.z))
  if zoom==0 and BOUNDS.grow(-14).has_point(at):
   var tone=h.ORANGE if not walker.relay else h.ICE
   h.draw_arc(at,11.,0.,TAU,24,tone,2.,true)
   h.draw_circle(at,5.,tone)
   h.rect(at.x-62,at.y-37,124,21,INK)
   h.txt(at-Vector2(62,22),"YOUR RELAY" if not walker.relay else "STRIDER",14,tone,h.mono,HORIZONTAL_ALIGNMENT_CENTER,124)
 var wreck=screen(r.w.WRECK)
 if BOUNDS.has_point(wreck):
  pin(h,wreck,h.PALE)
  if zoom==0: h.label(wreck.x-44,wreck.y+30,"WRECK",h.PALE)
 for key in t.known:
  var s=t.known[key]
  var p=screen(s.p)
  if not BOUNDS.has_point(p): continue
  pin(h,p,MARKERS[s.kind])
  if t.visited.has(key): h.draw_arc(p,10.,0.,TAU,24,h.ICE,1.,true)
  if zoom==0 and p.distance_to(screen(t.here()))>20.:
   h.rect(p.x-58,p.y-36,116,21,INK)
   h.txt(p-Vector2(58,21),Wilds.SITES[s.kind].to_upper(),14,MARKERS[s.kind],h.mono,HORIZONTAL_ALIGNMENT_CENTER,116)
 draw_transit_pads(h,r.game,true)
 var pos=screen(t.here())
 var aim=Vector2(r.game.aim.x,r.game.aim.z)
 var side=aim.orthogonal()
 h.draw_circle(pos,12.,INK)
 h.draw_colored_polygon(PackedVector2Array([pos+aim*14.,pos-aim*8.+side*7.,pos-aim*4.,pos-aim*8.-side*7.]),h.ICE)
 for a in [Rect2(-3000,-3000,3049,6000),Rect2(849,-3000,3000,6000),Rect2(0,-3000,849,3060),Rect2(0,660,849,3000)]:
  h.draw_rect(a,Color("061320"))
 h.draw_rect(BOUNDS,Color("376075"),false,1.)
 h.label(50,42,"KHEPRI IX    /    %d × %d km    /    N ↑"%[Wilds.WIDTH_KM,Wilds.WIDTH_KM],h.ICE)
 if r.w.layout.key!="": h.label(606,42,"V%d   /   "%r.w.layout.generator+r.w.layout.key,h.DIM)
 h.label(50,691,"Drag to pan    /    Click to pin    /    Right-click to clear    /    Wheel to zoom",h.DIM)
 h.rect(65,606,interval+27,40,INK)
 h.rect(75,636,interval,2,h.PALE)
 h.label(75,629,t.distance_text(spacing),h.PALE)
 h.label(909,77,"PLANETARY SURVEY   /   %02d"%int(zoom+1),h.ICE)
 h.txt(Vector2(907,120),Wilds.NAMES[r.w.wilds.index_at(t.here())],32,h.PALE,h.bold)
 var location=t.here()
 h.label(909,150,"%d %s   %d %s   /   %d %s"%[roundi(absf(location.x)),"W" if location.x<0 else "E",roundi(absf(location.y)),"S" if location.y>0 else "N",t.visited.size(),"site" if t.visited.size()==1 else "sites"],h.DIM)
 for i in 3:
  var b=button_rect(i)
  h.draw_rect(b,Color("284857") if b.has_point(cursor) else Color("153041"))
  h.txt(b.position+Vector2(0,26),["Zoom +","Center","Zoom −"][i],16,h.PALE,h.bold,HORIZONTAL_ALIGNMENT_CENTER,100)
 if t.can_jump(): list.draw(h,t,cursor)
 else:
  if r.w.wilds.index_at(location)==1:
   h.label(909,240,"ROSE   Cinder     TEAL   Gardens",h.ICE)
  else: h.label(909,240,"SURVEYED GROUND IN COLOR",h.ICE)
  for i in 5:
   pin(h,Vector2(918,260+i*23),MARKERS[i])
   h.txt(Vector2(938,265+i*23),["Waystation    /    Rest and travel","Survey wreck    /    Supplies","Array ruins    /    Reveal terrain","Settlement    /    Depot and travel","Cave    /    Flux crystals"][i],16,h.PALE)
  h.label(909,390,"PIN    /    "+t.distance_text(t.here().distance_to(t.direction)) if t.has_pin else "NO WAYPOINT SET",GOLD)
  h.rect(909,404,314,1,Color("274657"))
  h.label(909,430,"WAYSTATION NETWORK",h.ICE)
  h.txt(Vector2(909,465),"Step on a base portal to travel.",17,h.PALE)
  h.txt(Vector2(909,493),"You can also travel from linked",17,h.DIM)
  h.txt(Vector2(909,518),"waystations, or the wreck on M.",17,h.DIM)
 if preview!=null or not r.game.builder.cores.is_empty():
  var note="CORE PREVIEW   /   100 m" if preview!=null else "SETTLEMENT CORES   /   "+str(r.game.builder.cores.size())
  h.label(909,593,note,GOLD if preview!=null else h.ICE)
  var detail={"Easy":"Dashed rings show planned buffers.","Normal":"Planned buffers stop at the Basin rim.","Hard":"No wildlife protection on Hard.","Hardcore":"No wildlife protection on Hardcore."}
  h.txt(Vector2(909,618),detail[r.game.difficulty],16,h.DIM)
 h.label(909,645,"M  /  ESC     "+("BACK TO PLACEMENT" if preview!=null else "CLOSE MAP"),h.ICE)
