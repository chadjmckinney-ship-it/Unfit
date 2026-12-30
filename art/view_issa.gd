extends SceneTree
# Run with -s art/view_issa.gd -- <output directory> to check the actual game rig.
var cam
var actor
var dest
var pos=Vector3(0,0,2.4)
var day=.8
var bob=0.
var yaw=0.
var channel=""
var message_time=0.
var mode="play"

func _init(): call_deferred("start")

func start():
 if OS.get_cmdline_user_args().has("--check"):
  check_rig()
  quit()
  return
 dest=OS.get_cmdline_user_args()[0]
 if OS.get_cmdline_user_args().has("--landfall"):
  await landfall()
  quit()
  return
 cam=Camera3D.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("26323c")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("deedff")
 env.ambient_light_energy=.44
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.ssao_enabled=true
 root.msaa_3d=Viewport.MSAA_4X
 cam.environment=env
 cam.near=.015
 root.add_child(cam)
 for l in [[Vector3(-42,-29,0),"ffe2c6",1.22],[Vector3(-24,139,0),"a5deff",1.02],[Vector3(5,46,0),"ffccbe",.21]]:
  var light=DirectionalLight3D.new()
  light.rotation_degrees=l[0]
  light.light_color=Color(l[1])
  light.light_energy=l[2]
  light.shadow_enabled=l[2]<1.6 and l[2]>1.
  light.shadow_blur=2.5
  light.directional_shadow_max_distance=16.
  root.add_child(light)
 actor=preload("res://issa.gd").new()
 root.add_child(actor)
 actor.cold=0.
 await shot("Idle",Vector3(0,1.07,0),5.1,.22,1.)
 await shot("Profile",Vector3(0,1.72,0),2.15,1.46,1.)
 await shot("Face",Vector3(.02,1.93,.05),.94,.08,1.1)
 await shot("Blink",Vector3(.02,1.93,.05),.94,.08,3.3)
 await shot("Hand",Vector3(.36,.91,.06),.82,.95,1.)
 channel="ISSA"
 message_time=5.
 actor.speech=1.
 actor.gesture=1.
 actor.talk_time=2.2
 await shot("Talk",Vector3(0,1.54,0),2.8,.15,2.2)
 await shot("Speech",Vector3(.02,1.93,.05),.94,-.14,2.24)
 actor.cold=1.
 await shot("Pod",Vector3(0,1.46,0),3.02,.14,1.,true)
 await shot("PodSide",Vector3(0,1.46,0),3.02,1.42,1.,true)
 cam.fov=75
 cam.transform=Transform3D.IDENTITY
 actor.pose(self,0.,false,true)
 await snap("Carry")
 quit()

func shot(label,at,dist,yaw,t,cold=false):
 cam.fov=27
 cam.position=at+Vector3(sin(yaw),.02,cos(yaw))*dist
 cam.look_at(at)
 actor.clock=t
 actor.pose(self,0.,cold,false)
 await snap(label)

func snap(label):
 await process_frame
 await RenderingServer.frame_post_draw
 var err=root.get_texture().get_image().save_png(dest.path_join(label+".png"))
 print(label," ",error_string(err))

func landfall():
 var g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.begin()
 g.hud.hide()
 g.combat.view.hide()
 g.world.set_day(1.)
 g.cam.current=true
 actor=g.rescue.issa
 var r=g.rescue
 var pod=r.pod.position
 var forward=r.pod.basis.z
 g.set_player_pos(pod+forward*3.17)
 g.cam.position=g.pos+Vector3.UP*1.66
 g.cam.look_at(pod+Vector3.UP*1.11)
 g.cam.fov=43
 r.tick(0.)
 await snap("Landfall")
 r.restore({"stage":r.CARRYING})
 g.cam.fov=75
 g.cam.position=Vector3(0,1.66,0)
 g.cam.rotation=Vector3.ZERO
 g.combat.view.show()
 r.tick(.016)
 for i in 24: g.combat.pose(.016)
 await snap("InArms")
 g.combat.view.hide()
 var site=g.world.ground(-2.,1.)
 r.restore({"stage":r.SAFE,"home":[site.x,site.y,site.z]})
 g.set_player_pos(site+Vector3(-.5,0,1.65))
 g.cam.position=g.pos+Vector3.UP*1.66
 g.cam.look_at(site+Vector3.UP*1.59)
 g.cam.fov=42
 g.say("Test",8.,"ISSA")
 r.tick(0.)
 for frame in 132: r.tick(1./60.)
 await snap("Home")
 g.cam.fov=27
 g.cam.position=site+Vector3(-.2,1.79,.99)
 g.cam.look_at(site+Vector3.UP*1.91)
 await snap("Close")
 g.day=.05
 g.world.set_day(g.day)
 r.tick(.016)
 await snap("Night")

# Independent of the player's saves. Exercise each clip and all gameplay overrides.
func gaze():
 var looks=PackedVector2Array()
 for pair in actor.gaze_controls:
  looks.append(Vector2(actor.eyes.get_blend_shape_value(pair[0]),actor.eyes.get_blend_shape_value(pair[1])))
 return looks

func check_rig():
 actor=preload("res://issa.gd").new()
 root.add_child(actor)
 var sk=actor.skeleton
 actor.chance.seed=413
 for part in [actor.lids,actor.eyes,actor.pendant]:
  assert(part.skin==actor.body.skin and part.get_parent()==sk)
 assert(actor.body.mesh.resource_name=="Issa - Live Wire 02")
 assert(actor.curls.size()==10 and actor.clips.size()==9)
 assert(actor.eyes.get_blend_shape_count()==8 and actor.lids.get_blend_shape_count()==2)
 var controls={}
 for pair in actor.gaze_controls:
  for k in pair:
   assert(k>=0 and not controls.has(k))
   controls[k]=true
 assert(controls.size()==8)
 var total=0
 for clip in actor.clips:
  for frame in actor.clips[clip].frames.size():
   for rotation in actor.clips[clip].frames[frame]: assert(rotation.is_normalized())
   assert(actor.clips[clip].roots[frame].is_finite())
   actor.sample_clip(clip,frame/actor.fps)
   actor.hands(frame/actor.fps,0.)
   for i in sk.get_bone_count():
    assert(sk.get_bone_global_pose(i).is_finite())
   total+=1
 assert(total==1242)
 actor.cold=0.
 for pair in 2:
  actor.clock=[3.3,2.53][pair]
  actor.pose(self,0.,false,false)
  assert(actor.lids.get_blend_shape_value(pair)>.99)
  assert(actor.lids.get_blend_shape_value(1-pair)<.01)
 # Blinks fall unevenly but always finish, and each pair has its own rhythm.
 for pair in 2:
  var beat=[4.31,5.79][pair]
  var gaps={}
  var last=-1.
  var shut=false
  for step in 30000:
   var t=step*.01
   var c=actor.blink_at(t,beat,[3.3,2.53][pair],[12.9898,78.233][pair])
   if c>.9 and not shut:
    if last>=0.: gaps[snappedf(t-last,.1)]=true
    last=t
   shut=c>.9
  assert(gaps.size()>12 and gaps.keys().min()>.35 and gaps.keys().max()<9.)
 # Every eye holds the player as they move, and no iris leaves its lids.
 for k in 200:
  var yaw=-.9+k*.009
  pos=Vector3(sin(yaw),0,cos(yaw))*1.6
  actor.rotation=Vector3.ZERO
  actor.look_at_player(self,0.,true,0.)
  var looks=gaze()
  assert(looks.size()==4)
  for i in 4:
   assert(looks[i].length()<=1.001)
   if absf(yaw)>.35: assert(signf(looks[i].x)==signf(yaw))
 # A small step moves only her eyes. A big one turns her until she faces the player.
 actor.rotation=Vector3.ZERO
 actor.turning=false
 pos=Vector3(sin(.25),0,cos(.25))*2.
 for frame in 120: actor.pose(self,1./60.,false,false)
 assert(actor.rotation.y==0. and gaze()[0].x>.2)
 pos=Vector3(sin(1.6),0,cos(1.6))*2.
 for frame in 180: actor.pose(self,1./60.,false,false)
 assert(absf(actor.rotation.y-1.6)<.06)
 actor.rotation=Vector3.ZERO
 # The upper pair looks away on its own while the lower pair stays put.
 pos=Vector3(0,0,1.6)
 var apart=0
 var start=null
 for frame in 1800:
  actor.look_at_player(self,1./60.,true,0.)
  var looks=gaze()
  if start==null: start=looks[0].x
  assert(absf(looks[0].x-start)<.08)
  if absf(looks[2].x+looks[3].x)>.6: apart+=1
 assert(apart>60 and apart<900)
 pos=Vector3(0,0,2.4)
 var last_finger=sk.get_bone_pose_rotation(actor.index.RightHandIndex1)
 channel="ISSA"
 message_time=7.
 var jaw_peak=0.
 for frame in 180:
  actor.pose(self,1./30.,false,false)
  jaw_peak=maxf(jaw_peak,sk.get_bone_pose_rotation(actor.index.jaw).get_angle())
 assert(jaw_peak>.09 and actor.gesture==1.)
 assert(not sk.get_bone_pose_rotation(actor.index.RightHandIndex1).is_equal_approx(last_finger))
 channel="MARA"
 for frame in 25: actor.pose(self,1./30.,false,false)
 assert(actor.speech==0. and actor.gesture==0. and actor.talk_time==0.)
 assert(sk.get_bone_pose_rotation(actor.index.jaw).is_equal_approx(Quaternion.IDENTITY))
 cam=Camera3D.new()
 root.add_child(cam)
 cam.position=Vector3(0,1.66,0)
 actor.pose(self,0.,false,true)
 var head=actor.joint_world("Head")-cam.position
 var knee=actor.joint_world("LeftLeg")-cam.position
 assert(head.x<0. and head.y<0. and head.z>0.)
 assert(knee.x<0. and knee.y<0. and knee.z<0.)
 for part in [actor.body,actor.eyes,actor.lids,actor.pendant]:
  assert(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 actor.position=Vector3.ZERO
 actor.pose(self,0.,false,false)
 for part in [actor.body,actor.eyes,actor.lids,actor.pendant]:
  assert(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
 print("PASS Issa, 1242 frames, 10 digits, two blink pairs, uneven blinks, four eyes on the player, speech, return to idle and shoulder carry")
