extends Control
var game
# Each screen uses the same 1280 x 720 coordinates. Limit growth by the
# visible panel, not the unused margins of its design canvas.
const DESIGN=Vector2(1280,720)
const MIN_PERCENT=70
const MAX_PERCENT=125
const STEP_PERCENT=5
var interface_scale=1.

func set_interface_percent(value):
 if not (value is int or value is float) or not is_finite(value): value=100
 var percent=clampi(snappedi(roundi(value),STEP_PERCENT),MIN_PERCENT,MAX_PERCENT)
 if is_equal_approx(interface_scale,percent*.01): return
 interface_scale=percent*.01
 for screen in [game.pack,game.provisions,game.catalog,game.workbench,game.forge]:
  screen.layout()
 queue_redraw()

func fit(area,extent):
 var base=minf(area.x/DESIGN.x,area.y/DESIGN.y)
 return minf(base*interface_scale,minf(area.x/extent.x,area.y/extent.y))

func layout_panel(screen,extent):
 var area=screen.get_viewport_rect().size
 screen.scale=Vector2.ONE*fit(area,extent)
 screen.position=(area-DESIGN*screen.scale)*.5
 screen.queue_redraw()

var regular=SystemFont.new()
var bold=SystemFont.new()
var mono=SystemFont.new()
const ICE=Color("7fffe4")
const PALE=Color("e4f0f3")
const DIM=Color("acc1cc")
const PANEL=Color("07151fea")
const ORANGE=Color("ffae68")
const SIGNAL=[
 ["ISSA   /   DISTRESS BAND","This is Issa, Veln engineering. My pod is losing heat. I can see your wreck. Are you able to send a vehicle?"],
 ["YOU   /   HUMAN","I’m the vehicle. Keep that light on. I’m coming to get you."],
 ["ISSA   /   DISTRESS BAND","On foot? Your suit’s tied to the crash transmitter. Get me somewhere warm and I can fix that."]]
func _ready():
 regular.font_names=PackedStringArray(["Segoe UI","Arial"])
 bold.font_names=regular.font_names
 bold.font_weight=700
 mono.font_names=PackedStringArray(["Consolas","Courier New"])
 mouse_filter=Control.MOUSE_FILTER_IGNORE

func txt(p,s,px=16,color=PALE,font=null,align=HORIZONTAL_ALIGNMENT_LEFT,width=-1):
 draw_string(font if font else regular,p,s,align,width,px,color)
func rect(x,y,w,h,col):
 draw_rect(Rect2(x,y,w,h),col)
func label(x,y,s,col=ICE):
 txt(Vector2(x,y),s,15,col,mono)
func panel(x,y,w,h,c=ICE):
 rect(x,y,w,h,PANEL)
 rect(x,y,3,h,c)
func center(y,s,px=19,color=PALE,font=null):
 txt(Vector2(0,y),s,px,color,font,HORIZONTAL_ALIGNMENT_CENTER,1280)
func comms(p,channel,line,wide=690):
 panel(p.x,p.y,wide,120)
 var icon=p+Vector2(40,57)
 draw_arc(icon,23,0,TAU,36,Color("30646a"),1.6,true)
 for i in 7:
  var h=5.+9.*abs(sin(i*1.55+game.world.world_time*2.4))
  rect(icon.x-15+i*4.5,icon.y-h,2.4,h*2,ICE)
 label(p.x+82,p.y+27,channel)
 draw_multiline_string(regular,p+Vector2(82,54),line,HORIZONTAL_ALIGNMENT_LEFT,wide-104,18,3,PALE)
# Project the footprint onto the actual terrain, including shifted origins.
func core_preview(g):
 var pos=g.builder.preview_pos
 var base=g.Settlement.flat(pos)
 var color=ICE if g.valid_site else ORANGE
 var last=Vector2.ZERO
 var visible_last=false
 for i in 97:
  var p=base+Vector2.from_angle(TAU*i/96.)*g.Settlement.RADII[0]
  var ground=g.world.ground(p.x,p.y)+g.position+Vector3.UP*.65
  var in_front=g.world.margin(p)>0 and -g.cam.global_basis.z.dot(ground-g.cam.global_position)>5.
  if in_front:
   var pt=projection(ground)
   if visible_last and i%3!=0 and pt.y>205. and last.y>205.:
    draw_line(last,pt,Color(color,.82),2.,true)
   last=pt
  visible_last=in_front

func projection(p):
 if game.cam.is_position_behind(p): return Vector2(-1000,-1000)
 return (game.cam.unproject_position(p)-offset_hud)/factor
var factor=1.
var offset_hud=Vector2.ZERO
var base_scale=1.
const CENTER=Vector2(640,360)
const TOP=Vector2(640,0)
const BOTTOM=Vector2(640,720)

# Pin each group to its edge of the original safe area. World markers use
# the inverse of this same transform, keeping them on their 3D targets.
func anchor_at(pivot,limit=1.25,shift_y=0.):
 factor=base_scale*minf(interface_scale,limit)
 offset_hud=get_viewport_rect().size*.5+(pivot-CENTER+Vector2(0,shift_y))*base_scale-pivot*factor
 draw_set_transform(offset_hud,0,Vector2.ONE*factor)

func map_layout():
 var area=get_viewport_rect().size
 factor=fit(area,Vector2(1240,704))
 offset_hud=(area-DESIGN*factor)*.5

# The compass occupies the gap between the two corner panels.
func compass_min():
 return 640.+(350.*interface_scale-640.)/minf(interface_scale,1.2)
func compass_max():
 return 640.+(640.-380.*interface_scale)/minf(interface_scale,1.2)

func _draw():
 if not game: return
 var g=game
 if g.mode in ["menu","pause","pack","cook","catalog","bench","forge","core","fallen"]: return
 var size_px=get_viewport_rect().size
 base_scale=minf(size_px.x/DESIGN.x,size_px.y/DESIGN.y)
 factor=base_scale
 offset_hud=(size_px-Vector2(1280,720)*factor)*.5
 draw_set_transform(offset_hud,0,Vector2.ONE*factor)
 if g.mode=="map":
  map_layout()
  draw_set_transform(offset_hud,0,Vector2.ONE*factor)
  g.rescue.chart.draw_map(self,g.rescue)
  return
 if g.mode=="intro":
  if not g.touchdown:
   rect(0,0,1280,69,Color("09151aff"))
   rect(0,648,1280,72,Color("09151aff"))
   center(44,"AUTUMN STAR     /     ORBITAL ENTRY FAILED",20,ORANGE,mono)
   center(689,"BRACE FOR IMPACT     •     "+str(ceili(g.cam.position.y))+" m",21,PALE,mono)
   for i in 2:
    for j in 7:
     var px=414 if i==0 else 846
     rect(px,280+25*j,24 if j==3 else 11,2,PALE)
   return
  rect(0,0,1280,720,Color("00112517"))
  panel(48,42,331,39)
  label(65,67,"SURVEY  /  019     •     KHEPRI  IX")
  if g.page==0:
   rect(0,369,1280,351,Color("030f1dbb"))
   label(64,413,"H U M A N    E X P E D I T I O N       /       0 1")
   txt(Vector2(60,486),"UNFIT FOR HABITATION",66,PALE,bold)
   comms(Vector2(63,510),g.INTRO[0][0],g.INTRO[0][1],768)
  else:
   comms(Vector2(62,487),g.INTRO[g.page][0],g.INTRO[g.page][1],765)
  var action="ENTER    Release harness" if g.page==2 else "ENTER    Next transmission"
  txt(Vector2(64,673),action,21,ICE,bold)
  label(485,671,"ESC    Skip opening",ORANGE)
  label(1055,671,"FIRST LANDING  /  01",DIM)
  return

 if g.mode=="contact":
  rect(0,0,1280,720,Color("0710214c"))
  comms(Vector2(265,448),SIGNAL[g.page][0],SIGNAL[g.page][1],750)
  rect(446,578,388,50,PANEL)
  center(613,"ENTER    "+("Find Issa" if g.page==2 else "Continue"),21,ICE,bold)
  return

 if g.mode=="name":
  anchor_at(CENTER)
  name_screen(g)
  return
 anchor_at(CENTER)
 creature_bars(g)
 anchor_at(Vector2.ZERO)
 var t=fmod(g.elapsed,g.Clock.DAY)
 var cold=t>=g.Clock.SUNSET
 panel(26,24,315,118)
 var cap=g.world.wilds.cap
 var forecast=g.weather.label.to_upper() if g.weather.label!="" else "KHEPRI IX"
 if g.weather.bloom.strength>.12: forecast="SPORE STORM"
 elif g.weather.bloom.wind>.18: forecast="RISING WINDS"
 elif cap.density>.48: forecast=g.world.Wilds.ZONES[1][int(cap.garden>=.5)].to_upper()
 label(44,49,"DAY %02d   /   "%(1+int(g.elapsed/g.Clock.DAY))+forecast,ORANGE if g.weather.rain>.06 and not g.weather.dry else ICE)
 label(44,75,("DARK   /   "+clock(ceili(g.Clock.DAY-t))+" to dawn" if cold else clock(ceili(g.Clock.SUNSET-t))+" to sunset"),ORANGE)
 for i in 3:
  var yy=96+i*19
  label(44,yy,["HEALTH","HEAT","STAMINA"][i],DIM)
  # Reserve room for two dishes and a drink, even with later tiers of food.
  var full=196.*minf(1.,[g.combat.max_health()/125.,1.,g.food.max_stamina()/175.][i])
  rect(125,yy-9,full,7,Color("294151"))
  rect(125,yy-9,full*clampf([g.combat.health/g.combat.max_health(),g.warmth/100.,g.stamina/g.food.max_stamina()][i],0.,1.),7,[Color("ff6f61") if g.combat.venom<=0. else VENOM,ORANGE,ICE][i])
 meal_slots(26,148)
 if cap.concentration>.48 or cap.exposure>.015:
  rect(26,189,315,27,PANEL)
  var warning="GOLD SPORES" if cap.concentration>.48 else "CLEARING"
  var penalty=roundi(100.*(1.-cap.recovery()))
  var hint="Stamina regen -%d%%"%penalty if penalty>0 else "Seek clear air" if cap.concentration>.48 else "Breathing clear"
  label(38,208,warning+" / "+hint,ORANGE if cap.concentration>.48 else ICE)
 var air=g.air.hud_line()
 if air!="":
  var y=189 if cap.concentration<=.48 and cap.exposure<=.015 else 220
  rect(26,y,315,27,PANEL)
  label(38,y+19,air,ICE)
  if g.air.fresh>0.: rect(26,y+25,315.*g.air.fresh/g.air.LASTS,2,ICE)
 if g.combat.venom>0.:
  var y=189+31*(int(cap.concentration>.48 or cap.exposure>.015)+int(air!=""))
  rect(26,y,315,27,PANEL)
  var key=g.inventory.hotbar.find("antivenom")
  var cure="No healing" if g.food.pantry.antivenom<1 else "Press %s to cure"%g.inventory.key_label(key) if key>=0 else "Cure in your pack"
  label(38,y+19,"VENOM %s / %s"%[clock(ceili(g.combat.venom)),cure],VENOM)
  rect(26,y+25,315.*g.combat.venom/g.creatures.life.Drape.LASTS,2,VENOM)
 anchor_at(Vector2(1280,0))
 panel(909,24,346,130)
 var env_tag="SHELTERED" if g.shelter.sheltered else ("ROOF ONLY" if g.shelter.roof else "OUTSIDE")
 if g.shelter.warm_heater: env_tag+="  •  WARM"
 label(928,49,"FIELD LOG   /   "+env_tag,ICE if g.shelter.sheltered else (ORANGE if cold else PALE))
 var has_beacon=g.builder.count_of("beacon")>0
 var has_bench=g.builder.count_of("workbench")>0
 var task="Harvest & build shelter"
 var step="Harvest with LMB, then B to build"
 var mission=g.rescue.objective()
 if not mission.is_empty():
  task=mission[0]
  step=mission[1]
 elif has_beacon:
  task="Answer the signal"
  step="Press E at your Distress Beacon"
 elif has_bench:
  task="Craft gear & power beacon"
  step="E at Workbench, build Heater & Beacon"
 elif g.builder.pieces.size()>0:
  task="Build a Workbench & roof"
  step="B to build, then Tab and Stations"
 txt(Vector2(927,82),task,22,PALE,bold)
 txt(Vector2(928,109),step,15,PALE)
 var prog=0
 if g.builder.pieces.size()>0: prog+=1
 if has_bench: prog+=1
 if has_beacon or g.rescue.known(): prog+=1
 if g.world.rescued: prog=4
 for i in 4:
  rect(929+i*78,127,72,4,ICE if i<prog else Color("405764"))
 if g.building:
  anchor_at(BOTTOM,1.025)
  var supply=g.inventory.stock()
  for i in supply.size():
   var x=26+i*104
   panel(x,585,98,44,Color(g.TINT[i]))
   txt(Vector2(x+8,612),RESOURCES[i],12,PALE,mono)
   txt(Vector2(x+51,614),str(supply[i]),18,Color(g.TINT[i]),bold,HORIZONTAL_ALIGNMENT_RIGHT,41)
  if g.builder.ghost_type=="core" and g.world.rescued:
   anchor_at(CENTER)
   core_preview(g)
   var center_point=g.Settlement.flat(g.builder.preview_pos)
   var hint="100 m radius    /    Build a homestead here"
   g.Settlement.refresh(g.builder)
   for core in g.builder.cores:
    if core.active and center_point.distance_to(g.Settlement.flat(core.pos))<=g.Settlement.RADII[core.tier]:
     hint="100 m radius    /    Link to "+core.title
     break
   rect(368,392,544,34,PANEL)
   txt(Vector2(368,414),hint,16,ICE,mono,HORIZONTAL_ALIGNMENT_CENTER,544)
  anchor_at(BOTTOM,1.025)
  rect(660,585,595,44,PANEL)
  rect(660,585,156,44,ICE)
  txt(Vector2(674,613),"TAB   Catalog",18,Color("071c25"),bold)
  txt(Vector2(831,612),"R / Wheel  Rotate    Alt  Free    RMB  Remove",14,PALE,mono)
  # Active category piece bar
  var idxs=g.builder.cat_indices()
  var bx=26
  var by=642
  var bw=148
  var gap=6
  # Keep the selected piece on screen even if a category grows past eight.
  var first=maxi(0,idxs.find(g.builder.selected)-7)
  for slot in range(first,mini(first+8,idxs.size())):
   var pi=idxs[slot]
   var pd=g.builder.PIECES[pi]
   var sx=bx+(slot-first)*(bw+gap)
   var sel=(pi==g.builder.selected)
   var can_pay=g.builder.affordable(pd,supply)
   rect(sx,by,bw,56,Color("0d2738f0") if sel else PANEL)
   rect(sx,by,bw,3,ICE if sel else (Color("486372") if can_pay else Color("8a3b32")))
   label(sx+8,by+21,(str(slot+1)+"  " if slot<9 else "")+pd.short,ICE if sel else (PALE if can_pay else DIM))
   var price=g.builder.cost_text(pd.cost) if not pd.has("parts") else ("Ready to build" if can_pay else "Tab: materials")
   txt(Vector2(sx+8,by+43),price,12,PALE if can_pay else ORANGE,mono)
  if g.builder.aim_dismantle:
   anchor_at(CENTER)
   var dname=g.builder.piece_def(g.builder.aim_dismantle.id).name
   var dtxt="RMB    Dismantle "+dname
   var dw=mono.get_string_size(dtxt,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+30
   rect(640-dw*.5,488,dw,32,PANEL)
   txt(Vector2(0,509),dtxt,15,ORANGE,mono,HORIZONTAL_ALIGNMENT_CENTER,1280)
 else:
  toolbar(g)
 anchor_at(CENTER)
 if g.scanner>0.:
  var srange=g.scan_range()
  var nearby=[]
  for n in g.world.nodes+g.food.plants:
   if n.taken: continue
   var d=g.pos.distance_to(n.root.position)
   if d<srange: nearby.append([d,n])
  nearby.sort_custom(func(a,b):return a[0]<b[0])
  var amounts=[0,0,0,0,0,0]
  var drawn=[]
  for row in nearby:
   var n=row[1]
   if amounts[n.type]>=2: continue
   var xy=projection(n.marker.global_position)
   if xy.x<87 or xy.x>1195 or xy.y<174 or xy.y>560: continue
   if drawn.any(func(pt):return abs(xy.y-pt.y)<29 and abs(xy.x-pt.x)<154): continue
   drawn.append(xy)
   amounts[n.type]+=1
   rect(xy.x-71,xy.y-37,142,25,PANEL)
   var tint=g.food.KINDS[n.type].tint if n.type>2 else g.TINT[g.NODE_TO_BAG[n.type]]
   label(xy.x-65,xy.y-19,["Alloy","Silk reed","Crystal","Capfruit","Emberroot","Coffee"][n.type]+"  %dm"%ceili(row[0]),Color(tint))
  var listed={}
  for row in cap.nearby(g,srange,true):
   var crop=row[1]
   if listed.get(crop.id,0)>=2: continue
   var xy=projection(g.to_global(crop.pos+Vector3.UP*.92))
   if xy.x<111 or xy.x>1169 or xy.y<220 or xy.y>560: continue
   if drawn.any(func(pt):return abs(xy.y-pt.y)<29 and abs(xy.x-pt.x)<202): continue
   listed[crop.id]=listed.get(crop.id,0)+1
   drawn.append(xy)
   rect(xy.x-98,xy.y-37,196,25,PANEL)
   var tint=Color(cap.Forage.COLOR[crop.id]) if cap.Forage.COLOR.has(crop.id) else ORANGE
   label(xy.x-90,xy.y-19,g.inventory.defs[crop.id].name+"  %dm"%ceili(row[0]),tint)
  anchor_at(TOP,1.2)
  rect(504,24,272,34,PANEL)
  label(521,46,"SCANNING   /   %d s   •   %d m"%[ceili(g.scanner),int(srange)])
 if g.trip.radio.listening>g.elapsed and g.trip.radio.bearing!="":
  anchor_at(TOP,1.0)
  var line="SOS   /   "+g.trip.radio.layout().BAND[g.trip.radio.received].to_upper()+"    "+g.trip.radio.bearing
  var heading=g.trip.radio.layout().bearing(Vector2(g.aim.x,g.aim.z)).to_upper()
  rect(498,109,284,48,PANEL)
  txt(Vector2(498,129),line,16,ORANGE,mono,HORIZONTAL_ALIGNMENT_CENTER,284)
  txt(Vector2(498,149),"FACING   "+heading,14,PALE,mono,HORIZONTAL_ALIGNMENT_CENTER,284)
 # Compass marker to nearest beacon, workbench, or foundation
 var anchor=g.builder.nearest_piece(g.pos,"core",999.)
 if not anchor: anchor=g.builder.nearest_piece(g.pos,"beacon",999.0)
 if not anchor: anchor=g.builder.nearest_piece(g.pos,"workbench",999.0)
 if not anchor: anchor=g.builder.nearest_piece(g.pos,"foundation",999.0)
 anchor_at(Vector2(1280,0))
 var tracking=g.rescue.draw_navigation(self)
 if anchor and not tracking:
  var diff=anchor.pos-g.pos
  var heading=atan2(g.aim.cross(Vector3.UP).dot(diff),g.aim.dot(diff))
  if diff.length()>5.5:
   var x=clampf(640+heading*310,compass_min()+55,compass_max()-55)
   rect(x-55,72,110,28,PANEL)
   label(x-47,91,("< " if heading<-.62 else "")+"BASE %dm"%ceili(diff.length())+(" >" if heading>.62 else ""))
 anchor_at(CENTER)
 draw_circle(Vector2(640,360),4,Color("082331"))
 draw_circle(Vector2(640,360),2.45,ICE if (g.container_target or g.target or g.harvest_target or (g.building and g.valid_site)) else PALE)
 if g.harvest_progress>0.01 and g.harvest_target:
  var bw2=200.
  rect(640-bw2*.5,388,bw2,10,Color("07151fdd"))
  rect(640-bw2*.5+2,390,(bw2-4)*clampf(g.harvest_progress,0.,1.),6,ORANGE if g.harvest_target.kind!="rock" else ICE)
 if g.prompt!="":
  var w=bold.get_string_size(g.prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+40
  anchor_at(CENTER,minf(1.04,1250./w))
  rect(640-w*.5,435,w,44,PANEL)
  center(464,g.prompt,19,ORANGE if g.building and not g.valid_site else ICE,bold)
 # Keep comms just above the toolbar, even when the ten slots grow taller.
 var carrying=g.rescue.stage==g.rescue.CARRYING and g.message_time>0
 anchor_at(DESIGN if carrying else Vector2(0,720),1.,-84.*maxf(0.,interface_scale-1.))
 if g.message_time>0:
  if g.building:
   var top=(192.+30.*(int(cap.concentration>.48 or cap.exposure>.015)+int(g.air.hud_line()!="")+int(g.combat.venom>0.)))*interface_scale
   anchor_at(Vector2(0,211),1.,maxf(0.,top-211.))
   panel(26,211,440,135)
   label(44,238,g.channel)
   draw_multiline_string(regular,Vector2(44,264),g.message,HORIZONTAL_ALIGNMENT_LEFT,403,17,4,PALE)
  elif carrying:
   comms(Vector2(579,510),g.channel,g.message,675)
  else: comms(Vector2(26,510),g.channel,g.message,675)
 elif not cold and g.weather.rain>.06 and not g.weather.dry and g.warmth<97.:
  rect(26,520 if g.building else 581,420,45,PANEL)
  label(44,548 if g.building else 609,"RAIN   /   A roof keeps your suit dry",ORANGE)
 elif cold and not g.shelter.sheltered and not g.shelter.warm_heater:
  rect(26,520 if g.building else 581,420,45,PANEL)
  label(44,548 if g.building else 609,"COLD   /   Seek shelter, heater, or wreck heat",ORANGE)

func clock(secs):
 return "%d:%02d"%[int(secs)/60,int(secs)%60]
func meal_slots(x,y):
 var f=game.food
 for i in f.SLOTS+1:
  var sx=x+i*106
  var drink=i==f.SLOTS
  var tone=ORANGE if drink else ICE
  var m=f.serving(i)
  rect(sx,y,103,38,PANEL)
  if m:
   var d=f.def(m.id)
   txt(Vector2(sx+8,y+16),d.short,12,tone,mono)
   txt(Vector2(sx+57,y+16),clock(ceili(m.left)),12,ORANGE if m.left<30. else PALE,mono)
   rect(sx+8,y+26,87,4,Color("294151"))
   rect(sx+8,y+26,87.*clampf(m.left/f.lasts(d),0.,1.),4,tone)
  else:
   txt(Vector2(sx+8,y+23),"DRINK" if drink else "FOOD %d"%(i+1),13,DIM,mono)
   rect(sx+8,y+29,87,2,Color(tone,.35))

const RESOURCES=["TIMBER","STONE","REED","ALLOY","CRYS","HIDE"]
func toolbar(g):
 var inv=g.inventory
 var held=g.combat.WEAPONS[g.combat.held].id
 var start=640.-(inv.hotbar.size()*68-5)*.5
 # Switch to narrower side columns when enlarged slots need the space.
 anchor_at(Vector2(0,720))
 var compact=interface_scale>1.
 var columns=2 if compact else 3
 var side_width=152 if compact else 263
 var margin=14 if compact else 26
 rect(margin,636,side_width,63,PANEL)
 for i in g.bag.size():
  var x=margin+6+i%columns*(73 if compact else 86)
  var y=(652 if compact else 659)+i/columns*(20 if compact else 27)
  txt(Vector2(x,y),RESOURCES[i],10 if compact else 11,DIM,mono)
  txt(Vector2(x+(36 if compact else 40),y),str(g.bag[i]),13 if compact else 14,Color(g.TINT[i]),bold,HORIZONTAL_ALIGNMENT_RIGHT,34 if compact else 39)
 anchor_at(DESIGN)
 var right=1280-margin-side_width
 var verb={"cutter":"Cut","grader":"Grade","canopy_bow":"Draw","sling":"Fire"}.get(held,"Hit")
 rect(right,636,side_width,63,PANEL)
 if compact:
  for i in 3:
   txt(Vector2(right+7,652+i*20),["LMB "+verb+"   E Use","TAB Pack   Q Scan","B Build    F Light"][i],13,PALE,mono)
 else:
  txt(Vector2(1003,659),"LMB "+verb+"   E Use   TAB Pack",14,PALE,mono)
  txt(Vector2(1003,685),"Q Scan   B Build   F Light",14,PALE,mono)
 if inv.weight>inv.max_kg():
  rect(right,603,side_width,28,PANEL)
  label(right+12,623,"HEAVY PACK" if compact else "HEAVY PACK   /   SLOWED",ORANGE)
 anchor_at(BOTTOM)
 for i in inv.hotbar.size():
  var id=inv.hotbar[i]
  var on=id==held or (id=="cutter_mk2" and held=="cutter" and g.has_gear(id))
  var x=start+i*68
  var r=Rect2(x,636,63,63)
  draw_rect(r,Color("123e44fa") if on else Color("071923ed"))
  draw_rect(r,ICE if on else Color("345260"),false,2. if on else 1.)
  if id!="":
   var p=Vector2(x+32,667)
   draw_item(self,id,offset_hud+p*factor,.93*factor)
   draw_set_transform(offset_hud,0,Vector2.ONE*factor)
   if not inv.has_item(id): rect(x+1,637,61,61,Color("051622aa"))
   if id in g.food.pantry:
    var quantity=g.food.pantry[id]
    txt(Vector2(x+4,694),str(quantity),14,PALE if quantity>0 else DIM,bold,HORIZONTAL_ALIGNMENT_RIGHT,54)
   if on: rect(x+14,696,35,3,ICE)
  txt(Vector2(x+6,652),inv.key_label(i),14,ICE if on else PALE,mono)

const ItemIcons=preload("res://item_icons.gd")
# Reuse the same item art at both the HUD and pack scales.
func draw_item(target,id,p,s):
 if ItemIcons.draw(target,id,p,56.*s): return
 if id in game.food.pantry:
  game.provisions.icon(id,p,s*1.17,target)
 else:
  var old=game.workbench.canvas
  game.workbench.canvas=target
  game.workbench.illustration(id,p,s*.58)
  game.workbench.canvas=old

func boss_bar(g):
 var b=g.strider
 if not b.engaged() or b.dist()>150.: return
 # Fit the boss bar between the two upper panels, below the compass.
 var bar_scale=minf(interface_scale,(1280.-760.*interface_scale)/420.)
 anchor_at(TOP,bar_scale,112.*(minf(interface_scale,1.2)-bar_scale))
 panel(430,112,420,37,ORANGE)
 var word=b.attack_label()
 var warning=b.state in ["charge_up","charge","stomp_up","kick_up","kick"]
 label(444,130,"THE STRIDER   /   "+("LAST STAND" if b.furious else ["FIRST WIND","SECOND WIND","THIRD WIND"][b.round_()]) if not b.low() else "THE STRIDER")
 txt(Vector2(690,130),word,13,Color("ff9272") if warning else ORANGE,mono,HORIZONTAL_ALIGNMENT_RIGHT,146)
 rect(444,137,392,5,Color("294151"))
 var fill=b.cut if b.state=="down" and not b.relay else (b.hp/b.HEALTH if b.state=="down" else b.wind/100.)
 rect(444,137,392*clampf(fill,0.,1.),5,(ORANGE if not b.relay else Color("ff6f61")) if b.state=="down" else (ORANGE if b.furious else ICE))
 # A gap in the bar where each round ends
 if b.state!="down":
  for i in 2: rect(443.+392.*b.ROUNDS[i].ends/100.,136,3,7,Color("07151f"))
 anchor_at(CENTER)
 if warning: threat(g,b.p,b.state in ["charge","kick"] or b.t<=b.LOCK)
const VENOM=Color("c6e04f")
var veil
# Its skirt over your eyes, its threads hanging in front of them, and what to do about it
func smothered(g):
 var a=g.creatures.life.drape.dark
 if a<=0.: return
 var t=g.world.world_time
 draw_set_transform((get_viewport_rect().size-DESIGN*base_scale)*.5,0,Vector2.ONE*base_scale)
 rect(-1000,-1000,3280,2720,Color(.09,.012,.01,.60*a))
 if not veil:
  var shade=Gradient.new()
  shade.offsets=PackedFloat32Array([0.,.45,1.])
  shade.colors=PackedColorArray([Color(.05,.006,.006,0.),Color(.05,.006,.006,.42),Color(.05,.006,.006,.97)])
  veil=GradientTexture2D.new()
  veil.gradient=shade
  veil.fill=GradientTexture2D.FILL_RADIAL
  veil.fill_from=Vector2(.5,.5)
  veil.fill_to=Vector2(1.,.5)
  veil.width=256
  veil.height=256
 var whole=get_viewport_rect().size/base_scale
 draw_texture_rect(veil,Rect2(DESIGN*.5-whole*.62,whole*1.24),false,Color(1,1,1,a))
 for i in 13:
  var x=40.+i*100.+34.*sin(i*4.1)
  var last=Vector2(x,-60)
  var long=(300.+170.*sin(i*2.7+1.))*(.35+.65*a)
  for k in range(1,9):
   var p=Vector2(x+sin(t*7.+i*1.9+k*.55)*3.2*k,-60.+long*k/8.)
   draw_line(last,p,Color(.86,.42,.10,.8*a),5.-k*.35,true)
   last=p
  draw_circle(last,11.+3.*sin(i*3.3),Color(.95,.52,.13,.85*a))
  draw_circle(last+Vector2(-3,-4),3.5,Color(1.,.86,.55,.85*a))
 anchor_at(CENTER)
 var left=g.creatures.life.drape.pulls_left()
 if left<=0: return
 rect(490,386,300,58,PANEL)
 center(412,"SPACE    Tear it off",19,PALE,bold)
 for i in g.creatures.life.Drape.PULLS: rect(568+i*50,426,44,6,Color("294151") if i>=g.creatures.life.Drape.PULLS-left else VENOM)
func creature_bars(g):
 smothered(g)
 boss_bar(g)
 if g.strider.working:
  rect(560,388,160,10,PANEL)
  rect(562,390,156*clampf(g.strider.work_left if g.strider.relay else g.strider.cut,0.,1.),6,ORANGE)
 if g.combat.flash>0.:
  var a=g.combat.flash*.42
  draw_set_transform((get_viewport_rect().size-DESIGN*base_scale)*.5,0,Vector2.ONE*base_scale)
  for r in [[-1000,-1000,3280,1034],[-1000,686,3280,1034],[-1000,-1000,1034,2720],[1246,-1000,1034,2720]]: rect(r[0],r[1],r[2],r[3],Color(1.,.25,.18,a))
  anchor_at(CENTER)
 if g.creatures.working and is_instance_valid(g.carcass):
  rect(560,388,160,10,PANEL)
  rect(562,390,156*clampf(g.carcass.work,0.,1.),6,ORANGE)
 if g.combat.blocking:
  draw_arc(Vector2(640,360),26,-PI*.85,-PI*.15,24,ICE if g.stamina>=g.combat.block_cost() else ORANGE,3.,true)
 if g.combat.held==g.combat.BOW and not g.building and not g.creatures.working and not g.strider.working:
  var ammo=g.combat.arrows()
  var kind=g.combat.Gear.ARROWS[g.inventory.arrow_type()].label.to_upper()
  rect(578,384,124,25,PANEL)
  txt(Vector2(578,401),"%s  ×%d"%[kind,ammo],13,PALE if ammo else ORANGE,mono,HORIZONTAL_ALIGNMENT_CENTER,124)
  if g.combat.drawing:
   rect(578,407,124*g.combat.tension,3,ICE if g.combat.tension>=1. else ORANGE)
 if g.combat.mark>0.:
  var tick=Color(ORANGE if g.combat.mark_big else PALE,g.combat.mark)
  var far=17. if g.combat.mark_big else 13.
  for s in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]: draw_line(Vector2(640,360)+s*7.,Vector2(640,360)+s*far,tick,3. if g.combat.mark_big else 2.,true)
 for c in g.creatures.all:
  if c.state in ["dead","gone"]: continue
  var d=c.position.distance_to(g.pos)
  if c.kind=="grimmaw" and not c.pet and c.state in ["crouch","lunge"] and d<14.: threat(g,c.position,c.state=="lunge" or c.t<=g.creatures.FLARE)
  if c.kind=="cinderling" and c.state in ["flare","leap"] and d<14.: threat(g,c.position,c.state=="leap" or c.t<.25)
  if c.kind=="shardback" and not c.pet and c.state in ["curl","roll"] and d<14.: threat(g,c.position,c.state=="roll")
  if c.kind=="ambermaw" and not c.pet and c.state in ["scrape","charge","swipe"] and d<18.: threat(g,c.position,c.state=="charge" or c.t<.3)
  if c.kind=="hushcap" and c.state in ["draw","sweep","lift"] and d<8.: threat(g,c.position,c.state=="sweep" or c.t<.3)
  # From straight overhead, wherever you are looking
  if c.kind=="drape" and c.state in ["rustle","drop"] and d<7.:
   draw_arc(Vector2(640,360),118,-PI*.5-.5,-PI*.5+.5,24,Color("ff3626") if c.state=="drop" else ORANGE,9. if c.state=="drop" else 5.,true)
   draw_colored_polygon(PackedVector2Array([Vector2(640,262),Vector2(622,238),Vector2(658,238)]),Color("ff3626") if c.state=="drop" else ORANGE)
  # Up there it is one more strand, and on you it is all there is
  if c.kind=="drape" and c.state in ["hang","rustle","wrap"]: continue
  # A stump has no health bar
  if c.kind=="hushcap" and c.state in g.creatures.life.Hush.HIDDEN: continue
  if d>(8. if c.pet else 22.) or (c.kind=="shardback" and c.state=="sleep" and not c.pet) or c.state=="roost": continue
  var xy=projection(c.global_position+Vector3.UP*{"grimmaw":1.75,"shardback":.95,"lanternback":2.95,"cinderling":1.2,"ambermaw":2.75,"hushcap":5.35,"drape":.8+c.high-c.position.y}.get(c.kind,2.15))
  # Close to something that tall its head is off the top of the screen, so the bar waits just inside it
  if c.kind=="hushcap": xy.y=maxf(xy.y,64.)
  if xy.x<60 or xy.x>1220 or xy.y<20 or xy.y>620: continue
  if c.pet:
   txt(xy-Vector2(100,0),g.creatures.pets.title(c),14,ICE,bold,HORIZONTAL_ALIGNMENT_CENTER,200)
   if c.stays: txt(xy-Vector2(100,-15),"STAYING",12,DIM,mono,HORIZONTAL_ALIGNMENT_CENTER,200)
   continue
  if not g.creatures.can_reach(c,g.pos): continue
  rect(xy.x-37,xy.y,74,13,Color("07151fcc"))
  rect(xy.x-35,xy.y+2,70.*clampf(c.hp/c.max_hp,0.,1.),4,Color("ff6f61"))
  # An Ambermaw's second bar is the resin it has left
  if c.kind!="drape": rect(xy.x-35,xy.y+8,70.*clampf(c.wind/100.,0.,1.),3,Color("ffe9a0") if c.kind=="ambermaw" else ICE)
  if c.state=="stagger": txt(xy-Vector2(100,6),{"shardback":"ON ITS BACK","cinderling":"FLAT OUT","ambermaw":"STUNNED","hushcap":"OPEN","drape":"HELPLESS"}.get(c.kind,"STAGGERED"),14,ICE,bold,HORIZONTAL_ALIGNMENT_CENTER,200)
  elif c.state=="winded": txt(xy-Vector2(100,6),"WINDED",14,ORANGE,bold,HORIZONTAL_ALIGNMENT_CENTER,200)
  elif c.state in ["crouch","curl","flare","kick","scrape","swipe","draw","lift"]:
   # The Capwood is as red as the warning, so it gets a plate behind it
   rect(xy.x-13,xy.y-30,26,28,Color("07151fe0"))
   txt(xy-Vector2(100,7),"!",26,Color("ff6f61"),bold,HORIZONTAL_ALIGNMENT_CENTER,200)
# Something out of view is about to lunge: an arc on the side it is coming from
func threat(g,at,hot):
 var to=at-g.pos
 to.y=0.
 to=to.normalized()
 var ahead=g.aim.dot(to)
 if ahead>.6: return
 var a=atan2(g.aim.cross(Vector3.UP).dot(to),ahead)-PI*.5
 var tone=Color("ff3626") if hot else ORANGE
 draw_arc(Vector2(640,360),118,a-.38,a+.38,20,tone,9. if hot else 5.,true)
 var tip=Vector2(640,360)+Vector2.from_angle(a)*140.
 var side=Vector2.from_angle(a+PI*.5)*13.
 draw_colored_polygon(PackedVector2Array([tip,Vector2(640,360)+Vector2.from_angle(a)*126.+side,Vector2(640,360)+Vector2.from_angle(a)*126.-side]),tone)
func name_screen(g):
 rect(-1000,-1000,3280,2720,Color("030d198c"))
 panel(350,232,580,220)
 label(384,274,"SURVEY AMENDMENT   /   "+(g.creatures.pets.meeting.kind if g.creatures.pets.meeting else "grimmaw").to_upper()+", ONE")
 txt(Vector2(382,318),"It isn’t leaving. What’s its name?",30,PALE,bold)
 rect(384,346,512,50,Color("0d2738f0"))
 var cursor="_" if fmod(Time.get_ticks_msec()/1000.,1.)<.6 else ""
 txt(Vector2(400,381),g.creatures.naming+cursor,26,ICE,bold)
 label(384,430,"Type a name, then ENTER",DIM)
