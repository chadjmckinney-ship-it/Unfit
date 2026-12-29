extends "res://art/fired.gd"
# The workbench at its three levels. Bakes models/bench_1.res to bench_3.res.
# Run: godot --headless --path . -s art/benches.gd -- [field capwood fired]
# Origin on the floor in the middle. The back stands toward -Z and the work side faces +Z.
# The gap under every top stays open: nothing there reaches above .55 m at the middle.
const TOP=.92
const BACK=-.40

func work():
 skins.merge({
  "log":[0,.9,c(1.30,.86,.58)],"bark":[0,.55,c(.66,.41,.28)],"split":[0,1.1,c(1.72,1.62,1.40)],"ash":[0,.8,c(1.55,1.20,.86)],
  "cord":[7,.08,c(1.05,.80,.46)],"hide":[7,1.1,c(.27,.155,.095)],"hull":[14,1.1,c(1.15,1.18,1.25),.10],"paint":[15,1.1,c(.95,.95,.95),.30],
  "rock":[5,.6,c(.78,.74,.70)],"black":[20,.5,c(.72,.72,.80)],"whet":[5,.7,c(1.0,.93,.82)],
  "steel":[3,.55,c(1.72,1.72,1.74)],"bright":[3,.3,c(2.3,2.3,2.35)],"brass":[8,.25,c(.92,.52,.155)],"copper":[4,.30,c(1.9,1.65,1.45)],
  "s0":[1,.9,c(.80,.64,.47)],"s1":[1,.9,c(.60,.45,.31)],"s2":[1,.9,c(.92,.77,.59)],"s3":[1,.9,c(.50,.37,.26)],
  "dusk":[16,1.14,c(.62,.56,.58)],"amber":[11,.1,c(1.35,.46,.03)],"soot":[7,.4,c(.05,.045,.045)],"coal":[9,.30,c(.62,.62,.66)],"slate":[7,.4,c(.055,.06,.07)],"clay":[7,.4,c(.44,.30,.19)]},true)
 skins["cut"]=[10,1.,c(.86,.68,.50)]
 coarse={}
 var want=Array(OS.get_cmdline_user_args())
 for name in ["field","capwood","fired"]:
  if not want.is_empty() and name not in want: continue
  start(name)
  solid=false
  call("b_"+name)
  knives=[]
  pose=Transform3D.IDENTITY
  await bake("bench_%d"%(["field","capwood","fired"].find(name)+1),.05,.0015,[],false)
 quit()

func at_pose(at,turn_by=Vector3.ZERO): pose=Transform3D(turn_by if turn_by is Basis else Basis.from_euler(turn_by),at)

# Something with a handle laid down flat, its head pointing along yaw
func laid(yaw): return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,PI*.5)

# ---- shared parts ----

# A round pole with the bark on and sawn ends
func pole(a,b,r,key="bark"):
 var long=a.distance_to(b)
 var line=[]
 for i in 7:
  var t=i/6.
  line.append(Vector2(r*(1.+rng.randf_range(-.05,.07)),long*t))
 turn(key,line,a,b-a,12)
 for e in [[a,a-b],[b,b-a]]:
  use("cut")
  shift=Vector2.ZERO
  var f=upright(e[1])
  for k in 12:
   var p=[Vector2.ZERO,Vector2(cos(TAU*k/12.),sin(TAU*k/12.)),Vector2(cos(TAU*(k+1)/12.),sin(TAU*(k+1)/12.))]
   tri(p.map(func(q): return e[0]+f*Vector3(q.x*r*.99,.001,q.y*r*.99)),[f.y,f.y,f.y],p.map(func(q): return q*.46+Vector2(.5,.5)))

# Reed cord wound round a joint: turns side by side along an axis
func lash(at,axis,radius,count,r=.0065,tilt=.0):
 var a=axis.normalized()
 for i in count:
  var lean=(a+upright(a).x*rng.randf_range(-.10,.10)+upright(a).z*tilt).normalized()
  hoop("cord",at+a*((i-(count-1)*.5)*r*1.85),lean,radius*rng.randf_range(1.,1.05),r,18,6)

func hammer(at,turn_by,long=.32,head="steel",big=1.):
 at_pose(at,turn_by)
 # An ash handle that swells where it is held
 var rows=[]
 for s in [[0.,.012,.017],[.012,.015,.021],[.09,.013,.019],[.19,.0105,.0155],[long-.02,.0105,.016],[long+.018,.010,.0145]]:
  rows.append(range(12).map(func(i): return Vector3(cos(TAU*i/12.)*s[1],s[0],sin(TAU*i/12.)*s[2])))
 skin("ash",rows,true,true,Vector3(0,long*.5,0))
 use("ash")
 for e in [[0,Vector3.DOWN],[5,Vector3.UP]]:
  for i in range(1,11): tri([rows[e[0]][0],rows[e[0]][i],rows[e[0]][i+1]],[e[1],e[1],e[1]],[Vector2.ZERO,Vector2(.01,0),Vector2(.01,.01)])
 var h=Vector3(0,long,0)
 turn(head,[Vector2(0,-.066),Vector2(.0175,-.066),Vector2(.0205,-.062),Vector2(.0205,-.040),Vector2(.0165,-.034),Vector2(.0195,-.016),Vector2(.0195,.016),Vector2(.0150,.026)].map(func(q): return q*big),h,Vector3.BACK,14)
 skin(head,[[.024,.0145,.0155],[.045,.016,.010],[.066,.017,.0045],[.074,.0165,.0012]].map(func(s): return [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)].map(func(q): return h+Vector3(q.x*s[1],q.y*s[2],s[0])*big)),true,false,h+Vector3(0,0,.045))
 pose=Transform3D.IDENTITY

# A stone lashed to a stick
func maul(at,turn_by):
 at_pose(at,turn_by)
 pole(Vector3.ZERO,Vector3(0,.34,0),.0145,"ash")
 stone(box8(Vector3(-.036,.262,-.066),Vector3(.036,.334,.070)),1.05,.020,"rock",.006)
 for s in [-1.,1.]:
  tube("cord",range(20).map(func(i):
   var a=TAU*i/20.
   return Vector3(cos(a)*.040,.298+cos(a)*s*.030,sin(a)*.040+s*.004)),.0052,6,true)
 lash(Vector3(0,.245,0),Vector3.UP,.0175,4,.0048)
 pose=Transform3D.IDENTITY

# A hand saw lying in the x and y plane, teeth down, handle at +x
func saw(at,turn_by,long=.42,blade="bright"):
 at_pose(at,turn_by)
 plate(blade,[Vector2(0,-.012),Vector2(long,-.060),Vector2(long,.052),Vector2(0,.030)],-.0012,.0012,.0005)
 var n=int(long/.014)
 for i in n:
  var x=long*(i+.5)/n
  var y=lerpf(-.012,-.060,x/long)
  plate("bright",[Vector2(x-.0068,y+.003),Vector2(x+.0068,y+.0005),Vector2(x+.0035,y-.0095)],-.0010,.0010,.0003)
 # The grip is a plate with a hole for the hand
 var o=[]
 var h=[]
 for i in 20:
  var a=TAU*i/20.
  var d=Vector2(cos(a),sin(a))
  o.append(Vector2(long+.040,-.002)+Vector2(d.x*.068,d.y*.080+d.x*.006)*(1.+.07*cos(a*3.+.6)))
  h.append(Vector2(long+.046,-.002)+Vector2(d.x*.027,d.y*.048))
 window("ash",o,h,0.,.0135,.004)
 pose=pose*Transform3D(Basis(Vector3.UP,PI),Vector3(2.*long+.0,0,0))
 window("ash",o.map(func(q): return Vector2(2.*long-q.x,q.y)),h.map(func(q): return Vector2(2.*long-q.x,q.y)),0.,.0135,.004)
 at_pose(at,turn_by)
 for q in [Vector2(long-.012,.022),Vector2(long-.012,-.026)]: rivet(pose.affine_inverse()*(pose*Vector3(q.x,q.y,.0135)),Vector3.BACK,.0065,"brass")
 pose=Transform3D.IDENTITY

func chisel(at,turn_by,long=.12,wide=.018):
 at_pose(at,turn_by)
 turn("s2",[Vector2(.0085,0),Vector2(.0095,.012),Vector2(.0125,.060),Vector2(.0135,.098),Vector2(.011,.110),Vector2(0,.112)],Vector3.ZERO,Vector3.UP,12)
 turn("brass",[Vector2(.0100,-.002),Vector2(.0100,.012),Vector2(.0085,.013)],Vector3.ZERO,Vector3.UP,12)
 board("bright",Vector3(0,-long*.5,0),Vector3(wide,long,.005),.0012)
 pose=Transform3D.IDENTITY

func tongs(at,long=.36):
 for side in [-1.,1.]:
  tube("iron",curve([at+Vector3(side*.030,0,0),at+Vector3(side*.024,-long*.35,.001),at+Vector3(side*.008,-long*.60,side*.003),at+Vector3(-side*.008,-long*.68,side*.003),at+Vector3(-side*.026,-long*.80,.0),at+Vector3(-side*.020,-long*.93,0),at+Vector3(-side*.004,-long,0)],3),.0060,8)
 turn("steel",[Vector2(.012,-.009),Vector2(.012,.009),Vector2(.007,.013),Vector2(0,.014)],at+Vector3(0,-long*.64,0),Vector3.BACK,12)

# A peg or iron hook to hang things from
func peg(at,key="iron"):
 tube(key,curve([at+Vector3(0,0,-.004),at+Vector3(0,-.002,.026),at+Vector3(0,.004,.036),at+Vector3(0,.018,.040)],3),.0048,8)

# An iron bench vise on the front edge. at is on top of the edge, jaws open along Z.
func vise(at,key="iron",cheek="steel"):
 at_pose(at)
 board(key,Vector3(0,-.004,-.070),Vector3(.150,.026,.150),.006)
 for x in [-1.,1.]:
  for z in [-.12,-.03]: rivet(Vector3(x*.058,.009,z),Vector3.UP,.0105,"steel")
 # Fixed body and jaw
 skin(key,[[0.008,.052,.060,-.070],[.030,.042,.046,-.066],[.062,.046,.040,-.052],[.082,.070,.028,-.036],[.128,.076,.026,-.034],[.134,.072,.022,-.034]].map(func(s): return rounded(Vector3(0,s[0],s[3]),s[1],s[2],.012)),true,true,Vector3(0,.07,-.05))
 lid(key,rounded(Vector3(0,.134,-.034),.072,.022,.012),Vector3.UP)
 # A small anvil face behind it
 board(key,Vector3(0,.094,-.098),Vector3(.066,.050,.080),.009)
 # Sliding jaw
 skin(key,[[-.050,.030,.016,.052],[-.020,.040,.020,.052],[.050,.046,.022,.050],[.080,.068,.022,.046],[.128,.076,.022,.042],[.134,.072,.018,.042]].map(func(s): return rounded(Vector3(0,s[0],s[3]),s[1],s[2],.012)),true,true,Vector3(0,.05,.05))
 lid(key,rounded(Vector3(0,.134,.042),.072,.018,.012),Vector3.UP)
 lid(key,rounded(Vector3(0,-.050,.052),.030,.016,.012),Vector3.DOWN)
 for z in [-.0065,.0185]: board(cheek,Vector3(0,.111,z),Vector3(.146,.040,.009),.002)
 board(key,Vector3(0,.048,0),Vector3(.046,.034,.10),.005)
 # Screw and its sliding bar
 var line=[Vector2(0,0)]
 for i in 12: line.append_array([Vector2(.0125,.004+i*.006),Vector2(.0155,.007+i*.006)])
 line.append_array([Vector2(.021,.078),Vector2(.023,.084),Vector2(.023,.104),Vector2(.019,.110),Vector2(0,.111)])
 turn("steel",line,Vector3(0,.016,.058),Vector3.BACK,16)
 var a=.55
 var way=Vector3(cos(a),-sin(a),0)
 var hub=Vector3(0,.016,.152)
 tube("steel",[hub-way*.070,hub+way*.118],.0070,10)
 for e in [-.070,.118]: turn("steel",[Vector2(0,-.012),Vector2(.010,-.009),Vector2(.0125,0),Vector2(.010,.009),Vector2(0,.012)],hub+way*e,way,12)
 pose=Transform3D.IDENTITY
 fence(at+Vector3(0,.07,-.02),Vector3(.15,.14,.19))

# A rectangle with rounded corners, lying flat
func rounded(at,hx,hz,r):
 var o=[]
 r=minf(r,minf(hx,hz)*.95)
 for i in 4:
  for k in 4:
   var a=PI*.5*(i+k/3.)
   o.append(at+Vector3((hx-r)*[1.,-1.,-1.,1.][i]+cos(a)*r,0,(hz-r)*[1.,1.,-1.,-1.][i]+sin(a)*r))
 return o

func lid(key,ring,n):
 use(key)
 for i in range(1,ring.size()-1): tri([ring[0],ring[i],ring[i+1]],[n,n,n],[ring[0],ring[i],ring[i+1]].map(func(q): return Vector2(q.x,q.z)))

# MARA's slate: a dark tablet with a guard round it, leaning back. The game puts the picture on its face.
func slate(at,yaw,frame="hull",w=.36,h=.25):
 pose=Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-.42),at)
 board("slate",Vector3(0,h*.5,0),Vector3(w,h,.020),.006)
 for x in [-1.,1.]: board(frame,Vector3(x*(w*.5-.004),h*.5,.001),Vector3(.026,h+.018,.030),.006)
 for y in [0.,1.]: board(frame,Vector3(0,y*h,.001),Vector3(w+.018,.022,.030),.006)
 for x in [-1.,1.]:
  for y in [0.,1.]: rivet(Vector3(x*(w*.5-.004),y*h,.016),Vector3.BACK,.0065,"steel")
 var stand=pose
 pose=Transform3D.IDENTITY
 # A prop behind it
 var top_at=stand*Vector3(0,h*.72,-.012)
 strut(frame,Vector3(top_at.x,at.y,top_at.z)-Basis(Vector3.UP,yaw).z*.085,top_at,.05,.010,Basis(Vector3.UP,yaw).z,.002)
 fence(stand*Vector3(0,h*.5,.001),Vector3(w+.018,h+.018,.030),stand.basis)

func staves(x0,x1,z0,z1,y,thick,count):
 var last=-1
 for row in count:
  var z=lerpf(z0,z1,(row+.5)/count)
  var cuts=[x0]
  var x=x0+rng.randf_range(.18,.5)
  while x<x1-.12:
   cuts.append(x)
   x+=rng.randf_range(.28,.60)
  cuts.append(x1)
  for i in cuts.size()-1:
   var k=rng.randi()%4
   if k==last: k=(k+1)%4
   last=k
   var edge=row==0 or row==count-1
   board("s%d"%k,Vector3((cuts[i]+cuts[i+1])*.5,y-thick*.5+rng.randf_range(-.0006,.0006),z),Vector3(cuts[i+1]-cuts[i]-.0008,thick,(z1-z0)/count-.0005),.0045 if edge else .0016,Basis.IDENTITY,.86)

# ---- 1: the field bench ----

func b_field():
 # Two crossed pole trestles, tied where they meet
 for x in [-.62,.62]:
  var s=signf(x)
  pole(Vector3(x-.028*s,0.,-.37),Vector3(x-.028*s,.845,.27),.043)
  pole(Vector3(x+.050*s,0.,.37),Vector3(x+.050*s,.845,-.27),.043)
  var m=Vector3(x+.011*s,.42,0)
  # Four turns over and under the crossing, then four round it, pulled tight
  for set in [[PI*.5,.078],[0.,.059]]:
   for i in 4:
    var f=Basis(Vector3.RIGHT,set[0]+(i-1.5)*.17)
    tube("cord",range(24).map(func(k):
     var a=TAU*k/24.
     return m+f*Vector3(signf(cos(a))*pow(absf(cos(a)),.62)*(.0885+.004*(i%2)),0,signf(sin(a))*pow(absf(sin(a)),.62)*set[1])),.0070,6,true)
  pole(Vector3(x,.835,-.36),Vector3(x,.835,.37),.034)
  # Each leg is solid along its own slope, so the open corners of the cross stay open
  for leg in [[Vector3(x-.028*s,0.,-.37),Vector3(x-.028*s,.845,.27)],[Vector3(x+.050*s,0.,.37),Vector3(x+.050*s,.845,-.27)]]:
   fence((leg[0]+leg[1])*.5,Vector3(.080,leg[0].distance_to(leg[1]),.080),upright(leg[1]-leg[0]))
  fence(Vector3(x,.835,0),Vector3(.064,.064,.72))
 # Rails low down, and split poles laid across them for a shelf
 for z in [-.20,.20]:
  pole(Vector3(-.80,.225,z*1.02),Vector3(.80,.225,z*1.02),.030)
  for x in [-.62,.62]: lash(Vector3(x,.225,z*1.02),Vector3.RIGHT,.036,5,.0060)
 for i in 9:
  var x=-.50+i*.125
  hew("log",Vector3(x+rng.randf_range(-.006,.006),.268,-.285),Vector3(x+rng.randf_range(-.006,.006),.268,.29),.108,.026,Vector3.UP,{"edge":.006,"ease":.008})
 fence(Vector3(0,.268,0),Vector3(1.11,.028,.575))
 for z in [-.204,.204]: fence(Vector3(0,.225,z),Vector3(1.60,.056,.056))
 # The top: three thick slabs split from one log, bark left on the outer edges
 var zs=[-.262,.0,.262]
 for i in 3: hew("split",Vector3(-.865+rng.randf_range(-.02,.02),TOP-.036,zs[i]),Vector3(.865+rng.randf_range(-.02,.02),TOP-.036,zs[i]),.254,.072,Vector3.UP,{"edge":.010,"ease":.012,"rough":.0055,"tone":[.95,1.06,.88][i],"step":.06,"apart":.06})
 for z in [-.392,.392]: hew("bark",Vector3(-.85,TOP-.040,z),Vector3(.85,TOP-.040,z),.030,.062,Vector3.UP,{"edge":.008,"ease":.014,"rough":.010,"step":.05,"apart":.03})
 for x in [-.62,.62]:
  for z in zs:
   for d in [-.055,.055]: turn("ash",[Vector2(.013,-.01),Vector2(.013,.002),Vector2(.010,.006),Vector2(0,.007)],Vector3(x,TOP,z+d),Vector3.UP,9)
 fence(Vector3(0,TOP-.038,0),Vector3(1.74,.076,.81))
 fence(Vector3(-.12,TOP+.054,-.232),Vector3(.36,.10,.105))
 # Two posts at the back carry a plate off the wreck
 for x in [-.72,.72]:
  pole(Vector3(x,.0,BACK-.035),Vector3(x+signf(x)*.012,1.70,BACK-.035),.036)
  lash(Vector3(x,.80,BACK-.030),Vector3.UP,.043,6,.0065)
  fence(Vector3(x,.85,BACK-.035),Vector3(.075,1.70,.075))
 pole(Vector3(-.86,1.625,BACK-.030),Vector3(.86,1.61,BACK-.030),.030)
 for x in [-.72,.72]: lash(Vector3(x,1.618,BACK-.032),Vector3(1.,.8*signf(x),0),.050,5,.0065)
 hull_plate(Vector3(.0,1.305,BACK+.020))
 fence(Vector3(0,1.305,BACK+.022),Vector3(1.23,.49,.036))
 fence(Vector3(0,1.615,BACK-.03),Vector3(1.72,.06,.06))
 for x in [-.50,.02,.50]:
  for d in [-1.,1.]: tube("cord",curve([Vector3(x+d*.018,1.500,BACK+.030),Vector3(x+d*.010,1.560,BACK+.022),Vector3(x+d*.004,1.625,BACK+.008),Vector3(x+d*.004,1.652,BACK-.030)],3),.0055,6)
 # Hung on it: a saw cut from the same plate, a coil of cord, a pair of tongs bent from pipe
 peg(Vector3(-.055,1.385,BACK+.028))
 saw(Vector3(-.50,1.345,BACK+.046),Vector3(0,0,.05),.40,"iron")
 peg(Vector3(-.47,1.385,BACK+.028))
 for i in 7: hoop("cord",Vector3(.24+rng.randf_range(-.004,.004),1.255,BACK+.034+i*.0055),Vector3(rng.randf_range(-.06,.06),rng.randf_range(-.06,.06),1).normalized(),.082+rng.randf_range(-.007,.007),.0062,26,6)
 lash(Vector3(.24,1.340,BACK+.050),Vector3.RIGHT,.028,5,.0052)
 peg(Vector3(.24,1.345,BACK+.028))
 peg(Vector3(.47,1.405,BACK+.028))
 tongs(Vector3(.47,1.415,BACK+.052),.30)
 # On the top: a flat rock to strike on, the stone hammer, a point half made, MARA's slate
 stone(box8(Vector3(-.70,TOP-.012,-.085),Vector3(-.345,TOP+.092,.215)),1.,.030,"rock",.012)
 fence(Vector3(-.522,TOP+.04,.065),Vector3(.35,.10,.30))
 maul(Vector3(-.375,TOP+.034,.290),laid(-1.42))
 pole(Vector3(-.14,TOP+.018,.215),Vector3(.62,TOP+.017,.300),.0165,"ash")
 lash(Vector3(-.118,TOP+.018,.2175),Vector3(1,0,.11),.0190,6,.0042)
 at_pose(Vector3(-.155,TOP+.019,.213),Vector3(0,-.11,0))
 skin("black",[[.045,.010,.007],[0.,.027,.011],[-.055,.023,.009],[-.110,.004,.002]].map(func(s): return [Vector2(-1,0),Vector2(-.3,.9),Vector2(.4,1.),Vector2(1,0),Vector2(.3,-.9),Vector2(-.4,-1.)].map(func(q): return Vector3(s[0],q.y*s[2],q.x*s[1]))),true,false,Vector3(-.03,0,0))
 pose=Transform3D.IDENTITY
 for i in 9:
  var chip=Vector3(-.26+rng.randf_range(-.07,.10),TOP+.005,.06+rng.randf_range(-.10,.09))
  lump("black",chip,Vector3(rng.randf_range(.012,.030),.008,rng.randf_range(.010,.022)),rng.randf()*TAU,5)
 slate(Vector3(.38,TOP+.012,-.055),-.16,"hull")
 # Hide rolled and tied at the back corner
 turn("hide",[Vector2(0,0),Vector2(.052,.002),Vector2(.056,.02),Vector2(.054,.17),Vector2(.057,.34),Vector2(.051,.36),Vector2(0,.361)],Vector3(-.30,TOP+.054,-.235),Vector3(1,0,.06),18)
 for x in [-.21,-.05]: lash(Vector3(x,TOP+.054,-.232),Vector3.RIGHT,.0575,3,.0048)
 # Under it: timber and stones waiting
 for q in [[-.46,.318,-.10,.040],[-.46,.316,.0,.037],[-.45,.318,.10,.041],[-.455,.383,-.05,.038],[-.445,.384,.055,.036]]: pole(Vector3(q[0]+rng.randf_range(-.03,.03),q[1],q[2]),Vector3(q[0]+.50+rng.randf_range(-.03,.03),q[1],q[2]+rng.randf_range(-.01,.01)),q[3],"log")
 fence(Vector3(-.20,.345,0),Vector3(.52,.14,.27))
 for q in [[.20,.31,-.10,.15],[.36,.315,.0,.17],[.22,.31,.10,.14],[.29,.405,.0,.13]]: stone(box8(Vector3(q[0]-q[3]*.5,q[1]-.035,q[2]-q[3]*.42),Vector3(q[0]+q[3]*.5,q[1]+.060,q[2]+q[3]*.42)),rng.randf_range(.85,1.1),.028,"rock",.012)
 fence(Vector3(.29,.35,0),Vector3(.33,.16,.30))

# A dented panel from the wreck, its orange paint half gone
func hull_plate(at):
 at_pose(at,Vector3(0,0,.012))
 var w=1.24
 var h=.49
 var rows=[]
 for face_z in [0.]:
  for j in 9:
   rows.append(range(17).map(func(i):
    var p=Vector2((i/16.-.5)*w,(j/8.-.5)*h)
    var bite=.012*grain.get_noise_2d(p.x*9.,p.y*9.)
    var bow=grain.get_noise_2d(p.x*2.6+4.,p.y*2.6)*.018
    return Vector3(p.x+(bite if i in [0,16] else 0.),p.y+(bite if j in [0,8] else 0.),bow)))
 var lit=skins["paint"]
 skin("paint",rows,false,true,Vector3(0,0,-4.))
 # Its cut edge, and the grey back
 for e in [rows[0],rows[8],rows.map(func(r): return r[0]),rows.map(func(r): return r[16])]: skin("hull",[e,e.map(func(q): return q+Vector3(0,0,-.010))],false,true,Vector3.ZERO)
 skin("hull",rows.map(func(r): return r.map(func(q): return q+Vector3(0,0,-.010))),false,true,Vector3(0,0,4.))
 skins["paint"]=lit
 # A stiffening rib riveted across the top and bottom
 for y in [-.205,.205]:
  board("hull",Vector3(0,y,.010),Vector3(w-.05,.034,.016),.004)
  rivets(Vector3(-w*.5+.06,y,.018),Vector3(w*.5-.06,y,.018),9,Vector3.BACK,.0095,"steel")
 pose=Transform3D.IDENTITY

# ---- 2: the Capwood bench ----

func b_capwood():
 for x in [-1.,1.]:
  for z in [-.285,.300]:
   var out=signf(z)
   stone(box8(Vector3(x*.745-.088,0,z-.088),Vector3(x*.745+.088,.095,z+.088)),rng.randf_range(.9,1.1),.013,"black",.005)
   hew("dusk",Vector3(x*.745,.09,z),Vector3(x*.745,.835,z),.122,.122,Vector3.BACK,{"ease":.012,"ends":[false,false]})
   shoe(Vector3(x*.745,.745,z),.136,.135,x,out)
   shoe(Vector3(x*.745,.135,z),.136,.085,x,out)
   fence(Vector3(x*.745,.42,z),Vector3(.14,.84,.14))
 # Rails, a drawer case under the right half, and a shelf
 hew("dusk",Vector3(-.69,.775,.312),Vector3(.02,.775,.312),.105,.052,Vector3.BACK,{"snug":true})
 hew("dusk",Vector3(-.69,.775,-.300),Vector3(.69,.775,-.300),.105,.052)
 for x in [-.755,.755]: hew("dusk",Vector3(x,.775,-.23),Vector3(x,.775,.245),.105,.052,Vector3.RIGHT)
 board("dusk",Vector3(.352,.760,.02),Vector3(.655,.140,.56),.006)
 for i in 2:
  var x=.195+i*.322
  board("s3",Vector3(x,.760,.312),Vector3(.300,.112,.026),.007,Basis.IDENTITY,1.35)
  board("s1",Vector3(x,.760,.3255),Vector3(.246,.066,.004),.002,Basis.IDENTITY,1.3)
  turn("brass",[Vector2(.022,0),Vector2(.021,.004),Vector2(.008,.007),Vector2(.007,.016),Vector2(.015,.022),Vector2(.0165,.028),Vector2(.012,.034),Vector2(0,.036)],Vector3(x,.760,.327),Vector3.BACK,16)
 fence(Vector3(.352,.765,.02),Vector3(.66,.15,.60))
 fence(Vector3(0,.775,-.30),Vector3(1.4,.11,.055))
 for x in [-.755,.755]: fence(Vector3(x,.775,.007),Vector3(.052,.105,.475))
 fence(Vector3(-.33,.775,.312),Vector3(.72,.11,.055))
 for z in [-.285,.300]: hew("dusk",Vector3(-.69,.215,z),Vector3(.69,.215,z),.072,.056)
 for i in 11: hew("dusk",Vector3(-.60+i*.120,.266,-.325),Vector3(-.60+i*.120+rng.randf_range(-.003,.003),.266,.345),.110,.028,Vector3.UP,{"ease":.006,"rough":.003,"tone":rng.randf_range(.8,1.2)})
 fence(Vector3(0,.255,.0),Vector3(1.40,.06,.68))
 # Butcher block, waxed, with an iron strip let into the front edge
 staves(-.89,.89,-.40,.40,TOP,.088,14)
 board("iron",Vector3(0,TOP-.044,.402),Vector3(1.74,.040,.008),.002)
 rivets(Vector3(-.83,TOP-.044,.406),Vector3(.83,TOP-.044,.406),11,Vector3.BACK,.0085,"steel")
 for x in [-1.,1.]: board("iron",Vector3(x*.889,TOP-.044,0),Vector3(.010,.060,.60),.003)
 fence(Vector3(0,TOP-.044,0),Vector3(1.79,.088,.81))
 vise(Vector3(-.60,TOP+.008,.395))
 # Tool board: planks between posts, a shelf along the top
 for x in [-.80,.80]:
  hew("dusk",Vector3(x,TOP,BACK+.045),Vector3(x,1.70,BACK+.045),.086,.086,Vector3.BACK,{"ease":.010})
  shoe(Vector3(x,TOP+.045,BACK+.045),.100,.090,signf(x),1.)
  shoe(Vector3(x,1.660,BACK+.045),.100,.070,signf(x),1.)
  fence(Vector3(x,1.31,BACK+.045),Vector3(.10,.80,.10))
 for i in 5: hew("dusk",Vector3(-.765,TOP+.075+i*.128,BACK+.020),Vector3(.765,TOP+.075+i*.128,BACK+.020),.124,.030,Vector3.BACK,{"ease":.005,"rough":.0025,"tone":[1.25,.92,1.12,.85,1.2][i],"ends":[false,false]})
 fence(Vector3(0,1.27,BACK+.02),Vector3(1.55,.70,.035))
 hew("dusk",Vector3(-.90,1.640,BACK+.095),Vector3(.90,1.640,BACK+.095),.190,.034,Vector3.UP,{"ease":.007,"rough":.003,"tone":1.15})
 fence(Vector3(0,1.64,BACK+.095),Vector3(1.8,.036,.19))
 fence(Vector3(-.60,1.717,BACK+.095),Vector3(.125,.120,.125))
 fence(Vector3(-.42,1.702,BACK+.090),Vector3(.098,.090,.098))
 fence(Vector3(.30,1.707,BACK+.092),Vector3(.230,.100,.135),Basis(Vector3.UP,.05))
 for x in [-.45,.45]:
  board("iron",Vector3(x,1.570,BACK+.042),Vector3(.034,.115,.010),.003)
  tube("iron",curve([Vector3(x,1.525,BACK+.046),Vector3(x,1.535,BACK+.100),Vector3(x,1.590,BACK+.150),Vector3(x,1.622,BACK+.165)],4),.0085,8)
 # Hanging: hammer, saw, tongs, square. Chisels stand in a rack.
 var z=BACK+.036
 for x in [-.655,-.625]: peg(Vector3(x,1.470,z))
 hammer(Vector3(-.640,1.160,z+.030),Vector3(0,PI*.5,0),.33)
 for x in [-.44,-.12]: peg(Vector3(x,1.475,z))
 saw(Vector3(-.50,1.440,z+.022),Vector3(0,0,.03),.40)
 peg(Vector3(.12,1.480,z))
 tongs(Vector3(.12,1.488,z+.024),.34)
 board("s2",Vector3(.46,1.335,z+.020),Vector3(.42,.030,.050),.005)
 for i in 6: chisel(Vector3(.29+i*.068,1.372+rng.randf_range(-.004,.004),z+.022),Vector3(0,0,rng.randf_range(-.03,.03)),.105+.004*i,[.010,.014,.018,.022,.026,.030][i])
 # On the shelf: a pot of resin, amber lumps, a coil of fibre, small boxes
 clay_pot(Vector3(-.60,1.657,BACK+.095),.070,.120)
 clay_pot(Vector3(-.42,1.657,BACK+.090),.055,.090)
 for i in 3: hoop("cord",Vector3(-.10,1.668+i*.016,BACK+.095),Vector3(rng.randf_range(-.05,.05),1,rng.randf_range(-.05,.05)).normalized(),.066+rng.randf_range(-.004,.004),.0085,26,7)
 board("s1",Vector3(.30,1.707,BACK+.092),Vector3(.230,.100,.135),.006,Basis(Vector3.UP,.05),1.3)
 board("brass",Vector3(.297,1.705,BACK+.163),Vector3(.040,.026,.006),.002,Basis(Vector3.UP,.05))
 # Glowcap lamp on the left post
 lantern_at(Vector3(.80,1.33,BACK+.088))
 # On the top: a wooden screw clamp holding two boards, resin at the joint, a plane, the slate
 glue_up(Vector3(-.13,TOP,.115))
 plane_tool(Vector3(.30,TOP,.235),.28)
 for i in 13: shaving(Vector3(.12+rng.randf_range(-.10,.28),TOP+.006,.255+rng.randf_range(-.06,.10)))
 slate(Vector3(.50,TOP+.012,-.085),-.20,"brass")
 # Stock on the shelf: planks, Blackstone, bars of alloy
 for i in 3:
  for j in 2: board(["s1","s3","dusk"][(i+j)%3],Vector3(-.36+rng.randf_range(-.02,.02),.300+i*.036,-.105+j*.185),Vector3(.56,.033,.165),.005,Basis(Vector3.UP,rng.randf_range(-.025,.025)),1.2)
 fence(Vector3(-.36,.335,0),Vector3(.58,.115,.36))
 for q in [[.12,.330,-.09],[.12,.330,.09],[.125,.425,.0]]: stone(box8(Vector3(q[0]-.085,q[1]-.048,q[2]-.075),Vector3(q[0]+.085,q[1]+.048,q[2]+.075)),rng.randf_range(.85,1.1),.016,"black",.007)
 fence(Vector3(.12,.37,0),Vector3(.18,.20,.33))
 for i in 7: ingot(Vector3(.43+(i%4)*.074 if i<4 else .467+(i-4)*.074,.300 if i<4 else .341,.0+rng.randf_range(-.008,.008)),"steel")
 fence(Vector3(.54,.32,0),Vector3(.32,.085,.24))

# An iron sleeve with studs on the two faces you see
func shoe(at,w,h,sx,sz):
 board("iron",at,Vector3(w,h,w),.006,Basis.IDENTITY,1.45)
 for u in [-1.,1.]:
  for v in ([-1.,1.] if h>.08 else [0.]):
   stud(at+Vector3(u*(w*.5-.026),v*(h*.5-.024),sz*w*.5),Vector3(0,0,sz),.0115,"steel")
   stud(at+Vector3(sx*w*.5,v*(h*.5-.024),u*(w*.5-.026)),Vector3(sx,0,0),.0115,"steel")

func ingot(at,key):
 var rows=[]
 for s in [[0.,.033,.105],[.004,.035,.107],[.034,.026,.096],[.038,.023,.093]]: rows.append([Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)].map(func(q): return at+Vector3(q.x*s[1],s[0]-.018,q.y*s[2])))
 skin(key,rows,true,false,at)
 lid(key,rows[-1],Vector3.UP)

func clay_pot(at,r,h):
 turn("clay",[Vector2(0,0),Vector2(r*.70,0),Vector2(r*.90,h*.14),Vector2(r,h*.45),Vector2(r*.92,h*.74),Vector2(r*.74,h*.90),Vector2(r*.78,h*.97),Vector2(r*.76,h),Vector2(r*.68,h),Vector2(r*.64,h*.92),Vector2(r*.70,h*.80)],at,Vector3.UP,28)
 turn("amber",[Vector2(r*.70,h*.83),Vector2(r*.5,h*.86),Vector2(0,h*.88)],at,Vector3.UP,24)
 # Resin that ran down the side and set
 for i in 5:
  var a=.6+i*.55+rng.randf_range(-.1,.1)
  var out=Vector3(cos(a),0,sin(a))
  var run=[]
  for k in 5:
   var t=k/4.*rng.randf_range(.35,.55)
   var rr=[.79,.80,.95,1.01,1.01][k]*r
   run.append(at+out*rr+Vector3.UP*h*(.99-t))
  tube("amber",run,[.0055,.006,.0055,.006,.0075],7)

func glue_up(at):
 # Two boards being joined, with amber squeezed out along the seam
 var by=Basis(Vector3.UP,.10)
 for z in [-1.,1.]: board(["s2","s0"][int(z>0.)],at+by*Vector3(0,.018,z*.062),Vector3(.44,.034,.121),.004,by,1.15)
 for i in 16: lump("amber",at+by*Vector3(-.20+i*.027,.036,rng.randf_range(-.003,.003)),Vector3(rng.randf_range(.016,.030),.010,.011),rng.randf()*TAU,7)
 for x in [-.13,.13]:
  var f=Transform3D(by,at+by*Vector3(x,0,0))
  pose=f
  for z in [-.142,.142]: board("dusk",Vector3(0,.052,z),Vector3(.034,.092,.034),.006,Basis.IDENTITY,1.35)
  board("dusk",Vector3(0,.092,0),Vector3(.034,.030,.36),.006,Basis.IDENTITY,1.35)
  # The wooden screw that pulls it tight
  var line=[Vector2(0,0)]
  for i in 9: line.append_array([Vector2(.0095,.002+i*.0085),Vector2(.0125,.006+i*.0085)])
  line.append_array([Vector2(.013,.082),Vector2(.021,.090),Vector2(.023,.110),Vector2(.021,.150),Vector2(.014,.160),Vector2(0,.161)])
  turn("s2",line,Vector3(0,.045,.128),Vector3.BACK,14)
  pose=Transform3D.IDENTITY
 fence(at+Vector3(0,.05,0),Vector3(.46,.10,.36),by)

func plane_tool(at,yaw):
 pose=Transform3D(Basis(Vector3.UP,yaw),at)
 plate_up("s1",[Vector2(-.115,0),Vector2(.115,0),Vector2(.115,.050),Vector2(.045,.056),Vector2(-.090,.056),Vector2(-.115,.044)],.031)
 board("steel",Vector3(-.006,.072,0),Vector3(.0045,.120,.044),.001,Basis(Vector3.BACK,.72))
 board("dusk",Vector3(.010,.068,0),Vector3(.016,.080,.044),.004,Basis(Vector3.BACK,.72))
 turn("s3",[Vector2(.011,0),Vector2(.009,.014),Vector2(.016,.030),Vector2(.017,.040),Vector2(.011,.049),Vector2(0,.051)],Vector3(.082,.052,0),Vector3.UP,14)
 tube("s3",curve([Vector3(-.075,.050,0),Vector3(-.084,.078,0),Vector3(-.072,.106,0),Vector3(-.060,.126,0)],3),[.014,.0135,.012,.011,.0105,.0105,.011,.012,.012,.0125],10)
 pose=Transform3D.IDENTITY

# A side profile given width along Z on both sides
func plate_up(key,outline,half):
 var kept=pose
 plate(key,outline,0.,half,.004)
 pose=kept*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
 plate(key,outline.map(func(q): return Vector2(-q.x,q.y)),0.,half,.004)
 pose=kept

func shaving(at):
 var a=rng.randf()*TAU
 var f=Basis(Vector3.UP,a)
 var r=rng.randf_range(.007,.013)
 var turns=rng.randf_range(1.,1.7)
 var rows=[]
 for w in [-.009,.009]: rows.append(range(12).map(func(i):
  var t=TAU*turns*i/11.
  return at+f*Vector3(cos(t)*r*(1.+i*.03),r+sin(t)*r*(1.+i*.03),w)))
 skin("s2",rows,false,true,at+Vector3(0,r,0))

# A Glowcap in a caged lamp, on an iron arm off the post
func lantern_at(at):
 board("iron",at+Vector3(0,.18,.0),Vector3(.046,.130,.010),.003)
 for y in [.135,.225]: rivet(at+Vector3(0,y,.005),Vector3.BACK,.0075,"steel")
 tube("iron",curve([at+Vector3(0,.170,.0),at+Vector3(0,.215,.045),at+Vector3(0,.238,.095),at+Vector3(0,.232,.128),at+Vector3(0,.212,.132)],4),.0070,8)
 var mid=at+Vector3(0,.0,.130)
 hoop("iron",mid+Vector3(0,.200,0),Vector3.RIGHT,.0155,.0042,16,7)
 turn("iron",[Vector2(0,.104),Vector2(.070,.104),Vector2(.073,.110),Vector2(.060,.122),Vector2(.034,.158),Vector2(.020,.168),Vector2(.018,.182),Vector2(0,.186)],mid,Vector3.UP,8)
 turn("iron",[Vector2(0,-.112),Vector2(.062,-.112),Vector2(.066,-.106),Vector2(.066,-.092),Vector2(.060,-.088),Vector2(0,-.088)],mid,Vector3.UP,8)
 for i in 4:
  var a=PI*.5*i+PI*.25
  tube("iron",[mid+Vector3(cos(a)*.054,-.095,sin(a)*.054),mid+Vector3(cos(a)*.054,.108,sin(a)*.054)],.0048,6)
 hoop("iron",mid+Vector3(0,.008,0),Vector3.UP,.054,.0038,24,6)
 use("glass")
 var kept=glow
 glow=1.6
 # turn() picks its own surface, so the glass is laid here
 for i in 16:
  var q=[]
  var n=[]
  for k in [[i,-.088],[i+1,-.088],[i+1,.104],[i,.104]]:
   var a=TAU*k[0]/16.
   q.append(mid+Vector3(cos(a)*.047,k[1],sin(a)*.047))
   n.append(Vector3(cos(a),0,sin(a)))
  quad(q,n,[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)])
 glow=kept
 fence(mid,Vector3(.14,.30,.14))

# ---- 3: the fired bench ----

const HW=.86   # half the width of the brickwork
const HD=.36   # half its depth
const LEG=.40  # how wide each pier is

# Brick on all four sides of a block
func brick_box(lo,hi,sides="fblr",o={}):
 var w=hi.x-lo.x
 var d=hi.z-lo.z
 var h=o.get("high",BH)
 var long=w/maxf(1.,roundf(w/.215))
 var deep=d/maxf(1.,roundf(d/.215))
 var each=func(origin,u,out,run,step): lay(plane(origin,u,Vector3.UP,out),0.,run-PROUD*2.,lo.y,hi.y,{"long":step,"high":h,"u_from":-PROUD,"v_from":lo.y,"wrap":[true,true,false,false]})
 if "f" in sides: each.call(Vector3(lo.x+PROUD,0,hi.z-PROUD),Vector3.RIGHT,Vector3.BACK,w,long)
 if "b" in sides: each.call(Vector3(hi.x-PROUD,0,lo.z+PROUD),Vector3.LEFT,Vector3.FORWARD,w,long)
 if "r" in sides: each.call(Vector3(hi.x-PROUD,0,hi.z-PROUD),Vector3.FORWARD,Vector3.RIGHT,d,deep)
 if "l" in sides: each.call(Vector3(lo.x+PROUD,0,lo.z+PROUD),Vector3.BACK,Vector3.LEFT,d,deep)

func b_fired():
 var base=.09
 var under=.81
 for s in [-1.,1.]:
  blocks(Vector3(minf(s*HW,s*(HW-LEG))-.025,0,-HD-.025),Vector3(maxf(s*HW,s*(HW-LEG))+.025,base,-.02),2)
  blocks(Vector3(minf(s*HW,s*(HW-LEG))-.025,0,-.02),Vector3(maxf(s*HW,s*(HW-LEG))+.025,base,HD+.025),2)
  brick_box(Vector3(minf(s*HW,s*(HW-LEG)),base,-HD),Vector3(maxf(s*HW,s*(HW-LEG)),under,HD),"fblr",{"high":.09})
  fence(Vector3(s*(HW-LEG*.5),under*.5,0),Vector3(LEG,under,HD*2.))
 # The arch between them, open right through
 var w=HW-LEG
 var spring=.455
 var rise=.235
 var rw=(w*w+rise*rise)/(2.*rise)
 var cy=spring+rise-rw
 var aw=asin(w/rw)
 var ring=.105
 for side in [1.,-1.]:
  var z=(HD-PROUD)*side
  var out=Vector3.BACK*side
  var polar=func(u,v):
   var a=u/rw
   return [Vector3(sin(a)*(rw+v),cy+cos(a)*(rw+v),z),out]
  knives=[Plane(Vector3.RIGHT,-w),Plane(Vector3.LEFT,-w),Plane(Vector3.DOWN,-under)]
  lay(polar,-(aw+.2)*rw,(aw+.2)*rw,0.,ring,{"long":(aw*2.*rw)/11.,"high":ring,"bond":0.,"u_from":-aw*rw})
  var flat=plane(Vector3(-w*side,0,z),Vector3.RIGHT*side,Vector3.UP,out)
  lay(flat,0.,w*2.,spring,under,{"long":.23,"high":.09,"v_from":.09,"keep":outside(Vector2(w,cy),rw+ring+JOINT*.4)})
  sheet("mortar",plane(Vector3(-w*side,0,z-.002*side),Vector3.RIGHT*side,Vector3.UP,out),0.,w*2.,spring,under,14,6,0.,outside(Vector2(w,cy),rw+.004),.8)
 knives=[Plane(Vector3.RIGHT,-w),Plane(Vector3.LEFT,-w)]
 lay(func(u,v):
  var a=v/(rw+PROUD)
  return [Vector3(sin(a)*(rw+PROUD),cy+cos(a)*(rw+PROUD),HD-PROUD-u),Vector3(-sin(a),-cos(a),0)],0.,HD*2.-PROUD*2.,-(aw+.1)*rw,(aw+.1)*rw,{"long":.24,"high":.10,"bond":.5,"wrap":[true,true,false,false]})
 knives=[]
 for i in 5:
  var a=lerpf(-aw,aw,(i+.5)/5.)
  var y=cy+cos(a)*rw
  fence(Vector3(sin(a)*rw,(y+under)*.5,0),Vector3(w*2./5.,under-y,HD*2.))
 # Keystone
 for side in [1.,-1.]: stone(range(8).map(func(k): return Vector3((.050 if k&2 else .038)*(1. if k&1 else -1.),cy+rw+(ring+.012 if k&2 else -.010),(HD-.05 if (k&4)==0 else HD+.020)*side)) if side>0. else range(8).map(func(k): return Vector3((.050 if k&2 else .038)*(1. if k&1 else -1.),cy+rw+(ring+.012 if k&2 else -.010),(-HD-.020 if (k&4)==0 else -HD+.05))),1.,.007,"ironstone",.003)
 # The floor of the opening, where iron and coal are kept
 for i in 4: blocks(Vector3(-w-.005+i*w*.5+.002,0,-HD+.02),Vector3(-w+(i+1)*w*.5-.002,.045,HD-.02),2,2)
 fence(Vector3(0,.022,0),Vector3(w*2.,.045,HD*2.-.04))
 for tier in 3:
  for i in 4-tier: ingot(Vector3(-.330+(i+tier*.5)*.074,.064+tier*.041,.06+rng.randf_range(-.008,.008)),"iron")
 fence(Vector3(-.22,.105,.06),Vector3(.32,.13,.24))
 # A copper-hooped scuttle of coal
 turn("iron",[Vector2(0,0),Vector2(.112,0),Vector2(.118,.006),Vector2(.142,.205),Vector2(.149,.209),Vector2(.149,.219),Vector2(.139,.219),Vector2(.128,.150)],Vector3(.215,.046,.05),Vector3.UP,28)
 turn("copper",[Vector2(.134,.142),Vector2(.1395,.144),Vector2(.1425,.166),Vector2(.137,.168)],Vector3(.215,.046,.05),Vector3.UP,28)
 for i in 46:
  var a=rng.randf()*TAU
  var k=sqrt(rng.randf())
  lump("coal",Vector3(.215+cos(a)*k*.112,.046+.175+.050*(1.-k*k),.05+sin(a)*k*.112),Vector3(.050,.038,.046)*rng.randf_range(.7,1.2),rng.randf()*TAU,7)
 fence(Vector3(.215,.155,.05),Vector3(.24,.22,.24))
 # The top: thick Cinderwood planks in an iron band, with a striking plate let in
 var y=TOP
 for i in 5: hew("dusk",Vector3(-.905,y-.048,-.325+i*.1625),Vector3(.905,y-.048,-.325+i*.1625),.158,.092,Vector3.UP,{"ease":.006,"rough":.0030,"tone":rng.randf_range(1.05,1.45),"ends":[false,false],"snug":false})
 for z in [-.413,.413]:
  board("iron",Vector3(0,y-.047,z),Vector3(1.844,.098,.014),.004,Basis.IDENTITY,1.45)
  rivets(Vector3(-.84,y-.047,z+signf(z)*.007),Vector3(.84,y-.047,z+signf(z)*.007),9,Vector3(0,0,signf(z)),.0125,"steel")
 for x in [-.915,.915]:
  board("iron",Vector3(x,y-.047,0),Vector3(.014,.098,.84),.004,Basis.IDENTITY,1.45)
  rivets(Vector3(x+signf(x)*.007,y-.047,-.33),Vector3(x+signf(x)*.007,y-.047,.33),4,Vector3(signf(x),0,0),.0125,"steel")
 fence(Vector3(0,y-.047,0),Vector3(1.84,.096,.84))
 board("iron",Vector3(-.16,y+.002,.13),Vector3(.50,.014,.40),.004,Basis.IDENTITY,1.6)
 for x in [-1.,1.]:
  for z in [-1.,1.]: rivet(Vector3(-.16+x*.222,y+.009,.13+z*.172),Vector3.UP,.010,"steel")
 vise(Vector3(-.655,y+.008,.400),"iron","brass")
 splash(y)
 grinder(Vector3(.655,y,.06))
 # On the plate: a blade blank, hot end toward the wall, a hammer; the slate beside it
 at_pose(Vector3(-.17,y+.0125,.155),Vector3(0,.22,0))
 plate_flat("steel",[Vector2(-.185,-.020),Vector2(.105,-.031),Vector2(.165,-.006),Vector2(.120,.028),Vector2(-.185,.018)],0.,.009)
 pose=Transform3D.IDENTITY
 hammer(Vector3(-.365,y+.032,.262),laid(PI*.5-.22),.30,"iron",1.15)
 slate(Vector3(.275,y+.012,-.030),-.16,"iron")

func plate_flat(key,outline,y0,y1):
 var was=pose
 pose=was*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)
 plate(key,outline.map(func(q): return Vector2(q.x,-q.y)),y0,y1,.0045)
 pose=was

# The brick back: two low pillars, a round-headed Stormglass light between them, white tile along the top
func splash(y):
 var zb=-HD-.045
 var zf=zb+.115
 var r=.400
 var ring=.095
 var foot=y+.115
 var mid=Vector3(0,foot,0)
 var crown=foot+r+ring+.020
 var out=Vector3.BACK
 var half=HW
 for side in [1.,-1.]:
  out=Vector3.BACK*side
  var z=zf-PROUD if side>0. else zb+PROUD
  var polar=func(u,v):
   var a=u/r
   return [Vector3(sin(a)*(r+v),foot+cos(a)*(r+v),z),out]
  lay(polar,-PI*.5*r,PI*.5*r,0.,ring,{"long":PI*r/15.,"high":ring,"bond":0.,"u_from":-PI*.5*r})
  var flat=plane(Vector3((-half+PROUD)*side,0,z),Vector3.RIGHT*side,Vector3.UP,out)
  var m=Vector2(half-PROUD,foot)
  lay(flat,0.,half*2.-PROUD*2.,y,crown,{"long":.215,"high":.0888,"v_from":y,"u_from":-PROUD,"wrap":[true,true,false,false],"keep":func(lo,hi):
   if hi.y<=foot+.001: return 1
   return outside(m,r+ring+JOINT*.4).call(Vector2(lo.x,maxf(lo.y,foot)),hi)})
  sheet("mortar",plane(Vector3(-half*side,0,z-.002*side),Vector3.RIGHT*side,Vector3.UP,out),0.02,half*2.-.02,foot-.02,crown,20,8,0.,outside(Vector2(half,foot),r+.004),.8)
 for s in [-1.,1.]: lay(plane(Vector3(s*(half-PROUD),0,zf-PROUD if s>0. else zb+PROUD),Vector3.FORWARD*s,Vector3.UP,Vector3.RIGHT*s),0.,.115-PROUD*2.,y,crown,{"long":.115,"high":.0888,"bond":0.,"v_from":y,"u_from":-PROUD,"wrap":[true,true,false,false]})
 # Inside the round opening
 lay(func(u,v):
  var a=v/(r+PROUD)
  return [Vector3(sin(a)*(r+PROUD),foot+cos(a)*(r+PROUD),zf-PROUD-u),Vector3(-sin(a),-cos(a),0)],0.,.115-PROUD*2.,-PI*.5*r,PI*.5*r,{"long":.115,"high":.09,"bond":0.,"wrap":[true,true,false,false]})
 board("iron",Vector3(0,foot-.004,(zb+zf)*.5),Vector3(r*2.-.01,.030,.120),.004)
 # Two courses of white tile to finish it
 for i in 8:
  var x=-half-.02+(i+.5)*(half*2.+.04)/8.
  unit("tile",Vector3(x,crown+.012,(zb+zf)*.5),Vector3((half*2.+.04)/8.-.006,.026,.165),Basis(Vector3.BACK,rng.randf_range(-.004,.004)),.007)
 for i in 7:
  var x=-half+.09+(i+.5)*(half*2.-.18)/7.
  unit("tile",Vector3(x,crown+.037,(zb+zf)*.5),Vector3((half*2.-.18)/7.-.006,.024,.105),Basis(Vector3.BACK,rng.randf_range(-.004,.004)),.007)
 # The fan: iron ribs from a hub, Stormglass between
 var zm=(zb+zf)*.5
 var rim=[]
 for i in 25:
  var a=lerpf(-PI*.5,PI*.5,i/24.)
  rim.append(Vector3(sin(a)*(r-.014),foot+.012+cos(a)*(r-.026),zm))
 tube("iron",rim,.014,8)
 knives=[Plane(Vector3.UP,foot+.004)]
 turn("iron",[Vector2(0,-.022),Vector2(.060,-.022),Vector2(.068,-.012),Vector2(.068,.012),Vector2(.060,.022),Vector2(0,.024)],Vector3(0,foot+.010,zm),Vector3.BACK,24)
 knives=[]
 for i in 6:
  var a=lerpf(-PI*.5,PI*.5,(i+1.)/7.)
  strut("iron",Vector3(sin(a)*.05,foot+.012+cos(a)*.05,zm),Vector3(sin(a)*(r-.014),foot+.012+cos(a)*(r-.026),zm),.014,.022,Vector3.BACK,.003)
 use("glass")
 shift=Vector2.ZERO
 for i in 28:
  var q=[]
  for k in [i,i+1]:
   var a=lerpf(-PI*.5,PI*.5,k/28.)
   q.append(Vector3(sin(a)*(r-.014),foot+.012+cos(a)*(r-.026),zm))
  for s in [-1.,1.]:
   var n=Vector3.BACK*s
   tri([Vector3(0,foot+.012,zm+s*.004),q[0]+n*.004,q[1]+n*.004],[n,n,n],[Vector2(.5,.6),Vector2(.5,.4),Vector2(.5,.4)])
 fence(Vector3(0,(y+crown)*.5,zm),Vector3(half*2.,crown-y,.115))
 fence(Vector3(0,crown+.012,zm),Vector3(half*2.+.04,.026,.165))
 fence(Vector3(0,crown+.037,zm),Vector3(half*2.-.18,.024,.105))
 # An iron rail either side, with the tongs and hammers
 for s in [-1.,1.]:
  tube("iron",[Vector3(s*.545,y+.500,zf+.040),Vector3(s*.835,y+.500,zf+.040)],.0085,10)
  for x in [.560,.820]:
   tube("iron",[Vector3(s*x,y+.500,zf-.004),Vector3(s*x,y+.500,zf+.040)],.0080,8)
   turn("iron",[Vector2(.022,0),Vector2(.021,.006),Vector2(.010,.010)],Vector3(s*x,y+.500,zf),Vector3.BACK,14)
  for x in [.535,.845]: turn("iron",[Vector2(0,-.012),Vector2(.0125,-.008),Vector2(.0145,0),Vector2(.0125,.008),Vector2(0,.012)],Vector3(s*x,y+.500,zf+.040),Vector3.RIGHT,12)
 tongs(Vector3(-.760,y+.505,zf+.052),.36)
 hammer(Vector3(-.625,y+.180,zf+.042),Vector3(0,PI*.5,0),.33,"steel")
 hammer(Vector3(.590,y+.165,zf+.042),Vector3(0,PI*.5,0),.345,"iron",1.35)

# A grindstone in an iron yoke over a copper trough, turned by a crank
func grinder(at):
 var hub=at+Vector3(0,.262,0)
 var r=.205
 for x in [-1.,1.]:
  strut("iron",at+Vector3(x*.082,.0,.105),hub+Vector3(x*.066,.0,.0),.034,.014,Vector3(x,0,0),.004)
  strut("iron",at+Vector3(x*.082,.0,-.105),hub+Vector3(x*.066,.0,.0),.034,.014,Vector3(x,0,0),.004)
  board("iron",at+Vector3(x*.090,.006,0),Vector3(.060,.014,.300),.004)
  for z in [-.128,.128]: rivet(at+Vector3(x*.094,.013,z),Vector3.UP,.010,"steel")
  turn("brass",[Vector2(.030,0),Vector2(.031,.010),Vector2(.024,.018),Vector2(.0125,.022)],hub+Vector3(x*.056,0,0),Vector3(x,0,0),18)
 turn("steel",[Vector2(0,-.105),Vector2(.0115,-.105),Vector2(.0115,.150),Vector2(0,.151)],hub,Vector3.RIGHT,14)
 # Worn a little hollow across the rim, wet and dark at the edge
 turn("whet",[Vector2(.020,-.036),Vector2(r*.50,-.037),Vector2(r*.90,-.036),Vector2(r*.985,-.032),Vector2(r,-.024),Vector2(r*.985,0),Vector2(r,.024),Vector2(r*.985,.032),Vector2(r*.90,.036),Vector2(r*.50,.037),Vector2(.020,.036)],hub,Vector3.RIGHT,48)
 for x in [-1.,1.]: turn("iron",[Vector2(.050,0),Vector2(.048,.006),Vector2(.020,.010)],hub+Vector3(x*.036,0,0),Vector3(x,0,0),18)
 # Trough
 var t=[]
 for s in [[.016,.056,.150],[.020,.060,.156],[.082,.066,.182],[.086,.070,.186],[.086,.064,.180],[.034,.055,.150]]: t.append(rounded(at+Vector3(0,s[0],0),s[1],s[2],.030))
 var way=at+Vector3(0,.05,0)
 skin("copper",t.slice(0,5),true,true,way)
 skin("copper",[t[4],t[5]],true,true,at+Vector3(0,.4,0),null)
 lid("soot",rounded(at+Vector3(0,.066,0),.063,.172,.030),Vector3.UP)
 # Crank on the outside
 var arm=Vector3(0,-.62,.78)
 strut("iron",hub+Vector3(.142,0,0)-arm*.018,hub+Vector3(.142,0,0)+arm*.118,.026,.012,Vector3.RIGHT,.004)
 turn("ash",[Vector2(0,0),Vector2(.012,.002),Vector2(.0155,.018),Vector2(.0165,.045),Vector2(.0140,.070),Vector2(.0155,.080),Vector2(.010,.088),Vector2(0,.089)],hub+Vector3(.150,0,0)+arm*.105,Vector3.RIGHT,14)
 # The wheel is round, so three turned blocks stand for it
 for i in 3: fence(hub,Vector3(.074,.400,.170),Basis(Vector3.RIGHT,PI*i/3.))
 fence(at+Vector3(0,.13,0),Vector3(.19,.26,.30))
 fence(hub+Vector3(.17,-.04,.045),Vector3(.10,.16,.16))

# ---- hewn timber and studs, as in outpost.gd ----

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
  tone*=minf(kept.r,.95)*rng.randf_range(.85,1.05)
  shift=Vector2(.5,.5)+Vector2(rng.randf_range(-.09,.09),rng.randf_range(-.09,.09))
  var row=P[0] if e==0 else P[-1]
  var mid=a if e==0 else b
  var n=-y if e==0 else y
  var flat=func(q): return Vector2((q-mid).dot(f.x),(q-mid).dot(f.z))*1.5
  for i in row.size()-1:
   tri([mid,row[i],row[i+1]],[n,n,n],[Vector2.ZERO,flat.call(row[i]),flat.call(row[i+1])],[1.,.86,.86])

func tints(list,v): list.append(clampf(v,.45,1.9))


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
