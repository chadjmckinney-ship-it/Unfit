extends SceneTree
# Collision checks for the Glass Flats brick set, on the shapes the bake stores with each model.
# Each piece gets at least one ray that must hit a solid and one that must pass through a gap you can see.
# Run: godot --headless --path . -s art/check_fired.gd
const SurfaceCollision=preload("res://surface_collision.gd")
# file: [from, to, must it hit]
const RAYS={
 "fired_pier":[[Vector3(0,1.2,1),Vector3(0,1.2,-1),true],[Vector3(.3,1.2,1),Vector3(.3,1.2,-1),false],[Vector3(0,2.7,1),Vector3(0,2.7,-1),false]],
 "fired_pier_shod":[[Vector3(0,.1,1),Vector3(0,.1,-1),true],[Vector3(.3,1.2,1),Vector3(.3,1.2,-1),false]],
 "fired_pier_half":[[Vector3(0,.6,1),Vector3(0,.6,-1),true],[Vector3(0,1.5,1),Vector3(0,1.5,-1),false]],
 "fired_wall_0":[[Vector3(0,1.2,1),Vector3(0,1.2,-1),true],[Vector3(.95,.1,1),Vector3(.95,.1,-1),true],[Vector3(0,2.7,1),Vector3(0,2.7,-1),false]],
 "fired_wall_1":[[Vector3(-.5,2.4,1),Vector3(-.5,2.4,-1),true],[Vector3(0,2.7,1),Vector3(0,2.7,-1),false]],
 "fired_half_wall":[[Vector3(0,.6,1),Vector3(0,.6,-1),true],[Vector3(0,1.5,1),Vector3(0,1.5,-1),false]],
 "fired_doorway":[[Vector3(0,1.,1),Vector3(0,1.,-1),false],[Vector3(.40,.2,1),Vector3(.40,.2,-1),false],[Vector3(0,1.95,1),Vector3(0,1.95,-1),false],
  [Vector3(-.8,1.,1),Vector3(-.8,1.,-1),true],[Vector3(.47,1.,1),Vector3(.47,1.,-1),true],[Vector3(0,2.3,1),Vector3(0,2.3,-1),true]],
 "fired_doorway_leaf":[[Vector3(.4,1.,1),Vector3(.4,1.,-1),true],[Vector3(1.,1.,1),Vector3(1.,1.,-1),false],[Vector3(.4,2.2,1),Vector3(.4,2.2,-1),false]],
 "fired_window":[[Vector3(0,1.5,1),Vector3(0,1.5,-1),true],[Vector3(0,.5,1),Vector3(0,.5,-1),true],[Vector3(.6,1.5,1),Vector3(.6,1.5,.14),true],[Vector3(.9,1.5,1),Vector3(.9,1.5,.14),false]],
 "fired_arch":[[Vector3(0,1.,1),Vector3(0,1.,-1),false],[Vector3(0,2.05,1),Vector3(0,2.05,-1),false],[Vector3(.8,1.8,1),Vector3(.8,1.8,-1),false],
  [Vector3(0,2.3,1),Vector3(0,2.3,-1),true],[Vector3(.8,2.1,1),Vector3(.8,2.1,-1),true]],
 "fired_half_up":[[Vector3(0,.6,1),Vector3(0,.6,-1),true],[Vector3(0,1.5,1),Vector3(0,1.5,-1),false]],
 "fired_fanlight":[[Vector3(0,.5,1),Vector3(0,.5,-1),true],[Vector3(.9,.6,1),Vector3(.9,.6,-1),true],[Vector3(0,1.5,1),Vector3(0,1.5,-1),false]],
 "fired_gable":[[Vector3(0,.3,1),Vector3(0,.3,-.1),true],[Vector3(.8,.5,1),Vector3(.8,.5,-1),false],[Vector3(0,1.2,1),Vector3(0,1.2,-1),false]],
 "fired_gable_fan":[[Vector3(0,.3,1),Vector3(0,.3,-.1),true],[Vector3(.4,.25,1),Vector3(.4,.25,-.1),true],[Vector3(.8,.5,1),Vector3(.8,.5,-1),false],[Vector3(0,1.2,1),Vector3(0,1.2,-1),false]],
 "fired_slope_r":[[Vector3(.8,1.,1),Vector3(.8,1.,-.1),true],[Vector3(-.8,.6,1),Vector3(-.8,.6,-1),false]],
 "fired_slope_l":[[Vector3(-.8,1.,1),Vector3(-.8,1.,-.1),true],[Vector3(.8,.6,1),Vector3(.8,.6,-1),false]],
 "fired_roof":[[Vector3(0,3,0),Vector3(0,-1,0),true],[Vector3(0,.3,-.9),Vector3(0,.3,.4),false],[Vector3(-2,.6,0),Vector3(2,.6,0),true]],
 "fired_roof_eave":[[Vector3(0,1,1.15),Vector3(0,-1,1.15),true],[Vector3(0,1,1.5),Vector3(0,-1,1.5),false]],
 "fired_roof_top":[[Vector3(0,3,-.96),Vector3(0,1.2,-.96),true],[Vector3(0,3,-.5),Vector3(0,1.3,-.5),false]],
 "fired_roof_ridge":[[Vector3(0,3,0),Vector3(0,-1,0),true],[Vector3(0,.1,-.5),Vector3(0,.1,.5),false],[Vector3(.5,3,.6),Vector3(.5,-1,.6),true]],
 "fired_roof_outer":[[Vector3(.2,3,.8),Vector3(.2,-1,.8),true],[Vector3(.8,3,.2),Vector3(.8,-1,.2),true],[Vector3(1.05,3,1.05),Vector3(1.05,-1,1.05),true],[Vector3(1.22,3,1.22),Vector3(1.22,-1,1.22),false],[Vector3(1.6,3,1.6),Vector3(1.6,-1,1.6),false]],
 "fired_roof_inner":[[Vector3(.5,3,-.5),Vector3(.5,-1,-.5),true],[Vector3(-.5,3,.5),Vector3(-.5,-1,.5),true]],
 "fired_footing":[[Vector3(.5,1,.5),Vector3(.5,-1,.5),true],[Vector3(-2,.1,0),Vector3(2,.1,0),false]],
 "fired_footing_edge":[[Vector3(0,1,1.1),Vector3(0,-1,1.1),true],[Vector3(0,-.4,2),Vector3(0,-.4,1.05),true],[Vector3(0,1,1.4),Vector3(0,-1,1.4),false]],
 "fired_footing_corner":[[Vector3(1.1,1,1.1),Vector3(1.1,-1,1.1),true],[Vector3(1.4,1,1.4),Vector3(1.4,-1,1.4),false]],
 "fired_floor":[[Vector3(.4,1,.4),Vector3(.4,-.01,.4),true],[Vector3(-.4,-.15,-.9),Vector3(-.4,-.15,.9),false],[Vector3(-1.5,-.15,0),Vector3(-.5,-.15,0),true]],
 "fired_chimney":[[Vector3(1,.5,0),Vector3(-1,.5,0),true],[Vector3(1,1.7,0),Vector3(-1,1.7,0),false],[Vector3(1,.5,.5),Vector3(-1,.5,.5),false]],
 "fired_rod":[[Vector3(1,.2,0),Vector3(-1,.2,0),true],[Vector3(1,1.5,0),Vector3(-1,1.5,0),true],[Vector3(1,1.5,.3),Vector3(-1,1.5,.3),false]],
 "fired_stack":[[Vector3(0,1,0),Vector3(0,-.2,0),true],[Vector3(-.67,.6,2),Vector3(-.67,.6,-.3),false],[Vector3(-2,.6,0),Vector3(2,.6,0),true],[Vector3(0,1.5,2),Vector3(0,1.5,-2),false]],
 "fired_stack_brick":[[Vector3(-.67,2,0),Vector3(-.67,0,0),true],[Vector3(0,2,0),Vector3(0,0,0),false]],
 "fired_stack_tile":[[Vector3(0,2,0),Vector3(0,0,0),true],[Vector3(.67,2,0),Vector3(.67,0,0),false]],
 "fired_stack_clay":[[Vector3(.67,2,0),Vector3(.67,0,0),true],[Vector3(0,2,0),Vector3(0,0,0),false]]}

func _init(): call_deferred("run")

func run():
 var bad=0
 var count=0
 var space=root.world_3d.direct_space_state
 for turn_by in [0.,PI*.5,2.2]:
  for file in RAYS:
   var mesh=load("res://models/"+file+".res")
   var body=StaticBody3D.new()
   root.add_child(body)
   SurfaceCollision.attach(body,SurfaceCollision.from_faces(mesh.get_meta("solid")))
   body.position=Vector3(40,3,-25)
   body.rotation.y=turn_by
   await physics_frame
   await physics_frame
   for r in RAYS[file]:
    var q=PhysicsRayQueryParameters3D.create(body.transform*r[0],body.transform*r[1])
    q.hit_back_faces=true
    var hit=not space.intersect_ray(q).is_empty()
    count+=1
    if hit!=r[2]:
     bad+=1
     print("FAIL ",file," turned ",snappedf(turn_by,.01)," ",r[0]," to ",r[1]," expected ","a hit" if r[2] else "a clear path")
   body.free()
   await physics_frame
 print("PASS " if bad==0 else "FAILED ",count-bad," of ",count," rays as expected, ",RAYS.size()," models, three turns each")
 quit()
