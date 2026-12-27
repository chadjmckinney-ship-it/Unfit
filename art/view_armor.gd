extends SceneTree
# godot -s art/view_armor.gd -- <output folder> [--icons]
const Preview=preload("res://armor_preview.gd")
const SCOUT=["scout_hood","scout_vest","scout_legs","scout_boots","canopy_buckler"]
const AMBER=["amber_helm","amber_plate","amber_legs","amber_boots","amber_shield"]
var stage=Preview.new()

func _init(): call_deferred("run")

func shot(path,icon=false):
 stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 for i in 3: await RenderingServer.frame_post_draw
 var im=stage.get_texture().get_image()
 if icon:
  im.fix_alpha_edges()
  im.resize(256,256,Image.INTERPOLATE_LANCZOS)
 print(path.get_file()," ",error_string(im.save_png(path)))

func run():
 var args=OS.get_cmdline_user_args()
 root.add_child(stage)
 stage.setup()
 var env=stage.camera.environment
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("203747")
 stage.transparent_bg=false
 for pair in [["Scout",SCOUT],["Amberguard",AMBER],["Base",[]],["Mix",["scout_hood","amber_plate","scout_legs","amber_boots","hide_cloak","field_pack","canopy_buckler"]]]:
  stage.dress(pair[1])
  stage.actor.rotation.y=-.42
  await shot(args[0].path_join(pair[0]+".png"))
  stage.actor.rotation.y=-1.28
  await shot(args[0].path_join(pair[0]+"-side.png"))
  stage.actor.rotation.y=PI+.52
  await shot(args[0].path_join(pair[0]+"-back.png"))
 if args.has("--icons"):
  stage.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
  stage.transparent_bg=true
  stage.size=Vector2i(768,768)
  stage.dress([])
  stage.actor.rotation=Vector3.ZERO
  stage.pieces.base.hide()
  stage.pieces.titan.hide()
  for id in SCOUT+AMBER:
   stage.dress([id])
   var item=stage.pieces[id]
   item.basis=Basis.from_euler(Vector3(.15,-.44,0))
   if id in ["canopy_buckler","amber_shield"]:
    item.basis=Basis.from_euler(Vector3(.12,-.46,-.23))*Basis(Vector3.RIGHT,PI*.5)
   var bounds=item.transform*item.mesh.get_aabb()
   stage.camera.position=bounds.get_center()+Vector3.BACK*4.
   stage.camera.size=maxf(bounds.size.x,bounds.size.y)*1.025
   await shot("res://icons/"+id+".png",true)
 quit()
