extends RefCounted
# Ground-based modules. Endpoints, never panel centres, own the posts.
const Collision=preload("res://surface_collision.gd")
const WIDTH={"short":1.,"rail":2.,"stakes":2.,"single":2.,"pair":4.}
const HIT=64 # Aim only. Feet, tools and arrows pass through rail gaps.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const EPS=.018
const HINGE=.155
var runs=[]
var shapes={}
var gate_count=0
var snap_turn=0
var anchor=null

static func has(id): return id.begins_with("pen_")
static func kind(id): return id.get_slice("_",2)
static func width(id): return WIDTH[kind(id)]
static func gate(id): return has(id) and kind(id) in ["single","pair"]
static func style(id): return id.get_slice("_",1)
static func flat(v): return Vector2(v.x,v.z)

func mesh(b,root,label,file,at):
 b.outpost.kitchen=b.kitchen
 return b.outpost.show(root,label,file,at)

func draw(b,node,id):
 var w=width(id)*.5
 var file="pen_"+style(id)+("_tall" if kind(id)=="stakes" else "_post")
 for j in 2:
  var post=mesh(b,node,"Post"+str(j),file,X*(2*j-1)*w)
  if style(id)=="frontier":
   if not gate(id):
    mesh(b,post,"Lashing","pen_frontier_bindings" if kind(id)=="stakes" else "pen_frontier_ties",Vector3.ZERO)
   elif j==0 or w==2.:
    var hinge=mesh(b,node,"Hinge"+str(j),"pen_frontier_pintle",post.position)
    hinge.rotation.y=PI*j
 if not gate(id):
  mesh(b,node,"Span",id,Vector3.ZERO)
  return
 for j in (2 if w==2. else 1):
  var pivot=Node3D.new()
  pivot.name="Leaf"+str(j)
  node.add_child(pivot)
  pivot.position=X*(2*j-1)*(w-HINGE)
  var leaf=mesh(b,pivot,"Frame",id,Vector3.ZERO)
  if j: leaf.rotation.y=PI

# Compute the terrain rise on each side of the centre. Translate the
# leaves together to clear the sill, but let rails follow the hillside.
func profile(b,id,p,rot):
 var axis=Basis(U,rot).x*width(id)*.5
 var mid=b.world.height(p.x,p.z)
 var ends=Vector2(b.world.height(p.x-axis.x,p.z-axis.z),b.world.height(p.x+axis.x,p.z+axis.z))-Vector2.ONE*mid
 return ends.snappedf(.005)

func fit(node,id,h):
 node.get_node("Post0").position.y=h.x
 node.get_node("Post1").position.y=h.y
 if gate(id):
  for j in (2 if kind(id)=="pair" else 1):
   var level=maxf(0.,maxf(h.x,h.y))
   node.get_node("Leaf"+str(j)).position.y=level
   if style(id)=="frontier": node.get_node("Hinge"+str(j)).position.y=level
 else:
  var rise=(h.y-h.x)/width(id)
  node.get_node("Span").transform=Transform3D(Basis(X+U*rise,U,Z),U*(h.x+h.y)*.5)

func shape_for(model,file):
 if not shapes.has(file):
  shapes[file]=Collision.from_faces(model.mesh.get_meta("solid"))
 return shapes[file]

func install(b,rec):
 var id=rec.id
 var w=width(id)*.5
 var axis=Basis(U,rec.rot_y).x
 rec.ends=[rec.pos-axis*w,rec.pos+axis*w]
 rec.rank=(4 if kind(id)=="stakes" else 2 if gate(id) else 0)+int(style(id)=="outpost")
 rec.posts=[]
 runs.append(rec)
 for j in 2:
  var post=rec.node.get_node("Post"+str(j))
  var key=style(id)+("_tall" if kind(id)=="stakes" else "_post")
  var col=Collision.attach(rec.body,shape_for(post,key))
  rec.posts.append(col)
 if gate(id):
  gate_count+=1
  rec.swing=0
  rec.leaves=[]
  for j in (2 if w==2. else 1):
   var leaf=rec.node.get_node("Leaf"+str(j))
   var moving=AnimatableBody3D.new()
   moving.name="Swing"
   moving.sync_to_physics=false
   moving.collision_layer=2
   moving.collision_mask=0
   moving.set_meta("piece",rec)
   # Enter physics facing inward, even for another placement this frame.
   moving.rotation.y=PI*j
   leaf.add_child(moving)
   leaf.get_node("Frame").reparent(moving,false)
   rec.leaves.append(leaf)
   moving.get_node("Frame").rotation.y=0.
   moving_shape(b,moving,id)
   target(b,moving,rec,Vector3((w-HINGE)*.5,.68,0),Vector3(w-HINGE,1.24,.23))
  for j in 2: target(b,rec.node,rec,Vector3((2*j-1)*w,.71,0),Vector3(.27,1.42,.27))
 else:
  rec.panel=CollisionShape3D.new()
  rec.body.add_child(rec.panel)
 refit(b,rec)
 for j in 2: joint(rec.ends[j])

func target(b,parent,rec,center,size):
 var pick=StaticBody3D.new()
 pick.collision_layer=HIT
 pick.collision_mask=0
 pick.set_meta("piece",rec)
 parent.add_child(pick)
 b._add_box_col(pick,center,size)

# Moving leaves use convex parts. A concave trimesh is only appropriate
# for fixed scenery. Leave the apertures on either side of each brace open.
func moving_shape(b,body,id):
 var end=1.826 if kind(id)=="pair" else 1.694
 for x in [.062,end-.062]:
  b._add_box_col(body,Vector3(x,.677,0),Vector3(.124,1.117,.116))
 for y in [.221,1.11]:
  b._add_box_col(body,Vector3(end*.5,y,0),Vector3(end-.177,.119,.096))
 var forged=style(id)=="outpost"
 b._add_box_col(body,Vector3(end*.5,.445 if forged else .667,0),Vector3(end-.24,.39 if forged else .089,.065 if forged else .083))
 var long=Vector2(end-.132,.883)
 for s in [-1.,1.]:
  b._add_box_col(body,Vector3(end*.5,.6695,s*.069),Vector3(long.length(),.10,.044),Z*long.angle())
  b._add_box_col(body,Vector3(end-.136,.775,s*.125),Vector3(.319,.066,.066))

func refit(b,rec):
 var h=profile(b,rec.id,rec.pos,rec.rot_y)
 fit(rec.node,rec.id,h)
 for j in 2:
  var post=rec.node.get_node("Post"+str(j))
  rec.posts[j].position=post.position
  rec.ends[j]=rec.pos+rec.node.basis*post.position
 if gate(rec.id): return
 var span=rec.node.get_node("Span")
 rec.panel.position=span.position
 if is_equal_approx(h.x,h.y):
  rec.panel.shape=shape_for(span,rec.id)
 else:
  # Physics bodies cannot carry a shear. Transform the fitted triangles
  # once at placement instead of approximating a slope with a solid box.
  var shear=Transform3D(span.basis,Vector3.ZERO)
  rec.panel.shape=Collision.from_faces(shear*span.mesh.get_meta("solid"))

func graded(b,area):
 for rec in runs:
  if not area.grow(2.1).has_point(flat(rec.pos)): continue
  rec.pos.y=b.world.height(rec.pos.x,rec.pos.z)
  rec.node.position=rec.pos
  refit(b,rec)

# The tallest post wins, then a gatepost, then an ordinary post. Ties
# stay in build order. Removing its owner transfers both art and collision.
func joint(at):
 var best=-1
 var owner=null
 var found=[]
 for other in runs:
  for j in 2:
   if other.ends[j].distance_squared_to(at)>EPS*EPS: continue
   found.append([other,j])
   if other.rank>best:
    owner=other
    best=other.rank
 for pair in found:
  var rec=pair[0]
  var j=pair[1]
  var show=owner==rec
  rec.node.get_node("Post"+str(j)).visible=show
  rec.posts[j].disabled=not show

func remove(rec):
 runs.erase(rec)
 if gate(rec.id): gate_count-=1
 for at in rec.ends: joint(at)
 reset_snap()

func clear():
 runs.clear()
 gate_count=0
 reset_snap()

func reset_snap():
 snap_turn=0
 anchor=null

func preview(b,id,hit,free):
 var p=hit
 var angle=b.free_rot
 var near=null
 var gap=.94
 if not free:
  for rec in runs:
   if flat(hit-rec.pos).length_squared()>10. or absf(hit.y-rec.pos.y)>3.5: continue
   for j in 2:
    var dist=flat(hit-rec.ends[j]).length()
    if dist<gap:
     gap=dist
     near=[rec,j]
 if near:
  var at=near[0].ends[near[1]]
  if anchor==null or anchor.distance_to(at)>EPS:
   anchor=at
   snap_turn=0
  angle=wrapf(near[0].rot_y+snap_turn*PI/12.,-PI,PI)
  p=at+Basis(U,angle).x*(2*near[1]-1)*width(id)*.5
  b.preview_snapped=true
 else: reset_snap()
 return [b.world.ground(p.x,p.z),angle]

func check(b,id,p,angle,player):
 var half=width(id)*.5
 var axis=Basis(U,angle).x
 var a=flat(p-axis*half)
 var z=flat(p+axis*half)
 var dist=Geometry2D.get_closest_point_to_segment(flat(player),a,z).distance_to(flat(player))
 if dist<.55 and player.y-p.y<2.4 and player.y-p.y> -2.: return "Step clear of the fence"
 var h=profile(b,id,p,angle)
 if gate(id) and maxf(absf(h.x),absf(h.y))+absf(h.y-h.x)>.25: return "Level the gate opening with the Grader"
 if absf(h.y-h.x)>half*1.17: return "Slope too steep for a fence"
 for i in 9:
  var q=a.lerp(z,i*.125)
  var limit=b.world.build_limit(q)
  if limit!="": return limit
  var y=b.world.height(q.x,q.y)-p.y
  if not b.world.clear_for_build(Vector3(q.x,p.y+y,q.y),.1): return "Clear the fence line first"
  if absf(y-lerpf(h.x,h.y,i*.125))>.12: return "Level the ground between posts"
 var joined=[]
 for rec in runs:
  if flat(rec.pos-p).length()>half+2.5 or absf(rec.pos.y-p.y)>3.: continue
  var left=flat(rec.ends[0])
  var right=flat(rec.ends[1])
  var ends_meet=minf(minf(a.distance_to(left),a.distance_to(right)),minf(z.distance_to(left),z.distance_to(right)))<EPS
  if ends_meet:
   joined.append(rec.body.get_rid())
   var tip=left if minf(a.distance_to(left),z.distance_to(left))<EPS else right
   if (flat(rec.pos)-tip).normalized().dot((flat(p)-tip).normalized())>.951: return "Already fenced here"
  else:
   var closest=Geometry2D.get_closest_points_between_segments(a,z,left,right)
   if closest[0].distance_to(closest[1])<.29: return "Connect at a fence post"
 # Check the span, including the ends, against other structures and animals.
 # Joined posts may occupy the same space. An open leaf can still block it.
 var q=PhysicsShapeQueryParameters3D.new()
 q.shape=BoxShape3D.new()
 var high=1.9 if kind(id)=="stakes" else 1.18
 var delta=h.y-h.x
 var slope=atan2(delta,half*2.)
 q.shape.size=Vector3(Vector2(half*2.,delta).length(),high*cos(slope),.16)
 q.transform=Transform3D(b.global_basis*Basis(U,angle)*Basis(Z,slope),b.to_global(p+U*((high+h.x+h.y)*.5+.10)))
 q.exclude=joined
 q.collision_mask=2|8|16
 if not b.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty(): return "Clear the fence line first"
 return ""

func aimed(g):
 if gate_count==0: return null
 var from=g.cam.global_position
 var to=from-g.cam.global_basis.z*3.45
 var space=g.get_world_3d().direct_space_state
 var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,3|HIT))
 if not hit: return null
 var rec=hit.collider.get_meta("piece",null) if hit.collider.has_meta("piece") else null
 return rec if rec and rec.has("leaves") else null

func restore(rec,side):
 rec.swing=clampi(int(side),-1,1)
 for j in rec.leaves.size():
  rec.leaves[j].rotation.y=rec.swing*(1-2*j)*PI*.5

func blocked(b,rec,side,closing):
 var q=PhysicsShapeQueryParameters3D.new()
 q.shape=BoxShape3D.new()
 var length=1.826 if kind(rec.id)=="pair" else 1.694
 q.shape.size=Vector3(length-.18,1.04,.174)
 q.exclude=rec.leaves.map(func(n): return n.get_node("Swing").get_rid())+[rec.body.get_rid()]
 q.collision_mask=2|4|8|16
 var space=b.get_world_3d().direct_space_state
 for j in rec.leaves.size():
  var pivot=rec.leaves[j]
  for k in range(1,17):
   var fraction=k/16. if not closing else 1.-k/16.
   var rot=rec.node.global_basis*Basis(U,j*PI+side*(1-2*j)*fraction*PI*.5)
   q.transform=Transform3D(rot,pivot.global_position+rot*Vector3(length*.5+.072,.676,0))
   if not space.intersect_shape(q,1).is_empty(): return true
 return false

func toggle(b,rec,player):
 if rec.has("motion") and rec.motion.is_running(): return "Gate is moving"
 var closing=rec.swing!=0
 var side=rec.swing if closing else (1 if (player-rec.pos).dot(rec.node.basis.z)>=0 else -1)
 if blocked(b,rec,side,closing):
  if closing or blocked(b,rec,-side,false): return "Clear the gate swing first"
  side=-side
 rec.swing=0 if closing else side
 rec.motion=rec.node.create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
 for j in rec.leaves.size():
  var angle=rec.swing*(1-2*j)*PI*.5
  rec.motion.tween_property(rec.leaves[j],"rotation:y",angle,.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 rec.motion.finished.connect(refresh_paths.bind(b),CONNECT_ONE_SHOT)
 return ""

func refresh_paths(b):
 # The creature path cache normally keys off the number of pieces, which
 # doesn't change when a gate opens. Older wildlife builds have no cache.
 var life=b.get_parent().creatures.life
 if "trails" in life: life.trails.felt_for.clear()
