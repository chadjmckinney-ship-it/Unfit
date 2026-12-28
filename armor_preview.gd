extends SubViewport
# The pack owns this private turntable. Render only on changes to gear or angle.
const SHIELDS=preload("res://models/cinder_shields.res")
const PACK=preload("res://models/hushcap_pack.res")
const PAINT=preload("res://cinder_armor.gdshader")
const WARDROBE="res://models/cinder_armor.res"
const SLOTS=["Head","Body","Legs","Boots","Cape","Pack","Off hand"]
# In the order art/hushcap_pack.py cuts the pack's shoulder straps, after the bare shirt
const VESTS=["hide_vest","scout_vest","amber_plate"]
var actor=Node3D.new()
var camera=Camera3D.new()
var pieces={}
var kit
var tint=ShaderMaterial.new()
var outfit=[]
var pack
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
 env.ambient_light_color=Color("dce9ff")
 env.ambient_light_energy=.40
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=.80
 env.ssao_enabled=true
 env.ssao_radius=.18
 env.ssao_intensity=2.4
 camera.environment=env
 for spec in [[Vector3(-.62,-.87,0),2.1,"ffdfbb"],[Vector3(-.1,1.22,0),.36,"a3d6ff"],[Vector3(-.38,2.56,0),2.4,"ffbc80"]]:
  var light=DirectionalLight3D.new()
  light.rotation=spec[0]
  light.light_energy=spec[1]*.86
  light.shadow_enabled=spec[1]==2.1
  light.directional_shadow_max_distance=8.
  light.shadow_normal_bias=.25
  light.light_color=Color(spec[2])
  add_child(light)
 tint.shader=PAINT
 kit=load(WARDROBE)
 var skin=StandardMaterial3D.new()
 skin.albedo_texture=ImageTexture.create_from_image(kit.get_meta("albedo"))
 skin.normal_enabled=true
 skin.normal_texture=ImageTexture.create_from_image(kit.get_meta("normal"))
 skin.roughness=.76
 skin.albedo_color=Color("e4d6ca")
 model("titan").material_override=skin
 model("base")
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

func model(id):
 if pieces.has(id): return pieces[id]
 var m=MeshInstance3D.new()
 m.name=id
 m.material_override=tint
 if SHIELDS.has_meta(id) or id=="shell_guard":
  if id=="shell_guard":
   m.mesh=preload("res://models/shell_guard.res")
   m.material_override=preload("res://beast.gd").coat(id,false)
  else: m.mesh=SHIELDS.get_meta(id)
  # Wrist to elbow, face canted outward.
  var z=Vector3(-.225,.90,-.34).normalized()
  var x=Vector3(.46,.13,1.).cross(z).normalized()
  m.transform=Transform3D(Basis(x,z.cross(x),z),Vector3(.422,.992,.118))
 elif id=="hushcap_pack":
  m.mesh=PACK
  pack=ShaderMaterial.new()
  pack.shader=preload("res://hushcap_pack.gdshader")
  var skin=PACK.get_meta("skin")
  pack.set_shader_parameter("paint",ImageTexture.create_from_image(skin[0]))
  pack.set_shader_parameter("relief",ImageTexture.create_from_image(skin[1]))
  m.material_override=pack
 else:
  m.mesh=kit.get_meta(id)
 actor.add_child(m)
 pieces[id]=m
 return m

func dress(ids):
 if ids==outfit: return
 for id in outfit:
  if id!="": pieces[id].visible=false
 outfit=ids.duplicate()
 for id in outfit:
  if id!="": model(id).visible=true
 # Its shoulder straps are cut to lie over whatever is under them
 if pack: pack.set_shader_parameter("fit",2.+VESTS.find_custom(func(v): return v in outfit))
 render_target_update_mode=UPDATE_ONCE
