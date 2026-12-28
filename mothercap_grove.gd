extends RefCounted
# The old trees Old Mother Cap sleeps among. They stand just past the reach of her limbs, with room to run between any two,
# and the trunk of one is the only thing in her clearing that stops her breath. Real trees like any other: they are cut,
# fall and are saved the same way, under names of their own, so nothing else planted in the tile moves or changes.
const NEAR=14.2
const FAR=16.
# Tall and slim, with the shortest side of the canopy turned to her, or it would grow through her great cap
const SHORT=[4.32,1.05]
# Bearings, from straight in front of her round to her right. Her front stays open: that is the way in
const ROUND=[27.,63.,101.,140.,180.,219.,258.,297.,333.]

static func plant(wild,data,at,rec):
 # A den stood up on its own, outside the world, has no ground to plant in
 if not data.has("trees") or not data.has("water"): return
 var cap=wild.cap
 var rng=RandomNumberGenerator.new()
 rng.seed=hash(Vector3i(roundi(rec.p.x*8.),roundi(rec.p.y*8.),cap.seed^0x5ca9))
 var middle=rec.p-at
 var batch={}
 var fresh=[]
 for i in ROUND.size():
  var bearing=deg_to_rad(ROUND[i]+rng.randf_range(-6.,6.))
  var far=rng.randf_range(NEAR,FAR)
  var size=rng.randf_range(.72,.79)
  var stretch=rng.randf_range(1.28,1.48)
  var kind=rng.randi_range(0,1)
  var turn=atan2(-sin(bearing),cos(bearing))-SHORT[kind]+rng.randf_range(-.08,.08)
  var q=middle+Vector2(sin(bearing),-cos(bearing))*far
  if maxf(absf(q.x),absf(q.y))>=84.: continue
  var uv=(q+Vector2.ONE*wild.HALF)/wild.STEP
  var k=roundi(uv.y)*(wild.CELLS+1)+roundi(uv.x)
  if data.water[k]>.3 or wild.layout.on_pass(at+q,9.,840.): continue
  # Resin and hardcap grow in here too. Whatever was here first stays
  if data.crops.any(func(c): return Vector2(c.pose.origin.x-q.x,c.pose.origin.z-q.y).length()<1.61*size+.8): continue
  if data.blocks.any(func(b): return Vector2(b.x-q.x,b.z-q.y).length()<b.y+1.61*size+1.): continue
  var loc=Vector3(q.x,wild.tile_height(data.verts,q),q.y)
  var pos=Vector3(at.x,0.,at.y)+loc
  if cap.overlaps_build(pos): continue
  var pose=Transform3D(Basis(Vector3.UP,turn).scaled_local(Vector3(size,size*stretch,size)),loc)
  cap.add(batch,kind,pose)
  var solid=StaticBody3D.new()
  solid.transform=pose
  solid.collision_mask=0
  wild.w.SurfaceCollision.attach(solid,cap.trunks[kind])
  data.node.add_child(solid)
  var block=Vector3(loc.x,1.61*size,loc.z)
  var record={"key":wild.code(rec_cell(wild,rec))+"/grove"+str(i),"id":"cinderwood","kind":"tree","cell":rec_cell(wild,rec),
   "pos":pos,"pose":pose,"scale":size,"height":13.*size*stretch,"body":solid,"duration":2.25,"taken":false,
   "variant":kind,"block":block,"blocker_idx":-1,"groups":[],"slot":batch[kind].size()-1}
  data.blocks.append(block)
  solid.set_meta("harvestable",record)
  data.trees.append(record)
  fresh.append(record)
 if not cap.meshes.is_empty():
  for kind in batch:
   var bounds=AABB(batch[kind][0].origin,Vector3.ZERO)
   for pose in batch[kind]: bounds=bounds.expand(pose.origin)
   bounds=bounds.grow(26.)
   var pair=[cap.group(data.node,kind,batch[kind],bounds),cap.group(data.node,kind+4,batch[kind],bounds)]
   for tree in fresh: if tree.variant==kind: tree.groups=pair
 for tree in fresh: if cap.picked.has(tree.key): cap.fell(wild,tree,true)
static func rec_cell(wild,rec): return wild.cell(rec.p)
