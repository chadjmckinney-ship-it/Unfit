extends RefCounted

# The origin is the middle of the top edge. Local +Z always leads outside.
const WIDTH={"stone_steps":1., "wide_stone_steps":2.}
const TREAD=.36
const MAX_TREADS=14
const MAX_RUN=TREAD*MAX_TREADS
var samples={}
var last_key=[]
var last_profile={}

func create(m,parent,id,ghost):
 var model=MeshInstance3D.new()
 model.name="StoneSteps"
 parent.add_child(model)
 if ghost:
  if not samples.has(id):
   samples[id]=build(m,WIDTH[id],Vector3.ZERO,4,.18,.91)
  model.mesh=samples[id]

func profile(w,id,p,rot):
 # Sample the toe of each possible flight, so a downhill approach grows
 # longer and an uphill approach stops before disappearing into the bank.
 var key=[id,p,rot,w.land_revision]
 if key==last_key: return last_profile
 # Use the same precision as saved pieces at tread-count thresholds.
 p=p.snapped(Vector3.ONE*.001)
 var axis=Basis(Vector3.UP,snappedf(rot,.0001))
 var half=WIDTH[id]*.5
 var deepest=0.
 var reason=""
 var count=1
 var drop=0.
 for i in range(MAX_TREADS+1):
  var q=p+axis.z*TREAD*i
  var low=INF
  var high=-INF
  for x in [-half,0.,half]:
   var at=q+axis.x*x
   var depth=p.y-w.height(at.x,at.z)
   low=minf(low,depth)
   high=maxf(high,depth)
   if x==0.: drop=depth
  deepest=maxf(deepest,high)
  if i==0: continue
  count=i
  if drop<=i*.202:
   if drop<.075: reason="Ground is level with the foundation"
   elif high-drop>.30 or drop-low>.25: reason="Level the ground at the foot of the steps"
   break
  if i==MAX_TREADS: reason="Ground drops too steeply for steps"
 var rise=snappedf(clampf(drop/count,.08,.21),.001)
 var bottom=minf(4.,ceilf((maxf(deepest,rise*count)+.12)*20.)*.05)
 last_key=key
 last_profile={"count":count,"rise":rise,"run":count*TREAD,"bottom":bottom,"reason":reason}
 last_profile.clearance=ramp(WIDTH[id]-.04,last_profile,.025)
 return last_profile

func preview(m,parent,id,p,rot,snapped):
 var model=parent.get_node("StoneSteps")
 if not snapped:
  model.mesh=samples[id]
  if model.has_meta("flight"): model.remove_meta("flight")
  return
 var f=profile(m.world,id,p,rot)
 var key=[p,f.count,f.rise,f.bottom]
 if model.get_meta("flight",[])==key: return
 model.set_meta("flight",key)
 model.mesh=build(m,WIDTH[id],p,f.count,f.rise,f.bottom)

func check(b,id,p,rot,player):
 var f=profile(b.world,id,p,rot)
 if f.reason!="": return f.reason
 var axis=Basis(Vector3.UP,rot)
 var half=WIDTH[id]*.5
 var local=axis.inverse()*(player-p)
 if absf(local.x)<half+.3 and local.z>-.3 and local.z<f.run+.3 and local.y<.02:
  return "Step clear of the stairs"
 for rec in b.pieces:
  if rec.id in WIDTH and rec.pos.distance_to(p)<.02: return "Steps already built here"
 for i in f.count:
  var q=p+axis.z*((i+.5)*TREAD)
  var limit=b.world.build_limit(Vector2(q.x,q.z))
  if limit!="": return limit
  if not b.world.clear_for_build(q,half): return "Clear the approach first"
 # Leave the threshold and the jambs at the top free to share this edge.
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=f.clearance
 query.collision_mask=2
 query.transform=Transform3D(axis,b.to_global(p))
 if not b.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
  return "Steps would overlap another piece"
 return ""

func ramp(width,f,inset=0.):
 # One solid wedge. Its slope passes through the center of each tread
 # and ends flush with both the deck and the ground.
 var points=PackedVector3Array()
 for x in [-width*.5,width*.5]:
  for z in [inset,f.run-inset]:
   points.append(Vector3(x,-z*f.rise/TREAD-inset,z))
   points.append(Vector3(x,-f.bottom,z))
 var shape=ConvexPolygonShape3D.new()
 shape.points=points
 return shape

func fit(m,rec):
 var f=profile(m.world,rec.id,rec.pos,rec.rot_y)
 var width=WIDTH[rec.id]
 rec.run=f.run
 # Rain hits each horizontal flagstone, independent of the walking ramp.
 rec.step_cover={"low":Vector3(-width*.5,-f.bottom,0.),"high":Vector3(width*.5,0.,f.run),"rise":f.rise}
 rec.node.get_node("StoneSteps").mesh=build(m,width,rec.pos,f.count,f.rise,f.bottom)
 rec.body.get_child(0).shape=ramp(width,f)

# Broad broken flagstones over recessed risers. Stagger the side courses
# so the outer cheeks read as bonded fieldstone all the way to the soil.
func build(m,width,p,count,rise,bottom):
 m.rng.seed=hash(Vector3i(roundi(p.x*1000.),roundi(p.y*1000.),roundi(p.z*1000.)))
 var half=width*.5
 var cap=minf(.135,rise*.76)
 for i in count:
  var y=-(i+.5)*rise
  var z=i*TREAD
  var n=(2 if i%3==1 else 1) if width<1.5 else (3 if i%3==1 else 2)
  var a=-half
  var split=0.
  var origin=Vector3(0,y,z)
  m.quad(origin+Vector3(0,-.025,TREAD*.5),Vector3.RIGHT,Vector3.BACK,half-.025,TREAD*.5,m.BED)
  for j in n:
   var b=-half+width*(j+1)/n+m.rng.randf_range(-.13,.13) if j<n-1 else half
   var next=m.rng.randf_range(-.053,.053) if j<n-1 else 0.
   var slab=[Vector2(a,0.),Vector2(b,0.),Vector2(b+next,TREAD+.018),Vector2(a+split,TREAD+.018)]
   m.flag(origin,Vector3.RIGHT,Vector3.BACK,slab,cap,m.TOP[m.rng.randi()%m.TOP.size()],true)
   a=b
   split=next
  var face=Vector3(0,y-cap+.016,z+TREAD-.026)
  var height=rise-cap+.06 if i<count-1 else bottom+y-cap+.016
  m.quad(face+Vector3(0,-height*.5,-.02),Vector3.RIGHT,Vector3.DOWN,half-.03,height*.5,m.BED)
  var risers=int(width*2)
  for j in risers:
   block(m,face,Vector3.RIGHT,-half+.02+(width-.04)*j/risers,-half+.02+(width-.04)*(j+1)/risers,height)
 for side in [-1.,1.]:
  var normal=Vector3.RIGHT*side
  var along=Vector3.UP.cross(normal)
  var depth=rise*.5+cap-.008
  var row=0
  while depth<bottom-.005:
   var length=mini(row+1,count)*TREAD-.025
   var h=minf(rise,bottom-depth)
   var origin=normal*(half-.023)+Vector3(0,-depth,length*.5)
   m.quad(origin-normal*.033+Vector3.DOWN*h*.5,along,Vector3.DOWN,length*.5,h*.5,m.BED)
   var a=-length*.5
   var n=maxi(1,roundi(length/.45))
   for j in n:
    var b=-length*.5+length*(j+1)/n+m.rng.randf_range(-.07,.07) if j<n-1 else length*.5
    if h>.07: block(m,origin,along,a,b,h)
    a=b
   depth+=rise
   row+=1
 # Close the back if the original deck is later dismantled.
 m.quad(Vector3(0,-bottom*.5-rise*.25,.006),Vector3.LEFT,Vector3.DOWN,half-.02,(bottom-rise*.5)*.5,m.BED)
 return m.finish_mesh()

func block(m,origin,along,a,b,h):
 var corners=[Vector2(a,0.),Vector2(b,0.),Vector2(b,h),Vector2(a,h)]
 m.flag(origin,along,Vector3.DOWN,corners,.09,m.FACE[m.rng.randi()%m.FACE.size()],false)
