extends Control
var game:
 set(value):
  game=value
  gauges.setup(value)
  minimap.setup(value)
var gauges=preload("res://gauges.gd").new()
var minimap=preload("res://minimap.gd").new()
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
 for screen in [game.pack,game.provisions,game.catalog,game.workbench,game.forge,game.kiln]:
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

# Pin a group to a corner or edge of the whole screen, whatever its shape. One unit is one pixel
# on a 1080 line screen at the smallest interface size.
func unit(): return base_scale*interface_scale/1.05
func corner(x,y,shift=Vector2.ZERO):
 factor=unit()
 offset_hud=get_viewport_rect().size*Vector2(x,y)+shift*factor
 draw_set_transform(offset_hud,0,Vector2.ONE*factor)
# How wide the screen is in those units
func span(): return get_viewport_rect().size.x/unit()

# Words with nothing behind them have to be readable over snow and over a night sky
func outlined(p,s,px=20,color=PALE,font=null,align=HORIZONTAL_ALIGNMENT_LEFT,width=-1):
 var f=font if font else regular
 draw_string_outline(f,p,s,align,width,px,maxi(4,roundi(px*.24)),Color(.012,.05,.075,.8*color.a))
 draw_string(f,p,s,align,width,px,color)
# Three pips for the level of something you own, lit from the left
func pips(target,id,p,s=1.):
 var inv=game.inventory
 if not inv.Gear.LEVELS.has(id): return
 for i in inv.Gear.TOP:
  var at=p+Vector2((i-(inv.Gear.TOP-1)*.5)*9.*s,0)
  var lit=i<inv.level(id)
  target.draw_circle(at,3.9*s,Color("04121acc"),true,-1,true)
  target.draw_circle(at,2.7*s,Color("ffcf7d") if lit else Color("4b6470"),true,-1,true)

func item(id,p,s):
 draw_item(self,id,offset_hud+p*factor,s*factor)
 draw_set_transform(offset_hud,0,Vector2.ONE*factor)

# The building bar sits on the bottom edge, and this is how much of it there is above that
func below(): return maxf(0.,(get_viewport_rect().size.y/base_scale-DESIGN.y)*.5)
func build_height(): return 135.*minf(interface_scale,1.025)*base_scale/unit()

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
 var cap=g.world.wilds.cap
 if g.combat.flash>0. or g.strider.engaged(): minimap.fighting=g.elapsed+6.
 minimap.draw(self)
 gauges.draw(self)
 if g.building:
  anchor_at(BOTTOM,1.025,below())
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
  anchor_at(BOTTOM,1.025,below())
  rect(660,585,595,44,PANEL)
  rect(660,585,156,44,ICE)
  txt(Vector2(674,613),g.bindings.label("pack")+"   Catalog",18,Color("071c25"),bold)
  txt(Vector2(831,612),"{rotate} / Wheel  Rotate    {free}  Free    {remove}  Remove".format(g.bindings.labels),14,PALE,mono)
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
   label(sx+8,by+21,(g.bindings.slot(slot)+"  " if slot<9 else "")+pd.short,ICE if sel else (PALE if can_pay else DIM))
   var price=g.builder.cost_text(pd.cost) if not pd.has("parts") else ("Ready to build" if can_pay else g.bindings.label("pack")+" materials")
   txt(Vector2(sx+8,by+43),price,12,PALE if can_pay else ORANGE,mono)
  if g.builder.aim_dismantle:
   anchor_at(CENTER)
   var dname=g.builder.piece_def(g.builder.aim_dismantle.id).name
   var dtxt=g.bindings.label("remove")+"    Dismantle "+dname
   var dw=mono.get_string_size(dtxt,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+30
   rect(640-dw*.5,488,dw,32,PANEL)
   txt(Vector2(0,509),dtxt,15,ORANGE,mono,HORIZONTAL_ALIGNMENT_CENTER,1280)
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
   var tint=g.food.KINDS[n.type].tint if n.type>2 else g.TINT[g.NODE_TO_BAG[n.type]]
   outlined(Vector2(xy.x-100,xy.y-19),["Alloy","Silk reed","Crystal","Capfruit","Emberroot","Coffee"][n.type]+"  %d m"%ceili(row[0]),16,Color(tint),bold,HORIZONTAL_ALIGNMENT_CENTER,200)
  var listed={}
  for row in cap.nearby(g,srange,true):
   var crop=row[1]
   if listed.get(crop.id,0)>=2: continue
   var xy=projection(g.to_global(crop.pos+Vector3.UP*.92))
   if xy.x<111 or xy.x>1169 or xy.y<220 or xy.y>560: continue
   if drawn.any(func(pt):return abs(xy.y-pt.y)<29 and abs(xy.x-pt.x)<202): continue
   listed[crop.id]=listed.get(crop.id,0)+1
   drawn.append(xy)
   var tint=Color(cap.Forage.COLOR[crop.id]) if cap.Forage.COLOR.has(crop.id) else ORANGE
   outlined(Vector2(xy.x-120,xy.y-19),g.inventory.defs[crop.id].name+"  %d m"%ceili(row[0]),16,tint,bold,HORIZONTAL_ALIGNMENT_CENTER,240)
 g.rescue.draw_navigation(self)
 anchor_at(CENTER)
 draw_circle(Vector2(640,360),4,Color("082331"))
 draw_circle(Vector2(640,360),2.45,ICE if (g.container_target or g.target or g.harvest_target or (g.building and g.valid_site)) else PALE)
 if g.harvest_progress>0.01 and g.harvest_target:
  var bw2=200.
  rect(640-bw2*.5,388,bw2,10,Color("07151fdd"))
  rect(640-bw2*.5+2,390,(bw2-4)*clampf(g.harvest_progress,0.,1.),6,ORANGE if g.harvest_target.kind!="rock" else ICE)
 if g.prompt!="":
  var instruction=g.bindings.target(g.prompt)
  var w=bold.get_string_size(instruction,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+40
  anchor_at(CENTER,minf(1.04,1250./w))
  outlined(Vector2(0,464),instruction,19,ORANGE if g.building and not g.valid_site else ICE,bold,HORIZONTAL_ALIGNMENT_CENTER,1280)

# What to do next, for the goal under the map: [the thing, the how of it]
func objective():
 var g=game
 var mission=g.rescue.objective()
 if not mission.is_empty(): return mission
 if g.builder.count_of("beacon")>0: return ["Answer the signal","Press E at your Distress Beacon"]
 if g.builder.count_of("workbench")>0: return ["Craft gear & power beacon","E at Workbench, build Heater & Beacon"]
 if g.builder.pieces.size()>0: return ["Build a Workbench & roof","B to build, then Tab and Stations"]
 return ["Harvest & build shelter","Harvest with LMB, then B to build"]

func clock(secs):
 return "%d:%02d"%[int(secs)/60,int(secs)%60]
const RESOURCES=["TIMBER","STONE","REED","ALLOY","CRYS","HIDE"]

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
 # Clear of the map, whatever size that is
 var bar_scale=minf(interface_scale,(1280.-2.*280.*interface_scale/1.05)/420.)
 anchor_at(TOP,bar_scale,-below()-(88.*bar_scale))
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
 center(412,game.bindings.label("jump")+"    Tear it off",19,PALE,bold)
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
 if g.combat.held==g.combat.BOLT_THROWER and not g.building and not g.creatures.working and not g.strider.working:
  var ammo=g.combat.arrows()
  var ready=g.combat.wind<=0. and ammo>0
  rect(578,384,124,25,PANEL)
  txt(Vector2(578,401),("LOADED  ×%d" if ready else "BOLTS  ×%d")%ammo,13,PALE if ammo else ORANGE,mono,HORIZONTAL_ALIGNMENT_CENTER,124)
  if g.combat.wind>0.: rect(578,407,124*(1.-g.combat.wind/g.combat.Thrower.LOAD),3,ORANGE)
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
  if c.kind=="sicklefin" and c.state in ["shiver","lunge","bite"] and d<16.: threat(g,c.position,c.state=="lunge" or c.t<.3)
  # Out of the sun, which is the one place you weren’t looking
  if c.kind=="glarewing" and c.state in ["poise","stoop"] and d<60.: threat(g,c.position,c.state=="stoop")
  # From straight overhead, wherever you are looking
  if c.kind=="drape" and c.state in ["rustle","drop"] and d<7.:
   draw_arc(Vector2(640,360),118,-PI*.5-.5,-PI*.5+.5,24,Color("ff3626") if c.state=="drop" else ORANGE,9. if c.state=="drop" else 5.,true)
   draw_colored_polygon(PackedVector2Array([Vector2(640,262),Vector2(622,238),Vector2(658,238)]),Color("ff3626") if c.state=="drop" else ORANGE)
  # Up there it is one more strand, and on you it is all there is
  if c.kind=="drape" and c.state in ["hang","rustle","wrap"]: continue
  # A stump has no health bar
  if c.kind=="hushcap" and c.state in g.creatures.life.Hush.HIDDEN: continue
  # Nor has a sail
  if c.kind=="sicklefin" and c.state in ["lurk","swim","leave"]: continue
  if d>(8. if c.pet else 40. if c.kind=="glarewing" else 22.) or (c.kind=="shardback" and c.state=="sleep" and not c.pet) or c.state=="roost": continue
  var xy=projection(c.global_position+Vector3.UP*{"grimmaw":1.75,"shardback":.95,"lanternback":2.95,"cinderling":1.2,"ambermaw":2.75,"hushcap":5.35,"drape":.8+c.high-c.position.y,"sicklefin":2.9,"weatherjack":1.,"saltbill":3.2,"glarewing":1.+maxf(0.,d-6.)*.085+g.creatures.lofted(c)}.get(c.kind,2.15))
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
  if not c.kind in ["drape","sicklefin","weatherjack","glarewing"]: rect(xy.x-35,xy.y+8,70.*clampf(c.wind/100.,0.,1.),3,Color("ffe9a0") if c.kind=="ambermaw" else ICE)
  if c.state=="stagger": txt(xy-Vector2(100,6),{"shardback":"ON ITS BACK","cinderling":"FLAT OUT","ambermaw":"STUNNED","hushcap":"OPEN","drape":"HELPLESS","sicklefin":"STUNNED","glarewing":"GROUNDED"}.get(c.kind,"STAGGERED"),14,ICE,bold,HORIZONTAL_ALIGNMENT_CENTER,200)
  elif c.state=="winded": txt(xy-Vector2(100,6),"BEACHED" if c.kind=="sicklefin" else "WINDED",14,ORANGE,bold,HORIZONTAL_ALIGNMENT_CENTER,200)
  elif c.state in ["crouch","curl","flare","kick","scrape","swipe","draw","lift","shiver","bite","poise"]:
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
