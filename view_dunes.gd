extends "res://test_dunes.gd"
# Pictures of the dunes animals doing what they do. Run with -- --capture --dunes-only --look=<set>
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
func run(game,_home=null):
 g=game
 g.select_world("ASH",g.world.Layout.VERSION,true)
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 b=g.creatures
 land=b.flats
 fin=land.fin
 jack=land.jack
 life=b.life
 g.gear.spear=true
 g.elapsed=g.Clock.DAY*5.+620.
 hush()
 await enter(dunes())
 assert(strip(dunes()))
 g.hud.visible=false
 g.combat.view.visible=false
 land.look=0.
 var look=""
 for a in OS.get_cmdline_user_args(): if a.begins_with("--look="): look=a.substr(7)
 for name in look.split(","): await call(name)
func calm_step(secs,each=null):
 for i in int(secs/DT):
  if each!=null: each.call()
  step(620.)
  g.combat.tick(DT)
func lurk():
 ready()
 g.mode="menu"
 var c=put(along(9.),-way)
 calm_step(.3)
 await snap("lurk_eye",g.pos+Vector3.UP*1.62,c.position+Vector3.UP*.8,65.)
 await snap("lurk_side",c.position+way.cross(Vector3.UP)*4.+Vector3.UP*1.3,c.position+Vector3.UP*.5,55.)
 # Among real glass
 for tile in g.world.wilds.tiles.values():
  for sail in tile.get("sails",[]):
   if sail.pos.distance_to(g.pos)<120. and sail.pos.distance_to(g.pos)>20.:
    for k in 12:
     var p=sail.pos+Vector3(9.,0,0).rotated(Vector3.UP,k*TAU/12.)
     if land.sand(p) and b.clear_at(p,1.4):
      b.clear_wild()
      var d=put(p,(sail.pos-p).normalized().cross(Vector3.UP))
      var eye=land.ground(p+(p-sail.pos).normalized().rotated(Vector3.UP,.5)*13.)
      stand(eye,p)
      calm_step(.3)
      await snap("lurk_glass",eye+Vector3.UP*1.62,(p+sail.pos)*.5+Vector3.UP*1.,65.)
      return
func lunge():
 for view in ["side","eye"]:
  ready()
  g.mode="menu"
  g.combat.dodging=99.
  var c=put(along(7.5),-way)
  c.rest=0.
  fin.shiver(c)
  var n=0
  var from=along(3.5)+way.cross(Vector3.UP)*9.+Vector3.UP*2.2
  var eye=g.pos+way.cross(Vector3.UP)*-1.9+Vector3.UP*1.62
  for i in int(3.2/DT):
   g.combat.dodging=99.
   step(620.)
   if i in [4,14,20,23,26,29,32,36,40,44,50,56,64,72,80,90]:
    if view=="side": await snap("lunge_side_%02d"%n,from,along(3.5)+Vector3.UP*.9,60.)
    else: await snap("lunge_eye_%02d"%n,eye,c.position+Vector3.UP*.9,65.)
    n+=1
 g.combat.dodging=0.
func after():
 ready()
 g.mode="menu"
 var c=put(along(4.),-way,"winded")
 c.t=3.
 calm_step(1.2)
 var side=way.cross(Vector3.UP)
 await snap("winded",along(0.)+side*3.+Vector3.UP*1.62,c.position+Vector3.UP*.7,65.)
 c.state="bite"
 c.t=fin.BITE_TELL
 c.since=0.
 for k in 3:
  calm_step(.2)
  if c.state=="bite": await snap("bite_%d"%k,along(0.)+side*3.+Vector3.UP*1.62,c.position+Vector3.UP*.9,65.)
 c.state="dive"
 c.t=fin.DIVE
 c.struck=false
 stand(along(-12.))
 for k in 6:
  calm_step(.3)
  await snap("dive_%d"%k,along(2.)+side*7.+Vector3.UP*2.,along(2.)+Vector3.UP*.6,60.)
 for k in 4:
  calm_step(.45)
  await snap("swim_%d"%k,c.position+side*6.+way*3.+Vector3.UP*2.2,c.position+Vector3.UP*.4,60.)
 b.hurt(c,9999.)
 c.state="dead"
 calm_step(1.)
 await snap("dead",c.position+side*5.+Vector3.UP*2.,c.position+Vector3.UP*.4,60.)
 for k in 2:
  c.cuts=k+1
  b.dress(c)
  calm_step(.2)
  await snap("cut_%d"%k,c.position+side*5.+Vector3.UP*2.,c.position+Vector3.UP*.4,60.)
func band(n=3,m=6.):
 var lot=jack.Band.new()
 lot.at=along(m)
 lot.t=99.
 var out=[]
 for k in n:
  var c=land.spawn("weatherjack",along(m+[0.,1.1,-.4][k],[0.,1.3,-1.6][k]))
  c.lot=lot
  c.slot=k
  c.state="roam"
  out.append(c)
 return out
func jacks():
 ready()
 g.mode="menu"
 var side=way.cross(Vector3.UP)
 life.drifting=Vector3.ZERO
 var three=band()
 for k in 4:
  calm_step(1.3)
  jack.still=0.
  var mid=three[0].position
  await snap("jack_roam_%d"%k,mid-way*2.6+side*.6+Vector3.UP*.75,mid+Vector3.UP*.3,50.)
 # One comes to look
 jack.still=9.
 for i in 40:
  calm_step(.5)
  if three.any(func(c): return c.state=="near"): break
 for c in three:
  if c.state!="near": continue
  calm_step(1.)
  print("near ",soles(c)," slope ",c.beast.slope," y ",c.position.y-land.height(c.position.x,c.position.z)," rig ",c.rig.position," inside ",land.inside)
  await snap("jack_near",g.pos+Vector3.UP*1.62,c.position+Vector3.UP*.35,60.)
  await snap("jack_near_close",c.position-way*1.1+side*.5+Vector3.UP*.6,c.position+Vector3.UP*.36,45.)
  b.mark(c)
  c.state="munch"
  c.t=4.
  calm_step(1.)
  print("munch ",soles(c)," slope ",c.beast.slope," y ",c.position.y-land.height(c.position.x,c.position.z)," rig ",c.rig.position," air ",c.beast.airborne)
  await snap("jack_marked",c.position+way*.5-side*1.25+Vector3.UP*.8,c.position+Vector3.UP*.32,45.)
 # Something under the sand
 ready()
 g.mode="menu"
 three=band(3,6.)
 var fin_=put(along(6.)+side*13.,-way)
 jack.still=0.
 for c in three: c.rest=.2
 calm_step(1.2)
 await snap("jack_point",along(3.4)-side*2.4+Vector3.UP*1.1,along(6.)+side*3.+Vector3.UP*.4,60.)
 # And lightning
 b.clear_wild()
 three=band(1,4.)
 land.flats().weather.storm=1.
 three[0].beast.charge=1.
 for i in 20:
  three[0].beast.charge=1.
  three[0].beast.flat=0.
  three[0].beast.follow(three[0],DT,.02)
 await snap("jack_charge",along(3.)+side*.4+Vector3.UP*.6,three[0].position+Vector3.UP*.4,45.)
 land.flats().weather.storm=0.
# What you see yourself, spear in hand
func yours_eye(name,at_):
 stand(g.pos,at_)
 g.pitch=clampf(atan2(at_.y-g.pos.y-1.62,Vector2(at_.x-g.pos.x,at_.z-g.pos.z).length()),-.6,.3)
 g.update_camera()
 g.climate(0.)
 g.message_time=0.
 g.message=""
 g.hud.visible=true
 g.combat.view.visible=true
 for i in 3: await g.get_tree().process_frame
 await g.shot(name)
 g.hud.visible=false
 g.combat.view.visible=false
func fight():
 ready()
 g.mode="play"
 g.gear.spear=true
 g.combat.select(1)
 var c=put(along(8.),-way)
 calm_step(.2)
 await yours_eye("eye_1_waiting",c.position+Vector3.UP*.5)
 c.rest=0.
 fin.shiver(c)
 g.combat.dodging=99.
 for i in int(3./DT):
  g.combat.dodging=99.
  step(620.)
  if c.state=="lunge" and gap(c)<4.6:
   await yours_eye("eye_2_lunge",c.position+Vector3.UP*.8)
   break
 g.combat.dodging=0.
 ready()
 g.mode="play"
 c=put(along(3.),-way.rotated(Vector3.UP,.9),"winded")
 c.t=60.
 calm_step(.8)
 b.hurt(c,120.,"spear")
 await yours_eye("eye_3_beached",c.position+Vector3.UP*.5)
 ready()
 g.mode="play"
 var three=band(3,3.4)
 jack.still=0.
 var one=three[0]
 one.position=along(1.7)
 one.state="near"
 one.t=9.
 one.lot.brave=one
 g.food.pantry.emberroot=3
 for i in 40:
  jack.still=0.
  step(620.)
 g.find_target()
 await yours_eye("eye_4_jack",one.position+Vector3.UP*.4)
func menu():
 b.clear_wild()
 for id in g.food.pantry: g.food.pantry[id]=0
 for kind in g.food.MEAT: g.food.butchered(kind,2)
 g.inventory.give("emberroot",4)
 g.inventory.give("salt",6)
 g.inventory.give("spore_powder",4)
 g.inventory.sync()
 g.message_time=0.
 var p=land.ground(g.pos+way*1.6)
 g.builder.place_piece("outpost_range",p,0.)
 g.hud.visible=true
 g.open_screen("cook")
 var ui=g.provisions
 for id in ["seared_grimmaw","salt_sicklefin","spore_ribs"]:
  var row=ui.rows.find_custom(func(d): return d.id==id)
  if row<0: continue
  ui.select(row)
  for i in 4: await g.get_tree().process_frame
  await g.shot("menu_"+id)
 g.resume_play()
 g.open_screen("pack")
 for i in 6: await g.get_tree().process_frame
 await g.shot("menu_pack")
 g.resume_play()
 g.builder.clear_all()
 g.builder.place_piece("heater",p,0.)
 for few in [false,true]:
  if few:
   for id in g.food.pantry: g.food.pantry[id]=0
   g.food.seen={}
   g.food.pantry.haunch=2
   g.inventory.sync()
  g.open_screen("cook")
  for i in 6: await g.get_tree().process_frame
  await g.shot("menu_heater_"+("few" if few else "many"))
  g.resume_play()
# How far each back foot is off the sand, lowest point of each, in centimeters. Physics ground, not the sum
func soles(c):
 var body=c.beast.body
 var bones=c.beast.bones
 var a=body.mesh.surface_get_arrays(0)
 var v=a[Mesh.ARRAY_VERTEX]
 var bi=a[Mesh.ARRAY_BONES]
 var w=a[Mesh.ARRAY_WEIGHTS]
 var per=bi.size()/v.size()
 var skin=body.skin
 var pose=[]
 for i in skin.get_bind_count(): pose.append(bones.get_bone_global_pose(i)*skin.get_bind_pose(i))
 var out={}
 var to=c.global_transform.affine_inverse()*bones.global_transform if false else bones.global_transform
 for k in v.size():
  var q=Vector3.ZERO
  for j in per: if w[k*per+j]>0.: q+=(pose[bi[k*per+j]]*v[k])*w[k*per+j]
  var p=to*q
  var part="tail" if v[k].z>.12 else ("left" if v[k].x<0. else "right")
  var off=p.y-(g.position.y+land.height(p.x-g.position.x,p.z-g.position.z))
  if off<out.get(part,9.): out[part]=off
 return "left %.1f right %.1f tail %.1f"%[out.left*100.,out.right*100.,out.tail*100.]
func feet():
 ready()
 g.mode="menu"
 for turn_ in [0.,PI*.5,PI,PI*1.5]:
  for st in ["roam","near","munch","sleep","guard"]:
   b.clear_wild()
   var c=band(1,4.)[0]
   c.dir=way.rotated(Vector3.UP,turn_)
   for i in 90:
    c.state=st
    c.t=5.
    c.since=1.
    c.pace=0.
    c.rotation.y=atan2(-c.dir.x,-c.dir.z)
    c.position=land.ground(c.position)
    land.inside=true
    jack.pose(c,DT)
   print("%.1f %-6s slope %s  %s"%[turn_,st,c.beast.slope,soles(c)])
