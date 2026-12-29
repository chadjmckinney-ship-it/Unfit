extends RefCounted
const Wilds=preload("res://wilds.gd")
const ATLAS_CELL=125.
const DRIVE_SPEED=10.5
var g
var known={}
var visited={}
var scanned={}
var last=Vector2(999999,999999)
var focus={}
var radio=preload("res://distress_radio.gd").new()
var pending_signal=false
var signals={}
# A radio survey can reveal terrain. Only a visit unlocks names.
var discoveries={}
var local_names={}
var last_visit=Vector2.INF
var pins=[]
const PIN_ICONS=["Camp","Ore","Food","Danger","Star"]
const PIN_LIMIT=20
const DURATION=180.
var active_until=0.
var ready_at=0.
var driving:bool:
 get: return g!=null and g.elapsed<active_until and powered()
var area=-1
# A pad works once per visit. Stand clear of it before it works again.
var armed=false
var came_from=null
var since_herd=Vector2.ZERO

func setup(game):
 g=game
 radio.setup(g)
 g.world.terrain_graded.connect(g.rescue.chart.graded.bind(self))
 reveal(Vector2.ZERO,420.)

func powered(): return g.strider.relay

func charge_left():
 return maxf(0.,ready_at-g.elapsed)

func end_drive():
 if g.elapsed>=active_until: return
 active_until=0.
 ready_at=g.elapsed+g.Clock.DAY

func toggle_drive():
 if not powered():
  g.say("Recover the relay on the Strider’s back to unlock emergency overdrive.",5.)
 elif driving:
  end_drive()
  g.say("Overdrive stopped. Recharging for one day.",4.)
 elif charge_left()>0.:
  g.say("Overdrive recharging. "+g.hud.clock(ceili(charge_left()))+" remaining.",3.)
 elif g.combat.blocking or g.combat.drawing or g.combat.swing>0. or g.combat.dodging>0.:
  g.say("Lower your weapon to engage overdrive.",3.)
 else:
  active_until=g.elapsed+DURATION
  ready_at=active_until+g.Clock.DAY
  g.say("Overdrive engaged. Three minutes of enhanced mobility. Please remember that your skeleton remains entirely human.",7.)

# Pre-Strider saves may have linked a station before the relay was a quest item.
func had_network(data):
 if not data is Dictionary or not data.get("visited",[]) is Array: return false
 for code in data.get("visited",[]):
  if not code is String: continue
  var point=g.world.wilds.footprint(Wilds.decode(code))
  if point and point.kind in [0,3]: return true
 return false

func here():
 return Vector2(g.pos.x,g.pos.z)

func reveal(p:Vector2,radius:float):
 var id=Vector2i((p/ATLAS_CELL).floor())
 var reach=ceili(radius/ATLAS_CELL)
 for x in range(-reach,reach+1):
  for y in range(-reach,reach+1):
   var c=id+Vector2i(x,y)
   if p.distance_to((Vector2(c)+Vector2.ONE*.5)*ATLAS_CELL)<radius+40.:
    if scanned.has(c): continue
    scanned[c]=true
    if g.rescue.chart.surface: g.rescue.chart.queue_cell(self,c)

func discover(p):
 if p.distance_squared_to(last_visit)<1.: return
 last_visit=p
 var region=g.world.wilds.index_at(p)
 if region==0:
  for name in g.world.land.places:
   if p.distance_to(g.world.land.places[name])<=65.: local_names[name]=true
 if not discoveries.has(region): discoveries[region]=[]
 for anchor in discoveries[region]:
  if p.distance_squared_to(anchor)<1000000.: return
 discoveries[region].append(p)

func serialize():
 var charted=[]
 for points in discoveries.values():
  for p in points: charted.append([p.x,p.y])
 var marks=[]
 for pin in pins:
  marks.append([pin.p.x,pin.p.y,pin.title,pin.icon,pin.show])
 return {"map":scanned.keys().map(func(id):return Wilds.code(id)),"known":known.keys(),
  "distress":radio.serialize(),"charted":charted,"landscapes":local_names.keys(),
  "visited":visited.keys(),"signals":signals.keys(),"pins":marks,
  "active_until":active_until,"ready_at":ready_at}

func add_pin(p,title,icon,show):
 pins.append({"p":g.world.confine(p),"title":title.strip_edges().left(PIN_LIMIT),"icon":icon,"show":show})

func restore(data):
 g.rescue.chart.reset_survey()
 scanned.clear()
 known.clear()
 visited.clear()
 pending_signal=false
 signals.clear()
 discoveries.clear()
 local_names.clear()
 last_visit=Vector2.INF
 pins.clear()
 active_until=0.
 ready_at=0.
 area=-1
 armed=false
 came_from=null
 focus={}
 last=Vector2(999999,999999)
 since_herd=here()
 reveal(Vector2.ZERO,420.)
 if data is Dictionary:
  var charted=data.get("charted",[])
  if charted is Array:
   for coords in charted:
    if not g.records.numbers(coords) or coords.size()!=2: continue
    var anchor=Vector2(coords[0],coords[1])
    if g.world.margin(anchor)>=0.: discover(anchor)
  var local=data.get("landscapes",[])
  if local is Array:
   for name in local:
    if name is String and g.world.land.places.has(name): local_names[name]=true
  for key in ["map","signals","known","visited"]:
   var rows=data.get(key,[])
   if not rows is Array: continue
   for s in rows:
    if not s is String: continue
    var id=Wilds.decode(s)
    if key=="map":
     scanned[id]=true
     continue
    var point=g.world.wilds.site(id)
    if not point or Wilds.code(id)!=s: continue
    if key=="signals" or (key=="known" and not data.has("signals")):
     signals[s]=point
    else:
     signals.erase(s)
     known[s]=point
     if key=="visited":
      visited[s]=true
      if not data.has("charted"): discover(point.p)
  if powered():
   var deadline=data.get("active_until",0.)
   if g.records.is_number(deadline) and deadline>g.elapsed:
    active_until=minf(deadline,g.elapsed+DURATION)
    ready_at=active_until+g.Clock.DAY
   else:
    var ready=data.get("ready_at",0.)
    if g.records.is_number(ready): ready_at=clampf(ready,0.,g.elapsed+g.Clock.DAY)
  var marks=data.get("pins",[])
  if marks is Array:
   for row in marks:
    if not row is Array or row.size()!=5 or not g.records.numbers([row[0],row[1],row[3]]): continue
    if not row[2] is String or row[2].strip_edges()=="" or not row[4] is bool: continue
    if row[3]!=floor(row[3]) or row[3]<0 or row[3]>=PIN_ICONS.size(): continue
    add_pin(Vector2(row[0],row[1]),row[2],int(row[3]),row[4])
  # Migrate a manual pin, but discard the old automatic station destination.
  var old=data.get("pin",[])
  if not data.has("pins") and g.records.numbers(old) and old.size()==2:
   var p=Vector2(old[0],old[1])
   if not p.is_equal_approx(g.world.layout.station): add_pin(p,"Pin",4,true)

 radio.restore(data.get("distress") if data is Dictionary else null)

func tick():
 var p=here()
 discover(p)
 if not g.world.rescued: return
 var moved=p.distance_to(last)
 if moved>=50.:
  last=p
  var id=g.world.wilds.index_at(p)
  if area!=id and area!=-1: g.say("Entering "+Wilds.NAMES[id]+".",4.,"SUIT   /   SURVEY")
  area=id
  reveal(p,370.)
  if p.distance_to(since_herd)>350.:
   since_herd=p
   # Refresh distant wildlife while leaving companions and carcasses alone.
   if fmod(g.elapsed,g.Clock.DAY)<g.Clock.SUNSET-26. and not g.creatures.all.any(func(c):return not c.pet and c.state!="dead" and c.position.distance_to(g.pos)<100.):
    g.creatures.clear_wild(false)
    g.creatures.spawn_herd()
 if not g.diagnostic: g.rescue.chart.advance(self,900)
 survey(p)

func survey(p):
 focus={}
 var id=Wilds.cell(p)
 var reach=65.
 if powered(): reach=480. if g.scanner>0. else 290.
 var cells=ceili(reach/Wilds.TILE)
 var detected=false
 for x in range(-cells,cells+1):
  for y in range(-cells,cells+1):
   var k=id+Vector2i(x,y)
   var s=g.world.wilds.site(k)
   if not s: continue
   var dist=s.p.distance_to(p)
   if dist>reach: continue
   var key=Wilds.code(k)
   if dist<=65.:
    signals.erase(key)
    known[key]=s
    if dist<4.9: focus={"key":key,"site":s}
   elif not known.has(key) and not signals.has(key):
    signals[key]=s
    detected=true
 if detected: pending_signal=true
 if pending_signal and g.message_time<=0.:
  pending_signal=false
  if not signals.is_empty(): g.say("I marked an unidentified signal on your map. Get closer for a reading.",5.)

func prompt():
 var contact=radio.prompt()
 if contact!="": return contact
 if not focus or visited.has(focus.key): return ""
 return {1:"E    Recover survey cargo",2:"E    Download regional scan",4:"E    Survey the cave core"}[focus.site.kind]

func interact():
 if radio.interact(): return true
 if prompt()=="": return false
 var point=focus.site
 visited[focus.key]=true
 match point.kind:
  1:
   g.bag[0]+=8
   g.bag[1]+=6
   g.bag[3]+=2
   g.bag[4]+=1
   g.say("Cargo recovered. 8 timber, 6 stone, 2 alloy and a flux crystal.",5.)
  4:
   g.bag[4]+=3
   g.say("Cave core sampled. Three flux crystals recovered.",5.)
  2:
   reveal(point.p,2400.)
   var id=Wilds.cell(point.p)
   for x in range(-14,15):
    for y in range(-14,15):
     var k=id+Vector2i(x,y)
     var s=g.world.wilds.site(k)
     var key=Wilds.code(k)
     if s and not known.has(key) and s.p.distance_to(point.p)<2400.: signals[key]=s
   g.say("Survey restored. I’ve mapped the surrounding terrain and marked potential signals.",6.)
 g.save_game()
 return true

func pad_record(key):
 if not (key is String) or not key.begins_with("pad:"): return null
 if not key.substr(4).is_valid_int(): return null
 var idx=int(key.substr(4))
 if idx<0 or idx>=g.builder.transit_pads.size(): return null
 return g.builder.transit_pads[idx]

# Three crystals make a base portal, which opens the map. One crystal takes you straight to the nearest base.
func is_base(rec): return g.builder.transit_model.PADS[rec.id].base
func at_base():
 var rec=pad_near(0.)
 return rec and is_base(rec)

func base_key(p=here()):
 var best=""
 var far=INF
 for i in g.builder.transit_pads.size():
  var rec=g.builder.transit_pads[i]
  var d=p.distance_to(Vector2(rec.pos.x,rec.pos.z))
  if is_base(rec) and d<far:
   far=d
   best="pad:%d"%i
 return best

# The pad you are on, or within a margin of
func pad_near(margin,low=.3,high=.35):
 for rec in g.builder.transit_pads:
  var d=g.pos-rec.pos
  var pad=g.builder.transit_model.PADS[rec.id]
  if d.y>-low and d.y<pad.stand+high and Vector2(d.x,d.z).length()<pad.reach+margin: return rec
 return null

# Running into an outer pad counts, whichever side you hit
func pad_hit():
 for i in g.player.get_slide_collision_count():
  var body=g.player.get_slide_collision(i).get_collider()
  for rec in g.builder.transit_pads:
   if rec.body==body and not is_base(rec): return rec
 return null

func pad_clear(): return pad_near(.6,3.,3.)==null

# True when a pad sent you somewhere or opened the map
func step_pad():
 if g.builder.transit_pads.is_empty(): return false
 if not armed or g.building:
  armed=not g.building and pad_clear()
  return false
 var rec=pad_near(0.)
 if rec and is_base(rec): rec=pad_near(-.2)
 if not rec: rec=pad_hit()
 if not rec: return false
 armed=false
 if is_base(rec):
  if stations().size()<2:
   g.say("Nowhere to go yet. Each one-crystal pad you build shows up on this map and brings you back here.",6.)
   return false
  g.show_map(true)
  return true
 var key=base_key()
 if key=="":
  g.say("This pad has nowhere to go. Build a Base Waystone where you want it to bring you.",5.)
  return false
 hop(key)
 return true

func pad_prompt():
 var rec=pad_near(1.9,1.5,1.)
 if not rec: return ""
 var again=not armed and not pad_clear()
 var step="Step off, then back on, " if again else "Step on "
 var title=g.builder.piece_def(rec.id).name
 if is_base(rec): return step+"to choose where to go" if stations().size()>1 else title+"    /    Build an outer pad to travel to"
 var key=base_key()
 if key=="": return title+"    /    Needs a Base Waystone to go to"
 return step+"to go to "+pad_record(key).title+"    /    Trip "+g.hud.clock(ceili(pad(key).distance_to(here())/DRIVE_SPEED))

func stations():
 var keys=[]
 for i in g.builder.transit_pads.size(): keys.append("pad:%d"%i)
 return keys

func station_label(key): return pad_record(key).title
func min_jump_dist(_key): return 5.
func pad(key):
 var rec=pad_record(key)
 return Vector2(rec.pos.x,rec.pos.z)

func pad_height(key):
 var rec=pad_record(key)
 return rec.pos.y+g.builder.transit_model.PADS[rec.id].stand+.15

func can_jump(): return at_base() and g.builder.transit_pads.size()>1

func travel(key):
 if not can_jump() or key not in stations(): return false
 if pad(key).distance_to(here())<min_jump_dist(key): return false
 hop(key)
 return true

func hop(key):
 came_from=pad_near(.6,3.,3.)
 var p=pad(key)
 # A linked hop covers known ground. It advances world time, never real playtime.
 var seconds=ceil(p.distance_to(here())/DRIVE_SPEED)
 end_drive()
 g.elapsed+=seconds
 g.food.tick(seconds)
 g.creatures.clear_wild()
 g.creatures.herd_day=-1
 for s in g.combat.shots: s.node.queue_free()
 g.combat.shots.clear()
 g.resume_play()
 var rec=pad_record(key)
 arrive(Vector3(p.x,pad_height(key),p.y),rec)
 g.climate(0.)
 g.find_target()
 g.say("Link complete. Travel time "+g.hud.clock(seconds)+".",4.)
 g.save_game()

# Recovery never depends on a station or a temporary pad index.
func recover():
 end_drive()
 # A player may have built over the original landing. Check the actual body
 # in the current physics frame before moving back from a distant region.
 var spawn=g.world.ground(g.SPAWN.x,g.SPAWN.z)+Vector3.UP*.15
 var origin=spawn
 for i in 129:
  var d=Vector2.from_angle(i*2.399963)*sqrt(i)*1.1
  var at=g.world.ground(origin.x+d.x,origin.z+d.y)+Vector3.UP*.15
  if not g.player.test_move(Transform3D(Basis.IDENTITY,at+g.position),Vector3.UP*.01,null,.001,true):
   spawn=at
   break
 arrive(spawn,null)

func arrive(at,rec):
 focus={}
 g.set_player_pos(at)
 g.strider.calm()
 g.mother.calm()
 g.stormback.calm()
 g.combat.shove=Vector3.ZERO
 armed=false
 g.yaw=0.
 # Face the open side of a pad, so running on doesn't take you into its crystals
 if rec:
  var way=g.builder.transit_model.PADS[rec.id].way.rotated(Vector3.UP,rec.rot_y)
  g.yaw=atan2(-way.x,-way.z)
 g.pitch=0.
 g.update_camera()
 since_herd=here()
 area=-1
 tick()

func route():
 if not powered() and here().length()<900.: return {"p":Vector2(g.strider.p.x,g.strider.p.z),"label":"STRIDER"}
 return {}

func objective():
 var cook=g.rescue.cook
 var hers=g.rescue.seven.objective()
 if hers and (g.world.wilds.index_at(here())==2 or cook.stage in [cook.WAITING,cook.HOME]): return hers
 if cook.stage==cook.ESCORT: return ["Escort Bodd home","Assign a bed at a Settlement Core"]
 if cook.stage==cook.FILTER: return ["Old Mother Cap","E near her to take the filter organ"]
 if cook.stage==cook.ORGAN: return ["Build Bodd’s respirator","Workbench   /   Tools"]
 if cook.stage==cook.READY and radio.contacted.has(1): return ["Return to Breakwater",cook.return_bearing()+"   /   Fit respirator"]
 var p=here()
 if not powered() and p.length()<900.:
  if g.strider.low(): return ["Cut the relay free","Hold E at the Strider’s shoulder"]
  return ["Run down the Strider","It has your relay   /   Orange light"]
 var id=g.world.wilds.index_at(p)
 var land=g.world.land
 var sub=land.LABELS[land.dominant(land.weights(p))] if id==0 else Wilds.ZONES[id][g.world.wilds.zone_at(p)]
 return [Wilds.NAMES[id],sub+"   /   Q   Scan"]

func distance_text(d):
 return "%.1f km"%(d/1000.) if d>=1000. else "%d m"%ceili(d)
