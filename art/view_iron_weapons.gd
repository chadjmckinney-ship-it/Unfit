extends SceneTree
# Pictures of the iron weapons by themselves. Run without --headless:
# godot --path . -s art/view_iron_weapons.gd -- <folder>    With --icons it draws icons/<id>.png as well
const Thrower=preload("res://bolt_thrower.gd")
var dest
var vp
var cam

func _init(): run.call_deferred()

func build(id):
 var node=Node3D.new()
 vp.add_child(node)
 if id=="bolt_thrower":
  var o=Thrower.new()
  o.mount(node)
  node.set_meta("rig",o)
 elif id=="bench_3":
  var bench=preload("res://bench_model.gd").new()
  bench.kitchen=preload("res://kitchen_model.gd").new()
  bench.show(node,3)
  node.set_meta("rig",bench)
 else: Thrower.Forge.mount(node,id)
 return node

func frame(node,turn,size,name,path):
 node.basis=turn
 var bounds=null
 for obj in node.get_children():
  for p in obj.mesh.get_faces():
   var q=turn*(obj.transform*p)
   bounds=bounds.expand(q) if bounds else AABB(q,Vector3.ZERO)
 node.position=-bounds.get_center()
 cam.size=maxf(bounds.size.x*vp.size.y/vp.size.x,bounds.size.y)*1.08
 for j in 3: await process_frame
 await RenderingServer.frame_post_draw
 var im=vp.get_texture().get_image()
 if size>0:
  im.fix_alpha_edges()
  im.resize(size,size,Image.INTERPOLATE_LANCZOS)
 im.save_png(path)
 print(name)

func run():
 var args=OS.get_cmdline_user_args()
 dest=args[0]
 vp=SubViewport.new()
 vp.size=Vector2i(1400,560)
 vp.transparent_bg=true
 vp.own_world_3d=true
 vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 vp.msaa_3d=Viewport.MSAA_4X
 root.add_child(vp)
 cam=Camera3D.new()
 vp.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.position.z=4.
 cam.current=true
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d9e8ff")
 env.ambient_light_energy=.72
 cam.environment=env
 for light in [[Vector3(-.86,-.56,0),2.3,Color("ffebcc")],[Vector3(.27,1.35,0),.85,Color("a9ccff")],[Vector3(-.45,2.9,0),3.,Color("ffeddb")]]:
  var lamp=DirectionalLight3D.new()
  vp.add_child(lamp)
  lamp.rotation=light[0]
  lamp.light_energy=light[1]
  lamp.light_color=light[2]
 for id in ["iron_spear","iron_cleaver","iron_maul","bolt_thrower","iron_bolt","bench_3"]:
  var node=build(id)
  if "--icons" in args:
   vp.size=Vector2i(1024,1024)
   var turn=Basis(Vector3.BACK,-.81)*Basis(Vector3.RIGHT,.18)*Basis(Vector3.UP,1.25)
   # The crossbow from above and in front, so both its arms show
   if id=="bolt_thrower": turn=Basis(Vector3.RIGHT,.72)*Basis(Vector3.UP,-.72)
   if id=="bench_3": turn=Basis(Vector3.RIGHT,.52)*Basis(Vector3.UP,.62)
   await frame(node,turn,256,id,"res://icons/"+id+".png")
  else:
   var side=Basis(Vector3.BACK,-PI*.5)
   var turns=[side*Basis(Vector3.UP,PI*.5),side*Basis(Vector3.UP,PI*.5-.75)]
   if id=="bolt_thrower": turns=[Basis(Vector3.RIGHT,.12)*Basis(Vector3.UP,-PI*.5),Basis(Vector3.RIGHT,.8)*Basis(Vector3.UP,-.9)]
   for i in 2: await frame(node,turns[i],0,id,dest.path_join("%s%d.png"%[id,i]))
  node.free()
 quit()
