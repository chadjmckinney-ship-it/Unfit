extends RefCounted
const Wilds=preload("res://wilds.gd")
const HOME="Home"
const ATLAS_CELL=125.
const DRIVE_SPEED=10.5
var g
var known={}
var visited={}
var scanned={}
var last=Vector2(999999,999999)
var focus={}
var nearest={}
var direction=Vector2.ZERO
var has_pin=false
var driving=false
var relay=HOME
var drive_ready=false
var area=-1
var since_herd=Vector2.ZERO

func setup(game):
 g=game
 reveal(Vector2.ZERO,420.)

# Stations and the suit drive run off the long-range relay, and the Strider has it
func powered(): return g.strider.relay
func got_relay():
 drive_ready=true
 if g.world.rescued: open_world()
func had_network(data):
 if not data is Dictionary or not data.get("visited",[]) is Array: return false
 for code in data.get("visited",[]):
  if not code is String: continue
  var point=g.world.wilds.site(Wilds.decode(code))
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
    scanned[c]=true

func serialize():
 return {"map":scanned.keys().map(func(id):return Wilds.code(id)),"known":known.keys(),"visited":visited.keys(),"relay":relay,"pin":[direction.x,direction.y] if has_pin else []}

func restore(data):
 scanned.clear()
 known.clear()
 visited.clear()
 drive_ready=powered()
 driving=false
 has_pin=false
 area=-1
 focus={}
 nearest={}
 relay=HOME
 last=Vector2(999999,999999)
 since_herd=here()
 reveal(Vector2.ZERO,420.)
 if data is Dictionary:
  for key in ["map","known","visited"]:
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
    known[s]=point
    if key=="visited":
     visited[s]=true
     if point.kind in [0,3]: drive_ready=true
  var pin=data.get("pin",[])
  if g.records.numbers(pin) and pin.size()==2:
   direction=g.world.confine(Vector2(pin[0],pin[1]))
   has_pin=true
  var saved=data.get("relay",HOME)
  if saved is String and visited.has(saved) and known[saved].kind in [0,3]: relay=saved
 if g.world.rescued:
  open_world(not data is Dictionary)

func open_world(place_pin=true):
 var first=g.world.wilds.first_cell
 known[Wilds.code(first)]=g.world.wilds.site(first)
 if powered() and place_pin and visited.is_empty() and not has_pin: set_pin(g.world.layout.station)

func set_pin(p):
 direction=g.world.confine(p)
 has_pin=true

func tick():
 if not g.world.rescued: return
 var p=here()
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
 if has_pin and p.distance_to(direction)<8.: has_pin=false
 focus={}
 nearest={}
 var id=Wilds.cell(p)
 var best=480. if g.scanner>0 else 290.
 for x in range(-3,4):
  for y in range(-3,4):
   var k=id+Vector2i(x,y)
   var s=g.world.wilds.lookup(k)
   if not s: continue
   var dist=s.p.distance_to(p)
   if dist>(480. if g.scanner>0 else 290.): continue
   var key=Wilds.code(k)
   known[key]=s
   if dist<best and not visited.has(key):
    best=dist
    nearest=s
   if dist<4.9:
    focus={"key":key,"site":s}
 if driving and (g.building or g.combat.blocking): driving=false

func active_station():
 return focus and focus.site.kind in [0,3] and visited.has(focus.key)

func home_pad():
 return g.world.rescued and here().distance_to(g.world.WRECK)<16.

func prompt():
 if not focus: return ""
 if visited.has(focus.key):
  if focus.site.kind in [0,3]: return "E    Waystation travel    /    R    Rest until morning"
  return ""
 if focus.site.kind in [0,3] and not powered(): return "Dead station    /    It needs your long-range relay"
 return ["E    Link waystation and suit drive","E    Recover survey cargo","E    Download regional scan","E    Check in at the settlement","E    Survey the cave core"][focus.site.kind]

func interact():
 if prompt()=="": return false
 if visited.has(focus.key):
  relay=focus.key
  g.show_map(true)
  return true
 var point=focus.site
 if point.kind in [0,3] and not powered():
  g.say("No power. This runs off your ship’s long-range relay. The Strider in the Basin is still wearing it.",6.)
  return true
 visited[focus.key]=true
 match point.kind:
  0,3:
   drive_ready=true
   relay=focus.key
   if focus.key==Wilds.code(g.world.wilds.first_cell):
    for id in g.world.layout.leads: known[Wilds.code(id)]=g.world.wilds.site(id)
   if point.kind==3:
    g.food.pantry.broth+=2
    g.say("The settlement depot is on the network. They left two servings of broth. Rest here after dark.",7.)
   else: g.say("Waystation linked. V toggles your suit drive. Press E here to travel, or R after sunset to sleep.",8.)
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
     if s and s.p.distance_to(point.p)<2400.: known[Wilds.code(k)]=s
   g.say("Survey restored. I’ve mapped nearby stations, ruins and wrecks.",6.)
 g.save_game()
 return true

func toggle_drive():
 if not drive_ready:
  g.say("The suit drive needs your long-range relay. It’s the orange light on the Strider’s back.",5.)
  return
 driving=not driving
 g.say("Suit drive engaged. V to walk." if driving else "Suit drive disengaged.",2.5)

func stations():
 var keys=[HOME]
 for key in visited:
  if known[key].kind in [0,3]: keys.append(key)
 return keys

func pad(key):
 return Vector2(g.SPAWN.x,g.SPAWN.z) if key==HOME else known[key].p+Vector2(0.,4.)

func can_jump():
 return drive_ready and (active_station() or home_pad())

func travel(key):
 if not can_jump() or key not in stations(): return false
 var p=pad(key)
 if p.distance_to(here())<16.: return false
 # A linked hop covers known ground. It advances world time, never real playtime.
 var seconds=ceil(p.distance_to(here())/DRIVE_SPEED)
 g.elapsed+=seconds
 g.food.tick(seconds)
 g.creatures.clear_wild()
 g.creatures.herd_day=-1
 for s in g.combat.shots: s.node.queue_free()
 g.combat.shots.clear()
 relay=key
 driving=false
 has_pin=false
 g.resume_play()
 recover()
 g.climate(0.)
 g.find_target()
 g.say("Link complete. Travel time "+g.hud.clock(seconds)+".",4.)
 g.save_game()
 return true

func recover():
 var p=pad(relay)
 driving=false
 focus={}
 nearest={}
 g.set_player_pos(g.world.ground(p.x,p.y)+Vector3.UP*.15)
 g.strider.calm()
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 since_herd=p
 area=-1
 tick()

func route():
 if has_pin: return {"p":direction,"label":"PIN"}
 if not powered() and here().length()<900.: return {"p":Vector2(g.strider.p.x,g.strider.p.z),"label":"STRIDER"}
 if nearest: return {"p":nearest.p,"label":["RELAY","WRECK","ARRAY","DEPOT","CAVE"][nearest.kind]}
 return {}

func objective():
 var p=here()
 if not powered() and p.length()<900.:
  if g.strider.low(): return ["Cut the relay free","Hold E at the Strider’s shoulder"]
  return ["Run down the Strider","It has your relay   /   Orange light"]
 if visited.is_empty() and p.length()<1100.: return [g.world.layout.pass_name().capitalize()+" pass","Link the Capwood waystation   /   E"]
 var id=g.world.wilds.index_at(p)
 var land=g.world.land
 var sub=land.LABELS[land.dominant(land.weights(p))] if id==0 else Wilds.ZONES[id][g.world.wilds.zone_at(p)]
 return [Wilds.NAMES[id],sub+("   /   V   Walk" if driving else "   /   V   Drive" if drive_ready else "   /   Q   Scan")]

func distance_text(d):
 return "%.1f km"%(d/1000.) if d>=1000. else "%d m"%ceili(d)
