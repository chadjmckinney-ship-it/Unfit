extends "res://art/benches.gd"
# Seven's Kiln, after the glass shop in Eve's courtyard painting. Bakes models/kiln.res and the finished loads
# that stand on its ledge: kiln_brick.res, kiln_tile.res and kiln_pane.res.
# Run: godot --headless --path . -s art/kiln.gd
# Origin on the floor in the middle. The mouth faces +Z, with a ledge to its right (+X).
const MX=-.38   # middle of the dome
const R=.66
const BASE=.18
const SILL=.62  # floor of the chamber, and the top of the ledge
const GZ=.76    # face of the mouth
const IN=.25    # half the mouth, and the radius of its arch
const OUT=.40
const SPRING=.80
const SHIN=.13  # the same for the stoke hole
const SHY=.328
const TOPY=2.10
var line=[]
var run=[0.]

func work():
 skins.merge({"black":[20,.5,c(.62,.62,.70)],"coal":[9,.30,c(.62,.62,.66)],"bark":[0,.55,c(.66,.41,.28)],"ash":[0,.8,c(1.55,1.20,.86)],
  "steel":[3,.55,c(1.5,1.5,1.52)],"lining":[17,.5,c(.42,.36,.34)]},true)
 coarse={21:.30}
 start("kiln")
 solid=false
 plinth()
 dome()
 mouth()
 stoke()
 door()
 cowl()
 ledge()
 knives=[]
 pose=Transform3D.IDENTITY
 part="main"
 spare=[AABB(Vector3(.15,.09,-.34),Vector3(.92,.60,.60))]
 await bake("kiln",.10,0.,[[Vector3(MX,.80,.30),.050],[Vector3(MX,.76,-.05),.050],[Vector3(MX,.84,.60),.020],[Vector3(MX,.31,.62),.010],[Vector3(MX,.31,.45),.012]],false)
 # What stands on the ledge comes and goes, so it is baked apart from it
 spare=[]
 for load_ in ["brick","tile","pane"]:
  start("kiln_"+load_)
  solid=false
  call("load_"+load_)
  knives=[]
  part="main"
  await bake("kiln_"+load_,.10,0.,[],false)
 quit()

# ---- the shape: a drum, a dome and a flue, as radius and height up the outside ----
func outline():
 line=[Vector2(R,BASE),Vector2(R,.98)]
 for i in range(1,11):
  var a=1.36*i/10.
  line.append(Vector2(.20+(R-.20)*cos(a),.98+.52*sin(a)))
 line.append_array([Vector2(.235,1.56),Vector2(.212,1.66),Vector2(.175,TOPY)])
 run=[0.]
 for i in line.size()-1: run.append(run[i]+line[i].distance_to(line[i+1]))

# Radius and height at a distance up the outside, and which way it faces there
func rise(v):
 for i in range(1,line.size()):
  if v<=run[i] or i==line.size()-1:
   var p=line[i-1].lerp(line[i],(v-run[i-1])/(run[i]-run[i-1]))
   var d=(line[i]-line[i-1]).normalized()
   return [p,Vector2(d.y,-d.x)]

func bend(v):
 var a=rise(maxf(0.,v-.05))[1]
 var b=rise(minf(run[-1],v+.05))[1]
 return (a+b).normalized()

func plinth():
 for i in 13:
  var a0=.62+(TAU-1.24)*i/13.+.006
  var a1=.62+(TAU-1.24)*(i+1)/13.-.006
  var q=[]
  for k in 8:
   var a=a1 if k&1 else a0
   var r=.735 if k&4 else .50
   q.append(Vector3(MX+sin(a)*r,BASE+.004 if k&2 else -.09,cos(a)*r))
  stone(q,rng.randf_range(.84,1.14),.013,"ironstone",.005)
 for x in [-1.,1.]: blocks(Vector3(MX+minf(x*SHIN,x*(OUT+.05)),-.09,.42),Vector3(MX+maxf(x*SHIN,x*(OUT+.05)),BASE,GZ+.05),1)
 blocks(Vector3(MX-SHIN-.01,-.09,.30),Vector3(MX+SHIN+.01,BASE-.015,GZ+.05),1)

func dome():
 outline()
 var n=roundi(run[-1]/BH)
 var high=run[-1]/n
 for j in n:
  var v0=j*high
  var mid=rise(v0+high*.5)[0].x
  var foot=rise(v0)[0].y
  var count=maxi(9,roundi(TAU*mid/.225))
  var long=TAU*mid/count
  var surf=func(u,v):
   var p=rise(v)[0]
   var f=bend(v)
   var a=u/mid
   return [Vector3(MX+sin(a)*p.x,p.y,cos(a)*p.x),Vector3(sin(a)*f.x,f.y,cos(a)*f.x)]
  # The mouth stands through the lower courses: they stop inside its walls
  var half=0.
  var wall=(IN+OUT)*.5
  if foot<SPRING: half=wall
  elif foot<SPRING+wall: half=sqrt(wall*wall-pow(foot-SPRING,2.))
  var g=asin(half/mid)*mid
  lay(surf,g,TAU*mid-g,v0,v0+high,{"long":long,"high":high,"v_from":v0,"bond":0.,"u_from":long*(.5 if j%2 else 0.)})
 # Mortar behind them, so nothing shows between bricks that turn a corner
 for s in [-1.,1.]:
  knives=[Plane(Vector3(s,0,0),s*MX+.33)]
  turn("mortar",line.slice(0,8).map(func(p): return p-Vector2(.017,0.)),Vector3(MX,0,0),Vector3.UP,48)
 knives=[Plane(Vector3.UP,1.13)]
 turn("mortar",line.map(func(p): return p-Vector2(.017,0.)),Vector3(MX,0,0),Vector3.UP,48)
 knives=[]
 # A course of bricks on end turns the shoulder, under an iron band
 for b in [[1.255,.026,0.],[1.60,.020,0.]]:
  var at=0.
  while rise(at)[0].y<b[0]: at+=.004
  band(at,b[1])
 # The one round the drum runs in behind the mouth
 for s in [-1.,1.]:
  knives=[Plane(Vector3(s,0,0),s*MX+.34)]
  band(.70,.026)
 knives=[]
 for i in 9:
  var a=.95+i*(TAU-1.9)/8.
  rivet(Vector3(MX+sin(a)*(R+.021),BASE+.70,cos(a)*(R+.021)),Vector3(sin(a),0,cos(a)),.0125,"steel")
 hull()

func band(at,half):
 var prof=[]
 for q in [[-half,.004],[-half,.016],[-half+.004,.020],[half-.004,.020],[half,.016],[half,.004]]:
  var p=rise(at+q[0])[0]
  var f=bend(at)
  prof.append(p+f*q[1])
 turn("iron",prof,Vector3(MX,0,0),Vector3.UP,44)

# What you bump into: the same outline with fewer sides, open where the mouth is
func hull():
 var rows=[Vector2(.735,0),Vector2(.735,BASE),Vector2(R,BASE)]+[1,3,5,7,9,11,14].map(func(i): return line[i])
 if not hard.has(part): hard[part]=PackedVector3Array()
 for j in rows.size()-1:
  for i in 24:
   var a0=TAU*(i-.5)/24.
   var a1=TAU*(i+.5)/24.
   if absf(wrapf((a0+a1)*.5,-PI,PI))<.60 and rows[j+1].y<1.12: continue
   var q=[[a0,j],[a1,j],[a1,j+1],[a0,j+1]].map(func(k): return Vector3(MX+sin(k[0])*rows[k[1]].x,rows[k[1]].y,cos(k[0])*rows[k[1]].x))
   for k in [0,1,2,0,2,3]: hard[part].append(q[k])

func arch_surface(r,z,out): return func(u,v):
 var a=u/r
 return [Vector3(MX+sin(a)*(r+v),SPRING+cos(a)*(r+v),z),out]

func mouth():
 var z=GZ-PROUD
 # Bricks on edge round the arch
 var n=13
 var ring=OUT-IN
 lay(arch_surface(IN,z,Vector3.BACK),-PI*.5*IN,PI*.5*IN,0.,ring,{"long":PI*IN/n,"high":ring,"bond":0.,"u_from":-PI*.5*IN,"wrap":[false,false,true,false]})
 # Their backs, running into the dome
 lay(func(u,v):
  var a=v/OUT
  var r=OUT-PROUD
  return [Vector3(MX+sin(a)*r,SPRING+cos(a)*r,z-u),Vector3(sin(a),cos(a),0)],0.,.46,-PI*.5*OUT,PI*.5*OUT,{"long":.225,"high":PI*OUT/n,"v_from":-PI*.5*OUT,"wrap":[true,false,false,false]})
 lay(func(u,v):
  var a=v/OUT
  var q=OUT-PROUD-.012
  return [Vector3(MX+sin(a)*q,SPRING+cos(a)*q,z-u-.01),Vector3(sin(a),cos(a),0)],0.,.46,-PI*.5*OUT,PI*.5*OUT,{"key":"mortar","long":.46,"high":PI*OUT/24.,"bond":0.,"proud":0.,"joint":0.,"bevel":.0001})
 for s in [-1.,1.]:
  # Either side of the opening, then the cheeks
  var x0=MX+minf(s*IN,s*OUT)
  lay(plane(Vector3(x0,0,z),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,ring,SILL,SPRING,{"long":ring,"high":.09,"v_from":SILL,"bond":0.,"wrap":[true,true,false,false]})
  var o=Vector3(MX+s*(OUT-PROUD),0,z) if s>0. else Vector3(MX-OUT+PROUD,0,z-.36)
  lay(plane(o,Vector3.FORWARD*s,Vector3.UP,Vector3.RIGHT*s),0.,.36,BASE,SPRING,{"v_from":BASE,"long":.225,"high":(SPRING-BASE)/6.,"wrap":[s>0.,s<0.,false,false]})
  # Inside, black from the fire past the first brick
  for run_in in [["kiln",0.,.15],["lining",.15,1.06]]:
   var from=Vector3(MX+s*(IN+PROUD),0,GZ-PROUD-run_in[1])
   var long=run_in[2]-run_in[1]
   var p=plane(from,Vector3.FORWARD,Vector3.UP,Vector3.LEFT*s)
   if s>0.: p=plane(from+Vector3.FORWARD*long,Vector3.BACK,Vector3.UP,Vector3.LEFT)
   lay(p,0.,long,SILL,SPRING,{"key":run_in[0],"long":long/roundf(long/.15),"high":.09,"v_from":SILL})
 for run_in in [["kiln",0.,.15],["lining",.15,1.06]]:
  var long=run_in[2]-run_in[1]
  lay(func(u,v):
   var a=v/IN
   var r=IN+PROUD
   return [Vector3(MX+sin(a)*r,SPRING+cos(a)*r,GZ-PROUD-run_in[1]-u),Vector3(-sin(a),-cos(a),0)],0.,long,-PI*.5*IN,PI*.5*IN,{"key":run_in[0],"long":long/roundf(long/.15),"high":PI*IN/n,"v_from":-PI*.5*IN})
 sheet("lining",plane(Vector3(MX-IN-.02,0,GZ-1.06),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,IN*2.+.04,SILL-.02,SPRING+IN+.03,6,5)
 # Blackstone lines the floor, and the sill stands out to work on
 for i in 4: blocks(Vector3(MX-IN-.02,SILL-.06,GZ-1.06+i*.215),Vector3(MX+IN+.02,SILL,GZ-1.06+(i+1)*.215-.005),2)
 stone(box8(Vector3(MX-OUT-.055,SILL-.075,GZ-.20),Vector3(MX+OUT+.055,SILL,GZ+.13)),.96,.012,"ironstone",.004)
 # A bed of coals at the back
 for i in 58:
  var a=rng.randf()*TAU
  var k=sqrt(rng.randf())
  lump("coal",Vector3(MX+cos(a)*k*.21,SILL+.018+.035*(1.-k*k),-.06+sin(a)*k*.18),Vector3(.075,.055,.070)*rng.randf_range(.7,1.2),rng.randf()*TAU,7)
 # Solid: cheeks, crown and floor, with the mouth left open
 for s in [-1.,1.]:
  fence(Vector3(MX+s*(IN+OUT)*.5,SPRING*.5+.09,.50),Vector3(ring,SPRING-.18,GZ*2.-1.))
  for k in 5:
   var a0=PI*.5*k/5.*s
   var a1=PI*.5*(k+1)/5.*s
   hard_hex(range(8).map(func(i):
    var a=a1 if i&1 else a0
    var r=OUT if i&2 else IN
    return Vector3(MX+sin(a)*r,SPRING+cos(a)*r,GZ if i&4 else .24)))
 fence(Vector3(MX,SILL-.0375,GZ-.035),Vector3(OUT*2.+.11,.075,.33))
 fence(Vector3(MX,SILL-.03,.08),Vector3(IN*2.+.04,.06,.76))
 fence(Vector3(MX,.85,GZ-1.08),Vector3(.56,.48,.04))

func stoke():
 var z=GZ-PROUD
 var ring=.095
 var mid=Vector2(OUT,SHY)
 var high=(SILL-.07-BASE)/5.
 var front=plane(Vector3(MX-OUT,0,z),Vector3.RIGHT,Vector3.UP,Vector3.BACK)
 var side=OUT-SHIN-ring
 lay(front,0.,side,BASE,SHY,{"v_from":BASE,"long":side,"high":high,"wrap":[true,false,false,false]})
 lay(front,OUT*2.-side,OUT*2.,BASE,SHY,{"v_from":BASE,"u_from":OUT*2.-side,"long":side,"high":high,"wrap":[false,true,false,false]})
 lay(front,0.,OUT*2.,SHY,SILL-.07,{"v_from":BASE,"long":.2,"high":high,"wrap":[true,true,false,false],"keep":outside(mid,SHIN+ring+JOINT*.4)})
 sheet("mortar",plane(Vector3(MX-OUT,0,z-.002),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,OUT*2.,SHY,SILL-.07,32,10,0.,outside(mid,SHIN+.004),.8)
 var n=9
 var polar=func(u,v):
  var a=u/SHIN
  return [Vector3(MX+sin(a)*(SHIN+v),SHY+cos(a)*(SHIN+v),z),Vector3.BACK]
 lay(polar,-PI*.5*SHIN,PI*.5*SHIN,0.,ring,{"long":PI*SHIN/n,"high":ring,"bond":0.,"u_from":-PI*.5*SHIN})
 for s in [-1.,1.]:
  lay(plane(Vector3(MX+minf(s*SHIN,s*(SHIN+ring)),0,z),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,ring,BASE,SHY,{"long":ring,"high":high,"v_from":BASE,"bond":0.})
  var p=plane(Vector3(MX+s*(SHIN+PROUD),0,z),Vector3.FORWARD,Vector3.UP,Vector3.LEFT*s)
  if s>0.: p=plane(Vector3(MX+SHIN+PROUD,0,z-.46),Vector3.BACK,Vector3.UP,Vector3.LEFT)
  lay(p,0.,.46,BASE-.02,SHY,{"key":"lining","long":.153,"high":.085,"v_from":BASE-.02})
 lay(func(u,v):
  var a=v/SHIN
  var r=SHIN+PROUD
  return [Vector3(MX+sin(a)*r,SHY+cos(a)*r,z-u),Vector3(-sin(a),-cos(a),0)],0.,.46,-PI*.5*SHIN,PI*.5*SHIN,{"key":"lining","long":.153,"high":PI*SHIN/5.,"v_from":-PI*.5*SHIN})
 sheet("lining",plane(Vector3(MX-SHIN-.02,0,z-.46),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,SHIN*2.+.04,BASE-.02,SHY+SHIN+.02,3,3)
 # Coals raked forward, and two billets on them
 for i in 40:
  var t=rng.randf()
  lump("coal",Vector3(MX+rng.randf_range(-.105,.105),BASE+.012+.045*t,z-.06-.36*t),Vector3(.066,.050,.060)*rng.randf_range(.7,1.2),rng.randf()*TAU,7)
 pole(Vector3(MX-.05,BASE+.072,z-.10),Vector3(MX-.02,BASE+.10,z-.42),.026)
 pole(Vector3(MX+.07,BASE+.070,z-.14),Vector3(MX+.01,BASE+.115,z-.42),.023)
 for s in [-1.,1.]: fence(Vector3(MX+s*(SHIN+OUT)*.5,.275,.50),Vector3(OUT-SHIN,.55,GZ*2.-1.))
 fence(Vector3(MX,.51,.50),Vector3(SHIN*2.,.10,GZ*2.-1.))
 fence(Vector3(MX,.08,.53),Vector3(SHIN*2.,.165,.56))
 fence(Vector3(MX,.35,.27),Vector3(SHIN*2.,.40,.04))

# An iron door hung on the left of the mouth, standing open
func door():
 pose=Transform3D(Basis(Vector3.UP,-2.66),Vector3(MX-IN-.045,0,GZ+.035))
 var o=[Vector2(.02,SILL+.012),Vector2(.02+IN*2.,SILL+.012)]
 for i in 15:
  var a=PI*i/14.
  o.append(Vector2(.02+IN+cos(a)*IN,SPRING+sin(a)*IN))
 plate("iron",o,-.009,.009,.003)
 for y in [SILL+.09,SPRING+.06]:
  strut("iron",Vector3(-.012,y,.014),Vector3(.45,y,.014),.040,.010,Vector3.BACK,.003)
  strut("iron",Vector3(.03,y,-.014),Vector3(.45,y,-.014),.040,.010,Vector3.BACK,.003)
  for x in [.07,.20,.33,.42]:
   for s in [-1.,1.]: rivet(Vector3(x,y,.019*s),Vector3.BACK*s,.010,"steel")
  turn("iron",[Vector2(0,-.034),Vector2(.015,-.032),Vector2(.015,.032),Vector2(0,.034)],Vector3(-.012,y,.0),Vector3.UP,12)
 # Peephole and latch
 turn("steel",[Vector2(.018,-.013),Vector2(.034,-.013),Vector2(.034,.013),Vector2(.018,.013)],Vector3(.02+IN,SPRING+.155,0),Vector3.BACK,16)
 tube("steel",curve([Vector3(.455,SILL+.14,-.008),Vector3(.455,SILL+.145,-.045),Vector3(.455,SILL+.235,-.045),Vector3(.455,SILL+.24,-.008)],4),.007,8)
 fence(Vector3(.27,SILL+.20,0),Vector3(.50,.38,.03))
 pose=Transform3D.IDENTITY

func cowl():
 turn("iron",[Vector2(.170,TOPY-.05),Vector2(.196,TOPY-.05),Vector2(.200,TOPY-.044),Vector2(.200,TOPY+.018),Vector2(.196,TOPY+.024),Vector2(.135,TOPY+.024),Vector2(.135,TOPY-.10)],Vector3(MX,0,0),Vector3.UP,32)
 turn("lining",[Vector2(0,TOPY-.10),Vector2(.14,TOPY-.10)],Vector3(MX,0,0),Vector3.UP,20)
 for i in 4:
  var a=PI*.25+i*PI*.5
  var out=Vector3(sin(a),0,cos(a))
  strut("iron",Vector3(MX,TOPY-.03,0)+out*.203,Vector3(MX,TOPY+.145,0)+out*.203,.026,.009,out,.003)
  rivet(Vector3(MX,TOPY-.012,0)+out*.207,out,.009,"steel")
 turn("iron",[Vector2(0,TOPY+.135),Vector2(.235,TOPY+.128),Vector2(.245,TOPY+.134),Vector2(.244,TOPY+.144),Vector2(.026,TOPY+.235),Vector2(.020,TOPY+.255),Vector2(0,TOPY+.262)],Vector3(MX,0,0),Vector3.UP,32)
 fence(Vector3(MX,TOPY+.18,0),Vector3(.40,.10,.40))

# A brick bench against the dome: firewood under it, finished work on top
func ledge():
 var x1=1.05
 blocks(Vector3(.20,-.09,-.36),Vector3(x1+.03,.10,.0),3)
 blocks(Vector3(.20,-.09,.0),Vector3(x1+.03,.10,.36),3)
 brick_box(Vector3(x1-.17,.10,-.33),Vector3(x1,SILL-.07,.33),"flr",{"high":.09})
 brick_box(Vector3(.16,.10,-.33),Vector3(x1-.17,SILL-.07,-.20),"f",{"high":.09})
 brick_box(Vector3(.16,.10,-.33),Vector3(x1,SILL-.07,-.20),"b",{"high":.09})
 stone(box8(Vector3(.16,SILL-.07,-.37),Vector3(.62,SILL,.37)),1.05,.013,"ironstone",.0045)
 stone(box8(Vector3(.626,SILL-.07,-.37),Vector3(x1+.04,SILL,.37)),.90,.013,"ironstone",.0045)
 for tier in 4:
  for i in 5-tier%2:
   var x=.375+(i+.5*(tier%2))*.106
   var y=.152+tier*.092
   pole(Vector3(x+rng.randf_range(-.006,.006),y,-.19),Vector3(x+rng.randf_range(-.006,.006),y,.27+rng.randf_range(-.03,.035)),rng.randf_range(.044,.051))
 # Tongs and a long hook hang from the end
 for q in [-.10,.12]: tube("iron",curve([Vector3(x1,.50,q),Vector3(x1+.030,.498,q),Vector3(x1+.040,.505,q),Vector3(x1+.042,.518,q)],3),.0048,8)
 pose=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(x1+.034,.535,.12))
 tongs(Vector3.ZERO,.34)
 pose=Transform3D.IDENTITY
 hoop("iron",Vector3(x1+.034,.486,-.10),Vector3.RIGHT,.020,.0042,18,7)
 tube("iron",curve([Vector3(x1+.034,.466,-.10),Vector3(x1+.030,.30,-.10),Vector3(x1+.028,.16,-.10),Vector3(x1+.030,.135,-.085),Vector3(x1+.030,.150,-.068)],4),.0055,8)
 fence(Vector3(.61,.05,0),Vector3(.94,.10,.72))
 fence(Vector3(x1-.085,.33,0),Vector3(.17,.46,.66))
 fence(Vector3(.53,.33,-.265),Vector3(.74,.46,.13))
 fence(Vector3(.61,SILL-.035,0),Vector3(.96,.07,.74))
 fence(Vector3(.60,.29,.04),Vector3(.52,.38,.48))

func load_brick():
 # Bricks, stacked crosswise
 for tier in 4:
  for i in 2:
   var turned=Basis(Vector3.UP,(PI*.5 if tier%2 else 0.)+rng.randf_range(-.05,.05))
   var off=Vector3(0,0,(i-.5)*.112) if tier%2==0 else Vector3((i-.5)*.112,0,0)
   unit("kiln",Vector3(.45,SILL+.0375+tier*.074,.10)+off,Vector3(.215,.070,.100),turned,.005)
 fence(Vector3(.45,SILL+.148,.10),Vector3(.22,.296,.22))

func load_tile():
 # Tiles on edge, leaning on one another
 for i in 7: unit("tile",Vector3(.695,SILL+.110,-.175+i*.040),Vector3(.205,.225,.018),Basis(Vector3.RIGHT,-.20),.005)
 fence(Vector3(.695,SILL+.112,-.055),Vector3(.21,.225,.30))

func load_pane():
 # Panes in a slotted rack
 for z in [-.16,.18]: board("cinder",Vector3(.935,SILL+.016,z),Vector3(.20,.032,.034),.005)
 for x in [.848,1.022]: board("cinder",Vector3(x,SILL+.043,.01),Vector3(.022,.022,.40),.004)
 for i in 4:
  var x=.870+i*.042
  use("glass")
  var lean=.10
  var q=[Vector3(x,SILL+.034,-.15),Vector3(x,SILL+.034,.17),Vector3(x+lean*.34,SILL+.374,.17),Vector3(x+lean*.34,SILL+.374,-.15)]
  shift=Vector2.ZERO
  var uv=[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
  for s in [-1.,1.]: quad(q.map(func(v): return v+Vector3(.003*s,0,0)),range(4).map(func(_k): return Vector3(s,-.1*s,0).normalized()),uv)
  for e in [[q[0],q[1]],[q[1],q[2]],[q[2],q[3]],[q[3],q[0]]]: strut("iron",e[0],e[1],.008,.008,Vector3.RIGHT,.002)
 fence(Vector3(.94,SILL+.19,.01),Vector3(.21,.38,.40))
