extends "res://art/carve.gd"
# The Outpost walls and roofs, after Concept B. Bakes models/outpost_*.res.
# Run: godot --headless --path . -s art/outpost.gd -- [wall_0 roof_2 post ...]
# Sizes, joints and the height of every surface follow build.gd, so old settlements fit together unchanged.
const PITCH=.625
const DECK=.105
const JOBS=["wall_0","wall_1","wall_2","doorway_0","window_0","window_1","half_wall_0","half_wall_1","post","post_half","beam","beam_half",
 "gable","slope_l","slope_r","roof_0","roof_1","roof_2","roof_3","roof_4","roof_ridge_0","roof_ridge_1","roof_ridge_2","roof_outer_0","roof_outer_1","roof_inner_0","roof_inner_1","eave_0","eave_1","ridge","ridge_end"]
var veil=PackedVector3Array()
var ang=atan(PITCH)

func c(a,b,d): return Color(a,b,d)
func _init():
 skins={
  "post":[16,1.14,c(.57,.65,.80)],"beam":[16,1.14,c(.54,.61,.75)],"trim":[16,1.14,c(.66,.71,.82)],"plank":[16,1.14,c(.54,.59,.71)],"under":[16,1.14,c(.68,.72,.79)],"gable":[16,1.14,c(.52,.58,.70)],
  "cut":[10,1.,c(.64,.60,.60)],"dark":[7,.5,c(.05,.04,.035)],"plaster":[12,1.64,c(.56,.565,.645)],
  "hull":[14,1.5,c(1.30,1.33,1.42)],"paint":[15,1.5,c(.53,.86,1.02)],"collar":[3,.55,c(1.12,1.12,1.18)],"rivet":[3,.3,c(1.9,1.88,1.86)],"rod":[3,.3,c(1.1,1.08,1.06)],
  "stone":[5,.8,c(.60,.58,.56)],"glass":[0,1.,c(1.,1.,1.)]}
 coarse={7:4.}
 work()

func work():
 var want=Array(OS.get_cmdline_user_args())
 for name in JOBS:
  if not want.is_empty() and name not in want: continue
  start(name)
  solid=false
  veil=PackedVector3Array()
  var kind=name.rstrip("_0123456789")
  var n=int(name.right(1))
  match kind:
   "wall","doorway","window":
    frame_wall(kind,n)
    for x in [-1.,1.]: shade(Vector3(x,1.25,0),Vector3(.29,2.5,.29))
   "half_wall": half_wall()
   "post": post(2.5,.29)
   "post_half": post(1.25,.25)
   "beam": beam(2.)
   "beam_half": beam(1.)
   "gable": gable()
   "slope_l": slope(-1.)
   "slope_r": slope(1.)
   "roof": roof()
   "roof_ridge": roof_ridge()
   "roof_outer": corner(false)
   "roof_inner": corner(true)
   "eave": eave()
   "ridge": ridge(Vector3(-1,0,0),Vector3(1,0,0))
   "ridge_end": ridge(Vector3(0,0,0),Vector3(0,0,.44))
  var walls=kind in ["wall","doorway","window","half_wall","post","post_half"]
  await bake("outpost_"+name,.10,0.,[],false,{},walls,veil)
 quit()

func shade(center,size):
 var box=BoxMesh.new()
 box.size=size
 veil.append_array(Transform3D(Basis.IDENTITY,center)*box.get_faces())

# ---- the tools ----

# A grid of points with a tone, a wear and a place on the picture for each
func cloth(P,U,C,W,closed=false,crease=.6,from=null):
 var h=P.size()
 var cols=P[0].size()-1
 var flat=[]
 var facing=0.
 for j in h-1:
  var line=[]
  for i in cols:
   var x=(P[j+1][i+1]-P[j][i]).cross(P[j][i+1]-P[j+1][i])
   if from!=null: facing+=x.dot((P[j][i]+P[j+1][i+1])*.5-from)
   line.append(x.normalized())
  flat.append(line)
 if facing<0.:
  for line in flat:
   for i in cols: line[i]=-line[i]
 for j in h-1:
  for i in cols:
   var p=[]
   var n=[]
   var u=[]
   var t=[]
   var w=[]
   for k in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
    p.append(P[k[1]][k[0]])
    u.append(U[k[1]][k[0]])
    t.append(C[k[1]][k[0]])
    w.append(W[k[1]][k[0]] if W else 0.)
    var sum=Vector3.ZERO
    for y in [k[1]-1,k[1]]:
     for x in [k[0]-1,k[0]]:
      if closed: x=posmod(x,cols)
      if y<0 or y>=h-1 or x<0 or x>=cols: continue
      if flat[y][x].dot(flat[j][i])>crease: sum+=flat[y][x]
    n.append(sum.normalized() if sum else flat[j][i])
   quad(p,n,u,t,w)

# Squared timber dressed by hand: uneven faces, worn corners, checks in the grain, sawn ends.
# w is across, t is its thickness along side. snug keeps the ends true where another piece carries on.
func hew(key,a,b,w,t,side=Vector3.BACK,o={}):
 use(key)
 tone*=o.get("tone",rng.randf_range(.88,1.10))
 var kept=tone
 var long=a.distance_to(b)
 var y=(b-a)/long
 var z=(side-y*side.dot(y)).normalized()
 var f=Basis(y.cross(z),y,z)
 var h=Vector2(w,t)*.5
 var ease=o.get("ease",.013)
 var rough=o.get("rough",.0045)
 var wander=o.get("wander",.003)
 var edge=o.get("edge",0.)
 var snug=o.get("snug",true)
 var step=o.get("step",.085)
 var apart=o.get("apart",.085)
 var seed=Vector3(rng.randf(),rng.randf(),rng.randf())*70.
 var corners=[Vector2(h.x,-h.y),Vector2(h.x,h.y),Vector2(-h.x,h.y),Vector2(-h.x,-h.y)]
 # Each spot round the section: which corner it eases or which face it lies on
 var spots=[]
 for i in 4:
  var d=corners[(i+1)%4]-corners[i]
  var n=int(d.length()/apart)
  for k in [0,1]: spots.append([i,k,0.])
  for j in n: spots.append([i,2,(j+1.)/(n+1.)])
  spots.append([(i+1)%4,-1,0.])
 var at=[0.,.007]
 var count=maxi(2,ceili(long/step))
 for i in range(1,count): at.append(long*i/count)
 at.append_array([long-.007,long])
 var P=[]
 var U=[]
 var C=[]
 for s in at:
  var k=smoothstep(0.,.16,minf(s,long-s)) if snug else 1.
  var pinch=.006 if s==0. or s==long else 0.
  var drift=Vector2(grain.get_noise_2d(s*1.3+seed.x,seed.y),grain.get_noise_2d(s*1.3+seed.y,seed.x))*wander*2.6*k
  var ring=[]
  var uv=[]
  var tones=[]
  var girth=0.
  for m in spots.size()+1:
   var q=spots[m%spots.size()]
   var c0=corners[q[0]]
   var into=(corners[(q[0]+1)%4]-c0).normalized()
   var back=(corners[(q[0]+3)%4]-c0).normalized()
   var e=minf(ease*(.75+1.5*absf(grain.get_noise_2d(s*4.+seed.z,q[0]*19.+seed.x))),h.x*.7)
   e=minf(e,h.y*.7)
   var p
   var out
   var tint=1.
   match q[1]:
    0:
     p=c0+(into+back)*e*.29
     out=-(into+back).normalized()
     tint=1.32+.5*grain.get_noise_2d(s*7.+seed.y,q[0]*7.)
    1:
     p=c0+into*e
     out=-back
     tint=1.08
    -1:
     p=c0+back*e
     out=-into
     tint=1.08
    2:
     p=c0.lerp(corners[(q[0]+1)%4],q[2])
     out=-back
   var g=Vector3(p.x,s,p.y)
   p+=out*((grain.get_noise_3dv(g*3.1+seed)*1.4-absf(grain.get_noise_3dv(g*8.5+seed)))*rough*k-pinch)
   if edge>0.: p.x+=signf(p.x)*k*edge*(grain.get_noise_2d(s*1.9+seed.z,signf(p.x)*31.)*1.7+grain.get_noise_2d(s*7.5+seed.z,signf(p.x)*31.)*.55)
   if m>0: girth+=(p-Vector2(ring[-1].x,ring[-1].z)).length()
   ring.append(Vector3(p.x,s,p.y))
   uv.append(Vector2(girth,-s))
   tints(tones,tint*(1.+.20*grain.get_noise_3dv(g*2.3-seed)))
  P.append(ring.map(func(q): return a+f*Vector3(q.x+drift.x,q.y,q.z+drift.y)))
  U.append(uv)
  C.append(tones)
 cloth(P,U,C,null,true,.45,(a+b)*.5)
 var ends=o.get("ends",[true,true])
 for e in 2:
  if not ends[e]: continue
  use("cut")
  tone*=kept.r*rng.randf_range(.9,1.15)
  shift=Vector2(.5,.5)+Vector2(rng.randf_range(-.09,.09),rng.randf_range(-.09,.09))
  var row=P[0] if e==0 else P[-1]
  var mid=a if e==0 else b
  var n=-y if e==0 else y
  var flat=func(q): return Vector2((q-mid).dot(f.x),(q-mid).dot(f.z))*1.5
  for i in row.size()-1:
   tri([mid,row[i],row[i+1]],[n,n,n],[Vector2.ZERO,flat.call(row[i]),flat.call(row[i+1])],[1.,.86,.86])

func tints(list,v): list.append(clampf(v,.45,1.9))

# Lime plaster between timbers, both faces of the wall. chips are [x, y, reach, how bare].
func plaster(rects,chips,deep=.065):
 for side in [1.,-1.]:
  use("plaster")
  var seed=Vector3(rng.randf(),rng.randf(),rng.randf())*50.
  var top=-INF
  var low=INF
  for r in rects:
   top=maxf(top,r[3])
   low=minf(low,r[1])
  for r in rects:
   var nx=maxi(2,ceili((r[2]-r[0])/.07))
   var ny=maxi(2,ceili((r[3]-r[1])/.07))
   var P=[]
   var U=[]
   var C=[]
   var W=[]
   for j in ny+1:
    var row=[]
    var uv=[]
    var t=[]
    var w=[]
    for i in nx+1:
     var x=lerpf(r[0],r[2],float(i)/nx)
     var y=lerpf(r[1],r[3],float(j)/ny)
     var g=Vector3(x*side,y,side*3.)
     row.append(Vector3(x,y,side*(deep+grain.get_noise_3dv(g*1.6+seed)*.009+grain.get_noise_3dv(g*6.+seed)*.0032)))
     uv.append(Vector2(x*side,-y))
     # Damp climbs from the rail and rain finds its way in under the beam
     var damp=exp(-(y-low)/.13)*(.75+grain.get_noise_2d(x*3.,seed.x))+.5*exp(-(top-y)/.10)
     t.append(1.+.16*grain.get_noise_3dv(g*1.1-seed)-.20*damp)
     var bare=.004+.014*damp+maxf(0.,grain.get_noise_3dv(g*1.3+seed*2.))*.03
     for k in chips: bare+=k[3]*exp(-pow(Vector2(x-k[0]*side,y-k[1]).length()/k[2],2.))
     w.append(clampf(bare,0.,.93))
    P.append(row)
    U.append(uv)
    C.append(t)
    W.append(w)
   cloth(P,U,C,W,false,.2,Vector3(0,(r[1]+r[3])*.5,-side*9.))

# A dome-headed rivet, light enough to use by the hundred
func stud(at,out,r=.017,key="rivet"):
 use(key)
 tone*=rng.randf_range(.75,1.12)
 var f=upright(out)
 var n=8
 var line=[Vector2(1.22,0),Vector2(1.,.34),Vector2(.62,.74),Vector2(0,.90)]
 var turn_by=rng.randf()
 for i in 3:
  for k in n:
   var p=[]
   var nn=[]
   var uv=[]
   var t=[]
   for q in [[k,i],[k+1,i],[k+1,i+1],[k,i+1]]:
    var a=TAU*(q[0]+turn_by)/n
    var l=line[q[1]]
    var o=Vector3(cos(a),0,sin(a))
    p.append(at+f*(o*l.x+Vector3.UP*l.y)*r)
    nn.append((f*(o*[.8,.72,.45,0.][q[1]]+Vector3.UP*[.5,.7,.9,1.][q[1]])).normalized())
    uv.append(Vector2(o.x,o.z)*l.x*r)
    t.append([.55,1.,1.15,1.2][q[1]])
   if i<2: quad(p,nn,uv,t)
   else: tri([p[0],p[1],p[2]],[nn[0],nn[1],nn[2]],[uv[0],uv[1],uv[2]],[t[0],t[1],t[2]])

# Hull plate lying in x and z, thickness up. Bent, dented, its edges bitten and worn bright.
# Gives back where a point across (u) and down (v) the plate ends up.
func sheet(key,center,w,d,th,o={}):
 use(key)
 tone*=o.get("tone",Color.WHITE)
 var seed=Vector3(rng.randf(),rng.randf(),rng.randf())*60.
 var yaw=Basis(Vector3.UP,o.get("yaw",0.))
 var tilt=o.get("tilt",Vector2.ZERO)
 var dent=o.get("dent",.0055)
 var curl=range(4).map(func(i): return pow(rng.randf(),2.2)*o.get("curl",.016))
 var bites=[]
 for i in o.get("bites",rng.randi_range(0,2)): bites.append([rng.randi_range(0,3) if o.get("free",false) else 1,rng.randf_range(.12,.88),rng.randf_range(.025,.075),rng.randf_range(.012,.038)])
 var wobble=o.get("wobble",.006)
 # How far an edge is nibbled back: 0 top, 1 bottom, 2 left, 3 right
 var nib=func(which,s,run):
  var x=grain.get_noise_2d(s*run*4.5+seed.x,which*23.+seed.y)*wobble
  for b in bites:
   if b[0]==which: x-=b[3]*maxf(0.,1.-absf(s-b[1])*run/b[2])
  return x
 var put_at=func(u,v,up):
  var x=(u-.5)*w-(1.-u)*nib.call(2,v,d)+u*nib.call(3,v,d)
  var z=(v-.5)*d-(1.-v)*nib.call(0,u,w)+v*nib.call(1,u,w)
  var g=Vector3(x,0,z)
  var y=tilt.x*u+tilt.y*v+(grain.get_noise_3dv(g*2.6+seed)*1.5+grain.get_noise_3dv(g*7.+seed)*.6)*dent
  for i in 4:
   var away=Vector2((u if i%2==0 else 1.-u)*w,(v if i<2 else 1.-v)*d).length()
   y+=curl[i]*exp(-away/.13) if i>=2 else 0.
  return center+yaw*Vector3(x,y+up,z)
 var spread=func(run):
  var n=maxi(2,roundi(run/.085))
  var e=.0085/run
  var out=[[0.,0],[0.,1],[e,2]]
  for i in range(1,n): out.append([float(i)/n,2])
  return out+[[1.-e,2],[1.,1],[1.,0]]
 var us=spread.call(w)
 var vs=spread.call(d)
 var P=[]
 var U=[]
 var C=[]
 var W=[]
 for v in vs:
  var row=[]
  var uv=[]
  var t=[]
  var wear=[]
  for u in us:
   var level=mini(u[1],v[1])
   row.append(put_at.call(u[0],v[0],[0.,th-.005,th][level]))
   uv.append(Vector2((u[0]-.5)*w,(v[0]-.5)*d)+(Vector2(0,.02) if level==0 else Vector2.ZERO))
   var g=Vector3(u[0]*w,0,v[0]*d)
   var near=minf(minf(u[0],1.-u[0])*w,minf(v[0],1.-v[0])*d)
   t.append([.42,2.05+.5*grain.get_noise_3dv(g*9.+seed),1.+.16*grain.get_noise_3dv(g*2.+seed)][level])
   # Water sits along the lower edge
   wear.append(clampf(o.get("wear",.03)+maxf(0.,grain.get_noise_3dv(g*1.7-seed))*.26+[.40,.10,.12*exp(-near/.045)+.12*exp(-(1.-v[0])*d/.10)][level],0.,.9))
  P.append(row)
  U.append(uv)
  C.append(t)
  W.append(wear)
 cloth(P,U,C,W,false,.72,center-yaw.y*4.)
 # Bare metal underneath, for the plates that reach out past the boards
 if o.get("under",false):
  var few=func(a): return [a[0]]+a.slice(3,-3)+[a[-1]]
  P=[]
  U=[]
  C=[]
  W=[]
  for v in few.call(vs):
   P.append([])
   U.append([])
   C.append([])
   W.append([])
   for u in few.call(us):
    P[-1].append(put_at.call(u[0],v[0],0.))
    U[-1].append(Vector2((u[0]-.5)*w,(v[0]-.5)*d+.31))
    C[-1].append(.80)
    W[-1].append(clampf((.62 if key=="paint" else .20)+.30*grain.get_noise_3dv(Vector3(u[0]*w,0,v[0]*d)*2.3+seed),0.,.9))
  cloth(P,U,C,W,false,.72,center+yaw.y*4.)
 # Timber packing under a plate at the edge of the roof, scribed to its dents so no sky shows through
 var keep=rng.state
 var kept=tone
 var edge=o.get("pack",INF)
 var last=minf(1.,(edge-center.z)/d+.5)
 if edge<INF: packing(range(9).map(func(i): return put_at.call(i/8.,last,.004)),Vector3.BACK)
 for side in o.get("sides",[]):
  var u=.022/w if side<0. else 1.-.052/w
  packing(range(9).map(func(i): return put_at.call(u,i/8.*last,.004)),Vector3(side,0,0))
 use(key)
 rng.state=keep
 tone=kept
 if o.get("studs",true):
  var inset=Vector2.ONE*o.get("in",.045)/Vector2(w,d)
  var spots=[[inset.x,inset.y],[1.-inset.x,inset.y],[inset.x,1.-inset.y],[1.-inset.x,1.-inset.y]]
  if w>.72: spots.append_array([[.5,inset.y],[.5,1.-inset.y]])
  if d>.80: spots.append_array([[inset.x,.5],[1.-inset.x,.5]])
  for s in spots: stud(put_at.call(s[0],s[1],th-.001),yaw.y,o.get("stud",.0165))
 fence(center+yaw*Vector3(0,(tilt.x+tilt.y)*.25+th*.5,0),Vector3(w,th+(tilt.x+tilt.y)*.5,d),yaw)

func packing(top,out):
 use("under")
 var run=0.
 for i in top.size()-1:
  var a=top[i]
  var b=top[i+1]
  var far=run+a.distance_to(b)
  # Two rows, so every face has a corner in the open and the bake does not take it for buried
  for k in 2:
   var y=[-.003,maxf(.004,a.y*.5),a.y]
   var z=[-.003,maxf(.004,b.y*.5),b.y]
   quad([Vector3(a.x,y[k],a.z),Vector3(a.x,y[k+1],a.z),Vector3(b.x,z[k+1],b.z),Vector3(b.x,z[k],b.z)],[out,out,out,out],[Vector2(y[k],-run),Vector2(y[k+1],-run),Vector2(z[k+1],-far),Vector2(z[k],-far)])
  run=far

func hull_tone():
 var v=pow(rng.randf(),.85)*.86+.52
 var warm=rng.randf_range(-1.,1.)
 return Color(v*(1.+.05*warm),v,v*(1.-.055*warm))

# Iron sleeve round a post
func collar(y0,h,w,flare=.0):
 use("collar")
 tone*=rng.randf_range(.92,1.05)
 var r=.013
 var P=[]
 var U=[]
 var C=[]
 var hw=w*.5
 var levels=[[0.,-.030,.6],[0.,-.004,1.],[.005,0.,1.7],[.012,0.,1.]]
 for i in range(1,4): levels.append([h*i/4.,0.,1.])
 levels.append_array([[h-.012,0.,1.],[h-.005,0.,1.7],[h,-.004,1.],[h,-.030,.6]])
 for l in levels:
  var row=[]
  var uv=[]
  var t=[]
  var a=hw+l[1]+flare*(1.-l[0]/h)
  var girth=0.
  for m in 21:
   var i=(m/5)%4
   var k=m%5
   var dir=Vector2.RIGHT.rotated(i*PI*.5)
   var side=dir.orthogonal()*-1.
   var p=dir*a+side*[-a+r,-a*.4,a*.4,a-r,0.][k] if k<4 else (dir+side)*(a-r*.30)
   row.append(Vector3(p.x,y0+l[0],p.y))
   if m>0: girth+=row[-1].distance_to(row[-2])
   uv.append(Vector2(girth,-l[0]))
   t.append(l[2]*(1.5 if k==4 else 1.)*(1.+.2*grain.get_noise_3dv(row[-1]*9.)))
  P.append(row)
  U.append(uv)
  C.append(t)
 cloth(P,U,C,null,true,.80,Vector3(0,y0+h*.5,0))
 for i in 4:
  var out=Vector3.BACK.rotated(Vector3.UP,i*PI*.5)
  var side=out.cross(Vector3.UP)
  for x in [-1.,1.]:
   for q in ([.16,.5,.84] if h>.34 else [.22,.78]): stud(Vector3(0,y0+h*q,0)+out*(hw+flare*(1.-q))+side*x*(hw-.052),out,.0185)
 fence(Vector3(0,y0+h*.5,0),Vector3(w,h,w))

# ---- supports ----

func post(high,w):
 hew("post",Vector3.ZERO,Vector3(0,high,0),w,w,Vector3.BACK,{"ease":.020,"rough":.006,"tone":1.,"step":.10,"apart":.075})
 fence(Vector3(0,high*.5,0),Vector3(w,high,w))
 if high>2.:
  collar(.02,.38,.314,.006)
  collar(1.485,.25,.314)
 else: collar(.02,.36,.272,.005)

func beam(long):
 hew("beam",Vector3(-long*.5,.128,0),Vector3(long*.5,.128,0),.256,.23,Vector3.BACK,{"ease":.018,"rough":.006,"tone":1.05})
 fence(Vector3(0,.128,0),Vector3(long,.256,.23))
 for s in [-1.,1.]: strap(Vector3(s*(long*.5-.13),.128,0),.15,.272,.246)

# Flat iron wrapped round a beam that runs along x
func strap(at,wide,high,deep):
 board("collar",at,Vector3(wide,high,deep),.008,Basis.IDENTITY,1.6)
 for z in [-1.,1.]:
  for y in [-.27,.27]: stud(at+Vector3(0,high*y,z*deep*.5),Vector3(0,0,z),.016)
 fence(at,Vector3(wide,high,deep))

# ---- walls ----

func wainscot(x0,x1,low,high,count):
 var y=low
 var cuts=[]
 for i in count: cuts.append(rng.randf_range(.86,1.14))
 var sum=cuts.reduce(func(a,b): return a+b)
 for i in count:
  var h=(high-low)*cuts[i]/sum
  var flip=rng.randf()<.5
  var a=Vector3(x0,y+h*.5,0)
  var b=Vector3(x1,y+h*.5,0)
  hew("plank",b if flip else a,a if flip else b,h-.004,[.204,.216][i%2],Vector3.BACK,{"edge":.0085,"ease":.017,"rough":.0065,"wander":.0,"apart":.07,"ends":[false,false],"snug":false,"tone":[.94,1.08][i%2]*rng.randf_range(.93,1.08)})
  y+=h
 # Nothing shows through between them
 for side in [-1.,1.]:
  y=low
  for i in count+1:
   panel("dark",Vector3(x0,y-.03,side*.07),Vector3(x1,y-.03,side*.07),Vector3(x1,y+.03,side*.07),Vector3(x0,y+.03,side*.07),Vector3(0,0,side))
   if i<count: y+=(high-low)*cuts[i]/sum

func brace(side,reach):
 var foot=Vector3(side*.91,1.69,0)
 var top=Vector3(side*(1.-reach),2.38,0)
 hew("post",foot,top,.176,.232,Vector3.BACK,{"ease":.016,"rough":.005,"ends":[false,false],"snug":false,"apart":.10,"tone":rng.randf_range(.92,1.06)})

func patch(x,y,side,w,h,key="hull"):
 var old=pose
 pose=pose*Transform3D(Basis(Vector3.RIGHT,PI*.5) if side>0. else Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,PI*.5),Vector3(x,y,side*.066))
 sheet(key,Vector3.ZERO,w,h,.009,{"free":true,"dent":.0012,"curl":.002,"wobble":.004,"wear":.10,"stud":.009,"in":.024,"tone":hull_tone()*.62})
 pose=old

func frame_wall(kind,n):
 var full=[[-1.,1.]] if kind!="doorway" else [[-1.,-.53],[.53,1.]]
 hew("beam",Vector3(-1,2.404,0),Vector3(1,2.404,0),.208,.25,Vector3.BACK,{"ends":[false,false],"tone":.98})
 for x in full:
  hew("beam",Vector3(x[0],.07,0),Vector3(x[1],.07,0),.14,.23,Vector3.BACK,{"ends":[false,false],"tone":.92})
  wainscot(x[0],x[1],.142,.932,4)
  hew("trim",Vector3(x[0],.988,0),Vector3(x[1],.988,0),.112,.25,Vector3.BACK,{"ends":[false,false],"ease":.015,"tone":.94})
 for side in [-1.,1.]: brace(side,.78 if kind=="wall" else .51)
 match kind:
  "wall":
   plaster([[-.97,1.02,.97,2.33]],[[[.56,1.17,.19,.78]],[[-.50,1.14,.17,.70],[.24,2.20,.10,.5]],[[-.72,1.40,.17,.74],[.60,1.08,.10,.5]]][n])
   if n==0: patch(-.62,1.185,1.,.25,.24)
   if n==1:
    patch(.66,1.19,-1.,.27,.23)
    patch(.20,1.18,1.,.30,.22)
   if n==2: patch(-.36,1.20,-1.,.24,.27)
  "doorway":
   plaster([[-.97,1.02,-.50,2.33],[.50,1.02,.97,2.33]],[[-.70,1.24,.15,.72],[.62,2.12,.09,.5]])
   for s in [-1.,1.]:
    hew("post",Vector3(s*.52,.0,0),Vector3(s*.52,2.10,0),.125,.27,Vector3.BACK,{"ends":[false,false],"ease":.014,"tone":1.04})
    board("collar",Vector3(s*.52,2.02,0),Vector3(.142,.13,.284),.007,Basis.IDENTITY,1.6)
    for z in [-1.,1.]:
     for x in [-.04,.04]: stud(Vector3(s*.52+x,2.02,z*.142),Vector3(0,0,z),.0135)
   hew("trim",Vector3(-.69,2.18,0),Vector3(.69,2.18,0),.17,.315,Vector3.BACK,{"ease":.017,"rough":.007,"snug":false,"tone":1.02})
   hew("plank",Vector3(-.55,2.285,0),Vector3(.55,2.285,0),.07,.16,Vector3.BACK,{"ends":[false,false],"tone":.8})
   stone([Vector3(-.50,-.03,-.155),Vector3(.50,-.03,-.155),Vector3(-.50,.036,-.155),Vector3(.50,.036,-.155),Vector3(-.50,-.03,.155),Vector3(.50,-.03,.155),Vector3(-.50,.036,.155),Vector3(.50,.036,.155)],.92,.013,"stone",.004)
   for z in [-1.,1.]: lantern(Vector3(.715,1.99,z*.13),z)
  "window":
   plaster([[-.97,1.02,-.55,2.33],[.55,1.02,.97,2.33],[-.55,2.05,.55,2.33]],[[[-.74,1.22,.14,.75]],[[.76,1.20,.15,.75]]][n])
   for s in [-1.,1.]:
    hew("trim",Vector3(s*.55,1.02,0),Vector3(s*.55,1.96,0),.115,.28,Vector3.BACK,{"ends":[false,false],"ease":.012,"tone":.97})
   hew("trim",Vector3(-.67,.985,0),Vector3(.67,.985,0),.115,.325,Vector3.BACK,{"ease":.016,"snug":false,"tone":1.03})
   hew("trim",Vector3(-.68,2.02,0),Vector3(.68,2.02,0),.135,.305,Vector3.BACK,{"ease":.016,"rough":.006,"snug":false,"tone":1.02})
   hew("trim",Vector3(0,1.03,0),Vector3(0,1.96,0),.056,.13,Vector3.BACK,{"ends":[false,false],"ease":.007,"rough":.002,"tone":.9})
   for s in [-1.,1.]: hew("trim",Vector3(s*.03,1.495,0),Vector3(s*.50,1.495,0),.052,.12,Vector3.BACK,{"ends":[false,false],"ease":.007,"rough":.002,"tone":.9})
   for x in [-.50,.025]:
    for y in [1.04,1.52]:
     for side in [-1.,1.]: pane(Vector3(x,y,side*.012),Vector3(.475,.435 if y>1.2 else .432,0),side)

func pane(low,size,side,lit=.24):
 use("glass")
 shift=Vector2.ZERO
 var p=[low,low+Vector3(size.x,0,0),low+size,low+Vector3(0,size.y,0)]
 var n=Vector3(0,0,side)
 quad(p,[n,n,n,n],[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)],null,[lit,lit,lit,lit])

func lantern(at,side):
 # Bracket: a plate on the timber, an arm, a curled brace
 var z=Vector3(0,0,side)
 board("collar",at+z*.012+Vector3.DOWN*.05,Vector3(.055,.24,.018),.005,Basis.IDENTITY,1.6)
 for y in [-.14,.04]: stud(at+z*.021+Vector3.UP*y,z,.010)
 tube("rod",[at+z*.02,at+z*.235],.0095,8)
 tube("rod",curve([at+z*.02+Vector3.DOWN*.14,at+z*.07+Vector3.DOWN*.12,at+z*.13+Vector3.DOWN*.055,at+z*.19+Vector3.DOWN*.008],4),.0075,7)
 var hang=at+z*.205
 hoop("rod",hang+Vector3.DOWN*.022,Vector3.RIGHT,.018,.0042,12,6)
 var top=hang+Vector3.DOWN*.05
 hoop("rod",top+Vector3.UP*.002,Vector3.RIGHT,.022,.004,14,6)
 var foot=top+Vector3.DOWN*.285
 turn("collar",[Vector2(.0,.285),Vector2(.014,.283),Vector2(.018,.268),Vector2(.034,.262),Vector2(.040,.246),Vector2(.074,.222),Vector2(.079,.212),Vector2(.060,.211)],foot,Vector3.UP,14)
 turn("collar",[Vector2(.0,.0),Vector2(.070,.0),Vector2(.074,.006),Vector2(.072,.022),Vector2(.058,.030),Vector2(.0,.030)],foot,Vector3.UP,14)
 for i in 6:
  var a=TAU*(i+.5)/6.
  var o=Vector3(cos(a),0,sin(a))
  tube("rod",[foot+o*.060+Vector3.UP*.024,foot+o*.064+Vector3.UP*.216],.0042,6)
 hoop("rod",foot+Vector3.UP*.118,Vector3.UP,.064,.0036,18,5)
 use("glass")
 shift=Vector2.ZERO
 for i in 12:
  var p=[]
  var n=[]
  var uv=[]
  for q in [[i,0],[i+1,0],[i+1,1],[i,1]]:
   var a=TAU*q[0]/12.
   var o=Vector3(cos(a),0,sin(a))
   p.append(foot+o*.055+Vector3.UP*(.030 if q[1]==0 else .213))
   n.append(o)
   uv.append(Vector2(.5,1.-q[1]))
  quad(p,n,uv,null,[1.02,1.02,1.02,1.02])

func half_wall():
 var none={"ends":[true,true]}
 hew("beam",Vector3(-1,.07,0),Vector3(1,.07,0),.14,.23,Vector3.BACK,{"tone":.92})
 wainscot(-1.,1.,.142,.735,3)
 hew("trim",Vector3(-1,.77,0),Vector3(1,.77,0),.078,.24,Vector3.BACK,{"tone":.95})
 plaster([[-.97,.805,.97,1.135]],[[rng.randf_range(-.7,-.3),.86,.13,.75],[rng.randf_range(.3,.7),1.05,.10,.55]])
 for x in [-.935,0.,.935]: hew("post",Vector3(x,.05,0),Vector3(x,1.15,0),.128,.23,Vector3.BACK,{"ends":[false,false],"tone":rng.randf_range(.95,1.05)})
 hew("trim",Vector3(-1,1.19,0),Vector3(1,1.19,0),.12,.262,Vector3.BACK,{"ease":.018,"rough":.006,"tone":1.03})
 board("collar",Vector3(0,1.15,0),Vector3(.17,.105,.252),.006,Basis.IDENTITY,1.6)
 for z in [-1.,1.]:
  for x in [-.05,.05]: stud(Vector3(x,1.135,z*.126),Vector3(0,0,z),.0125)
 fence(Vector3(0,.625,0),Vector3(2,1.25,.18))

# ---- roofs ----

# In a slope's own space: x across, z down to the eave, y out of the roof, 0 on the deck.
# Each course rests on the one below it, and each plate laps the next one over.
func plates(x0,x1,z0,z1,rows,reds=1):
 var paint=[]
 var all=[]
 for r in rows:
  var many=clampi(roundi((x1-x0)/rng.randf_range(.62,.90)),1,4)
  var cuts=[x0]
  for i in range(1,many): cuts.append(lerpf(x0,x1,(i+rng.randf_range(-.20,.20))/many))
  cuts.append(x1)
  for i in many: all.append([r,cuts[i],cuts[i+1]])
 for i in reds:
  if rng.randf()<.72: paint.append(rng.randi_range(0,all.size()-1))
 for i in all.size():
  var r=all[i][0]
  var top=lerpf(z0,z1,float(r)/rows)-(.065+rng.randf_range(-.015,.035) if r>0 else 0.)
  var low=lerpf(z0,z1,(r+1.)/rows)+rng.randf_range(-.06,.10)*(1. if r<rows-1 else .45)
  var a=all[i][1]
  var b=all[i][2]+.030
  var th=rng.randf_range(.018,.0235)
  var sides=[]
  if all[i][1]==x0: sides.append(-1.)
  if all[i][2]==x1: sides.append(1.)
  sheet("paint" if i in paint else "hull",Vector3((a+b)*.5,.008,(top+low)*.5),b-a,low-top,th,{"yaw":rng.randf_range(-.022,.022),"tilt":Vector2(rng.randf_range(.012,.021),.022),"tone":hull_tone() if i not in paint else Color.WHITE*rng.randf_range(.85,1.1),"wear":.03 if i not in paint else .035,"under":true,"sides":sides,"pack":z1-.052 if r==rows-1 else INF})
 # Mended places: a second skin riveted over the first
 for half in 2:
  if rng.randf()>[.9,.5][half]: continue
  var at=Vector2(lerpf(x0,x1,rng.randf_range(.20,.38)+.42*half),rng.randf_range(lerpf(z0,z1,.22),lerpf(z0,z1,.78)))
  sheet("hull",Vector3(at.x,.056,at.y),rng.randf_range(.34,.52),rng.randf_range(.28,.42),.015,{"yaw":rng.randf_range(-.07,.07),"free":true,"tone":hull_tone()*1.05,"wear":.16,"curl":.008,"stud":.0145})

# Boards under the plates and the rafters that carry them. tail is how far the rafters run past the boards.
func deck(x0,x1,z0,z1,at,tail,w=.115,t=.15):
 var n=roundi((z1-z0)/.27)
 for i in n:
  var a=lerpf(z0,z1,float(i)/n)
  var b=lerpf(z0,z1,(i+1.)/n)
  hew("under",Vector3(x0,-.020,(a+b)*.5),Vector3(x1,-.020,(a+b)*.5),b-a-.003,.040,Vector3.UP,{"edge":.004,"ease":.007,"rough":.003,"step":.25,"apart":.14,"ends":[false,false],"snug":false,"wander":0.,"tone":rng.randf_range(.78,1.12)})
 fence(Vector3((x0+x1)*.5,-.018,(z0+z1)*.5),Vector3(x1-x0,.040,z1-z0))
 # No daylight between the boards
 for up in [-1.,1.]: panel("dark",Vector3(x0,.001+.002*up,z0),Vector3(x1,.001+.002*up,z0),Vector3(x1,.001+.002*up,z1),Vector3(x0,.001+.002*up,z1),Vector3.UP*up)
 for x in at:
  var y=-.042-t*.5
  hew("beam",Vector3(x,y,z0),Vector3(x,y,z1+tail),w,t,Vector3.UP,{"ends":[false,true],"ease":.012,"rough":.005,"snug":false,"wander":.002,"apart":.10,"tone":rng.randf_range(.95,1.15)})
  fence(Vector3(x,y,(z0+z1+tail)*.5),Vector3(w,t,z1+tail-z0))

func lean(yaw,at): pose=Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,ang),at)

# A squared bracket from a wall out to the rafters
func bracket_arm(x,foot,top,w=.115):
 hew("post",Vector3(x,foot.x,foot.y),Vector3(x,top.x,top.y),w,w,Vector3.RIGHT,{"ease":.012,"snug":false,"tone":rng.randf_range(.95,1.12)})
 var a=Vector3(x,foot.x,foot.y)
 var b=Vector3(x,top.x,top.y)
 var y=(b-a).normalized()
 fence((a+b)*.5,Vector3(w,a.distance_to(b),w),Basis(Vector3.RIGHT,y,Vector3.RIGHT.cross(y)))

func roof():
 var long=2./cos(ang)
 lean(0.,Vector3(0,DECK+PITCH,0))
 deck(-1.002,1.002,-long*.5,long*.5+.32,[-.82,-.27,.27,.82],.085)
 plates(-1.,1.,-long*.5,long*.5+.354,3,2)
 pose=Transform3D.IDENTITY
 blocking(1.)
 for x in [-.82,.82]: bracket_arm(x,Vector2(-.50,1.06),Vector2(-.165,1.30))

func roof_ridge():
 var half=1./cos(ang)
 for side in [0.,PI]:
  lean(side,Vector3(0,DECK+PITCH*.5,.5 if side==0. else -.5))
  deck(-1.002,1.002,-half*.5,half*.5+.30,[-.82,-.27,.27,.82],.08,.105,.13)
  plates(-1.,1.,-half*.5+.05,half*.5+.33,2,1)
 pose=Transform3D(Basis.IDENTITY,Vector3(0,.75,0))
 ridge(Vector3(-1,0,0),Vector3(1,0,0))
 pose=Transform3D.IDENTITY
 for z in [-1.,1.]: blocking(z)

# A board along the top of the wall closes the space between the rafters
func blocking(z):
 hew("beam",Vector3(-1,.040,z),Vector3(1,.040,z),.125,.10,Vector3.BACK,{"ends":[false,false],"tone":.95})
 fence(Vector3(0,.040,z),Vector3(2,.125,.10))

func ridge(a,b):
 var along=(b-a).normalized()
 var out=along.cross(Vector3.UP).abs()
 hew("beam",a,b,.22,.22,out,{"ease":.018,"rough":.006,"wander":.0,"tone":1.10})
 fence((a+b)*.5,along.abs()*a.distance_to(b)+Vector3.UP*.22+out*.22)
 # Folded iron along its foot keeps the rain out
 for t in [-1.,1.]:
  var P=[]
  var U=[]
  var C=[]
  for i in 13:
   var at=a.lerp(b,i/12.)
   P.append([[.104,-.066],[.112,-.070],[.168,-.107],[.172,-.110],[.172,-.124]].map(func(q): return at+out*t*(q[0]+.0025*grain.get_noise_2d(i*3.,t*9.))+Vector3.UP*q[1]))
   U.append([0.,.01,.075,.08,.094].map(func(q): return Vector2(q,i*a.distance_to(b)/12.)))
   C.append([.7,1.,1.,1.7,.8])
  use("collar")
  cloth(P,U,C,null,false,.7,(a+b)*.5-Vector3.UP)
  hardslab(a+out*t*.105-Vector3.UP*.066,b+out*t*.105-Vector3.UP*.066,out*t*.067-Vector3.UP*.044)

func corner(inner):
 var end=1. if inner else 1.30
 var a=-1./cos(ang)
 var b=end/cos(ang)
 for side in [1.,-1.]:
  lean(0. if side>0. else PI*.5,Vector3(0,DECK+PITCH,0))
  var left=-1. if side>0. else -end
  var right=end if side>0. else 1.
  var cut=Vector2(-side,cos(ang))*(-1. if inner else 1.)
  knives=[Plane(Vector3(cut.x,0,cut.y),-.022)]
  deck(left,right,a,b-(.0 if inner else .034),[],0.)
  knives=[Plane(Vector3(cut.x,0,cut.y),.05)]
  for x in [-.82,-.27,.27,.82]:
   var y=-.042-.075
   hew("beam",Vector3(x,y,a),Vector3(x,y,b+(0. if inner else .05)),.115,.15,Vector3.UP,{"ends":[false,not inner],"snug":false,"apart":.10,"tone":rng.randf_range(.95,1.15)})
   fence(Vector3(x,y,(a+b)*.5),Vector3(.115,.15,b-a))
  knives=[Plane(Vector3(cut.x,0,cut.y),.075 if inner else -.022)]
  plates(left,right,a,b,3,1)
  knives=[]
 pose=Transform3D.IDENTITY
 var peak=Vector3(-1,DECK+PITCH*2.,-1)
 var toe=Vector3(end,DECK+PITCH*(1.-end),end)
 var way=(toe-peak).normalized()
 var over=way.cross(Vector3.UP).normalized()
 if inner:
  # A folded trough where the two slopes meet. The plates stop short of it.
  var P=[]
  var U=[]
  var C=[]
  var across=[-.17,-.10,-.015,.0,.015,.10,.17]
  for i in 13:
   var q=peak.lerp(toe,i/12.)+Vector3.UP*.016
   P.append(across.map(func(s): return q+over*s+Vector3.UP*(absf(s)*PITCH*.7071+(.012 if absf(s)<.01 else 0.)+.003*grain.get_noise_2d(i*2.,s*40.))))
   U.append(across.map(func(s): return Vector2(s,i*.28)))
   C.append([1.,1.,.9,1.35,.9,1.,1.])
  use("collar")
  cloth(P,U,C,null,false,.8,peak-Vector3.UP*9.)
  for t in [-1.,1.]: hardslab(peak+Vector3.UP*.020,toe+Vector3.UP*.020,over*t*.17+Vector3.UP*.17*PITCH*.7071)
  part="ridge"
  pose=Transform3D(Basis.IDENTITY,Vector3(0,1.38,-1))
  ridge(Vector3(-.89,0,0),Vector3(1,0,0))
  pose=Transform3D(Basis.IDENTITY,Vector3(-1,1.38,0))
  ridge(Vector3(0,0,-1.11),Vector3(0,0,1))
  part="main"
  pose=Transform3D.IDENTITY
 else:
  hip(peak,toe)
 # Rafters under the corner
 for q in [Vector3(-1,peak.y if inner else toe.y,end),Vector3(end,peak.y if inner else toe.y,-1)]:
  var drop=Vector3.DOWN*.12
  var from=(toe if inner else peak)+drop
  hew("beam",from,q+drop,.11,.13,Vector3.UP,{"snug":false,"ends":[false,true],"tone":1.02})
  var y=(q+drop-from).normalized()
  var z=(Vector3.UP-y*y.y).normalized()
  fence((from+q+drop)*.5,Vector3(.11,from.distance_to(q+drop),.13),Basis(y.cross(z),y,z))

func hardslab(a,b,reach):
 if not hard.has(part): hard[part]=PackedVector3Array()
 for q in [a,b,b+reach,a,b+reach,a+reach]: hard[part].append(pose*q)

# The timber down a hip, cut plumb at the peak where its neighbours meet it
func hip(peak,toe):
 part="hip"
 var along=(toe-peak).normalized()
 var up=along.cross(Vector3.UP.cross(along).normalized())
 var seat=Vector3(peak.x,1.49-.11/up.y,peak.z)
 knives=[Plane(Vector3.RIGHT,-1.),Plane(Vector3.BACK,-1.)]
 var far=seat+along*(peak.distance_to(toe)+.10)
 hew("beam",seat-along*.30,far,.22,.22,up,{"ease":.018,"rough":.006,"wander":0.,"tone":1.10,"snug":false})
 fence((seat-along*.30+far)*.5,Vector3(.22,(seat-along*.30).distance_to(far),.22),Basis(along.cross(up),along,up))
 knives=[]
 part="main"

func eave():
 var a=atan2(.50,1.05)
 var long=sqrt(1.05*1.05+.50*.50)
 pose=Transform3D(Basis(Vector3.RIGHT,a),Vector3(0,.17,.525))
 deck(-1.,1.,-long*.5,long*.5-.03,[-.82,0.,.82],.10,.105,.13)
 plates(-1.,1.,-long*.5,long*.5+.01,2,1)
 pose=Transform3D.IDENTITY
 hew("beam",Vector3(-1,.36,.065),Vector3(1,.36,.065),.15,.17,Vector3.BACK,{"tone":1.05})
 fence(Vector3(0,.36,.065),Vector3(2,.15,.17))
 for x in [-.82,.82]:
  bracket_arm(x,Vector2(-.60,.10),Vector2(.045,.70),.12)
  board("collar",Vector3(x,-.54,.075),Vector3(.165,.19,.11),.007,Basis.IDENTITY,1.6)
  for y in [-.05,.05]: stud(Vector3(x,-.54+y,.13),Vector3.BACK,.0145)
  fence(Vector3(x,-.54,.075),Vector3(.165,.19,.11))

# ---- gables ----

# Upright boards under a slope. top gives the height of the slope at x.
func boards(x0,x1,top,count):
 var x=x0
 for i in count:
  var w=(x1-x0)/count*(1. if i==count-1 else rng.randf_range(.88,1.12))
  if i==count-1: w=x1-x
  hew("gable",Vector3(x+w*.5,-.0,0),Vector3(x+w*.5,1.6,0),w-.004,[.128,.140][i%2],Vector3.BACK,{"edge":.004,"ease":.009,"rough":.004,"ends":[false,false],"snug":false,"wander":0.,"apart":.10,"tone":rng.randf_range(.82,1.12)})
  x+=w
 for side in [-1.,1.]: panel("dark",Vector3(x0,0,side*.045),Vector3(x1,0,side*.045),Vector3(x1,1.6,side*.045),Vector3(x0,1.6,side*.045),Vector3(0,0,side))

# Plates, a barge board and the little purlins between it and the wall. at is the middle, long runs along the slope.
func rake(at,tilt_by,long,flip):
 pose=Transform3D(Basis(Vector3.BACK,tilt_by),at)
 var n=2 if long<1.8 else 3
 for i in n:
  var k=i if not flip else n-1-i
  var w=long/n+.05
  var x=-long*.5+long*(i+.5)/n
  sheet("hull",Vector3(x,.006+k*.006,0),w,.385,.013,{"tone":hull_tone(),"tilt":Vector2(.0,.004),"wear":.07,"under":true})
 var t=.036
 hew("under",Vector3(-long*.5,-.02,0),Vector3(long*.5,-.02,0),.335,t,Vector3.UP,{"ends":[true,true],"step":.2,"apart":.12,"ease":.006,"tone":.95})
 fence(Vector3(0,-.02,0),Vector3(long,t,.335))
 hew("trim",Vector3(-long*.5-.02,-.070,.178),Vector3(long*.5+.02,-.070,.178),.155,.075,Vector3.BACK,{"ease":.012,"rough":.005,"tone":.98,"snug":false})
 fence(Vector3(0,-.070,.178),Vector3(long+.04,.155,.075))
 for s in ([-.30,.30] if n==2 else [-.36,-.02,.34]):
  hew("beam",Vector3(s*long,-.095,-.10),Vector3(s*long,-.095,.15),.09,.09,Vector3.UP,{"ends":[false,false],"snug":false,"tone":1.05})
  fence(Vector3(s*long,-.095,.03),Vector3(.09,.09,.24))
 pose=Transform3D.IDENTITY

func truss(a,b,w,t):
 hew("post",a,b,w,t,Vector3.BACK,{"ends":[false,false],"snug":false,"tone":rng.randf_range(1.,1.12),"ease":.013})
 var y=(b-a).normalized()
 fence((a+b)*.5,Vector3(w,a.distance_to(b),t),Basis(y.cross(Vector3.BACK),y,Vector3.BACK))

func gable():
 knives=[Plane(Vector3(-PITCH,-1,0),-PITCH+.01),Plane(Vector3(PITCH,-1,0),-PITCH+.01),Plane(Vector3.UP,0.)]
 boards(-1.,1.,null,8)
 fence(Vector3(0,.32,0),Vector3(2,.64,.132))
 truss(Vector3(0,.10,0),Vector3(0,.64,0),.14,.22)
 for s in [-1.,1.]: truss(Vector3(s*.40,.06,0),Vector3(s*.10,.44,0),.105,.20)
 knives=[]
 hew("beam",Vector3(-1,.065,0),Vector3(1,.065,0),.15,.23,Vector3.BACK,{"tone":.98})
 fence(Vector3(0,.07,0),Vector3(2,.14,.23))
 var long=sqrt(1.28*1.28+.8*.8)
 for s in [-1.,1.]: rake(Vector3(s*.64,.315,.16),-s*atan(PITCH),long,s>0.)
 pose=Transform3D(Basis.IDENTITY,Vector3(0,.75,0))
 ridge(Vector3(0,0,0),Vector3(0,0,.44))
 pose=Transform3D.IDENTITY

func slope(s): # s is the side the peak is on
 knives=[Plane(Vector3(s*PITCH,-1,0),-PITCH+.012),Plane(Vector3.UP,0.)]
 boards(-1.,1.,null,8)
 fence(Vector3(0,.63,0),Vector3(2,1.26,.132))
 truss(Vector3(s*.92,.10,0),Vector3(s*.92,1.24,0),.15,.22)
 truss(Vector3(s*.16,.08,0),Vector3(s*.82,.84,0),.12,.20)
 truss(Vector3(s*.02,.10,0),Vector3(s*.02,.70,0),.11,.205)
 knives=[]
 hew("beam",Vector3(-1,.065,0),Vector3(1,.065,0),.15,.23,Vector3.BACK,{"tone":.98})
 fence(Vector3(0,.07,0),Vector3(2,.14,.23))
 rake(Vector3(-s*.15,.63625,.16),s*atan(PITCH),sqrt(2.3*2.3+1.4375*1.4375),s<0.)
