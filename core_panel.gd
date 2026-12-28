extends RefCounted

const Core=preload("res://settlement.gd")
const TABS=["Overview","Residents","Housing","Production","Relocation"]
const PER_PAGE=4
var m
var g
var c
var r
var tab
var page
var destination
var rooms=[]
var boxes=[]

func open(menu,rec):
 m=menu
 g=m.game
 c=rec
 r=g.rescue.residents
 destination=null
 select(0)

func label(text,x,y,w,px=17,tone=null,bold=false):
 return m.words(text,x,y,w,px,tone if tone else m.WHITE,g.hud.bold if bold else g.hud.regular)

func tag(text,x,y,w=500):
 m.words(text,x,y,w,15,m.ICE,g.hud.mono)

func panel(x,y,w,h,tone=Color("102a38")):
 var bg=ColorRect.new()
 bg.color=tone
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 m.place(bg,x,y,w,h)

func btn(text,x,y,w,action,on=false,enabled=true):
 var b=m.button(text,x,y,w,40,action,on,false,enabled)
 b.add_theme_font_size_override("font_size",16)
 return b

func select(index):
 tab=index
 page=0
 destination=null
 refresh()

func refresh(message=""):
 r.sync()
 m.start_page("core")
 rooms=[]
 for it in r.local_beds(c): rooms.append(r.room(c,it))
 boxes=g.inventory.network(c.pos) if c.active else []
 tag("SETTLEMENT CORE    /    "+g.world.Wilds.NAMES[c.region].to_upper()+"    /    "+g.difficulty.to_upper(),102,63,780)
 label(c.title,100,83,730,32,m.WHITE,true)
 label(("ONLINE" if c.active else "OFFLINE")+"    /    "+Core.TIERS[c.tier]+"    /    %d m"%Core.RADII[c.tier],855,86,325,19,m.ICE if c.active else m.ORANGE,true)
 for i in TABS.size(): btn(TABS[i],102+i*217,146,207,select.bind(i),tab==i)
 match tab:
  0: overview()
  1: residents()
  2: housing(c)
  3: production()
  4:
   if destination: housing(destination)
   else: relocate()
 m.notice=label(message,103,620,704,16,m.ORANGE)
 btn("View map",845,616,155,view_map)
 btn("Close",1012,616,165,g.resume_play)

func view_map():
 m.hide()
 g.show_map()
 g.rescue.chart.view=Core.flat(c.pos)

func save(message):
 refresh(message if g.save_game() else "Save failed. Check disk space and save again.")

func rename(value):
 var title=value.strip_edges().left(24)
 if title=="":
  m.notice.text="Enter a settlement name."
  return
 c.title=title
 save("Settlement renamed.")

func upgrade():
 if Core.upgrade(g,c): save("Core upgraded.")

func overview():
 var field=LineEdit.new()
 field.text=c.title
 field.max_length=24
 field.add_theme_font_override("font",g.hud.bold)
 field.add_theme_font_size_override("font_size",19)
 field.add_theme_stylebox_override("normal",m.style(Color("102e3b"),m.ICE))
 m.place(field,102,211,382,40)
 field.text_submitted.connect(rename)
 btn("Rename",495,211,134,func(): rename(field.text))
 panel(102,268,527,192)
 tag("CORE REQUIREMENTS",124,283)
 var reqs=[["Bed within 25 m",c.bed],["Roof and two walls",c.roof],["Heat within 8 m of bed",c.heat],["Workbench within 25 m",c.bench]]
 if c.link:
  label("Linked to "+c.link.title,124,319,474,20,m.WHITE,true)
  label("Keep the parent Core online to extend its coverage.",124,360,480,17,m.SOFT)
 else:
  for i in 4:
   var item=reqs[i]
   label(item[0],124,315+33*i,348)
   label("Ready" if item[1] else "Needed",526,315+33*i,90,16,m.ICE if item[1] else m.ORANGE,true)
 panel(648,211,529,249)
 tag("HOMESTEAD",671,228)
 var ready=rooms.filter(func(info): return info.reason=="").size()
 var stats=[["Residents","Issa" if r.at_home(c) else "None"],["Suitable beds","%d of %d"%[ready,rooms.size()]],["Linked storage","%d containers"%boxes.size()],["Wildlife buffer","Active" if Core.eligible(g.difficulty,c.region) and c.active else "Inactive"]]
 for i in stats.size():
  label(stats[i][0],671,261+i*35,210,17,m.SOFT)
  label(stats[i][1],920,261+i*35,225,17,m.WHITE,true)
 var protected_area=Core.eligible(g.difficulty,c.region)
 label("Fleetlings +50 m   /   Grimmaws +100 m" if protected_area else "No wildlife protection here on "+g.difficulty+".",671,412,481,16,m.SOFT)
 tag("COVERAGE",103,479)
 var available=c.active and c.tier<Core.COSTS.size()
 if c.tier<Core.COSTS.size():
  label("Next     "+Core.TIERS[c.tier+1]+"    /    %d m"%Core.RADII[c.tier+1],103,503,590,20,m.WHITE,true)
  var cost=Core.COSTS[c.tier]
  var stock=g.inventory.stock()
  var x=103
  for i in cost.size():
   if not cost[i]: continue
   var enough=stock[i]>=cost[i]
   if not enough: available=false
   label("%s  %d / %d"%[g.LABELS[i],stock[i],cost[i]],x,545,182,16,m.ICE if enough else m.ORANGE)
   x+=185
 else: label("Maximum coverage reached",103,510,570,20,m.WHITE,true)
 btn("Upgrade" if c.tier<3 else "Max tier",952,516,225,upgrade,available,available)
 label("Place another Core inside the radius to extend coverage.",669,479,507,16,m.SOFT)
 if not r.core and r.rescued(): btn("House Issa",669,516,258,select.bind(2),true)

func residents():
 panel(102,211,505,357)
 tag("01    /    VELN ENGINEER",126,234)
 label("Issa",125,266,435,34,m.WHITE,true)
 var status="Awaiting rescue"
 var detail="Bring Issa to warmth to unlock residency."
 if r.rescued():
  status="Needs a home"
  detail="Choose a warm, enclosed room in Housing."
 if r.core:
  status=r.core.title
  detail=r.problem if r.problem!="" else "Settled in   /   Bed %02d"%(g.builder.beds.find(r.bed)+1)
 label(status,126,335,453,21,m.WHITE,true)
 label(detail,126,378,458,17,m.ICE if r.core and r.problem=="" else m.ORANGE)
 label("Prefers warmth and a short walk to work.",126,420,457,17,m.SOFT)
 btn("Housing",126,496,205,select.bind(2),not r.core,r.rescued())
 btn("Relocation",343,496,235,select.bind(4),false,r.rescued())
 tag("DUTY",645,233)
 label("Workbench",645,267,465,26,m.WHITE,true)
 label("Issa can replenish arrows from linked supplies.",645,323,530,17,m.SOFT)
 label("Keep the workbench within 12 m of her bed.",645,354,518,17,m.SOFT)
 var here=r.at_home(c)
 btn("Off duty",645,403,220,set_job.bind(false),here and not r.engineer,here)
 btn("Engineer",879,403,235,set_job.bind(true),here and r.engineer,here)
 if here:
  btn("Manage production",645,496,252,select.bind(3))
  btn("Release bed",913,496,201,release_bed)
 else: label("Assign her a bed here to set her duty.",645,486,520,17,m.ORANGE)

func set_job(active):
 r.engineer=active
 save("Engineering duty assigned." if active else "Issa is off duty. Production paused.")

func release_bed():
 r.release()
 save("Bed released. Issa returned to her rescue site.")

func page_controls(count):
 var pages=maxi(1,ceili(float(count)/PER_PAGE))
 page=clampi(page,0,pages-1)
 if pages<=1: return
 btn("Previous",845,542,127,turn.bind(-1),false,page>0)
 label("%d / %d"%[page+1,pages],989,549,70,16,m.SOFT)
 btn("Next",1061,542,116,turn.bind(1),false,page+1<pages)

func turn(step):
 page+=step
 refresh()

func choose_site(next):
 destination=next
 page=0
 refresh()

func relocate():
 tag("RELOCATION    /    ISSA",103,209)
 label("Choose a destination, then a bed. Changing settlements clears her work order.",103,236,1040,18,m.SOFT)
 var sites=g.builder.cores
 page_controls(sites.size())
 for i in range(page*PER_PAGE,mini(sites.size(),(page+1)*PER_PAGE)):
  var site=sites[i]
  var y=278+(i%PER_PAGE)*63
  panel(102,y,1075,56)
  label(site.title,120,y+12,357,19,m.WHITE,true)
  label(g.world.Wilds.NAMES[site.region]+"   /   %d m"%roundi(c.pos.distance_to(site.pos)),493,y+13,285,17,m.SOFT)
  var here=r.at_home(site)
  label(("Current home" if here else "Online") if site.active else "Offline",784,y+14,155,16,m.ICE if site.active else m.ORANGE)
  btn("Choose bed",960,y+8,199,choose_site.bind(site),false,site.active and r.rescued())
 if sites.size()==1: label("Build a second Core to move Issa to another settlement.",103,541,720,16,m.SOFT)

func housing(site):
 var list=rooms
 if destination:
  list=[]
  for it in r.local_beds(site): list.append(r.room(site,it))
  btn("Back to sites",989,202,188,choose_site.bind(null))
 tag("HOUSING    /    "+site.title.to_upper(),103,206,855)
 label("Beds within 25 m    /    Comfort includes a workbench within 12 m. Issa needs no air purifier.",103,237,1050,17,m.SOFT)
 page_controls(list.size())
 if list.is_empty():
  panel(102,283,1075,150)
  label("No beds nearby",128,304,710,23,m.WHITE,true)
  label("Build a field bed within 25 m, enclose it and place a heat source within 8 m.",128,356,975,18,m.SOFT)
 for i in range(page*PER_PAGE,mini(list.size(),(page+1)*PER_PAGE)):
  var info=list[i]
  var it=info.bed
  var y=278+(i%PER_PAGE)*63
  panel(102,y,1075,56)
  var taken=is_same(it,r.bed)
  var delta=it.pos-site.pos
  label("%s %02d   /   %.1f m"%[g.builder.piece_def(it.id).name,g.builder.beds.find(it)+1,delta.length()],120,y+3,232,17,m.WHITE,true)
  label("%.1f %s   %.1f %s   %+.1f m"%[absf(delta.x),"W" if delta.x<0 else "E",absf(delta.z),"N" if delta.z<0 else "S",delta.y],120,y+28,240,14,m.SOFT)
  label("Comfort  %d / 4"%info.score,371,y+3,195,16,m.ICE if info.score==4 else m.WHITE,true)
  var walk="No workbench" if info.walk==INF else "Workbench %.1f m"%info.walk
  label(walk,371,y+28,207,14,m.SOFT)
  label(info.reason if info.reason else "Enclosed, covered and warm",589,y+3,353,16,m.ORANGE if info.reason else m.ICE)
  var warmth="Heat %.2f m"%info.distance if info.distance!=INF else "No heater"
  label(warmth+"   /   "+("Roof" if info.roof else "No roof")+"   /   "+("Enclosed" if info.closed else "Open"),589,y+28,352,14,m.SOFT)
  var enabled=r.rescued() and info.reason=="" and not (taken and r.at_home(site))
  var title="Issa’s bed" if taken and r.at_home(site) else ("Move Issa" if r.core else "Assign Issa")
  btn(title,960,y+8,199,assign.bind(site,it),enabled,enabled)
 if not r.rescued(): label("Rescue Issa first.",103,541,720,16,m.ORANGE)
 elif r.core and not r.at_home(site): label("Moving Issa clears her current work order.",103,541,720,16,m.ORANGE)

func assign(site,it):
 var error=r.assign(site,it)
 if error!="":
  m.notice.text=error
  return
 save("Issa moved into "+site.title+".")

func production():
 var here=r.at_home(c)
 var enabled=here and r.engineer
 tag("ENGINEERING    /    WORKBENCH",103,213)
 label("Maintain stock",102,238,470,27,m.WHITE,true)
 for i in r.PRODUCTS.size():
  var id=r.PRODUCTS[i]
  btn(g.inventory.defs[id].name,102+i*262,302,250,choose_product.bind(id),here and r.product==id,enabled)
 var status=r.batch() if here else "Assign Issa a bed at this Core."
 if status=="": status="Working   /   next batch in %d s"%ceili(r.INTERVAL-r.progress)
 label(status,103,363,534,18,m.ICE if status.begins_with("Working") else m.ORANGE,true)
 if not enabled: btn("Manage duty",102,414,225,select.bind(1))
 else:
  var n=r.recipe().quantity
  btn("− %d"%n,102,414,100,adjust.bind(-n),false,r.target>0)
  label("Target     %d"%r.target,234,419,170,19,m.WHITE,true)
  btn("+ %d"%n,401,414,100,adjust.bind(n),false,r.target<r.LIMIT)
  btn("Stop",513,414,101,adjust.bind(-r.target),false,r.target>0)
 label("One batch per minute, using linked storage only.",102,480,525,17,m.SOFT)
 label("Kitchen orders are unavailable until Bodd comes home.",102,522,540,16,m.SOFT)
 panel(647,210,530,355)
 tag("LINKED STORAGE    /    %d CONTAINERS"%boxes.size(),670,233)
 if not here:
  label("No engineer in residence",670,290,476,22,m.WHITE,true)
  label("Assign a bed and choose Engineer under Residents.",670,341,481,16,m.SOFT)
  return
 label("%d in stock    /    %s"%[r.count_stock(boxes),g.inventory.defs[r.product].name],670,268,483,21,m.WHITE,true)
 label("Materials per batch of %d"%r.recipe().quantity,670,319,458,17,m.SOFT)
 var cost=r.needs()
 var y=362
 for id in cost:
  var have=0
  for box in boxes: have+=g.inventory.total(box.stock,id)
  label(g.inventory.defs[id].name,670,y,311)
  label("%d / %d"%[have,cost[id]],1005,y,142,17,m.ICE if have>=cost[id] else m.ORANGE,true)
  y+=39

func choose_product(id):
 if id==r.product: return
 r.product=id
 r.target=0
 r.progress=0.
 save("Choose a target for the new recipe.")

func adjust(delta):
 r.target=clampi(r.target+delta,0,r.LIMIT)
 if r.target==0: r.progress=0.
 save("Work order updated." if r.target else "Work order stopped.")
