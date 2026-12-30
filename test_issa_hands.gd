extends SceneTree
# godot --headless --path . --script test_issa_hands.gd
# Issa's fingers stay in one piece through everything she does. Her first rig had the thumb's joints in
# her little finger, which tore the skin between them. See art/issa_hands.gd.
class Stage extends Node3D:
 var pos=Vector3(0,0,1.8)
 var cam=null
 var message_time=0.
 var channel="ISSA"
 var mode="play"
 var day=1.
 var bob=0.
 var yaw=0.

func _init(): check.call_deferred()

func check():
 var g=Stage.new()
 root.add_child(g)
 var camera=Node3D.new()
 g.add_child(camera)
 var issa=preload("res://issa.gd").new()
 g.add_child(issa)
 var sk=issa.skeleton
 # From the thumb's side to the little finger's, and every knuckle well clear of the wrist
 for side in ["Left","Right"]:
  var at=func(n): return sk.get_bone_global_rest(issa.index[side+"Hand"+n]).origin
  for pair in [["Thumb","Index"],["Index","Middle"],["Middle","Ring"],["Ring","Pinky"]]:
   assert(at.call(pair[0]+"2").z>at.call(pair[1]+"2").z+.012)
  for f in ["Index","Middle","Ring","Pinky"]: assert(at.call(f+"1").distance_to(at.call(""))>.09)
 print("PASS Issa's joints sit in the right fingers")
 var a=issa.body.mesh.surface_get_arrays(0)
 var points=a[Mesh.ARRAY_VERTEX]
 var ids=a[Mesh.ARRAY_BONES]
 var weights=a[Mesh.ARRAY_WEIGHTS]
 var tri=a[Mesh.ARRAY_INDEX]
 var hand={}
 for n in issa.index: if "Hand" in n: hand[issa.index[n]]=true
 var skin={}
 for i in points.size():
  var sum=0.
  for k in 4: if hand.has(ids[i*4+k]): sum+=weights[i*4+k]
  if sum>.5: skin[i]=true
 var edges=[]
 for t in range(0,tri.size(),3):
  for k in 3:
   var u=tri[t+k]
   var v=tri[t+(k+1)%3]
   if u<v and skin.has(u) and skin.has(v) and points[u].distance_to(points[v])>.0015: edges.append([u,v,points[u].distance_to(points[v])])
 assert(skin.size()>2000)
 var takes={"sit":"Sit_Cross_Legged","rise":"Sit_to_Stand_Transition_F","run":"Running"}
 for what in ["idle","talk","walk","work","cold","carry","sit","rise","run"]:
  issa.cold=1. if what in ["cold","carry"] else 0.
  g.cam=camera if what=="carry" else null
  g.message_time=99. if what=="talk" else 0.
  issa.stride=1.4 if what=="walk" else 0.
  issa.working=what=="work"
  issa.heading=0. if what in ["walk","work"] else null
  for i in 60: issa.pose(g,1./30.,what=="cold",what=="carry")
  var worst=0.
  var over=0
  for f in 12:
   if takes.has(what): issa.sample_clip(takes[what],f/12.*(issa.clips[takes[what]].frames.size()-1)/issa.fps)
   else: for i in 18: issa.pose(g,1./24.,what=="cold",what=="carry")
   var moved=[]
   for b in sk.get_bone_count(): moved.append(sk.get_bone_global_pose(b)*sk.get_bone_global_rest(b).affine_inverse())
   var now={}
   for i in skin:
    var p=Vector3.ZERO
    for k in 4: if weights[i*4+k]>0.: p+=moved[ids[i*4+k]]*points[i]*weights[i*4+k]
    now[i]=p
   for e in edges:
    var r=now[e[0]].distance_to(now[e[1]])/e[2]
    worst=maxf(worst,r)
    if r>1.8: over+=1
  assert(worst<4.5 and over<.012*edges.size()*12,"%s stretches %.1f times"%[what,worst])
  # Shivering, she holds her own arms instead of the air in front of them
  if what=="cold":
   for side in ["Left","Right"]:
    var other="Right" if side=="Left" else "Left"
    var palm=issa.joint_world(side+"Hand").lerp(issa.joint_world(side+"HandMiddle1"),.72)
    var near=Geometry3D.get_closest_point_to_segment(palm,issa.joint_world(other+"Arm"),issa.joint_world(other+"ForeArm"))
    assert(palm.distance_to(near)>.045 and palm.distance_to(near)<.095)
 print("PASS Issa's hands hold together in nine movements")
 quit()
