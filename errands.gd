extends RefCounted
# Days at home. Each of them has places to be: this picks one, finds a way there on foot round walls, trees and
# company, and walks it. Where there is no way to walk, they go while nobody can see.
const CELL=.25
# The narrowest they will turn sideways for: between the foot of a bed and a wall. They go round if they can.
const SQUEEZE=.21
const STEP=.38
# Nothing lower than this gets in the way: rugs, sills, a doorstep
const LOW=.42
const SPAN=150.
const STEPS=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]
# Microseconds of looking for a way, each frame
const BUDGET=600
var g
# Whose errands. They answer body(), anchor(), haunts(), place_for(key), walk_pace, girth and rise.
var who
# Staggers the three of them, so they do not all set off at once
var shift=0.
var spot={}
var there=false
var path=[]
var pace=0.
var heading=0.
var look=0.
var clock=-1.
var snap=true
var closed={}
# Places there is nothing to stand at, until something is built or a while has passed
var missing={}
var built=-1
var stamp=-1
var cells={}
var tight={}
var decks={}
var stood=0.
var asked_for=0.
var ghost=0.
var look_back=false
var around=false
var search=null
var tries=0
var shape=CapsuleShape3D.new()
var query=PhysicsShapeQueryParameters3D.new()

func setup(game,owner_,shift_):
 g=game
 who=owner_
 shift=shift_
 shape.height=who.rise-LOW
 query.shape=shape
 query.collision_mask=3

# Given a new bed: they stand by it, and walk off from there
func settle(p,turn):
 reset()
 snap=false
 look=2.
 there=true
 heading=turn
 spot={"key":"home","p":p,"turn":turn,"stamp":-1}

# Back from sitting with you, or anything else that moved them
func resume():
 path=[]
 search=null
 pace=0.
 there=not spot.is_empty() and here().distance_to(spot.p)<.1

# A load: straight to wherever this hour finds them
func reset():
 spot={}
 there=false
 path=[]
 search=null
 pace=0.
 snap=true
 look=0.
 clock=-1.
 closed={}
 missing={}
 cells={}
 tight={}

func at(key): return there and spot.get("key")==key
func walking(): return pace>.05
func here(): return who.body().position

# ---- What there is to stand on

func others():
 var out=[]
 for p in g.rescue.people():
  if p!=who: out.append(p)
 return out

# Room for this body, standing at p. Anything lower than a step does not count.
func fits(p,wide=who.girth):
 if not g.creatures.clear_at(p,wide): return false
 shape.radius=wide
 query.exclude=[g.player.get_rid()]
 query.transform=Transform3D(Basis.IDENTITY,g.to_global(p+Vector3.UP*(who.rise+LOW)*.5))
 return g.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

# Ground, decks, steps and rugs are for walking on. Beds, tables and chests are not: NAN on top of those.
func floor_at(p):
 var land=g.world.height(p.x,p.z)
 var top=maxf(p.y+1.1,land+.6)
 var hit=g.creatures.ray(Vector3(p.x,top,p.z),Vector3(p.x,land-1.,p.z),2)
 if hit.is_empty() or hit.position.y<=land: return land
 var rec=hit.collider.get_meta("piece") if hit.collider.has_meta("piece") else null
 if rec!=null:
  if not decks.has(rec.id): decks[rec.id]=rec.id=="rug" or g.builder.piece_def(rec.id).cat=="structure"
  if not decks[rec.id]: return NAN
 return hit.position.y

# The middle of a square, or null. Squares a storey apart are different squares.
func square(at_,y):
 var key=Vector3i(at_.x,roundi(y/1.2),at_.y)
 if cells.has(key): 
  var known=cells[key]
  return known if known==null or absf(known.y-y)<=STEP else null
 var p=Vector3(at_.x*CELL,y,at_.y*CELL)
 p.y=floor_at(p)
 # Too far up or down from here is not the same as nowhere to stand
 if not is_nan(p.y) and absf(p.y-y)>STEP: return null
 if is_nan(p.y):
  cells[key]=null
  return null
 cells[key]=p if fits(p,SQUEEZE) else null
 if cells[key]!=null and not fits(p): tight[key]=true
 return cells[key]

func flat(p): return Vector2i(roundi(p.x/CELL),roundi(p.z/CELL))

# ---- Finding a way, a little each frame

func seek(goal,avoid=[]):
 if stamp!=g.builder.housing_revision:
  stamp=g.builder.housing_revision
  cells={}
  tight={}
 var from=here()
 var start=flat(from)
 search={"goal":goal,"avoid":avoid,"open":[[_left(from,goal),start,from,0.]],"best":{start:0.},"came":{},"at":{start:from},"done":{},
  "start":start,"pocket":[[flat(goal),goal.y]],"inside":{flat(goal):true},"far":maxf(9.,_left(from,goal)*1.6+5.)}
 look_back=true

static func _left(a,b): return Vector2(a.x-b.x,a.z-b.z).length()

# The same from the other end. A shut room is small, so this soon finds out there is no way in.
# True once that is certain.
func shut_off(s):
 if s.pocket.is_empty(): return true
 var row=s.pocket.pop_back()
 for i in 4:
  var next=row[0]+STEPS[i]
  if s.inside.has(next): continue
  var q=square(next,row[1])
  if q==null: continue
  if (next-s.start).length_squared()<=2 or s.inside.size()>700:
   look_back=false
   return false
  s.inside[next]=true
  s.pocket.append([next,q.y])
 return false

# null while still looking, else the way there: empty if there is none
func think(limit=BUDGET):
 var s=search
 var until=Time.get_ticks_usec()+limit
 while not s.open.is_empty():
  if Time.get_ticks_usec()>until: return null
  if look_back and shut_off(s): break
  var row=s.open.pop_back()
  var now=row[1]
  if s.done.has(now): continue
  s.done[now]=true
  var p=row[2]
  if _left(p,s.goal)<CELL*1.1 and absf(p.y-s.goal.y)<=STEP:
   search=null
   var way=[s.goal]
   while s.came.has(now):
    way.push_front(s.at[now])
    now=s.came[now]
   return straighten(way)
  for d in STEPS:
   var next=now+d
   if s.done.has(next): continue
   var q=square(next,p.y)
   if q==null or _left(q,s.goal)>s.far: continue
   if s.avoid.any(func(a): return _left(a,q)<who.girth+.36): continue
   # No squeezing diagonally between two corners
   if d.x!=0 and d.y!=0 and (square(now+Vector2i(d.x,0),p.y)==null or square(now+Vector2i(0,d.y),p.y)==null): continue
   var narrow=tight.has(Vector3i(next.x,roundi(p.y/1.2),next.y))
   var cost=s.best[now]+CELL*(1.414 if d.x!=0 and d.y!=0 else 1.)*(3. if narrow else 1.)
   if s.best.get(next,INF)<=cost: continue
   # Past a corner halfway there
   if narrow and not fits((p+q)*.5,SQUEEZE-.03): continue
   s.best[next]=cost
   s.came[next]=now
   s.at[next]=q
   var item=[cost+_left(q,s.goal),next,q]
   s.open.insert(s.open.bsearch_custom(item,func(a,b): return a[0]>b[0]),item)
 search=null
 return []

# Cut the corners the squares put in
func straighten(way):
 var out=[]
 var from=here()
 var i=0
 while i<way.size():
  var k=i
  while k+1<way.size() and open_line(from,way[k+1]): k+=1
  out.append(way[k])
  from=way[k]
  i=k+1
 return out

func open_line(a,b):
 if absf(a.y-b.y)>.25: return false
 var n=ceili(_left(a,b)/.12)
 for i in range(1,n):
  var p=a.lerp(b,float(i)/n)
  var key=Vector3i(roundi(p.x/CELL),roundi(p.y/1.2),roundi(p.z/CELL))
  var q=cells.get(key)
  if q==null or tight.has(key) or absf(q.y-p.y)>.2: return false
 return true

# ---- Choosing

func in_sight(p):
 var eye=g.cam.position
 var to=p+Vector3.UP*who.rise*.7-eye
 if to.length()>45.: return false
 return to.length()<1.5 or (-g.cam.basis.z).dot(to.normalized())>.5 and g.creatures.ray(eye,p+Vector3.UP*who.rise*.7).is_empty()

func unseen(p): return p.distance_to(g.pos)>12. and not in_sight(p)

# The same hour always finds them in the same place, so nothing about it needs saving
func wish():
 if not g.rescue.roam or not peaceful(): return ["home"]
 var list=who.haunts()
 var turn=floori((g.elapsed+shift)/SPAN)
 var out=[]
 for i in list.size()*3:
  var key=list[absi(hash([who.person(),turn,i]))%list.size()]
  if key not in out: out.append(key)
 for key in list:
  if key not in out: out.append(key)
 if "home" not in out: out.append("home")
 return out

func peaceful():
 var at_=here()
 return not g.creatures.all.any(func(c): return c.position.distance_squared_to(at_)<600. and (g.creatures.hunting(c) or g.creatures.life.menacing(c)))

func choose():
 if built!=g.builder.housing_revision:
  built=g.builder.housing_revision
  closed={}
  missing={}
 for key in wish():
  if missing.get(key,-1.)>g.elapsed: continue
  var shut=closed.get(key,-1.)>g.elapsed
  if shut and in_sight(here()): continue
  if spot and spot.key==key and spot.stamp==g.builder.housing_revision and (key=="home" or not g.rescue.foul() or not g.rescue.open_sky(spot.p)): return
  var next=who.place_for(key)
  if next==null: missing[key]=g.elapsed+20.
  if next==null or shut and in_sight(next.p): continue
  next.key=key
  next.stamp=g.builder.housing_revision
  if spot and spot.key==key and spot.p.distance_to(next.p)<.05:
   spot.stamp=next.stamp
   return
  spot=next
  there=false
  path=[]
  search=null
  around=false
  if shut and who.rise_up(1e9): arrive()
  return

# Beside something, off to one side so you can still get at it. Offsets are across and out from its middle.
func beside(rec,offsets,face=Vector3.ZERO):
 if not rec: return null
 var turned=Basis(Vector3.UP,rec.rot_y)
 for o in offsets:
  var p=rec.pos+turned*Vector3(o.x,0,o.y)
  p.y=floor_at(p+Vector3.UP*.3)
  if not absf(p.y-rec.pos.y)<.45 or not roomy(p): continue
  var middle=rec.pos+turned*face
  return {"p":p,"turn":atan2(middle.x-p.x,middle.z-p.z)}
 return null

# Round a fire, facing it
func round_fire(rec):
 if not rec: return null
 for i in 8:
  var way=Vector3.BACK.rotated(Vector3.UP,rec.rot_y+TAU*(i*3%8)/8.+shift)
  var p=rec.pos+way*1.2
  p.y=floor_at(p+Vector3.UP*.3)
  if absf(p.y-rec.pos.y)<.45 and roomy(p) and g.creatures.ray(p+Vector3.UP,rec.pos+way*.6+Vector3.UP).is_empty(): return {"p":p,"turn":atan2(-way.x,-way.z)}
 return null

# Room to stand, not where somebody else is going, and never in a doorway
func roomy(p):
 for o in others():
  if o.errands.spot and _left(o.errands.spot.p,p)<.85: return false
  if o!=who and _left(o.anchor(),p)<.7: return false
 for rec in g.builder.pieces:
  if rec.id.ends_with("doorway") and _left(rec.pos,p)<1. and absf(rec.pos.y-p.y)<1.: return false
 return fits(p)

func nearest(id,reach=16.):
 return g.builder.nearest_piece(who.anchor(),id,reach)

# ---- Going

# talking: in the middle of a conversation. asked: you have walked up to them, so they stop for a moment.
func tick(dt,talking,asked=false):
 var body=who.body()
 dt=minf(dt,.1)
 if clock>=0. and absf(g.elapsed-clock)>20.: snap=true
 clock=g.elapsed
 look-=dt
 ghost-=dt
 asked_for=asked_for+dt if asked else 0.
 if look<=0. or snap:
  look=1.
  choose()
 if spot.is_empty(): return
 if snap or not there and unseen(body.position) and unseen(spot.p):
  if snap or who.rise_up(1e9):
   snap=false
   arrive()
 if there: return
 # Up off the ground first
 if not talking and not who.rise_up(dt): return
 if talking or asked and asked_for<6.:
  slow(dt)
  return
 if path.is_empty():
  slow(dt)
  if body.position.distance_to(spot.p)<.07: return arrive()
  if stood<0.:
   stood=minf(0.,stood+dt)
   return
  if search==null: seek(spot.p,crowd() if around else [])
  var found=think()
  if found==null: return
  if found.is_empty(): return stuck()
  path=found
 walk(dt)

func arrive():
 var body=who.body()
 body.position=spot.p
 heading=spot.turn
 body.rotation.y=heading
 there=true
 path=[]
 search=null
 pace=0.
 stood=0.
 around=false

func slow(dt): pace=move_toward(pace,0.,dt*4.)

# No way on foot. They stay where they are, and go somewhere else instead.
func stuck():
 if around:
  # Only company in the way. Wait for them to move, and slip past each other if nobody does.
  around=false
  stood=-1.5
  tries+=1
  if tries>2:
   tries=0
   ghost=3.
  return
 closed[spot.key]=g.elapsed+600.
 if not in_sight(here()) and not in_sight(spot.p): return arrive()
 spot={}
 look=0.

func crowd():
 var out=[g.pos]
 for o in others(): out.append(o.body().position)
 return out

# Somebody in the way, straight ahead
func blocked(way):
 for p in ([g.pos] if ghost>0. else crowd()):
  var to=Vector3(p.x-here().x,0,p.z-here().z)
  if absf(p.y-here().y)<1.2 and to.length()<who.girth+.5 and to.normalized().dot(way)>.4: return true
 return false

func walk(dt):
 var body=who.body()
 var to=path[0]-body.position
 to.y=0.
 while path.size()>1 and to.length()<.16:
  path.pop_front()
  to=path[0]-body.position
  to.y=0.
 var left=to.length()
 if path.size()==1 and left<.05: return arrive()
 var way=to/maxf(left,.001)
 if blocked(way):
  stood+=dt
  slow(dt)
  # Stand a moment, then look for a way round
  if stood>1.2:
   stood=0.
   around=true
   path=[]
  return
 stood=0.
 heading=lerp_angle(heading if walking() else body.rotation.y,atan2(way.x,way.z),1.-exp(-7.*dt))
 body.rotation.y=heading
 # She turns first and walks when she faces the way. The last step is a short one.
 var straight=maxf(0.,Vector3(sin(heading),0,cos(heading)).dot(way))
 var goal=who.walk_pace*clampf((straight-.4)*2.,0.,1.)
 if path.size()==1: goal=minf(goal,.3+left*1.8)
 pace=move_toward(pace,goal,dt*2.6)
 var p=body.position+way*minf(left,pace*dt)
 p.y=g.creatures.floor_at(p)
 # Steps and ramps without a jolt
 p.y=lerpf(body.position.y,p.y,1.-exp(-14.*dt)) if absf(p.y-body.position.y)<STEP else p.y
 body.position=p
