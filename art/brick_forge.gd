extends "res://art/benches.gd"
# The Brick Forge, which smelts iron. Bakes models/brick_forge.res, and apart from it the leathers of its bellows
# (brick_forge_bellows.res) and the iron on its lip (brick_forge_iron.res), which move or come and go.
# Run: godot --headless --path . -s art/brick_forge.gd
# Origin on the floor. The working side faces +Z, with the bellows on its left (-X) and the anvil on its right.
const X0=-.52
const X1=.42
const MX=-.05   # middle of the hearth
const D=.42     # half its depth
const BASE=.14
const LIP=.70   # under the top slab
const SLAB=.78  # its top
const EAVE=1.40 # foot of the hood
const NECK=1.80 # where it meets the flue
const TOPY=2.22
const POT=[-.27,.17,-.20,.14] # the fire, let into the slab: x from and to, z from and to
const AH=.14    # half the ash hole, and the radius of its arch
const AY=.34
# Where the leathers hinge, at the nozzle end. brick_forge_model.gd has the same
const HINGE=Vector3(-.63,.545,-.03)

func work():
 skins.merge({"black":[20,.5,c(.62,.62,.70)],"coal":[9,.30,c(.62,.62,.66)],"bark":[0,.55,c(.66,.41,.28)],"ash":[0,.8,c(1.55,1.20,.86)],
  "steel":[3,.55,c(1.5,1.5,1.52)],"face":[3,.3,c(1.9,1.9,1.95)],"lining":[17,.5,c(.42,.36,.34)],"dusk":[16,1.14,c(.62,.56,.58)],
  "leather":[7,1.1,c(.25,.105,.065)],"brass":[8,.25,c(.92,.52,.155)],"water":[7,.4,c(.05,.07,.08)],"pig":[3,.4,c(1.02,1.0,1.02)]},true)
 skins["cut"]=[10,1.,c(.86,.68,.50)]
 coarse={21:.30}
 start("brick_forge")
 solid=false
 hearth()
 ash_hole()
 slab()
 hood()
 flue()
 trestle()
 anvil()
 bucket()
 tools()
 knives=[]
 pose=Transform3D.IDENTITY
 part="main"
 # You look down past the coals into the pot
 spare=[AABB(Vector3(POT[0]-.05,LIP-.05,POT[2]-.05),Vector3(POT[1]-POT[0]+.1,.2,POT[3]-POT[2]+.1))]
 await bake("brick_forge",.08,0.,[[Vector3(MX,.92,-.03),.050],[Vector3(MX,.88,.10),.018],[Vector3(MX,.25,.32),.007]],false)
 spare=[]
 start("brick_forge_bellows")
 solid=false
 leathers()
 part="main"
 await bake("brick_forge_bellows",.06,0.,[],false,{},false)
 start("brick_forge_iron")
 solid=false
 for q in [[.235,0,.03],[.315,0,-.02],[.275,1,.05]]:
  pose=Transform3D(Basis(Vector3.UP,PI*.5+q[2]),Vector3(q[0],SLAB+.018+q[1]*.039,.305))
  pose=Transform3D(Basis(Vector3.UP,q[2]),Vector3(q[0],SLAB+.018+q[1]*.039,.305))
  ingot(Vector3.ZERO,"pig")
 pose=Transform3D.IDENTITY
 fence(Vector3(.275,SLAB+.038,.305),Vector3(.15,.076,.21))
 await bake("brick_forge_iron",.06,0.,[],false,{},false)
 quit()

func hearth():
 # A footing of ironstone, then brick
 blocks(Vector3(X0-.045,-.09,-D-.045),Vector3(X1+.045,BASE,-.02),3)
 blocks(Vector3(X0-.045,-.09,-.02),Vector3(MX-AH-.01,BASE,D+.045),1)
 blocks(Vector3(MX+AH+.01,-.09,-.02),Vector3(X1+.045,BASE,D+.045),1)
 blocks(Vector3(MX-AH-.02,-.09,-.02),Vector3(MX+AH+.02,BASE-.02,D+.045),1)
 brick_box(Vector3(X0,BASE,-D),Vector3(X1,LIP,D),"blr",{"high":.08})
 for s in [-1.,1.]: fence(Vector3(MX+s*(AH+.47)*.5,(LIP+BASE)*.5,0),Vector3(.47-AH,LIP-BASE,D*2.))
 fence(Vector3(MX,(AY+AH+LIP)*.5,0),Vector3(AH*2.,LIP-AY-AH,D*2.))
 fence(Vector3(MX,.4,-.20),Vector3(AH*2.,.6,D*2.-.40))
 fence(Vector3(MX,(BASE-.09)*.5,0),Vector3(X1-X0+.09,BASE+.09,D*2.+.09))

func ash_hole():
 var z=D-PROUD
 var ring=.095
 var mid=Vector2(MX-X0,AY)
 var front=plane(Vector3(X0,0,z),Vector3.RIGHT,Vector3.UP,Vector3.BACK)
 var wide=X1-X0
 var side=wide*.5-AH-ring
 for u in [0.,wide-side]: lay(front,u,u+side,BASE,AY,{"v_from":BASE,"u_from":u,"long":side,"high":.08,"wrap":[u==0.,u>0.,false,false]})
 lay(front,0.,wide,AY,LIP,{"v_from":BASE,"long":wide/4.,"high":.08,"wrap":[true,true,false,false],"keep":outside(mid,AH+ring+JOINT*.4)})
 sheet("mortar",plane(Vector3(X0,0,z-.002),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,wide,AY,LIP,32,12,0.,outside(mid,AH+.004),.8)
 lay(func(u,v):
  var a=u/AH
  return [Vector3(MX+sin(a)*(AH+v),AY+cos(a)*(AH+v),z),Vector3.BACK],-PI*.5*AH,PI*.5*AH,0.,ring,{"long":PI*AH/9.,"high":ring,"bond":0.,"u_from":-PI*.5*AH})
 for s in [-1.,1.]:
  lay(plane(Vector3(MX+minf(s*AH,s*(AH+ring)),0,z),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,ring,BASE,AY,{"long":ring,"high":.08,"v_from":BASE,"bond":0.})
  var p=plane(Vector3(MX+s*(AH+PROUD),0,z),Vector3.FORWARD,Vector3.UP,Vector3.LEFT*s)
  if s>0.: p=plane(Vector3(MX+AH+PROUD,0,z-.42),Vector3.BACK,Vector3.UP,Vector3.LEFT)
  lay(p,0.,.42,BASE-.03,AY,{"key":"lining","long":.14,"high":.08,"v_from":BASE-.03})
 lay(func(u,v):
  var a=v/AH
  var r=AH+PROUD
  return [Vector3(MX+sin(a)*r,AY+cos(a)*r,z-u),Vector3(-sin(a),-cos(a),0)],0.,.42,-PI*.5*AH,PI*.5*AH,{"key":"lining","long":.14,"high":PI*AH/5.,"v_from":-PI*.5*AH})
 sheet("lining",plane(Vector3(MX-AH-.02,0,z-.42),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,AH*2.+.04,BASE-.03,AY+AH+.02,3,3)
 # What has fallen through, and a rake lying in it
 for i in 34:
  var t=rng.randf()
  lump("coal",Vector3(MX+rng.randf_range(-.11,.11),BASE+.010+.05*t,z-.05-.34*t),Vector3(.062,.044,.056)*rng.randf_range(.6,1.15),rng.randf()*TAU,7)
 tube("iron",[Vector3(MX+.05,BASE+.085,z-.30),Vector3(MX+.075,BASE+.045,z-.02),Vector3(MX+.084,BASE+.030,z+.075)],.0075,8)
 hoop("iron",Vector3(MX+.087,BASE+.026,z+.108),Vector3(.1,1.,.1),.026,.0055,16,6)

# Ironstone all round the fire, worn at the front edge where the work is drawn out
func slab():
 var a=X0-.045
 var b=X1+.045
 var y0=LIP
 for q in [[Vector3(a,y0,POT[3]),Vector3(MX-.10,SLAB,D+.055),1.02],[Vector3(MX-.094,y0,POT[3]),Vector3(b,SLAB,D+.055),.94],
  [Vector3(a,y0,-D-.045),Vector3(MX+.04,SLAB,POT[2]),.90],[Vector3(MX+.046,y0,-D-.045),Vector3(b,SLAB,POT[2]),1.0],
  [Vector3(a,y0,POT[2]+.004),Vector3(POT[0],SLAB,POT[3]-.004),.97],[Vector3(POT[1],y0,POT[2]+.004),Vector3(b,SLAB,POT[3]-.004),1.05]]:
  stone(box8(q[0],q[1]),q[2],.013,"ironstone",.004)
 # The pot: an iron rim, black sides, and a heap of coals standing a little proud of it
 for s in [-1.,1.]:
  board("iron",Vector3(MX,SLAB+.004,(POT[3]-.012) if s>0. else POT[2]+.012),Vector3(POT[1]-POT[0],.026,.024),.004)
  board("iron",Vector3((POT[1]-.012) if s>0. else POT[0]+.012,SLAB+.004,(POT[2]+POT[3])*.5),Vector3(.024,.026,POT[3]-POT[2]),.004)
 sheet("lining",plane(Vector3(POT[0],LIP+.02,POT[3]),Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),0.,POT[1]-POT[0],0.,POT[3]-POT[2])
 for i in 8:
  for j in 6:
   var x=lerpf(-.180,.180,(i+rng.randf())/8.)
   var z=lerpf(-.135,.135,(j+rng.randf())/6.)
   lump("coal",Vector3(MX+x,SLAB-.042,(POT[2]+POT[3])*.5+z),Vector3(.078,.058,.074)*rng.randf_range(.9,1.2),rng.randf()*TAU,7)
 for i in 80:
  var a1=rng.randf()*TAU
  var k=sqrt(rng.randf())
  lump("coal",Vector3(MX+cos(a1)*k*.16,SLAB-.018+.055*(1.-k*k),(POT[2]+POT[3])*.5+sin(a1)*k*.125),Vector3(.062,.048,.058)*rng.randf_range(.65,1.2),rng.randf()*TAU,7)
 # A mould cut in the lip, where the iron is poured
 for x in [.235,.315]: board("lining",Vector3(x,SLAB+.0005,.305),Vector3(.062,.004,.20),.001)
 fence(Vector3(MX,(LIP+SLAB)*.5,.0),Vector3(b-a,SLAB-LIP,D*2.+.10))

# A riveted iron hood on two brick cheeks
func hood():
 brick_box(Vector3(X0,SLAB,-D),Vector3(X1,EAVE,-D+.14),"fblr",{"high":.0775})
 for s in [-1.,1.]:
  var x=X0 if s<0. else X1-.15
  brick_box(Vector3(x,SLAB,-D+.14),Vector3(x+.15,EAVE,.0),"flr",{"high":.0775})
  fence(Vector3(x+.075,(SLAB+EAVE)*.5,-.14),Vector3(.15,EAVE-SLAB,.28))
 # Soot up the middle
 sheet("lining",plane(Vector3(X0+.15,SLAB,-D+.143),Vector3.RIGHT,Vector3.UP,Vector3.BACK),0.,X1-X0-.30,0.,EAVE-SLAB,4,4,.006)
 fence(Vector3(MX,(SLAB+EAVE)*.5,-D+.07),Vector3(X1-X0,EAVE-SLAB,.14))
 var lo=[Vector3(X0-.03,EAVE,.36),Vector3(X1+.03,EAVE,.36),Vector3(X1+.03,EAVE,-D-.012),Vector3(X0-.03,EAVE,-D-.012)]
 var hi=[Vector3(MX-.205,NECK,-.005),Vector3(MX+.205,NECK,-.005),Vector3(MX+.205,NECK,-D-.012),Vector3(MX-.205,NECK,-D-.012)]
 var way=[Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]
 for i in 4:
  var j=(i+1)%4
  panel("iron",lo[i],lo[j],hi[j],hi[i],way[i]+Vector3.UP*.4)
  var inn=-way[i]*.012
  panel("lining",lo[i]+inn,lo[j]+inn,hi[j]+inn,hi[i]+inn,-way[i]-Vector3.UP*.4)
  # Straps down the hips, and a seam up the front
  strut("iron",lo[i]+(way[i]+way[(i+3)%4])*.003,hi[i]+(way[i]+way[(i+3)%4])*.003,.040,.014,(way[i]+way[(i+3)%4]).normalized(),.004)
  for k in 5:
   var at=lo[i].lerp(hi[i],(k+.7)/5.4)
   rivet(at+(way[i]+way[(i+3)%4]).normalized()*.012,(way[i]+way[(i+3)%4]).normalized(),.0105,"steel")
 var n=(hi[0]-lo[0]).cross(lo[1]-lo[0]).normalized()
 if n.z<0.: n=-n
 strut("iron",Vector3(MX,EAVE,.363),Vector3(MX,NECK,-.002),.050,.010,n,.003)
 for k in 6: rivet(Vector3(MX,EAVE,.363).lerp(Vector3(MX,NECK,-.002),(k+.6)/6.)+n*.006,n,.0105,"steel")
 # The rolled edge, and its rivets
 for q in [[Vector3(MX,EAVE+.012,.364),Vector3(X1-X0+.10,.052,.018)],[Vector3(X0-.036,EAVE+.012,-.03),Vector3(.018,.052,.81)],[Vector3(X1+.036,EAVE+.012,-.03),Vector3(.018,.052,.81)]]:
  board("iron",q[0],q[1],.005,Basis.IDENTITY,1.5)
 rivets(Vector3(X0,EAVE+.012,.374),Vector3(X1,EAVE+.012,.374),9,Vector3.BACK,.011,"steel")
 for s in [-1.,1.]:
  var x=X0-.046 if s<0. else X1+.046
  rivets(Vector3(x,EAVE+.012,-.38),Vector3(x,EAVE+.012,.30),6,Vector3(s,0,0),.011,"steel")
  # Two legs carry the front of it
  var foot=Vector3(X0+.02 if s<0. else X1-.02,SLAB-.004,.33)
  strut("iron",foot,Vector3(foot.x,EAVE,.345),.030,.030,Vector3.BACK,.004)
  board("iron",foot+Vector3(0,.010,0),Vector3(.075,.018,.075),.004)
  fence((foot+Vector3(foot.x,EAVE,.345))*.5,Vector3(.034,EAVE-SLAB,.034))
 # What you bump into, a course at a time
 for k in 4:
  var t=(k+.5)/4.
  var a=lo[0].lerp(hi[0],t)
  var b=lo[2].lerp(hi[2],t)
  fence(Vector3((a.x+b.x)*.5,a.y,(a.z+b.z)*.5),Vector3(b.x-a.x,(NECK-EAVE)/4.,a.z-b.z))

func flue():
 var lo=Vector3(MX-.19,NECK-.02,-D)
 var hi=Vector3(MX+.19,TOPY-.10,-.02)
 brick_box(lo,hi,"fblr",{"high":.0775})
 brick_box(Vector3(lo.x-.022,TOPY-.10,lo.z-.022),Vector3(hi.x+.022,TOPY,hi.z+.022),"fblr",{"high":.10})
 var m=(lo+hi)*.5
 stone(box8(Vector3(lo.x-.030,TOPY,lo.z-.030),Vector3(hi.x+.030,TOPY+.035,hi.z+.030)),.95,.010,"ironstone",.004)
 sheet("kiln",plane(Vector3(lo.x-.022,TOPY-.10,lo.z-.022),Vector3.RIGHT,Vector3.BACK,Vector3.DOWN),0.,.424,0.,.444,1,1,0.,null,.7)
 # An iron collar over the joint with the hood
 for i in 4:
  var b=Basis(Vector3.UP,i*PI*.5)
  board("iron",Vector3(m.x,NECK+.012,m.z)+b*Vector3(0,0,.203),Vector3(.425,.060,.014),.004,b,1.45)
  for k in 3: rivet(Vector3(m.x,NECK+.012,m.z)+b*Vector3((k-1)*.15,0,.211),b.z,.0105,"steel")
 for x in [-1.,1.]:
  for z in [-1.,1.]: strut("iron",Vector3(m.x+x*.155,TOPY+.03,m.z+z*.155),Vector3(m.x+x*.155,TOPY+.17,m.z+z*.155),.026,.026,Vector3.BACK,.003)
 board("lining",Vector3(m.x,TOPY+.037,m.z),Vector3(.24,.006,.24),.001)
 var cap=[]
 for row in [[.235,TOPY+.165],[.248,TOPY+.176],[.248,TOPY+.188],[.018,TOPY+.285]]:
  cap.append([Vector3(m.x-row[0],row[1],m.z+row[0]),Vector3(m.x+row[0],row[1],m.z+row[0]),Vector3(m.x+row[0],row[1],m.z-row[0]),Vector3(m.x-row[0],row[1],m.z-row[0])])
 skin("iron",cap,true,false,Vector3(m.x,TOPY+.2,m.z))
 sheet("iron",plane(Vector3(m.x-.235,TOPY+.165,m.z-.235),Vector3.RIGHT,Vector3.BACK,Vector3.DOWN),0.,.47,0.,.47)
 fence(Vector3(m.x,(NECK+TOPY)*.5,m.z),Vector3(.44,TOPY-NECK+.06,.46))
 fence(Vector3(m.x,TOPY+.18,m.z),Vector3(.46,.12,.46))

# The bellows' stand: Cinderwood, pegged, with the bottom board and the pipe into the fire
func trestle():
 var y=HINGE.y
 var z=HINGE.z
 for x in [-1.07,-.72]:
  for s in [-1.,1.]:
   hew("dusk",Vector3(x,.0,z+s*.195),Vector3(x,y-.09,z+s*.165),.070,.070,Vector3.BACK,{"ease":.008})
   fence(Vector3(x,(y-.09)*.5,z+s*.18),Vector3(.075,y-.09,.085))
  hew("dusk",Vector3(x,y-.085,z-.225),Vector3(x,y-.085,z+.225),.062,.056,Vector3.RIGHT,{"ease":.008})
 for s in [-1.,1.]: hew("dusk",Vector3(-1.11,.16,z+s*.185),Vector3(-.68,.16,z+s*.185),.055,.040,Vector3.BACK,{"ease":.007})
 fence(Vector3(-.895,.16,z),Vector3(.43,.055,.41))
 # The bottom board is a pear laid flat
 var o=pear(1.05).map(func(q): return Vector2(HINGE.x+q.x,z+q.y))
 deck("dusk",o,y-.056,y,1.25)
 fence(Vector3(-.90,y-.04,z),Vector3(.52,.075,.42))
 turn("iron",[Vector2(0,-.02),Vector2(.052,-.02),Vector2(.052,.03),Vector2(.036,.05),Vector2(.027,.10),Vector2(.027,.20),Vector2(0,.20)],Vector3(HINGE.x-.02,y+.004,z),Vector3.RIGHT,18)
 turn("iron",[Vector2(.030,0),Vector2(.060,0),Vector2(.060,.014),Vector2(.030,.014)],Vector3(X0-.018,y+.004,z),Vector3.RIGHT,18)
 fence(Vector3(-.57,y,z),Vector3(.12,.07,.07))

# Half the outline of a bellows, from the nozzle round to the nozzle, as x back from the hinge and z across
func pear(big=1.):
 var out=[]
 for i in 28:
  var a=TAU*(i+.5)/28.
  var t=(1.-cos(a))*.5
  var w=.215*pow(sin(PI*pow(t,.78)*.5+.0),1.25)*sqrt(maxf(0.,1.-pow(maxf(0.,(t-.62)/.38),2.4)))+.030
  out.append(Vector2(-.005-.50*t*big,signf(sin(a))*minf(w,.235)*big))
 return out

# A flat board of any outline, lying down
func deck(key,o,y0,y1,rub=1.2):
 use(key)
 var way=signf(turning(o))
 for i in o.size():
  var j=(i+1)%o.size()
  var d=o[j]-o[i]
  var n=Vector3(d.y,0,-d.x).normalized()*way
  var q=[Vector3(o[i].x,y0,o[i].y),Vector3(o[j].x,y0,o[j].y),Vector3(o[j].x,y1,o[j].y),Vector3(o[i].x,y1,o[i].y)]
  quad(q,[n,n,n,n],q.map(func(v): return Vector2(v.x+v.z,-v.y)),[1.,1.,rub,rub])
 var m=Vector2.ZERO
 for q in o: m+=q/o.size()
 for face in [[y1,Vector3.UP],[y0,Vector3.DOWN]]:
  for i in o.size():
   var q=[m,o[i],o[(i+1)%o.size()]]
   tri(q.map(func(v): return Vector3(v.x,face[0],v.y)),[face[1],face[1],face[1]],q.map(func(v): return Vector2(v.y,v.x)))

# The leathers and the top board, hinged at the nozzle and full of air. The game lets them down and up again.
func leathers():
 var o=pear()
 var lift=func(x): return .030+.36*(-x/.505)
 var rows=[]
 var folds=10
 for k in folds+1:
  var t=float(k)/folds
  var in_=1.-(.13 if k%2==0 and k>0 and k<folds else 0.)
  var mid=Vector2(-.30,0.)
  rows.append(o.map(func(q):
   var p=mid+(q-mid)*in_
   # They fold deepest at the wide end
   p=q.lerp(p,clampf(-q.x*2.6,0.,1.))
   return Vector3(p.x,lift.call(p.x)*t,p.y)))
 skin("leather",rows,true,true,Vector3(-.28,.12,0))
 # The top board follows the tilt, with a brass-headed tack every few centimetres
 var tilt=atan2(.36,.505)
 pose=Transform3D(Basis(Vector3.BACK,-tilt),Vector3(0,.030,0))
 var up=1./cos(tilt)
 deck("dusk",o.map(func(q): return Vector2(q.x*up*1.03,q.y*1.05)),0.,.030,1.3)
 for i in range(0,o.size(),1): rivet(Vector3(o[i].x*up*.985,.030,o[i].y*.95),Vector3.UP,.0062,"brass")
 strut("iron",Vector3(-.10,.036,0),Vector3(-.50,.036,0),.045,.012,Vector3.UP,.003)
 for x in [-.16,-.29,-.42]: rivet(Vector3(x,.042,0),Vector3.UP,.0095,"steel")
 # The handle it is lifted by
 tube("iron",curve([Vector3(-.36,.04,.045),Vector3(-.36,.085,.040),Vector3(-.36,.100,0),Vector3(-.36,.085,-.040),Vector3(-.36,.04,-.045)],4),.0075,8)
 pose=Transform3D.IDENTITY
 fence(Vector3(-.36,.15,0),Vector3(.30,.30,.40))
 fence(Vector3(-.12,.06,0),Vector3(.18,.12,.24))

func anvil():
 var at=Vector3(.80,0,.10)
 var high=.47
 pole(at,at+Vector3(0,high,0),.170,"bark")
 hoop("iron",at+Vector3(0,.395,0),Vector3.UP,.177,.0095,30,6)
 fence(at+Vector3(0,high*.5,0),Vector3(.31,high,.31),Basis(Vector3.UP,.4))
 pose=Transform3D(Basis(Vector3.UP,-.42),at+Vector3(0,high,0))
 # Feet, waist and body, along Z. The horn points at whoever is working
 var rows=[]
 for s in [[0.,.085,.150],[.022,.086,.150],[.040,.066,.115],[.068,.042,.078],[.098,.038,.074],[.124,.050,.110],[.150,.055,.150]]: rows.append(rounded(Vector3(0,s[0],0),s[1],s[2],.020))
 skin("iron",rows,true,true,Vector3(0,.08,0))
 board("iron",Vector3(0,.190,-.010),Vector3(.112,.092,.320),.006,Basis.IDENTITY,1.6)
 board("face",Vector3(0,.238,-.030),Vector3(.108,.010,.276),.003,Basis.IDENTITY,1.3)
 # Horn: round, rising a little to its point
 var horn=[]
 for i in 9:
  var t=i/8.
  var r=.050*pow(1.-t,.62)+.004
  horn.append(range(16).map(func(k): return Vector3(cos(TAU*k/16.)*r*1.06,.232-r*.98+sin(TAU*k/16.)*r*.98+.004*t,.138+.190*t)))
 skin("steel",horn,true,true,Vector3(0,.19,.20))
 # The heel, with its square hole
 board("iron",Vector3(0,.216,-.205),Vector3(.100,.044,.085),.005,Basis.IDENTITY,1.5)
 board("lining",Vector3(.018,.2385,-.215),Vector3(.022,.002,.022),.0005)
 for s in [-1.,1.]:
  for z in [-1.,1.]: tube("iron",curve([Vector3(s*.105,-.030,z*.085),Vector3(s*.100,.018,z*.085),Vector3(s*.080,.034,z*.085),Vector3(s*.055,.036,z*.085)],3),.0075,7)
 var on=pose
 pose=Transform3D.IDENTITY
 fence(on*Vector3(0,.12,-.02),Vector3(.12,.24,.36),on.basis)
 fence(on*Vector3(0,.20,.22),Vector3(.075,.075,.17),on.basis)
 # A hammer across it, left where it was put down
 var rest=laid(2.15)
 hammer(on*Vector3(.0,.268,-.045)-rest*Vector3(0,.255,0),rest,.30,"iron",1.25)

func bucket():
 var at=Vector3(.66,0,-.27)
 var n=14
 for i in n:
  var a=TAU*i/n
  var out=Vector3(sin(a),0,cos(a))
  var kept=skins["dusk"]
  skins["dusk"]=[kept[0],kept[1],kept[2]*rng.randf_range(1.15,1.55)]
  strut("dusk",at+out*.112,at+out*.133+Vector3(0,.300+rng.randf_range(-.003,.003),0),.0585,.017,out,.003)
  skins["dusk"]=kept
 for q in [[.065,.1245],[.235,.1365]]: turn("iron",[Vector2(q[1],-.013),Vector2(q[1]+.004,-.013),Vector2(q[1]+.0055,.013),Vector2(q[1],.013)],at+Vector3(0,q[0],0),Vector3.UP,28)
 turn("water",[Vector2(0,.245),Vector2(.122,.245)],at,Vector3.UP,20)
 tube("iron",curve([at+Vector3(-.142,.262,0),at+Vector3(-.150,.300,.03),at+Vector3(-.095,.355,.105),at+Vector3(0,.372,.130),at+Vector3(.095,.355,.105),at+Vector3(.150,.300,.03),at+Vector3(.142,.262,0)],5),.0055,7)
 fence(at+Vector3(0,.15,0),Vector3(.25,.30,.25))

func tools():
 # A rail along the lip, with tongs and a slice hanging from it
 var z=D+.062
 tube("iron",[Vector3(X0+.02,LIP-.045,z+.020),Vector3(MX-AH-.02,LIP-.045,z+.020)],.0065,8)
 for x in [X0+.03,MX-AH-.03]: tube("iron",[Vector3(x,LIP-.045,z-.075),Vector3(x,LIP-.045,z+.022)],.0065,8)
 tongs(Vector3(X0+.10,LIP-.050,z+.030),.38)
 hoop("iron",Vector3(X0+.215,LIP-.063,z+.030),Vector3(0,.0,1.),.020,.0045,18,6)
 tube("iron",[Vector3(X0+.215,LIP-.083,z+.030),Vector3(X0+.215,LIP-.34,z+.026)],.0058,8)
 board("iron",Vector3(X0+.215,LIP-.385,z+.025),Vector3(.060,.095,.006),.002)
