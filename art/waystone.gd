extends SceneTree
# Sculpts the Field Waystone after Gemini's concept A: two courses of fieldstone, bronze conduits
# running out from a lit seal, and three iron pylons leaning in with a flux crystal each.
# 1.9 m across, so it sits inside one 2 m foundation square.
# Run:  godot --headless --path . -s art/waystone.gd
enum {STONE,METAL,GLOW,CRYSTAL,LIGHT}
const NAMES=["Stone","Metal","Glow","Crystal","Light"]
const HALF=.9          # centre to the flat of the lower course; pylon feet reach .95
const STEP=.79         # the same for the upper course
const INNER=.655       # where its rim stones stop and the paving starts
const LOW=.085
const TOP=.185
const SEAL=.292
const BURIED=-.75      # stone carries on into the ground, for slopes
const SKIRT=-.1         # where the pad stops and that buried base takes over
const TILES=["8f8b86","857f79","978f86","7f7c7a","8c847a","989490"]
const RIM=["8a847d","7e7873","938a80","78746f","867d73"]
const MOSS="5d6540"
const IRON="3d3f43"
const PLATE="4c4e52"
const BRONZE="74492e"
const BOLT="6c6a66"
# Quarter turns of a half: which of the eight conduits do what. 0 faces the front.
var pylons=[2,4,7]
var straps=[0,1,5]
var parts=[]
var solids=[]
var rng=RandomNumberGenerator.new()

func _init():
 rng.seed=20
 parts=fresh()
 make()
 quit()

func make():
 courses()
 paving()
 seal()
 for k in 8:
  conduit(k)
  if k in pylons: pylon(turned(k))
 var above=parts
 parts=fresh()
 base()
 course(HALF,BURIED,LOW)
 course(STEP,LOW-.05,TOP)
 bake(title(),above,parts)

func title(): return "waystone"

static func fresh():
 return NAMES.map(func(i): return {"p":PackedVector3Array(),"n":PackedVector3Array(),"c":PackedColorArray(),"u":PackedVector2Array()})
static func turned(k): return Transform3D(Basis(out(k),Vector3.UP,out(k).cross(Vector3.UP)),Vector3.ZERO)
static func out(k): return Vector3(sin(k*PI/4.),0.,cos(k*PI/4.))
static func flat(a): return Vector2(sin(a),cos(a))
# Distance to the edge of an octagon at some angle, for a given centre to flat
static func edge(a,r):
 var off=fposmod(a+PI/8.,PI/4.)-PI/8.
 return r/cos(off)

# ---- faces ----
func face(s,pts,away,tone,wear=0.,uv=null):
 var n=Vector3.ZERO
 for i in range(1,pts.size()-1): n+=(pts[i+1]-pts[0]).cross(pts[i]-pts[0])
 if n.length_squared()<1e-14: return
 n=n.normalized()
 var turned=n.dot(away)<0.
 if turned: n=-n
 var u=Vector3.RIGHT if absf(n.y)>.6 else Vector3.UP.cross(n).normalized()
 var v=n.cross(u)
 var o=uv if uv!=null else Vector2.ZERO
 var c=Color(tone).srgb_to_linear()
 c.a=wear
 for i in range(1,pts.size()-1):
  for q in ([pts[0],pts[i+1],pts[i]] if turned else [pts[0],pts[i],pts[i+1]]):
   parts[s].p.append(q)
   parts[s].n.append(n)
   parts[s].c.append(c)
   parts[s].u.append(Vector2(q.dot(u),q.dot(v)).rotated(o.x)+o)

static func inset(poly,d):
 var res=[]
 for i in poly.size():
  var a=(poly[i]-poly[i-1]).normalized()
  var b=(poly[(i+1)%poly.size()]-poly[i]).normalized()
  var m=(a.orthogonal()+b.orthogonal())
  m=m.normalized()/maxf(.45,m.normalized().dot(a.orthogonal())) if m.length()>.01 else a.orthogonal()
  res.append(poly[i]-m*(d[i] if d is Array else d))
 return res

static func sun(poly,least=.0015):
 # Orthogonal points out of the polygon when it runs this way round
 var p=PackedVector2Array(poly)
 var area=0.
 for i in p.size(): area+=p[i-1].cross(p[i])
 if area<0.: p.reverse()
 var res=[]
 for q in p: if res.is_empty() or q.distance_to(res[-1])>least: res.append(q)
 if res.size()>2 and res[0].distance_to(res[-1])<least: res.pop_back()
 return res
static func outward(poly,least=.0015):
 var res=sun(poly,least)
 if res.size()<3: return []
 var mid=Vector2.ZERO
 for q in res: mid+=q/res.size()
 var a=(res[1]-res[0])
 if a.orthogonal().dot((res[0]+res[1])*.5-mid)<0.: res.reverse()
 return res

# A hewn stone: rough edge, broken arris in two bevels, a face that is not quite level
func stone(poly,low,high,tone,rough=.0035,arris=.012):
 poly=outward(poly,.016)
 if poly.size()<3: return
 var fine=[]
 for i in poly.size():
  var a=poly[i]
  var b=poly[(i+1)%poly.size()]
  var n=maxi(1,roundi(a.distance_to(b)/.062))
  for j in n:
   var q=a.lerp(b,float(j)/n+(rng.randf_range(-.2,.2)/n if j else 0.))
   fine.append(q-(b-a).normalized().orthogonal()*rng.randf_range(0.,rough*(1.8 if j else .4)))
 # Knock the corners off by different amounts
 var mid=Vector2.ZERO
 for q in fine: mid+=q/fine.size()
 var tint=Color(tone).lightened(rng.randf_range(0.,.05)).darkened(rng.randf_range(0.,.07)).to_html(false)
 var uv=Vector2(rng.randf()*9.,rng.randf()*9.)
 var lift=high+rng.randf_range(-.0035,.0025)
 var tilt=Vector2(rng.randf_range(-.012,.012),rng.randf_range(-.012,.012))
 var cut=[]
 for q in fine: cut.append(arris*rng.randf_range(.45,1.5))
 var one=inset(fine,cut)
 # Too narrow for that much of a bevel: ease it until the face closes
 for go in 6:
  if Geometry2D.triangulate_polygon(PackedVector2Array(one)).size()==(fine.size()-2)*3 and size(one)<size(fine): break
  cut=cut.map(func(c): return c*.62)
  one=inset(fine,cut)
 var half=[]
 for c in cut: half.append(c*.36)
 var two=inset(fine,half)
 var level=func(q,d): return Vector3(q.x,lift+tilt.dot(q-mid)-d,q.y)
 var n=fine.size()
 var tops=[]
 for i in n: tops.append(level.call(one[i],rng.randf_range(0.,.0022)))
 var ring=[]
 for i in n: ring.append(level.call(two[i],cut[i]*.34))
 var brow=[]
 for i in n: brow.append(level.call(fine[i],cut[i]*rng.randf_range(.95,1.25)))
 var foot=[]
 for q in fine: foot.append(Vector3(q.x,low,q.y))
 var belly=[]
 var deep=lift-low>.05
 for i in n:
  var push=(fine[i]-mid).normalized()*rng.randf_range(-.004,.003)
  belly.append(Vector3(fine[i].x+push.x,lerpf(low if low>-.1 else -.05,lift,rng.randf_range(.42,.6)),fine[i].y+push.y))
 for i in n:
  var j=(i+1)%n
  var side=(fine[j]-fine[i]).orthogonal()
  var away=Vector3(side.x,0.,side.y).normalized()
  face(STONE,[tops[i],tops[j],ring[j],ring[i]],away*.5+Vector3.UP,Color(tint).lightened(.09).to_html(false),0.,uv)
  face(STONE,[ring[i],ring[j],brow[j],brow[i]],away+Vector3.UP*.6,Color(tint).lightened(.04).to_html(false),0.,uv)
  if deep:
   for pair in [[brow[i],brow[j],belly[j]],[brow[i],belly[j],belly[i]],[belly[i],belly[j],foot[j]],[belly[i],foot[j],foot[i]]]: face(STONE,pair,away,Color(tint).darkened(.1).to_html(false),0.,uv)
  else: face(STONE,[brow[i],brow[j],foot[j],foot[i]],away,Color(tint).darkened(.2).to_html(false),0.,uv)
 var plan=PackedVector2Array(one)
 var idx=Geometry2D.triangulate_polygon(plan)
 if idx.is_empty(): print("OPEN STONE ",plan.size()," ",size(plan))
 for i in range(0,idx.size(),3): face(STONE,[tops[idx[i]],tops[idx[i+1]],tops[idx[i+2]]],Vector3.UP,tint,0.,uv)

# A cut or cast piece: a flat outline given depth, with its edges eased. far narrows the other end.
func plate(poly,depth,ease,pose,tone,wear=.3,s=METAL,far=1.):
 poly=outward(poly)
 var mid=Vector2.ZERO
 for q in poly: mid+=q/poly.size()
 var small=inset(poly,ease)
 var rings=[]
 for row in [[small,-.5*depth],[poly,-.5*depth+ease],[poly,.5*depth-ease],[small,.5*depth]]:
  var k=lerpf(1.,far,row[1]/depth+.5)
  rings.append(row[0].map(func(q): return pose*Vector3(mid.x+(q.x-mid.x)*k,mid.y+(q.y-mid.y)*k,row[1])))
 var n=poly.size()
 for i in n:
  var j=(i+1)%n
  var side=(poly[j]-poly[i]).orthogonal().normalized()
  var away=pose.basis*Vector3(side.x,side.y,0.)
  for r in 3:
   var tip=pose.basis.z*[-1.,0.,1.][r]
   face(s,[rings[r][i],rings[r][j],rings[r+1][j],rings[r+1][i]],away+tip,tone,1. if r!=1 else wear)
 var idx=Geometry2D.triangulate_polygon(PackedVector2Array(small))
 for i in range(0,idx.size(),3):
  face(s,[rings[0][idx[i]],rings[0][idx[i+1]],rings[0][idx[i+2]]],-pose.basis.z,tone,wear)
  face(s,[rings[3][idx[i]],rings[3][idx[i+1]],rings[3][idx[i+2]]],pose.basis.z,tone,wear)

static func ngon(n,r,turn=0.):
 var res=[]
 for i in n: res.append(Vector2.from_angle(TAU*i/n+turn)*r)
 return res
static func rect(w,h): return [Vector2(-w,-h)*.5,Vector2(w,-h)*.5,Vector2(w,h)*.5,Vector2(-w,h)*.5]
# A pose whose z runs along a line, with x kept as near sideways as it can be
static func along(at,way,side=Vector3.RIGHT):
 var z=way.normalized()
 var y=z.cross(side).normalized()
 return Transform3D(Basis(y.cross(z),y,z),at)
func bolt(at,way,r=.012,h=.012):
 var side=Vector3.RIGHT if absf(way.normalized().x)<.8 else Vector3.UP
 plate(ngon(10,r*1.45),h*.5,.0012,along(at+way.normalized()*h*.2,way,side),IRON,.4)
 plate(ngon(6,r),h,.002,along(at+way.normalized()*h*.75,way,side),BOLT,.7)

# ---- stone ----
func arc(a,b,r,octagon):
 var pts=[flat(a)*(edge(a,r) if octagon else r)]
 var steps=48
 for i in range(ceili(a/(TAU/steps)-.001),floori(b/(TAU/steps)+.001)+1):
  var t=i*TAU/steps
  if t<=a+.01 or t>=b-.01: continue
  if octagon and posmod(i,6)!=3: continue
  pts.append(flat(t)*(edge(t,r) if octagon else r))
 pts.append(flat(b)*(edge(b,r) if octagon else r))
 return pts

func ring(count,inner,outer,low,high,phase,gap):
 var joints=[]
 for i in count: joints.append((i+phase)*TAU/count+rng.randf_range(-.085,.085))
 for i in count:
  var a=joints[i]
  var b=joints[(i+1)%count]+(TAU if i==count-1 else 0.)
  var g=gap/outer
  var skew=rng.randf_range(-.02,.02)
  var rim=arc(a+g,b-g,outer-rng.randf_range(0.,.006),true)
  var back=arc(a+g+skew,b-g+skew,inner+.003,true)
  back.reverse()
  stone(rim+back,low,high+rng.randf_range(-.004,.003),RIM[rng.randi()%RIM.size()],.005,.017)

func bed(r,low,high):
 var pts=[]
 for i in 8: pts.append(flat((i+.5)*PI/4.)*r/cos(PI/8.))
 for i in 8:
  var a=pts[i]
  var b=pts[(i+1)%8]
  var m=(a+b)*.5
  face(STONE,[Vector3(a.x,high,a.y),Vector3(b.x,high,b.y),Vector3(b.x,low,b.y),Vector3(a.x,low,a.y)],Vector3(m.x,0,m.y),MOSS)
  # Small squares, so shade can gather in the joints
  for j in 8:
   for k in 3:
    var q=func(t,f): return a.lerp(b,t)*f
    var c=[q.call(j/8.,k/3.),q.call((j+1)/8.,k/3.),q.call((j+1)/8.,(k+1)/3.),q.call(j/8.,(k+1)/3.)]
    face(STONE,c.map(func(v): return Vector3(v.x,high,v.y)) if k else [c[0],c[2],c[3]].map(func(v): return Vector3(v.x,high,v.y)),Vector3.UP,MOSS)

func courses():
 bed(HALF-.022,SKIRT,LOW-.02)
 bed(STEP-.02,LOW-.03,TOP-.0095)
 ring(13,.69,HALF,SKIRT,LOW,.2,.0045)
 ring(12,INNER,STEP,LOW-.03,TOP,.62,.0045)

# Seen only where the ground falls away: more courses, with the iron and bronze carried down.
# A mesh of its own, so the catalog can leave it out.
func base():
 bed(HALF-.022,BURIED,SKIRT+.01)
 ring(12,.74,HALF-.003,-.31,-.105,.55,.0045)
 ring(13,.74,HALF-.001,-.53,-.315,.1,.0045)
 ring(12,.74,HALF-.004,BURIED,-.535,.7,.0045)
 for k in pylons: plate([Vector2(.838,BURIED),Vector2(.949,BURIED),Vector2(.949,SKIRT+.01),Vector2(.838,SKIRT+.01)],.168,.007,turned(k),IRON,.25)
 for k in straps:
  for z in [-.0315,.0315]: plate([Vector2(HALF-.001,BURIED),Vector2(HALF+.0145,BURIED),Vector2(HALF+.0145,SKIRT+.01),Vector2(HALF-.001,SKIRT+.01)],.033,.003,turned(k)*Transform3D(Basis.IDENTITY,Vector3(0,0,z)),BRONZE,.4)
  plate([Vector2(HALF-.001,BURIED),Vector2(HALF+.006,BURIED),Vector2(HALF+.006,SKIRT+.01),Vector2(HALF-.001,SKIRT+.01)],.034,.001,turned(k),"3a2a20",.1)

# The run of each conduit, out from the seal. Those to a pylon go straight, the rest jog.
func path(k):
 var line=[Vector2(SEAL+.004,0.),Vector2(.62,0.)]
 if k not in pylons:
  var s={0:-1.,1:1.,2:-1.,3:1.,4:1.,5:-1.,6:-1.,7:1.}[k]
  var w=.042*s
  line=[Vector2(SEAL+.004,-w*.5),Vector2(.385,-w*.5),Vector2(.432,w*.75),Vector2(.505,w*.75),Vector2(.545,0.),Vector2(.655,0.)]
 var o=out(k)
 var side=o.cross(Vector3.UP)
 return line.map(func(q): return Vector2(o.x*q.x+side.x*q.y,o.z*q.x+side.z*q.y))
func swath(k,w):
 return Geometry2D.offset_polyline(PackedVector2Array(path(k)),w,Geometry2D.JOIN_MITER,Geometry2D.END_BUTT)[0]

func paving():
 for k in 8:
  var a=k*PI/4.
  var inner=arc(a,a+PI/4.,SEAL+.021,false)
  inner.reverse()
  var region=PackedVector2Array(arc(a,a+PI/4.,INNER-.004,true)+inner)
  for side in [k,(k+1)%8]: region=biggest(Geometry2D.clip_polygons(region,swath(side,.0375)))
  var seeds=[]
  for spot in [[.395,.29],[.41,.72],[.545,.18],[.575,.52],[.55,.83]]:
   seeds.append(flat(a+PI/4.*(spot[1]+rng.randf_range(-.09,.09)))*(spot[0]+rng.randf_range(-.028,.028)))
  for i in seeds.size():
   var cell=region
   for j in seeds.size():
    if i==j or cell.is_empty(): continue
    var m=(seeds[i]+seeds[j])*.5
    var way=(seeds[i]-seeds[j]).normalized()
    var t=way.orthogonal()
    cell=biggest(Geometry2D.intersect_polygons(cell,PackedVector2Array([m-t*3.,m+t*3.,m+t*3.+way*3.,m-t*3.+way*3.])))
   for q in Geometry2D.offset_polygon(cell,-.0095,Geometry2D.JOIN_MITER): for r in Geometry2D.offset_polygon(q,.006,Geometry2D.JOIN_MITER):
    if size(r)>.0009: stone(r,TOP-.04,TOP+rng.randf_range(-.005,.002),TILES[rng.randi()%TILES.size()],.003,.009)

static func size(p):
 var s=0.
 for i in p.size(): s+=p[i-1].cross(p[i])
 return absf(s)*.5
static func biggest(list):
 var best=PackedVector2Array()
 for p in list: if best.is_empty() or size(p)>size(best): best=p
 return best

# ---- the seal in the middle ----
func ribbon(pts,w,y,closed=false):
 var n=pts.size()
 for i in (n if closed else n-1):
  var a=pts[i]
  var b=pts[(i+1)%n]
  var s=(b-a).normalized().orthogonal()*w*.5
  face(GLOW,[Vector3(a.x+s.x,y,a.y+s.y),Vector3(b.x+s.x,y,b.y+s.y),Vector3(b.x-s.x,y,b.y-s.y),Vector3(a.x-s.x,y,a.y-s.y)],Vector3.UP,"ffffff")
func hoop(r0,r1,y,n=64,s=GLOW,tone="ffffff"):
 for i in n:
  var a=flat(TAU*i/n)
  var b=flat(TAU*(i+1)/n)
  face(s,[Vector3(a.x*r0,y,a.y*r0),Vector3(b.x*r0,y,b.y*r0),Vector3(b.x*r1,y,b.y*r1),Vector3(a.x*r1,y,a.y*r1)],Vector3.UP,tone)

func seal():
 var high=TOP+.007
 # One slab, cracked across twice
 var disc=PackedVector2Array(ngon(40,SEAL-.013))
 var left=[disc]
 for crack in [[.35,.055],[2.2,-.075]]:
  var next=[]
  var way=Vector2.from_angle(crack[0])
  for q in left:
   for side in [1.,-1.]:
    var t=way.orthogonal()*side
    var m=way.orthogonal()*crack[1]
    for r in Geometry2D.intersect_polygons(q,PackedVector2Array([m-way*2.+t*.0011,m+way*2.+t*.0011,m+way*2.+t*2.,m-way*2.+t*2.])): next.append(r)
  left=next
 for q in left: if size(q)>.0004: stone(q,TOP-.03,high,"8d8882",.0006,.004)
 # The lit channel round it
 hoop(SEAL-.013,SEAL+.02,TOP-.012,64,METAL,"2f3234")
 hoop(SEAL-.0125,SEAL-.0015,TOP-.0035,64)
 var y=high+.0042
 hoop(.234,.2415,y)
 hoop(.134,.1405,y,56)
 hoop(.092,.0975,y,40)
 var tri=[]
 for i in 3: tri.append(flat(TAU*i/3.+.55)*.2335)
 for i in 3:
  ribbon([tri[i],tri[(i+1)%3]],.006,y)
  var a=TAU*i/3.+.55
  ribbon([flat(a)*.24,flat(a)*(SEAL-.013)],.0065,y)
  ribbon([flat(a+PI/3.)*.24,flat(a+PI/3.)*(SEAL-.013)],.0065,y)
  # Small lit points where the lines meet the ring
  var at=tri[i]
  face(GLOW,ngon(8,.0095).map(func(q): return Vector3(at.x+q.x,y+.0004,at.y+q.y)),Vector3.UP,"ffffff")

# ---- bronze ----
func strip(k,wide,narrow,low,high,tone,s,wear):
 # Two rails, or one lit bar when narrow is nothing
 var line=path(k)
 for side in ([1.,-1.] if narrow>0. else [0.]):
  var a=[]
  var b=[]
  for i in line.size():
   var before=(line[i]-line[maxi(0,i-1)]).normalized()
   var after=(line[mini(line.size()-1,i+1)]-line[i]).normalized()
   var m=(before+after).normalized().orthogonal()
   var d=(before if before!=Vector2.ZERO else after)
   var mitre=1./maxf(.4,m.dot(d.orthogonal()))
   a.append(line[i]+m*mitre*(side*wide if side else wide))
   b.append(line[i]+m*mitre*(side*narrow if side else -wide))
  for i in line.size()-1:
   var v=func(q,y): return Vector3(q.x,y,q.y)
   face(s,[v.call(a[i],high),v.call(a[i+1],high),v.call(b[i+1],high),v.call(b[i],high)],Vector3.UP,tone,wear)
   if s==GLOW: continue
   for pair in [[a,b],[b,a]]:
    var way=pair[0][i]-pair[1][i]
    face(s,[v.call(pair[0][i],high),v.call(pair[0][i+1],high),v.call(pair[0][i+1],low),v.call(pair[0][i],low)],Vector3(way.x,0,way.y),tone,.8)

func conduit(k):
 strip(k,.036,.0175,TOP-.03,TOP+.007,BRONZE,METAL,.35)
 strip(k,.0195,0.,0.,TOP-.006,"24282b",METAL,.1)
 strip(k,.0085,0.,0.,TOP-.0022,"ffffff",GLOW,0.)
 var pose=Transform3D(Basis(out(k),Vector3.UP,out(k).cross(Vector3.UP)),Vector3.ZERO)
 if k in pylons: return
 # Bronze carries on across the rim stones, and over both courses where it is strapped down
 var over=k in straps
 for side in [-1.,1.]:
  var z=side*.0315
  var bar=func(x0,x1,y0,y1): plate([Vector2(x0,y0),Vector2(x1,y0),Vector2(x1,y1),Vector2(x0,y1)],.033,.003,pose*Transform3D(Basis.IDENTITY,Vector3(0,0,z)),BRONZE,.4)
  bar.call(.648,STEP+.014 if over else .772,TOP-.004,TOP+.0125)
  if not over: continue
  bar.call(STEP-.001,STEP+.014,LOW-.004,TOP+.007)
  bar.call(STEP+.002,HALF+.0145,LOW-.004,LOW+.0125)
  bar.call(HALF-.001,HALF+.0145,SKIRT,LOW+.007)
  for spot in [Vector3(.725,TOP+.0125,z),Vector3(.862,LOW+.0125,z)]: bolt(pose*spot,Vector3.UP,.0078,.008)
  for spot in [Vector3(STEP+.014,.134,z),Vector3(HALF+.0145,.036,z)]: bolt(pose*spot,pose.basis.x,.0078,.008)
 # A clamp across the pair
 plate(rect(.05,.112),.011,.0025,pose*Transform3D(Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN),Vector3(.668,TOP+.0155,0)),BRONZE,.45)
 for z in [-.043,.043]: bolt(pose*Vector3(.668,TOP+.021,z),Vector3.UP,.0062,.006)
 # Between the straps, a dark tongue down each step
 if over:
  plate([Vector2(.69,TOP-.004),Vector2(STEP+.006,TOP-.004),Vector2(STEP+.006,TOP+.004),Vector2(.69,TOP+.004)],.034,.001,pose,"3a2a20",.1)
  plate([Vector2(STEP-.001,LOW-.004),Vector2(STEP+.006,LOW-.004),Vector2(STEP+.006,TOP+.002),Vector2(STEP-.001,TOP+.002)],.034,.001,pose,"3a2a20",.1)
  plate([Vector2(STEP+.002,LOW-.004),Vector2(HALF+.006,LOW-.004),Vector2(HALF+.006,LOW+.004),Vector2(STEP+.002,LOW+.004)],.034,.001,pose,"3a2a20",.1)
  plate([Vector2(HALF-.001,SKIRT),Vector2(HALF+.006,SKIRT),Vector2(HALF+.006,LOW+.002),Vector2(HALF-.001,LOW+.002)],.034,.001,pose,"3a2a20",.1)

# ---- iron ----
# x runs out from the middle, y up, z sideways
func pylon(pose):
 var lean=Vector3(-.31,1.,0.).normalized()
 var foot=Vector3(.785,TOP,0.)
 var up=func(h): return foot+lean*(h/lean.y)
 var on=func(profile,z,depth,ease,tone,wear=.3): plate(profile.map(func(q): return Vector2(q[0],q[1])),depth,ease,pose*Transform3D(Basis.IDENTITY,Vector3(0,0,z)),tone,wear)
 # Sole plate on the rim, bolted at the corners
 var from=parts[METAL].p.size()
 on.call([[.6,TOP-.006],[.845,TOP-.006],[.845,TOP+.018],[.6,TOP+.018]],0.,.25,.004,IRON)
 for z in [-.104,.104]: for x in [.62,.735]: bolt(pose*Vector3(x,TOP+.018,z),Vector3.UP,.0105,.013)
 from=hull(METAL,from)
 # Housing: two cheeks with a narrower core between, so the sides have depth
 on.call([[.664,.2],[.872,.2],[.826,.3],[.79,.412],[.664,.412],[.65,.33]],0.,.118,.006,IRON)
 for z in [-.066,.066]:
  on.call([[.676,.2],[.868,.2],[.835,.268],[.8,.372],[.672,.372],[.69,.29]],z,.03,.005,PLATE,.25)
 # Gusset and pin on each cheek
 for m in [-1.,1.]:
  on.call([[.622,.2],[.79,.2],[.782,.252],[.744,.315],[.7,.315],[.632,.228]],m*.0915,.017,.0035,PLATE,.45)
  bolt(pose*Vector3(.7215,.268,m*.1),pose.basis.z*m,.0175,.018)
  bolt(pose*Vector3(.655,.213,m*.1),pose.basis.z*m,.007,.008)
  bolt(pose*Vector3(.765,.213,m*.1),pose.basis.z*m,.007,.008)
 from=hull(METAL,from)
 # The great leg down the outside, in three overlapping lengths
 on.call([[.838,SKIRT],[.949,SKIRT],[.949,.03],[.925,.13],[.862,.232],[.815,.232],[.835,.1]],0.,.168,.007,IRON,.25)
 on.call([[.842,.11],[.93,.11],[.913,.205],[.868,.336],[.812,.336],[.82,.2]],0.,.132,.007,PLATE,.25)
 on.call([[.8,.3],[.872,.3],[.848,.40],[.822,.492],[.775,.492],[.782,.40]],0.,.108,.007,IRON,.3)
 # Shoes either side of it
 for z in [-.094,.094]: on.call([[.79,TOP-.02],[.905,LOW-.01],[.905,LOW+.055],[.862,.262],[.822,.262],[.79,.21]],z,.034,.005,IRON,.3)
 from=hull(METAL,from)
 # Collar, square to the crystal
 var axis=pose.basis*lean
 var side=pose.basis.z
 var seat=along(pose*up.call(.262),axis,side)
 plate(ngon(8,.094,PI/8.),.062,.006,seat,PLATE,.4)
 plate(ngon(8,.081,PI/8.),.11,.005,seat,IRON,.2)
 plate(ngon(8,.076,PI/8.),.03,.004,seat.translated(axis*.05),IRON,.2)
 for i in 4:
  var way=(seat.basis*Vector3(cos(i*PI/2.),sin(i*PI/2.),0.)).normalized()
  bolt(seat.origin+way*.085,way,.0135,.013)
 # Four claws. The outer one is the heavy block you see behind the crystal.
 for i in 4:
  var t=i*PI/2.+PI/4.
  var way=(seat.basis*Vector3(cos(t),sin(t),0.)).normalized()
  var outer=way.dot(pose.basis.x)>0.
  var tall=.112 if outer else .078
  var wide=.052 if outer else .038
  var grip=Basis(axis.cross(way),axis,axis.cross(way).cross(axis))
  var root=seat.origin+axis*.022+way*.0835
  plate([Vector2(-wide*.5,0),Vector2(wide*.5,0),Vector2(wide*.5,tall*.66),Vector2(wide*.3,tall),Vector2(-wide*.3,tall),Vector2(-wide*.5,tall*.66)],.023,.004,Transform3D(grip*Basis(Vector3.RIGHT,-.1),root),IRON,.4)
 hull(METAL,from)
 from=parts[CRYSTAL].p.size()
 gem(seat.origin+axis*.02,axis,side,.079,.205,.135,Vector2(.3,-.22))
 hull(CRYSTAL,from)

# Collision: one convex solid round everything made since a mark
func hull(s,from):
 solids.append(shell(parts[s].p.slice(from)))
 return parts[s].p.size()
static func shell(points):
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=points
 var m=ArrayMesh.new()
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 return m.create_convex_shape(true,false)
# The two courses stay smooth on top, so joints never catch a boot
func course(r,low,high):
 var box=PackedVector3Array()
 for i in 8:
  var q=flat((i+.5)*PI/4.)*r/cos(PI/8.)
  for y in [low,high]: box.append(Vector3(q.x,y,q.y))
 var s=ConvexPolygonShape3D.new()
 s.points=box
 solids.append(s)

# Seven uneven faces, a broken shoulder, then a second steeper cut to a point off centre
func gem(at,axis,side,r,shaft,tip,off):
 var pose=along(at,axis,side)
 var n=7
 var rows=[[],[],[]]
 for i in n:
  var a=TAU*i/n+.26+rng.randf_range(-.17,.17)
  var k=rng.randf_range(.84,1.06)
  rows[0].append(pose*Vector3(cos(a)*r*k*.84,sin(a)*r*k*.84,-.02))
  rows[1].append(pose*Vector3(cos(a)*r*k,sin(a)*r*k,shaft+r*rng.randf_range(-.6,.35)))
  a+=rng.randf_range(-.12,.12)
  k*=rng.randf_range(.46,.62)
  rows[2].append(pose*Vector3(cos(a)*r*k+off.x*r*.4,sin(a)*r*k+off.y*r*.4,shaft+tip*rng.randf_range(.46,.66)))
 var top=pose*Vector3(off.x*r,off.y*r,shaft+tip)
 for i in n:
  var j=(i+1)%n
  var away=(rows[0][i]+rows[0][j]+rows[1][i]+rows[1][j])*.25-at
  away-=axis*away.dot(axis)
  var cuts=[[rows[0][i],rows[0][j],rows[1][j],rows[1][i]],[rows[2][i],rows[2][j],top]]
  if i%2: cuts+=[[rows[1][i],rows[1][j],rows[2][j]],[rows[1][i],rows[2][j],rows[2][i]]]
  else: cuts+=[[rows[1][i],rows[1][j],rows[2][i]],[rows[1][j],rows[2][j],rows[2][i]]]
  for f in cuts:
   var mid=Vector3.ZERO
   for q in f: mid+=q/f.size()
   var small=f.map(func(q): return q.lerp(mid,minf(.3,.0036/maxf(.0036,q.distance_to(mid)))))
   # Red says how far up the crystal, green how near the middle of its face, alpha marks an edge
   var shade=func(q): return clampf((q-at).dot(axis)/(shaft+tip),0.,1.)
   for t in f.size():
    var u=(t+1)%f.size()
    gemface([mid,small[t],small[u]],away+axis*.3,0.,shade,mid)
    gemface([f[t],f[u],small[u],small[t]],away+axis*.3,1.,shade,mid)
func gemface(pts,away,rim,shade,mid):
 var from=parts[CRYSTAL].p.size()
 face(CRYSTAL,pts,away,"ffffff",rim)
 for i in range(from,parts[CRYSTAL].p.size()):
  var q=parts[CRYSTAL].p[i]
  parts[CRYSTAL].c[i]=Color(shade.call(q),1. if q.is_equal_approx(mid) else 0.,0.,rim)

# ---- shade and save ----
func bake(title,above,below):
 var solid=PackedVector3Array()
 for set in [above,below]: for s in [STONE,METAL]: solid.append_array(set[s].p)
 var body=TriangleMesh.new()
 body.create_from_faces(solid)
 var rays=[]
 for i in 28:
  var y=1.-(i+.5)/28.
  rays.append(Vector3(cos(i*2.39996)*sqrt(1.-y*y),y,sin(i*2.39996)*sqrt(1.-y*y)))
 for set in [above,below]: for s in [STONE,METAL]:
  var seen={}
  var d=set[s]
  for i in d.p.size():
   var key=[d.p[i].snapped(Vector3.ONE*.001),d.n[i].snapped(Vector3.ONE*.05)]
   if not seen.has(key):
    var n=d.n[i]
    var x=(Vector3.RIGHT if absf(n.x)<.8 else Vector3.UP).cross(n).normalized()
    var turn=Basis(x,n,x.cross(n))
    var open=0.
    for r in rays:
     var way=turn*r
     var hit=body.intersect_ray(d.p[i]+n*.0025,way)
     open+=r.y*(1. if hit.is_empty() else smoothstep(0.,.3,hit.position.distance_to(d.p[i])))
    seen[key]=clampf(open/14.,0.,1.)
   var k=lerpf(.4,1.,pow(seen[key],1.1))
   d.c[i]=Color(d.c[i].r*k,d.c[i].g*k,d.c[i].b*k,d.c[i].a*k)
 var mesh=build(above)
 mesh.set_meta("base",build(below))
 mesh.set_meta("solids",solids)
 print("BAKED ",title," ",ResourceSaver.save(mesh,"res://models/"+title+".res",ResourceSaver.FLAG_COMPRESS)," box ",mesh.get_aabb()," triangles ",above.map(func(d): return d.p.size()/3)," base ",below.map(func(d): return d.p.size()/3)," solids ",solids.size())

func build(set):
 var im=ImporterMesh.new()
 for s in NAMES.size():
  if set[s].p.is_empty(): continue
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in set[s].p.size():
   st.set_normal(set[s].n[i])
   st.set_color(set[s].c[i])
   st.set_uv(set[s].u[i])
   st.add_vertex(set[s].p[i])
  st.index()
  im.add_surface(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays(),[],{},null,NAMES[s])
 im.generate_lods(60.,25.,[])
 return im.get_mesh()
