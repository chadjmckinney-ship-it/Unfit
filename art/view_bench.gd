extends "res://art/view_fired.gd"
# Pictures of the workbenches. Run: godot --path . -s art/view_bench.gd -- <output folder> [shot ...]
const Bench=preload("res://bench_model.gd")
var bench=Bench.new()

func stand(level,at=Vector3.ZERO,yaw=0.):
 var n=Node3D.new()
 stage.add_child(n)
 n.position=at
 n.rotation.y=yaw
 bench.show(n,level)
 return n

func run():
 var args=Array(OS.get_cmdline_user_args())
 out=args[0]
 args=args.slice(1)
 setup()
 bench.kitchen=kit.kitchen
 view.get_node("Sand").position.y=0.
 view.get_node("Sand").material_override.albedo_color=Color("77604a")
 for level in [1,2,3]:
  if not args.is_empty() and str(level) not in args: continue
  clear()
  stand(level)
  await shoot("%d front"%level,Vector3(1.15,1.62,2.05),Vector3(0,.86,-.02),44.,Vector2i(1600,1200))
  await shoot("%d left"%level,Vector3(-1.75,1.45,1.55),Vector3(0,.82,0),44.,Vector2i(1600,1200))
  await shoot("%d top"%level,Vector3(-.10,1.72,1.02),Vector3(-.02,1.02,-.12),58.,Vector2i(1600,1200))
  await shoot("%d close"%level,Vector3(-.62,1.30,.98),Vector3(-.38,.96,.12),44.,Vector2i(1600,1200))
 if args.is_empty() or "all" in args:
  clear()
  for level in [1,2,3]: stand(level,Vector3((level-2)*2.35,0,0))
  await shoot("all",Vector3(0,1.75,5.3),Vector3(0,.86,0),46.)
 quit()
