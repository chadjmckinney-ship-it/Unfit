extends "res://art/carve.gd"
# The Glass Flats brick set, after Eve's kit sheet of 2026-12-27. Bakes models/fired_*.res.
# Run: godot --headless --path . -s art/fired.gd -- [wall_0 vault arch ...]
# Every brick, paver and tile is laid as its own piece on one lattice, so joints run on from piece to piece.
# Walls stand on the 2 m grid at build.gd's 2.5 m, between piers that the joints share.
const BL=.25      # a brick and its joint, along the wall
const BH=.10      # a course
const JOINT=.012
const PROUD=.007  # how far a brick stands out of its mortar
const BEVEL=.005
const T=.25       # wall thickness
const PIER=.35
const PLINTH=.20
const WALL_H=2.5
# The roof takes build.gd's slope and deck, so it sits on the same joints as the timber and Outpost roofs
const PITCH=.625
const DECK=.105
const JOBS=["pier","pier_shod","pier_half","wall_0","wall_1","half_wall","half_up","doorway","window","arch","fanlight","gable","gable_fan","slope_l","slope_r","roof","roof_eave","roof_top","roof_ridge","roof_outer","roof_inner","footing","floor","chimney","rod","stack"]
const VARY={"kiln":1.,"buff":.55,"tile":.32}
var ang=atan(PITCH)
var LONG=2./cos(ang) # the slope over one bay
var COURSE=LONG/9.   # nine courses of tile to a bay, so courses run on from roof to roof
var TILES={}
# The ridge is Eve's low vault, kept for the top of the roof: the radius of its tiled face, the height of its
# centre, and half the angle it turns through. It meets a slope at each side of its bay.
const RISE=.42
var RT=(1.+RISE*RISE)/(2.*RISE)
var RY=DECK+RISE-RT
var RA=asin(1./RT)
# How fast the turn of a rounded roof corner widens from its point
const ROUND=.22
var X=1.-PIER*.5+.01 # walls run this far, a little way into the piers

func c(a,b,d): return Color(a,b,d)
func _init():
 skins={
  "kiln":[17,.5,c(.88,.82,.80)],"soot":[17,.5,c(.30,.27,.27)],"clay":[17,.6,c(.66,.50,.44)],"buff":[18,.5,c(1.,1.,1.)],
  "tile":[19,.6,c(1.,1.,1.)],"white":[19,.25,c(1.30,1.30,1.27)],"ironstone":[20,.8,c(1.,1.,1.)],"mortar":[21,.4,c(1.,1.,1.)],
  "iron":[3,.5,c(.58,.58,.63)],"rivet":[3,.3,c(1.05,1.03,1.02)],"cinder":[16,1.14,c(.47,.42,.45)],"cut":[10,1.,c(.42,.37,.37)],
  "gap":[21,.4,c(.30,.28,.27)],"glass":[0,1.,c(1.,1.,1.)]}
 TILES={"key":"tile","long":.25,"high":COURSE,"joint":.010,"proud":.010,"bevel":.006,"lap":.014,"gap":"gap"}
 # Mortar is never thinned out where a brick hides most of it
 coarse={21:.30}
 work()

func work():
 var want=Array(OS.get_cmdline_user_args())
 for name in JOBS:
  if not want.is_empty() and name not in want: continue
  start(name)
  solid=false
  var ground=true
  match name:
   "pier": p_pier(WALL_H,false)
   "pier_shod": p_pier(WALL_H,true)
   "pier_half": p_pier(WALL_H*.5,false,true)
   "wall_0","wall_1": p_wall()
   "half_wall": p_half_wall()
   "doorway": p_doorway()
   "window": p_window()
   "arch": p_arch()
   "half_up": p_half_up()
   "fanlight": p_fanlight()
   "gable": p_gable(false)
   "gable_fan": p_gable(true)
   "slope_l": p_slope_wall(-1.)
   "slope_r": p_slope_wall(1.)
   "roof":
    p_roof()
    ground=false
   "roof_eave":
    p_roof_eave()
    ground=false
   "roof_top":
    p_roof_top()
    ground=false
   "roof_ridge":
    p_roof_ridge()
    ground=false
   "roof_outer":
    p_corner(false)
    ground=false
   "roof_inner":
    p_corner(true)
    ground=false
   "footing":
    p_footing()
    ground=false
   "floor":
    p_floor()
    ground=false
   "chimney":
    p_chimney()
    ground=false
   "rod": p_rod()
   "stack": p_stack()
  knives=[]
  pose=Transform3D.IDENTITY
  await bake("fired_"+name,.30,0.,[],false,{},ground)
 quit()

# ---- the tools ----

static func box8(lo,hi): return range(8).map(func(k): return Vector3(hi.x if k&1 else lo.x,hi.y if k&2 else lo.y,hi.z if k&4 else lo.z))

# A flat face: u along it, v up it, n out of it
func plane(origin,ux,uy,n): return func(u,v): return [origin+ux*u+uy*v,n]

# Each brick takes the fire a little differently
func fired(key):
 var k=VARY.get(key,0.)
 if k==0.: return Color.WHITE
 var q=rng.randf()
 if key=="kiln" and q<.09: return Color(.64,.56,.60)*rng.randf_range(.9,1.06)
 if key=="kiln" and q<.18: return Color(1.15,1.12,1.05)
 var v=1.+rng.randf_range(-.20,.13)*k
 return Color(v,v*(1.+rng.randf_range(-.045,.03)*k),v*(1.+rng.randf_range(-.06,.04)*k))

func knife(surf,cutter):
 var a=surf.call(cutter[0].x,cutter[0].y)[0]
 var b=surf.call(cutter[0].x+cutter[1].x*.01,cutter[0].y+cutter[1].y*.01)[0]
 var n=(b-a).normalized()
 return Plane(n,n.dot(a))

# What a brick lattice keeps beyond a circle in the face, or within one: 1 all of it, 0 none, or where to cut
func outside(mid,r): return func(lo,hi):
 var inner=0
 for q in [lo,Vector2(hi.x,lo.y),hi,Vector2(lo.x,hi.y)]:
  if q.distance_to(mid)<r: inner+=1
 if inner==0: return 1
 if inner==4: return 0
 var d=((lo+hi)*.5-mid).normalized()
 return [mid+d*r,d]

func within(mid,r): return func(lo,hi):
 var inner=0
 for q in [lo,Vector2(hi.x,lo.y),hi,Vector2(lo.x,hi.y)]:
  if q.distance_to(mid)<r: inner+=1
 if inner==4: return 1
 if inner==0: return 0
 var d=((lo+hi)*.5-mid).normalized()
 return [mid+d*r,-d]

# Keep only what both rules keep. Where both would cut the same brick it is left out and pointed up instead.
func both(a,b): return func(lo,hi):
 var x=a.call(lo,hi)
 if x is int and x==0: return 0
 var y=b.call(lo,hi)
 if y is int and y==0: return 0
 if x is int: return y
 if y is int: return x
 return 0

# A plain sheet on a surface, h off it
func sheet(key,surf,u0,u1,v0,v1,nu=1,nv=1,h=0.,keep=null,shade=1.):
 use(key)
 var base=knives
 for j in nv:
  for i in nu:
   var a=Vector2(lerpf(u0,u1,float(i)/nu),lerpf(v0,v1,float(j)/nv))
   var b=Vector2(lerpf(u0,u1,float(i+1)/nu),lerpf(v0,v1,float(j+1)/nv))
   var verdict=1 if keep==null else keep.call(a,b)
   if verdict is int and verdict==0: continue
   if verdict is Array: knives=base+[knife(surf,verdict)]
   var q=[a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]
   var s=q.map(func(w): return surf.call(w.x,w.y))
   quad(s.map(func(w): return w[0]+w[1]*h),s.map(func(w): return w[1]),q,[shade,shade,shade,shade])
   knives=base

# Bricks in courses over part of a surface. The lattice starts at u_from and v_from, so faces that meet agree.
# wrap says which edges of the part (u0, u1, v0, v1) are outside corners, where the brick runs on to meet the next face.
func lay(surf,u0,u1,v0,v1,o={}):
 var long=o.get("long",BL)
 var high=o.get("high",BH)
 var bond=o.get("bond",.5)
 var uf=o.get("u_from",0.)
 var vf=o.get("v_from",0.)
 var keep=o.get("keep",null)
 var row=floori((v0-vf)/high+.0001)
 while vf+row*high<v1-.0001:
  var b0=maxf(v0,vf+row*high)
  var b1=minf(v1,vf+(row+1)*high)
  var start_at=uf+(bond*long if posmod(row,2)==1 else 0.)
  var k=floori((u0-start_at)/long+.0001)
  while start_at+k*long<u1-.0001:
   var a0=maxf(u0,start_at+k*long)
   var a1=minf(u1,start_at+(k+1)*long)
   if a1-a0>.03 and b1-b0>.02: brick(surf,a0,a1,b0,b1,o,[u0,u1,v0,v1])
   else: sheet("mortar",surf,a0,a1,b0,b1,1,1,0.,keep,.85) # too small to cut a brick for: pointed up instead
   k+=1
  row+=1

func brick(surf,a0,a1,b0,b1,o,rect):
 var keep=o.get("keep",null)
 var verdict=1 if keep==null else keep.call(Vector2(a0,b0),Vector2(a1,b1))
 if verdict is int and verdict==0: return
 var key=o.get("key","kiln")
 var proud=o.get("proud",PROUD)
 var e=o.get("bevel",BEVEL)
 var j=o.get("joint",JOINT)*.5
 var wrap=o.get("wrap",[false,false,false,false])
 var lap=o.get("lap",0.)
 var raised=[[0,1],[1,2],[2,3],[3,0]][o.get("lap_edge",0)]
 var w=[wrap[2] and b0<=rect[2]+.0001,wrap[1] and a1>=rect[1]-.0001,wrap[3] and b1>=rect[3]-.0001,wrap[0] and a0<=rect[0]+.0001] # bottom, right, top, left
 var lo=Vector2(a0-proud if w[3] else a0+j,b0-proud if w[0] else b0+j)
 var hi=Vector2(a1+proud if w[1] else a1-j,b1+proud if w[2] else b1-j)
 e=minf(e,minf(hi.x-lo.x,hi.y-lo.y)*.3)
 var il=Vector2(lo.x if w[3] else lo.x+e,lo.y if w[0] else lo.y+e)
 var ih=Vector2(hi.x if w[1] else hi.x-e,hi.y if w[2] else hi.y-e)
 var out=[lo,Vector2(hi.x,lo.y),hi,Vector2(lo.x,hi.y)]
 var inn=[il,Vector2(ih.x,il.y),ih,Vector2(il.x,ih.y)]
 use(key)
 tone*=fired(key)
 var tip=rng.randf_range(-.0010,.0014)
 var P=[]
 var N=[]
 var B=[]
 for i in 4:
  var s=surf.call(inn[i].x,inn[i].y)
  var on_corner=w[i] or w[(i+3)%4]
  P.append(s[0]+s[1]*((proud if on_corner else proud+tip+rng.randf_range(-.0008,.0008))+(lap if i in raised else 0.)))
  N.append(s[1])
  B.append(surf.call(out[i].x,out[i].y)[0])
 var base=knives
 if verdict is Array: knives=base+[knife(surf,verdict)]
 quad(P,N,inn)
 for i in 4:
  if w[i]: continue
  var k=(i+1)%4
  var g=(B[k]-B[i]).cross(P[i]-B[i]).normalized()
  if g.dot(N[i])<0.: g=-g
  quad([B[i],B[k],P[k],P[i]],[g,g,(g+N[k]).normalized(),(g+N[i]).normalized()],[out[i],out[k],inn[k],inn[i]],[.80,.80,.96,.96])
 # Its share of the joint, out to where the next brick's begins
 var cell=[Vector2(lo.x if w[3] else a0,lo.y if w[0] else b0),Vector2(hi.x if w[1] else a1,lo.y if w[0] else b0),Vector2(hi.x if w[1] else a1,hi.y if w[2] else b1),Vector2(lo.x if w[3] else a0,hi.y if w[2] else b1)]
 var L=cell.map(func(q): return surf.call(q.x,q.y)[0])
 use(o.get("gap","mortar"))
 for i in 4:
  if w[i]: continue
  var k=(i+1)%4
  quad([L[i],L[k],B[k],B[i]],[N[i],N[k],N[k],N[i]],[cell[i],cell[k],out[k],out[i]],[.86,.86,.86,.86])
 knives=base

# A loose brick, tile or paver with eased edges
func unit(key,center,size,turn_by=Basis.IDENTITY,ease=.006):
 var kept=skins[key]
 skins[key]=[kept[0],kept[1],kept[2]*fired(key)]
 board(key,center,size,ease,turn_by,1.15)
 skins[key]=kept

# A course of dressed ironstone between two corners, split into count stones along one axis
func blocks(lo,hi,count,along=0,wear=.012):
 var cuts=[lo[along]]
 for i in range(1,count): cuts.append(lerpf(lo[along],hi[along],(i+rng.randf_range(-.16,.16))/count))
 cuts.append(hi[along])
 for i in count:
  var a=lo
  var b=hi
  a[along]=cuts[i]+(.004 if i>0 else 0.)
  b[along]=cuts[i+1]-(.004 if i<count-1 else 0.)
  stone(box8(a,b),rng.randf_range(.84,1.14),wear,"ironstone",.005)

# The same course squared up with eased edges and nothing more: for the courses below the deck, which nobody studies
func dressed(lo,hi,count,along=0):
 var cuts=[lo[along]]
 for i in range(1,count): cuts.append(lerpf(lo[along],hi[along],(i+rng.randf_range(-.16,.16))/count))
 cuts.append(hi[along])
 for i in count:
  var a=lo
  var b=hi
  a[along]=cuts[i]+(.004 if i>0 else 0.)
  b[along]=cuts[i+1]-(.004 if i<count-1 else 0.)
  var kept=skins["ironstone"]
  skins["ironstone"]=[kept[0],kept[1],kept[2]*rng.randf_range(.84,1.14)]
  board("ironstone",(a+b)*.5,b-a,.012,Basis.IDENTITY,1.2)
  skins["ironstone"]=kept

# A rivet head with fewer faces than carve.gd's: this set has hundreds of them
func rivet(at,out,r=.0125,key="rivet"):
 solid=false
 turn(key,[Vector2(r*1.25,-.002),Vector2(r*1.2,.002),Vector2(r*.8,r*.55),Vector2(0,r*.85)],at,out,7)

# A wall face of this piece: side 1 is the front (+z), -1 the back. The lattice starts at the piece's own edge on both.
func face(side,x0,x1,y0,y1,o={},thick=T):
 var z=(thick*.5-PROUD)*side
 if side>0.: lay(plane(Vector3(-1,0,z),Vector3.RIGHT,Vector3.UP,Vector3.BACK),x0+1.,x1+1.,y0,y1,o)
 else: lay(plane(Vector3(1,0,z),Vector3.LEFT,Vector3.UP,Vector3.FORWARD),1.-x1,1.-x0,y0,y1,o)

# The top of a wall between x0 and x1: headers laid across it
func top(x0,x1,y,thick=T):
 lay(plane(Vector3(x0,y-PROUD,thick*.5-PROUD),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),0.,x1-x0,0.,thick-PROUD*2.,{"long":BL*.5,"high":thick,"bond":0.,"u_from":-1.-x0,"wrap":[false,false,true,true]})

# The inside of an opening: a jamb at x facing way (1 or -1), between y0 and y1
func jamb(x,way,y0,y1):
 if way>0.: lay(plane(Vector3(x-PROUD,0,T*.5-PROUD),Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),0.,T-PROUD*2.,y0,y1,{"long":BL*.5,"wrap":[true,true,false,false]})
 else: lay(plane(Vector3(x+PROUD,0,-T*.5+PROUD),Vector3.BACK,Vector3.UP,Vector3.LEFT),0.,T-PROUD*2.,y0,y1,{"long":BL*.5,"wrap":[true,true,false,false]})

# The underside of a lintel between x0 and x1
func soffit(x0,x1,y,long=.104):
 lay(plane(Vector3(x0,y+PROUD,-T*.5+PROUD),Vector3.RIGHT,Vector3.BACK,Vector3.DOWN),0.,x1-x0,0.,T-PROUD*2.,{"long":long,"high":T,"bond":0.,"wrap":[false,false,true,true]})

# Bricks stood on end over an opening, both faces, with the ordinary courses either side of them
func lintel(x0,x1,y0,y1,count):
 var long=(x1-x0)/count
 for side in [1.,-1.]:
  var from=x0+1. if side>0. else 1.-x1
  face(side,x0,x1,y0,y1,{"long":long,"high":y1-y0,"bond":0.,"u_from":from,"v_from":y0})
  face(side,-X,x0,y0,y1)
  face(side,x1,X,y0,y1)

func hard_hex(k):
 if not hard.has(part): hard[part]=PackedVector3Array()
 for f in [[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]]:
  for t in [[0,1,2],[0,2,3]]:
   for i in t: hard[part].append(pose*k[f[i]])

# Iron bar with a row of rivets along its front
func strap(a,b,w,t,out,count):
 strut("iron",a,b,w,t,out,.003)
 rivets(a.lerp(b,.08)+out*t*.5,a.lerp(b,.92)+out*t*.5,count,out,.011)

# ---- the pieces ----

func p_pier(high,shod,cap=false):
 var h=PIER*.5
 var foot=.26 if shod else PLINTH
 for i in 4:
  var b=Basis(Vector3.UP,i*PI*.5)
  lay(plane(b*Vector3(-h+PROUD,0,h-PROUD),b*Vector3.RIGHT,Vector3.UP,b*Vector3.BACK),0.,PIER-PROUD*2.,foot,high,{"u_from":-PROUD,"wrap":[true,true,false,false]})
 if cap:
  # A tile to shed the rain
  unit("tile",Vector3(0,high+.02,0),Vector3(PIER+.07,.04,PIER+.07),Basis.IDENTITY,.010)
  fence(Vector3(0,high+.02,0),Vector3(PIER+.07,.04,PIER+.07))
 else:
  lay(plane(Vector3(-h+PROUD,high-PROUD,h-PROUD),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),0.,PIER-PROUD*2.,0.,PIER-PROUD*2.,{"long":PIER*.5,"high":PIER*.5,"u_from":-PROUD,"v_from":-PROUD,"wrap":[true,true,true,true]})
 if shod:
  # An iron shoe keeps the damp and the buggy off the brick
  board("iron",Vector3(0,.125,0),Vector3(PIER+.05,.25,PIER+.05),.006)
  board("iron",Vector3(0,.245,0),Vector3(PIER+.085,.035,PIER+.085),.007)
  board("iron",Vector3(0,.02,0),Vector3(PIER+.10,.04,PIER+.10),.007)
  for i in 4:
   var b=Basis(Vector3.UP,i*PI*.5)
   for q in [Vector2(-.11,.085),Vector2(.11,.085),Vector2(-.11,.185),Vector2(.11,.185)]: rivet(b*Vector3(q.x,q.y,h+.025),b*Vector3.BACK,.012)
  fence(Vector3(0,.13,0),Vector3(PIER+.09,.26,PIER+.09))
 else:
  stone(box8(Vector3(-h-.03,0,-h-.03),Vector3(h+.03,PLINTH,h+.03)),1.,.014,"ironstone",.005)
  fence(Vector3(0,PLINTH*.5,0),Vector3(PIER+.06,PLINTH,PIER+.06))
 fence(Vector3(0,high*.5,0),Vector3(PIER,high,PIER))

func p_wall():
 for side in [1.,-1.]: face(side,-X,X,PLINTH,WALL_H)
 top(-X,X,WALL_H)
 blocks(Vector3(-X,0,-T*.5-.03),Vector3(X,PLINTH,T*.5+.03),4)
 fence(Vector3(0,WALL_H*.5,0),Vector3(2.,WALL_H,T))
 fence(Vector3(0,PLINTH*.5,0),Vector3(2.,PLINTH,T+.06))

func p_half_wall():
 var high=WALL_H*.5
 for side in [1.,-1.]: face(side,-X,X,PLINTH,high-BH)
 # Bricks on edge across the top
 for i in 16: unit("kiln",Vector3(-X+(i+.5)*X/8.,high-BH*.5,0),Vector3(X/8.-.010,BH,T+.05))
 board("mortar",Vector3(0,high-BH*.5,0),Vector3(X*2.-.012,BH-.003,T+.026),.001)
 blocks(Vector3(-X,0,-T*.5-.03),Vector3(X,PLINTH,T*.5+.03),4)
 fence(Vector3(0,high*.5,0),Vector3(2.,high,T))
 fence(Vector3(0,PLINTH*.5,0),Vector3(2.,PLINTH,T+.06))
 fence(Vector3(0,high-BH*.5,0),Vector3(2.,BH,T+.05))

func p_doorway():
 # A door under the same low arched head as the windows, with a fan of Stormglass over it
 var w=.5
 var spring=2.1
 var sg=.20
 var crown=spring+sg
 var rw=(w*w+sg*sg)/(2.*sg)
 var wy=crown-rw
 var aw=asin(w/rw)
 var ring=.11
 var winc=Vector2(1.,wy)
 for side in [1.,-1.]:
  face(side,-X,-w,PLINTH,spring)
  face(side,w,X,PLINTH,spring)
  face(side,-X,X,spring,WALL_H,{"keep":outside(winc,rw+ring+JOINT*.4)})
  var z=(T*.5-PROUD)*side
  var out=Vector3.BACK*side
  var polar=func(u,v):
   var a=u/rw
   return [Vector3(sin(a)*(rw+v),wy+cos(a)*(rw+v),z),out]
  knives=[Plane(Vector3.UP,spring)]
  lay(polar,-(aw+.2)*rw,(aw+.2)*rw,0.,ring,{"long":.1,"high":ring,"bond":0.})
  knives=[]
  var behind=plane(Vector3(-side,0,z-.002*side),Vector3.RIGHT*side,Vector3.UP,out)
  sheet("mortar",behind,1.-X,1.+X,spring,WALL_H,12,4,0.,outside(winc,rw+.004),.8)
 top(-X,X,WALL_H)
 jamb(-w,1.,PLINTH,spring)
 jamb(w,-1.,PLINTH,spring)
 var under=func(u,v):
  var a=v/(rw+PROUD)
  return [Vector3(sin(a)*(rw+PROUD),wy+cos(a)*(rw+PROUD),T*.5-PROUD-u),Vector3(-sin(a),-cos(a),0)]
 knives=[Plane(Vector3.UP,spring)]
 lay(under,0.,T-PROUD*2.,-(aw+.1)*rw,(aw+.1)*rw,{"long":T,"high":.1,"bond":0.,"wrap":[true,true,false,false]})
 knives=[]
 blocks(Vector3(-X,0,-T*.5-.03),Vector3(-w,PLINTH,T*.5+.03),1)
 blocks(Vector3(w,0,-T*.5-.03),Vector3(X,PLINTH,T*.5+.03),1)
 stone(box8(Vector3(-w,-.03,-T*.5-.03),Vector3(w,.022,T*.5+.03)),.95,.008,"ironstone",.003)
 # Cinderwood lining for the door to close against. Its head is the bar the fan stands on.
 for x in [-1.,1.]: board("cinder",Vector3(x*(w-.03),1.045,0),Vector3(.06,2.05,.15),.006)
 board("cinder",Vector3(0,spring-.03,0),Vector3(w*2.,.06,.15),.006)
 var hub=Vector3(0,spring+.02,0)
 var tip=func(a): return Vector3(sin(a)*(rw-.02),wy+cos(a)*(rw-.02),0)
 board("iron",Vector3(0,spring+.012,0),Vector3(w*2.-.02,.024,.04),.003)
 var rim=[]
 for i in 21: rim.append(tip.call(lerpf(-aw+.03,aw-.03,i/20.)))
 tube("iron",rim,.017,6)
 turn("iron",[Vector2(0,-.026),Vector2(.036,-.026),Vector2(.043,-.015),Vector2(.043,.015),Vector2(.036,.026),Vector2(0,.026)],hub,Vector3.BACK,12)
 for f in [-.66,-.33,0.,.33,.66]:
  var end=tip.call(aw*f)
  strut("iron",hub.lerp(end,.16),end,.015,.028,Vector3.BACK,.003)
 for i in 20:
  var q=[hub,hub,tip.call(lerpf(-aw,aw,(i+1.)/20.)),tip.call(lerpf(-aw,aw,i/20.))]
  pane(q,q.map(func(p): return Vector2(p.x/(2.*w)+.5,1.-(p.y-spring)/sg)))
 lantern(Vector3(.69,1.74,T*.5))
 for x in [-1.,1.]: fence(Vector3(x*(1.+w)*.5,crown*.5,0),Vector3(1.-w,crown,T))
 fence(Vector3(0,(crown+WALL_H)*.5,0),Vector3(2.,WALL_H-crown,T))
 fence(Vector3(0,(spring+crown)*.5,0),Vector3(w*2.,crown-spring,.04))
 for x in [-1.,1.]: fence(Vector3(x*(w-.03),1.045,0),Vector3(.06,2.05,.15))
 fence(Vector3(0,spring-.03,0),Vector3(w*2.,.06,.15))
 fence(Vector3(.69,1.74,T*.5+.13),Vector3(.13,.30,.26))
 # The door hangs on the left lining. It is a part of its own, with the hinge line at its origin.
 part="leaf"
 var wide=w*2.-.13
 var tall=2.0
 for i in 5:
  var kept=skins["cinder"]
  skins["cinder"]=[kept[0],kept[1],kept[2]*rng.randf_range(.86,1.12)]
  board("cinder",Vector3((i+.5)*wide/5.,.025+tall*.5,0),Vector3(wide/5.-.004,tall,.042),.005)
  skins["cinder"]=kept
 # A thin core behind the planks, so no light shows between them
 board("cinder",Vector3(wide*.5,.025+tall*.5,0),Vector3(wide-.012,tall-.012,.018),.002)
 for y in [.42,1.62]:
  board("cinder",Vector3(wide*.5,y,-.034),Vector3(wide-.05,.09,.026),.005)
  strap(Vector3(-.012,y,.027),Vector3(wide-.05,y,.027),.062,.009,Vector3.BACK,6)
  turn("iron",[Vector2(0,-.055),Vector2(.019,-.055),Vector2(.019,.055),Vector2(0,.055)],Vector3(-.014,y,.03),Vector3.UP,10)
 board("iron",Vector3(wide-.10,1.04,.024),Vector3(.055,.15,.006),.002)
 hoop("iron",Vector3(wide-.10,1.02,.036),Vector3.BACK,.042,.007,18,6)
 fence(Vector3(wide*.5,.025+tall*.5,0),Vector3(wide,tall,.05))
 part="main"

func lantern(at):
 # A caged lamp on an iron arm
 strut("iron",at+Vector3(0,.20,0),at+Vector3(0,.23,.15),.022,.022,Vector3.UP,.003)
 board("iron",at+Vector3(0,.17,-.004)+Vector3(0,0,.01),Vector3(.05,.13,.012),.003)
 tube("iron",[at+Vector3(0,.215,.13),at+Vector3(0,.16,.13)],.006,6)
 var mid=at+Vector3(0,0,.13)
 turn("iron",[Vector2(0,.155),Vector2(.035,.15),Vector2(.062,.115),Vector2(.066,.105),Vector2(0,.105)],mid,Vector3.UP,4)
 board("iron",mid+Vector3(0,-.10,0),Vector3(.105,.02,.105),.004)
 for x in [-1.,1.]:
  for z in [-1.,1.]: tube("iron",[mid+Vector3(x*.046,-.09,z*.046),mid+Vector3(x*.046,.108,z*.046)],.0055,5)
 use("glass")
 shift=Vector2.ZERO
 glow=2.
 for i in 4:
  var b=Basis(Vector3.UP,i*PI*.5)
  var q=[Vector3(-.04,-.09,.04),Vector3(.04,-.09,.04),Vector3(.04,.105,.04),Vector3(-.04,.105,.04)].map(func(v): return mid+b*v)
  var n=b*Vector3.BACK
  quad(q,[n,n,n,n],[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)])
 glow=0.

func p_window():
 # Four panes under a low arched head, as the gable window has: a ring of bricks on edge, a small fan in the arch
 var w=.375
 var sill=1.0
 var spring=1.96
 var sg=.16
 var crown=spring+sg
 var rw=(w*w+sg*sg)/(2.*sg)
 var wy=crown-rw
 var aw=asin(w/rw)
 var ring=.11
 var winc=Vector2(1.,wy)
 for side in [1.,-1.]:
  face(side,-X,X,PLINTH,sill-BH)
  face(side,-X,-.5,sill-BH,sill)
  face(side,.5,X,sill-BH,sill)
  face(side,-X,-w,sill,spring)
  face(side,w,X,sill,spring)
  face(side,-X,X,spring,WALL_H,{"keep":outside(winc,rw+ring+JOINT*.4)})
  var z=(T*.5-PROUD)*side
  var out=Vector3.BACK*side
  var polar=func(u,v):
   var a=u/rw
   return [Vector3(sin(a)*(rw+v),wy+cos(a)*(rw+v),z),out]
  knives=[Plane(Vector3.UP,spring)]
  lay(polar,-(aw+.25)*rw,(aw+.25)*rw,0.,ring,{"long":.094,"high":ring,"bond":0.})
  knives=[]
  var behind=plane(Vector3(-side,0,z-.002*side),Vector3.RIGHT*side,Vector3.UP,out)
  sheet("mortar",behind,1.-X,1.+X,spring,WALL_H,12,5,0.,outside(winc,rw+.004),.8)
 top(-X,X,WALL_H)
 # The sill: bricks on edge, standing out to throw the rain clear
 for i in 10: unit("kiln",Vector3(-.5+(i+.5)*.1,sill-BH*.5,0),Vector3(.090,BH,T+.07))
 board("mortar",Vector3(0,sill-BH*.5,0),Vector3(1.-.012,BH-.003,T+.046),.001)
 jamb(-w,1.,sill,spring)
 jamb(w,-1.,sill,spring)
 var under=func(u,v):
  var a=v/(rw+PROUD)
  return [Vector3(sin(a)*(rw+PROUD),wy+cos(a)*(rw+PROUD),T*.5-PROUD-u),Vector3(-sin(a),-cos(a),0)]
 knives=[Plane(Vector3.UP,spring)]
 lay(under,0.,T-PROUD*2.,-(aw+.1)*rw,(aw+.1)*rw,{"long":T,"high":.094,"bond":0.,"wrap":[true,true,false,false]})
 knives=[]
 blocks(Vector3(-X,0,-T*.5-.03),Vector3(X,PLINTH,T*.5+.03),4)
 # Iron casement set in the middle of the wall: four panes of Stormglass, and the fan over them
 var y0=sill+.003
 var mid=(y0+spring)*.5
 for x in [-1.,1.]: board("iron",Vector3(x*(w-.018),mid,0),Vector3(.036,spring-y0,.04),.004)
 board("iron",Vector3(0,y0+.018,0),Vector3(w*2.-.07,.036,.04),.004)
 board("iron",Vector3(0,spring,0),Vector3(w*2.-.03,.036,.04),.004)
 board("iron",Vector3(0,mid,0),Vector3(.024,spring-y0-.05,.03),.003)
 board("iron",Vector3(0,mid,0),Vector3(w*2.-.07,.024,.03),.003)
 for px in [-1.,1.]:
  for py in [-1.,1.]:
   var lo=Vector2(.012 if px>0. else -w+.036,mid+.012 if py>0. else y0+.036)
   var hi=Vector2(w-.036 if px>0. else -.012,spring-.018 if py>0. else mid-.012)
   pane([Vector3(lo.x,lo.y,0),Vector3(hi.x,lo.y,0),Vector3(hi.x,hi.y,0),Vector3(lo.x,hi.y,0)],[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)])
 var hub=Vector3(0,spring+.018,0)
 var tip=func(a): return Vector3(sin(a)*(rw-.018),wy+cos(a)*(rw-.018),0)
 var rim=[]
 for i in 17: rim.append(tip.call(lerpf(-aw+.03,aw-.03,i/16.)))
 tube("iron",rim,.016,6)
 turn("iron",[Vector2(0,-.024),Vector2(.03,-.024),Vector2(.036,-.014),Vector2(.036,.014),Vector2(.03,.024),Vector2(0,.024)],hub,Vector3.BACK,12)
 for f in [-.56,0.,.56]:
  var end=tip.call(aw*f)
  strut("iron",hub.lerp(end,.2),end,.014,.026,Vector3.BACK,.003)
 for i in 16:
  var q=[hub,hub,tip.call(lerpf(-aw,aw,(i+1.)/16.)),tip.call(lerpf(-aw,aw,i/16.))]
  pane(q,q.map(func(p): return Vector2(p.x/(2.*w)+.5,1.-(p.y-spring)/sg)))
 # Shutters folded back against the front of the wall. They close over the four panes and leave the fan clear.
 var z=T*.5+.03
 for x in [-1.,1.]:
  for i in 3:
   var kept=skins["cinder"]
   skins["cinder"]=[kept[0],kept[1],kept[2]*rng.randf_range(.86,1.12)]
   board("cinder",Vector3(x*(w+.012+(i+.5)*.118),(sill+spring)*.5,z),Vector3(.114,spring-sill-.02,.032),.005)
   skins["cinder"]=kept
  for y in [sill+.2,spring-.2]:
   var a=Vector3(x*(w+.005),y,z+.020)
   var b=Vector3(x*(w+.345),y,z+.020)
   strap(a if x>0. else b,b if x>0. else a,.05,.008,Vector3.BACK,4)
   turn("iron",[Vector2(0,-.04),Vector2(.014,-.04),Vector2(.014,.04),Vector2(0,.04)],Vector3(x*(w+.002),y,z+.012),Vector3.UP,8)
  fence(Vector3(x*(w+.19),(sill+spring)*.5,z),Vector3(.37,spring-sill,.045))
 fence(Vector3(0,(sill-BH)*.5,0),Vector3(2.,sill-BH,T))
 fence(Vector3(0,sill-BH*.5,0),Vector3(2.,BH,T+.07))
 for x in [-1.,1.]: fence(Vector3(x*(1.+w)*.5,(sill+crown)*.5,0),Vector3(1.-w,crown-sill,T))
 fence(Vector3(0,(crown+WALL_H)*.5,0),Vector3(2.,WALL_H-crown,T))
 fence(Vector3(0,(sill+crown)*.5,0),Vector3(w*2.,crown-sill,.04))
 fence(Vector3(0,PLINTH*.5,0),Vector3(2.,PLINTH,T+.06))

# A sheet of Stormglass, seen from both sides
func pane(q,uv):
 use("glass")
 shift=Vector2.ZERO
 quad(q.map(func(v): return v+Vector3(0,0,.004)),[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],uv)
 quad(q.map(func(v): return v-Vector3(0,0,.004)),[Vector3.FORWARD,Vector3.FORWARD,Vector3.FORWARD,Vector3.FORWARD],uv)

func p_arch():
 # A low arch from pier to pier: two rings of bricks on edge, ordinary courses above
 var half=1.-PIER*.5
 var spring=1.85
 var lift=.30
 var ri=(half*half+lift*lift)/(2.*lift)
 var mid=Vector3(0,spring+lift-ri,0)
 var ring=.24
 var reach=asin(X/ri)+.14
 var ends=[Plane(Vector3.LEFT,-X),Plane(Vector3.RIGHT,-X)]
 for side in [1.,-1.]:
  var z=(T*.5-PROUD)*side
  var out=Vector3.BACK*side
  var polar=func(u,v):
   var a=u/ri
   return [Vector3(sin(a)*(ri+v),mid.y+cos(a)*(ri+v),z),out]
  knives=ends
  lay(polar,-reach*ri,reach*ri,0.,ring,{"long":.1045,"high":ring*.5,"nu":28,"u_from":.0})
  knives=[]
  face(side,-X,X,spring+.2,WALL_H,{"keep":outside(Vector2(1.,mid.y),ri+ring+JOINT*.4)})
  var behind=plane(Vector3(-side,0,z-.002*side),Vector3.RIGHT*side,Vector3.UP,out)
  sheet("mortar",behind,1.-X,1.+X,spring-.02,WALL_H,16,6,0.,outside(Vector2(1.,mid.y),ri+.004),.8)
 # Underneath, each brick shows its whole length
 var under=func(u,v):
  var a=v/(ri+PROUD)
  return [Vector3(sin(a)*(ri+PROUD),mid.y+cos(a)*(ri+PROUD),T*.5-PROUD-u),Vector3(-sin(a),-cos(a),0)]
 knives=ends
 lay(under,0.,T-PROUD*2.,-reach*ri,reach*ri,{"long":T,"high":.1045,"bond":0.,"nv":28,"wrap":[true,true,false,false]})
 knives=[]
 top(-X,X,WALL_H)
 var n=16
 for i in n:
  var x0=lerpf(-1.,1.,float(i)/n)
  var x1=lerpf(-1.,1.,float(i+1)/n)
  var y0=mid.y+sqrt(ri*ri-x0*x0) if absf(x0)<half else spring
  var y1=mid.y+sqrt(ri*ri-x1*x1) if absf(x1)<half else spring
  hard_hex([Vector3(x0,y0,-T*.5),Vector3(x1,y1,-T*.5),Vector3(x0,WALL_H,-T*.5),Vector3(x1,WALL_H,-T*.5),Vector3(x0,y0,T*.5),Vector3(x1,y1,T*.5),Vector3(x0,WALL_H,T*.5),Vector3(x1,WALL_H,T*.5)])

# ---- the roof ----

func lean(yaw,at): pose=Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,ang),at)

func cinder(center,size,ease=.005,turn_by=Basis.IDENTITY):
 var kept=skins["cinder"]
 skins["cinder"]=[kept[0],kept[1],kept[2]*rng.randf_range(.86,1.12)]
 board("cinder",center,size,ease,turn_by)
 skins["cinder"]=kept

# Tiles on boards on rafters, in the slope's own frame: x across it, z down it. line is where the bay's low edge
# lies, which is where the courses are counted from.
func slope(x0,x1,z0,z1,line,rafters,boards=true,tiles=true):
 if boards:
  var n=maxi(1,roundi((z1-z0)/.26))
  for i in n: cinder(Vector3((x0+x1)*.5,-.024,lerpf(z0,z1,(i+.5)/n)),Vector3(x1-x0,.036,(z1-z0)/n-.004),.004)
 for x in rafters:
  cinder(Vector3(x,-.112,(z0+z1)*.5),Vector3(.10,.14,z1-z0),.008)
  fence(Vector3(x,-.112,(z0+z1)*.5),Vector3(.10,.14,z1-z0))
 if tiles: lay(plane(Vector3(-1.,0,line),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),x0+1.,x1+1.,line-z1,line-z0,TILES)
 if not boards: return
 # No daylight between the boards, from above or below
 sheet("gap",plane(Vector3(x0,-.003,z1),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),0.,x1-x0,0.,z1-z0,2,3)
 sheet("gap",plane(Vector3(x0,-.005,z0),Vector3.RIGHT,Vector3.BACK,Vector3.DOWN),0.,x1-x0,0.,z1-z0,2,3)
 # Smooth to walk on
 fence(Vector3((x0+x1)*.5,-.014,(z0+z1)*.5),Vector3(x1-x0,.064,z1-z0))

# Half-round tiles capping a ridge or a hip, each tucked under the next
func ridge_tiles(a,b,count,r=.125):
 var along=(b-a).normalized()
 var side=along.cross(Vector3.UP).normalized()
 var up=side.cross(along).normalized()
 if up.y<0.: up=-up
 var round_at=func(at,radius,sink):
  var ring=[]
  for k in 11:
   var t=lerpf(-1.80,1.80,k/10.)
   ring.append(at+(side*sin(t)+up*cos(t))*radius-up*sink)
  return ring
 for i in count:
  var p0=a.lerp(b,float(i)/count)-along*.03
  var p1=a.lerp(b,float(i+1)/count)
  var kept=skins["tile"]
  skins["tile"]=[kept[0],kept[1],kept[2]*fired("tile")]
  skin("tile",[round_at.call(p0,r*.88,.055),round_at.call(p0.lerp(p1,.5),r*.95,.055),round_at.call(p1,r*1.04,.055)],false,true,(p0+p1)*.5-up)
  # The thick edge that shows where it laps over the next
  skin("tile",[round_at.call(p1,r*1.04,.055),round_at.call(p1,r*.90,.055)],false,false,p1-along)
  skins["tile"]=kept
 # Mortar under the ends, where it would otherwise be hollow
 for e in [[a-along*.03,-1.,r*.88],[b,1.,r*1.04]]:
  use("mortar")
  var ring=round_at.call(e[0],e[2]*.92,.055)
  for k in 10: tri([e[0]-up*.07,ring[k],ring[k+1]],[along*e[1],along*e[1],along*e[1]],[Vector2(.5,.5),Vector2(k*.1,0),Vector2(k*.1+.1,0)])
 var mid=(a+b)*.5
 var y=along
 fence(mid+up*.02,Vector3(.25,a.distance_to(b),.13),Basis(side,y,side.cross(y)))

func p_roof():
 lean(0.,Vector3(0,DECK+PITCH,0))
 slope(-1.,1.,-LONG*.5,LONG*.5,LONG*.5,[-.82,-.27,.27,.82])

# The eave, shown where no roof carries on below: more tile, rafter tails, an iron drip, and a course of brick
# closing the wall up to the boards. Baked by itself so it never shades the roof it hangs from.
func p_roof_eave():
 lean(0.,Vector3(0,DECK+PITCH,0))
 slope(-1.,1.,LONG*.5,LONG*.5+.30,LONG*.5,[-.82,-.27,.27,.82])
 board("iron",Vector3(0,-.016,LONG*.5+.303),Vector3(2.,.046,.008),.002)
 pose=Transform3D.IDENTITY
 knives=[Plane(Vector3(0,-1,-PITCH),-(DECK-.046+PITCH))]
 lay(plane(Vector3(-1,0,1.+T*.5-PROUD),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,2.,0.,BH,{"v_from":-BH})
 lay(plane(Vector3(1,0,1.-T*.5+PROUD),Vector3.LEFT,Vector3.UP,Vector3.FORWARD),0.,2.,0.,BH,{"v_from":-BH})
 fence(Vector3(0,BH*.5,1.),Vector3(2.,BH,T))
 knives=[]

# The top edge, shown where nothing carries on above: capped like a ridge
func p_roof_top():
 ridge_tiles(Vector3(-1,DECK+PITCH*2.+.035,-1.+.045),Vector3(1,DECK+PITCH*2.+.035,-1.+.045),6)
 cinder(Vector3(0,DECK+PITCH*2.-.10,-1.01),Vector3(2.,.22,.035))
 fence(Vector3(0,DECK+PITCH*2.-.10,-1.01),Vector3(2.,.22,.035))

# Where along the ridge vault a point lies: u along the ridge, v round it from its -z edge
func vault(r,h=0.): return func(u,v):
 var a=v/RT-RA
 var n=Vector3(0,cos(a),sin(a))
 return [Vector3(u-1.,RY,0)+n*(r+h),n]

func vault_tiles(surf,u0,u1,o={}):
 # Nine courses round it: four lapping down each side, the middle one riding over both
 var course=RA*2.*RT/9.
 for band in [[0.,4.,{}],[4.,5.,{"lap":0.,"proud":.020}],[5.,9.,{"lap_edge":2}]]:
  var set=TILES.duplicate()
  set.merge({"high":course,"v_from":-course},true)
  set.merge(band[2],true)
  set.merge(o,true)
  lay(surf,u0,u1,band[0]*course,band[1]*course,set)

func p_roof_ridge():
 # The ridge is one bay of low vault along the top of the roof, as Eve drew the whole roof: pale tile over
 # boards on two iron ribs. A slope runs up to it on each side.
 var arc=RA*2.*RT
 vault_tiles(vault(RT),0.,2.)
 sheet("gap",vault(RT,-.003),0.,2.,0.,arc,2,12)
 var inside=func(u,v):
  var q=vault(RT,-.006).call(u,v)
  return [q[0],-q[1]]
 sheet("gap",inside,0.,2.,0.,arc,2,12)
 for i in 9:
  var a=(i+.5)/9.*RA*2.-RA
  cinder(Vector3(0,RY+cos(a)*(RT-.026),sin(a)*(RT-.026)),Vector3(2.,.036,arc/9.*(RT-.026)/RT-.004),.004,Basis(Vector3.RIGHT,a))
 for x in [-.5,.5]:
  # An iron rib inside carries the boards round the curve. Chad had the bands over the outside taken off (2026-12-28).
  var rib=[]
  for i in 25:
   var a=lerpf(-RA,RA,i/24.)
   rib.append(Vector3(x,RY+cos(a)*(RT-.062),sin(a)*(RT-.062)))
  tube("iron",rib,.017,6)
 for z in [-1.,1.]:
  cinder(Vector3(0,DECK-.125,z*.955),Vector3(2.,.13,.09),.008)
  fence(Vector3(0,DECK-.125,z*.955),Vector3(2.,.13,.09))
 for i in 12:
  var a=lerpf(-RA,RA,(i+.5)/12.)
  fence(Vector3(0,RY+cos(a)*(RT-.03),sin(a)*(RT-.03)),Vector3(2.,.085,2.*RT*tan(RA/12.)),Basis(Vector3.RIGHT,a))

# A rounded roof corner. The two slopes are flat as far as a line each side of the hip or valley, and between
# those lines the roof turns as part of a cone with its point where the hip or valley starts.
func cone(inner,h=0.):
 var s=sin(ang)
 var k=cos(ang)
 var widest=ROUND*(2.3 if not inner else 2.)
 return func(u,v):
  var f=u/widest
  var zc=1.-v*k
  var n=Vector3(s*sin(f),k,s*cos(f))
  var rho=ROUND*(1.-zc if inner else zc+1.)
  var at=Vector3(zc+rho-rho*sin(f),0,zc+rho-rho*cos(f)) if inner else Vector3(zc-rho+rho*sin(f),0,zc-rho+rho*cos(f))
  at.y=DECK+PITCH*(1.-zc)
  return [at+n*h,n]

func p_corner(inner):
 var end=1. if inner else 1.30
 var a=-1./cos(ang)
 var b=end/cos(ang)
 var widest=ROUND*(2.3 if not inner else 2.)
 for side in [1.,-1.]:
  lean(0. if side>0. else PI*.5,Vector3(0,DECK+PITCH,0))
  var left=-1. if side>0. else -end
  var right=end if side>0. else 1.
  var cut=Vector3(-side,0,(1.-ROUND)*cos(ang))*(-1. if inner else 1.)
  knives=[Plane(cut,ROUND)]
  slope(left,right,a,b,LONG*.5,[])
  knives=[Plane(cut,ROUND+.06)]
  for x in [-.82,-.27,.27,.82]: cinder(Vector3(x,-.112,(a+b)*.5),Vector3(.10,.14,b-a),.008)
  knives=[]
 pose=Transform3D.IDENTITY
 # The turn itself: tiles narrowing toward its point, boards under them
 var v0=-.30/cos(ang) if not inner else 0.
 var set=TILES.duplicate()
 set.merge({"long":widest*PI*.5/3.},true)
 lay(cone(inner),0.,widest*PI*.5,v0,LONG,set)
 sheet("gap",cone(inner,-.003),0.,widest*PI*.5,v0,LONG,4,10)
 var under=func(u,v):
  var q=cone(inner,-.030).call(u,v)
  return [q[0],-q[1]]
 sheet("cinder",under,0.,widest*PI*.5,v0,LONG,4,10)
 var peak=Vector3(-1,DECK+PITCH*2.,-1)
 var toe=Vector3(end,DECK+PITCH*(1.-end),end)
 # The rafter under the hip or valley stops short of the rounded eave
 strut("cinder",peak+Vector3.DOWN*.13,peak.lerp(toe,1. if inner else .80)+Vector3.DOWN*(.13 if inner else .26),.11,.14,Vector3.UP,.008)
 # Solid: each flat part as one triangle, the turn as a fan from its point
 if not hard.has(part): hard[part]=PackedVector3Array()
 var tip=Vector2(-1,-1) if not inner else Vector2(1,1)
 var far=end if not inner else -1.
 var rho=ROUND*absf(far-tip.x)
 var mid=Vector2(far-rho,far-rho) if not inner else Vector2(far+rho,far+rho)
 var sweep=[]
 for i in 7:
  var f=PI*.5*i/6.
  sweep.append(mid+Vector2(sin(f),cos(f))*rho*(1. if not inner else -1.))
 var flat=[[tip,Vector2(tip.x,far),sweep[0]],[tip,sweep[6],Vector2(far,tip.y)]]
 for i in 6: flat.append([tip,sweep[i],sweep[i+1]])
 for t in flat:
  for q in t:
   var y=DECK+PITCH*(1.-far) if q!=tip else DECK+PITCH*(1.-tip.x)
   hard[part].append(Vector3(q.x,y,q.y))

# The verge: the roof's edge carried out over a gable wall on a barge board. way is 1 where the slope falls
# toward +x. mid is the middle of the slope's line over this wall, long its length, foot how far its low end is.
func verge(way,mid,long):
 pose=Transform3D(Basis(Vector3.BACK,-way*ang),mid)
 var wide=T*.5+.10
 var set=TILES.duplicate()
 set.merge({"long":COURSE,"high":wide,"bond":0.,"u_from":long*.5-COURSE*9. if way>0. else -long*.5,"lap_edge":1 if way>0. else 3,"wrap":[false,false,true,false]},true)
 lay(plane(Vector3(0,0,wide),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),-long*.5,long*.5,0.,wide,set)
 cinder(Vector3(0,-.022,wide*.5),Vector3(long,.034,wide))
 cinder(Vector3(0,-.10,wide-.02),Vector3(long+.03,.15,.036))
 fence(Vector3(0,-.02,wide*.5),Vector3(long,.07,wide))
 fence(Vector3(0,-.10,wide-.02),Vector3(long,.15,.036))
 pose=Transform3D.IDENTITY

# What closes the end of the ridge vault: brick, or brick with a fan of Stormglass set in it. It stands on a wall
# or upper half wall with the roof behind it (-z). The roof's edge runs out over it as far as it does over the
# slope walls each side, on a barge board bent to the curve.
func p_gable(glazed):
 var rb=RT-.055
 var roofc=Vector2(1.,RY)
 var top=RISE+DECK
 var ends=[Plane(Vector3.LEFT,-1.),Plane(Vector3.RIGHT,-1.)]
 var wide=T*.5+.10
 # The window: a low arc over a brick sill, small enough to leave brick between it and the barge board
 var foot=BH
 var hw=.62
 var crown=RY+rb-.13
 var sg=crown-foot
 var rw=(hw*hw+sg*sg)/(2.*sg)
 var wy=crown-rw
 var aw=asin(hw/rw)
 var ring=.11
 var winc=Vector2(1.,wy)
 for side in [1.,-1.]:
  var z=(T*.5-PROUD)*side
  var out=Vector3.BACK*side
  var behind=plane(Vector3(-side,0,z-.002*side),Vector3.RIGHT*side,Vector3.UP,out)
  if not glazed:
   face(side,-1.,1.,0.,top,{"keep":within(roofc,rb-JOINT*.5)})
   sheet("mortar",behind,0.,2.,0.,top,16,6,0.,within(roofc,rb-.004),.8)
   continue
  face(side,-1.,1.,0.,foot,{"keep":within(roofc,rb-JOINT*.5)})
  face(side,-1.,1.,foot,top,{"keep":both(within(roofc,rb-JOINT*.5),outside(winc,rw+ring+JOINT*.4))})
  # A ring of bricks on edge round the head of the window
  var polar=func(u,v):
   var a=u/rw
   return [Vector3(sin(a)*(rw+v),wy+cos(a)*(rw+v),z),out]
  knives=[Plane(Vector3.UP,foot)]
  lay(polar,-(aw+.2)*rw,(aw+.2)*rw,0.,ring,{"long":.1,"high":ring,"bond":0.})
  knives=[]
  sheet("mortar",behind,0.,2.,0.,foot,8,1,0.,within(roofc,rb-.004),.8)
  sheet("mortar",behind,0.,2.,foot,top,16,6,0.,both(within(roofc,rb-.004),outside(winc,rw+.004)),.8)
 if glazed:
  # The inside of the opening: brick round the head, brick across the sill
  var under=func(u,v):
   var a=v/(rw+PROUD)
   return [Vector3(sin(a)*(rw+PROUD),wy+cos(a)*(rw+PROUD),T*.5-PROUD-u),Vector3(-sin(a),-cos(a),0)]
  knives=[Plane(Vector3.UP,foot)]
  lay(under,0.,T-PROUD*2.,-(aw+.1)*rw,(aw+.1)*rw,{"long":T,"high":.1,"bond":0.,"wrap":[true,true,false,false]})
  knives=[]
  lay(plane(Vector3(-hw,foot-PROUD,T*.5-PROUD),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),0.,hw*2.,0.,T-PROUD*2.,{"long":.1,"high":T,"bond":0.,"wrap":[false,false,true,true]})
  # The fan
  var base=foot+.022
  var hub=Vector3(0,base+.022,0)
  var tip=func(a): return Vector3(sin(a)*(rw-.022),wy+cos(a)*(rw-.022),0)
  board("iron",Vector3(0,base,0),Vector3(hw*2.-.01,.044,.05),.004)
  var rim=[]
  for i in 25: rim.append(tip.call(lerpf(-aw,aw,i/24.)))
  tube("iron",rim,.018,6)
  turn("iron",[Vector2(0,-.028),Vector2(.042,-.028),Vector2(.05,-.016),Vector2(.05,.016),Vector2(.042,.028),Vector2(0,.028)],hub,Vector3.BACK,14)
  for i in 5:
   var end=tip.call(lerpf(-aw,aw,(i+1.)/6.))
   strut("iron",hub.lerp(end,.12),end,.018,.030,Vector3.BACK,.003)
  for i in 24:
   var q=[hub,hub,tip.call(lerpf(-aw,aw,(i+1.)/24.)),tip.call(lerpf(-aw,aw,i/24.))]
   pane(q,q.map(func(p): return Vector2(p.x/(2.*hw)+.5,1.-(p.y-foot)/sg)))
 # The roof's edge: the vault's own tiles carried out over the wall, boards under them, and the barge board
 var over=func(u,v):
  var a=v/RT-RA
  var n=Vector3(sin(a),cos(a),0)
  return [Vector3(0,RY,wide-u)+n*RT,n]
 knives=ends
 vault_tiles(over,0.,wide,{"long":wide,"bond":0.,"wrap":[true,false,false,false]})
 var seg=RA*2.*RT/16.
 for i in 16:
  var a=lerpf(-RA,RA,(i+.5)/16.)
  var n=Vector3(sin(a),cos(a),0)
  var turn_by=Basis(Vector3.BACK,-a)
  cinder(Vector3(0,RY,wide*.5)+n*(RT-.022),Vector3(seg+.004,.034,wide),.004,turn_by)
 # The barge board in ten lengths, each longer than it is deep so its grain runs round the curve
 for i in 10:
  var a=lerpf(-RA,RA,(i+.5)/10.)
  cinder(Vector3(0,RY,wide-.02)+Vector3(sin(a),cos(a),0)*(RT-.10),Vector3(RA*2.*(RT-.10)/10.+.016,.15,.036),.005,Basis(Vector3.BACK,-a))
 knives=[]
 var count=16
 for i in count:
  var x0=lerpf(-1.,1.,float(i)/count)
  var x1=lerpf(-1.,1.,float(i+1)/count)
  var y0=RY+sqrt(maxf(RT*RT-x0*x0,0.))
  var y1=RY+sqrt(maxf(RT*RT-x1*x1,0.))
  hard_hex([Vector3(x0,0,-T*.5),Vector3(x1,0,-T*.5),Vector3(x0,y0,-T*.5),Vector3(x1,y1,-T*.5),Vector3(x0,0,wide),Vector3(x1,0,wide),Vector3(x0,y0,wide),Vector3(x1,y1,wide)])

# The brick wedge under a slope, rising toward way
func p_slope_wall(way):
 var top=DECK-.045
 knives=[Plane(Vector3(way*PITCH,-1,0),-PITCH-top)]
 for side in [1.,-1.]: face(side,-1.,1.,0.,PITCH*2.+.10,{"v_from":-BH})
 knives=[]
 verge(-way,Vector3(0,DECK+PITCH,0),LONG)
 var n=10
 for i in n:
  var x0=lerpf(-1.,1.,float(i)/n)
  var x1=lerpf(-1.,1.,float(i+1)/n)
  hard_hex([Vector3(x0,0,-T*.5),Vector3(x1,0,-T*.5),Vector3(x0,PITCH*(1.+way*x0)+top,-T*.5),Vector3(x1,PITCH*(1.+way*x1)+top,-T*.5),Vector3(x0,0,T*.5),Vector3(x1,0,T*.5),Vector3(x0,PITCH*(1.+way*x0)+top,T*.5),Vector3(x1,PITCH*(1.+way*x1)+top,T*.5)])

# A band of tile on edge finishing an upper wall where the next piece starts a fresh course
func creasing(y):
 for i in 8: unit("tile",Vector3(-1.+(i+.5)*.25,y+.025,0),Vector3(.244,.05,T+.05),Basis.IDENTITY,.006)
 board("mortar",Vector3(0,y+.025,0),Vector3(2.-.01,.046,T+.02),.001)
 fence(Vector3(0,y+.025,0),Vector3(2.,.05,T+.05))

# A half wall for standing on another wall: no ironstone at its foot
func p_half_up():
 var high=WALL_H*.5
 for side in [1.,-1.]: face(side,-1.,1.,0.,high-.05,{"v_from":-BH})
 creasing(high-.05)
 fence(Vector3(0,high*.5,0),Vector3(2.,high,T))

# The same with a half-round fanlight of Stormglass in an iron fan, for over a door or in a gable
func p_fanlight():
 var high=WALL_H*.5
 var r=.70
 var mid=Vector3(0,.22,0)
 var ring=.12
 for side in [1.,-1.]:
  var z=(T*.5-PROUD)*side
  var out=Vector3.BACK*side
  var polar=func(u,v):
   var a=u/r
   return [Vector3(sin(a)*(r+v),mid.y+cos(a)*(r+v),z),out]
  lay(polar,-PI*.5*r,PI*.5*r,0.,ring,{"long":.1,"high":ring,"bond":0.})
  face(side,-1.,1.,0.,high-.05,{"v_from":-BH,"keep":func(lo,hi):
   # Outside the arch ring, or below the sill beside it
   var m=Vector2(1.,mid.y)
   if hi.y<=mid.y+.001: return 1
   return outside(m,r+ring+JOINT*.4).call(Vector2(lo.x,maxf(lo.y,mid.y)),hi)})
  var behind=plane(Vector3(-side,0,z-.002*side),Vector3.RIGHT*side,Vector3.UP,out)
  sheet("mortar",behind,0.,2.,mid.y-.02,high-.05,12,6,0.,outside(Vector2(1.,mid.y),r+.004),.8)
 # The inside of the opening: brick round the arch, a brick sill
 var under=func(u,v):
  var a=v/(r+PROUD)
  return [Vector3(sin(a)*(r+PROUD),mid.y+cos(a)*(r+PROUD),T*.5-PROUD-u),Vector3(-sin(a),-cos(a),0)]
 lay(under,0.,T-PROUD*2.,-PI*.5*r,PI*.5*r,{"long":T,"high":.1,"bond":0.,"wrap":[true,true,false,false]})
 lay(plane(Vector3(-r,mid.y-PROUD,T*.5-PROUD),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),0.,r*2.,0.,T-PROUD*2.,{"long":.1,"high":T,"bond":0.,"wrap":[false,false,true,true]})
 creasing(high-.05)
 # The fan
 var foot=mid.y+.022
 board("iron",Vector3(0,foot,0),Vector3(r*2.-.01,.044,.05),.004)
 var rim=[]
 for i in 25:
  var a=lerpf(-PI*.5,PI*.5,i/24.)
  rim.append(mid+Vector3(sin(a),cos(a),0)*(r-.022))
 tube("iron",rim,.020,6)
 turn("iron",[Vector2(0,-.03),Vector2(.085,-.03),Vector2(.095,-.018),Vector2(.095,.018),Vector2(.085,.03),Vector2(0,.03)],Vector3(0,foot+.022,0),Vector3.BACK,18)
 for i in 7:
  var a=lerpf(-PI*.5,PI*.5,(i+1.)/8.)
  var tip=mid+Vector3(sin(a),cos(a),0)*(r-.022)
  strut("iron",Vector3(0,foot+.022,0).lerp(tip,.10),tip,.020,.030,Vector3.BACK,.003)
 for i in 24:
  var a0=lerpf(-PI*.5,PI*.5,i/24.)
  var a1=lerpf(-PI*.5,PI*.5,(i+1.)/24.)
  var q=[Vector3(0,foot+.022,0),Vector3(0,foot+.022,0),mid+Vector3(sin(a1),cos(a1),0)*(r-.022),mid+Vector3(sin(a0),cos(a0),0)*(r-.022)]
  pane(q,q.map(func(v): return Vector2(v.x/(2.*r)+.5,1.-(v.y-mid.y)/r)))
 fence(Vector3(0,high*.5,0),Vector3(2.,high,T))

func pavers(x0,x1,z0,z1,o={}):
 var s=plane(Vector3(x0,-.006,z1),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
 var set={"key":"buff","long":BL,"high":BL*.5,"proud":.006,"bevel":.004,"joint":.008,"u_from":-1.-x0,"v_from":-(1.-z1)}
 set.merge(o,true)
 lay(s,0.,x1-x0,0.,z1-z0,set)

func p_footing():
 # The deck: clay pavers. Its top is the floor level, as the stone foundation's is.
 pavers(-1.,1.,-1.,1.)
 fence(Vector3(0,-.12,0),Vector3(2.,.24,2.))
 # Where a side is open: a border of pavers on a stepped wall of dressed ironstone
 part="edge"
 pavers(-1.,1.,1.,1.2,{"long":BL*.5,"high":.2,"bond":0.,"v_from":0.})
 for i in 3: dressed(Vector3(-1.,-.30*(i+1),1.),Vector3(1.,-.30*i-(.012 if i==0 else .004),1.2+.02*i),4)
 fence(Vector3(0,-.45,1.1),Vector3(2.,.9,.2+.04))
 part="corner"
 pavers(1.,1.2,1.,1.2,{"long":.2,"high":.2,"bond":0.,"u_from":0.,"v_from":0.})
 for i in 3: dressed(Vector3(1.,-.30*(i+1),1.),Vector3(1.2+.02*i,-.30*i-(.012 if i==0 else .004),1.2+.02*i),1)
 fence(Vector3(1.1,-.45,1.1),Vector3(.24,.9,.24))
 part="main"

func p_floor():
 # An upper floor: pavers bedded on Cinderwood boards over three joists
 pavers(-1.,1.,-1.,1.)
 for side in 4:
  var b=Basis(Vector3.UP,side*PI*.5)
  sheet("buff",plane(b*Vector3(-1,-.03,1),b*Vector3.RIGHT,Vector3.UP,b*Vector3.BACK),0.,2.,0.,.03,4,1,0.,null,.85)
 for i in 8:
  var kept=skins["cinder"]
  skins["cinder"]=[kept[0],kept[1],kept[2]*rng.randf_range(.86,1.12)]
  board("cinder",Vector3(0,-.048,-1.+(i+.5)*.25),Vector3(1.99,.035,.246),.004)
  skins["cinder"]=kept
 for x in [-.72,0.,.72]: board("cinder",Vector3(x,-.145,0),Vector3(.11,.16,1.99),.008)
 fence(Vector3(0,-.033,0),Vector3(2.,.066,2.))
 for x in [-.72,0.,.72]: fence(Vector3(x,-.145,0),Vector3(.11,.16,1.99))

func p_chimney():
 # A squat stack under an iron cowl. It carries on down through whatever roof it stands on.
 var foot=-.45
 var ring=func(half,y0,y1,o):
  for i in 4:
   var b=Basis(Vector3.UP,i*PI*.5)
   var set={"long":half,"u_from":-PROUD,"v_from":foot,"wrap":[true,true,false,false]}
   set.merge(o,true)
   lay(plane(b*Vector3(-half+PROUD,0,half-PROUD),b*Vector3.RIGHT,Vector3.UP,b*Vector3.BACK),0.,half*2.-PROUD*2.,y0,y1,set)
 ring.call(.25,foot,.85,{})
 ring.call(.275,.85,.95,{"long":.275})
 ring.call(.30,.95,1.05,{"long":.30})
 for step in [[.25,.275,.85],[.275,.30,.95]]:
  for i in 4:
   var b=Basis(Vector3.UP,i*PI*.5)
   sheet("kiln",plane(b*Vector3(-step[1],step[2],step[0]),b*Vector3.RIGHT,b*Vector3.BACK,Vector3.DOWN),0.,step[1]*2.,0.,step[1]-step[0],1,1,0.,null,.7)
 # The top, open to the flue
 for i in 4:
  var b=Basis(Vector3.UP,i*PI*.5)
  var inset=0. if i%2==0 else .16
  lay(plane(b*Vector3(-.30+PROUD,1.05-PROUD,.30-PROUD),b*Vector3.RIGHT,b*Vector3.FORWARD,Vector3.UP),inset,.60-PROUD*2.-inset,0.,.16,{"long":.15,"high":.16,"bond":0.,"u_from":-PROUD,"wrap":[i%2==0,i%2==0,true,false]})
  sheet("soot",plane(b*Vector3(-.14,.55,.14),b*Vector3.RIGHT,Vector3.UP,b*Vector3.FORWARD),0.,.28,0.,.5,1,2)
 sheet("soot",plane(Vector3(-.14,.55,.14),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),0.,.28,0.,.28)
 for x in [-1.,1.]:
  for z in [-1.,1.]: strut("iron",Vector3(x*.23,1.05,z*.23),Vector3(x*.23,1.27,z*.23),.03,.03,Vector3.BACK,.003)
 for y in [1.115,1.185]:
  for i in 4:
   var b=Basis(Vector3.UP,i*PI*.5)
   board("iron",b*Vector3(0,y,.238),Vector3(.44,.04,.010),.002,b)
 var cap=[]
 for row in [[.34,1.27],[.36,1.285],[.36,1.30],[.02,1.44]]:
  cap.append([Vector3(-row[0],row[1],row[0]),Vector3(row[0],row[1],row[0]),Vector3(row[0],row[1],-row[0]),Vector3(-row[0],row[1],-row[0])])
 skin("iron",cap,true,false,Vector3(0,1.2,0))
 sheet("iron",plane(Vector3(-.34,1.27,-.34),Vector3.RIGHT,Vector3.BACK,Vector3.DOWN),0.,.68,0.,.68)
 turn("iron",[Vector2(0,0),Vector2(.022,0),Vector2(.018,.05),Vector2(0,.07)],Vector3(0,1.43,0),Vector3.UP,8)
 fence(Vector3(0,(foot+1.05)*.5,0),Vector3(.60,1.05-foot,.60))
 fence(Vector3(0,1.17,0),Vector3(.50,.24,.50))
 fence(Vector3(0,1.36,0),Vector3(.70,.17,.70))

func p_rod():
 # A lightning rod on its own little pier, with a lead to carry the strike to earth
 var h=.13
 for i in 4:
  var b=Basis(Vector3.UP,i*PI*.5)
  lay(plane(b*Vector3(-h+PROUD,0,h-PROUD),b*Vector3.RIGHT,Vector3.UP,b*Vector3.BACK),0.,h*2.-PROUD*2.,.06,.36,{"long":h*2.,"bond":0.,"u_from":-PROUD,"v_from":.06,"wrap":[true,true,false,false]})
 stone(box8(Vector3(-h-.035,0,-h-.035),Vector3(h+.035,.06,h+.035)),1.,.010,"ironstone",.004)
 unit("tile",Vector3(0,.375,0),Vector3(h*2.+.05,.03,h*2.+.05),Basis.IDENTITY,.008)
 board("iron",Vector3(0,.40,0),Vector3(.12,.02,.12),.004)
 var mast=[]
 var thick=[]
 for i in 9:
  mast.append(Vector3(0,lerpf(.40,3.05,i/8.),0))
  thick.append(lerpf(.017,.008,i/8.))
 tube("iron",mast,thick,8)
 turn("iron",[Vector2(0,0),Vector2(.010,0),Vector2(.006,.09),Vector2(0,.20)],Vector3(0,3.04,0),Vector3.UP,8)
 turn("iron",[Vector2(0,-.03),Vector2(.022,-.02),Vector2(.03,0),Vector2(.022,.02),Vector2(0,.03)],Vector3(0,2.86,0),Vector3.UP,10)
 # Three glazed insulators keep the lead off the mast
 for y in [.78,1.14,1.50]:
  turn("white",[Vector2(.016,-.075),Vector2(.045,-.07),Vector2(.062,-.045),Vector2(.045,-.022),Vector2(.036,-.012),Vector2(.066,.012),Vector2(.045,.036),Vector2(.036,.046),Vector2(.058,.068),Vector2(.036,.088),Vector2(.016,.092)],Vector3(0,y,0),Vector3.UP,16)
  for e in [-.085,.10]: turn("iron",[Vector2(.014,-.012),Vector2(.026,-.012),Vector2(.026,.012),Vector2(.014,.012)],Vector3(0,y+e,0),Vector3.UP,10)
 tube("iron",curve([Vector3(.0,1.72,.0),Vector3(.075,1.62,.0),Vector3(.085,1.14,.0),Vector3(.085,.60,.0),Vector3(.15,.40,.0),Vector3(.19,.20,.0),Vector3(.20,.0,.0)],4),.0065,5)
 fence(Vector3(0,.195,0),Vector3(h*2.+.07,.39,h*2.+.07))
 fence(Vector3(0,1.75,0),Vector3(.05,2.7,.05))

func p_stack():
 # Where bricks, tiles and clay are kept: a Cinderwood pallet with iron-strapped posts, in three bays
 var wide=2.0
 var deep=1.1
 for x in [-.86,0.,.86]: board("cinder",Vector3(x,.05,0),Vector3(.11,.10,deep),.008)
 for i in 5:
  var kept=skins["cinder"]
  skins["cinder"]=[kept[0],kept[1],kept[2]*rng.randf_range(.86,1.12)]
  board("cinder",Vector3(0,.118,-deep*.5+(i+.5)*deep/5.),Vector3(wide,.034,deep/5.-.012),.005)
  skins["cinder"]=kept
 for x in [-1.,-.34,.34,1.]:
  for z in [-1.,1.]:
   var at=Vector3(x*(wide*.5-.045) if absf(x)==1. else x,0,z*(deep*.5-.045))
   board("cinder",at+Vector3(0,.135+.50,0),Vector3(.085,1.0,.085),.007)
   board("iron",at+Vector3(0,.20,0),Vector3(.10,.10,.10),.004)
   board("iron",at+Vector3(0,1.115,0),Vector3(.10,.05,.10),.004)
 for x in [-1.,-.34,.34,1.]:
  var at=x*(wide*.5-.045) if absf(x)==1. else x
  for y in [.50,.92]: board("cinder",Vector3(at,y,0),Vector3(.03,.10,deep-.17),.005)
 for y in [.50,.92]: board("cinder",Vector3(0,y,-deep*.5+.045+.055),Vector3(wide-.17,.10,.03),.005)
 fence(Vector3(0,.07,0),Vector3(wide,.14,deep))
 for x in [-1.,-.34,.34,1.]: fence(Vector3(x*(wide*.5-.045) if absf(x)==1. else x,.64,0),Vector3(.09,1.0,deep))
 fence(Vector3(0,.64,-deep*.5+.09),Vector3(wide,1.0,.09))
 # What it holds, a bay each, as parts of their own
 part="brick"
 for tier in 7:
  var turned=tier%2==1
  for i in (2 if turned else 4):
   for k in (6 if turned else 3):
    var at=Vector3(-.955+.035+(.245 if turned else .1225)*(i+.5)+rng.randf_range(-.004,.004),.135+.09*(tier+.5),-.37+(.123 if turned else .246)*(k+.5)+rng.randf_range(-.004,.004))
    if tier==6 and rng.randf()<.35: continue
    unit("kiln",at,Vector3(.238,.088,.113) if turned else Vector3(.113,.088,.238),Basis(Vector3.UP,rng.randf_range(-.02,.02)))
 fence(Vector3(-.67,.45,0),Vector3(.50,.63,.76))
 part="tile"
 for row in 3:
  for i in 15:
   if row==2 and i>9: continue
   var lean=Basis(Vector3.RIGHT,-.16+rng.randf_range(-.02,.02))
   unit("tile",Vector3((row-1)*.18+rng.randf_range(-.004,.004),.135+.125,-.36+i*.048),Vector3(.165,.245,.020),lean,.004)
 fence(Vector3(0,.26,0),Vector3(.56,.26,.78))
 part="clay"
 for x in [-1.,1.]: board("cinder",Vector3(.67+x*.27,.135+.14,0),Vector3(.03,.28,.80),.005)
 for z in [-1.,1.]: board("cinder",Vector3(.67,.135+.14,z*.385),Vector3(.51,.28,.03),.005)
 for i in 22:
  var at=Vector3(.67+rng.randf_range(-.19,.19),.135+.10+rng.randf_range(0.,.20)*(1.-absf(rng.randf_range(-1.,1.))),rng.randf_range(-.30,.30))
  lump("clay",at,Vector3(rng.randf_range(.13,.22),rng.randf_range(.10,.16),rng.randf_range(.13,.22)),rng.randf()*TAU,7)
 fence(Vector3(.67,.30,0),Vector3(.56,.34,.82))
 part="main"
