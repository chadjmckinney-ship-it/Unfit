extends RefCounted
static func run(g):
 g.select_world("ASH")
 g.begin()
 g.hud.visible=false
 g.combat.view.visible=false
 var w=g.world
 var wild=w.wilds
 var f=wild.flats
 var center=wild.distress.pods[2].p
 print("FLATS Seven ",center," den ",wild.distress.dens[2].p)
 var focus=center
 for i in 400:
  var q=center+Vector2.from_angle(i*2.399)*sqrt(float(i))*47.
  var geo=wild.layout.terrain.sample(q)
  if f.weight(wild.layout,q,geo)>.95 and absf(f.pan(q)-.5)<.2:
   focus=q
   break
 var start=Time.get_ticks_msec()
 g.set_player_pos(w.ground(focus.x,focus.y))
 g.update_camera()
 print("FLATS initial ",Time.get_ticks_msec()-start," ms ",focus)
 while not wild.pending.is_empty(): await g.get_tree().process_frame
 print("FLATS streamed ",Time.get_ticks_msec()-start," ms ",OS.get_static_memory_usage()/1048576)
 var sails=[]
 for tile in wild.tiles.values():
  for sail in tile.get("sails",[]):
   var p=sail.pos
   if p.distance_to(g.pos)<305. and sail.size>.88: sails.append(sail)
 print("FLATS sails ",sails.size())
 if g.test_arg=="--verify":
  await verify(g)
  return
 w.apply_lighting(3,false)
 var counts=[0,0]
 for sail in sails:
  var p=sail.pos
  var field=f.pan(Vector2(p.x,p.z))
  var side=1 if field>.8 else 0
  if field>.28 and side==0: continue
  var a=sail.body.basis.z.normalized()
  var axis=sail.body.basis.x.normalized()
  var pos=p+(a*8.8+axis*1.85)*sail.size if side==0 else p-(a*17.+axis*4.)*sail.size
  var eye=w.ground(pos.x,pos.z)
  if f.pan(Vector2(pos.x,pos.z))<.75 and side==1: continue
  if counts[side]>=12: continue
  if absf(eye.y-p.y)>3.5: continue
  print("FLATS ",side," ",counts[side]," sail ",p," feet ",eye," size ",sail.size)
  if g.test_arg=="--capture":
   g.set_player_pos(eye)
   g.update_camera()
   g.cam.fov=65.
   g.cam.look_at(g.to_global(p+axis*(4.65 if side==0 else 8.)*sail.size+Vector3.UP*(2.17 if side==0 else .56)))
   g.elapsed=2.*g.Clock.DAY+620. if side==0 else f.weather.start(0)+28.
   if side:
    var nearby=f.weather.nearby(g)
    for turn in 15:
     if nearby[(turn*5)%mini(11,nearby.size())][1]==sail:
      g.elapsed+=turn*11.
      break
   if side: g.elapsed+=.094
   for j in 3:
    g.climate(0.)
    await g.get_tree().process_frame
   await g.shot(("pan" if side else "sand")+str(counts[side]))
   # Matching front views let us compare the seam and ground contact across landscapes.
   var right=axis*cos(.24)-a*sin(.24)
   var by_front=p+((a*cos(.24)+axis*sin(.24))*8.4+right*.65)*sail.size
   g.set_player_pos(w.ground(by_front.x,by_front.z))
   g.update_camera()
   g.cam.fov=46.
   g.cam.look_at(g.to_global(p+right*.65*sail.size+Vector3.UP*2.35*sail.size))
   g.elapsed=2.*g.Clock.DAY+620.
   for j in 3:
    g.climate(0.)
    await g.get_tree().process_frame
   await g.shot(("mirror_front" if side else "dune_front")+str(counts[side]))
   g.cam.fov=65.
   if side==0 and counts[side] in [2,3,4,5,8,10]:
    # Other player-height views across the same wind ridges.
    for j in 4:
     var offset=[-.54,-.26,.23,.52][j]
     var eye2=p+(a*cos(offset)+axis*sin(offset))*7.45*sail.size
     g.set_player_pos(w.ground(eye2.x,eye2.z))
     g.update_camera()
     g.cam.look_at(g.to_global(p+(axis*cos(offset)-a*sin(offset))*4.8*sail.size+Vector3.UP*2.15))
     g.climate(0.)
     await g.shot("crest%d_%d"%[counts[side],j])
   if side==0 and counts[side]==10:
    var items=wild.tiles[wild.cell(Vector2(p.x,p.z))].minerals
    var seam=items.filter(func(item):return item.id=="stormglass" and item.pos.distance_to(p)<2.)[0]
    var by=p+(a*4.4+axis*.6)*sail.size
    g.set_player_pos(w.ground(by.x,by.z))
    g.update_camera()
    g.cam.look_at(g.to_global(seam.pos+Vector3.UP*.45))
    g.elapsed=620.
    for label in ["seam","mined","renewal","night"]:
     if label=="mined": g.complete_harvest(seam)
     if label=="renewal": g.elapsed=f.weather.next_storm(g.elapsed)+.074
     if label=="night": g.elapsed=1480.
     for j in 3:
      g.climate(0.)
      await g.get_tree().process_frame
     assert(seam.taken==(label=="mined"))
     await g.shot(label)
    g.set_player_pos(eye)
    g.update_camera()
    g.cam.look_at(g.to_global(p+axis*4.65*sail.size+Vector3.UP*2.17))
    g.climate(0.)
    await g.shot("moonlight")
  counts[side]+=1
 print("FLATS done ",counts)

static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var w=g.world
 var wild=w.wilds
 var f=wild.flats
 var climate=f.weather
 var sample={}
 var spot=g.pos
 var heights=[]
 var profiles=[{},{}]
 var dry_checks=0
 for tile in wild.tiles.values():
  for item in tile.get("minerals",[]):
   if not sample.has(item.id) or item.pos.distance_to(spot)<sample[item.id].pos.distance_to(spot): sample[item.id]=item
   var q=Vector2(item.pos.x,item.pos.z)
   assert(wild.index_at(q)==2)
   if item.id=="salt" and dry_checks<8:
    var at=w.ground(q.x,q.y)
    var hit=preload("res://test_collision.gd").ray(g,g.to_global(at)+Vector3.UP*2.,Vector3.DOWN*5.,1)
    assert(hit.get("collider")==item.body)
    assert(absf(at.y-item.body.position.y)<.01 and wild.water_at(q)<.13)
    dry_checks+=1
  for sail in tile.get("sails",[]):
   var local_tip=sail.body.basis.inverse()*(sail.tip-sail.pos)
   var shape=sail.body.get_child(0).shape
   var variant=-1
   for i in 4:
    if shape==w.surface_shape(f.forms.meshes[i]): variant=i
   assert(variant>=0 and local_tip.distance_to(f.forms.tip[variant])<.002)
   profiles[wild.zone_at(Vector2(sail.pos.x,sail.pos.z))][variant]=true
   for sign_x in [-1.,1.]:
    assert(not w.clear_for_build(sail.pos+sail.body.basis.x*sign_x*3.2,.1))
   heights.append(sail.tip.y-sail.pos.y)
 assert(profiles[0].size()==4 and profiles[1].size()==4)
 print("PASS All four swept forms in both landscapes, with matching lightning targets and collision meshes")
 assert(sample.size()==5 and heights.size()>25 and dry_checks==8)
 print("PASS Both Glass Flats landscapes, ",heights.size()," sails and five harvest types")
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 g.bag=[0,0,0,0,0,0]
 g.gear={}
 g.inventory.restore(null)
 g.elapsed=0.
 var inv=g.inventory
 var keys={}
 var home=sample.stormglass.body.position+wild.tiles[sample.stormglass.cell].node.position
 # A foundation from an older slot can clear the old footprint but touch
 # a new shoulder. Reload that layout below, after the normal mining tests.
 var wide
 for tile in wild.tiles.values():
  for sail in tile.get("sails",[]):
   if sail.size>1.5 and sail.pos.distance_to(spot)<110.:
    wide=sail
    break
  if wide!=null: break
 assert(wide!=null)
 var root=wide.pos
 var edge=root+wide.body.basis.x*3.32
 assert(edge.distance_to(root)>3.74 and not w.clear_for_build(edge,1.35))
 var seam=sample.stormglass
 var den=wild.distress.dens[2].p
 var axis=seam.body.basis.z.normalized()
 var by=home+axis*3.25
 g.set_player_pos(w.ground(by.x,by.z))
 g.update_camera()
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 g.cam.look_at(g.to_global(seam.pos))
 g.find_target()
 assert(g.harvest_target==seam and g.cutter_only and g.prompt.contains("Stormglass"),g.prompt)
 for item in sample.values():
  var id=item.id
  keys[id]=[item.key,item.cell]
  assert(is_instance_valid(item.body))
  g.set_player_pos(item.pos+Vector3.BACK*2.)
  assert(wild.cap.nearby(g,32.,true).any(func(row): return row[1].key==item.key))
  inv.slots.fill(["hide",20])
  inv.publish()
  g.complete_harvest(item)
  assert(not item.taken)
  inv.slots.fill(null)
  inv.publish()
  g.gear.cutter_mk2=true
  assert(g.harvest_amount(item)==f.YIELDS[id][0]+f.YIELDS[id][1])
  if id=="ironstone": assert(g.mixed_yield(item)==["stone",8,"ironstone",4])
  g.gear.clear()
  g.complete_harvest(item)
  g.complete_harvest(item)
  assert(item.taken and not item.body.visible and item.body.collision_layer==0)
  assert(inv.stash(id)==(3 if id=="ironstone" else f.YIELDS[id][0]),str(id))
  if id=="ironstone": assert(inv.stash("stone")==6)
 assert(not w.clear_at(home,.1))
 print("PASS Scanner, cutter, mixed ironstone yields, full packs, crown stays after mining")
 var due=climate.next_storm(0.)
 var start=climate.start(0)
 assert(due>start)
 g.set_player_pos(w.ground(0.,0.))
 assert(g.save_game() and g.load_game())
 w=g.world
 wild=w.wilds
 f=wild.flats
 climate=f.weather
 g.elapsed=due-.1
 g.climate(0.)
 g.set_player_pos(w.ground(spot.x,spot.z))
 while not wild.pending.is_empty(): await g.get_tree().process_frame
 for id in keys:
  var items=wild.tiles[keys[id][1]].minerals
  assert(items.any(func(item): return item.key==keys[id][0] and item.taken),str(id))
 g.elapsed=due+.02
 g.climate(0.)
 assert(climate.storm>.5 and g.weather.rain==0. and climate.glare>0.)
 assert(not f.harvested.has(keys.stormglass[0]) and f.harvested.has(keys.salt[0]))
 var revived=wild.tiles[keys.stormglass[1]].minerals.filter(func(a):return a.key==keys.stormglass[0])[0]
 assert(not revived.taken and revived.body.collision_layer==1)
 g.stormback.state="stalk"
 g.climate(.1)
 assert(climate.storm==0. and climate.glare==0.)
 g.stormback.state="asleep"
 g.elapsed=2.*g.Clock.DAY
 g.climate(0.)
 assert(not f.harvested.has(keys.salt[0]) and f.harvested.size()==3)
 print("PASS Saved mining, restreaming, dry lightning, Stormback priority, storm renewal and two-day salt")
 var shade_point=w.ground(home.x+2.3,home.z-2.55)
 g.set_player_pos(shade_point)
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 var found=false
 for j in range(2,10):
  var q=home+Vector3(.67,0,-.74)*(.66*j)
  g.set_player_pos(w.ground(q.x,q.z))
  if climate.in_shadow(g):
   found=true
   break
 assert(found)
 g.elapsed=2.*g.Clock.DAY+620.
 climate.heat=.61
 g.climate(3.)
 assert(climate.heat<.61 and climate.cooling)
 for j in range(5,25):
  var q=home+Vector3(-.67,0,.74)*j
  g.set_player_pos(w.ground(q.x,q.z))
  if not climate.in_shadow(g): break
 g.climate(13.)
 assert(not climate.cooling and climate.heat>.5 and climate.recovery()<1.)
 # Dunewalker halves how fast it builds, and tile makes it worse
 var wore=g.gear.duplicate()
 var gained=[]
 for set_ in [[],["dune_hood","dune_vest","dune_legs","dune_boots"],["tile_helm","tile_plate","tile_legs","tile_boots"]]:
  for id in ["dune_hood","dune_vest","dune_legs","dune_boots","tile_helm","tile_plate","tile_legs","tile_boots"]: g.gear.erase(id)
  for id in set_: g.gear[id]=true
  g.inventory.publish()
  climate.heat=.2
  g.climate(3.)
  gained.append(climate.heat-.2)
 assert(gained[0]>0. and is_equal_approx(gained[1]/gained[0],.5) and is_equal_approx(gained[2]/gained[0],1.25),str(gained))
 g.gear=wore
 g.inventory.publish()
 g.food.drinks={"juice":200.}
 g.climate(13.)
 assert(climate.heat<.01)
 g.food.drinks.clear()
 g.elapsed=2.*g.Clock.DAY+1360.
 g.climate(1.)
 assert(climate.cooling and climate.recovery()==1.)
 print("PASS Heat, actual cast shade, active drink and nighttime recovery")
 g.set_player_pos(w.ground(den.x,den.y))
 while not wild.pending.is_empty(): await g.get_tree().process_frame
 for tile in wild.tiles.values():
  for item in tile.get("minerals",[]): assert(Vector2(item.pos.x,item.pos.z).distance_to(den)>42.)
 print("PASS Stormback clearing and terrain")
 await preload("res://test_collision.gd").verify_flats(g)
 # Load a pre-upgrade foundation next to a large spire. Respect the build
 # without displacing it or leaving a floating harvest target.
 var original=g.records.read_slot(g.save_path)
 var built=original.duplicate(true)
 built.pos=[spot.x,spot.y,spot.z]
 built.pieces.append({"id":"foundation","p":[edge.x,edge.y,edge.z],"r":.32})
 assert(g.records.write_slot(g.save_path,built) and g.load_game())
 assert(g.builder.pieces.any(func(piece):return piece.pos.distance_to(edge)<.01))
 var streamed=g.world.wilds
 var cell=streamed.tiles[streamed.cell(Vector2(root.x,root.z))]
 assert(not cell.sails.any(func(s):return s.pos.distance_to(root)<.01))
 assert(not cell.minerals.any(func(m):return m.id=="stormglass" and m.body.position.distance_to(root-cell.node.position)<.01))
 assert(g.records.write_slot(g.save_path,original))
 print("PASS Larger spire shoulders respect existing foundations and omit the blocked seam")
 # Import a diagnostic pre-Flats slot at a known future crown location.
 var old=g.records.read_slot(g.save_path)
 old.erase("flats")
 old.pos=[home.x,home.y-8.,home.z]
 assert(g.records.write_slot(g.save_path,old) and g.load_game())
 assert(g.pos.y>=g.world.height(home.x,home.z))
 assert(g.world.clear_at(g.pos,.5))
 assert(g.save_game() and g.load_game() and g.world.clear_at(g.pos,.5))
 print("PASS Pre-Flats save on a new spire location remains clear across reload")
