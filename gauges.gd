extends RefCounted
# What you need to know in a fight, along the bottom where you are already looking: health, stamina, overdrive,
# food, and whatever is wrong with you. Nothing here has a box behind it, and what isn't changing isn't shown.
# One unit is a pixel on a 1080 line screen at the smallest interface size.

const SLOT=60.
const GAP=6.
# Five quick slots: three that share a key, then two
const BELT=5.*SLOT+2.*3.+2.*12.
const RED=Color("ff6f61")
const VENOM=Color("c6e04f")
const FROST=Color("9fd8ff")
const GREY=Color("7d98a3")
# How long a piece of advice stays, once you have had it
const READ=8.
const TOAST=3.6

var g
var had=null
var toasts=[]
var told={}
var lines=[]
var wrapped=""

func setup(game): g=game

func reset():
 had=null
 toasts.clear()
 told.clear()

func now(): return Time.get_ticks_msec()*.001

func draw(h):
 # Building has its own bar down there, so everything moves up over it
 var lift=0.
 if g.building: lift=h.build_height()-70.
 h.corner(.5,1.,Vector2(0,-lift))
 var wide=g.inventory.hotbar.size()*(SLOT+GAP)-GAP
 # The number keys sit in the middle, and move over only when the food beside them would run off the screen
 var left=-wide*.5-maxf(0.,wide*.5+22.+BELT+14.-h.span()*.5)
 vitals(h,left,wide)
 overdrive(h,Vector2(left-38.,-106.))
 around(h,left+wide+37.,-106.)
 advice(h)
 speech(h)
 bandaging(h)
 if not g.building:
  slots(h,left)
  belt(h,left+wide+22.)
 gathered(h)
 if not g.world.rescued and not g.building:
  h.corner(0.,1.)
  # Above the number keys when there is no room beside them
  h.outlined(Vector2(26,-26. if h.span()*.5+left>560. else -152.),"{attack} Use   {use} Interact   {pack} Pack   {build} Build   {scan} Scan   {map} Map   {lamp} Light".format(g.bindings.labels),17,h.DIM,h.regular)

# ---- health and stamina ----

func bar(h,x,y,w,tall,part,col):
 h.draw_rect(Rect2(x-1.5,y-1.5,w+3.,tall+3.),Color(0,0,0,.35))
 h.draw_rect(Rect2(x,y,w,tall),Color("0a1a24b8"))
 h.draw_rect(Rect2(x,y,w*clampf(part,0.,1.),tall),col)
 h.draw_rect(Rect2(x-.5,y-.5,w+1.,tall+1.),Color("c9dde63d"),false,1.)

func vitals(h,x,w):
 var c=g.combat
 var maximum=c.max_health()
 var part=c.health/maximum
 var tone=RED if c.venom<=0. else VENOM
 if part<.3:
  var beat=.5+.5*sin(now()*6.5)
  h.draw_rect(Rect2(x-5.,-123.,w+10.,24.),Color(tone,.16+.26*beat))
 bar(h,x,-118.,w,14.,part,tone)
 # What a bandage still has to give
 var due=minf(1.-part,g.healing.mending/maximum)
 if due>0.: h.draw_rect(Rect2(x+w*part,-118.,w*due,14.),Color(RED.lightened(.45),.52+.16*sin(now()*5.)))
 # Reserve zero for death and full HP for a completed heal.
 var hp=clampi(floori(c.health),1,int(maximum)) if c.health>0. else 0
 h.outlined(Vector2(x,-105),"%d / %d HP"%[hp,maximum],18,Color.WHITE,h.bold,HORIZONTAL_ALIGNMENT_CENTER,w)
 # Full stamina is not news
 if g.stamina<g.food.max_stamina()-.5: bar(h,x,-98.,w,6.,g.stamina/g.food.max_stamina(),h.ICE)

# Three seconds feels long with something running at you, so it shows how much is left
func bandaging(h):
 if not g.healing.busy(): return
 h.corner(.5,.5)
 bar(h,-120.,92.,240.,9.,g.healing.part(),RED.lightened(.25))
 h.outlined(Vector2(-300,84),"Bandaging",19,h.PALE,h.bold,HORIZONTAL_ALIGNMENT_CENTER,600)
 h.corner(.5,1.)

# ---- round things ----

func ring(h,p,r,part,col,bg=Color("06141cb8")):
 h.draw_circle(p,r+2.,Color(0,0,0,.3),true,-1.,true)
 h.draw_circle(p,r,bg,true,-1.,true)
 h.draw_arc(p,r-2.,0.,TAU,40,Color(1,1,1,.15),4.,true)
 if part>0.: h.draw_arc(p,r-2.,-PI*.5,-PI*.5+TAU*minf(part,1.),40,col,4.,true)

# Lit when it is ready, draining while you run on it, dim until it has filled again
func overdrive(h,p):
 var t=g.trip
 if not t.powered(): return
 var part=1.
 var col=h.ICE
 var shade=1.
 if t.driving:
  part=(t.active_until-g.elapsed)/t.DURATION
  col=h.ORANGE
 elif t.charge_left()>0.:
  part=1.-t.charge_left()/g.Clock.DAY
  col=GREY
  shade=.55
 else: h.draw_circle(p,31.,Color(h.ICE,.10+.07*sin(now()*2.6)),true,-1.,true)
 ring(h,p,25.,part,col)
 for k in 2:
  var a=p+Vector2(-9.5+k*11.,0)
  h.draw_polyline(PackedVector2Array([a+Vector2(0,-10.5),a+Vector2(9.5,0),a+Vector2(0,10.5)]),Color(col,shade),4.4,true)

func icon(h,p,kind,col):
 match kind:
  "venom":
   h.draw_circle(p+Vector2(0,4),8.,col,true,-1.,true)
   h.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-13),p+Vector2(6.9,.2),p+Vector2(-6.9,.2)]),col)
  "cold":
   for k in 6:
    var a=Vector2.UP.rotated(TAU*k/6.)
    h.draw_line(p,p+a*12.,col,2.6,true)
    for s in [-.6,.6]: h.draw_line(p+a*7.,p+a*7.+a.rotated(s)*4.6,col,2.2,true)
  "heat":
   h.draw_circle(p,6.,col,true,-1.,true)
   for i in 8:
    var ray=Vector2.from_angle(i*TAU/8.)
    h.draw_line(p+ray*9.,p+ray*13.,col,2.,true)
  "spores":
   for k in 6: h.draw_circle(p+Vector2.from_angle(k*2.4)*(2.+k*1.9),3.2-k*.22,col,true,-1.,true)
  "air":
   for k in 3:
    var y=-6.+k*6.
    h.draw_polyline(PackedVector2Array([p+Vector2(-10,y),p+Vector2(-5,y-2.6),p+Vector2(0,y),p+Vector2(5,y+2.6),p+Vector2(10,y)]),col,2.6,true)
  "roof","house":
   h.draw_polyline(PackedVector2Array([p+Vector2(-11,0),p+Vector2(0,-10),p+Vector2(11,0)]),col,3.,true)
   if kind=="house": h.draw_rect(Rect2(p+Vector2(-7,0),Vector2(14,9)),col)
  "warm":
   h.draw_colored_polygon(PackedVector2Array([p+Vector2(1,-13),p+Vector2(7,-2),p+Vector2(8,5),p+Vector2(4,11),p+Vector2(-4,11),p+Vector2(-8,5),p+Vector2(-5,-2)]),col)
   h.draw_circle(p+Vector2(0,6),3.4,Color("fff0c4"),true,-1.,true)
  "rest":
   var moon=PackedVector2Array()
   for k in 13: moon.append(p+Vector2(1,0)+Vector2.from_angle(lerpf(-2.45,2.45,k/12.)+PI)*12.)
   for k in range(1,10): moon.append(p+Vector2(6.5,0)+Vector2.from_angle(lerpf(2.026,-2.026,k/10.)+PI)*8.515)
   h.draw_colored_polygon(moon,col)
  "heavy":
   h.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-4),p+Vector2(7,-4),p+Vector2(11,10),p+Vector2(-11,10)]),col)
   h.draw_arc(p+Vector2(0,-7),4.,PI,TAU,12,col,2.6,true)

# As many side by side as there is screen for
func columns(h,x): return maxi(3,mini(6,int((h.span()*.5-x-34.)/55.)+1))

# Food first, then anything wrong or right with you
func around(h,x,y):
 var f=g.food
 var at=[]
 for i in f.SLOTS+1:
  var m=f.serving(i)
  # One in a quick slot shows its time there
  if m and (g.building or m.id not in g.belt.slots): at.append({"food":m})
 at.append_array(effects(h))
 var row=columns(h,x)
 for i in at.size():
  var p=Vector2(x+(i%row)*55.,y-55.*(i/row))
  var e=at[i]
  if e.has("food"):
   var part=e.food.left/f.lasts(f.def(e.food.id))
   ring(h,p,23.,part,h.ICE if e.food.left>=60. else h.ORANGE)
   h.item(e.food.id,p,.58)
  else:
   ring(h,p,23.,e.part,e.col)
   icon(h,p,e.kind,e.col)

func effects(h):
 var out=[]
 var c=g.combat
 var cap=g.world.wilds.cap
 if c.venom>0.: out.append({"kind":"venom","part":c.venom/g.creatures.life.Drape.LASTS,"col":VENOM})
 if g.comfort.rested(): out.append({"kind":"rest","part":g.comfort.left()/g.Clock.DAY,"col":h.ICE})
 if g.warmth<75.: out.append({"kind":"cold","part":g.warmth/100.,"col":FROST if g.warmth>=30. else RED})
 var flats=g.world.wilds.flats.weather
 if flats.heat>.025: out.append({"kind":"heat","part":flats.heat,"col":h.ICE if flats.cooling else h.ORANGE})
 if cap.concentration>.48 or cap.exposure>.015: out.append({"kind":"spores","part":cap.recovery(),"col":h.ORANGE if cap.concentration>.48 else h.ICE})
 if g.air.fresh>0.: out.append({"kind":"air","part":g.air.fresh/g.air.LASTS,"col":h.ICE})
 elif g.air.hud_line()!="": out.append({"kind":"air","part":g.air.inside/g.air.WAIT if g.air.clean else 1.,"col":h.ICE})
 if g.inventory.weight>g.inventory.max_kg(): out.append({"kind":"heavy","part":1.,"col":h.ORANGE})
 if g.shelter.sheltered: out.append({"kind":"house","part":1.,"col":h.ICE})
 elif g.shelter.roof: out.append({"kind":"roof","part":.5,"col":h.ORANGE})
 if g.shelter.warm_heater: out.append({"kind":"warm","part":1.,"col":h.ORANGE})
 return out

# ---- one line of advice ----

# In order of what will kill you first: [what it is about, the words, colour, whether it stays]
func counsel(h):
 var out=[]
 var c=g.combat
 var cap=g.world.wilds.cap
 var inside=g.shelter.sheltered or g.shelter.warm_heater
 if c.venom>0.:
  var key=g.inventory.hotbar.find("antivenom")
  var quick=g.belt.key("antivenom")
  if g.food.pantry.antivenom<1: out.append(["venom","Venom %s   /   Health won’t come back by itself until it is gone"%h.clock(ceili(c.venom)),VENOM,true])
  elif key>=0 or quick!="": out.append(["cure","Venom %s   /   Press %s to cure it"%[h.clock(ceili(c.venom)),quick if quick!="" else g.inventory.key_label(key)],VENOM,true])
  else: out.append(["cure","Venom %s   /   The cure is in your pack"%h.clock(ceili(c.venom)),VENOM,true])
 if g.warmth<30. and not inside: out.append(["freezing","You are freezing   /   Find a heater, a shelter or the wreck",h.ORANGE,true])
 var flats=g.world.wilds.flats.weather
 if flats.heat>.17 and not flats.cooling:
  out.append(["heat","Midday heat   /   Find shade or drink to recover stamina",h.ORANGE,flats.heat>.83])
 if cap.concentration>.48:
  var lost=roundi(100.*(1.-cap.recovery()))
  out.append(["spores","Gold spores   /   "+("Stamina recovers %d%% slower"%lost if lost>0 else "Find clear air"),h.ORANGE,false])
 if g.inventory.weight>g.inventory.max_kg(): out.append(["heavy","Your pack is too heavy   /   You are slowed",h.ORANGE,false])
 if fmod(g.elapsed,g.Clock.DAY)>=g.Clock.SUNSET and not inside: out.append(["cold","The night is cold   /   Find a heater, a shelter or the wreck",h.ORANGE,false])
 elif g.weather.rain>.06 and not g.weather.dry and g.warmth<97. and not inside: out.append(["rain","Rain   /   A roof keeps your suit dry",h.ORANGE,false])
 if c.health<c.max_health()-1. and c.venom<=0. and g.comfort.homely() and not g.comfort.boss():
  if g.comfort.sitting: out.append(["sitting","Sitting   /   Health comes back %d times faster"%c.HOMELY,h.ICE,true])
  else: out.append(["sit","Press %s to sit and mend"%g.bindings.label("sit"),h.ICE,false])
 if g.comfort.rested(): out.append(["rested","Rested   /   Health and stamina come back %s faster"%g.comfort.percent_text(),h.ICE,false])
 if g.air.fresh>0.: out.append(["fresh","Clean air   /   Stamina recovers %d%% faster"%roundi(g.air.STAMINA*100.),h.ICE,false])
 elif g.air.clean: out.append(["clean","Clean air   /   %d s to full lungs"%ceili(g.air.WAIT-g.air.inside),h.ICE,true])
 elif g.air.hud_line()!="": out.append(["post","Breathing Post   /   No spores here",h.ICE,false])
 return out

func advice(h):
 var list=counsel(h)
 for key in told.keys():
  if not list.any(func(e): return e[0]==key): told.erase(key)
 for e in list:
  if not told.has(e[0]): told[e[0]]=g.elapsed
  if not e[3] and g.elapsed-told[e[0]]>READ: continue
  h.outlined(Vector2(-600,-138),e[1],20,e[2],h.bold,HORIZONTAL_ALIGNMENT_CENTER,1200)
  return

# ---- whoever is talking ----

func speech(h):
 if g.message_time<=0. or g.message=="": return
 var who=g.channel.get_slice("/",0).strip_edges()
 var lead=who+"   "
 var from=h.bold.get_string_size(lead,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
 var text=g.bindings.instructions(g.message)
 if wrapped!=who+text:
  wrapped=who+text
  lines=[]
  for part in text.split("\n"):
   var line=""
   for word in part.split(" "):
    var room=1080.-(from if lines.is_empty() else 0.)
    var longer=word if line=="" else line+" "+word
    if h.regular.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x>room and line!="":
     lines.append(line)
     line=word
    else: line=longer
   lines.append(line)
 var y=-178.-35.*(lines.size()-1)
 for i in lines.size():
  var wide=h.regular.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,26).x+(from if i==0 else 0.)
  var x=-wide*.5
  if i==0:
   h.outlined(Vector2(x,y),who,25,h.ICE if who in ["MARA","SUIT"] else h.ORANGE,h.bold)
   x+=from
  h.outlined(Vector2(x,y+35.*i),lines[i],26,h.PALE,h.regular)

# ---- the ten keys ----

func slots(h,left):
 var inv=g.inventory
 var held=g.combat.WEAPONS[g.combat.held].id
 for i in inv.hotbar.size():
  var id=inv.hotbar[i]
  var on=id!="" and (id==held or (id=="cutter_mk2" and held=="cutter" and g.has_gear(id)))
  var r=Rect2(left+i*(SLOT+GAP),-80.,SLOT,SLOT)
  if id=="":
   h.draw_rect(r,Color(1,1,1,.11),false,1.)
   h.outlined(r.position+Vector2(6,17),inv.key_label(i),14,Color(h.PALE,.45),h.bold)
   continue
  h.draw_rect(r,Color("0d3a41c4") if on else Color("1b3440a6"))
  h.draw_rect(r,h.ICE if on else Color(1,1,1,.17),false,2. if on else 1.)
  h.item(id,r.get_center()+Vector2(0,1),.8)
  if inv.has_item(id): h.pips(h,id,Vector2(r.get_center().x,r.end.y-6))
  if not inv.has_item(id): h.draw_rect(r,Color("051622aa"))
  ready_in(h,r,id)
  h.outlined(r.position+Vector2(6,17),inv.key_label(i),14,h.PALE,h.bold)
  many(h,r,id)

func ready_in(h,r,id):
 var wait=g.healing.wait(id)
 if wait<=0.: return
 # The shade drains away as it comes ready
 var tall=r.size.y*wait/g.food.def(id).wait
 h.draw_rect(Rect2(r.position+Vector2(0,r.size.y-tall),Vector2(r.size.x,tall)),Color("051622c8"))
 h.outlined(r.position+Vector2(0,38),h.clock(ceili(wait)) if wait>=60. else str(ceili(wait)),21,h.PALE,h.bold,HORIZONTAL_ALIGNMENT_CENTER,SLOT)

func many(h,r,id):
 if id not in g.food.pantry: return
 var n=g.food.pantry[id]
 h.outlined(r.position+Vector2(4,54),str(n),16,h.PALE if n>0 else h.DIM,h.bold,HORIZONTAL_ALIGNMENT_RIGHT,51)

# ---- food, drink and healing ----

# The three that go down together stand together, with their key on the first
func belt(h,x):
 for i in g.belt.slots.size():
  var id=g.belt.at(i)
  var r=Rect2(x+i*(SLOT+3.)+maxf(0.,i-2)*9.,-80.,SLOT,SLOT)
  var label=g.belt.label(i) if i in [0,3,4] else ""
  if id=="":
   h.draw_rect(r,Color(1,1,1,.11),false,1.)
   if label!="": h.outlined(r.position+Vector2(6,17),label,14,Color(h.PALE,.45),h.bold)
   continue
  var left=g.belt.running(id) if i<g.belt.MEAL else 0.
  h.draw_rect(r,Color("1b3440a6"))
  h.draw_rect(r,Color(1,1,1,.17),false,1.)
  h.item(id,r.get_center()+Vector2(0,1),.8)
  if g.food.pantry[id]<1 and left<=0.: h.draw_rect(r,Color("051622aa"))
  ready_in(h,r,id)
  if left>0.:
   h.draw_rect(Rect2(r.position+Vector2(0,SLOT-5.),Vector2(SLOT,5.)),Color("0a1a24d0"))
   h.draw_rect(Rect2(r.position+Vector2(0,SLOT-5.),Vector2(SLOT*minf(left,1.),5.)),h.ICE if left*g.food.lasts(g.food.def(id))>=60. else h.ORANGE)
  if label!="": h.outlined(r.position+Vector2(6,17),label,14,h.PALE,h.bold)
  many(h,Rect2(r.position-Vector2(0,4.),r.size) if left>0. else r,id)

# ---- what you just picked up ----

# Reads the pack rather than being told, so nothing you can pick up is ever left out
func watch():
 if g.mode!="play":
  had=null
  return
 var have=g.inventory.counts(g.inventory.slots)
 if had!=null and have!=had:
  for id in have:
   var more=have[id]-had.get(id,0)
   if more<=0: continue
   var row=null
   for q in toasts:
    if q.id==id: row=q
   if row==null:
    row={"id":id,"n":0,"at":0.}
    toasts.append(row)
   row.n+=more
   row.at=now()
 had=have

func gathered(h):
 watch()
 toasts=toasts.filter(func(q): return now()-q.at<TOAST)
 h.corner(1.,.5)
 var have=had if had!=null else {}
 for i in toasts.size():
  var q=toasts[toasts.size()-1-i]
  if i>5: break
  var fade=clampf((TOAST-(now()-q.at))/.7,0.,1.)
  var name=g.inventory.defs[q.id].name if g.inventory.defs.has(q.id) else q.id.capitalize()
  var total=str(have.get(q.id,0))
  var y=112.+i*42.
  var end=-38.-h.regular.get_string_size(total,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
  h.outlined(Vector2(end,y),total,21,Color(h.DIM,fade),h.regular)
  var word="+%d %s"%[q.n,name]
  end-=12.+h.bold.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
  h.outlined(Vector2(end,y),word,21,Color(h.PALE,fade),h.bold)
  if fade>.6: h.item(q.id,Vector2(end-28.,y-7.),.62)
