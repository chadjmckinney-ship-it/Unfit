extends RefCounted

# Three crystals open the map. One crystal goes straight to the nearest base, with no key and no menu.
static func verify(g):
 var b=g.builder
 var t=g.trip
 var kept={"elapsed":g.elapsed,"pads":b.transit_pads.size(),"warmth":g.warmth}
 assert(kept.pads==0)
 var cost=func(id): return b.piece_def(id).cost
 for i in 6:
  assert(cost.call("waystone_pad")[i]==cost.call("waystone_field")[i]*2)
  assert(cost.call("transit_hub")[i]==cost.call("transit_pad")[i]*2)
 assert(cost.call("waystone_pad")[3]==0)
 var put=func(id,x,z):
  var p=g.world.ground(x,z)
  p.y=b.transit_model.seat(g.world,id,p).y
  return b.place_piece(id,p,.7)
 var stand=func(rec,off): 
  g.mode="play"
  g.set_player_pos(rec.pos+Vector3(off,b.transit_model.PADS[rec.id].stand,0.))
  return t.step_pad()
 var away=func(rec):
  assert(not stand.call(rec,2.) and t.armed)
 var near=func(rec): return g.pos.distance_to(rec.pos)<.5
 # A disk with no base says so and leaves you there
 var disk=put.call("transit_pad",-60.,40.)
 away.call(disk)
 assert(not stand.call(disk,.2) and near.call(disk) and t.pad_prompt().contains("Needs a Base Waystone"))
 # With one, stepping on is all it takes, and you land facing the open side
 var home=put.call("waystone_pad",20.,-60.)
 var second=put.call("transit_hub",140.,90.)
 away.call(disk)
 assert(t.pad_prompt().contains(home.title) and g.near_fixture()=="")
 var before=g.elapsed
 assert(stand.call(disk,.4) and g.mode=="play" and near.call(home))
 assert(g.elapsed>before+5. and absf(Vector3(-sin(g.yaw),0,-cos(g.yaw)).angle_to(Vector3.BACK.rotated(Vector3.UP,.7)))<.01)
 # Landing on a pad never sets it off, and neither does building on one
 assert(not t.step_pad() and g.mode=="play")
 g.building=true
 away_build(g,t,home)
 g.building=false
 assert(not t.step_pad() and g.mode=="play")
 # Off and on again opens the map, which can send you to any pad
 away.call(home)
 assert(stand.call(home,.3) and g.mode=="map" and t.can_jump())
 g.resume_play()
 assert(not t.step_pad() and g.mode=="play")
 assert(t.travel("pad:%d"%b.transit_pads.find(disk)) and near.call(disk) and not t.step_pad())
 # The nearest base wins, the map is only at a base, and jumping over a pad does nothing
 var east=put.call("transit_pad",150.,50.)
 away.call(east)
 assert(not t.can_jump())
 g.set_player_pos(east.pos+Vector3.UP*.9)
 assert(not t.step_pad() and stand.call(east,0.) and near.call(second))
 # Sprinting into the crystal or a tall downhill side is as good as stepping on
 await g.get_tree().physics_frame
 for go in [[east,Vector3(1.,0,-1.)],[east,Vector3(-1.,0,1.)]]:
  var way=go[1].normalized().rotated(Vector3.UP,.7)
  var at=go[0].pos+way*2.6
  g.set_player_pos(g.world.ground(at.x,at.z)+Vector3.UP*.05)
  t.armed=true
  var gone=false
  for i in 60:
   if gone: break
   g.move_player(1./60.,-way,true)
   await g.get_tree().physics_frame
   gone=t.step_pad()
  assert(gone and near.call(second))
 # Names stay different after one is taken down
 b.remove_piece(disk)
 var next=put.call("waystone_field",-60.,40.)
 assert([home,second,east].all(func(rec): return rec.title!=next.title))
 away.call(next)
 assert(stand.call(next,.3) and near.call(home))
 for rec in [second,east,next]: b.remove_piece(rec)
 verify_list(g,home,put,stand)
 b.remove_piece(home)
 assert(t.base_key()=="" and t.pad_prompt()=="")
 g.elapsed=kept.elapsed
 g.warmth=kept.warmth
 g.set_player_pos(g.SPAWN)
 g.yaw=0.
 g.update_camera()
 g.climate(0.)
 g.find_target()
 g.save_game()
 print("PASS base portals, outer pads home without a menu, step off to rearm, clustered destinations and names")

static func away_build(g,t,rec):
 g.set_player_pos(rec.pos+Vector3(3.,.2,0.))
 assert(not t.step_pad() and not t.armed)
 g.set_player_pos(rec.pos+Vector3(0.,.2,0.))
 assert(not t.step_pad() and not t.armed)

# The base Waystone opens one destination. A cluster can select any other stop.
static func verify_list(g,home,put,stand):
 var t=g.trip
 g.hud.map_layout()
 var chart=g.rescue.chart
 var list=chart.list
 var key=func(code,letter=""):
  var e=InputEventKey.new()
  e.keycode=code
  e.pressed=true
  if letter!="": e.unicode=letter.unicode_at(0)
  chart.handle(g,e)
 var mouse=func(p):
  var e=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT
  e.pressed=true
  e.position=p*g.hud.factor+g.hud.offset_hud
  chart.handle(g,e)
  e.pressed=false
  chart.handle(g,e)
 var pads=range(14).map(func(i): return put.call(["transit_pad","waystone_field"][i%2],-150.+i*22.,-150.+(i*37)%90))
 var name_of=func(): return t.pad_record(list.key()).title
 # Coming home from a far pad, that pad is the one it offers
 g.set_player_pos(pads[3].pos+Vector3(4.,.2,0.))
 assert(not t.step_pad() and t.armed and stand.call(pads[3],0.) and g.pos.distance_to(home.pos)<.5)
 g.set_player_pos(home.pos+Vector3(4.,.2,0.))
 assert(not t.step_pad() and t.armed and stand.call(home,0.) and g.mode=="map")
 assert(name_of.call()==pads[3].title and list.is_here(t,list.stops[0]) and chart.panel=="travel")
 var far=list.stops.map(func(s): return t.pad(s).distance_to(t.here()))
 for i in far.size()-1: assert(far[i]<=far[i+1])
 # Keyboard, next stop and direct selection in a crowded cluster.
 key.call(KEY_DOWN)
 mouse.call(chart.PREV.get_center())
 assert(name_of.call()==pads[3].title)
 key.call(KEY_ESCAPE)
 assert(chart.panel=="" and g.mode=="map")
 chart.zoom=4
 chart.markers.collect(chart,g)
 var group=chart.markers.groups.filter(func(it): return it.items.any(func(m): return m.kind=="pad" and m.id==list.stops[2]))[0]
 mouse.call(group.at)
 assert(chart.panel=="cluster")
 var idx=0
 for it in chart.markers.choices:
  if it.kind=="pad" and it.id==list.stops[2]: break
  idx+=1
 for i in maxi(0,idx-5): key.call(KEY_DOWN)
 mouse.call(chart.markers.box.position+Vector2(60,50+32*(idx-chart.markers.top)))
 assert(list.chosen==2 and g.mode=="map" and chart.panel=="travel")
 # A new name, with letters that are map keys. Escape keeps the old one, and so does an empty box.
 var rec=t.pad_record(list.key())
 var old=rec.title
 key.call(KEY_R,"r")
 for i in 30: key.call(KEY_BACKSPACE)
 key.call(KEY_ENTER)
 assert(rec.title==old and list.typing==null)
 mouse.call(chart.RENAME.get_center())
 key.call(KEY_M,"m")
 key.call(KEY_ESCAPE)
 assert(rec.title==old and g.mode=="map")
 key.call(KEY_R,"r")
 for i in 30: key.call(KEY_BACKSPACE)
 for letter in "Mum's mine, far cliff edge": key.call(KEY_M if letter=="m" else KEY_SPACE,letter)
 assert(g.mode=="map")
 key.call(KEY_ENTER)
 assert(rec.title=="Mum's mine, far cliff ed" and g.mode=="map")
 var saved=g.records.read_slot(g.save_path)
 assert(saved.pieces.any(func(row): return row.get("title","")==rec.title))
 var broken=saved.duplicate(true)
 for row in broken.pieces: if row.get("title","")==rec.title: row.title=4
 assert(g.records.readable(saved) and not g.records.readable(broken))
 # Travel still requires confirmation.
 mouse.call(chart.GO.get_center())
 assert(g.mode=="play" and g.pos.distance_to(rec.pos)<.5)
 for pad in pads: g.builder.remove_piece(pad)
