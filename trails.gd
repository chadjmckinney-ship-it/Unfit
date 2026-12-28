extends RefCounted
# Ways round things, for whatever walks. An animal that only leans away from what is in front of it gets hung up on the
# first big root. This one looks at the ground between here and there, finds the shortest way that is wide enough
# for its shoulders, and keeps to it until there is a better one.
# h is creatures.gd. Trunks and rocks are circles, [x, how far round, z], and so is ground it is driven off, like the
# warmth of a heater. Walls are asked for only when there are some.

const GRID=.75
const FINE=.375
# A fresh look this often, or sooner if where it is going has moved this far
const AGAIN=.5
const MOVED=1.5
const ROOM=9.
# Further than this it looks over the ground more coarsely, and further than twice this only that far ahead
const WIDEST=26.
# It stays with the way it has unless another is this much shorter, or it would dither between two sides of one tree
const FAITH=.82

var h
var g
var maps=AStarGrid2D.new()
var ball=SphereShape3D.new()
# How often it had to look, and the longest that took, in milliseconds
var looks=0
var slowest=0.

func setup(creatures):
 h=creatures
 g=h.g
 maps.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 maps.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 maps.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE

class Trail:
 var points=[]
 var goal=Vector2.INF
 var t=0.
 var blocks=[]
 var walls=false
 var shuns=[]
 var y=0.
 var wide=.5
 var at=Vector2.ZERO
 var more=false
 # No comfortable way in, so it squeezes: a doorway is only just wide enough
 var tight=false
 # Fences about, and how far its body reaches from its middle
 var bars=[]
 var body=.45

# Which way c should walk to get to a place, keeping its sides wide metres off everything
func way(c,to,wide,dt):
 var here=Vector2(c.position.x,c.position.z)
 var goal=Vector2(to.x,to.z)
 if here.distance_to(goal)<.05: return Vector3.ZERO
 if not c.has_meta("trail"): c.set_meta("trail",Trail.new())
 var r=c.get_meta("trail")
 r.t-=dt
 r.y=c.position.y
 r.at=here
 if r.tight: wide*=.8
 r.wide=wide
 r.body=h.BODY.get(c.kind,.32)
 if r.t<=0. or r.goal.distance_to(goal)>MOVED:
  r.more=false
  r.shuns=h.shuns(c)
  look(r,here,goal,wide)
  r.t=.1 if r.more else AGAIN
 # Straight there, if there is nothing in the way
 if fits(r,here,goal,wide):
  r.points.clear()
  r.tight=false
  return aim(goal-here)
 if r.points.is_empty(): return aim(goal-here)
 # As near as it can get: it stops there
 if r.points.size()==1 and here.distance_to(r.points[0])<.25: return Vector3.ZERO
 # Done with a corner once the next one is in the open
 while r.points.size()>1 and (fits(r,here,r.points[1],wide) or here.distance_to(r.points[0])<.2): r.points.remove_at(0)
 return aim(r.points[0]-here)
func aim(v):
 v=v.normalized()
 return Vector3(v.x,0.,v.y)
func forget(c): if c.has_meta("trail"): c.remove_meta("trail")
# Whether the way it found last ends at that place, or only as near as it could get
func arrives(c,to):
 if not c.has_meta("trail"): return true
 var r=c.get_meta("trail")
 return r.points.is_empty() or r.points[-1].distance_to(Vector2(to.x,to.z))<2.

# Everything solid in a box of ground
func blocks(lo,hi):
 var out=[]
 var seen={}
 for x in range(floori(lo.x/h.CELL),floori(hi.x/h.CELL)+1):
  for y in range(floori(lo.y/h.CELL),floori(hi.y/h.CELL)+1):
   var p=Vector3((x+.5)*h.CELL,0.,(y+.5)*h.CELL)
   var far=maxf(absf(p.x),absf(p.z))
   var here=h.trunks_near(p) if far>415. else []
   if far<451.: here=here+h.blocks_near(p).map(func(i): return g.world.blockers[i])
   for b in here:
    if b.y<=0. or seen.has(b): continue
    seen[b]=true
    out.append(b)
 return out
# Room for its shoulders all the way along a line. Something it is already up against only counts if it goes deeper in
func fits(r,a,b,wide):
 var step=b-a
 var long=step.length()
 if long<.01: return true
 step/=long
 for t in r.blocks:
  var off=Vector2(t.x,t.z)-a
  var need=t.y+wide
  var along=off.dot(step)
  if along<=0. or along>=long+need: continue
  var near=(off-step*minf(along,long)).length()
  if near<need and near<off.length()-.02:
   if off.length()<need and near>off.length()-(.25 if t.y<6. else .05): continue
   return false
 var clear=r.body+SPACE
 for s in r.bars:
  var q=Geometry2D.get_closest_points_between_segments(a,b,s[0],s[1])
  var gap=q[0].distance_to(q[1])
  if gap>=clear: continue
  # Already against it: along it or away from it is fine
  var now=a.distance_to(Geometry2D.get_closest_point_to_segment(a,s[0],s[1]))
  if now>=clear or gap<now-.02: return false
 if not r.walls: return true
 var side=Vector2(-step.y,step.x)*r.wide*.9
 for s in [-1.,0.,1.]:
  var p=a+side*s
  var q=b+side*s
  if feel(Vector3(p.x,g.world.height(p.x,p.y)+1.1,p.y),Vector3(q.x,g.world.height(q.x,q.y)+1.1,q.y)): return false
 return true

func look(r,here,goal,wide):
 var began=Time.get_ticks_usec()
 looks+=1
 r.goal=goal
 var span=maxf(absf(goal.x-here.x),absf(goal.y-here.y))
 if span>4.*WIDEST-2.*ROOM: goal=here+(goal-here)*(4.*WIDEST-2.*ROOM)/span
 var mid=(here+goal)*.5
 var half=minf(span*.5+ROOM,2.*WIDEST)
 # On the same lines every time, so what it learned about your walls still fits
 r.blocks=blocks(mid-Vector2.ONE*(half+GRID),mid+Vector2.ONE*half)+r.shuns
 r.walls=g.builder.pieces.any(func(b): return not b.has("ends") and absf(b.pos.x-mid.x)<half+3. and absf(b.pos.z-mid.y)<half+3.)
 var lift=r.y-ground(here)
 r.bars=fences().filter(func(s): return absf(s[2]-lift)<STOREY and absf(s[0].x-mid.x)<half+3. and absf(s[0].y-mid.y)<half+3.)
 # A doorway is only just wider than a Grimmaw, so it looks closer round your buildings
 var u=GRID*2. if half>WIDEST else FINE if (r.walls or r.bars.size()) and wide<.7 else GRID
 var lo=((mid-Vector2.ONE*half)/u).floor()*u
 if fits(r,here,goal,wide):
  r.points.clear()
  return
 var n=ceili(half*2./u)
 maps.region=Rect2i(0,0,n+1,n+1)
 maps.cell_size=Vector2.ONE*u
 maps.offset=lo
 maps.update()
 maps.fill_solid_region(maps.region,false)
 maps.fill_weight_scale_region(maps.region,1.)
 for t in r.blocks: ring(t,wide,lo,n,u)
 if r.walls: walls(r,wide,lo,mid,half,n,u)
 for s in r.bars: rail(s,r.body+SPACE,lo,n,u)
 for k in [0,n]:
  if g.world.margin(lo+Vector2(k,k)*u)<3. or g.world.margin(lo+Vector2(k,n-k)*u)<3.:
   for x in n+1:
    for y in n+1:
     if g.world.margin(lo+Vector2(x,y)*u)<2.: maps.set_point_solid(Vector2i(x,y))
   break
 var from=open(r,((here-lo)/u).round(),n)
 var to=Vector2i(((goal-lo)/u).round()).clampi(0,n)
 # Where it can't get to, it goes as near as it can
 var path=maps.get_point_path(from,to,true)
 if u==FINE and not r.tight and (path.is_empty() or path[-1].distance_to(goal)>u*2.):
  r.tight=true
  r.more=true
 var found=[]
 if path.size()>0:
  # Pull it tight: from each corner straight to the furthest one in view. Only the next few; the rest gets another look later
  var at=here
  var i=0
  while i<path.size():
   if found.size()>=3:
    found.append_array(path.slice(i))
    at=path[-1]
    break
   var k=path.size()-1
   while k>i and not fits(r,at,path[k],wide-.12): k=i+(k-i)/2 if k-i>6 else k-1
   found.append(path[k])
   at=path[k]
   i=k+1
  if fits(r,at,goal,wide-.12): found.append(goal)
 # Keep the way it was going if that still gets there and isn't much longer
 if not r.points.is_empty():
  var old=r.points.duplicate()
  if old[-1].distance_to(goal)>.1 and fits(r,old[-1],goal,wide): old.append(goal)
  if old[-1].distance_to(goal)<=.1:
   var good=fits(r,here,old[0],wide-.12)
   for i in mini(3,old.size()-1): good=good and fits(r,old[i],old[i+1],wide-.12)
   if good and (found.is_empty() or length(here,found)>length(here,old)*FAITH): found=old
 r.points=found
 slowest=maxf(slowest,(Time.get_ticks_usec()-began)/1000.)
func length(at,points):
 var total=0.
 for p in points:
  total+=at.distance_to(p)
  at=p
 return total
func ring(t,wide,lo,n,u):
 var c=(Vector2(t.x,t.z)-lo)/u
 var r=(t.y+wide)/u
 for y in range(maxi(0,ceili(c.y-r)),mini(n,floori(c.y+r))+1):
  var x=sqrt(maxf(0.,r*r-(y-c.y)*(y-c.y)))
  var a=maxi(0,ceili(c.x-x))
  var b=mini(n,floori(c.x+x))
  if b>=a: maps.fill_solid_region(Rect2i(a,y,b-a+1,1))
func rail(s,clear,lo,n,u):
 var a=((s[0].min(s[1])-lo-Vector2.ONE*clear)/u).floor()
 var b=((s[0].max(s[1])-lo+Vector2.ONE*clear)/u).ceil()
 for x in range(maxi(0,int(a.x)),mini(n,int(b.x))+1):
  for y in range(maxi(0,int(a.y)),mini(n,int(b.y))+1):
   var p=lo+Vector2(x,y)*u
   if p.distance_to(Geometry2D.get_closest_point_to_segment(p,s[0],s[1]))<clear: maps.set_point_solid(Vector2i(x,y))
# Your building is felt out once and remembered until it changes. A big one takes a few looks, so it never costs a frame
const SPARE=1500
var felt={}
var felt_for=[]
func walls(r,wide,lo,mid,half,n,u):
 # How high it is standing off the ground here: on your floor, or not
 var lift=r.y-g.world.height(r.at.x,r.at.y)
 var began=Time.get_ticks_usec()
 var all=g.builder.pieces
 var stamp=[all.size(),all[0].pos,all[-1].pos,int(Time.get_ticks_msec()/30000)]
 if felt_for!=stamp:
  felt_for=stamp
  felt.clear()
 var level=[wide,u,roundi(lift)]
 if not felt.has(level): felt[level]={"done":{},"bits":{}}
 var known=felt[level]
 var ask=null
 var space=h.get_world_3d().direct_space_state
 var corner=Vector2i((lo/u).round())
 for i in g.builder.pieces.size():
  var b=g.builder.pieces[i]
  if absf(b.pos.x-mid.x)>half+3. or absf(b.pos.z-mid.y)>half+3. or b.has("ends"): continue
  if not known.bits.has(i):
   if Time.get_ticks_usec()-began>SPARE:
    r.more=true
    continue
   if ask==null:
    ball.radius=wide*(.85 if wide>.7 else .62)
    ask=PhysicsShapeQueryParameters3D.new()
    ask.shape=ball
    ask.collision_mask=2
    ask.exclude=rails
   var bits=[]
   var here=Vector2(b.pos.x,b.pos.z)
   var c=Vector2i((here/u).round())
   var far=spread(b)+wide
   var k=ceili(far/u)
   for x in range(c.x-k,c.x+k+1):
    for z in range(c.y-k,c.y+k+1):
     var id=Vector2i(x,z)
     var p=Vector2(id)*u
     if known.done.has(id) or p.distance_to(here)>far: continue
     known.done[id]=true
     var floor_=h.floor_at(Vector3(p.x,g.world.height(p.x,p.y)+lift,p.y))
     ask.transform=Transform3D(Basis(),h.to_global(Vector3(p.x,floor_+ball.radius+.6,p.y)))
     if not space.intersect_shape(ask,1).is_empty(): bits.append(id)
   known.bits[i]=bits
  for id in known.bits[i]:
   var at=id-corner
   if at.x<0 or at.y<0 or at.x>n or at.y>n: continue
   maps.set_point_solid(at)
   # It keeps an elbow's width off a wall where there is room to
   if u==FINE: maps.fill_weight_scale_region(Rect2i(at-Vector2i.ONE,Vector2i(3,3)).intersection(maps.region),4.)
# How far a piece reaches from its middle, along the ground
func spread(b):
 var most=1.42
 if not is_instance_valid(b.get("body")): return most
 for s in b.body.get_children():
  if s is CollisionShape3D and s.shape is BoxShape3D: most=maxf(most,Vector2(s.position.x,s.position.z).length()+Vector2(s.shape.size.x,s.shape.size.z).length()*.5)
 return minf(most,4.)
# The nearest open spot to stand on the map, if it is wedged against something
func open(r,at,n):
 var c=Vector2i(at).clampi(0,n)
 if not maps.is_point_solid(c): return c
 var best=c
 var least=INF
 for x in range(maxi(0,c.x-5),mini(n,c.x+5)+1):
  for y in range(maxi(0,c.y-5),mini(n,c.y+5)+1):
   var d=(Vector2(x,y)-at).length()
   if d<least and not maps.is_point_solid(Vector2i(x,y)):
    # On its own side of the wall it is leaning on
    if r.walls or r.bars.size():
     var p=maps.offset+Vector2(x,y)*maps.cell_size
     if barred(Vector3(r.at.x,r.y,r.at.y),Vector3(p.x,r.y,p.y)) or (r.walls and feel(Vector3(r.at.x,r.y+.9,r.at.y),Vector3(p.x,r.y+.9,p.y))): continue
    least=d
    best=Vector2i(x,y)
 if least==INF: maps.set_point_solid(c,false)
 return best

# ---- fences ----

# You can see through a fence, and a ray slips between the rails, so they go by where they stand: [end, end, how far off the ground].
# On a hillside one side of a pen can stand metres above the other, so what counts is whose floor it is on.
# An open gate is its leaves where they hang, and its posts.
const SPACE=.09
const STOREY=2.5
const PLOT=4.
const NEAR=3.6
const LEAF={"single":1.694,"pair":1.826}
var bars=[]
var plots={}
# Their solid parts, so that feeling for your walls doesn't find a rail
var rails=[]
func feel(a,b):
 var q=PhysicsRayQueryParameters3D.create(h.to_global(a),h.to_global(b),2)
 q.exclude=rails
 return not h.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
var counted=0
var checked=-1
var swings=0
func fences():
 var runs=g.builder.fences.runs
 var frame=Engine.get_process_frames()
 if runs.size()==counted and (counted==0 or frame==checked): return bars
 checked=frame
 # Whose fences these are, too: another landing can have just as many
 var state=runs[-1].node.get_instance_id() if runs.size() else 1
 for rec in runs:
  if rec.has("leaves"): state=state*3+rec.swing+1
 if runs.size()==counted and state==swings: return bars
 counted=runs.size()
 swings=state
 bars.clear()
 plots.clear()
 rails.clear()
 pens.clear()
 opens.clear()
 for rec in runs:
  var y=rec.pos.y
  for part in [rec.node,rec.get("body")]:
   if not is_instance_valid(part): continue
   if part is CollisionObject3D: rails.append(part.get_rid())
   for o in part.find_children("*","CollisionObject3D",true,false): rails.append(o.get_rid())
  if not rec.has("leaves") or rec.swing==0:
   bar(level(rec.ends[0]),level(rec.ends[1]),y)
   continue
  for p in rec.ends: bar(level(p),level(p),y)
  var way=Basis(Vector3.UP,rec.rot_y)
  for j in rec.leaves.size():
   var hinge=rec.pos+way*rec.leaves[j].position
   bar(level(hinge),level(hinge+way*Basis(Vector3.UP,PI*j+rec.swing*(1-2*j)*PI*.5)*Vector3.RIGHT*LEAF[rec.id.get_slice("_",2)]),y)
 return bars
func level(p): return Vector2(p.x,p.z)
func ground(p): return g.world.height(p.x,p.y)
func bar(a,b,y):
 # A hair longer than it is, so nothing slips through where two meet
 var more=(b-a).normalized()*.03
 var s=[a-more,b+more,y-ground((a+b)*.5)]
 bars.append(s)
 var lo=((a.min(b)-Vector2.ONE*NEAR)/PLOT).floor()
 var hi=((a.max(b)+Vector2.ONE*NEAR)/PLOT).floor()
 for x in range(int(lo.x),int(hi.x)+1):
  for z in range(int(lo.y),int(hi.y)+1):
   var id=Vector2i(x,z)
   if not plots.has(id): plots[id]=[]
   plots[id].append(s)
# A fence or a shut gate between two places
func barred(a,b):
 if fences().is_empty(): return false
 var p=level(a)
 var q=level(b)
 for s in plots.get(Vector2i((p/PLOT).floor()),[]) if p.distance_to(q)<NEAR else bars:
  if Geometry2D.segment_intersects_segment(p,q,s[0],s[1])!=null and absf(s[2]-a.y+ground(p))<STOREY: return true
 return false
# How far a place is from the nearest fence, up to NEAR
func beside(p):
 var least=NEAR
 for s in plots.get(Vector2i((level(p)/PLOT).floor()),[]) if not fences().is_empty() else []:
  least=minf(least,level(p).distance_to(Geometry2D.get_closest_point_to_segment(level(p),s[0],s[1])))
 return least

# The ground you have shut in around a place, as half-metre squares, or null if there is a way out. It heads for the
# open first, so a gate left open is found in a few steps. Remembered until you build something or move a gate.
const SQUARE=.5
const YARD=24.
const MOST=2400
var pens=[]
var opens={}
var pieces=0
func pen(p):
 if fences().is_empty(): return null
 var built=g.builder.pieces
 if pieces!=built.size():
  pieces=built.size()
  pens.clear()
  opens.clear()
 var start=Vector2i((level(p)/SQUARE).round())
 if opens.has(start): return null
 for q in pens:
  if q.has(start): return q
 if not bars.any(func(s): return s[0].distance_to(level(p))<YARD): return null
 var houses=built.filter(func(b): return not b.has("ends") and level(b.pos).distance_to(level(p))<YARD+3.).map(func(b): return level(b.pos))
 var seen={start:true}
 var rim=[]
 rim.resize(int(YARD)+2)
 for i in rim.size(): rim[i]=[]
 rim[0].append(start)
 var far=0
 while far>=0:
  if rim[far].is_empty():
   far-=1
   continue
  var id=rim[far].pop_back()
  if far>=int(YARD) or seen.size()>MOST:
   opens.merge(seen)
   return null
  var at=Vector2(id)*SQUARE
  var here=Vector3(at.x,g.world.height(at.x,at.y),at.y)
  var indoors=houses.any(func(b): return b.distance_to(at)<3.)
  for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
   var next=id+d
   if seen.has(next): continue
   var there=Vector3(next.x*SQUARE,here.y,next.y*SQUARE)
   if barred(here,there) or (indoors and not h.ray(here+Vector3.UP*.5,there+Vector3.UP*.5,2).is_empty()): continue
   seen[next]=true
   var k=clampi(int(Vector2(next-start).length()*SQUARE),0,int(YARD))
   rim[k].append(next)
   far=maxi(far,k)
 pens.append(seen)
 return seen
