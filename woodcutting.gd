extends Node3D

# Standing sail trees keep their batched meshes and existing colliders.
# Their IDs follow the original tree/rock list, which also indexes fruit in old saves.
const WOOD=16
const SOLID=1|2
const HINGE=.46
var w
var game
var grove=[]
var falls=[]
var logs=[]
var stumps={}
var cleared=[]
var end_grain=ShaderMaterial.new()
var paused=false

func setup(basin):
 w=basin
 game=w.get_parent()
 end_grain.shader=preload("res://cut_wood.gdshader")
 set_physics_process(false)

func register_sail(pos,h,width,block):
 var tree={"id":w.harvestables.size()+grove.size(),"kind":"tree","slices":[],
  "pos":pos,"scale":width,"height":h,"body":block.body,"blocker_idx":block.idx,
  "taken":false,"duration":1.15}
 block.body.set_meta("harvestable",tree)
 grove.append(tree)
 return tree

func source(id):
 if id<0: return null
 if id<w.harvestables.size(): return w.harvestables[id]
 var i=id-w.harvestables.size()
 return grove[i] if i<grove.size() else null

func count_logs(tree):
 return 3 if tree.height>=6.5 else 2

func fell(tree):
 var away=(tree.pos-game.pos).slide(Vector3.UP).normalized()
 if away.is_zero_approx(): away=Vector3.FORWARD
 stump(tree)
 start_fall(tree,away,0.)
 sound("split",tree.pos)

func start_fall(tree,away,t):
 var pivot=w.group(self,tree.pos+Vector3.UP*HINGE)
 if tree.has("slices"):
  for part in tree.slices:
   if not part[3]: continue
   var node=w.forest.instance(pivot,part[0].multimesh.mesh,part[0].material_override)
   node.transform=part[2]
   node.position-=pivot.position
   if node.material_override==w.forest.bark: node.set_instance_shader_parameter("cut_y",HINGE/node.scale.y)
 else:
  var copy=tree.root.duplicate()
  pivot.add_child(copy)
  copy.position-=pivot.position
  copy.visible=true
  copy.get_child(0).set_instance_shader_parameter("cut_y",HINGE/tree.scale)
 var fall={"tree":tree,"dir":away,"pivot":pivot,"time":t}
 falls.append(fall)
 pivot.basis=tilt(fall)
 set_physics_process(true)

func tilt(fall):
 return Basis(Vector3.UP.cross(fall.dir),1.81*fall.time*fall.time)

func _physics_process(dt):
 var stop=game.mode!="play"
 if stop!=paused:
  paused=stop
  for log_piece in logs:
   var body=log_piece.body
   if stop:
    log_piece.motion=[body.linear_velocity,body.angular_velocity]
   body.freeze=stop
   if not stop and log_piece.has("motion"):
    body.linear_velocity=log_piece.motion[0]
    body.angular_velocity=log_piece.motion[1]
    log_piece.erase("motion")
 if stop: return
 for fall in falls.duplicate():
  fall.time+=dt/(1.04+.036*fall.tree.height)
  var pivot=fall.pivot
  var pose=tilt(fall)
  var length=fall.tree.height-HINGE
  # Probe along the descending stem, stopping at terrain, structures or another tree.
  var a=pivot.global_position
  var query=PhysicsRayQueryParameters3D.create(a+pose.y*.32,a+pose.y*length,SOLID)
  if fall.time>=1. or not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
   impact(fall)
  else:
   pivot.basis=pose
 if falls.is_empty() and logs.is_empty(): set_physics_process(false)

func impact(fall):
 var tree=fall.tree
 var pivot=fall.pivot
 var axis=pivot.basis.y
 var side=Vector3.UP.cross(fall.dir)
 var length=piece_length(tree)
 var n=count_logs(tree)
 for i in n:
  var offset=(i-.5*(n-1))
  var p=pivot.position+axis*(.48+length*(i+.5))+side*(offset*.12)
  var radius=piece_radius(tree,i)
  # Clear the grade at both ends, even on a hillside.
  for d in [-.5,0.,.5]:
   var end=p+axis*(length*d)
   p.y+=maxf(0.,w.height(end.x,end.z)+radius+.09-end.y)
  var body=make_log(tree,i,Transform3D(pivot.basis,p))
  body.linear_velocity=fall.dir*.56+side*(offset*.68)+Vector3.UP*.24
  body.angular_velocity=axis*(1.+offset*2.)+side*.55
 var crown=pivot.position+axis*(tree.height-HINGE)
 burst(crown,Color("65d7df" if tree.has("slices") else "ec7556"),54,3.9)
 sound("crash",pivot.position+axis*2.)
 pivot.queue_free()
 falls.erase(fall)

func piece_length(tree):
 return (tree.height-HINGE-.48)/count_logs(tree)

func piece_radius(tree,i):
 return clampf(tree.scale*.31-i*.031,.19,.41)

func stump(tree):
 var radius=clampf(tree.scale*.53,.38,.78)
 var body=StaticBody3D.new()
 body.position=tree.pos+Vector3.UP*(HINGE-.35)
 var record={"id":tree.id,"kind":"stump","body":body,"amount":1,"bonus":0,
  "duration":.65,"bag_idx":0,"taken":false}
 stumps[tree.id]=record
 make_wood(record,.70,radius)
 # Keep the original site occupied until the stump has been cleared.
 w.blockers[tree.blocker_idx].y=radius

func make_log(tree,i,pose):
 var body=RigidBody3D.new()
 body.transform=pose
 body.mass=18.*tree.scale
 body.angular_damp=2.3
 body.linear_damp=.85
 body.continuous_cd=true
 var record={"id":tree.id,"index":i,"body":body,"kind":"log","duration":.72,
  "bag_idx":0,"taken":false,"amount":2 if count_logs(tree)==2 or i==0 else 1,
  "bonus":1 if count_logs(tree)==2 or i>0 else 0}
 logs.append(record)
 make_wood(record,piece_length(tree)-.08,piece_radius(tree,i))
 set_physics_process(true)
 return body

func make_wood(record,length,r):
 var body=record.body
 body.collision_layer=WOOD
 body.collision_mask=SOLID|WOOD
 body.set_meta("harvestable",record)
 var col=CollisionShape3D.new()
 col.shape=CylinderShape3D.new()
 col.shape.height=length
 col.shape.radius=r
 body.add_child(col)
 add_child(body)
 var base=r*(1.32 if record.kind=="stump" else 1.04)
 var bark=w.taper(body,Vector3.ZERO,r,base,length,"3a2a42",0.,24)
 bark.material_override=w.forest.bark
 for sign_y in [1.,-1.]:
  if sign_y<0 and record.kind=="stump": continue
  var width=.92*(r if sign_y>0. else base)
  var face=w.taper(body,Vector3.UP*sign_y*length*.5,width,width,.012,"dfa462",0.,24)
  face.material_override=end_grain

func collect(record):
 if record.taken: return null
 if record.kind=="stump":
  cleared.append(record.id)
  stumps.erase(record.id)
  w.blockers[source(record.id).blocker_idx].y=-1.
 else:
  logs.erase(record)
 record.taken=true
 var body=record.body
 burst(body.position,Color("efba7a"),22,2.5)
 sound("split",body.position)
 body.collision_layer=0
 body.queue_free()
 return record

func serialize():
 var data={"cleared":cleared,"logs":[],"falls":[]}
 for f in falls:
  data.falls.append([f.tree.id,f.dir.x,f.dir.z,f.time])
 for item in logs:
  var p=item.body.position
  var q=item.body.quaternion
  data.logs.append([item.id,item.index,p.x,p.y,p.z,q.x,q.y,q.z,q.w])
 return data

func restore(data):
 for id in data.get("cleared",[]): cleared.append(int(id))
 # Old saves already paid for the trunk. Only the optional stump remains.
 for tree in w.harvestables+grove:
  if tree.kind=="tree" and tree.taken and tree.id not in cleared: stump(tree)
 for f in data.get("falls",[]):
  var tree=source(int(f[0]))
  if tree and tree.taken and tree.kind=="tree":
   start_fall(tree,Vector3(f[1],0,f[2]).normalized(),f[3])
 for line in data.get("logs",[]):
  var tree=source(int(line[0]))
  if tree and tree.taken and tree.kind=="tree":
   var pose=Transform3D(Basis(Quaternion(line[5],line[6],line[7],line[8]).normalized()),Vector3(line[2],line[3],line[4]))
   make_log(tree,int(line[1]),pose)

func spray(point):
 burst(point,Color("ffbc73"),6,1.95)

func burst(point,color,count,speed):
 if DisplayServer.get_name()=="headless": return
 var chips=CPUParticles3D.new()
 chips.emitting=false
 chips.one_shot=true
 chips.amount=count
 chips.explosiveness=.94
 chips.lifetime=.78 if count>30 else .42
 chips.direction=Vector3.UP
 chips.spread=83.
 chips.gravity=Vector3.DOWN*8.
 chips.initial_velocity_min=speed*.55
 chips.initial_velocity_max=speed
 chips.angular_velocity_max=590.
 chips.scale_amount_min=.42
 chips.mesh=BoxMesh.new()
 chips.mesh.size=Vector3(.034,.016,.093)*(2.8 if count>30 else 1.)
 chips.material_override=w.paint(color.to_html(false),.12)
 chips.position=point
 add_child(chips)
 chips.finished.connect(chips.queue_free)
 chips.emitting=true

func sound(kind,point):
 var audio=game.weather.audio
 if not audio or audio.volume<=0.: return
 var player=AudioStreamPlayer3D.new()
 player.stream=audio.bank[kind]
 player.volume_db=linear_to_db(audio.volume)
 player.position=point
 player.unit_size=4.
 add_child(player)
 player.finished.connect(player.queue_free)
 player.play()
