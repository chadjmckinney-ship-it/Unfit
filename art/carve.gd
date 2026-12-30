extends SceneTree
# Carving tools that bake a piece into one mesh: a texture layer per surface, vertex colour for
# tone, vertex alpha for how open each spot is, and UV2 for the layer and the firelight on it.
# kitchen.gd uses them. Other building sets can too.
const Bake=preload("res://surface_collision.gd")
# Texture layer, metres a tile covers, tone
var skins={}
var parts={}
var part="main"
var pose=Transform3D.IDENTITY
var rng=RandomNumberGenerator.new()
var grain=FastNoiseLite.new()
var layer=0
var tile=1.
var tone=Color.WHITE
var glow=0.
var shift=Vector2.ZERO
var solid=true
var see=false
# Plain boxes for collision, by part. A piece that lays none is as solid as its faces.
var hard={}
# Layers whose faces are never cut finer than this
var coarse={}
# Planes that trim whatever is made next: normal and distance, in the space it is made in
var knives=[]

# Places where a face that looks buried still shows, through a gap or once something is moved
var spare=[]
func spared(at): return spare.any(func(box): return box.has_point(at))

func start(name):
 parts={}
 hard={}
 knives=[]
 part="main"
 pose=Transform3D.IDENTITY
 rng.seed=hash(name)
 grain.frequency=1.
 grain.fractal_octaves=3

func use(key):
 var s=skins[key]
 layer=s[0]
 tile=s[1]
 tone=s[2]
 glow=s[3] if s.size()>3 else 0.
 see=key in ["glass","juice"]
 shift=Vector2(rng.randf(),rng.randf())*3.

func bin():
 var name=part+("/glass" if see else "")
 if not parts.has(name): parts[name]={"p":PackedVector3Array(),"n":PackedVector3Array(),"u":PackedVector2Array(),"c":PackedColorArray(),"l":PackedInt32Array(),"g":PackedFloat32Array(),"s":PackedByteArray(),"w":PackedFloat32Array()}
 return parts[name]

# c is a tone and w a wear for each corner
func tri(p,n,uv,c=null,w=null):
 if not knives.is_empty():
  var poly=range(3).map(func(i): return [p[i],n[i],uv[i],c[i] if c else 1.,w[i] if w else 0.])
  for k in knives: poly=trim(poly,k)
  for i in range(1,poly.size()-1): put([poly[0],poly[i],poly[i+1]])
  return
 put(range(3).map(func(i): return [p[i],n[i],uv[i],c[i] if c else 1.,w[i] if w else 0.]))

static func trim(poly,k):
 var out=[]
 for i in poly.size():
  var a=poly[i]
  var b=poly[(i+1)%poly.size()]
  var da=k.distance_to(a[0])
  var db=k.distance_to(b[0])
  if da>=0.: out.append(a)
  if (da>=0.)!=(db>=0.):
   var t=da/(da-db)
   out.append([a[0].lerp(b[0],t),a[1].lerp(b[1],t).normalized(),a[2].lerp(b[2],t),lerpf(a[3],b[3],t),lerpf(a[4],b[4],t)])
 return out

func put(v):
 var d=bin()
 var p=[v[0][0],v[1][0],v[2][0]]
 var n=[v[0][1],v[1][1],v[2][1]]
 var order=[0,1,2] if (p[2]-p[0]).cross(p[1]-p[0]).dot(n[0]+n[1]+n[2])>=0. else [0,2,1]
 for i in order:
  d.p.append(pose*p[i])
  d.n.append((pose.basis*n[i]).normalized())
  d.u.append(v[i][2]/tile+shift)
  d.c.append(tone*v[i][3])
  d.w.append(v[i][4])
 d.l.append(layer)
 d.g.append(glow)
 d.s.append(1 if solid else 0)

func quad(p,n,uv,c=null,w=null):
 for k in [[0,1,2],[0,2,3]]: tri([p[k[0]],p[k[1]],p[k[2]]],[n[k[0]],n[k[1]],n[k[2]]],[uv[k[0]],uv[k[1]],uv[k[2]]],[c[k[0]],c[k[1]],c[k[2]]] if c else null,[w[k[0]],w[k[1]],w[k[2]]] if w else null)

# A plain box the player bumps into, in place of the carved faces
func fence(center,size,turn_by=Basis.IDENTITY):
 if not hard.has(part): hard[part]=PackedVector3Array()
 for axis in 3:
  var u=Vector3.ZERO
  var v=Vector3.ZERO
  u[(axis+1)%3]=size[(axis+1)%3]*.5
  v[(axis+2)%3]=size[(axis+2)%3]*.5
  for side in [-1.,1.]:
   var o=Vector3.ZERO
   o[axis]=size[axis]*.5*side
   var poly=[o-u-v,o+u-v,o+u+v,o-u+v].map(func(q): return [center+turn_by*q,Vector3.UP,Vector2.ZERO,0.,0.])
   for k in knives: poly=trim(poly,k)
   for i in range(1,poly.size()-1):
    for q in [poly[0],poly[i],poly[i+1]]: hard[part].append(pose*q[0])

# A flat sheet. The texture runs up from a to d.
func panel(key,a,b,c,d,out):
 use(key)
 var n=(c-a).cross(b-d).normalized()
 if n.dot(out)<0.: n=-n
 var up=((d-a)+(c-b)).normalized()
 var side=up.cross(n).normalized()
 quad([a,b,c,d],[n,n,n,n],[a,b,c,d].map(func(q): return Vector2((q-a).dot(side),-(q-a).dot(up))))

static func upright(axis):
 var y=axis.normalized()
 var x=y.cross(Vector3.BACK if absf(y.z)<.8 else Vector3.RIGHT).normalized()
 return Basis(x,y,x.cross(y))

# Squared stock with eased, rubbed edges. The grain follows its longest side.
func board(key,center,size,bevel=.007,turn_by=Basis.IDENTITY,rub=1.3):
 use(key)
 var half=size*.5
 var r=minf(bevel,half[half.min_axis_index()]*.85)
 var core=half-Vector3.ONE*r
 var along=size.max_axis_index()
 for axis in 3:
  var u=(axis+1)%3
  var v=(axis+2)%3
  if along==u or (along==axis and size[u]>size[v]):
   var swap=u
   u=v
   v=swap
  for side in [-1.,1.]:
   var pts=[]
   var nn=[]
   var uv=[]
   var cc=[]
   for i in 16:
    var p=Vector3.ZERO
    p[axis]=half[axis]*side
    p[u]=[-half[u],-core[u],core[u],half[u]][i%4]
    p[v]=[-half[v],-core[v],core[v],half[v]][i/4]
    var base=p.clamp(-core,core)
    var n=(p-base).normalized()
    pts.append(center+turn_by*(base+n*r))
    nn.append(turn_by*n)
    uv.append(Vector2(p[u],p[v]))
    cc.append(1. if n[n.abs().max_axis_index()]>.99 else rub)
   for y in 3:
    for x in 3:
     var k=y*4+x
     var ring=[k,k+1,k+5,k+4]
     quad(ring.map(func(j): return pts[j]),ring.map(func(j): return nn[j]),ring.map(func(j): return uv[j]),ring.map(func(j): return cc[j]))

# A squared bar from a to b. side is the way its thickness faces.
func strut(key,a,b,w,t,side=Vector3.BACK,bevel=.006):
 var y=(b-a).normalized()
 var z=(side-y*side.dot(y)).normalized()
 board(key,(a+b)*.5,Vector3(w,a.distance_to(b),t),bevel,Basis(y.cross(z),y,z))

# A turned part. The profile is radius and height, drawn up the outside and down the inside.
func turn(key,line,at=Vector3.ZERO,axis=Vector3.UP,n=24,squash=Vector3.ONE,rub=1.,even=false):
 use(key)
 var frame=upright(axis)
 var faces=[]
 var run=[0.]
 for i in line.size()-1:
  var d=line[i+1]-line[i]
  faces.append(Vector2(d.y,-d.x).normalized())
  run.append(run[i]+d.length())
 for i in faces.size():
  var ends=[faces[i],faces[i]]
  if i>0 and faces[i].dot(faces[i-1])>.6: ends[0]=(faces[i]+faces[i-1]).normalized()
  if i<faces.size()-1 and faces[i].dot(faces[i+1])>.6: ends[1]=(faces[i]+faces[i+1]).normalized()
  # Even keeps the texture lined up from ring to ring where the shape swells and narrows
  var wide=maxf(line[i].x,line[i+1].x) if not even else line.map(func(q): return q.x).max()
  for k in n:
   var p=[]
   var nn=[]
   var uv=[]
   for c in [[k,0],[k+1,0],[k+1,1],[k,1]]:
    var a=TAU*c[0]/n
    var q=line[i+c[1]]
    var out=Vector3(cos(a),0,sin(a))
    p.append(at+frame*((out*q.x+Vector3.UP*q.y)*squash))
    nn.append((frame*((out*ends[c[1]].x+Vector3.UP*ends[c[1]].y)/squash)).normalized())
    # Flat discs take the texture straight down, walls take it wrapped round
    uv.append(Vector2(out.x,out.z)*q.x if absf(faces[i].y)>.8 and not even else Vector2(a*wide,-run[i+c[1]]))
   if line[i].x>.0001: tri([p[0],p[1],p[2]],[nn[0],nn[1],nn[2]],[uv[0],uv[1],uv[2]])
   if line[i+1].x>.0001: tri([p[0],p[2],p[3]],[nn[0],nn[2],nn[3]],[uv[0],uv[2],uv[3]])

# A grid of points, wrapped round when closed. smooth averages the faces that meet.
func skin(key,rows,closed=false,smooth=true,out_from=null,map=null):
 use(key)
 var h=rows.size()
 var w=rows[0].size()
 var cols=w if closed else w-1
 var flat=[]
 var facing=0.
 for j in h-1:
  var line=[]
  for i in cols:
   var a=rows[j][i]
   var b=rows[j][(i+1)%w]
   var c=rows[j+1][(i+1)%w]
   var d=rows[j+1][i]
   var n=(c-a).cross(b-d).normalized()
   if out_from!=null: facing+=(c-a).cross(b-d).dot((a+c)*.5-out_from)
   line.append(n)
  flat.append(line)
 # Every face turns the same way round, ledges included
 if facing<0.:
  for line in flat:
   for i in line.size(): line[i]=-line[i]
 var girth=[0.]
 for i in w: girth.append(girth[i]+rows[0][i].distance_to(rows[0][(i+1)%w]))
 for j in h-1:
  for i in cols:
   var p=[]
   var nn=[]
   var uv=[]
   for c in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
    p.append(rows[c[1]][c[0]%w])
    uv.append(map.call(p[-1]) if map!=null else Vector2(girth[c[0]],-rows[0][c[0]%w].distance_to(rows[c[1]][c[0]%w])))
    if not smooth:
     nn.append(flat[j][i])
     continue
    var sum=Vector3.ZERO
    for dj in [-1,0]:
     for di in [-1,0]:
      var y=c[1]+dj
      var x=c[0]+di
      if closed: x=posmod(x,cols)
      if y<0 or y>=h-1 or x<0 or x>=cols: continue
      if flat[y][x].dot(flat[j][i])>.35: sum+=flat[y][x]
    nn.append(sum.normalized())
   quad(p,nn,uv)

# A bent rod or pipe through the points. r is one radius, or one for each point.
func tube(key,pts,r,n=10,closed=false):
 use(key)
 var count=pts.size()
 var rings=[]
 var side=Vector3.ZERO
 var run=0.
 for i in (count+1 if closed else count):
  var j=i%count
  var before=pts[(j-1+count)%count] if closed or j>0 else pts[j]
  var after=pts[(j+1)%count] if closed or j<count-1 else pts[j]
  var way=(after-before).normalized()
  if side==Vector3.ZERO: side=upright(way).x
  side=(side-way*side.dot(way)).normalized()
  var up=way.cross(side)
  if i>0: run+=pts[j].distance_to(pts[(j-1+count)%count])
  var ring=[]
  var radius=r[j] if r is Array else r
  for k in n+1:
   var a=TAU*k/n
   var out=side*cos(a)+up*sin(a)
   ring.append([pts[j]+out*radius,out,Vector2(a*radius,run)])
  rings.append(ring)
 if closed: rings[count]=rings[0].map(func(q): return [q[0],q[1],Vector2(q[2].x,run)])
 for i in rings.size()-1:
  var a=rings[i]
  var b=rings[i+1]
  for k in n: quad([a[k][0],a[k+1][0],b[k+1][0],b[k][0]],[a[k][1],a[k+1][1],b[k+1][1],b[k][1]],[a[k][2],a[k+1][2],b[k+1][2],b[k][2]])
 if closed: return
 for i in [0,count-1]:
  var way=(pts[0]-pts[1]).normalized() if i==0 else (pts[i]-pts[i-1]).normalized()
  var c=pts[i]+way*(r[i] if r is Array else r)*.35
  for k in n: tri([c,rings[i][k][0],rings[i][k+1][0]],[way,(way+rings[i][k][1]).normalized(),(way+rings[i][k+1][1]).normalized()],[rings[i][k][2]]+[rings[i][k][2],rings[i][k+1][2]])

func curve(pts,steps=5):
 var out=[]
 for i in pts.size()-1:
  for k in steps: out.append(pts[i].cubic_interpolate(pts[i+1],pts[maxi(i-1,0)],pts[mini(i+2,pts.size()-1)],float(k)/steps))
 out.append(pts[-1])
 return out

func hoop(key,at,axis,radius,r,n=36,m=10):
 var frame=upright(axis)
 tube(key,range(n).map(func(i): return at+frame*Vector3(cos(TAU*i/n)*radius,0,sin(TAU*i/n)*radius)),r,m,true)

func rivet(at,out,r=.0125,key="rivet"):
 solid=false
 turn(key,[Vector2(r*1.28,-.002),Vector2(r*1.25,.0016),Vector2(r,.002),Vector2(r*.92,r*.36),Vector2(r*.68,r*.64),Vector2(r*.36,r*.8),Vector2(0,r*.85)],at,out,11)
 solid=true

func rivets(a,b,count,out,r=.0125,key="rivet"):
 for i in count: rivet(a.lerp(b,i/maxf(1.,count-1.)),out,r,key)

static func turning(o):
 var s=0.
 for i in o.size(): s+=o[i].cross(o[(i+1)%o.size()])
 return s

# A convex outline given thickness along Z, with an eased front edge
func plate(key,outline,z0,z1,ease=.004):
 use(key)
 var mid=Vector2.ZERO
 for q in outline: mid+=q/outline.size()
 var inner=outline.map(func(q): return q-(q-mid).normalized()*ease*1.3)
 var ring=[[outline,z0],[outline,z1-ease],[inner,z1]]
 var way=signf(turning(outline))
 for i in outline.size():
  var j=(i+1)%outline.size()
  var d=outline[j]-outline[i]
  var side=Vector3(d.y,-d.x,0.).normalized()*way
  var lift=(side+Vector3.BACK).normalized()
  for k in 2:
   var n=side if k==0 else lift
   var p=[[ring[k],i],[ring[k],j],[ring[k+1],j],[ring[k+1],i]].map(func(q): return Vector3(q[0][0][q[1]].x,q[0][0][q[1]].y,q[0][1]))
   quad(p,[n,n,n,n],p.map(func(q): return Vector2(q.x+q.z,-q.y)),null if k==0 else [1.25,1.25,1.25,1.25])
 for face in [[inner,z1,Vector3.BACK],[outline,z0,Vector3.FORWARD]]:
  for i in range(1,outline.size()-1):
   var q=[face[0][0],face[0][i],face[0][i+1]]
   tri(q.map(func(v): return Vector3(v.x,v.y,face[1])),[face[2],face[2],face[2]],q.map(func(v): return Vector2(v.x,-v.y)))

# A plate with a hole. Both outlines have the same number of points.
func window(key,outer,inner,z0,z1,ease=.004):
 use(key)
 var n=outer.size()
 for i in n:
  var j=(i+1)%n
  for edge in [[outer,1.],[inner,-1.]]:
   var d=edge[0][j]-edge[0][i]
   var side=Vector3(d.y,-d.x,0.).normalized()*signf(turning(outer))*edge[1]
   var lift=(side+Vector3.BACK).normalized()
   var back=func(k): return edge[0][k]-Vector2(side.x,side.y)*ease
   var a=[Vector3(edge[0][i].x,edge[0][i].y,z0),Vector3(edge[0][j].x,edge[0][j].y,z0),Vector3(edge[0][j].x,edge[0][j].y,z1-ease),Vector3(edge[0][i].x,edge[0][i].y,z1-ease)]
   quad(a,[side,side,side,side],a.map(func(q): return Vector2(q.x+q.z,-q.y)))
   var b=[a[3],a[2],Vector3(back.call(j).x,back.call(j).y,z1),Vector3(back.call(i).x,back.call(i).y,z1)]
   quad(b,[lift,lift,lift,lift],b.map(func(q): return Vector2(q.x+q.z,-q.y)),[1.3,1.3,1.3,1.3])
  var q=[outer[i],outer[j],inner[j],inner[i]]
  quad(q.map(func(v): return Vector3(v.x,v.y,z1)),[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],q.map(func(v): return Vector2(v.x,-v.y)))

# One dressed stone. Corners are in x, y, z order, low first. Worn edges, chiselled faces.
func stone(corners,shade=1.,wear=.013,key="stone",rough=.006):
 use(key)
 tone*=shade
 var o=corners[0]
 var ax=[corners[1]-corners[0]+corners[7]-corners[6],corners[2]-corners[0]+corners[7]-corners[5],corners[4]-corners[0]+corners[7]-corners[3]]
 var dim=Vector3(ax[0].length(),ax[1].length(),ax[2].length())*.5
 var frame=Basis(ax[0].normalized(),ax[1].normalized(),ax[2].normalized())
 var half=dim*.5
 var r=minf(wear,half[half.min_axis_index()]*.6)
 var core=half-Vector3.ONE*r
 var seed=Vector3(rng.randf(),rng.randf(),rng.randf())*60.
 # Every point moves by where it is, so faces stay joined
 var place=func(p):
  var base=p.clamp(-core,core)
  var n=(p-base).normalized()
  var bite=maxf(0.,grain.get_noise_3dv(p*17.+seed)-.05)*(1.-n.abs()[n.abs().max_axis_index()])*2.6
  var q=base+n*r*(1.-bite)
  q+=n*(grain.get_noise_3dv(p*9.-seed)*rough*1.5+grain.get_noise_3dv(p*30.+seed)*rough*.75)
  q+=Vector3(grain.get_noise_3dv(q*7.+seed),grain.get_noise_3dv(q*7.+seed*2.),grain.get_noise_3dv(q*7.-seed*3.))*rough*1.1
  var t=q/dim+Vector3.ONE*.5
  var at=Vector3.ZERO
  for c in 8: at+=corners[c]*(t.x if c&1 else 1.-t.x)*(t.y if c&2 else 1.-t.y)*(t.z if c&4 else 1.-t.z)
  return at
 for axis in 3:
  var u=(axis+1)%3
  var v=(axis+2)%3
  var steps=[]
  for a in [u,v]:
   var k=clampi(roundi(core[a]*2./.045),1,5)
   steps.append([-half[a],-half[a]+r*.45]+range(k+1).map(func(i): return -core[a]+core[a]*2.*i/k)+[half[a]-r*.45,half[a]])
  for side in [-1.,1.]:
   var w=steps[0].size()
   var pts=[]
   var nn=[]
   var uv=[]
   var cc=[]
   for b in steps[1]:
    for a in steps[0]:
     var p=Vector3.ZERO
     p[axis]=half[axis]*side
     p[u]=a
     p[v]=b
     var at=place.call(p)
     var e=.004
     var pu=p
     var pv=p
     pu[u]+=e*(1. if a<0. else -1.)
     pv[v]+=e*(1. if b<0. else -1.)
     var n=((place.call(pu)-at)*(1. if a<0. else -1.)).cross((place.call(pv)-at)*(1. if b<0. else -1.)).normalized()*side
     var ball=(p-p.clamp(-core,core)).normalized()
     n=(n+frame*ball*.55).normalized()
     pts.append(at)
     nn.append(n)
     uv.append(Vector2(p[u],p[v]))
     cc.append(1.+.30*(1.-ball.abs()[ball.abs().max_axis_index()])*2.)
   for y in steps[1].size()-1:
    for x in w-1:
     var k=y*w+x
     var ring=[k,k+1,k+w+1,k+w]
     quad(ring.map(func(j): return pts[j]),ring.map(func(j): return nn[j]),ring.map(func(j): return uv[j]),ring.map(func(j): return cc[j]))

func lump(key,at,dim,angle,n=8):
 var rows=[]
 var rot=Basis(Vector3(rng.randf()-.5,1,rng.randf()-.5).normalized(),angle)
 for row in 5:
  var ring=[]
  for i in n:
   var a=TAU*(i+.5)/n
   var k=[.10,.82,1.,.80,.10][row]*rng.randf_range(.84,1.12)
   ring.append(at+rot*(Vector3(sin(a)*k,[-1.,-.62,.05,.66,1.][row]+rng.randf_range(-.1,.1),cos(a)*k)*dim*.5))
  rows.append(ring)
 skin(key,rows,true,rng.randf()<.5,at)

# ---- baking ----

# Halve long edges at their middles. Neighbours share the edge, so they agree on the point.
func refine(d,limit):
 var out={"p":PackedVector3Array(),"n":PackedVector3Array(),"u":PackedVector2Array(),"c":PackedColorArray(),"l":PackedInt32Array(),"g":PackedFloat32Array(),"s":d.s,"w":PackedFloat32Array()}
 for t in d.l.size():
  var todo=[range(3).map(func(i): return [d.p[t*3+i],d.n[t*3+i],d.u[t*3+i],d.c[t*3+i],d.w[t*3+i]])]
  while not todo.is_empty():
   var v=todo.pop_back()
   var best=-1
   var far=pow(coarse.get(d.l[t],limit),2.)
   for i in 3:
    var e=v[i][0].distance_squared_to(v[(i+1)%3][0])
    if e>far:
     far=e
     best=i
   if best<0:
    for i in 3:
     out.p.append(v[i][0])
     out.n.append(v[i][1])
     out.u.append(v[i][2])
     out.c.append(v[i][3])
     out.w.append(v[i][4])
    out.l.append(d.l[t])
    out.g.append(d.g[t])
    continue
   var a=v[best]
   var b=v[(best+1)%3]
   var c=v[(best+2)%3]
   var m=[(a[0]+b[0])*.5,(a[1]+b[1]).normalized(),(a[2]+b[2])*.5,a[3].lerp(b[3],.5),(a[4]+b[4])*.5]
   todo.append([a,m,c])
   todo.append([m,b,c])
 return out

func field(p,amp,wave):
 return Vector3(grain.get_noise_3dv(p*wave),grain.get_noise_3dv(p*wave+Vector3(31,7,3)),grain.get_noise_3dv(p*wave+Vector3(5,43,17)))*amp

# wall and ground say what the piece stands against. veil is faces that shade it but belong to its neighbours.
func bake(name,limit=.045,sway=.003,fires=[],wall=true,extra={},ground=true,veil=PackedVector3Array()):
 var clock=Time.get_ticks_msec()
 var meta={}
 for key in parts:
  if key.ends_with("glass"): continue
  var faces=PackedVector3Array()
  for t in parts[key].s.size():
   if parts[key].s[t]:
    for i in 3: faces.append(parts[key].p[t*3+i])
  meta[key]=hard.get(key,faces)
 for key in parts:
  var d=refine(parts[key],limit)
  for i in d.p.size():
   var p=d.p[i]
   d.p[i]=p+field(p,sway,3.2)
   # Dents show on sheet metal
   if d.l[i/3]==2:
    var f=func(q): return grain.get_noise_3dv(q*5.5)*.0035+grain.get_noise_3dv(q*13.)*.0012
    var g=Vector3(f.call(p+Vector3(.01,0,0))-f.call(p),f.call(p+Vector3(0,.01,0))-f.call(p),f.call(p+Vector3(0,0,.01))-f.call(p))/.01
    d.n[i]=(d.n[i]-(g-d.n[i]*g.dot(d.n[i]))*2.4).normalized()
  parts[key]=d
 # What blocks light: every opaque part
 var body=StaticBody3D.new()
 root.add_child(body)
 for key in parts:
  if key.ends_with("glass"): continue
  var shape=ConcavePolygonShape3D.new()
  shape.backface_collision=true
  shape.set_faces(parts[key].p)
  Bake.attach(body,shape)
 if not veil.is_empty():
  var shape=ConcavePolygonShape3D.new()
  shape.backface_collision=true
  shape.set_faces(veil)
  Bake.attach(body,shape)
 await physics_frame
 await physics_frame
 var space=root.world_3d.direct_space_state
 var rays=[]
 for i in 44:
  var u=(i+.5)/44.
  var a=i*2.39996
  rays.append(Vector3(cos(a)*sqrt(u),sqrt(1.-u),sin(a)*sqrt(u)))
 var q=PhysicsRayQueryParameters3D.new()
 q.hit_back_faces=true
 q.hit_from_inside=true
 var saved={}
 for key in parts:
  var d=parts[key]
  var seen={}
  var open=PackedFloat32Array()
  var lit=PackedFloat32Array()
  var free=PackedByteArray()
  for i in d.p.size():
   var p=d.p[i]
   var n=d.n[i]
   var id=[p.snapped(Vector3.ONE*.0015),n.snapped(Vector3.ONE*.08)]
   if not seen.has(id):
    var frame=upright(n)
    var sum=0.
    var away=0
    var from=p+n*.004
    for r in rays:
     var way=frame*r
     q.from=from
     q.to=from+way*1.6
     var hit=space.intersect_ray(q)
     var far=1.6 if hit.is_empty() else hit.position.distance_to(from)
     if hit.is_empty(): away+=1
     if ground and way.y<0.: far=minf(far,maxf(from.y,0.)/-way.y)
     if wall and way.z<0.: far=minf(far,maxf(from.z+.02,0.)/-way.z)
     sum+=smoothstep(0.,.34,far)
    var warm=0.
    for f in fires:
     var to=f[0]-from
     var l=to.length()
     var nl=(to.dot(n)/l+.12)/1.12
     if nl<=0.: continue
     q.from=from
     q.to=f[0]
     if space.intersect_ray(q).is_empty(): warm+=f[1]*nl/(l*l+.012)
    seen[id]=[sum/rays.size(),warm,away]
   open.append(seen[id][0])
   lit.append(seen[id][1])
   free.append(1 if seen[id][2]>0 else 0)
  saved[key]=[open,lit,free]
 var set={}
 var count=0
 for key in parts:
  var d=parts[key]
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for t in d.l.size():
   var a=t*3
   # Faces buried inside other stone or timber are never seen
   if not key.ends_with("glass") and saved[key][2][a]+saved[key][2][a+1]+saved[key][2][a+2]==0 and saved[key][0][a]+saved[key][0][a+1]+saved[key][0][a+2]<1.1 and d.g[t]==0. and d.l[t]!=9 and not coarse.has(d.l[t]) and not spared((d.p[a]+d.p[a+1]+d.p[a+2])/3.): continue
   count+=1
   for i in range(a,a+3):
    st.set_normal(d.n[i])
    var c=d.c[i]
    st.set_color(Color(minf(c.r*.5,1.),minf(c.g*.5,1.),minf(c.b*.5,1.),saved[key][0][i]))
    st.set_uv(d.u[i])
    st.set_uv2(Vector2(d.l[t],minf(saved[key][1][i]+d.g[t]+d.w[i],4.)))
    st.add_vertex(d.p[i])
  st.index()
  st.generate_tangents()
  set[key]=st.commit_to_arrays()
 for key in parts:
  if key.ends_with("glass"): continue
  var im=ImporterMesh.new()
  im.add_surface(Mesh.PRIMITIVE_TRIANGLES,set[key],[],{},null,"body",Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
  if set.has(key+"/glass"): im.add_surface(Mesh.PRIMITIVE_TRIANGLES,set[key+"/glass"],[],{},null,"glass",Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
  im.generate_lods(60.,25.,[])
  var mesh=im.get_mesh()
  mesh.set_meta("solid",meta[key])
  for k in extra: mesh.set_meta(k,extra[k])
  var file=name if key=="main" else name+"_"+key
  var err=ResourceSaver.save(mesh,"res://models/"+file+".res",ResourceSaver.FLAG_COMPRESS)
  print("BAKED ",file," ",error_string(err)," box ",mesh.get_aabb().position.snappedf(.01)," to ",mesh.get_aabb().end.snappedf(.01)," solid ",meta[key].size()/3," file ",FileAccess.get_file_as_bytes("res://models/"+file+".res").size()/1024," KB")
 body.free()
 print("  ",name," triangles ",count,"  ",(Time.get_ticks_msec()-clock)/1000.," s")
