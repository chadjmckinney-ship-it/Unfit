extends Control

const ICE=Color("88ffe2")
const WHITE=Color("edf6f6")
const SOFT=Color("abc4cd")
const INK=Color("071c25")
const ORANGE=Color("ffad75")
const RED=Color("ff947c")
var game
var store
var pane=Control.new()
var current=""
var records=[]
var latest=null
var index=0
var notice
var entry
var seed_entry
var level="Normal"
var difficulty_buttons=[]
var rule_label
const Layout=preload("res://world_layout.gd")
var prefs=ConfigFile.new()
var sensitivity=1.
var inverted=false
var display_title
var scaling=false
var gradient=Gradient.new()
var ui_font=SystemFont.new()
var timer=0.

func setup(g):
 game=g
 store=g.records
 ui_font.font_names=PackedStringArray(["Segoe UI","Arial"])
 ui_font.font_weight=900
 gradient.offsets=PackedFloat32Array([0.,.24,.49,.75,1.])
 gradient.colors=PackedColorArray([Color("041420fd"),Color("071622ec"),Color("09202e6a"),Color("07192509"),Color("07192502")])
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(pane)
 pane.size=Vector2(1280,720)
 resized.connect(layout)
 layout()
 prefs.load(store.CONFIG)
 apply_prefs()
 home()

func layout():
 var extent=Vector2(1160,648) if current in ["home","paused"] else Vector2(792,596)
 var s=game.hud.fit(size,extent)
 pane.scale=Vector2.ONE*s
 pane.position=((size-pane.size*s)*.5).round()
 queue_redraw()

func _draw():
 if game.mode=="pause" or not current=="home":
  draw_rect(Rect2(Vector2.ZERO,size),Color("020d18ac"))
 else:
  var left=0.
  for i in range(1,gradient.get_point_count()):
   var right=pane.position.x+1280.*pane.scale.x*gradient.get_offset(i)
   if i==gradient.get_point_count()-1: right=size.x
   var a=gradient.get_color(i-1)
   var b=gradient.get_color(i)
   draw_polygon(PackedVector2Array([Vector2(left,0),Vector2(right,0),Vector2(right,size.y),Vector2(left,size.y)]),PackedColorArray([a,b,b,a]))
   left=right
  var base=Color("020d19db")
  var top=Color("020d1900")
  draw_polygon(PackedVector2Array([Vector2(0,size.y*.72),Vector2(size.x,size.y*.72),size,Vector2(0,size.y)]),PackedColorArray([top,top,base,base]))
 draw_set_transform(pane.position,0,pane.scale)
 if current in ["home","paused"]:
  var p=Vector2(89,77)
  draw_arc(p,18,0,TAU,56,ICE,1.6,true)
  draw_circle(p+Vector2(12,-13),3.6,ORANGE)
  draw_polyline(PackedVector2Array([p+Vector2(-23,11),p+Vector2(1,-10),p+Vector2(-3,2),p+Vector2(23,-9)]),ICE,2.5,true)
  draw_line(Vector2(69,604),Vector2(429,604),Color("64899888"))
  draw_line(Vector2(69,604),Vector2(118,604),ICE,2.)
  if current=="home":
   var pt=Vector2(1194,648)
   draw_arc(pt,16,0,TAU,48,ICE,1.3,true)
   draw_arc(pt,9,0,TAU,48,ICE,1.3,true)
   draw_circle(pt,3.,ORANGE)
   for i in 4:
    var v=Vector2.RIGHT.rotated(PI*.5*i)
    draw_line(pt+v*13.,pt+v*22.,WHITE,1.5,true)
 else:
  draw_rect(Rect2(252,70,776,580),Color("071925f9"))
  draw_rect(Rect2(252,70,776,2),Color("49777d"))
  draw_rect(Rect2(252,70,98,3),ICE)
  draw_line(Vector2(292,192),Vector2(988,192),Color("304958"))
  if current=="settings":
   # Show an actual-size HUD sample even while the slider track is stationary.
   var zoom=game.hud.interface_scale*minf(size.x/1280.,size.y/720.)
   var origin=pane.position+Vector2(986,142)*pane.scale
   draw_set_transform(origin,0,Vector2.ONE*zoom)
   draw_rect(Rect2(-208,-22,208,44),Color("102c3b"))
   draw_rect(Rect2(-208,-22,3,44),ICE)
   draw_string(game.hud.mono,Vector2(-194,4),"PREVIEW",HORIZONTAL_ALIGNMENT_LEFT,-1,15,SOFT)
   draw_rect(Rect2(-121,-5,107,8),Color("294151"))
   draw_rect(Rect2(-121,-5,82,8),Color("ff6f61"))

func start_page(which):
 current=which
 scaling=false
 layout()
 for child in pane.get_children():
  pane.remove_child(child)
  child.queue_free()
 notice=null
 entry=null
 seed_entry=null
 display_title=null
 show()
 queue_redraw()

func place(node,x,y,w,h):
 pane.add_child(node)
 node.position=Vector2(x,y)
 node.size=Vector2(w,h)
 return node

func words(text,x,y,w,px=18,color=WHITE,font=null,align=HORIZONTAL_ALIGNMENT_LEFT):
 var l=Label.new()
 l.text=text
 l.add_theme_font_override("font",font if font else game.hud.regular)
 l.add_theme_font_size_override("font_size",px)
 l.add_theme_color_override("font_color",color)
 l.horizontal_alignment=align
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 l.clip_text=true
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return place(l,x,y,w,px*1.55)

func style(bg,line=Color.TRANSPARENT,left=3):
 var s=StyleBoxFlat.new()
 s.bg_color=bg
 s.border_width_left=left
 s.border_color=line
 s.content_margin_left=16
 s.content_margin_right=16
 return s

func button(title,x,y,w,h,action,primary=false,danger=false,enabled=true):
 var b=Button.new()
 b.text=title
 b.disabled=not enabled
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
 b.add_theme_font_override("font",game.hud.bold)
 b.add_theme_font_size_override("font_size",18)
 var accent=RED if danger else ICE
 b.add_theme_stylebox_override("normal",style(accent if primary else Color("112c3be9"),accent if primary else (RED if danger else Color("426171"))))
 b.add_theme_stylebox_override("hover",style(Color("ffd4bf") if danger else Color("bcfff1"),WHITE))
 b.add_theme_stylebox_override("pressed",style(Color("ffad75") if danger else Color("53cfba"),WHITE))
 b.add_theme_stylebox_override("disabled",style(Color("102331bc"),Color("324958")))
 var focus=style(Color.TRANSPARENT,WHITE,2)
 focus.border_width_bottom=2
 focus.border_width_top=2
 focus.border_width_right=2
 b.add_theme_stylebox_override("focus",focus)
 b.add_theme_color_override("font_color",INK if primary else (RED if danger else WHITE))
 for key in ["font_hover_color","font_pressed_color","font_hover_pressed_color"]:
  b.add_theme_color_override(key,INK)
 b.add_theme_color_override("font_focus_color",INK if primary else WHITE)
 b.add_theme_color_override("font_disabled_color",Color("78919c"))
 b.pressed.connect(action)
 return place(b,x,y,w,h)

func choice(title,i,icon,action,primary=false,enabled=true):
 var b=button(title,69,277+i*61,360,52,action,primary,false,enabled)
 b.alignment=HORIZONTAL_ALIGNMENT_LEFT
 b.add_theme_font_size_override("font_size",21)
 for state in ["normal","hover","pressed","disabled"]:
  b.get_theme_stylebox(state).content_margin_left=60
 b.draw.connect(draw_icon.bind(b,icon,primary))
 return b

func draw_icon(b,icon,primary):
 var ink=INK if primary or b.is_hovered() else WHITE
 if b.disabled: ink=Color("78919c")
 var p=Vector2(30,26)
 var paths=[]
 match icon:
  "new": paths=[[[-9,0],[9,0]],[[0,-9],[0,9]]]
  "play": paths=[[[-6,-9],[9,0],[-6,9],[-6,-9]]]
  "load": paths=[[[-10,7],[-10,-8],[-2,-8],[1,-5],[9,-5],[9,-1]],[[-10,7],[-6,-1],[12,-1],[8,7],[-10,7]]]
  "settings":
   for i in 3:
    var x=5 if i==1 else -4
    var y=(i-1)*7
    b.draw_line(p+Vector2(-10,y),p+Vector2(10,y),ink,1.6,true)
    b.draw_circle(p+Vector2(x,y),2.8,ink)
  "exit":
   b.draw_arc(p,9,-1.,PI+1.,32,ink,1.9,true)
   paths=[[[0,-11],[0,0]]]
  "save": paths=[[[-9,-9],[5,-9],[9,-5],[9,9],[-9,9],[-9,-9]],[[-5,9],[-5,1],[5,1],[5,9]],[[-5,-9],[-5,-4],[3,-4],[3,-9]]]
  "back": paths=[[[0,-8],[-9,0],[0,8]],[[-9,0],[10,0]]]
 for path in paths:
  var pts=PackedVector2Array()
  for v in path: pts.append(p+Vector2(v[0],v[1]))
  b.draw_polyline(pts,ink,1.8,true)
 if not b.disabled and (primary or b.is_hovered()):
  b.draw_polyline(PackedVector2Array([Vector2(328,20),Vector2(334,26),Vector2(328,32)]),ink,2.,true)


func home():
 start_page("home")
 records=store.list_slots()
 latest=null
 for rec in records:
  if store.can_play(rec):
   latest=rec
   break
 words("H U M A N   E X P E D I T I O N     /    0 1",126,66,440,15,ICE,game.hud.mono)
 words("UNFIT FOR",64,101,535,69,WHITE,ui_font)
 words("HABITATION",64,164,570,69,ICE,ui_font)
 choice("New Game",0,"new",new_game,latest==null)
 choice("Continue",1,"play",func(): launch(latest),latest!=null,latest!=null)
 choice("Load Game",2,"load",func(): show_load(0),false,not records.is_empty())
 choice("Settings",3,"settings",settings)
 choice("Exit",4,"exit",quit)
 words("LAST PLAYED" if latest else "FLIGHT RECORD",69,618,280,15,ICE,game.hud.mono)
 notice=words("%s   /   Day %d"%[latest.title,latest.day] if latest else "No playable save yet",69,642,550,19,WHITE,game.hud.bold)
 words("K H E P R I   I X",860,618,302,18,WHITE,game.hud.bold,HORIZONTAL_ALIGNMENT_RIGHT)
 words("LANDFALL BASIN   /   CAT. 09",810,650,352,15,ICE,game.hud.mono,HORIZONTAL_ALIGNMENT_RIGHT)

func paused(saved):
 start_page("paused")
 words("F L I G H T   R E C O R D",126,65,510,16,ICE,game.hud.mono)
 words("Paused",65,111,510,63,WHITE,ui_font)
 words("%s   /   Day %d"%[game.slot_name,1+int(game.elapsed/game.Clock.DAY)],69,214,550,21,ICE,game.hud.bold)
 var seed_text="V%d    "%game.world.layout.generator+game.world.layout.key if game.world.layout.key!="" else "ORIGINAL WORLD"
 words(game.difficulty.to_upper()+"   /   "+seed_text,69,249,530,15,SOFT,game.hud.mono)
 choice("Resume",0,"play",game.resume_play,true)
 choice("Save Game",1,"save",func(): saved_status(game.save_game()))
 choice("Settings",2,"settings",settings)
 choice("Return to Main Menu",3,"back",return_title)
 choice("Exit",4,"exit",quit)
 words("AUTOSAVE   /   EVERY 20 SECONDS",69,618,510,15,ICE,game.hud.mono)
 notice=words("",69,644,660,18)
 saved_status(saved)

func saved_status(ok):
 notice.text="Saved   /   "+store.local_date(game.last_save_time) if ok else "Save failed. Check disk space and try again."
 notice.add_theme_color_override("font_color",WHITE if ok else ORANGE)

func return_title():
 if game.fallen=="" and not game.save_game():
  saved_status(false)
  return
 game.mode="menu"
 get_tree().reload_current_scene()

func quit():
 if game.mode=="pause" and not game.save_game():
  saved_status(false)
  return
 get_tree().quit()

func heading(tag,title):
 words(tag,292,99,640,15,ICE,game.hud.mono)
 words(title,290,122,690,37,WHITE,game.hud.bold)

func back():
 match current:
  "paused": game.resume_play()
  "delete": show_load(index)
  "controls": settings()
  "home": return
  _:
   if game.mode=="pause": paused(game.last_saved)
   else: home()

func new_game():
 start_page("new")
 heading("KHEPRI IX    /    30 × 30 KM    /    30-MINUTE DAYS","New Game")
 words("Name your landing",292,197,680,23,WHITE,game.hud.bold)
 entry=LineEdit.new()
 entry.max_length=28
 entry.placeholder_text="Enter a save name"
 entry.add_theme_font_override("font",game.hud.regular)
 entry.add_theme_font_size_override("font_size",23)
 entry.add_theme_stylebox_override("normal",style(Color("102e3b"),ICE))
 entry.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
 place(entry,292,237,694,58)
 var number=records.size()+1
 var names=records.map(func(r): return r.title.to_lower())
 while ("landing %02d"%number) in names: number+=1
 entry.text="Landing %02d"%number
 entry.text_submitted.connect(func(_s): create_slot())
 entry.grab_focus()
 entry.select_all()
 words("World seed",292,308,230,22,WHITE,game.hud.bold)
 words("Seed version %d   /   Harder biomes farther out"%Layout.VERSION,521,314,465,16,SOFT,null,HORIZONTAL_ALIGNMENT_RIGHT)
 seed_entry=LineEdit.new()
 seed_entry.placeholder_text="Random if left blank"
 seed_entry.add_theme_font_override("font",game.hud.mono)
 seed_entry.add_theme_font_size_override("font_size",22)
 seed_entry.add_theme_stylebox_override("normal",style(Color("102e3b"),ICE))
 seed_entry.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
 place(seed_entry,292,349,466,54)
 seed_entry.text=Layout.random_key()
 seed_entry.text_submitted.connect(func(_s): create_slot())
 button("Randomize",774,349,212,54,reroll)
 words("Difficulty",292,409,400,21,WHITE,game.hud.bold)
 words("Fixed for this save    /    Wildlife avoidance pending",472,413,514,16,SOFT,null,HORIZONTAL_ALIGNMENT_RIGHT)
 difficulty_buttons.clear()
 for i in store.DIFFICULTIES.size():
  var label=store.DIFFICULTIES[i]
  var b=button(label,292+176*i,448,166,44,choose_level.bind(label))
  difficulty_buttons.append(b)
 rule_label=words("",292,497,702,17,ICE)
 notice=words("",292,524,700,16,ORANGE)
 choose_level("Normal")
 button("Back",292,558,148,52,back)
 button("Start Game",748,558,238,52,create_slot,true)

func choose_level(value):
 level=value
 for b in difficulty_buttons:
  var active=b.text==value
  var accent=ORANGE if b.text=="Hardcore" else ICE
  b.add_theme_stylebox_override("hover",style(accent if active else Color("245361"),accent))
  b.add_theme_color_override("font_hover_color",INK if active else WHITE)
  b.add_theme_stylebox_override("normal",style(accent if active else Color("112c3b"),accent if active else Color("426171")))
  for state in ["font_color","font_focus_color"]:
   b.add_theme_color_override(state,INK if active else WHITE)
 rule_label.text={
  "Easy":"Core coverage in every biome. Emergency recovery is available.",
  "Normal":"Core coverage in Landfall Basin only. Emergency recovery is available.",
  "Hard":"No Core protection in any biome. Emergency recovery is available.",
  "Hardcore":"Permanent death from combat or cold. No Core protection or recovery."
 }[value]
 rule_label.add_theme_color_override("font_color",ORANGE if value=="Hardcore" else ICE)

const Settlement=preload("res://settlement.gd")

func manage_core(c):
 start_page("core")
 var builder=game.builder
 Settlement.refresh(builder)
 var tier=c.tier
 var protected_area=Settlement.eligible(game.difficulty,c.region)
 var biome=game.world.Wilds.NAMES[c.region]
 heading("SETTLEMENT CORE    /    "+biome.to_upper()+"    /    "+game.difficulty.to_upper(),Settlement.TIERS[tier]+"   ·   %d m radius"%Settlement.RADII[tier])
 var name_box=LineEdit.new()
 name_box.text=c.title
 name_box.max_length=24
 name_box.add_theme_font_override("font",game.hud.bold)
 name_box.add_theme_font_size_override("font_size",21)
 name_box.add_theme_stylebox_override("normal",style(Color("102e3b"),ICE))
 place(name_box,292,212,480,48)
 button("Rename",788,212,198,48,func(): rename_core(c,name_box.text))
 name_box.text_submitted.connect(func(value): rename_core(c,value))
 var state="LINKED    /    "+c.link.title if c.link else ("ONLINE" if c.active else "OFFLINE    /    Build nearby or link to an active Core")
 words(state,292,279,690,17,ICE if c.active else ORANGE,game.hud.mono)
 if c.link:
  words("This Core extends the settlement. Keep the parent Core online.",292,315,685,18)
 else:
  var reqs=[["Bed within 25 m",c.bed],["Roof and 2 walls",c.roof],["Heater within 8 m of bed",c.heat],["Workbench within 25 m",c.bench]]
  for i in 4:
   var item=reqs[i]
   words(("OK    " if item[1] else "Need    ")+item[0],292+350*(i%2),311+30*(i/2),345,17,ICE if item[1] else ORANGE)
 var field="No wildlife protection here on "+game.difficulty+"."
 if protected_area:
  field="Planned buffers   /   Fleetlings +50 m   •   Grimmaws +100 m"
  if game.difficulty=="Normal": field+="   •   Basin only"
 words(field,292,383,700,17,SOFT)
 words("Place another Core inside this radius to extend your settlement.",292,414,690,16,SOFT)
 var can_upgrade=c.active and tier<Settlement.COSTS.size()
 if tier<Settlement.COSTS.size():
  var cost=Settlement.COSTS[tier]
  words("Next   /   %s    ·    %d m"%[Settlement.TIERS[tier+1],Settlement.RADII[tier+1]],292,459,690,20,WHITE,game.hud.bold)
  var x=292
  var supply=game.inventory.stock()
  for i in cost.size():
   if cost[i]==0: continue
   var enough=supply[i]>=cost[i]
   if not enough: can_upgrade=false
   words("%s  %d / %d"%[game.LABELS[i],supply[i],cost[i]],x,493,166,16,ICE if enough else ORANGE)
   x+=169
 else:
  words("Maximum radius reached",292,464,690,20,ICE,game.hud.bold)
 notice=words("",292,524,694,16,ORANGE)
 button("Close",292,564,154,48,game.resume_play)
 button("View map",462,564,170,48,func():
  hide()
  game.show_map()
  game.rescue.chart.view=Settlement.flat(c.pos))
 button("Upgrade" if tier<3 else "Max tier",756,564,230,48,upgrade_core.bind(c),true,false,can_upgrade)

func rename_core(c,value):
 var title=value.strip_edges().left(24)
 if title=="":
  notice.text="Enter a settlement name."
  return
 c.title=title
 manage_core(c)
 notice.text="Settlement renamed." if game.save_game() else "Save failed. Check disk space."

func upgrade_core(c):
 if not game.Settlement.upgrade(game,c): return
 manage_core(c)
 notice.text="Core upgraded." if game.save_game() else "Save failed. Check disk space."

func memorial(saved):
 start_page("fallen")
 heading("HARDCORE    /    FINAL TRANSMISSION","Life signs lost")
 words(game.slot_name,292,215,694,28,WHITE,game.hud.bold)
 words("Day %d    /    %s    /    %s played"%[1+int(game.elapsed/game.Clock.DAY),game.fallen,store.duration(game.played)],292,275,690,19,ORANGE)
 words("World seed    /    "+game.world.layout.key,292,317,680,17,SOFT,game.hud.mono)
 if saved:
  words("Your run has ended. This landing stays in Load Game as a fallen record.",292,409,700,18)
  button("Main Menu",720,558,266,52,return_title,true)
 else:
  words("Could not save your final record. Check disk space and retry.",292,409,700,18,RED)
  button("Retry save",720,558,266,52,game.record_death,true)

func reroll():
 seed_entry.text=Layout.random_key()
 notice.text=""

func create_slot():
 var title=entry.text.strip_edges()
 if title=="":
  notice.text="Enter a name for this landing."
  return
 if store.list_slots().any(func(r): return r.title.to_lower()==title.to_lower()):
  notice.text="That name is already in use. Choose another."
  return
 var key=seed_entry.text.strip_edges().to_upper()
 if key=="": key=Layout.random_key()
 if not Layout.valid(key):
  notice.text="Use up to 16 letters (A–Z), numbers, hyphens or underscores for the seed."
  seed_entry.grab_focus()
  return
 seed_entry.text=key
 if not game.start_landing(title,key,level):
  notice.text="Could not create the save. Check disk space and try again."
  return
 hide()

func launch(rec):
 if rec==null: return
 if not game.open_landing(rec):
  notice.text="Could not open this save. Its file is unchanged."
  notice.add_theme_color_override("font_color",ORANGE)

func show_load(offset):
 start_page("load")
 records=store.list_slots()
 index=clampi(offset,0,maxi(0,records.size()-1)/4*4)
 heading("FLIGHT RECORDS   /   %02d %s"%[records.size(),"SAVE" if records.size()==1 else "SAVES"],"Load Game")
 for i in mini(4,records.size()-index):
  var r=records[i+index]
  var y=205+i*80
  var box=ColorRect.new()
  box.color=Color("102937")
  place(box,292,y,694,72)
  words(r.title,307,y+4,236,20,WHITE,game.hud.bold)
  if r.valid:
   var seed_label="V%d  "%r.generator+r.world_seed if r.world_seed!="" else "Original world"
   words(seed_label,543,y+10,201,14,ICE,game.hud.mono,HORIZONTAL_ALIGNMENT_RIGHT)
  var desc="Unreadable save   /   "+store.local_date(r.stamp)
  if r.valid:
   desc="%s   •   Day %d   •   %s%s   •   %s"%[r.difficulty,r.day,"~" if r.estimated else "",store.duration(r.played),store.local_date(r.stamp)]
   if r.fallen!="": desc="Hardcore   /   Fallen on day %d   /   %s"%[r.day,r.fallen]
  words(desc,307,y+38,440,15,ORANGE if r.valid and r.fallen!="" else SOFT)
  button("Fallen" if r.valid and r.fallen!="" else "Load",759,y+13,94,46,launch.bind(r),false,false,store.can_play(r))
  button("Delete",866,y+13,105,46,confirm_delete.bind(r),false,true)
 var note="No saved landings" if records.is_empty() else ""
 if records.any(func(r): return r.valid and r.estimated): note="~   Playtime estimated from the original save’s world clock."
 notice=words(note,292,523,680,16,SOFT)
 button("Back",292,566,148,48,back)
 if records.size()>4:
  button("Previous",592,566,141,48,show_load.bind(index-4),false,false,index>0)
  words("%d / %d"%[index/4+1,ceili(records.size()/4.)],742,576,95,16,ICE,game.hud.mono,HORIZONTAL_ALIGNMENT_CENTER)
  button("Next",845,566,141,48,show_load.bind(index+4),false,false,index+4<records.size())

func confirm_delete(r):
 start_page("delete")
 heading("FLIGHT RECORDS   /   CONFIRM DELETION","Delete this save?")
 words(r.title,292,263,694,28,WHITE,game.hud.bold)
 words("This permanently deletes this landing and everything you built in it.",292,334,694,19,SOFT)
 notice=words("",292,426,680,17,ORANGE)
 button("Cancel",292,558,160,52,back)
 button("Delete Save",754,558,232,52,erase.bind(r),true,true)

func erase(r):
 if store.remove_slot(r): show_load(index)
 else: notice.text="Save changed or is unavailable. Go back and check the list."

func apply_prefs():
 game.hud.set_interface_percent(prefs.get_value("video","interface_percent",100))
 layout()
 if game.weather.audio: game.weather.audio.volume=clampf(float(prefs.get_value("audio","ambience",.72)),0.,1.)
 sensitivity=clampf(float(prefs.get_value("controls","sensitivity",1.)),.25,3.)
 inverted=bool(prefs.get_value("controls","invert",false))
 var full=prefs.get_value("video","fullscreen",false)
 var wanted=DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED
 if DisplayServer.window_get_mode()!=wanted: DisplayServer.window_set_mode(wanted)
 var level=graphics_level()
 game.world.apply_lighting(level,game.world.inside_basin)
 get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_4X][level]

func change(section,key,value):
 prefs.set_value(section,key,value)
 apply_prefs()
 var saved=prefs.save(store.CONFIG)==OK
 if not saved and is_instance_valid(notice): notice.text="Could not save settings to disk."
 return saved

func fullscreen():
 var full=not prefs.get_value("video","fullscreen",false)
 change("video","fullscreen",full)
 if is_instance_valid(display_title): display_title.text="Fullscreen" if full else "Windowed"

func sensitivity_change(v,l):
 l.text="%d%%"%roundi(v*100)
 sensitivity=v
 prefs.set_value("controls","sensitivity",v)
 if prefs.save(store.CONFIG)!=OK: notice.text="Could not save settings to disk."

const GRAPHICS=["Low","Medium","High","Ultra"]

func graphics_level():
 return clampi(int(prefs.get_value("video","quality",2)),0,GRAPHICS.size()-1)

func interface_change(value,amount):
 game.hud.set_interface_percent(value)
 amount.text="%d%%"%roundi(value)
 prefs.set_value("video","interface_percent",roundi(value))
 if prefs.save(store.CONFIG)!=OK: notice.text="Could not save settings to disk."
 # A track click can fire value_changed before drag_started.
 queue_redraw()
 finish_scale.call_deferred()

func finish_scale():
 if not scaling: layout()

func settings():
 start_page("settings")
 heading("SYSTEM   /   PREFERENCES","Settings")
 var labels=["Display mode","Graphics quality","Interface scale","Mouse sensitivity","Invert vertical look","Controls","Environmental sound"]
 for i in labels.size():
  words(labels[i],292,212+i*51,245,19,WHITE,game.hud.bold)
 display_title=button("Fullscreen" if prefs.get_value("video","fullscreen",false) else "Windowed",675,206,311,42,fullscreen)
 var quality=graphics_level()
 for i in GRAPHICS.size():
  var option=button(GRAPHICS[i],548+i*111,257,105,42,choose_quality.bind(i),i==quality)
  if i==3: option.tooltip_text="Dense foliage, longer shadows and indirect light in Landfall"
 var ui=HSlider.new()
 ui.name="InterfaceScale"
 ui.min_value=game.hud.MIN_PERCENT
 ui.max_value=game.hud.MAX_PERCENT
 ui.step=game.hud.STEP_PERCENT
 ui.value=roundi(game.hud.interface_scale*100)
 ui.tooltip_text="Resize the HUD and menus. Large panels stop at the screen edges."
 place(ui,675,308,230,42)
 var size_label=words("%d%%"%roundi(ui.value),915,314,71,19,ICE,game.hud.mono,HORIZONTAL_ALIGNMENT_RIGHT)
 ui.drag_started.connect(func(): scaling=true)
 ui.drag_ended.connect(func(_changed):
  scaling=false
  layout())
 ui.value_changed.connect(interface_change.bind(size_label))
 button("Reset",548,310,102,38,func(): ui.value=100)
 var slider=HSlider.new()
 slider.min_value=.25
 slider.max_value=3.
 slider.step=.05
 slider.value=sensitivity
 place(slider,675,359,230,42)
 var amount=words("%d%%"%roundi(sensitivity*100),915,365,71,19,ICE,game.hud.mono,HORIZONTAL_ALIGNMENT_RIGHT)
 slider.value_changed.connect(sensitivity_change.bind(amount))
 button("On" if inverted else "Off",675,410,311,42,toggle_y)
 button("View Controls",675,461,311,42,controls)
 var sound=HSlider.new()
 sound.max_value=1.
 sound.step=.01
 sound.value=prefs.get_value("audio","ambience",.72)
 place(sound,675,512,230,42)
 var percent=words("%d%%"%roundi(sound.value*100),915,518,71,19,ICE,game.hud.mono,HORIZONTAL_ALIGNMENT_RIGHT)
 sound.value_changed.connect(func(value):
  percent.text="%d%%"%roundi(value*100)
  change("audio","ambience",value))
 notice=words("Changes save automatically.",492,585,493,16,SOFT)
 button("Back",292,573,148,48,back)

func choose_quality(level):
 var ok=change("video","quality",level)
 settings()
 if not ok: notice.text="Could not save settings to disk."

func toggle_y():
 var ok=change("controls","invert",not inverted)
 settings()
 if not ok: notice.text="Could not save settings to disk."

func controls():
 start_page("controls")
 heading("SYSTEM   /   KEYBOARD & MOUSE","Controls")
 var keys=["WASD  /  Mouse","Shift  /  Space  /  V","Left mouse","E  /  R","Tab  /  Shift-click","1–9, 0  /  Right mouse  + Space","Q  /  F  /  M","B  /  Tab  /  1–8","R or scroll  /  Alt","Left  /  Right mouse","F5  /  F11","Esc"]
 var desc=["Move and look","Sprint  /  Jump  /  Emergency overdrive","Hold to cut or mine  /  Attack","Gather, use or cook  /  Rest","Open pack  /  Transfer stack","Use toolbar  /  Hold to block  + Dodge","Scan  /  Lamp  /  Map and pins","Build mode  /  Catalog  /  Piece","Rotate  /  Free placement","Place  /  Dismantle while building","Save game  /  Toggle fullscreen","Close current screen or pause"]
 for i in keys.size():
  words(keys[i],292,197+i*29,251,17,ICE,game.hud.mono)
  words(desc[i],572,194+i*29,417,18)
 button("Back",292,562,148,48,back)

func _process(dt):
 if game.mode!="menu": return
 timer+=dt
 game.cam.position=Vector3(1.7+.55*sin(timer*.083),3.25+.08*sin(timer*.17),8.5)
 game.cam.rotation=Vector3(.014+.012*sin(timer*.13),.20+.031*sin(timer*.092),0)
