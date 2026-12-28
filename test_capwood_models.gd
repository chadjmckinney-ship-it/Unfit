extends SceneTree
# Standalone. No spawning, game startup, world generation or saves.
const Model=preload("res://capwood_beast.gd")
const Stage=preload("res://art/capwood_stage.gd")
func _init(): call_deferred("run")

func run():
 seed(83011)
 var stage=Stage.new()
 root.add_child(stage)
 for kind in Model.FORMS:
  var m=stage.mount(kind)
  var c=stage.c
  var mesh=m.body.mesh
  assert(mesh.get_surface_count()==1 and mesh.get_meta("lod_count")>0)
  assert(m.body.skin.get_bind_count()==m.bones.get_bone_count())
  var a=mesh.surface_get_arrays(0)
  var verts=a[Mesh.ARRAY_VERTEX]
  var ids=a[Mesh.ARRAY_BONES]
  var weights=a[Mesh.ARRAY_WEIGHTS]
  for i in verts.size():
   assert(verts[i].is_finite())
   var total=0.
   for j in 4:
    total+=weights[4*i+j]
    assert(ids[4*i+j]<m.index.size())
   assert(absf(total-1.)<.002)
  var results=[]
  var fans=[]
  for state in ["idle","eat","walk","run","winded","dead"]:
   c.state=state
   c.pace={"walk":1.6,"run":6.}.get(state,0.)
   m.display=0. if state in ["eat","winded"] else 1.
   m.damage=m.display
   stage.grade=Vector2(.11,-.19) if state=="run" else Vector2.ZERO
   var watching=0
   # The Hushcap takes its time folding up
   for i in (200 if kind=="hushcap" else 90):
    c.position.z-=c.pace/60.
    c.position.y=stage.height(c.position.x,c.position.z)
    m.follow(c,1./60.,.2 if state=="eat" else 0.)
    if m.eyes.any(func(e): return e.visible): watching+=1
    for j in m.index.size():
     var x=m.bones.get_bone_global_pose(j)
     assert(x.is_finite() and x.basis.determinant()>.0001)
    assert(c.head.position.distance_to(m.bones.get_bone_global_pose(m.index.head).origin*m.SIZE[kind])<.0001)
   # Its own eyes blink, and shut for good when it dies
   if not m.eyes.is_empty(): assert(watching==0 if state=="dead" else watching>75)
   if state in ["idle","eat"]:
    var bounds=extent(m,verts,ids,weights)
    results.append(bounds)
    if kind=="lanternback": fans.append(extent(m,verts,ids,weights,func(p): return p.y>1.95).size.x)
    if kind!="drape":
     # The Hushcap's stump goes well into the ground, so no gap shows on a slope, and its roots wait down there
     assert(bounds.position.y>(-1. if kind=="hushcap" else -.07) and bounds.position.y<.05)
    if kind=="hushcap":
     assert(absf(bounds.end.y*m.SIZE[kind]-(3.05 if state=="eat" else 5.03))<.15,"Stands %.2f"%(bounds.end.y*m.SIZE[kind]))
     # Nothing of a root shows once it is up
     if state=="idle": assert(extent(m,verts,ids,weights,func(p): return true,"root").end.y<.02)
   if state=="eat":
    assert(m.shown<.002)
    if kind=="lanternback": assert(c.head.position.y<.66*m.SIZE[kind] and c.head.position.y>.44*m.SIZE[kind])
  if kind=="lanternback":
   assert(fans[0]>fans[1]*1.5,"Fan %.2f open, %.2f shut"%fans)
  if kind=="cinderling": assert(results[0].end.y>results[1].end.y+.04)
  if kind=="drape": assert(results[1].size.x>results[0].size.x*1.7)
  if kind=="ambermaw": assert(results[0].end.y>1.6 and results[0].end.y<1.8)
  m.skinned()
  print("PASS ",kind," ",verts.size()," vertices, open and closed bounds ",results)
 stage.free()
 quit()

# How much room it takes up, or only the part of it that each asks for
func extent(m,vertices,ids,weights,only=Callable(),bone=""):
 var x=[]
 for j in m.index.size():
  x.append(m.bones.get_bone_global_pose(j)*m.bones.get_bone_global_rest(j).affine_inverse())
 var result=AABB()
 var first=true
 for i in vertices.size():
  if only.is_valid() and not only.call(vertices[i]): continue
  if bone!="" and not str(m.bones.get_bone_name(ids[4*i])).begins_with(bone): continue
  var p=Vector3.ZERO
  for j in 4:
   p+=(x[ids[4*i+j]]*vertices[i])*weights[4*i+j]
  result=AABB(p,Vector3.ZERO) if first else result.expand(p)
  first=false
 return result
