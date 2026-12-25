extends Control
var game
var regular=SystemFont.new()
var bold=SystemFont.new()
var mono=SystemFont.new()
const ICE=Color("7fffe4")
const PALE=Color("e4f0f3")
const DIM=Color("acc1cc")
const PANEL=Color("07151fea")
const ORANGE=Color("ffae68")
const SIGNAL=[
 ["UNIDENTIFIED   /   DISTRESS BAND","Anyone receiving? Nine survivors. Our hull is open. We have six hours of heat. Please tell us you have a ship."],
 ["YOU   /   HUMAN","I’ve got a roof and a working heater. Send coordinates. I’ll build a bigger roof."],
 ["MARA   /   SHIP AI","The survey says a human cannot survive here. You’ve been awake ten minutes and you’re starting a subdivision."]]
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
func projection(p):
 if game.cam.is_position_behind(p): return Vector2(-1000,-1000)
 return (game.cam.unproject_position(p)-offset_hud)/factor
var factor=1.
var offset_hud=Vector2.ZERO
func _draw():
 if not game: return
 var g=game
 if g.mode in ["menu","pause"]: return
 var size_px=get_viewport_rect().size
 factor=min(size_px.x/1280.,size_px.y/720.)
 offset_hud=(size_px-Vector2(1280,720)*factor)*.5
 draw_set_transform(offset_hud,0,Vector2.ONE*factor)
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
 if g.mode=="bench":
  rect(-1000,-1000,3280,2720,Color("030d19cc"))
  panel(260,22,760,540)
  label(296,64,"WORKBENCH   /   FABRICATION")
  txt(Vector2(294,114),"Field Gear & Upgrades",34,PALE,bold)
  # Resource strip inside bench
  var sres=["TIMBER","STONE","REED","ALLOY","CRYS","HIDE"]
  for i in 6:
   var rx=294+i*116
   txt(Vector2(rx,146),sres[i]+" "+str(g.bag[i]),13,Color(g.TINT[i]),mono)
  for i in g.RECIPES.size():
   var r=g.RECIPES[i]
   var ry=168+i*g.BENCH_ROW
   var sel=(i==g.bench_sel)
   var owned=g.has_gear(r.id)
   var ok=g.can_craft(r)
   rect(290,ry,700,52,Color("0f2d40f0") if sel else Color("091b27d8"))
   rect(290,ry,4,52,ICE if sel else (Color("56c88a") if owned else (Color("486372") if ok else Color("7a352f"))))
   txt(Vector2(308,ry+22),str(i+1)+"   "+r.name,18,ICE if sel else PALE,bold)
   txt(Vector2(334,ry+42),r.desc,14,DIM)
   var status="CRAFTED" if owned else g.builder.cost_text(r.cost)
   var scol=Color("74f2a8") if owned else (ICE if ok else ORANGE)
   txt(Vector2(740,ry+32),status,14,scol,mono,HORIZONTAL_ALIGNMENT_RIGHT,232)
  label(294,546,"W/S or 1-6 Select   •   ENTER / Click Craft   •   ESC / E Close",PALE)
  if g.message_time>0: comms(Vector2(260,580),g.channel,g.message,760)
  return
 if g.mode=="contact":
  rect(0,0,1280,720,Color("0710214c"))
  comms(Vector2(265,448),SIGNAL[g.page][0],SIGNAL[g.page][1],750)
  rect(446,578,388,50,PANEL)
  center(613,"ENTER    "+("Keep building" if g.page==2 else "Continue"),21,ICE,bold)
  return
 if g.mode=="pack" or g.mode=="cook":
  food_screen(g)
  return
 if g.mode=="name":
  name_screen(g)
  return
 creature_bars(g)
 var cold=g.day<.44
 panel(26,24,315,118)
 label(44,49,"DAY %02d   /   KHEPRI IX"%(1+int(g.elapsed/360.)))
 var t=fmod(g.elapsed,360.)
 label(44,75,("DARK   /   %ds to dawn"%ceili(360.-t) if cold else ("Dawn breaking" if t>270 else "%ds to sunset"%maxi(0,ceili(225.-t)))),ORANGE)
 for i in 3:
  var yy=96+i*19
  label(44,yy,["HEALTH","HEAT","STAMINA"][i],DIM)
  # Health and stamina bars get longer when you are well fed (150 and 160 are the most food can give)
  var full=196.*[g.combat.max_health()/150.,1.,g.food.max_stamina()/160.][i]
  rect(125,yy-9,full,7,Color("294151"))
  rect(125,yy-9,full*clampf([g.combat.health/g.combat.max_health(),g.warmth/100.,g.stamina/g.food.max_stamina()][i],0.,1.),7,[Color("ff6f61"),ORANGE,ICE][i])
 meal_slots(26,148)
 panel(909,24,346,130)
 var env_tag="SHELTERED" if g.shelter.sheltered else ("ROOF ONLY" if g.shelter.roof else "OUTSIDE")
 if g.shelter.warm_heater: env_tag+="  •  WARM"
 label(928,49,"FIELD LOG   /   "+env_tag,ICE if g.shelter.sheltered else (ORANGE if cold else PALE))
 var has_beacon=g.builder.count_of("beacon")>0
 var has_bench=g.builder.count_of("workbench")>0
 var task="Harvest & build shelter"
 var step="LMB trees/rocks, B to build (Tab=Stations)"
 if g.heard:
  task="First contact established"
  step="Craft gear at Workbench or expand base"
 elif has_beacon:
  task="Answer the signal"
  step="Press E at your Distress Beacon"
 elif has_bench:
  task="Craft gear & power beacon"
  step="E at Workbench, build Heater & Beacon"
 elif g.builder.pieces.size()>0:
  task="Build a Workbench & roof"
  step="Press B then Tab for Stations"
 txt(Vector2(927,82),task,22,PALE,bold)
 txt(Vector2(928,109),step,15,PALE)
 var prog=0
 if g.builder.pieces.size()>0: prog+=1
 if has_bench: prog+=1
 if has_beacon: prog+=1
 if g.heard: prog+=1
 for i in 4:
  rect(929+i*78,127,72,4,ICE if i<prog else Color("405764"))
 # 6 Resource counters
 var short_res=["TIMBER","STONE","REED","ALLOY","CRYS","HIDE"]
 for i in 6:
  var x=26+i*104
  var ry=585 if g.building else 647
  panel(x,ry,98,44,Color(g.TINT[i]))
  txt(Vector2(x+8,ry+27),short_res[i],12,PALE,mono)
  txt(Vector2(x+66,ry+29),str(g.bag[i]),19,Color(g.TINT[i]),bold)
 if g.building:
  # Category tabs
  var tab_x=664
  for c in g.builder.CAT_NAMES.size():
   var act=(c==g.builder.active_cat)
   rect(tab_x+c*138,588,132,34,Color("0f2d40f0") if act else PANEL)
   rect(tab_x+c*138,588,132,3,ICE if act else Color("486372"))
   txt(Vector2(tab_x+c*138+12,610),g.builder.CAT_NAMES[c],14,ICE if act else DIM,mono)
  rect(948,588,307,34,PANEL)
  txt(Vector2(960,610),"TAB Cat  •  R/Wheel Rot  •  RMB Del",13,PALE,mono)
  # Active category piece bar
  var idxs=g.builder.cat_indices()
  var bx=26
  var by=642
  var bw=148
  var gap=6
  for slot in idxs.size():
   var pi=idxs[slot]
   var pd=g.builder.PIECES[pi]
   var sx=bx+slot*(bw+gap)
   var sel=(pi==g.builder.selected)
   var can_pay=true
   for k in 6:
    if g.bag[k]<pd.cost[k]: can_pay=false
   rect(sx,by,bw,56,Color("0d2738f0") if sel else PANEL)
   rect(sx,by,bw,3,ICE if sel else (Color("486372") if can_pay else Color("8a3b32")))
   label(sx+8,by+21,str(slot+1)+"  "+pd.short,ICE if sel else (PALE if can_pay else DIM))
   txt(Vector2(sx+8,by+43),g.builder.cost_text(pd.cost),12,PALE if can_pay else ORANGE,mono)
  if g.builder.aim_dismantle:
   var dname=g.builder.piece_def(g.builder.aim_dismantle.id).name
   var dtxt="RMB    Dismantle "+dname
   var dw=mono.get_string_size(dtxt,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+30
   rect(640-dw*.5,488,dw,32,PANEL)
   txt(Vector2(0,509),dtxt,15,ORANGE,mono,HORIZONTAL_ALIGNMENT_CENTER,1280)
 else:
  weapon_chips(g)
  rect(660,652,595,39,PANEL)
  txt(Vector2(669,676),"LMB Harvest  E Use  TAB Food  Q Scan  B Build  F Light  ESC Menu",14,PALE,mono)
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
  rect(504,24,272,34,PANEL)
  label(521,46,"SCANNING   /   %d s   •   %d m"%[ceili(g.scanner),int(srange)])
 # Compass marker to nearest beacon, workbench, or foundation
 var anchor=g.builder.nearest_piece(g.pos,"beacon",999.0)
 if not anchor: anchor=g.builder.nearest_piece(g.pos,"workbench",999.0)
 if not anchor: anchor=g.builder.nearest_piece(g.pos,"foundation",999.0)
 if anchor:
  var diff=anchor.pos-g.pos
  var heading=atan2(g.aim.cross(Vector3.UP).dot(diff),g.aim.dot(diff))
  if diff.length()>5.5:
   var x=clamp(640+heading*310,410,846)
   rect(x-55,72,110,28,PANEL)
   label(x-47,91,("< " if heading<-.62 else "")+"BASE %dm"%ceili(diff.length())+(" >" if heading>.62 else ""))
 draw_circle(Vector2(640,360),4,Color("082331"))
 draw_circle(Vector2(640,360),2.45,ICE if (g.target or g.harvest_target or (g.building and g.valid_site)) else PALE)
 if g.harvest_progress>0.01 and g.harvest_target:
  var bw2=200.
  rect(640-bw2*.5,388,bw2,10,Color("07151fdd"))
  rect(640-bw2*.5+2,390,(bw2-4)*clampf(g.harvest_progress,0.,1.),6,ORANGE if g.harvest_target.kind=="tree" else ICE)
 if g.prompt!="":
  var w=bold.get_string_size(g.prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+40
  rect(640-w*.5,435,w,44,PANEL)
  center(464,g.prompt,19,ORANGE if g.building and not g.valid_site else ICE,bold)
 var msg_y=450 if g.building else 510
 if g.message_time>0: comms(Vector2(26,msg_y),g.channel,g.message,675)
 elif cold and not g.shelter.sheltered and not g.shelter.warm_heater:
  rect(26,520 if g.building else 581,420,45,PANEL)
  label(44,548 if g.building else 609,"COLD   /   Seek shelter, heater, or wreck heat",ORANGE)

func clock(secs):
 return "%d:%02d"%[int(secs)/60,int(secs)%60]
func meal_slots(x,y):
 var f=game.food
 for i in f.SLOTS:
  var sx=x+i*106
  rect(sx,y,103,38,PANEL)
  if i<f.active.size():
   var m=f.active[i]
   var d=f.def(m.id)
   txt(Vector2(sx+8,y+16),d.short,12,PALE,mono)
   txt(Vector2(sx+60,y+16),clock(m.left),12,ORANGE if m.left<30. else DIM,mono)
   rect(sx+8,y+26,87,4,Color("294151"))
   rect(sx+8,y+26,87.*clampf(m.left/d.secs,0.,1.),4,ICE)
  else: txt(Vector2(sx+8,y+24),"NO MEAL",12,Color("6f8592"),mono)
 if f.coffee_left>0.:
  rect(x,y+42,103,24,PANEL)
  txt(Vector2(x+8,y+59),"COFFEE "+clock(f.coffee_left),12,ORANGE,mono)
func food_screen(g):
 var f=g.food
 var cooking=g.mode=="cook"
 var rows=f.cooked() if cooking else f.FOODS
 rect(-1000,-1000,3280,2720,Color("030d19a6"))
 var top=120 if cooking else 18
 var rh=46 if cooking else 40
 panel(250,top,780,100+rows.size()*rh)
 txt(Vector2(282,top+50),"Cook at the heater" if cooking else "Your pack",32,PALE,bold)
 label(700,top+46,"%s    TAB Close"%("1-%d Cook"%rows.size() if cooking else "1-0 Eat"),DIM)
 for i in rows.size():
  var d=rows[i]
  var y=top+76+i*rh
  var ok=f.can_cook(d) if cooking else f.pantry[d.id]>0
  rect(270,y,740,rh-5,Color("0d2738f0") if ok else Color("0a1a26c0"))
  label(284,y+26,str((i+1)%10),ICE if ok else DIM)
  txt(Vector2(312,y+27),d.name,18,PALE if ok else DIM,bold)
  if cooking:
   txt(Vector2(480,y+17),f.need_text(d),14,ICE if ok else ORANGE)
   txt(Vector2(480,y+35),f.effect_text(d),13,DIM)
   label(930,y+26,"HAVE %d"%f.pantry[d.id],DIM)
  else:
   txt(Vector2(490,y+27),f.effect_text(d),15,PALE if ok else DIM)
   label(955,y+26,"x%d"%f.pantry[d.id],ICE if ok else DIM)
 if cooking:
  label(282,top+122+rows.size()*rh,"IN PACK    Capfruit %d    Reed heart %d    Emberroot %d    Haunch %d"%[f.pantry.capfruit,f.pantry.reed_heart,f.pantry.emberroot,f.pantry.haunch])
 else:
  meal_slots(250,top+106+rows.size()*rh)
  label(620,top+130+rows.size()*rh,"CARRYING    Haunch %d"%f.pantry.haunch,DIM)
 if g.message_time>0.: comms(Vector2(295,580 if cooking else 598),g.channel,g.message,690)

func weapon_chips(g):
 for i in 3:
  var has=g.combat.has(g.combat.WEAPONS[i].id)
  var on=g.combat.held==i
  var x=946+i*104
  rect(x,610,101,34,Color("0d2738f0") if on else PANEL)
  rect(x,610,101,3,ICE if on else Color("405764"))
  txt(Vector2(x+9,632),"%d %s"%[i+1,g.combat.WEAPONS[i].name.to_upper()],13,(ICE if on else PALE) if has else Color("5c707c"),mono)
func creature_bars(g):
 if g.combat.flash>0.:
  var a=g.combat.flash*.42
  for r in [[-1000,-1000,3280,1034],[-1000,686,3280,1034],[-1000,-1000,1034,2720],[1246,-1000,1034,2720]]: rect(r[0],r[1],r[2],r[3],Color(1.,.25,.18,a))
 if g.combat.blocking:
  draw_arc(Vector2(640,360),26,-PI*.85,-PI*.15,24,ICE if g.stamina>=g.combat.BLOCK_COST else ORANGE,3.,true)
 for c in g.creatures.all:
  if c.state in ["dead","gone"]: continue
  var d=c.position.distance_to(g.pos)
  if d>(8. if c.pet else 22.): continue
  var xy=projection(c.position+Vector3.UP*(1.75 if c.kind=="grimmaw" else 2.15))
  if xy.x<60 or xy.x>1220 or xy.y<20 or xy.y>620: continue
  if c.pet:
   txt(xy-Vector2(100,0),g.creatures.pet_name,14,ICE,bold,HORIZONTAL_ALIGNMENT_CENTER,200)
   continue
  if not g.creatures.can_reach(c,g.pos): continue
  rect(xy.x-37,xy.y,74,13,Color("07151fcc"))
  rect(xy.x-35,xy.y+2,70.*clampf(c.hp/c.max_hp,0.,1.),4,Color("ff6f61"))
  rect(xy.x-35,xy.y+8,70.*clampf(c.wind/100.,0.,1.),3,ICE)
  if c.state=="winded": txt(xy-Vector2(100,6),"WINDED",14,ORANGE,bold,HORIZONTAL_ALIGNMENT_CENTER,200)
  elif c.state=="crouch": txt(xy-Vector2(100,6),"!",26,Color("ff6f61"),bold,HORIZONTAL_ALIGNMENT_CENTER,200)
func name_screen(g):
 rect(-1000,-1000,3280,2720,Color("030d198c"))
 panel(350,232,580,220)
 label(384,274,"SURVEY AMENDMENT   /   GRIMMAW, ONE")
 txt(Vector2(382,318),"It isn’t leaving. What’s its name?",30,PALE,bold)
 rect(384,346,512,50,Color("0d2738f0"))
 var cursor="_" if fmod(Time.get_ticks_msec()/1000.,1.)<.6 else ""
 txt(Vector2(400,381),g.creatures.naming+cursor,26,ICE,bold)
 label(384,430,"Type a name, then ENTER",DIM)
