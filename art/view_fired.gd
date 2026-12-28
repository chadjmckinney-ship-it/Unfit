extends SceneTree
# Pictures of the Glass Flats brick set, from the baked models.
# Run: godot --path . -s art/view_fired.gd -- <output folder> [shot ...]
const Model=preload("res://fired_model.gd")
var kit=Model.new()
var view=SubViewport.new()
var stage=Node3D.new()
var camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var out="."

func _init(): call_deferred("run")

func put(file,at=Vector3.ZERO,yaw=0.,parent=null):
 return kit.show(stage if parent==null else parent,file,file,at,yaw)

func clear():
 for n in stage.get_children(): n.free()

func shoot(name,from,to,fov=50.,size=Vector2i(1920,1080)):
 view.size=size
 camera.fov=fov
 camera.look_at_from_position(from,to)
 for i in 6: await RenderingServer.frame_post_draw
 var im=view.get_texture().get_image()
 print(name," ",error_string(im.save_png(out+"/"+name+".png")))

func setup():
 DisplayServer.window_set_size(Vector2i(480,270))
 view.own_world_3d=true
 view.msaa_3d=Viewport.MSAA_4X
 view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 view.positional_shadow_atlas_size=4096
 root.add_child(view)
 view.add_child(stage)
 view.add_child(camera)
 var env=Environment.new()
 var sky=ProceduralSkyMaterial.new()
 sky.sky_top_color=Color(.20,.36,.66)
 sky.sky_horizon_color=Color(.78,.76,.72)
 sky.ground_bottom_color=Color(.50,.33,.22)
 sky.ground_horizon_color=Color(.80,.66,.52)
 sky.sun_angle_max=4.
 env.sky=Sky.new()
 env.sky.sky_material=sky
 env.background_mode=Environment.BG_SKY
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.ambient_light_energy=.85
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=1.05
 env.ssao_enabled=true
 env.ssao_radius=.6
 env.ssao_intensity=1.6
 env.ssil_enabled=true
 env.glow_enabled=true
 env.glow_intensity=.35
 env.glow_hdr_threshold=1.1
 camera.environment=env
 sun.rotation=Vector3(deg_to_rad(-42.),deg_to_rad(-38.),0.)
 sun.light_color=Color("fff0dc")
 sun.light_energy=1.55
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=45.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 sun.shadow_bias=.03
 sun.shadow_normal_bias=1.2
 sun.light_angular_distance=.6
 view.add_child(sun)
 # Copper sand, level with the outside ground. The footing's deck stands .6 above it.
 var ground=MeshInstance3D.new()
 ground.mesh=PlaneMesh.new()
 ground.mesh.size=Vector2(400,400)
 var sand=StandardMaterial3D.new()
 sand.albedo_color=Color("b9774b")
 sand.roughness=1.
 var grain=NoiseTexture2D.new()
 grain.noise=FastNoiseLite.new()
 grain.noise.frequency=.02
 grain.as_normal_map=true
 grain.bump_strength=2.5
 grain.seamless=true
 sand.normal_enabled=true
 sand.normal_texture=grain
 sand.uv1_scale=Vector3(60,60,60)
 ground.material_override=sand
 ground.position.y=-.6
 ground.name="Sand"
 view.add_child(ground)
 kit.kitchen=preload("res://kitchen_model.gd").new()

# Nine footings, three by three, with their open sides and corners
func deck(nx,nz):
 for i in nx:
  for k in nz:
   var at=Vector3(i*2.-nx+1.,0,k*2.-nz+1.)
   put("fired_footing",at)
   if k==nz-1: put("fired_footing_edge",at)
   if k==0: put("fired_footing_edge",at,PI)
   if i==nx-1: put("fired_footing_edge",at,PI*.5)
   if i==0: put("fired_footing_edge",at,-PI*.5)
 for q in 4:
  var yaw=q*PI*.5
  var at=Vector3((nx-1.) if q in [0,1] else -(nx-1.),0,(nz-1.) if q in [0,3] else -(nz-1.))
  put("fired_footing_corner",at,[0.,PI*.5,PI,-PI*.5][q])

func home():
 clear()
 home_into()

func home_into():
 deck(3,3)
 var top=2.5
 # The room: two bays deep behind a porch one bay deep, under one roof with its gable to the front
 for x in [-2.,0.,2.]:
  put("fired_wall_%d"%(int(x+2.)/2%2),Vector3(x,0,-3),PI)
  put("fired_arch",Vector3(x,0,3))
 put("fired_window",Vector3(-2,0,1))
 put("fired_doorway",Vector3(0,0,1))
 put("fired_doorway_leaf",Vector3(-.435,0,1.03),deg_to_rad(74.))
 put("fired_window",Vector3(2,0,1))
 for z in [-2.,0.]:
  put("fired_wall_%d"%(int(z+2.)/2%2),Vector3(3,0,z),PI*.5)
  put("fired_wall_%d"%(1-int(z+2.)/2%2),Vector3(-3,0,z),-PI*.5)
 for x in [-3.,3.]: put("fired_arch",Vector3(x,0,2),PI*.5 if x>0. else -PI*.5)
 for x in [-3.,-1.,1.,3.]:
  put("fired_pier",Vector3(x,0,-3))
  put("fired_pier",Vector3(x,0,1))
  put("fired_pier_shod",Vector3(x,0,3))
 for x in [-3.,3.]: put("fired_pier",Vector3(x,0,-1))
 # The roof: a slope each side, the ridge down the middle
 for z in [-2.,0.,2.]:
  for x in [-2.,2.]:
   var yaw=PI*.5 if x>0. else -PI*.5
   put("fired_roof",Vector3(x,top,z),yaw)
   put("fired_roof_eave",Vector3(x,top,z),yaw)
  put("fired_roof_ridge",Vector3(0,top+1.25,z),PI*.5)
 # The gable ends: a fan of Stormglass under the curve of the ridge at the front, plain brick behind
 put("fired_slope_r",Vector3(-2,top,3))
 put("fired_half_up",Vector3(0,top,3))
 put("fired_slope_l",Vector3(2,top,3))
 put("fired_gable_fan",Vector3(0,top+1.25,3))
 put("fired_slope_l",Vector3(-2,top,-3),PI)
 put("fired_half_up",Vector3(0,top,-3),PI)
 put("fired_slope_r",Vector3(2,top,-3),PI)
 put("fired_gable",Vector3(0,top+1.25,-3),PI)
 put("fired_chimney",Vector3(2.2,top+.80,-2))
 put("fired_rod",Vector3(3.9,-.6,-3.7),.4)
 var at=Vector3(-5.3,-.6,2.2)
 for f in ["fired_stack","fired_stack_brick","fired_stack_tile","fired_stack_clay"]: put(f,at,.5)

func line_up():
 clear()
 var back=-2.4
 # Middle row: wall, doorway, window, a porch arch with the fanlight over it, half wall
 put("fired_wall_0",Vector3(-7.5,0,back))
 for x in [-8.5,-6.5]: put("fired_pier",Vector3(x,0,back))
 put("fired_doorway",Vector3(-4.3,0,back))
 put("fired_doorway_leaf",Vector3(-4.3-.435,0,back+.03),deg_to_rad(-24.))
 for x in [-5.3,-3.3]: put("fired_pier",Vector3(x,0,back))
 put("fired_window",Vector3(-1.1,0,back))
 for x in [-2.1,-.1]: put("fired_pier",Vector3(x,0,back))
 put("fired_arch",Vector3(2.1,0,back))
 put("fired_fanlight",Vector3(2.1,2.5,back))
 for x in [1.1,3.1]: put("fired_pier_shod",Vector3(x,0,back))
 put("fired_half_wall",Vector3(5.3,0,back))
 for x in [4.3,6.3]: put("fired_pier_half",Vector3(x,0,back))
 put("fired_half_up",Vector3(8.2,0,back))
 # Back row: the roof
 var far=-7.2
 put("fired_roof",Vector3(-7.6,.3,far))
 put("fired_roof_eave",Vector3(-7.6,.3,far))
 put("fired_roof_top",Vector3(-7.6,.3,far))
 put("fired_roof_ridge",Vector3(-4.6,.3,far))
 for yaw in [0.,PI]: put("fired_roof_eave",Vector3(-4.6,.3,far),yaw)
 put("fired_roof_outer",Vector3(-1.5,.3,far))
 put("fired_roof_inner",Vector3(1.9,.3,far))
 put("fired_slope_r",Vector3(4.6,0,far))
 put("fired_half_up",Vector3(6.6,0,far))
 put("fired_gable_fan",Vector3(6.6,1.25,far))
 put("fired_slope_l",Vector3(8.6,0,far))
 put("fired_gable",Vector3(10.4,0,far+1.2))
 # Front row
 var front=1.4
 var f=Vector3(-7.4,.6,front)
 put("fired_footing",f)
 for q in 4: put("fired_footing_edge",f,q*PI*.5)
 for q in 4: put("fired_footing_corner",f,q*PI*.5)
 put("fired_floor",Vector3(-4.2,.22,front))
 put("fired_chimney",Vector3(-1.6,.45,front))
 for m in ["fired_stack","fired_stack_brick","fired_stack_tile","fired_stack_clay"]: put(m,Vector3(1.,0,front),0.)
 put("fired_doorway_leaf",Vector3(3.2,0,front+.2),deg_to_rad(-12.))
 put("fired_rod",Vector3(5.4,0,front))

func run():
 var args=Array(OS.get_cmdline_user_args())
 out=args[0]
 var want=args.slice(1)
 setup()
 await process_frame
 if want.is_empty() or "kit" in want:
  line_up()
  stage.position.y=-.6
  await shoot("Kit",Vector3(-.1,9.5,17.),Vector3(-.1,.6,-3.2),31.,Vector2i(2400,1350))
  await shoot("Kit - roof pieces",Vector3(-.4,6.5,.5),Vector3(-.4,.6,-7.2),46.,Vector2i(2400,1000))
  await shoot("Kit - corners",Vector3(.4,4.6,-2.6),Vector3(.2,.7,-7.2),40.)
  await shoot("Kit - window",Vector3(-.2,1.55,1.3),Vector3(-1.1,1.4,-2.4),40.)
  await shoot("Kit - doorway",Vector3(-3.3,1.55,1.5),Vector3(-4.3,1.35,-2.4),40.)
  stage.position.y=0.
 if want.is_empty() or "home" in want:
  home()
  await shoot("Home",Vector3(-8.4,2.1,10.2),Vector3(0.,1.9,.6),40.)
  await shoot("Home - front",Vector3(.6,1.7,12.5),Vector3(0.,2.2,3.),36.)
  await shoot("Home - gable",Vector3(1.2,3.6,7.2),Vector3(0.,4.,3.),30.)
  await shoot("Home - window",Vector3(-3.4,1.7,5.4),Vector3(-2.,1.55,1.),30.)
  await shoot("Home - arcade",Vector3(-2.75,1.62,2.05),Vector3(2.5,1.55,2.3),62.)
  await shoot("Home - roof",Vector3(8.,8.5,-9.),Vector3(0.,2.6,0.),40.)
  await shoot("Home - ridge",Vector3(4.4,5.4,6.6),Vector3(.2,3.9,2.4),38.)
  await shoot("Home - inside",Vector3(2.3,1.55,-2.3),Vector3(-1.2,2.1,1.),72.)
  await shoot("Home - porch bay",Vector3(-4.3,1.7,5.6),Vector3(-2.1,1.9,3.),40.)
 if "cost" in want:
  # What it costs to draw: nothing, one home, nine homes
  var rid=view.get_viewport_rid()
  RenderingServer.viewport_set_measure_render_time(rid,true)
  camera.fov=60.
  view.size=Vector2i(1920,1080)
  for count in [0,1,9]:
   clear()
   var tris=0
   for i in count:
    var lot=Node3D.new()
    stage.add_child(lot)
    lot.position=Vector3((i%3-1)*13.,0,(i/3-1)*13.) if count>1 else Vector3.ZERO
    var kept=stage
    stage=lot
    home_into()
    stage=kept
    for m in lot.get_children(): tris+=m.mesh.get_faces().size()/3
   camera.look_at_from_position(Vector3(-16.,7.,22.) if count>1 else Vector3(-8.4,2.1,10.2),Vector3(0,1.9,.6))
   for i in 20: await RenderingServer.frame_post_draw
   var cpu=0.
   var gpu=0.
   for i in 60:
    await RenderingServer.frame_post_draw
    cpu+=RenderingServer.viewport_get_measured_render_time_cpu(rid)
    gpu+=RenderingServer.viewport_get_measured_render_time_gpu(rid)
   print("COST homes ",count," triangles ",tris," cpu ms ",snappedf(cpu/60.,.01)," gpu ms ",snappedf(gpu/60.,.01))
 quit()
