extends SceneTree
# Godot -s art/view_capwood.gd [-- absolute_output_directory]
var stage=preload("res://art/capwood_stage.gd").new()
const SHOTS={
 "lanternback":[Vector3(0,1.45,-.52),3.86,-1.08,.014],
 "cinderling":[Vector3(0,.256,0),.735,-.62,.16],
 "ambermaw":[Vector3(0,.85,-.21),2.49,-.91,.138],
 "drape":[Vector3(0,-.33,0),2.02,-.67,-.71],
 "hushcap":[Vector3(0,1.1,0),2.71,.31,.046]}
var camera=Camera3D.new()
var actor
var current=0
var yaw=0.
var pitch=0.
var distance=1.
var drag=false
var moving=false
var saving=false

func _init(): call_deferred("start")

func start():
 root.add_child(stage)
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("213339")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("deedff")
 env.ambient_light_energy=.46
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.ssao_enabled=true
 env.tonemap_exposure=.8
 root.msaa_3d=Viewport.MSAA_4X
 var floor_mesh=MeshInstance3D.new()
 var floor_mat=ShaderMaterial.new()
 floor_mat.shader=Shader.new()
 floor_mat.shader.code="""shader_type spatial;
 varying vec2 world_xz;
 void vertex(){world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
 void fragment(){
  float fade=1.-smoothstep(3.,9.,length(world_xz));
  ALBEDO=vec3(.014,.024,.029)*fade;
  EMISSION=vec3(.012,.029,.036)*(1.-fade);
  ROUGHNESS=1.;
  SPECULAR=0.;
 }"""
 floor_mesh.mesh=PlaneMesh.new()
 floor_mesh.mesh.size=Vector2(300,300)
 floor_mesh.material_override=floor_mat
 floor_mesh.name="Floor"
 root.add_child(floor_mesh)
 camera.environment=env
 camera.fov=27
 camera.near=.015
 root.add_child(camera)
 for l in [[Vector3(-42,-29,0),"ffe2c6",1.22],[Vector3(-24,139,0),"a5deff",1.79],[Vector3(5,46,0),"ffccbe",.21]]:
  var light=DirectionalLight3D.new()
  light.rotation_degrees=l[0]
  light.light_color=Color(l[1])
  light.light_energy=l[2]
  light.shadow_enabled=l[2]<1.6 and l[2]>1.
  light.shadow_blur=2.5
  light.directional_shadow_max_distance=16.
  root.add_child(light)
 var args=OS.get_cmdline_user_args()
 saving=not args.is_empty()
 root.window_input.connect(input)
 show_animal(0)
 if saving:
  for i in SHOTS.size():
   show_animal(i)
   var name=actor.species
   await shot(args[0].path_join(name+".png"))
   actor.display=1.-actor.display
   actor.damage=1.
   for tick in 80:
    stage.c.state="eat" if name=="lanternback" else "idle"
    actor.follow(stage.c,1./60.,.0 if name=="hushcap" else .45)
   if name=="drape":
    pitch=-.14
    distance=.68
   if name=="hushcap":
    pitch=.26
    distance=.96
   orbit()
   await shot(args[0].path_join(name+"-pose.png"))
   if name!="drape":
    show_animal(i)
    yaw=-1.34
    orbit()
    actor.phase=0.
    stage.c.pace=.9 if name=="cinderling" else 1.7
    for tick in 47:
     actor.follow(stage.c,1./60.,0.)
    await shot(args[0].path_join(name+"-walk.png"))
  quit()

func shot(path):
 for f in 5: await RenderingServer.frame_post_draw
 var result=root.get_texture().get_image().save_png(path)
 print(path," ",error_string(result))

func show_animal(i):
 current=posmod(i,SHOTS.size())
 var kind=SHOTS.keys()[current]
 actor=stage.mount(kind)
 root.get_node("Floor").visible=kind!="drape"
 actor.display=0. if kind=="drape" else 1.
 actor.pose(3.)
 yaw=SHOTS[kind][2]
 pitch=SHOTS[kind][3]
 distance=1.
 orbit()

func orbit():
 var view=SHOTS[actor.species]
 var offset=Vector3(sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))
 var size=actor.SIZE[actor.species]
 camera.position=(view[0]+offset*view[1]*2.09*distance)*size
 root.get_node("Floor").visible=actor.species!="drape" and camera.position.y>0.
 camera.look_at(view[0]*size)
 root.title="Capwood   /   "+actor.species.capitalize()+"     |     Left/right: species     Drag: orbit     Wheel: zoom     Space: pose     W: stride"

func input(e):
 if saving: return
 if e.is_action_pressed("ui_cancel"): quit()
 if e.is_action_pressed("ui_right"): show_animal(current+1)
 if e.is_action_pressed("ui_left"): show_animal(current-1)
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_SPACE:
   actor.display=1.-actor.display
   actor.damage=1.-actor.damage
  if e.keycode==KEY_W: moving=not moving
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT: drag=e.pressed
  if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   distance=clampf(distance*(.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.14),.32,2.6)
   orbit()
 if e is InputEventMouseMotion and drag:
  yaw-=e.relative.x*.009
  pitch=clampf(pitch+e.relative.y*.009,-1.55,1.55)
  orbit()

func _process(dt):
 if actor and not saving:
  stage.c.pace=(.95 if actor.species=="cinderling" else 1.7) if moving else 0.
  var eating=actor.species=="lanternback" and actor.display<.5 and not moving
  stage.c.state="eat" if eating else "idle"
  actor.follow(stage.c,dt,.45*actor.damage if actor.species!="hushcap" else 0.)
 return false
