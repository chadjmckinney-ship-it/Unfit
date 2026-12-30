extends SceneTree
# Pictures of outfits: godot -s art/view_wear.gd -- <folder> <name>=<id>,<id>...
# Icons, straight into the game: godot -s art/view_wear.gd -- --icons <id>...
var stage=preload("res://armor_preview.gd").new()
func _init(): call_deferred("run")
func run():
 var args=OS.get_cmdline_user_args()
 root.add_child(stage)
 stage.setup()
 stage.camera.environment.background_mode=Environment.BG_COLOR
 stage.camera.environment.background_color=Color("5c6066")
 stage.transparent_bg=false
 if args[0]=="--icons":
  await icons(args.slice(1))
  quit()
  return
 for spec in args.slice(1):
  var name=spec.get_slice("=",0)
  var ids=Array(spec.get_slice("=",1).split(",",false))
  var close=name.ends_with("+")
  stage.dress(ids)
  stage.magnify(1.85 if close else 1.)
  var n=0
  for a in [0.,-PI*.5,PI,-.42]:
   stage.actor.rotation.y=a
   stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
   for i in 3: await RenderingServer.frame_post_draw
   stage.get_texture().get_image().save_png(args[0].path_join("%s_%d.png"%[name.trim_suffix("+"),n]))
   n+=1
 quit()

# Which way each kind of thing is turned for its picture
func icons(ids):
 stage.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 stage.transparent_bg=true
 stage.size=Vector2i(768,768)
 stage.actor.rotation=Vector3.ZERO
 for id in ids:
  stage.dress([id])
  for o in stage.actor.get_children(): o.hide()
  var item=stage.pieces[id]
  item.show()
  item.transform=Transform3D(Basis.from_euler(Vector3(.15,-.44,0)))
  if id in stage.GUARDS: item.basis=Basis.from_euler(Vector3(.12,-.46,-.12))*Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,PI)
  elif id in ["hide_cloak","field_pack","hushcap_pack"]: item.basis=Basis.from_euler(Vector3(.12,PI+.42,0))
  var box=null
  var points=item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  for i in range(0,points.size(),5):
   var q=item.basis*points[i]
   box=box.expand(q) if box!=null else AABB(q,Vector3.ZERO)
  stage.camera.position=box.get_center()+Vector3.BACK*4.
  stage.camera.size=maxf(box.size.x,box.size.y)*1.04
  stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  for i in 3: await RenderingServer.frame_post_draw
  var im=stage.get_texture().get_image()
  im.fix_alpha_edges()
  im.resize(256,256,Image.INTERPOLATE_LANCZOS)
  print(id," ",error_string(im.save_png("res://icons/"+id+".png")))
