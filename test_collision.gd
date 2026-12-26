extends RefCounted

static func ray(g,origin,delta,mask=2):
 var q=PhysicsRayQueryParameters3D.create(origin,origin+delta,mask)
 return g.get_world_3d().direct_space_state.intersect_ray(q)

static func across(g,rec,x,y):
 return ray(g,rec.node.to_global(Vector3(x,y,1.5)),rec.node.global_basis*Vector3.FORWARD*3.)

static func verify(g):
 assert(g.diagnostic and g.builder.pieces.is_empty())
 var w=g.world
 var b=g.builder
 # Old wreck cylinders stopped the log at 5.58 m, above the right wing.
 var wing=ray(g,w.to_global(Vector3(-2.0674,8.,-5.00347)),Vector3.DOWN*10.,1)
 assert(wing and wing.position.y>.7 and wing.position.y<1.1)
 var hull=g.rescue.pod.get_child(0)
 var pod=ray(g,hull.global_position+Vector3.UP*5.,Vector3.DOWN*5.,1)
 assert(pod and absf(pod.position.y-hull.global_position.y-3.4)<.16)
 for tree in w.harvestables+w.timber.grove:
  if tree.kind!="tree": continue
  var shape=tree.body.get_child(0).shape
  if tree.has("slices"):
   var stem=tree.slices[0]
   assert(shape==w.surface_shape(stem[0].multimesh.mesh) and tree.body.transform.is_equal_approx(stem[2]))
  else:
   assert(shape==w.surface_shape(tree.root.get_child(0).mesh) and tree.body.transform.is_equal_approx(tree.root.transform))
 var crags={}
 for body in w.get_children():
  if body is StaticBody3D and body.basis.get_scale().y>8.:
   crags[Vector2(body.position.x,body.position.z)]=body
 for p in w.land.spires:
  assert(crags.has(p))
  var mesh=w.land.crag_meshes[posmod(hash(p),7)]
  assert(crags[p].get_child(0).shape==w.surface_shape(mesh))

 # A disposable elevated row keeps the tests away from terrain and other props.
 var row={}
 for d in b.PIECES:
  var rec=b.place_piece(d.id,Vector3(-110.+row.size()*4.,75.,20.),.34)
  assert(rec.body.get_child_count()>0,d.id+" has no physical surface")
  row[d.id]=rec
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 for id in ["gable","outpost_gable","slope_wall","outpost_slope_l","slope_wall_r","outpost_slope_r"]:
  if not row.has(id): continue
  var rec=row[id]
  var centered=id.ends_with("gable")
  var side=-1. if id.ends_with("_r") else 1.
  assert(across(g,rec,0.,.25).get("collider")==rec.body)
  assert(across(g,rec,.77 if centered else .25*side,.49 if centered else .9).is_empty())
 for id in ["roof_inner","outpost_roof_inner"]:
  if not row.has(id): continue
  var rec=row[id]
  var valley=ray(g,rec.node.to_global(Vector3(.1,2.,0.)),Vector3.DOWN*3.)
  assert(valley and valley.position.y-rec.pos.y<.8)
 for id in ["chair","table","log_rack","stone_pile","heater","beacon","core","workbench"]:
  var rec=row[id]
  var probe={"chair":[0.,.23],"table":[.24,.39],"log_rack":[0.,.8],"stone_pile":[0.,.58],
   "heater":[.30,1.28],"beacon":[.48,1.61],"core":[.41,1.46],"workbench":[0.,.63]}[id]
  assert(across(g,rec,probe[0],probe[1]).is_empty(),id+" blocks empty space")
 var table=row.table
 var top=ray(g,table.node.to_global(Vector3(0,2.,0)),Vector3.DOWN*3.)
 assert(top and absf(top.position.y-table.pos.y-.78)<.002)
 var camera=g.cam.global_transform
 for id in ["log_rack","stone_pile"]:
  var rack=row[id]
  var point=rack.node.to_global(Vector3(0,.52,0))
  g.cam.look_at_from_position(point+rack.node.global_basis.z*2.,point)
  assert(b.Storage.aimed(g)==rack)
  rack.stock[0]=["timber" if id=="log_rack" else "stone",50]
  b.Storage.update_fill(w,rack)
  await g.get_tree().physics_frame
  var x=0. if id=="log_rack" else -.47
  var stored=ray(g,rack.node.to_global(Vector3(x,2.,-.28)),Vector3.DOWN*2.)
  assert(stored and stored.position.y-rack.pos.y>.3 and stored.collider.get_meta("piece")==rack)
  rack.stock[0]=null
  b.Storage.update_fill(w,rack)
  await g.get_tree().physics_frame
  var empty=ray(g,rack.node.to_global(Vector3(x,2.,-.28)),Vector3.DOWN*2.)
  assert(empty and empty.position.y-rack.pos.y<.23)
 g.cam.global_transform=camera
 b.clear_all()
 await g.get_tree().process_frame
 await g.get_tree().physics_frame
 print("PASS wreck, pod, spires, tree forms, ",row.size()," build pieces, roof valleys, storage contents and interaction")
