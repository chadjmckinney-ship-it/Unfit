extends SceneTree
# The play screen: the map in the corner, the bars along the bottom, and what each of them must and must not show.
const D=1./30.
var g
var m
var h

func _initialize(): run.call_deferred()

func frames(n):
 for i in n: await process_frame

func along(ahead,right): return g.pos+g.aim*ahead+g.aim.cross(Vector3.UP)*right

func put(kind,ahead,right,state):
 var c=h.spawn(kind,along(ahead,right)) if kind in ["grimmaw","fleetling","shardback"] else h.life.spawn(kind,along(ahead,right))
 c.position=along(ahead,right)
 c.state=state
 return c

func round_():
 m.signs.clear()
 m.sweep=0.
 g.scanner=8.
 for i in 60: m.search(D)

func run():
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.mode="play"
 g.set_player_pos(g.world.ground(0.,-3.))
 g.update_camera()
 m=g.hud.minimap
 h=g.creatures
 h.clear_wild()
 for c in h.all.duplicate(): c.state="gone"
 await frames(3)
 # The top of it is the way you face, and right is right
 for yaw in [0.,1.1,2.9,-2.]:
  g.yaw=yaw
  g.update_camera()
  assert(m.turn(m.flat(along(30.,0.)-g.pos)).is_equal_approx(Vector2(0,-30)))
  assert(m.turn(m.flat(along(0.,30.)-g.pos)).is_equal_approx(Vector2(30,0)))
 # Facing north, N is at the top. Facing east it is on your left
 g.yaw=0.
 g.update_camera()
 assert(m.turn(Vector2.UP).is_equal_approx(Vector2.UP))
 g.yaw=-PI*.5
 g.update_camera()
 assert(m.turn(Vector2.UP).is_equal_approx(Vector2.LEFT))
 print("PASS map turns with you and keeps north")
 # The ground is painted in pieces, and again once you have gone far enough
 var n=0
 while m.ground==null and n<4000:
  m.paint()
  n+=1
 assert(m.ground!=null and m.image==null and n>4)
 var was=m.ground
 m.paint()
 assert(m.ground==was and m.image==null)
 g.set_player_pos(g.world.ground(m.STALE+6.,-3.))
 m.paint()
 assert(m.image!=null and m.ground==was)
 g.set_player_pos(g.world.ground(0.,-3.))
 while m.image!=null: m.paint()
 print("PASS ground painted a little at a time")
 # A scan finds what is alive and not hiding, and only while it runs
 var seen=put("grimmaw",40.,-30.,"roam")
 var pack=put("cinderling",25.,10.,"roam")
 var far=put("grimmaw",m.life_range()+20.,0.,"roam")
 var hiding=[]
 for e in [["drape","hang"],["drape","rustle"],["hushcap","stump"],["shardback","sleep"]]: hiding.append(put(e[0],20.,15.,e[1]))
 g.scanner=0.
 m.signs.clear()
 for i in 90: m.search(D)
 assert(m.signs.is_empty())
 round_()
 assert(m.signs.has(seen.get_instance_id()) and m.signs.has(pack.get_instance_id()))
 assert(not m.signs.has(far.get_instance_id()))
 for c in hiding: assert(not m.signs.has(c.get_instance_id()),c.kind+" "+c.state)
 # Neither following nor staying pets are tracking targets.
 seen.pet=true
 for stay in [false,true]:
  seen.stays=stay
  round_()
  assert(not m.signs.has(seen.get_instance_id()) and m.signs.has(pack.get_instance_id()))
 seen.pet=false
 seen.stays=false
 print("PASS scanner excludes following and staying pets")
 # Once it has moved it is no longer hiding
 hiding[0].state="crawl"
 hiding[2].state="stalk"
 round_()
 assert(m.signs.has(hiding[0].get_instance_id()) and m.signs.has(hiding[2].get_instance_id()))
 # A sign marks where it was, and fades when the scan is over
 var mark=m.signs[seen.get_instance_id()].at
 g.scanner=0.
 seen.position=along(10.,0.)
 m.search(D)
 assert(m.signs[seen.get_instance_id()].at.is_equal_approx(mark))
 for i in 100: m.search(D)
 assert(m.signs.is_empty() and absf(m.reach-m.REACH)<1.)
 # A better scanner reaches further, and never off the edge of the map
 var near=m.life_range()
 g.gear["scanner_mk2"]=true
 assert(m.life_range()>near and m.life_range()<=m.REACH)
 g.gear.erase("scanner_mk2")
 print("PASS scan shows life, not what hides from it")
 # The goal gets out of the way in a fight
 seen.state="lunge"
 seen.position=along(8.,0.)
 assert(m.brawling())
 seen.state="roam"
 assert(not m.brawling())
 # A pin with its map switch off is not on the rim, and the one you face is the one named
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 var here=g.trip.here()
 g.trip.pins=[{"p":here+m.flat(g.aim)*500.,"title":"Ahead","icon":0,"show":true},{"p":here-m.flat(g.aim)*90.,"title":"Behind","icon":1,"show":true},{"p":here,"title":"Off","icon":2,"show":false}]
 var names=m.marks().map(func(e): return e.name)
 assert("Ahead" in names and "Behind" in names and not "Off" in names)
 var pins=m.marks().filter(func(e): return e.name in ["Ahead","Behind"])
 assert(m.faced(pins).name=="Ahead")
 g.yaw+=PI
 g.update_camera()
 assert(m.faced(pins).name=="Behind")
 print("PASS pins on the rim")
 # What you gather is counted, twice in a row on one line, and leaving a stack behind is not a pickup
 var b=g.hud.gauges
 g.inventory.sync()
 b.reset()
 b.watch()
 g.inventory.give("timber",2)
 b.watch()
 g.inventory.give("timber",3)
 g.inventory.give("stone",1)
 b.watch()
 assert(b.toasts.size()==2 and b.toasts[0].id=="timber" and b.toasts[0].n==5 and b.toasts[1].n==1)
 g.inventory.spend([2,0,0,0,0,0])
 b.watch()
 assert(b.toasts[0].n==5)
 # Coming back from the pack screen is not a pickup either
 b.reset()
 g.mode="pack"
 b.watch()
 g.inventory.give("stone",4)
 g.mode="play"
 b.watch()
 assert(b.toasts.is_empty())
 print("PASS pickups")
 # Signs of trouble are only there with the trouble
 g.combat.venom=0.
 g.warmth=100.
 g.elapsed=300.
 var kinds=func(): return b.effects(g.hud).map(func(e): return e.kind)
 assert(not "venom" in kinds.call() and not "cold" in kinds.call())
 g.combat.venom=20.
 g.warmth=20.
 assert("venom" in kinds.call() and "cold" in kinds.call())
 assert(b.counsel(g.hud)[0][0]=="venom")
 g.combat.venom=0.
 g.warmth=100.
 g.shelter={"sheltered":true,"roof":true,"walls":4,"warm_heater":true}
 assert("house" in kinds.call() and "warm" in kinds.call())
 g.shelter={"sheltered":false,"roof":false,"walls":0,"warm_heater":false}
 print("PASS trouble shown only when there is some")
 # Every size on every shape of screen keeps the bottom row clear of the edges
 var size_was=root.size
 for shape in [Vector2i(1280,720),Vector2i(1280,800),Vector2i(1024,768),Vector2i(1680,720)]:
  root.size=shape
  await frames(2)
  for pct in range(70,126,5):
   g.hud.set_interface_percent(pct)
   g.hud.queue_redraw()
   await frames(1)
   var screen=g.hud.get_viewport_rect().size
   g.hud.base_scale=minf(screen.x/1280.,screen.y/720.)
   var half=g.hud.span()*.5
   assert(half>327.+64.,"slots off the screen at %d%% on %s"%[pct,shape])
   assert(364.+(b.columns(g.hud,364.)-1)*55.+25.<half,"icons off the screen at %d%% on %s"%[pct,shape])
 root.size=size_was
 g.hud.set_interface_percent(100)
 print("PASS fits every screen")
 g.queue_free()
 await frames(2)
 quit()
