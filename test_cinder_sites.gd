extends RefCounted

static func find_sites(g):
 var w=g.world.wilds
 var found={}
 var counts={}
 for ring in range(3,15):
  for y in range(-ring,ring+1):
   for x in range(-ring,ring+1):
    if maxi(absi(x),absi(y))!=ring: continue
    var id=Vector2i(x,y)
    if not w.tiles.has(id): w.generate(id)
    var tile=w.tiles[id]
    if tile.has("discovery"):
     var s=tile.discovery
     counts[s.kind]=counts.get(s.kind,0)+1
     assert(not w.lookup(id))
     if not found.has(s.kind):
      found[s.kind]=id
      print("FOUND ",s.kind," ",id," at ",s.pos)
    if ring>w.RADIUS:
     w.remove_child(tile.node)
     tile.node.free()
     w.tiles.erase(id)
    if found.size()==5:
     print("SITE COUNTS ",counts)
     return found
 print("MISSING ",counts)
 return found

static func visit(g,id):
 var w=g.world.wilds
 var p=Vector2(id)*w.TILE
 g.set_player_pos(g.world.ground(p.x,p.y))
 return w.tiles[id].discovery

static func cast(g,s,a,b):
 return preload("res://test_collision.gd").ray(g,s.root.to_global(a),s.root.global_basis*(b-a),1)

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.world.Layout.VERSION,true)
 g.begin()
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 g.inventory.restore(null)
 g.shelter.sheltered=false
 var w=g.world.wilds
 var found=find_sites(g)
 assert(found.size()==5)
 var sites=w.cap.discoveries
 var s=visit(g,found.bones)
 var origin=s.pos
 await g.get_tree().physics_frame
 assert(cast(g,s,Vector3(0,2,0),Vector3(0,2,7)).is_empty())
 assert(cast(g,s,Vector3(0,2,0),Vector3(0,11,0)))
 assert(cast(g,s,Vector3(0,6,-6),Vector3(0,.2,-6)))
 assert(g.world.clear_for_build(origin,1.35))
 assert(g.builder.validate_placement(g.builder.piece_def("foundation"),origin,0.,origin+Vector3.RIGHT*4.,[50,50,50,50,50,50]),g.builder.preview_reason)
 g.builder.place_piece("floor",origin,0.)
 g.set_player_pos(origin)
 g.message_time=0.
 sites.tick(g,.1)
 assert(sites.heard and g.message.contains("extinct"))
 s=visit(g,found.fallen)
 await g.get_tree().physics_frame
 assert(cast(g,s,Vector3(0,1.5,-7.4),Vector3(0,1.5,7.5)).is_empty())
 var probe=PhysicsShapeQueryParameters3D.new()
 probe.shape=g.player.get_child(0).shape
 probe.collision_mask=1
 for j in 31:
  var feet=s.pos+s.pose.basis*Vector3(0,0,-7.5+j*.5)
  probe.transform=Transform3D(Basis.IDENTITY,g.to_global(g.world.ground(feet.x,feet.z)+Vector3.UP*.96))
  assert(g.get_world_3d().direct_space_state.intersect_shape(probe).is_empty(),"Passage blocked at "+str(feet))
 assert(cast(g,s,Vector3(0,1.5,-1),Vector3(0,6,-1)))
 assert(cast(g,s,Vector3(0,1.5,-1),Vector3(4,1.5,-1)))
 for id in [found.fallen,found.pool]:
  s=visit(g,id)
  var p=s.pos+s.pose.basis*s.pool
  p=g.world.ground(p.x,p.z)
  assert(sites.traction(w,p)==.6)
  assert(sites.traction(w,p+Vector3.UP*.2)==1.)
  assert(sites.traction(w,p+Vector3.RIGHT*4.)==1.)
  var resin=w.tiles[id].crops.filter(func(c):return c.key.contains("/amber"))
  assert(resin.size()==3)
  if id==found.pool:
   g.set_player_pos(resin[0].pos)
   w.cap.collect(g,resin[0])
   assert(resin[0].taken)
 s=visit(g,found.vent)
 await g.get_tree().physics_frame
 assert(cast(g,s,Vector3(-2,.7,0),Vector3(2,.7,0)))
 assert(cast(g,s,Vector3(-2,2,0),Vector3(2,2,0)).is_empty())
 var v=s.vents[0]
 g.set_player_pos(v.pos+Vector3.RIGHT*1.5)
 g.elapsed=sites.PERIOD-v.offset+1.7
 assert(sites.tick(g,.1)==0. and sites.hiss>.5)
 g.elapsed+=2.5
 g.shelter.sheltered=false
 w.cap.exposure=0.
 g.gear={}
 g.food.drinks={}
 var hp=g.combat.health
 w.cap.tick(g,1.)
 assert(is_equal_approx(w.cap.exposure,.21) and hp==g.combat.health)
 g.food.drinks={"spore_tonic":120.}
 w.cap.tick(g,1.)
 assert(is_equal_approx(w.cap.exposure,.336))
 g.shelter.sheltered=true
 w.cap.tick(g,1.)
 assert(w.cap.exposure<.336)
 g.elapsed+=4.
 assert(sites.tick(g,.1)==0.)
 s=visit(g,found.grove)
 var items=w.tiles[found.grove].crops.filter(func(c):return c.key.contains("/cap_site") and c.id=="glowcap")
 assert(items.size()>=10 and s.vents.size()==3)
 var key=items[0].key
 g.set_player_pos(items[0].pos)
 w.cap.collect(g,items[0])
 assert(w.cap.picked.has(key))
 assert(g.save_game() and g.load_game())
 w=g.world.wilds
 assert(w.cap.discoveries.heard)
 var saved=w.tiles[found.grove].crops.filter(func(c):return c.key==key)
 assert(saved.size()==1 and saved[0].taken)
 w.cap.refresh(w,2)
 assert(not saved[0].taken)
 visit(g,found.pool)
 assert(w.tiles[found.pool].crops.any(func(c):return c.key.contains("/amber") and c.taken))
 assert(visit(g,found.bones).pos.is_equal_approx(origin))
 # The save format rounds all construction positions to millimetres.
 assert(g.builder.pieces.any(func(piece):return piece.id=="floor" and piece.pos.distance_to(origin)<.001))
 var legacy=g.records.read_slot(g.save_path)
 legacy.capwood.erase("discoveries")
 assert(g.records.write_slot(g.save_path,legacy) and g.load_game())
 for attempt in 2:
  w=g.world.wilds
  g.set_player_pos(origin)
  assert(w.cap.discoveries.protected_cells.has(w.code(found.bones)))
  assert(not w.tiles[found.bones].has("discovery") and g.builder.pieces.size()==1)
  if not attempt: assert(g.save_game() and g.load_game())
 if original: assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Cindercap discovery placement, openings, resin, vents, exposure, shelter, harvest, regrowth and reload")

static func render(g):
 g.select_world("ASH",g.world.Layout.VERSION,true)
 g.begin()
 g.hud.hide()
 g.combat.view.hide()
 var w=g.world.wilds
 var found=find_sites(g)
 g.world.apply_lighting(3,false)
 var amber_only="--resin" in OS.get_cmdline_user_args()
 for kind in (["fallen","pool"] if amber_only else ["fallen","bones","grove"]):
  var site=visit(g,found[kind])
  var offset={"pool":Vector3(1.,2.3,-4.5),"fallen":Vector3(4.2,3.1,-14.),"bones":Vector3(-13,3.3,-11),"grove":Vector3(1,2.67,9)}[kind]
  var target={"pool":Vector3.ZERO,"fallen":Vector3(0,2.,-1),"bones":Vector3(0,2.8,-1.3),"grove":Vector3(0,.85,0)}[kind]
  var eye=site.pos+site.pose.basis*offset
  g.set_player_pos(g.world.ground(eye.x,eye.z))
  while not w.pending.is_empty(): await g.get_tree().process_frame
  g.cam.global_position=g.position+eye
  g.cam.look_at(g.position+site.pos+site.pose.basis*target)
  g.cam.fov=54.
  g.elapsed=1450.-fposmod(1450.+site.vents[1].offset,19.)+4.5 if kind=="grove" else 290.
  g.day=g.Clock.sunlight(g.elapsed)
  for j in 8:
   g.world.set_day(g.day)
   g.weather.tick(.033)
   await g.get_tree().process_frame
  await g.shot(kind)
  if kind=="fallen":
   g.cam.global_position=g.position+site.pos+site.pose.basis*Vector3(0,1.6,-8.8)
   g.cam.look_at(g.position+site.pos+site.pose.basis*Vector3(0,1.3,4.))
   g.cam.fov=69.
   await g.shot("passage")
   if amber_only:
    g.cam.global_position=g.position+site.pos+site.pose.basis*Vector3(1.25,1.23,-10.)
    g.cam.look_at(g.position+site.pos+site.pose.basis*Vector3(-.4,.51,-7.))
    g.cam.fov=49.
    await g.shot("amber")
    if "--resin-motion" in OS.get_cmdline_user_args():
     g.cam.global_position=g.position+site.pos+site.pose.basis*Vector3(.48,1.51,-10.45)
     g.cam.look_at(g.position+site.pos+site.pose.basis*Vector3(-.07,1.4,-6.45))
     g.cam.fov=54.
     for frame in 144:
      g.elapsed=290.+frame/24.
      g.weather.tick(1./24.)
      await g.shot("resin_%03d"%frame)
    g.elapsed=1450.
    g.day=g.Clock.sunlight(g.elapsed)
    for j in 6:
     g.world.set_day(g.day)
     g.weather.tick(.033)
     await g.get_tree().process_frame
    await g.shot("night")
