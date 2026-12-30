extends SceneTree
# -s art/view_weapons.gd -- <preview folder> [--tools | --spears | --icons [--human <glb>]]
# Headless checks: -- --wrists or -- --check
# -- <folder> --compare makes a contact sheet from Before/ and After/ tool previews.
var g
var dest
var args
var fight
func _init(): call_deferred("start")

func shot(label):
 for i in 3: await process_frame
 await RenderingServer.frame_post_draw
 var err=root.get_texture().get_image().save_png(dest.path_join(label+".png"))
 print(label," ",error_string(err))

func start():
 args=OS.get_cmdline_user_args()
 dest=args[0]
 if args.has("--compare"):
  var labels=[]
  for pose in ["cutterGuard","spearAction","spearBlock","grader"]:
   for folder in ["Before","After"]: labels.append(folder+"/"+pose)
  contact_sheet(labels,"Wrist-comparison")
  quit()
  return
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.begin()
 g.hud.hide()
 g.world.set_day(1.)
 g.cam.current=true
 g.set_player_pos(g.world.ground(0.,0.))
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 fight=g.combat
 for id in ["timber","hull_alloy","hardcap","spore_leather","resin"]: g.inventory.give(id,18)
 g.inventory.give("arrow",12)
 if args.has("--spears"):
  await spears()
  quit()
  return
 if args.has("--tools"):
  await tools()
  quit()
  return
 if args.has("--wrists"):
  wrists()
  quit()
  return
 if args.has("--check"):
  await preload("res://test_weapons.gd").new().verify(g)
  quit()
  return
 if args.has("--icons") or args.has("--wood-icon"):
  await studio()
  quit()
  return
 for i in range(fight.BOW,fight.MAUL+1):
  fight.held=i
  for frame in 40: fight.pose(1./60.)
  await shot(fight.WEAPONS[i].id)
  fight.blocking=true
  for j in 25: fight.pose(.016)
  await shot(fight.WEAPONS[i].id+"Guard")
  fight.blocking=false
  for j in 25: fight.pose(.016)
  if i in [fight.HATCHET,fight.MAUL]:
   for j in [20,45,55]:
    fight.swing=1.-j*.01
    fight.pose(0.)
    await shot(fight.WEAPONS[i].id+str(j))
   fight.swing=0.
  if i==fight.BOW:
   fight.tension=1.
   fight.drawing=true
   fight.pose(0.)
   await shot("Draw")
   g.hud.show()
   await shot("Aim")
   g.hud.hide()
   fight.cancel_draw()
 g.hud.show()
 g.open_bench()
 g.workbench.browse("Weapons")
 g.workbench.select(g.RECIPES.find_custom(func(r): return r.id=="breaker_maul"))
 await shot("Bench")
 contact_sheet(["Draw","alloy_spear","cinder_hatchet","breaker_maul"],"First-person")
 quit()

func contact_sheet(labels,title):
 var sheet=Image.create(1920,600*(labels.size()/2),false,Image.FORMAT_RGB8)
 for i in labels.size():
  var frame=Image.load_from_file(dest.path_join(labels[i]+".png"))
  frame.convert(Image.FORMAT_RGB8)
  frame.resize(960,600,Image.INTERPOLATE_LANCZOS)
  sheet.blit_rect(frame,Rect2i(0,0,960,600),Vector2i(960*(i%2),600*(i/2)))
 print(title," ",error_string(sheet.save_png(dest.path_join(title+".png"))))

func spears():
 for i in fight.SPEARS:
  var id=fight.WEAPONS[i].id
  fight.held=i
  for j in 40: fight.pose(1./60.)
  await shot(id+"-idle")
  for frame in 41:
   fight.swing=1.-frame/40.
   fight.pose(1./60.)
   if frame==7: await shot(id+"-windup")
   if frame==10: await shot(id+"-drive")
   if frame==17: await shot(id+"-thrust")
   if frame==30: await shot(id+"-recover")
  fight.blocking=true
  for frame in 25:
   fight.pose(1./60.)
   if frame==7: await shot(id+"-raise")
  await shot(id+"-block")
  fight.blocking=false
  for frame in 25: fight.pose(1./60.)

func tools():
 for i in 4:
  fight.held=i
  var id=fight.WEAPONS[i].id
  for j in 40: fight.pose(1./60.)
  await shot(id)
  if i==0:
   g.gear.cutter_mk2=true
   fight.pose(0.)
   await shot("upgraded")
   g.beam.show()
   fight.arms.nozzle(Vector3(0,-.22,-1.3))
   fight.pose(0.)
   await shot("cutting")
   g.beam.hide()
   g.gear.erase("cutter_mk2")
  else:
   fight.swing=.5
   fight.cooldown=.45 if i==2 else 0.
   fight.pose(0.)
   await shot(id+"Action")
   fight.swing=0.
   fight.cooldown=0.
  if i<2:
   g.gear.shell_guard=true
   fight.blocking=true
   for j in 25:
    fight.pose(.016)
    if i==1 and j in [5,8,10]: await shot("spearRaise"+str(j))
   await shot(id+"Guard")
   fight.blocking=false
   for j in 25: fight.pose(.016)
   g.gear.erase("shell_guard")
   if i==1:
    fight.blocking=true
    for j in 25: fight.pose(.016)
    await shot("spearBlock")
    fight.blocking=false
    for j in 25: fight.pose(.016)

func wrists():
 var a=fight.arms
 g.gear.shell_guard=true
 for i in fight.WEAPONS.size():
  fight.held=i
  fight.swing=0.
  fight.tension=0.
  fight.blocking=false
  for frame in 40: fight.pose(.016)
  var ready_grip=a.arms.r.basis
  var peak=Vector2.ZERO
  for pose in ["idle","attack","block","recover"]:
   for frame in 41:
    if pose=="attack":
     if i==fight.BOW: fight.tension=frame/40.
     elif i==fight.BOLT_THROWER: fight.wind=fight.Thrower.LOAD*(1.-frame/40.)
     elif i==0:
      g.gear.cutter_mk2=true
      g.beam.show()
      a.nozzle(Vector3(0,-.22,-.75-frame*.065))
     else:
      fight.swing=1.-frame/40.
      if i==2: fight.cooldown=.9*fight.swing
    else: g.beam.hide()
    fight.blocking=pose=="block"
    if fight.blocking: fight.tension=0.
    fight.pose(1./60.)
    if i in fight.SPEARS:
     var shaft=fight.models[i].transform
     assert(a.arms.r.grip_point.is_equal_approx(shaft*Vector3(0,0,.20)))
     if pose in ["idle","attack"]:
      var hand=a.arms.r
      # The palm faces inward, with the fingers curling underneath.
      assert(hand.basis.x.dot(Vector3.RIGHT)>.96)
      var finger=hand.transform*hand.get_bone_global_pose(4).origin
      assert(hand.position.x>hand.grip_point.x and finger.y<hand.grip_point.y)
      assert(hand.basis.is_equal_approx(ready_grip))
      var thumb=hand.transform*hand.get_bone_global_pose(17).origin
      assert(thumb.z<hand.grip_point.z-.09)
      assert(thumb.x<hand.grip_point.x and thumb.y>hand.grip_point.y)
     if pose=="attack" and frame==17:
      var length_m=fight.SPEARS[i]
      var point=fight.view.transform*(shaft*(Vector3.FORWARD*length_m))
      var target=Vector3(.07,-.17,-1.02)+Basis(Vector3.RIGHT,.05)*(Vector3.FORWARD*length_m)
      assert(point.distance_to(target)<.003) # Only idle breathing moves the tip.
     if pose=="block" and frame>=15: assert(a.tip>=1.)
     if a.tip>=1.:
      assert(a.arms.l.visible and a.arms.l.grip_point.is_equal_approx(shaft*Vector3(0,0,-.50)))
      var span=fight.view.basis*(a.arms.r.grip_point-a.arms.l.grip_point)
      assert(absf(span.length()-.70)<.0001 and span.x>=a.RIGHT.x-a.LEFT.x)
    var angle=Vector2(a.bent.l if a.arms.l.visible else 0.,a.bent.r if a.arms.r.visible else 0.)
    # Hands locked on a maul cannot turn on its handle, so its wrists hinge further than the rest.
    # So does the hand that hauls back the crossbow's string.
    var stop=rad_to_deg(a.HINGE)+.1 if i in fight.MAULS or i==fight.BOLT_THROWER else 17.1
    assert(angle.is_finite() and angle.x<stop and angle.y<stop)
    if i==2: assert(angle.length()<.01)
    assert(a.band.visible==a.arms.l.visible)
    for side in a.arms:
     var arm=a.arms[side]
     if not arm.visible: continue
     assert(arm.transform.is_finite() and arm.basis.determinant()>.99)
     assert(arm.get_bone_count()==19 and arm.surface.skin.get_bind_count()==19)
     var palm=arm.get_bone_global_pose(2)
     assert(arm.get_bone_global_pose(0).origin.is_equal_approx(palm.origin))
     assert((arm.position-arm.basis*arm.poses[arm.grip_name].offset).distance_to(arm.grip_point)<.001)
     assert((arm.transform*arm.get_bone_global_pose(1).origin).distance_to(arm.elbow)<.001)
     assert(absf(arm.wrist_frame.origin.distance_to(arm.elbow)-.35)<.0001)
     assert(arm.position.distance_to(arm.wrist_frame.origin)<.001)
     for j in range(3,19): assert(arm.get_bone_global_pose(j).is_finite())
     assert(arm.get_bone_pose_scale(1).is_equal_approx(Vector3.ONE))
    peak=peak.max(angle)
   print(fight.WEAPONS[i].id," ",pose," L/R ",peak.round())
   peak=Vector2.ZERO

 fight.held=2
 fight.health=fight.max_health()*.25
 g.say("Test")
 fight.pose(0.)
 assert(a.band.visible and a.band.speaking and a.band.screen.get_shader_parameter("talking"))
 assert(is_equal_approx(a.band.screen.get_shader_parameter("health"),.25))
 g.say("Test",1.,"ISSA")
 fight.pose(0.)
 assert(not a.band.speaking)
 print("PASS Titan wrists, digits, grips and MARA link")

func studio():
 var vp=SubViewport.new()
 vp.size=Vector2i(1024,1024)
 vp.transparent_bg=true
 vp.own_world_3d=true
 vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 vp.msaa_3d=Viewport.MSAA_4X
 root.add_child(vp)
 var cam=Camera3D.new()
 vp.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.position.z=4.
 cam.current=true
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d9e8ff")
 env.ambient_light_energy=.72
 cam.environment=env
 for light in [[Vector3(-.86,-.56,0),2.3,Color("ffebcc")],[Vector3(.27,1.35,0),.85,Color("a9ccff")],[Vector3(-.45,2.9,0),3.,Color("ffeddb")]]:
  var lamp=DirectionalLight3D.new()
  vp.add_child(lamp)
  lamp.rotation=light[0]
  lamp.light_energy=light[1]
  lamp.light_color=light[2]
 for i in range(fight.BOW,fight.MAUL+3):
  var id=fight.WEAPONS[i].id if i<=fight.MAUL else ["arrow","wooden_arrow"][i-fight.MAUL-1]
  if args.has("--wood-icon") and id!="wooden_arrow": continue
  var node=Node3D.new()
  vp.add_child(node)
  if id=="canopy_bow":
   var bow=fight.arms.forged
   bow.bend(0.,false)
   for obj in fight.models[i].get_children():
    if obj.visible: node.add_child(obj.duplicate())
  else: fight.Forge.mount(node,id)
  node.basis=Basis(Vector3.BACK,-.81)*Basis(Vector3.RIGHT,.18)*Basis(Vector3.UP,1.25)
  var bounds=AABB()
  for obj in node.get_children():
   for p in obj.mesh.get_faces(): bounds=bounds.expand(node.basis*(obj.transform*p))
  node.position=-bounds.get_center()
  cam.size=maxf(bounds.size.x,bounds.size.y)*1.08
  for j in 2: await process_frame
  await RenderingServer.frame_post_draw
  var im=vp.get_texture().get_image()
  im.fix_alpha_edges()
  im.resize(256,256,Image.INTERPOLATE_LANCZOS)
  print(id," ",im.save_png("res://icons/"+id+".png"))
  node.free()
 if args.has("--human"):
  var doc=GLTFDocument.new()
  var state=GLTFState.new()
  assert(doc.append_from_file(args[args.find("--human")+1],state)==OK)
  var human=doc.generate_scene(state)
  vp.add_child(human)
  var rig=human.find_children("*","Skeleton3D",true,false)[0]
  print("Bones ",rig.get_bone_count())
  for j in rig.get_bone_count():
   var p=rig.global_transform*rig.get_bone_global_rest(j).origin
   if p.x>.36: print(j," ",rig.get_bone_name(j)," ",rig.get_bone_parent(j)," ",p)
  vp.transparent_bg=false
  env.background_mode=Environment.BG_COLOR
  env.background_color=Color("22333e")
  cam.position.y=.85
  cam.size=1.88
  for j in 2:
   if j==1:
    cam.size=.45
    cam.position=Vector3(.595,1.29,4)
   for k in 3: await process_frame
   await RenderingServer.frame_post_draw
   print("human ",vp.get_texture().get_image().save_png(dest.path_join("Human%d.png"%j)))
