extends SceneTree
# What he sees with each shield, held low and raised. Run without --headless:
# godot --path . -s art/view_guards.gd -- <folder>
var g
var f

func _init(): run.call_deferred()

func shot(path):
 for i in 2: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path)

func run():
 var dest=OS.get_cmdline_user_args()[0]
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
 g.hud.hide()
 await create_timer(1.).timeout
 for id in ["shell_guard","canopy_buckler","amber_shield","mirror_shield"]:
  g.gear={"hushcap_pack":true,"iron_spear":true}
  g.gear[id]=true
  f.held=f.IRON_SPEAR
  for up in [false,true]:
   f.blocking=up
   var from=Time.get_ticks_usec()
   f.pose(1./60.)
   if not up: print(id," first shown in %.1f ms"%((Time.get_ticks_usec()-from)*.001))
   for k in 80: f.pose(1./60.)
   await shot(dest.path_join(id+("-up" if up else "")+".png"))
 quit()
