extends SubViewport
# The pack owns this private turntable. Render only on changes to gear or angle.
# Him, posed, and everything he can wear: painted from its concept sheet by art/wear/tailor.py
const FIGURE=preload("res://models/figure.res")
const SLOTS=["Head","Body","Legs","Boots","Cape","Pack","Off hand"]
# What he wears under it all, and which of it each piece takes the place of
const PLAIN=["base_shirt","base_trousers","base_belt","base_boots","base_watch"]
const INSTEAD={"scout_vest":"base_shirt","amber_plate":"base_shirt","dune_vest":"base_shirt","tile_plate":"base_shirt",
 "scout_legs":"base_trousers","dune_legs":"base_trousers",
 "scout_boots":"base_boots","amber_boots":"base_boots","dune_boots":"base_boots","tile_boots":"base_boots"}
# His own trousers, and the tight ones, go into these
const TALL={"dune_boots":.46}
const GUARDS=["canopy_buckler","amber_shield","shell_guard","mirror_shield"]
var actor=Node3D.new()
var camera=Camera3D.new()
var pieces={}
var outfit=[]
var zoom=1.

func setup():
 size=Vector2i(948,1080)
 own_world_3d=true
 transparent_bg=true
 msaa_3d=Viewport.MSAA_4X
 render_target_update_mode=UPDATE_DISABLED
 add_child(actor)
 add_child(camera)
 camera.current=true
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("f0f3ff")
 env.ambient_light_energy=.50
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=.80
 env.ssao_enabled=true
 env.ssao_radius=.18
 env.ssao_intensity=2.4
 camera.environment=env
 for spec in [[Vector3(-.62,-.87,0),2.1,"fff0e2"],[Vector3(-.1,1.22,0),.36,"a3d6ff"],[Vector3(-.38,2.56,0),2.4,"ffe2cb"]]:
  var light=DirectionalLight3D.new()
  light.rotation=spec[0]
  light.light_energy=spec[1]*.70
  light.shadow_enabled=spec[1]==2.1
  light.directional_shadow_max_distance=5.6
  light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
  light.shadow_normal_bias=.25
  light.shadow_opacity=.62
  light.shadow_blur=1.6
  light.light_color=Color(spec[2])
  add_child(light)
 var paint=FIGURE.get_meta("skin")
 var skin=StandardMaterial3D.new()
 skin.albedo_texture=ImageTexture.create_from_image(paint[0])
 skin.normal_enabled=true
 skin.normal_texture=ImageTexture.create_from_image(paint[1])
 skin.roughness=.76
 skin.metallic_specular=.22
 skin.albedo_color=Color("b9b6b6")
 var body=MeshInstance3D.new()
 body.mesh=FIGURE
 body.material_override=skin
 actor.add_child(body)
 for id in PLAIN: model(id)
 reset()

func reset():
 actor.rotation.y=-.42
 magnify(1.)

func magnify(value):
 zoom=clampf(value,1.,1.85)
 camera.position=Vector3(0,.925+(zoom-1.)*.46,4.)
 camera.fov=rad_to_deg(2.*atan(1.092/(4.*zoom)))
 render_target_update_mode=UPDATE_ONCE

func spin(amount):
 actor.rotate_y(amount)
 render_target_update_mode=UPDATE_ONCE

# The painted skin that came with a piece
static func fabric(mesh):
 var m=ShaderMaterial.new()
 m.shader=preload("res://wear.gdshader")
 var skin=mesh.get_meta("skin")
 m.set_shader_parameter("paint",ImageTexture.create_from_image(skin[0]))
 m.set_shader_parameter("relief",ImageTexture.create_from_image(skin[1]))
 m.set_shader_parameter("glow",1.3)
 return m

func model(id):
 if pieces.has(id): return pieces[id]
 var m=MeshInstance3D.new()
 m.name=id
 m.mesh=load("res://models/wear_%s.res"%id)
 m.material_override=fabric(m.mesh)
 if id in GUARDS:
  # Wrist to elbow, face canted outward
  var z=Vector3(-.225,.90,-.34).normalized()
  var x=Vector3(.46,.13,1.).cross(z).normalized()
  m.transform=Transform3D(Basis(x,z.cross(x),z),Vector3(.422,.992,.118))
 actor.add_child(m)
 pieces[id]=m
 return m

func dress(ids):
 if ids==outfit: return
 # What comes off is let go, so trying on everything never piles up
 for id in outfit:
  if id!="" and id not in ids:
   pieces[id].queue_free()
   pieces.erase(id)
 outfit=ids.duplicate()
 for id in outfit:
  if id!="": model(id)
 for id in PLAIN: pieces[id].visible=not outfit.any(func(v): return INSTEAD.get(v,"")==id)
 var hem=-9.
 for id in outfit: hem=maxf(hem,TALL.get(id,-9.))
 for id in ["base_trousers","scout_legs"]:
  if pieces.has(id): pieces[id].material_override.set_shader_parameter("hem",hem)
 render_target_update_mode=UPDATE_ONCE
