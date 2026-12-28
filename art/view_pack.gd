extends SceneTree
# godot --path . -s art/view_pack.gd
# Icons of the Hushcap Pack and of the crown it is made from, taken from the models themselves.
const Preview=preload("res://armor_preview.gd")
var stage=Preview.new()

func _init(): call_deferred("run")

func shot(item,id):
 var box=item.transform*item.mesh.get_aabb()
 stage.camera.position=box.get_center()+Vector3.BACK*4.
 stage.camera.size=maxf(box.size.x,box.size.y)*1.03
 # Close in on what is really there: a turned box is bigger than what it holds
 for i in 2:
  stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  for k in 3: await RenderingServer.frame_post_draw
  var im=stage.get_texture().get_image()
  var used=Rect2(im.get_used_rect())
  if i==0:
   var metre=stage.camera.size/im.get_height()
   var mid=used.get_center()-Vector2(im.get_size())*.5
   stage.camera.position+=Vector3(mid.x,-mid.y,0.)*metre
   stage.camera.size=maxf(used.size.x,used.size.y)*metre*1.04
  else:
   im.fix_alpha_edges()
   im.resize(256,256,Image.INTERPOLATE_LANCZOS)
   print(id," ",error_string(im.save_png("res://icons/"+id+".png")))

func run():
 root.add_child(stage)
 stage.setup()
 stage.size=Vector2i(1024,1024)
 stage.camera.environment.tonemap_exposure=1.05
 stage.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 stage.actor.rotation=Vector3.ZERO
 stage.dress(["hushcap_pack"])
 stage.pieces.base.hide()
 stage.pieces.titan.hide()
 var pack=stage.pieces.hushcap_pack
 # Off his back: none of the shoulder straps
 stage.pack.set_shader_parameter("fit",9.)
 pack.basis=Basis.from_euler(Vector3(.20,PI-.42,0.),EULER_ORDER_XYZ)
 await shot(pack,"hushcap_pack")
 pack.hide()
 # The crown is the Hushcap's own, cut out of its model
 var whole=preload("res://models/hushcap.res")
 var a=whole.surface_get_arrays(0)
 var keep=PackedInt32Array()
 var ids=a[Mesh.ARRAY_INDEX]
 for i in range(0,ids.size(),3):
  if absf(a[Mesh.ARRAY_TEX_UV2][ids[i]].x-2.)<.4: keep.append_array([ids[i],ids[i+1],ids[i+2]])
 a[Mesh.ARRAY_INDEX]=keep
 a[Mesh.ARRAY_BONES]=null
 a[Mesh.ARRAY_WEIGHTS]=null
 var cap=ArrayMesh.new()
 cap.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},whole.surface_get_format(0)&~(Mesh.ARRAY_FORMAT_BONES|Mesh.ARRAY_FORMAT_WEIGHTS)&((Mesh.ARRAY_FORMAT_CUSTOM_MASK<<Mesh.ARRAY_FORMAT_CUSTOM_BASE)))
 var item=MeshInstance3D.new()
 item.mesh=cap
 var paint=ShaderMaterial.new()
 paint.shader=preload("res://hushcap.gdshader")
 var skin=whole.get_meta("skin")
 paint.set_shader_parameter("paint",ImageTexture.create_from_image(skin[0]))
 paint.set_shader_parameter("relief",ImageTexture.create_from_image(skin[1]))
 item.material_override=paint
 item.basis=Basis.from_euler(Vector3(.13,2.6,.25),EULER_ORDER_XYZ)
 stage.actor.add_child(item)
 await shot(item,"hushcap_crown")
 quit()
