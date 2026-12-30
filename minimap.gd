extends RefCounted
# A round map of the ground about you. It turns with you, so the top of it is always the way you face and N
# shows where north has gone. What you marked sits on the map when it is close and on the rim when it isn't.
# Scanning sweeps it for life. Each wild animal lights up as the sweep goes over it and fades again, with no sound and
# no warning: watch it and you know which side they are on. What hides stays hidden, and it never shows a survivor
# or a Keeper you have not found.
# One unit is a pixel on a 1080 line screen at the smallest interface size.

const Wilds=preload("res://wilds.gd")
const R=104.
const RIM=11.
# From the middle to the edge, in metres
const REACH=170.
# The painted ground is wider than the map, so you can walk a while before it needs painting again
const SIDE=132
const SPAN=500.
const STALE=65.
# How long a frame may spend painting, in microseconds
const PATIENCE=1200
const FACES=72
const INK=Color("07151f")
const GOLD=Color("ffbc74")
const ISSA=Color("ffbb77")

var g
var shown=true
var ground
var centre=Vector2.INF
var place
var image
var row=0
var above=PackedFloat32Array()
var target=Vector2.INF
var goal=""
var goal_since=0.
var fighting=0.
# How much further the scanner feels a life than it reads a rock
const LIFE=3.
const TURN=1.8
const FADES=2.6
# Alive, and doing its best to look like a stump, a rock or a strand
const HIDES=["stump","sink","hang","rustle","sleep","lurk"]
const PULSE=Color("fff7a8")
const BULK={"cinderling":4.2,"fleetling":4.6,"shardback":4.6,"drape":4.6,"grimmaw":5.8,"lanternback":7.,"ambermaw":7.5,"hushcap":7.5,"sicklefin":7.5,"weatherjack":4.,"saltbill":6.4,"glarewing":6.8}
const ATTACKS=["crouch","lunge","flare","leap","curl","roll","scrape","charge","swipe","draw","sweep","lift","shiver","bite","poise","stoop"]
# It draws in while you scan, so what is close is not all in a heap under your feet
var reach=REACH
var signs={}
var sweep=0.
var swept=0
# The longest one frame spent painting, in milliseconds
var slowest=0.

func setup(game): g=game

# ---- the ground ----

func fresh():
 ground=null
 image=null
 centre=Vector2.INF
 target=Vector2.INF

func paint():
 var here=g.trip.here()
 # Another world altogether
 if place!=g.world.layout:
  place=g.world.layout
  fresh()
 if image==null:
  if centre.distance_to(here)<STALE and ground!=null: return
  image=Image.create(SIDE,SIDE,false,Image.FORMAT_RGB8)
  target=here
  row=0
  above.resize(SIDE)
 elif target.distance_to(here)>SPAN*.5-REACH:
  # You left before it was done, by a pad perhaps
  image=null
  return
 var start=Time.get_ticks_usec()
 while row<SIDE:
  line(row)
  row+=1
  if Time.get_ticks_usec()-start>PATIENCE: break
 slowest=maxf(slowest,(Time.get_ticks_usec()-start)/1000.)
 if row<SIDE: return
 ground=ImageTexture.create_from_image(image)
 centre=target
 image=null

func line(j):
 var w=g.world
 var grain=SPAN/SIDE
 var west=0.
 for i in SIDE:
  var p=target+(Vector2(i,j)+Vector2.ONE*.5)*grain-Vector2.ONE*SPAN*.5
  if w.margin(p)<0. or (not w.rescued and w.Landscape.distance_left(p)<0.):
   image.set_pixel(i,j,Color("0b1d2d"))
   above[i]=0.
   west=0.
   continue
  var c
  var high
  var s=w.layout.terrain.sample(p,grain) if w.layout.terrain else Vector4.ZERO
  if w.layout.terrain and (p.length()>410. or w.Landscape.distance_left(p)<0.):
   high=s.x
   var light=clampf((west+above[i]-2.*high)*1.65/grain,-.31,.27) if i>0 and j>0 else 0.
   c=w.layout.terrain.chart_color(p,s,light,true)
   var mix=w.layout.terrain.blend(p,s)
   if s.z<.5 and mix.max_axis_index()==0:
    var garden=w.wilds.cap.habitat.garden(p,s)
    c=c.lerp(Color("56afab")*(.95+light),garden*.89)
    var pool=w.wilds.pool_at(p,mix.x,garden)
    if pool>0.: c=c.lerp(Color("4589c5"),w.wilds.wetness(p,pool))
  else:
   high=w.height(p.x,p.y)
   var id=w.wilds.index_at(p)
   var light=clampf((west+above[i]-2.*high)*.07,-.26,.24) if i>0 and j>0 else 0.
   c=Color(Wilds.COLORS[id][0]).lerp(Color(["48907b","aa5879","f8ac55","328aba","b8aed9"][id]),clampf(.45+high*.015,.07,.94))
   if id==0: c=w.land.chart(p,c)
   if w.wilds.water_at(p)>.5: c=Color("40cbe1")
   c*=1.+light
  west=high
  above[i]=high
  c.a=1.
  image.set_pixel(i,j,c)

# ---- what is on it ----

func turn(d):
 var f=Vector2(g.aim.x,g.aim.z)
 return Vector2(d.dot(Vector2(-f.y,f.x)),-d.dot(f))

func flat(p): return Vector2(p.x,p.z)

# Everything with a direction worth knowing. A story mark always has its name under the map.
func marks():
 var out=[]
 var r=g.rescue
 var t=g.trip
 var here=t.here()
 if r.stage==r.CARRYING:
  var to=r.warm_target()
  out.append({"d":flat(to)-here,"name":"Wreck" if to==g.WRECK_POS else "Heater","col":ISSA,"icon":"heat","story":true})
 elif r.stage!=r.SAFE:
  out.append({"d":flat(r.pod.position)-here,"name":"Issa" if r.known() else "SOS","col":ISSA,"icon":"sos","story":true})
 else:
  if t.radio.listening>g.elapsed and t.radio.bearing!="":
   # Only as good as the reading: one of eight ways, and no distance
   var i=t.radio.layout().BEARINGS.find(t.radio.bearing.to_lower())
   if i>=0: out.append({"d":Vector2.from_angle(i*PI*.25)*99999.,"name":t.radio.layout().BAND[t.radio.received]+" SOS, "+t.radio.bearing.to_lower(),"col":ISSA,"icon":"sos","story":true,"call":true})
  var route=t.route()
  if route: out.append({"d":route.p-here,"name":route.label.capitalize(),"col":ISSA,"icon":"sos","story":true})
  for pin in t.pins:
   if pin.show: out.append({"d":pin.p-here,"name":pin.title,"col":r.chart.marks.COLORS[pin.icon],"icon":pin.icon})
 var home=g.builder.nearest_piece(g.pos,"core",9999.)
 for id in ["beacon","workbench","foundation"]:
  if not home: home=g.builder.nearest_piece(g.pos,id,9999.)
 if home: out.append({"d":flat(home.pos)-here,"name":home.title if home.has("title") else "Base","col":Color("7fffe4"),"icon":"home"})
 return out

# The one you are looking toward most
func faced(list):
 var best=null
 var off=INF
 for m in list:
  if m.has("story") or m.d.length()<4.: continue
  var a=absf(turn(m.d).angle_to(Vector2.UP))
  if a<off:
   off=a
   best=m
 return best

func symbol(h,p,m,s=1.):
 h.draw_circle(p,13.*s,INK,true,-1.,true)
 h.draw_arc(p,13.*s,0.,TAU,28,m.col,2.4*s,true)
 if m.icon is int:
  g.rescue.chart.marks.symbol(h,p,m.icon,6.2*s)
  h.draw_arc(p,13.*s,0.,TAU,28,m.col,2.4*s,true)
  return
 match m.icon:
  "home": h.draw_colored_polygon(PackedVector2Array([p+Vector2(-6.5,-.5)*s,p+Vector2(0,-7)*s,p+Vector2(6.5,-.5)*s,p+Vector2(4.5,-.5)*s,p+Vector2(4.5,6)*s,p+Vector2(-4.5,6)*s,p+Vector2(-4.5,-.5)*s]),m.col)
  "heat": h.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-8)*s,p+Vector2(5,0)*s,p+Vector2(4,6)*s,p+Vector2(-4,6)*s,p+Vector2(-5,0)*s]),m.col)
  _:
   h.draw_circle(p,2.8*s,m.col,true,-1.,true)
   for k in 2: h.draw_arc(p,(5.+k*3.)*s,-PI*.8,-PI*.2,10,m.col,1.8*s,true)

func dot(h,mid,p,col,big=5.):
 var q=turn(p-g.trip.here())*R/reach
 if q.length()>R-8.: return
 h.draw_circle(mid+q,big+2.,INK,true,-1.,true)
 h.draw_circle(mid+q,big,col,true,-1.,true)

# One arm goes round while the scanner runs, and finds what it passes over
func search(dt):
 reach=lerpf(reach,life_range()+8. if g.scanner>0. else REACH,1.-exp(-minf(dt,.2)*5.))
 for id in signs.keys():
  signs[id].age+=dt
  if signs[id].age>FADES: signs.erase(id)
 if g.scanner<=0.: return
 var was=sweep
 sweep+=minf(dt,.2)*TAU/TURN
 for c in g.creatures.all:
  if c.pet or c.state in ["dead","gone"] or c.state in HIDES: continue
  var to=flat(c.position-g.pos)
  if to.length()>life_range(): continue
  if fposmod(turn(to).angle()-was,TAU)<=sweep-was: signs[c.get_instance_id()]={"at":flat(c.position),"age":0.,"big":BULK.get(c.kind,4.5),"col":PULSE}
 sweep=fposmod(sweep,TAU)

func life_range(): return minf(REACH-6.,g.scan_range()*LIFE)

func brawling():
 for c in g.creatures.all:
  if not c.pet and c.state in ATTACKS and c.position.distance_to(g.pos)<18.: return true
 return false

func draw_life(h,mid):
 if g.scanner>0.:
  h.draw_circle(mid,R,Color(INK,.42),true,-1.,true)
  var far=life_range()*R/reach
  h.draw_arc(mid,far,0.,TAU,64,Color(PULSE,.35),1.2,true)
  for i in 9:
   var a=sweep-i*.075
   h.draw_line(mid,mid+Vector2.from_angle(a)*far,Color(PULSE,.75*pow(.72,i)),2.6,true)
 for s in signs.values():
  var q=turn(s.at-g.trip.here())*R/reach
  if q.length()>R-6.: continue
  var a=1.-s.age/FADES
  h.draw_arc(mid+q,s.big+2.+9.*s.age/FADES,0.,TAU,24,Color(s.col,.7*a),1.6,true)
  h.draw_circle(mid+q,s.big+1.6,Color(INK,a),true,-1.,true)
  h.draw_circle(mid+q,s.big,Color(s.col,a),true,-1.,true)

func draw(h):
 var now=Time.get_ticks_msec()
 search((now-swept)*.001 if swept else 0.)
 swept=now
 if brawling(): fighting=g.elapsed+6.
 h.corner(1.,0.)
 var mid=Vector2(-144.,144.)
 var y=22.
 if shown:
  paint()
  disc(h,mid)
  y=280.
 words(h,mid.x,y)

func disc(h,mid):
 var t=g.trip
 var here=t.here()
 h.draw_circle(mid,R+RIM*2.+4.,Color(0,0,0,.28),true,-1.,true)
 h.draw_circle(mid,R,Color("0b1d2d"),true,-1.,true)
 if ground:
  var pts=PackedVector2Array()
  var uvs=PackedVector2Array()
  var f=Vector2(g.aim.x,g.aim.z)
  var side=Vector2(-f.y,f.x)
  for i in FACES:
   var a=Vector2.from_angle(TAU*i/FACES)
   pts.append(mid+a*R)
   uvs.append((here+(side*a.x-f*a.y)*reach-centre)/SPAN+Vector2.ONE*.5)
  h.draw_colored_polygon(pts,Color.WHITE,uvs,ground)
 # Which way you are looking
 var cone=PackedVector2Array([mid])
 for i in 9: cone.append(mid+Vector2.from_angle(-PI*.5+(i-4)*.105)*(R-1.))
 h.draw_colored_polygon(cone,Color(1,1,1,.13))
 if not g.world.rescued:
  # How far the suit lets you go
  for i in 60:
   var a=Vector2.from_angle(TAU*i/60.)*g.world.TETHER
   var b=Vector2.from_angle(TAU*(i+.55)/60.)*g.world.TETHER
   var p=turn(g.world.WRECK+a-here)*R/reach
   var q=turn(g.world.WRECK+b-here)*R/reach
   if p.length()<R-2. and q.length()<R-2.: h.draw_line(mid+p,mid+q,GOLD,2.,true)
 dot(h,mid,g.world.WRECK,h.PALE,4.)
 for key in t.known: dot(h,mid,t.known[key].p,g.rescue.chart.MARKERS[t.known[key].kind],4.5)
 for s in t.signals.values():
  var q=turn(s.p-here)*R/reach
  if q.length()>R-10.: continue
  h.draw_circle(mid+q,9.,INK,true,-1.,true)
  h.outlined(mid+q+Vector2(-9,6),"?",17,GOLD,h.bold,HORIZONTAL_ALIGNMENT_CENTER,18.)
 for rec in g.builder.transit_pads: dot(h,mid,flat(rec.pos),Color("5ef7ec"),6. if t.is_base(rec) else 4.)
 draw_life(h,mid)
 # The rim
 h.draw_arc(mid,R+RIM,0.,TAU,96,INK,RIM*2.,true)
 h.draw_arc(mid,R+1.,0.,TAU,96,h.ICE,2.2,true)
 h.draw_arc(mid,R+RIM*2.,0.,TAU,96,Color(h.ICE,.55),1.4,true)
 for i in range(1,12):
  var a=turn(Vector2.UP.rotated(TAU*i/12.))
  h.draw_line(mid+a*(R+RIM-4.),mid+a*(R+RIM+4.),Color(h.ICE,.95 if i%3==0 else .45),2.4 if i%3==0 else 1.2,true)
 h.outlined(mid+turn(Vector2.UP)*(R+RIM)+Vector2(-11,6.5),"N",18,Color.WHITE,h.bold,HORIZONTAL_ALIGNMENT_CENTER,22.)
 var list=marks()
 var best=faced(list)
 # The named ones go on last, over the rest
 for pass_id in 2:
  for m in list:
   var top=m==best or m.has("story")
   if top!=(pass_id==1): continue
   var q=turn(m.d)
   if q.length()<4.: continue
   if m.has("call"):
    for k in 7: h.draw_line(mid+q.normalized()*(18.+k*12.),mid+q.normalized()*(25.+k*12.),m.col,3.,true)
   var near=q.length()<reach*.9
   symbol(h,mid+(q*R/reach if near else q.normalized()*(R+RIM)),m,1.25 if top else 1.)
 h.draw_colored_polygon(PackedVector2Array([mid+Vector2(0,-13),mid+Vector2(10,11),mid+Vector2(0,6),mid+Vector2(-10,11)]),INK)
 h.draw_colored_polygon(PackedVector2Array([mid+Vector2(0,-10),mid+Vector2(7.5,8.5),mid+Vector2(0,4),mid+Vector2(-7.5,8.5)]),Color.WHITE)

# ---- what is under it ----

func zone():
 var p=g.trip.here()
 var id=g.world.wilds.index_at(p)
 if id==0 and g.world.Landscape.distance_left(p)>=0.: return g.world.land.LABELS[g.world.land.dominant(g.world.land.weights(p))]
 return Wilds.ZONES[id][g.world.wilds.zone_at(p)]

func weather():
 if g.weather.bloom.strength>.12: return "Spore storm"
 if g.weather.bloom.wind>.18: return "Rising winds"
 return g.weather.label.capitalize() if g.weather.label not in ["","Clear","Partly cloudy","Overcast"] else ""

func centred(h,x,y,s,px,col):
 var wide=h.bold.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 h.outlined(Vector2(minf(x-wide*.5,-22.-wide),y),s,px,col,h.bold)

func words(h,x,y):
 var t=fmod(g.elapsed,g.Clock.DAY)
 var night=t>=g.Clock.SUNSET
 var left=(g.Clock.DAY if night else g.Clock.SUNSET)-t
 var name=zone()
 var wide=h.bold.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
 var box=Rect2(minf(x-(wide+58.)*.5,-22.-(wide+58.)),y,wide+58.,36.)
 h.draw_rect(box,Color("081c28e6"))
 h.draw_rect(box,Color(h.ICE,.6),false,1.5,true)
 # The sun or the moon, with what is left of it round the edge
 var sky=box.position+Vector2(23,18)
 h.draw_circle(sky,7.,Color("ffd27a") if not night else Color("cfe0ff"),true,-1.,true)
 if night: h.draw_circle(sky+Vector2(3.6,-2.6),6.,Color("0b2230"),true,-1.,true)
 h.draw_arc(sky,11.,-PI*.5,-PI*.5+TAU*left/(g.Clock.NIGHT if night else g.Clock.SUNSET),24,Color("ffd27a") if not night else Color("cfe0ff"),1.8,true)
 h.txt(box.position+Vector2(43,25.5),name,22,h.PALE,h.bold)
 y+=64.
 if left<120.:
  centred(h,x,y,h.clock(ceili(left))+(" to dawn" if night else " to sunset"),20,h.ORANGE)
  y+=27.
 var sky_word=weather()
 if sky_word!="":
  centred(h,x,y,sky_word,20,h.ORANGE if g.weather.rain>.06 or g.weather.bloom.strength>.12 or g.weather.bloom.wind>.18 else h.PALE)
  y+=27.
 var list=marks()
 var best=faced(list)
 for m in list:
  if not m.has("story") and m!=best: continue
  if m.d.length()<4.: continue
  centred(h,x,y,m.name+("" if m.has("call") else "  "+g.trip.distance_text(m.d.length())),20,m.col)
  y+=27.
 # Nobody reads a list with teeth in front of them
 if g.elapsed<fighting: return
 var todo=h.objective()
 if todo.is_empty(): return
 if goal!=todo[0]:
  goal=todo[0]
  goal_since=g.elapsed
 centred(h,x,y+5.,todo[0],20,h.PALE)
 # The how of it, for as long as it is new, and all the way through the start of the game
 if not g.trip.powered() or g.elapsed-goal_since<15. or g.elapsed<goal_since: centred(h,x,y+30.,g.bindings.instructions(todo[1]),17,h.DIM)
