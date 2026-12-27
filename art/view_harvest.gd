extends SceneTree
# Run with godot -s art/view_harvest.gd [-- --forage] for material icons.
const Forage=preload("res://capwood_forage.gd")
func _init(): call_deferred("run")

func run():
 var view=SubViewport.new()
 view.size=Vector2i(768,768)
 view.transparent_bg=true
 view.own_world_3d=true
 view.msaa_3d=Viewport.MSAA_4X
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var world=preload("res://basin.gd").new()
 var camera=Camera3D.new()
 view.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.environment=Environment.new()
 camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 camera.environment.ambient_light_energy=.58
 camera.environment.ambient_light_color=Color("dbdfff")
 for spec in [[Vector3(-.82,-.8,0),3.4,"ffdfbd"],[Vector3(-.31,2.8,0),3.1,"c4eaff"]]:
  var light=DirectionalLight3D.new()
  light.rotation=spec[0]
  light.light_energy=spec[1]
  light.light_color=Color(spec[2])
  light.shadow_enabled=true
  view.add_child(light)
 var ids=Forage.ITEMS if "--forage" in OS.get_cmdline_user_args() else ["cinderwood","blackstone"]
 var paint=ShaderMaterial.new()
 paint.shader=preload("res://capwood_forage.gdshader")
 for id in ids:
  var obj=Node3D.new()
  view.add_child(obj)
  if id in Forage.ITEMS:
   var visual=MeshInstance3D.new()
   var forms=Forage.new()
   visual.mesh=forms.bundle(paint) if id=="mycelium_fiber" else forms.build(id,paint)
   if id=="mycelium_fiber": visual.rotation.z=-.69
   obj.add_child(visual)
   var center=visual.get_aabb().get_center()
   camera.look_at_from_position(center+Vector3(-3.,2.4,6.),center)
   camera.size={"mycelium_fiber":1.54,"glowcap":1.57,"spore_powder":1.5}[id]
  elif id=="blackstone":
   var rock=world.wilds.cap.basalt
   rock.setup(world)
   var visual=MeshInstance3D.new()
   visual.mesh=rock.meshes[1]
   obj.add_child(visual)
   camera.look_at_from_position(Vector3(-3,4,6),Vector3(0,.4,0))
   camera.size=3.8
  else:
   var rack=preload("res://rack_timber.gd").new()
   for i in 3:
    var visual=MeshInstance3D.new()
    visual.mesh=rack._billet(Vector3(0,0,.182),i+2,false)
    visual.material_override=rack.cinder
    visual.position=[Vector3(-.19,-.14,0),Vector3(.19,-.14,0),Vector3(0,.167,0)][i]
    obj.add_child(visual)
   camera.look_at_from_position(Vector3(-4.,4.,5.),Vector3.ZERO)
   camera.size=1.49
  for j in 5: await RenderingServer.frame_post_draw
  var image=view.get_texture().get_image()
  image.fix_alpha_edges()
  image.resize(256,256,Image.INTERPOLATE_LANCZOS)
  print(id," ",error_string(image.save_png("res://icons/"+id+".png")))
  obj.free()
 world.timber.free()
 world.wilds.horizon.free()
 world.wilds.free()
 world.free()
 quit()
