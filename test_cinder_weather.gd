extends RefCounted

static func times(s):
 var frames=[0.,1450.,0.]
 for day in range(1,501):
  s.bloom.forecast(s,day)
  if s.bloom.duration==0.: continue
  var mid=s.bloom.start+s.bloom.duration*.5
  var i=0 if s.Clock.sunlight(mid)>.5 else 2
  frames[i]=mid
  if frames[0] and frames[2]: break
 return frames


static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var backup=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.world.Layout.VERSION,true)
 g.begin()
 var s=g.weather
 var b=s.bloom
 var w=g.world
 var cap=w.wilds.cap
 var frames=times(s)
 var prev=-1
 var nights=0
 for day in 500:
  b.forecast(s,day)
  if b.duration==0.: continue
  assert(prev<0 or day-prev in [2,3])
  prev=day
  assert(b.duration>=180. and b.duration<=300.)
  assert(g.Clock.sunlight(b.start)==g.Clock.sunlight(b.start+b.duration))
  if g.Clock.sunlight(b.start)==0.: nights+=1
 assert(nights>10 and nights<80)
 g.set_player_pos(w.ground(804.38,161.32))
 g.shelter.sheltered=false
 g.gear={}
 g.food.drinks={}
 g.elapsed=frames[0]
 g.day=1.
 s.tick(0.)
 var hp=g.combat.health
 var start=b.start
 var duration=b.duration
 g.elapsed=start-12.
 s.tick(0.)
 assert(b.wind>.5 and b.strength==0.)
 g.elapsed=start+duration+8.
 s.tick(0.)
 assert(b.shimmer>.8 and b.strength==0.)
 g.elapsed=frames[0]
 s.tick(5.)
 assert(is_equal_approx(cap.exposure,.4) and cap.recovery()<1. and g.combat.health==hp)
 g.shelter.sheltered=true
 s.tick(11.)
 assert(cap.concentration==0. and cap.exposure==0.)
 g.shelter.sheltered=false
 for id in ["scout_hood","scout_vest","scout_legs","scout_boots"]: g.gear[id]=true
 g.food.drinks={"spore_tonic":120.}
 s.tick(5.)
 assert(is_equal_approx(cap.exposure,.12))
 g.food.drinks={}
 g.gear={}
 g.elapsed=frames[2]
 g.day=0.
 g.message_time=5.
 s.tick(.1)
 assert(b.night==1. and b.strength==1. and cap.remark==0)
 g.message_time=0.
 s.tick(.1)
 assert(cap.remark==1 and g.message.contains("hazard"))
 g.elapsed+=8.
 g.message_time=0.
 s.tick(.1)
 assert(cap.remark==2 and g.message.contains("beautiful"))
 s.veil.update(4.,10.,{"awake":1.,"spent":0.,"heart":1.,"caps":Vector3.ONE,"lungs":-1.})
 cap.tick(g,0.,s)
 assert(b.strength==0. and b.wind==0. and b.night==0.)
 s.veil.reset()
 s.tick(0.)
 assert(b.strength==1.)
 preload("res://test_cinder_ambience.gd").verify(g)
 var drift=b.field
 drift.reset()
 for id in [0,3]:
  drift.track(id,g.pos,g.elapsed)
  drift.track(id,g.pos+Vector3.RIGHT,g.elapsed+.22)
 assert(drift.trails[0].w==1. and drift.trails[1].w==1.)
 drift.sources(g)
 assert(drift.emitters[0].w>0.)
 g.set_player_pos(w.ground(0.,35.))
 s.tick(0.)
 assert(b.strength==0. and b.night==0. and cap.concentration==0.)
 g.set_player_pos(w.ground(804.38,161.32))
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 s.tick(0.)
 var dose=cap.exposure
 assert(g.save_game() and g.load_game())
 assert(g.weather.bloom.strength==1. and g.world.wilds.cap.remark==2)
 assert(is_equal_approx(g.world.wilds.cap.exposure,dose))
 if backup: assert(g.records.write_slot(g.save_path,backup) and g.load_game())
 print("PASS Cindercap 500-day forecast, storm fade, shelter, protection, night radio, Mother Cap priority, trails, emitters, travel and reload")

static func render(g):
 if "--listen" in OS.get_cmdline_user_args():
  await preload("res://test_cinder_ambience.gd").listen(g,times)
  return
 g.select_world("ASH")
 g.begin()
 g.hud.visible=false
 g.combat.view.visible=false
 var w=g.world
 var wild=w.wilds
 g.set_player_pos(w.ground(804.12,161.04))
 g.update_camera()
 g.cam.rotation=Vector3(.072,-1.73,0.)
 while not wild.pending.is_empty(): await g.get_tree().process_frame
 w.apply_lighting(3,false)
 var frames=times(g.weather)
 var serial=0
 for i in 3:
  g.elapsed=frames[i]
  g.day=g.Clock.sunlight(g.elapsed)
  w.set_day(g.day)
  g.weather.tick(.033)
  while not w.flora.pending.is_empty(): w.flora.stream(w,Vector2(g.pos.x,g.pos.z))
  print("BLOOM ",g.pos," ",g.elapsed," ",wild.cap.density," ",g.weather.bloom.strength)
  for j in 8:
   w.set_day(g.day)
   g.weather.tick(.033)
   assert(w.env.fog_density<.05 if i==1 else w.env.fog_density>.85)
   await g.get_tree().process_frame
  var layer=g.weather.bloom.field.daylight
  assert(layer and layer.visible==(i==0))
  await g.shot("cinder%d"%i)
  if i==0 and "--day-angles" in OS.get_cmdline_user_args():
   var home=g.pos
   var rotation=g.cam.rotation
   for angle in 4:
    var point=home+Vector3(angle*3.,0.,-5.)
    g.set_player_pos(w.ground(point.x,point.z))
    g.update_camera()
    g.cam.rotation=Vector3(.17,rotation.y+angle*1.56,0.)
    w.set_day(g.day)
    g.weather.tick(.033)
    for j in 5: await g.get_tree().process_frame
    await g.shot("angle%d"%angle)
   g.set_player_pos(home)
   g.update_camera()
   g.cam.rotation=rotation
   w.set_day(g.day)
   g.weather.tick(.033)
  if "--motion" in OS.get_cmdline_user_args() or (i==0 and "--day-motion" in OS.get_cmdline_user_args()):
   var dir=OS.get_environment("LANDING_CAPTURES")+"/Motion/"
   DirAccess.make_dir_recursive_absolute(dir)
   var count=192 if "--day-motion" in OS.get_cmdline_user_args() and i==0 else 96
   for frame in count:
    g.elapsed=frames[i]+frame/24.
    w.set_day(g.day)
    g.weather.tick(1./24.)
    await RenderingServer.frame_post_draw
    var img=g.get_viewport().get_texture().get_image()
    var result=img.save_jpg(dir+"%03d.jpg"%serial,.97)
    assert(result==OK)
    serial+=1
  if "--presets" in OS.get_cmdline_user_args():
   for quality in 3:
    w.apply_lighting(quality,false)
    w.set_day(g.day)
    g.weather.tick(.033)
    for j in 6: await g.get_tree().process_frame
    assert(w.env.fog_density<.05 if i==1 else w.env.fog_density>.85)
    await g.shot("quality%d-%d"%[quality,i])
   w.apply_lighting(3,false)
 if "--gardens" in OS.get_cmdline_user_args():
  var options=[]
  for tile in wild.tiles.values():
   for tree in tile.trees:
    if tree.variant<2: continue
    var cam=tree.pos+Vector3(6.,0.,14.)
    var p=Vector2(cam.x,cam.z)
    if wild.cap.field(wild,p).y<.9 or wild.water_at(p)>.1: continue
    var at=w.ground(p.x,p.y)
    if w.clear_at(at,.5): options.append(at)
  options.sort_custom(func(a,b):return a.distance_squared_to(g.pos)<b.distance_squared_to(g.pos))
  for i in mini(8,options.size()):
   g.set_player_pos(options[i])
   g.update_camera()
   g.cam.rotation=Vector3(.14,.22,0.)
   g.elapsed=frames[1]
   g.day=0.
   w.set_day(g.day)
   g.weather.tick(.033)
   assert(w.env.fog_density<.05)
   for j in 4: await g.get_tree().process_frame
   print("GARDEN ",i," ",g.pos)
   await g.shot("garden%d"%i)
