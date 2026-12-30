extends "res://scroll_menu.gd"
# Every forge: the Frontier Field Forge makes alloy, and the Brick Forge makes iron. A batch a minute, away or not.

const LIMIT=20
const SECONDS=60.
const PULSE_RATE=3.7
const ORE=3
const FUEL=2
const WORKS={
 "forge":{"title":"Frontier Field Forge","ore":"alloy_ore","fuel":"timber","burns":FUEL,"makes":"hull_alloy","name":"alloy",
  "how":"3 ore + 2 timber make 1 alloy in 60 seconds.","where":"Scan for rusty seams in the Capwood.",
  "line":"You have reconstructed four thousand years of metallurgy in an afternoon. I am revising my assessment of your species."},
 "brick_forge":{"title":"Brick Forge","ore":"iron_ore","fuel":"cinderwood","burns":1,"makes":"iron","name":"iron",
  "how":"3 ore + 1 Cinderwood make 1 iron in 60 seconds.","where":"Look for rust bands in the dark outcrops of the Flats.",
  "line":"Iron. Your species named an entire age after it. Most of that age was spent hitting each other. I have braced."}}
const ICE=Color("88ffe2")
const AMBER=Color("ffbc78")
const DIM=Color("abc4cd")
const WHITE=Color("edf6f6")
const INK=Color("071925")
const RED=Color("ff9884")
var station=null
var one
var all
var cancel
var take
var close
var notice=""
var ore=0
var timber=0
var available=0
var linked=false
var first_ingot=false
var first_iron=false
# When the fires were last looked after, on the world's clock
var minded=0.

static func install(rec):
 rec.merge({"queued":0,"ready":0,"due":0.})
 rec.fire=rec.node.get_node("Fire")
 rec.bellows=rec.node.get_node("Bellows")
 rec.ingot=rec.node.get_node("Ingot")
 # Brick that glows, and how hot it is
 rec.shell=rec.node.get_node_or_null("Shell")
 rec.heat=0.

static func light(rec):
 rec.fire.visible=rec.queued>0
 for child in rec.fire.get_children():
  if child is CPUParticles3D: child.emitting=rec.fire.visible
 rec.ingot.visible=rec.ready>0
 rec.ingot.get_node("Solid").collision_layer=2 if rec.ready else 0
 if not rec.queued: rec.bellows.scale.y=1.

static func aimed(g):
 var start=g.cam.global_position
 var ray=PhysicsRayQueryParameters3D.create(start,start-g.cam.global_basis.z*3.6,3)
 var hit=g.get_world_3d().direct_space_state.intersect_ray(ray)
 if hit and hit.collider.has_meta("piece"):
  var rec=hit.collider.get_meta("piece")
  if WORKS.has(rec.id): return rec
 return null

static func prompt(rec,now):
 var s="E    "+WORKS[rec.id].title
 if rec.queued: s+="    /    %ds left"%ceili(maxf(0.,rec.due-now))
 if rec.ready: s+="    /    %d %s ready"%[rec.ready,WORKS[rec.id].name]
 return s

# World deadlines include sleep and travel. While inspecting the forge,
# advance production alone, keeping the same paused survival clock as crafting.
func tick(g,inspecting=0.):
 var since=clampf(g.elapsed-minded,0.,1.)+inspecting
 minded=g.elapsed
 for rec in g.builder.forges:
  if rec.shell: warm(rec,since)
  if rec.queued==0: continue
  rec.due-=inspecting
  if rec.due<=g.elapsed:
   var done=mini(rec.queued,1+floori((g.elapsed-rec.due)/SECONDS))
   rec.queued-=done
   rec.ready+=done
   if g.weather.audio and g.weather.audio.workshop.audible(g,rec.pos):
    g.weather.audio.workshop.play_at("Alloy",rec.pos+Vector3.UP*.8)
   rec.due=rec.due+done*SECONDS if rec.queued else 0.
   light(rec)
   if rec==station: refresh()
  if rec.queued and rec.pos.distance_squared_to(g.pos)<1600.:
   var pulse=.5+.5*sin((rec.due-g.elapsed)*PULSE_RATE)
   rec.bellows.scale.y=.69+.31*pulse
   rec.fire.get_node("Glow").light_energy=(.58+.32*pulse+.09*sin((rec.due-g.elapsed)*33.))*(1.5*rec.heat if rec.shell else 1.)
   # The coals brighten as the air goes in
   if rec.shell: rec.shell.set_instance_shader_parameter("heat",rec.heat*(1.-.22*pulse))

# Brick takes a moment to heat, and longer to go cold
static func warm(rec,dt):
 var to=1. if rec.queued else 0.
 if rec.heat==to: return
 rec.heat=move_toward(rec.heat,to,dt*(.6 if rec.queued else .2))
 rec.shell.set_instance_shader_parameter("heat",rec.heat)

func work(): return WORKS[station.id]
func fuel(): return game.inventory.stock()[0] if work().fuel=="timber" else game.inventory.stash(work().fuel)

func setup(g):
 setup_grid(g,Rect2(),Vector2(900,548))
 grid.hide()
 one=hit(237,452,182,52,enqueue.bind(false))
 all=hit(431,452,182,52,enqueue.bind(true))
 cancel=hit(237,518,376,42,cancel_queue)
 take=hit(669,487,374,61,collect)
 close=hit(932,125,111,40,g.resume_play)

func open(rec):
 station=rec
 notice=""
 show()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 refresh()

func refresh():
 var inv=game.inventory
 linked=not inv.reachable().is_empty()
 ore=inv.stash(work().ore)
 timber=fuel()
 available=mini(LIMIT-station.queued-station.ready,mini(ore/ORE,timber/work().burns))
 one.disabled=available<1
 all.disabled=available<1
 cancel.disabled=station.queued==0
 take.disabled=station.ready==0
 for b in [one,all,cancel,take]:
  b.mouse_default_cursor_shape=CURSOR_ARROW if b.disabled else CURSOR_POINTING_HAND

func enqueue(maximum):
 if game.mode!="forge" or not station: return
 refresh()
 if available==0: return
 var count=available if maximum else 1
 if not game.inventory.pay({work().ore:count*ORE,work().fuel:count*work().burns}): return
 if station.queued==0:
  station.due=game.elapsed+SECONDS
  if game.weather.audio: game.weather.audio.workshop.play_at("Ignition",station.pos+Vector3.UP*.8)
 station.queued+=count
 light(station)
 notice=""
 changed()

func cancel_queue():
 if game.mode!="forge" or not station or not station.queued: return
 game.inventory.give(work().ore,station.queued*ORE)
 game.inventory.give(work().fuel,station.queued*work().burns)
 station.queued=0
 station.due=0.
 light(station)
 notice="Inputs returned. Any overflow is in a cargo bag at your feet."
 changed()

func collect():
 if game.mode!="forge" or not station or not station.ready: return
 var count=station.ready
 if not game.inventory.pay({},work().makes,count,true):
  notice="Make room in your pack. Finished %s stays in the forge."%work().name
  return
 station.ready=0
 light(station)
 notice="Collected %d %s."%[count,work().name]
 var iron=station.id!="forge"
 if not (first_iron if iron else first_ingot):
  if iron: first_iron=true
  else: first_ingot=true
  game.say(work().line,9.)
 changed()

func changed():
 refresh()
 if not game.save_game(): notice="Could not save forge progress. Check disk space."

func button(b,title,primary=false):
 var bg=ICE if primary else Color("234454")
 var fg=INK if primary else WHITE
 if b.disabled:
  bg=Color("193441")
  fg=Color("849ba5")
 elif b.is_hovered():
  bg=Color("c2fff1")
  fg=INK
 draw_rect(b.get_rect(),bg)
 text_at(b.position.x,b.position.y+b.size.y*.5+6,title,17,fg,hud.bold,b.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func _draw():
 if not visible or not station: return
 var area=get_viewport_rect().size/scale
 var w=work()
 draw_rect(Rect2((size-area)*.5,area),Color("020e1ab5"))
 box(198,94,884,532,INK)
 box(198,94,884,3,AMBER)
 tag(237,129,"CRAFTING   /   METALWORK",AMBER)
 text_at(237,166,w.title,32,WHITE,hud.bold)
 button(close,"Close")
 box(237,189,806,1,Color("345563"))
 tag(237,223,"PACK + STORAGE" if linked else "IN YOUR PACK")
 tag(669,223,"PRODUCTION",AMBER)
 box(640,211,1,349,Color("345563"))
 for row in [[w.ore,ore,ORE],[w.fuel,timber,w.burns]]:
  var y=273 if row[0]==w.ore else 339
  box(237,y-35,376,58,Color("112e3d"))
  game.pack.draw_material(self,row[0],Vector2(271,y-6))
  text_at(307,y,game.inventory.defs[row[0]].name,20,WHITE,hud.bold)
  text_at(465,y,"%d / %d"%[row[1],row[2]],18,ICE if row[1]>=row[2] else RED,hud.mono,130,HORIZONTAL_ALIGNMENT_RIGHT)
 text_at(237,403,w.how,17,DIM)
 text_at(237,428,w.where,16,DIM)
 button(one,"Queue 1",true)
 button(all,"Queue all (%d)"%available)
 button(cancel,"Cancel and return inputs")
 var left=clampf(station.due-game.elapsed,0.,SECONDS)
 text_at(669,273,"Smelting" if station.queued else "Idle",26,WHITE,hud.bold)
 text_at(875,273,"%d queued"%station.queued,18,DIM,hud.mono,168,HORIZONTAL_ALIGNMENT_RIGHT)
 box(669,295,374,9,Color("254653"))
 if station.queued: box(669,295,374*(1.-left/SECONDS),9,AMBER)
 text_at(669,337,"Next ingot in %d s"%ceili(left) if station.queued else "Queue a batch to light the coals.",18,DIM)
 box(669,376,374,86,Color("112e3d"))
 game.pack.draw_material(self,w.makes,Vector2(712,419))
 text_at(754,413,game.inventory.defs[w.makes].name,21,WHITE,hud.bold)
 text_at(754,439,"Ready to collect",17,DIM)
 text_at(910,431,str(station.ready),32,AMBER,hud.bold,112,HORIZONTAL_ALIGNMENT_RIGHT)
 button(take,"Collect "+w.name,true)
 var footer="The forge keeps working while you explore.    /    E or Esc to close"
 if station.queued+station.ready==LIMIT: footer="Forge full. Collect finished %s to free space."%w.name
 text_at(237,598,notice if notice!="" else footer,16,AMBER if notice!="" else DIM)
