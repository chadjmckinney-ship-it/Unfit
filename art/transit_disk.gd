extends "res://art/waystone.gd"
# Sculpts the Transit Disk after Gemini's concept H, with the waystone's tools: a bevelled steel
# disk, brass rings, riveted plates round a lit reticle, three staked clamps and a tilted crystal cell.
# 1.2 m across the disk. Any smaller and the cell stands where you arrive.
# Run:  godot --headless --path . -s art/transit_disk.gd
const R=.6
const DECK=.12
const DEPTH=-.5        # how far the drum under it reaches on a slope
const EDGE=-.06        # where the disk stops and that drum takes over
const STEEL="3e444c"
const SHEET="565451"
const DARK="25282b"
const BRASS="6d5230"
const HOSE="17191b"
const FAT=1.25          # the tilted part, against the figures it is laid out in below
const TALL=1.02
var clamps=[0,4,6]     # eighths of a turn: front, back and left
var cells=[3]
var grow=0.            # wider than the disk by this much all round
var eye=0.             # the same for the lit ring
const UPRIGHT=Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),Vector3.ZERO)

func make():
 disk()
 deck()
 reticle()
 for k in clamps: clamp_down(shifted(k))
 for k in cells: cell(shifted(k))
 # Behind glass, their edges are fainter
 for i in parts[CRYSTAL].c.size(): parts[CRYSTAL].c[i].a*=.4
 var above=parts
 parts=fresh()
 drum()
 bake(title(),above,parts)

func title(): return "transit_disk"
func shifted(k): return turned(k).translated_local(Vector3(grow,0,0))
func wider(line,by): return line.map(func(q): return Vector2(q.x+by if q.x>0. else 0.,q.y))

# A turned piece: the outline is (radius, height), going up the outside and in over the top.
# Smooth round its axis, crisp across the outline. Short edges count as worn bevels.
func lathe(line,n,pose,tone,wear=.3,s=METAL,facets=false,nick=null):
 var c=Color(tone).srgb_to_linear()
 for i in n:
  var run=0.
  for j in line.size()-1:
   var p=line[j]
   var q=line[j+1]
   var way=(q-p).normalized()
   var long=p.distance_to(q)
   var pts=[]
   var nor=[]
   var uv=[]
   for t in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
    var a=TAU*t[0]/n
    var o=line[t[1]]
    if nick!=null: o+=nick.call(fposmod(a,TAU),t[1])
    pts.append(pose*Vector3(cos(a)*o.x,sin(a)*o.x,o.y))
    var b=TAU*(i+.5)/n if facets else a
    nor.append((pose.basis*Vector3(cos(b)*way.y,sin(b)*way.y,-way.x)).normalized())
    uv.append(Vector2(t[0]/float(n),float(t[1])/(line.size()-1)) if s==LIGHT else (Vector2(cos(a),sin(a))*o.x if absf(way.y)<.3 else Vector2(a*maxf(p.x,q.x),run+(long if t[1]>j else 0.))))
   run+=long
   c.a=1. if long<.0075 and s==METAL else wear
   for t in [[0,1,2],[0,2,3]]:
    var across=(pts[t[2]]-pts[t[0]]).cross(pts[t[1]]-pts[t[0]])
    if across.length_squared()<1e-14: continue
    var order=t if across.dot(nor[t[0]]+nor[t[1]]+nor[t[2]])>0. else [t[0],t[2],t[1]]
    for v in order:
     parts[s].p.append(pts[v])
     parts[s].n.append(nor[v])
     parts[s].c.append(c)
     parts[s].u.append(uv[v])

# A solid of revolution between two heights with its edges eased
static func drumline(r,low,high,ease): return [Vector2(0,low),Vector2(r-ease,low),Vector2(r,low+ease),Vector2(r,high-ease),Vector2(r-ease,high),Vector2(0,high)]
func rivet(at,way,r=.0065):
 lathe([Vector2(r*1.25,-.001),Vector2(r,r*.35),Vector2(r*.62,r*.62),Vector2(0,r*.72)],10,along(at,way,Vector3.RIGHT if absf(way.normalized().x)<.8 else Vector3.UP),BOLT,.5)
static func spot(a,r,y): return Vector3(sin(a)*r,y,cos(a)*r)

# ---- the disk ----
func disk():
 # Knocks and chips along the two outer edges
 var hits=[]
 for i in 17: hits.append([rng.randf()*TAU,rng.randf_range(.016,.06),rng.randf_range(.002,.0075),rng.randi_range(2,5)])
 var nick=func(a,j):
  var off=Vector2.ZERO
  for h in hits:
   if absi(j-h[3])>1 or j<2: continue
   var d=wrapf(a-h[0],-PI,PI)/h[1]
   off-=Vector2(.75,.65)*h[2]*maxf(0.,1.-d*d)
  return off
 var rim=[Vector2(R-.006,EDGE),Vector2(R-.002,.0),Vector2(R,.036),Vector2(R-.005,.043),Vector2(.496,DECK-.004),Vector2(.49,DECK-.0005),Vector2(.478,DECK-.0005)]
 lathe(wider(rim,grow),144,UPRIGHT,STEEL,.3,METAL,false,nick)
 # The brass ring lies proud of it
 lathe(wider([Vector2(.483,DECK-.004),Vector2(.483,DECK+.0045),Vector2(.4805,DECK+.007),Vector2(.4555,DECK+.007),Vector2(.453,DECK+.0045),Vector2(.453,DECK-.014)],grow),112,UPRIGHT,BRASS,.35)
 # Socket bolts sunk in the slope
 var fall=Vector2(.496-.595,DECK-.004-.043).normalized()
 for i in 8:
  var a=(i+.5)*PI/4.+(.09 if i%2 else -.07)
  var way=Vector3(sin(a)*-fall.y*-1.,-fall.x,cos(a)*-fall.y*-1.).normalized()
  var at=spot(a,.549+grow,.0798)
  var pose=along(at,way,Vector3.UP.cross(way).normalized())
  lathe([Vector2(.0175,-.004),Vector2(.0175,.0012),Vector2(.0158,.0026),Vector2(.0135,.0026),Vector2(.0125,.0012),Vector2(.0125,-.003)],20,pose,DARK,.5)
  lathe([Vector2(.0125,-.0028),Vector2(0,-.0028)],20,pose,DARK,0.)
  plate(ngon(6,.0082),.007,.0012,pose,BOLT,.4)

func deck():
 lathe([Vector2(.455+grow,DECK-.0125),Vector2(.2+eye,DECK-.0125)],72,UPRIGHT,"191b1c",0.)
 # Six plates, each seam with a step in it
 var seam=func(a,back):
  var o=Vector2(sin(a),cos(a))
  var side=Vector2(o.y,-o.x)
  var mid=(grow+eye)*.5
  var res=[o*(.2265+eye),o*(.318+mid),o*(.334+mid)+side*.015,o*(.4515+grow)+side*.015]
  if back: res.reverse()
  return res
 for i in 6:
  var a=(i+.36)*TAU/6.
  var b=a+TAU/6.
  var pts=seam.call(a,false)
  for j in range(1,14): pts.append(flat(lerpf(a+.033,b+.033,j/14.))*(.4515+grow))
  pts+=seam.call(b,true)
  for j in range(1,9): pts.append(flat(lerpf(b,a,j/9.))*(.2265+eye))
  var up=rng.randf_range(-.0012,.0006)
  var tone=Color(SHEET).lightened(rng.randf_range(0.,.045)).darkened(rng.randf_range(0.,.09)).to_html(false)
  for q in Geometry2D.offset_polygon(PackedVector2Array(pts),-.0016,Geometry2D.JOIN_MITER):
   plate(Array(q).map(func(v): return Vector2(v.x,-v.y)),.012,.0022,UPRIGHT.translated(Vector3.UP*(DECK-.006+up)),tone,.25)
  for spots in [[.415+grow,.075],[.415+grow,.135],[.262+eye,.13]]:
   for m in [[a,1.],[b,-1.]]:
    # Not under the cell's foot
    var at=m[0]+m[1]*spots[1]+(.033 if spots[0]>.33+eye else 0.)
    if spots[0]>.33+eye and cells.any(func(k): return absf(wrapf(at-k*PI/4.,-PI,PI))<.3*.415/(.415+grow)): continue
    rivet(spot(at,spots[0],DECK+up-.0004),Vector3.UP,.0058)
  # Scored lines where something was dragged over it
  if i%2:
   var m=lerpf(a,b,rng.randf_range(.3,.7))
   plate([Vector2(-.034,-.0007),Vector2(.034,-.0007),Vector2(.03,.0007),Vector2(-.03,.0007)],.0006,.0001,UPRIGHT.translated(spot(m,.35+(grow+eye)*.5,DECK+up+.0002))*Transform3D(Basis(Vector3.BACK,rng.randf()*TAU),Vector3.ZERO),"8d8c88",.9)

func reticle():
 lathe(wider([Vector2(.228,DECK-.012),Vector2(.228,DECK+.0025),Vector2(.2255,DECK+.005),Vector2(.2085,DECK+.005),Vector2(.206,DECK+.0025),Vector2(.206,DECK-.0135)],eye),88,UPRIGHT,BRASS,.35)
 lathe([Vector2(.207+eye,DECK-.0115),Vector2(0,DECK-.0115)],64,UPRIGHT,"62676c",.1)
 # A lip either side of the light, then the plate you stand on
 lathe(wider([Vector2(.176,DECK-.012),Vector2(.176,DECK-.0075),Vector2(.1745,DECK-.006),Vector2(.17,DECK-.006),Vector2(.1685,DECK-.0075),Vector2(.1685,DECK-.012)],eye),72,UPRIGHT,STEEL,.3)
 lathe(wider([Vector2(.1385,DECK-.012),Vector2(.1385,DECK-.0042),Vector2(.135,DECK-.0018),Vector2(0,DECK-.0018)],eye),64,UPRIGHT,SHEET,.25)
 hoop(.1395+eye,.168+eye,DECK-.0082,88)
 for i in 8:
  var a=(i+.5)*PI/4.
  ribbon([flat(a)*(.112+eye),flat(a)*(.139+eye)],.0055,DECK-.0013)
  ribbon([flat(a)*(.1765+eye),flat(a)*(.2045+eye)],.0065,DECK-.0108)
 # Light standing up out of the ring
 var from=parts[LIGHT].p.size()
 lathe(wider([Vector2(.1535,DECK-.008),Vector2(.158,DECK+.12)],eye),48,UPRIGHT,"ffffff",0.,LIGHT)
 for i in range(from,parts[LIGHT].c.size()): parts[LIGHT].c[i]=Color(1.,0.,0.,1.)

# ---- clamps ----
# x runs out from the middle, y up, z sideways
func clamp_down(pose):
 var on=func(profile,z,depth,ease,tone,wear=.35): plate(profile.map(func(q): return Vector2(q[0],q[1])),depth,ease,pose*Transform3D(Basis.IDENTITY,Vector3(0,0,z)),tone,wear)
 var from=parts[METAL].p.size()
 # Cap over the brass ring, two rails down the slope, and a foot to tie them
 on.call([[.448,DECK+.002],[.5,DECK+.002],[.508,DECK+.007],[.5,DECK+.02],[.45,DECK+.02]],0.,.15,.0032,BRASS)
 for z in [-.0535,.0535]:
  on.call([[.488,DECK-.004],[.603,.044],[.65,.012],[.708,.008],[.712,.027],[.664,.034],[.615,.066],[.5,DECK+.02]],z,.043,.0032,BRASS)
 on.call([[.655,.008],[.71,.006],[.714,.029],[.668,.036]],0.,.15,.0032,BRASS)
 for z in [-.052,.052]: rivet(pose*Vector3(.474,DECK+.0198,z),Vector3.UP,.0085)
 from=hull(METAL,from)
 # The stake, driven at a slant through the slot
 var way=Vector3(.17,1.,0.).normalized()
 var post=along(pose*Vector3(.632,.0,0.),pose.basis*way,pose.basis.z)
 plate(rect(.041,.041),.2,.004,post.translated_local(Vector3(0,0,.0)),STEEL,.3)
 plate(rect(.066,.066),.04,.007,post.translated_local(Vector3(0,0,.118)),"50545a",.35,METAL,.93)
 hull(METAL,from)

# ---- the cell ----
func cell(pose):
 var on=func(profile,z,depth,ease,tone,wear=.3): plate(profile.map(func(q): return Vector2(q[0],q[1])),depth,ease,pose*Transform3D(Basis.IDENTITY,Vector3(0,0,z)),tone,wear)
 var side=pose.basis.z
 var from=parts[METAL].p.size()
 var top=DECK+.021
 # Foot plate, propped where it hangs past the deck
 on.call([[.374,DECK+.004],[.572,DECK+.004],[.572,top],[.374,top]],0.,.246,.0045,STEEL)
 on.call([[.485,.085],[.548,.07],[.56,DECK+.006],[.485,DECK+.006]],0.,.13,.004,DARK)
 for z in [-.108,.108]: for x in [.391,.555]: bolt(pose*Vector3(x,top,z),Vector3.UP,.0085,.009)
 # Cheeks, with the hinge between them at the front
 for m in [-1.,1.]:
  on.call([[.392,top-.002],[.55,top-.002],[.556,.215],[.53,.262],[.486,.262],[.452,.214],[.392,.172]],m*.0905,.021,.0045,STEEL)
  on.call([[.404,top-.002],[.54,top-.002],[.536,.158],[.404,.158]],m*.104,.012,.003,DARK)
  bolt(pose*Vector3(.505,.222,m*.101),side*m,.0115,.01)
  lathe(drumline(.0245,.0,.02,.003),18,along(pose*Vector3(.418,.176,m*.05),side*m,Vector3.UP),BRASS,.4)
 for i in 4: lathe(drumline(.025 if i%2 else .0215,-.0125,.0125,.002),18,along(pose*Vector3(.418,.176,(i-1.5)*.0245),side,Vector3.UP),"5d6065" if i%2 else DARK,.4)
 from=hull(METAL,from)
 # Everything above tilts outward along one line
 var lean=Vector3(.43,1.,0.).normalized()
 var axis=pose.basis*lean
 var back=pose.basis*Vector3(lean.y,-lean.x,0.)
 var seat=along(pose*Vector3(.464,.182,0.),axis,side)
 var big=Transform3D(Basis(seat.basis.x*FAT,seat.basis.y*FAT,seat.basis.z*TALL),seat.origin)
 # Lower cup, cap and the claws that hold the glass
 lathe(drumline(.05,-.03,.012,.004),8,big,STEEL,.3,METAL,true)
 lathe(drumline(.0665,.006,.05,.0055),8,big,BRASS,.35,METAL,true)
 lathe(drumline(.0695,.02,.034,.003),8,big,BRASS,.5,METAL,true)
 lathe([Vector2(.05,.224),Vector2(.0645,.224),Vector2(.0685,.229),Vector2(.0685,.262),Vector2(.05,.29),Vector2(0,.29)],8,big,BRASS,.35,METAL,true)
 lathe(drumline(.031,.286,.301,.004),12,big,DARK,.4)
 for i in 6:
  var t=(i+.5)*PI/3.
  var way=(seat.basis*Vector3(cos(t),sin(t),0.)).normalized()
  var grip=Basis(axis.cross(way),axis,axis.cross(way).cross(axis))
  for d in [[.046,1.,.036],[.228,-1.,.04]]:
   plate([Vector2(-.0095,-.004*d[1]),Vector2(.0095,-.004*d[1]),Vector2(.0095,d[2]*.72*d[1]),Vector2(.0045,d[2]*d[1]),Vector2(-.0045,d[2]*d[1]),Vector2(-.0095,d[2]*.72*d[1])],.009,.002,Transform3D(Basis(grip.x*FAT,grip.y*TALL,grip.z*FAT),seat.origin+axis*d[0]*TALL+way*.0565*FAT),BRASS,.55)
 # Spine up the outside, with a brass guard at its head
 var spine=func(a,b,x0,x1,w,ease,tone,x2=0.):
  var line=[Vector2(x0,a),Vector2(x1,a),Vector2(x1-x2,b),Vector2(x0,b)]
  plate(line,w,ease,Transform3D(Basis(back*FAT,axis*TALL,back.cross(axis)*FAT),seat.origin),tone,.3)
 spine.call(-.03,.236,.056,.092,.072,.005,STEEL,.012)
 spine.call(-.035,.13,.086,.108,.046,.004,DARK,.01)
 spine.call(.214,.3,.044,.094,.082,.006,BRASS,.022)
 for z in [-.027,.027]: bolt(seat.origin+axis*.252*TALL+(back*.0835+side*z)*FAT,back,.0068,.006)
 hull(METAL,from)
 # Two couplings on the side of the spine and a hose down to the disk
 var ends=[]
 for s in [.045,.142]:
  var p=seat.origin+axis*s*TALL+back*.076*FAT
  lathe(drumline(.0185,0.,.012,.002),14,along(p+side*.034*FAT,side,axis),BRASS,.45)
  lathe(drumline(.013,.01,.028,.002),6,along(p+side*.034*FAT,side,axis),BRASS,.5,METAL,true)
  ends.append(p+side*(.034*FAT+.026))
 var low=pose*Vector3(.585,.075,.075)
 tube([ends[1]-side*.004,ends[1]+side*.016,ends[1]+side*.03+back*.022-axis*.02,pose*Vector3(.7,.25,.1),pose*Vector3(.67,.145,.095),low+pose.basis.x*.018+Vector3.UP*.018,low-pose.basis.x*.014-Vector3.UP*.006],.0098)
 lathe(drumline(.017,-.008,.014,.003),12,along(low,pose.basis*Vector3(.62,.78,0.),side),BRASS,.45)
 # Crystal, and the glass round it
 gem(seat.origin+axis*.04,axis,side,.042,.125,.065,Vector2(.3,-.2))
 for i in 5:
  var t=i*TAU/5.+.5
  var way=(seat.basis*Vector3(cos(t),sin(t),0.)).normalized()
  gem(seat.origin+axis*.04+way*.037,(axis+way*rng.randf_range(-.08,.02)).normalized(),side,.022,rng.randf_range(.05,.125),.045,Vector2(.2,.1))
 lathe([Vector2(.0515,.046),Vector2(.0515,.23)],6,big,"000000",1.,LIGHT,true)

func tube(points,r):
 var line=[]
 for i in points.size()-1:
  for j in 5: line.append(points[i].cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(points.size()-1,i+2)],j/5.))
 line.append(points[-1])
 var rows=[]
 var x=Vector3.ZERO
 for i in line.size():
  var way=(line[mini(line.size()-1,i+1)]-line[maxi(0,i-1)]).normalized()
  if x==Vector3.ZERO: x=way.cross(Vector3.UP if absf(way.y)<.9 else Vector3.RIGHT)
  x=(x-way*x.dot(way)).normalized()
  var y=way.cross(x)
  rows.append(range(9).map(func(k): return line[i]+(x*cos(TAU*k/8.)+y*sin(TAU*k/8.))*r*(1.06 if i%2 else .95)))
 for i in rows.size()-1:
  for k in 8:
   var mid=(rows[i][k]+rows[i+1][k+1])*.5
   face(METAL,[rows[i][k],rows[i][k+1],rows[i+1][k+1],rows[i+1][k]],mid-(line[i]+line[i+1])*.5,HOSE,.2)

# ---- under it, for slopes ----
func drum():
 var line=[Vector2(R-.01,DEPTH)]
 for y in [-.42,-.3,-.18]: line+=[Vector2(R-.01,y-.012),Vector2(R-.018,y-.007),Vector2(R-.018,y+.007),Vector2(R-.01,y+.012)]
 line+=[Vector2(R-.01,EDGE-.004),Vector2(R-.006,EDGE+.002)]
 lathe(wider(line,grow),96,UPRIGHT,STEEL,.25)
 for k in clamps:
  var pose=shifted(k)
  plate(rect(.039,.039),.46,.004,along(pose*Vector3(.632,0,0),pose.basis*Vector3(.17,1.,0.),pose.basis.z).translated_local(Vector3(0,0,-.32)),STEEL,.3)
 var box=PackedVector3Array()
 for i in 32:
  var a=TAU*i/32.
  for q in [[R,DEPTH],[R,.04],[.488,DECK]]: box.append(spot(a,q[0]+grow,q[1]))
 var s=ConvexPolygonShape3D.new()
 s.points=box
 solids.append(s)
