extends "res://test_mirror.gd"
# Pictures of the Mirror Fields' pair doing what they do. Run with -- --capture --mirror-only --look=<set>
func cam_at(from,to,fov=55.):
 g.cam.fov=fov
 g.cam.global_position=g.to_global(from)
 g.cam.look_at(g.to_global(to))
func snap(name,from,to,fov=55.):
 g.climate(0.)
 cam_at(from,to,fov)
 await g.get_tree().process_frame
 cam_at(from,to,fov)
 await g.shot(name)
const NOON=620.
func run(game,_home=null):
 g=game
 g.select_world("ASH",g.world.Layout.VERSION,true)
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 b=g.creatures
 land=b.flats
 fin=land.fin
 jack=land.jack
 bill=land.bill
 wing=land.wing
 life=b.life
 g.gear.spear=true
 g.elapsed=g.Clock.DAY*5.+NOON
 hush()
 var p=flat_salt()
 await enter(p)
 assert(open_salt(p))
 g.hud.visible=false
 g.combat.view.visible=false
 land.look=0.
 for i in 3: g.climate(0.)
 await g.get_tree().process_frame
 var look=""
 for a in OS.get_cmdline_user_args(): if a.begins_with("--look="): look=a.substr(7)
 for name in look.split(","): await call(name)
func calm(secs,each=null):
 for i in int(secs/DT):
  if each!=null: each.call()
  g.combat.dodging=99.
  step(NOON)
  g.combat.tick(DT)
 g.combat.dodging=0.
# What you see yourself, spear in hand
func mine(name,at_,armed=true):
 look(at_)
 g.pitch=clampf(atan2(at_.y-g.pos.y-1.62,Vector2(at_.x-g.pos.x,at_.z-g.pos.z).length()),-.7,1.2)
 g.update_camera()
 g.climate(0.)
 g.hud.visible=true
 g.combat.view.visible=armed
 for i in 3: await g.get_tree().process_frame
 await g.shot(name)
 g.hud.visible=false
 g.combat.view.visible=false
func head(c): return Vector3(c.position.x,c.high,c.position.z)
func flock():
 ready()
 g.mode="menu"
 var all=herd(19.,5)
 for c in all: c.t=rng_(3.,9.)
 calm(4.5)
 var side=way.cross(Vector3.UP)
 var mid=all[0].lot.at
 await snap("herd_eye",g.pos+Vector3.UP*1.62,mid+Vector3.UP*1.2,60.)
 await snap("herd_close",all[1].position+(g.pos-all[1].position).normalized()*4.6+side*1.2+Vector3.UP*1.5,all[1].position+Vector3.UP*1.1,55.)
 await snap("herd_wide",mid+side*17.-way*4.+Vector3.UP*3.4,mid+Vector3.UP*.9,55.)
 var w=fly(mid+way*36.+side*14.)
 w.lot.at=w.position
 calm(1.8)
 await snap("alarm_eye",g.pos+Vector3.UP*1.62,mid+Vector3.UP*2.2,60.)
 await snap("alarm_wide",mid-way*13.-side*5.+Vector3.UP*1.5,(mid+Vector3.UP*2.)*.75+head(w)*.25,70.)
 bill.scare(all[0].lot,g.pos)
 calm(1.1)
 mid=all[2].position
 await snap("bolt",mid+side*8.+Vector3.UP*2.,mid+Vector3.UP*1.3,55.)
func rng_(a,z): return land.rng.randf_range(a,z)
func dive():
 for view in ["mine","side"]:
  ready()
  g.mode="play"
  var w=due()
  var n=0
  var was=""
  var from=null
  for i in int(20./DT):
   g.combat.dodging=99.
   step(NOON)
   g.message_time=0.
   g.message=""
   var f=w.lot
   if w.state in ["pull"] and w.since>.7: break
   if w.state in ["poise","stoop","pull"] and i%6==0 and n<14:
    if from==null:
     var sun=b.flat(f.from)
     from=g.pos+sun.cross(Vector3.UP)*21.+sun*13.+Vector3.UP*4.
     print("poise at ",(head(w)-g.pos)," shadow aim ",(head(w)-g.pos).normalized().dot(g.world.sun.global_basis.z))
    if view=="mine": await mine("dive_mine_%02d"%n,head(w))
    else: await snap("dive_side_%02d"%n,from,(head(w)+g.pos)*.5+Vector3.UP,70.)
    n+=1
 g.combat.dodging=0.
func shade():
 # Where its shadow is
 ready()
 g.mode="play"
 var w=due()
 var n=0
 for i in int(20./DT):
  g.combat.dodging=99.
  step(NOON)
  if w.state=="poise" and w.since>.4 or w.state=="stoop":
   if i%5==0:
    var sun=b.flat(g.world.sun.global_basis.z)
    await snap("shade_%02d"%n,g.pos-sun*9.+Vector3.UP*7.,g.pos,60.)
    n+=1
   if n>6: break
func turn():
 ready()
 g.mode="play"
 var w=due()
 for i in int(20./DT):
  g.combat.dodging=99.
  step(NOON)
  if w.state=="wheel": break
 var n=0
 while w.state=="wheel" and n<7:
  calm(.45)
  await mine("turn_mine_%d"%n,head(w))
  if n in [1,3,5]: await snap("turn_close_%d"%n,head(w)+(g.pos-head(w)).normalized()*6.+Vector3.DOWN*.8,head(w),50.)
  n+=1
 w.state="wheel"
 w.t=2.
 b.hurt(w,30.,"arrow")
 for k in 3:
  calm(.18)
  await snap("fall_%d"%k,g.pos+Vector3.UP*1.62,head(w),45.)
 for i in 60:
  if w.state=="stagger": break
  calm(DT)
 calm(.7)
 var back=(g.pos-w.position)
 back.y=0.
 await snap("down",w.position+back.normalized()*4.2+Vector3.UP*1.7,w.position+Vector3.UP*.3,60.)
 stand(w.position+back.normalized()*2.4,w.position)
 await mine("down_mine",w.position+Vector3.UP*.3)
 b.hurt(w,9999.,"spear")
 calm(1.6)
 await snap("dead_wing",w.position+back.normalized()*3.6+Vector3.UP*2.2,w.position+Vector3.UP*.2,60.)
 for k in 2:
  w.cuts=k+1
  b.dress(w)
  calm(.2)
  await snap("cut_wing_%d"%k,w.position+back.normalized()*3.6+Vector3.UP*2.2,w.position+Vector3.UP*.2,60.)
func after():
 ready()
 g.mode="menu"
 var side=way.cross(Vector3.UP)
 var c=herd(5.,1)[0]
 c.state="winded"
 c.t=60.
 calm(1.4)
 await snap("bill_winded",c.position+side*4.2+Vector3.UP*1.62,c.position+Vector3.UP*1.4,60.)
 c.state="sleep"
 for i in int(4./DT): step(1500.)
 await snap("bill_sleep",c.position+side*4.2+Vector3.UP*1.62,c.position+Vector3.UP*1.,60.)
 b.hurt(c,9999.,"spear")
 calm(2.2)
 await snap("bill_dead",c.position+side*3.6+Vector3.UP*2.1,c.position+Vector3.UP*.4,60.)
 for k in 2:
  c.cuts=k+1
  b.dress(c)
  calm(.2)
  await snap("cut_bill_%d"%k,c.position+side*3.6+Vector3.UP*2.1,c.position+Vector3.UP*.3,60.)
func menu():
 b.clear_wild()
 for id in g.food.pantry: g.food.pantry[id]=0
 g.food.butchered("saltbill",4)
 g.food.butchered("glarewing",2)
 g.food.butchered("sicklefin",2)
 g.inventory.give("capfruit",4)
 g.inventory.give("salt",6)
 g.inventory.give("emberroot",2)
 g.food.pantry.salt_ribs=1
 g.inventory.sync()
 g.message_time=0.
 var p=land.ground(g.pos+way*1.6)
 g.builder.place_piece("outpost_range",p,0.)
 g.hud.visible=true
 g.open_screen("cook")
 var ui=g.provisions
 for id in ["salt_ribs","seared_saltbill","seared_glarewing"]:
  var row=ui.rows.find_custom(func(d): return d.id==id)
  if row<0:
   print("NO ROW ",id)
   continue
  ui.select(row)
  for i in 4: await g.get_tree().process_frame
  await g.shot("menu_"+id)
 g.resume_play()
 g.open_screen("pack")
 for i in 6: await g.get_tree().process_frame
 await g.shot("menu_pack")
 g.resume_play()
# What it all costs, with the whole herd and the hunter in front of you
func cost():
 g.mode="menu"
 var rid=g.get_viewport().get_viewport_rid()
 RenderingServer.viewport_set_measure_render_time(rid,true)
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 Engine.max_fps=0
 var extra=null
 for n in b.get_children(): if n.get_script()!=null and n.get_script().resource_path.ends_with("pan_life.gd"): extra=n
 for how in ["none","herd","herd_no_mirror","hunter","none"]:
  ready()
  if how!="none":
   var all=herd(19.,5)
   if how=="hunter":
    var w=fly(all[0].lot.at+way*3.,"poise")
    w.high=g.pos.y+9.
  extra.set_process(how!="herd_no_mirror")
  if how=="herd_no_mirror": extra.clear()
  cam_at(g.pos+Vector3.UP*1.62,along(19.)+Vector3.UP*1.2,70.)
  g.climate(0.)
  for i in 40: await g.get_tree().process_frame
  var t=Time.get_ticks_usec()
  var gpu=0.
  for i in 160:
   await g.get_tree().process_frame
   gpu+=RenderingServer.viewport_get_measured_render_time_gpu(rid)
  print("COST %-15s frame %.2f ms, main view on the card %.2f ms"%[how,(Time.get_ticks_usec()-t)/160000.,gpu/160.])
# The new sun over the dunes, at three hours and in a storm
func skies():
 ready()
 g.mode="menu"
 var sun=b.flat(g.world.sun.global_basis.z)
 var dune=null
 for i in 900:
  var q=g.pos+Vector3(60.+i*.4,0,0).rotated(Vector3.UP,i*2.4)
  if land.flats().pan(Vector2(q.x,q.z))<.05 and land.amount(q)>.9:
   dune=land.ground(q)
   break
 for row in [["dune_noon",620.,0.],["dune_early",60.,0.],["dune_dusk",1150.,0.],["dune_storm",620.,1.]]:
  g.elapsed=g.Clock.DAY*5.+row[1]
  land.flats().weather.storm=row[2]
  for i in 4:
   g.stormback.gloom=row[2]
   g.climate(0.)
   await g.get_tree().process_frame
  cam_at(dune+Vector3.UP*4.,dune+Vector3.UP*7.+sun*14.,75.)
  await g.shot(row[0])
