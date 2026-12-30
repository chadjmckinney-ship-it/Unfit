extends SceneTree
# What he sees with each iron weapon. Run without --headless:
# godot --path . -s art/view_iron_hands.gd -- <folder> [weapon ids]
var g
var f
var dest

func _init(): run.call_deferred()

func shot(name):
 for i in 2: await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 im.save_png(dest.path_join(name+".png"))

func run():
 var args=OS.get_cmdline_user_args()
 dest=args[0]
 var want=args.slice(1)
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.begin()
 g.world.set_day(1.)
 g.cam.current=true
 f=g.combat
 g.set_process(false)
 g.set_physics_process(false)
 g.creatures.clear_wild()
 g.set_player_pos(g.world.ground(6.,20.))
 g.yaw=2.6
 g.pitch=-.05
 g.update_camera()
 g.gear={"hushcap_pack":true}
 for id in ["iron_spear","iron_cleaver","iron_maul","bolt_thrower"]: g.gear[id]=true
 g.inventory.give("iron_bolt",24)
 g.hud.hide()
 await create_timer(1.).timeout
 for i in range(f.IRON_SPEAR,f.BOLT_THROWER+1):
  var id=f.WEAPONS[i].id
  if want and id not in want: continue
  f.held=i
  f.swing=0.
  f.wind=0.
  for k in 60: f.pose(1./60.)
  await shot(id+"-carry")
  if i==f.BOLT_THROWER:
   for t in [.02,.10,.30,.50,.62,.85,1.08,1.28,1.45,1.60,1.75,1.95,2.10]:
    f.wind=f.Thrower.LOAD-t
    f.pose(0.)
    await shot(id+"-%.2f"%t)
   f.wind=0.
  else:
   for p in [.12,.25,.38,.48,.60,.80]:
    f.swing=1.-p
    f.pose(0.)
    await shot(id+"-%.2f"%p)
   f.swing=0.
  f.blocking=true
  for k in 40: f.pose(1./60.)
  await shot(id+"-guard")
  f.blocking=false
  for k in 40: f.pose(1./60.)
 quit()
