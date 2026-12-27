extends SceneTree
# -s art/view_carry.gd -- <output directory> or -- --check
var g
var actor
var dest
var check=false

func _init(): call_deferred("start")

func start():
 dest=OS.get_cmdline_user_args()[0]
 check=dest=="--check"
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.begin()
 g.hud.hide()
 g.world.set_day(1.)
 g.cam.current=true
 actor=g.rescue.issa
 g.set_player_pos(g.world.ground(0.,0.))
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 g.rescue.restore({"stage":g.rescue.CARRYING})
 for i in 40: tick()
 for joint in ["Hips","Head","Spine2","LeftLeg","RightLeg","LeftFoot","RightFoot","LeftHand","RightHand"]:
  print(joint," ",g.cam.to_local(actor.joint_world(joint)))
 if check:
  verify()
 elif OS.get_cmdline_user_args().has("--walk"):
  await walk()
 else:
  await shot("Forward")
  g.pitch=-.88
  tick()
  await shot("LookDown")
  g.pitch=-1.4
  tick()
  await shot("Boots")
  g.pitch=0.
  g.combat.held=1
  for i in 30: tick()
  await shot("Spear")
  g.combat.held=0
  for i in 30: tick()
  await side()
 quit()

func tick():
 g.update_camera()
 g.rescue.tick(1./60.)
 g.combat.pose(1./60.)

func shot(label):
 for i in 3: await process_frame
 await RenderingServer.frame_post_draw
 var err=root.get_texture().get_image().save_png(dest.path_join(label+".png"))
 print(label," ",error_string(err))

func side():
 for node in g.world.nodes: node.marker.hide()
 suit()
 var observer=Camera3D.new()
 root.add_child(observer)
 observer.current=true
 observer.fov=32
 var at=g.cam.position+Vector3(-.19,-.52,0.)
 observer.position=at+Vector3(-3.25,.04,-1.45)
 observer.look_at(at)
 await shot("Side")
 observer.position=at+Vector3(-1.0,.22,-3.37)
 observer.look_at(at)
 await shot("Front")
 observer.position=at+Vector3(-2.76,.08,2.2)
 observer.look_at(at)
 await shot("Back")

func verify():
 var f=g.combat
 var a=f.arms
 assert(actor.carrying and a.upper.visible and a.hands.l_x.visible)
 var foot=actor.joint_world("LeftFoot")
 var free_hand=a.hands.r_x.global_position
 for angle in [-1.43,-.7,.45,1.4]:
  g.pitch=angle
  g.update_camera()
  actor.pose(g,0.,false,true)
  f.pose(0.)
  assert(foot.distance_to(actor.joint_world("LeftFoot"))<.0002)
  assert(free_hand.distance_to(a.hands.r_x.global_position)>.08)
 for frame in 120:
  g.bob=frame*.19
  g.yaw=frame*.1
  g.pitch=1.4*sin(frame*.06)
  tick()
  var local=Transform3D(Basis(Vector3.UP,g.yaw),g.cam.global_position).affine_inverse()
  var head=local*actor.joint_world("Head")
  assert(head.x<-.3 and head.z>.4 and head.y<-.2)
  var knee=local*actor.joint_world("LeftLeg")
  assert(knee.x<-.24 and knee.z<-.12 and knee.y<-.37)
  assert((local*a.hands.l_x.global_position).distance_to(knee)<.205)
  assert(a.arms.l.global_transform.is_finite() and a.upper.global_transform.is_finite())
 for held in [1,2,3,0]:
  f.held=held
  for i in 24: tick()
  assert(a.upper.visible==(held<2))
  assert(a.hands.l.visible!=a.hands.l_x.visible)
  assert(a.hands.r.visible!=a.hands.r_x.visible)
  assert(f.models[held].visible)
 f.held=1
 f.blocking=true
 for i in 24: tick()
 assert(not a.upper.visible)
 f.blocking=false
 for i in 24: tick()
 assert(a.upper.visible)
 g.rescue.restore({"stage":g.rescue.SAFE,"home":[0,0,-1]})
 tick()
 assert(not actor.carrying and not a.upper.visible and not a.arms.l.visible)
 assert(actor.joint_world("Head").y>1.6)
 print("PASS shoulder carry, pitch, turning, gait, four tools, spear guard and set-down")

# The game is first-person. A preview-only suit gives the side view a shoulder
# and torso for scale. It never enters the landing scene during normal play.
func suit():
 var rig=Node3D.new()
 root.add_child(rig)
 rig.position=g.cam.global_position-Vector3.UP*1.66
 var cloth="455464"
 var joint="252e3b"
 var shell="8293a0"
 var trim="d9823f"
 # Chest, pressure collar, harness, helmet and visor.
 oval(rig,Vector3(0,1.224,.035),Vector3(.52,.76,.405),cloth)
 oval(rig,Vector3(0,1.32,-.047),Vector3(.54,.42,.34),shell)
 oval(rig,Vector3(0,1.49,.02),Vector3(.36,.19,.32),joint)
 oval(rig,Vector3(0,1.52,.02),Vector3(.345,.14,.33),shell)
 oval(rig,Vector3(0,1.66,.02),Vector3(.332,.39,.37),shell)
 oval(rig,Vector3(0,1.663,-.06),Vector3(.345,.266,.305),joint)
 oval(rig,Vector3(0,1.67,-.085),Vector3(.34,.216,.296),"234355",.23)
 oval(rig,Vector3(0,1.538,-.125),Vector3(.27,.086,.135),joint)
 oval(rig,Vector3(0,.922,.045),Vector3(.49,.38,.381),joint)
 band(rig,Vector3(0,1.015,.045),Vector3.UP,.25,.088,joint,.78)
 band(rig,Vector3(0,1.042,.045),Vector3.UP,.254,.012,trim,.78)
 for sign_x in [-1,1]:
  var s=float(sign_x)
  var shoulder=Vector3(s*.295,1.424,.013)
  oval(rig,shoulder,Vector3(.276,.26,.32),cloth)
  oval(rig,shoulder+Vector3(.012*s,.055,.0),Vector3(.266,.21,.337),shell)
  band(rig,Vector3(s*.16,1.65,.036),Vector3.RIGHT,.089,.056,joint)
  band(rig,Vector3(s*.19,1.65,.036),Vector3.RIGHT,.065,.014,trim)
  band(rig,Vector3(s*.198,1.65,.036),Vector3.RIGHT,.048,.014,shell)
  var k=Vector3(s*.166,.523,-.042+.1*s)
  var hip=Vector3(s*.133,.922,.037)
  var ankle=Vector3(s*.173,.124,.03+.20*s)
  limb(rig,hip,k,.119,cloth)
  limb(rig,k,ankle,.095,cloth)
  oval(rig,k,Vector3(.215,.223,.218),joint)
  oval(rig,k+Vector3(0,0,-.063),Vector3(.181,.218,.143),shell)
  band(rig,k.lerp(ankle,.38),k-ankle,.097,.028,trim)
  oval(rig,ankle-Vector3(0,.04,.059),Vector3(.216,.19,.375),joint)
  oval(rig,Vector3(.172*s,1.01,-.117),Vector3(.15,.166,.095),cloth)
  band(rig,Vector3(s*.156,1.303,-.18),Vector3(.11*s,1.,.17),.037,.343,joint,.72)
 if g.combat.arms.arms.r.visible:
  # Only the first-person sleeve stretches all the way past the camera.
  var arm=g.combat.arms.arms.r
  var joint_at=arm.global_position+arm.global_basis.z.normalized()*.325
  arm.global_basis=arm.global_basis.scaled_local(Vector3(1,1,.39))
  limb(rig,Vector3(.3,1.428,0),rig.to_local(joint_at),.093,cloth)
  oval(rig,rig.to_local(joint_at),Vector3(.169,.157,.16),joint)

func oval(parent,at,dimensions,tint,rough=.68):
 var m=SphereMesh.new()
 m.radius=.5
 m.height=1.
 var part=shape(parent,m,at,tint,rough)
 part.scale=dimensions
 return part

func band(parent,at,direction,radius,height,tint,depth=1.):
 var m=CylinderMesh.new()
 m.top_radius=radius
 m.bottom_radius=radius
 m.height=height
 var part=shape(parent,m,at,tint,.57)
 part.quaternion=Quaternion(Vector3.UP,direction.normalized())
 part.scale.z=depth

func limb(parent,start,end,radius,tint):
 var m=CapsuleMesh.new()
 m.radius=radius
 m.height=start.distance_to(end)+1.5*radius
 var part=shape(parent,m,(start+end)*.5,tint,.81)
 part.quaternion=Quaternion(Vector3.UP,(end-start).normalized())

func shape(parent,m,at,tint,rough):
 var part=MeshInstance3D.new()
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(tint)
 mat.roughness=rough
 part.mesh=m
 part.material_override=mat
 parent.add_child(part)
 part.position=at
 return part

func walk():
 # A level approach to the crashed hull, then a quick look down at the hold.
 for node in g.world.nodes: node.marker.hide()
 for i in 144:
  var t=i/30.
  var travel=4.5*t
  g.bob=travel*1.8
  g.pitch=-.045-.68*(smoothstep(1.45,2.23,t)-smoothstep(2.92,3.78,t))
  g.yaw=.075*sin(t*1.53)+.25*smoothstep(3.,4.8,t)
  g.set_player_pos(g.world.ground(-1.23+.86*smoothstep(11.,19.,travel),21.75-travel))
  assert(g.world.clear_at(g.pos,.35))
  g.update_camera()
  g.rescue.tick(1./30.)
  g.combat.pose(1./30.)
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image()
  var err=image.save_png(dest.path_join("walk%03d.png"%i))
  assert(err==OK)
 print("Captured 144 walking frames")
