extends "res://scroll_menu.gd"
# The Kiln fires brick, roof tile and Stormglass panes, one load a minute, and keeps going while you are away.
const Model=preload("res://kiln_model.gd")
const LIMIT=20
const SECONDS=60.
const ITEMS={
 "brick":{"make":4,"need":{"clay":2,"timber":1}},
 "roof_tile":{"make":2,"need":{"clay":2,"salt":1,"timber":1}},
 "stormglass_pane":{"make":1,"need":{"stormglass":2,"timber":1}}}
const ICE=Color("88ffe2")
const AMBER=Color("ffbc78")
const DIM=Color("abc4cd")
const WHITE=Color("edf6f6")
const INK=Color("071925")
const RED=Color("ff9884")
var station=null
var picks={}
var one
var all
var cancel
var take
var close
var notice=""
var choice="brick"
var available=0
var linked=false
var first_load=false

static func install(rec):
 rec.merge({"queue":[],"ready":{},"due":0.,"heat":0.})
 rec.fire=rec.node.get_node("Fire")
 rec.shell=rec.node.get_node("Kiln")

static func loads(rec):
 var n=0
 for id in rec.ready: n+=rec.ready[id]/ITEMS[id].make
 return n

static func busy(rec): return rec.queue.size()+loads(rec)>0

static func light(rec):
 for id in ITEMS:
  var part=rec.node.get_node(id)
  part.visible=rec.ready.has(id)
  part.get_node("Solid").collision_layer=2 if part.visible else 0

static func aimed(g):
 var start=g.cam.global_position
 var ray=PhysicsRayQueryParameters3D.create(start,start-g.cam.global_basis.z*3.6,3)
 var hit_=g.get_world_3d().direct_space_state.intersect_ray(ray)
 if hit_ and hit_.collider.has_meta("piece"):
  var rec=hit_.collider.get_meta("piece")
  if rec.id==Model.ID: return rec
 return null

static func title(g,id): return g.inventory.defs[id].name.to_lower()

static func prompt(g,rec):
 var s="E    Kiln"
 if rec.queue: s+="    /    %s, %ds left"%[title(g,rec.queue[0]),ceili(maxf(0.,rec.due-g.elapsed))]
 var done=[]
 for id in ITEMS:
  if rec.ready.has(id): done.append("%d %s"%[rec.ready[id],title(g,id)])
 if done: s+="    /    "+", ".join(done)+" ready"
 return s

func burning(rec): return not rec.queue.is_empty() or game.rescue.seven.firing(rec)

# Due times are on the world's clock, so sleep and travel count. While you stand looking
# at the screen the Kiln burns on by itself, as the forge does.
func tick(g,dt,inspecting=0.):
 for rec in g.builder.kilns:
  if rec.queue:
   rec.due-=inspecting
   while rec.queue and rec.due<=g.elapsed:
    var id=rec.queue.pop_front()
    rec.ready[id]=rec.ready.get(id,0)+ITEMS[id].make
    rec.due=rec.due+SECONDS if rec.queue else 0.
    light(rec)
    ring(g,rec,id)
    if rec==station: refresh()
  if rec.pos.distance_squared_to(g.pos)>6400.: continue
  var on=burning(rec)
  rec.heat=move_toward(rec.heat,1. if on else 0.,maxf(dt,inspecting)*.45)
  rec.fire.visible=on
  for child in rec.fire.get_children():
   if child is CPUParticles3D: child.emitting=on
  rec.shell.set_instance_shader_parameter("heat",rec.heat)
  if on: rec.fire.get_node("Glow").light_energy=rec.heat*(1.15+.10*sin(g.elapsed*6.1)+.06*sin(g.elapsed*11.3))

func ring(g,rec,id):
 if g.weather.audio and g.weather.audio.workshop.audible(g,rec.pos): g.weather.audio.workshop.fired(id,rec.pos+Vector3.UP*.8)

func setup(g):
 setup_grid(g,Rect2(),Vector2(900,548))
 grid.hide()
 for id in ITEMS: picks[id]=hit(237,236+picks.size()*64,376,58,choose.bind(id))
 one=hit(237,462,182,46,enqueue.bind(false))
 all=hit(431,462,182,46,enqueue.bind(true))
 cancel=hit(237,520,376,40,cancel_queue)
 take=hit(669,499,374,61,collect)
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
 available=LIMIT-station.queue.size()-loads(station)
 for id in ITEMS[choice].need: available=mini(available,held(id)/ITEMS[choice].need[id])
 one.disabled=available<1
 all.disabled=available<1
 cancel.disabled=station.queue.is_empty()
 take.disabled=station.ready.is_empty()
 for b in [one,all,cancel,take]: b.mouse_default_cursor_shape=CURSOR_ARROW if b.disabled else CURSOR_POINTING_HAND

func held(id):
 var inv=game.inventory
 return inv.stock()[0] if id=="timber" else inv.stash(id)

func choose(id):
 choice=id
 notice=""
 refresh()

func enqueue(maximum):
 if game.mode!="forge" or not station: return
 refresh()
 if available==0: return
 var count=available if maximum else 1
 var cost={}
 for id in ITEMS[choice].need: cost[id]=ITEMS[choice].need[id]*count
 if not game.inventory.pay(cost): return
 if station.queue.is_empty():
  station.due=game.elapsed+SECONDS
  if game.weather.audio: game.weather.audio.workshop.play_at("Ignition",station.pos+Vector3.UP*.8)
 for i in count: station.queue.append(choice)
 notice=""
 changed()

func cancel_queue():
 if game.mode!="forge" or not station or not station.queue: return
 for load_ in station.queue:
  for id in ITEMS[load_].need: game.inventory.give(id,ITEMS[load_].need[id])
 station.queue.clear()
 station.due=0.
 notice="Inputs returned. Any overflow is in a cargo bag at your feet."
 changed()

# Take what fits, a load at a time
func collect():
 if game.mode!="forge" or not station or not station.ready: return
 var got=[]
 for id in ITEMS:
  var n=0
  while station.ready.has(id) and game.inventory.pay({},id,ITEMS[id].make,true):
   n+=ITEMS[id].make
   station.ready[id]-=ITEMS[id].make
   if station.ready[id]==0: station.ready.erase(id)
  if n: got.append("%d %s"%[n,title(game,id)])
 light(station)
 if got.is_empty():
  notice="Make room in your pack. Finished loads stay on the ledge."
  return
 notice="Collected "+", ".join(got)+"."
 if station.ready: notice+=" Your pack is full."
 if not first_load:
  first_load=true
  game.say("Your species looked at mud and thought of houses. I have no notes.",7.)
 changed()

func changed():
 refresh()
 if not game.save_game(): notice="Could not save the Kiln’s progress. Check disk space."

func button(b,title_,primary=false):
 var bg=ICE if primary else Color("234454")
 var fg=INK if primary else WHITE
 if b.disabled:
  bg=Color("193441")
  fg=Color("849ba5")
 elif b.is_hovered():
  bg=Color("c2fff1")
  fg=INK
 draw_rect(b.get_rect(),bg)
 text_at(b.position.x,b.position.y+b.size.y*.5+6,title_,17,fg,hud.bold,b.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func _draw():
 if not visible or not station: return
 var area=get_viewport_rect().size/scale
 var defs=game.inventory.defs
 draw_rect(Rect2((size-area)*.5,area),Color("020e1ab5"))
 box(198,94,884,532,INK)
 box(198,94,884,3,AMBER)
 tag(237,129,"CRAFTING   /   BRICK, TILE AND GLASS",AMBER)
 text_at(237,166,"Kiln",32,WHITE,hud.bold)
 button(close,"Close")
 box(237,189,806,1,Color("345563"))
 tag(237,221,"CHOOSE A LOAD   /   "+("PACK + STORAGE" if linked else "IN YOUR PACK"))
 tag(669,221,"PRODUCTION",AMBER)
 box(640,211,1,349,Color("345563"))
 for id in ITEMS:
  var b=picks[id]
  var p=b.position
  box(p.x,p.y,376,58,Color("183e4b") if id==choice or b.is_hovered() else Color("112e3d"))
  if id==choice: draw_rect(b.get_rect().grow(-1),ICE,false,2.)
  game.pack.draw_material(self,id,p+Vector2(34,29))
  text_at(p.x+70,p.y+25,defs[id].name,18,WHITE,hud.bold)
  text_at(p.x+70,p.y+46,"Makes %d"%ITEMS[id].make,15,DIM)
  # What it takes, and what you have of each
  var x=p.x+366
  var need=ITEMS[id].need.keys()
  need.reverse()
  for part in need:
   var ok=held(part)>=ITEMS[id].need[part]
   x-=72
   text_at(x,p.y+25,defs[part].name,14,DIM,hud.regular,72,HORIZONTAL_ALIGNMENT_RIGHT)
   text_at(x,p.y+46,"%d / %d"%[held(part),ITEMS[id].need[part]],15,ICE if ok else RED,hud.mono,72,HORIZONTAL_ALIGNMENT_RIGHT)
 text_at(237,448,"Clay and salt: the pan.   Stormglass: the spires.",16,DIM)
 button(one,"Fire 1 load",true)
 button(all,"Fire all (%d)"%maxi(0,available))
 button(cancel,"Cancel and return inputs")
 var left=clampf(station.due-game.elapsed,0.,SECONDS)
 text_at(669,263,"Firing "+title(game,station.queue[0]) if station.queue else "Cold",24,WHITE,hud.bold,280)
 text_at(895,263,"%d queued"%station.queue.size(),17,DIM,hud.mono,148,HORIZONTAL_ALIGNMENT_RIGHT)
 box(669,281,374,9,Color("254653"))
 if station.queue: box(669,281,374*(1.-left/SECONDS),9,AMBER)
 text_at(669,317,"Out in %d s"%ceili(left) if station.queue else "A load takes 60 seconds.",17,DIM)
 var y=336
 for id in ITEMS:
  var n=station.ready.get(id,0)
  box(669,y,374,46,Color("112e3d"))
  game.pack.draw_material(self,id,Vector2(699,y+23),.75)
  text_at(732,y+30,defs[id].name,18,WHITE if n else DIM,hud.bold)
  text_at(910,y+31,str(n),24,AMBER if n else DIM,hud.bold,118,HORIZONTAL_ALIGNMENT_RIGHT)
  y+=51
 button(take,"Collect all",true)
 var footer="The Kiln keeps burning while you explore.    /    E or Esc to close"
 if station.queue.size()+loads(station)>=LIMIT: footer="Kiln full. Collect finished loads to free space."
 text_at(237,598,notice if notice!="" else footer,16,AMBER if notice!="" else DIM)
