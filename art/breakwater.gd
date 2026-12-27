extends "res://art/kitchen.gd"
# Breakwater 12. Run godot --headless --path . -s art/breakwater.gd [-- pod galley]
# The forward face of the pod and the open side of the kitchen face +Z.
const U=Vector3.UP
const F=Vector3.BACK
const R=Vector3.RIGHT

func work():
 skins.merge({
  "enamel":[12,1.28,shades(1.22,1.17,1.14)],"stripe":[15,.93,shades(1.24,.62,.37)],
  "steel":[14,.86,shades(.74,.72,.72)],"trim":[14,.73,shades(1.55,1.51,1.46)],
  "pane":[11,.31,shades(.018,.06,.094)],"seal":[3,.52,shades(.32,.3,.32)],
  "cord":[1,.22,shades(1.8,1.45,1.06)],"coalwood":[16,.76,shades(.86,.63,.54)],
  "cap":[15,.65,shades(1.23,.57,.32)],"russet":[15,.95,shades(.86,.29,.18)],
  "gills":[1,.46,shades(1.49,.65,.22),.084],"flax":[7,.35,shades(1.45,.84,.37)],
  "light":[11,.18,shades(1.95,1.35,.38),1.63],"lamp":[11,.15,shades(1.95,.73,.17),1.6],
  "leaf":[7,.12,shades(.34,.52,.09)],"stew":[11,.25,shades(.82,.19,.021)]})
 # Keep the complete pressure shell behind fixtures. A large polygon can
 # have all three corners under fittings while its middle remains visible.
 coarse={12:.154,14:.158,15:.154}
 var want=OS.get_cmdline_user_args()
 if want.is_empty() or "pod" in want:
  start("breakwater")
  vessel()
  await bake("breakwater",.18,.00075,[],false)
 if want.is_empty() or "galley" in want:
  start("breakwater_galley")
  galley()
  await bake("breakwater_galley",.196,.0016,[[Vector3(2.56,.406,.91),.019],[Vector3(2.07,1.97,1.27),.043]],false)
 quit()

func rimline(x,y,w,h,c):
 var result=[]
 for p in [[c,0],[w-c,0],[w,c],[w,h-c],[w-c,h],[c,h],[0,h-c],[0,c]]:
  result.append(Vector2(x-w*.5+p[0],y-h*.5+p[1]))
 return result

func cover(key,x,y,w,h,c,z,thick):
 plate(key,rimline(x,y,w,h,c),z,z+thick,minf(.009,thick*.35))

func disc(key,at,axis,r,d,n=16):
 turn(key,[Vector2(0,0),Vector2(r,0),Vector2(r,d),Vector2(0,d)],at,axis,n)

func handle(at,w,r=.018):
 var a=at-R*w*.5
 var b=at+R*w*.5
 for e in [a,b]:
  disc("seal",e,F,r*1.83,.022,12)
 tube("edge",[a,a+F*.059,a+F*.082+R*.023,b+F*.082-R*.023,b+F*.059,b],r,10)

func access(x,y,w,h,z):
 cover("seal",x,y,w,h,.025,z,.016)
 cover("enamel",x,y,w-.014,h-.014,.021,z+.009,.014)
 for side in [-1,1]:
  rivets(Vector3(x+side*(w*.5-.026),y-h*.5+.024,z+.023),Vector3(x+side*(w*.5-.026),y+h*.5-.024,z+.023),2,F,.01,"iron")

func grille(x,y,w,h,z,count):
 cover("trim",x,y,w+.035,h+.035,.025,z,.032)
 cover("seal",x,y,w,h,.018,z+.022,.015)
 for i in count:
  var v=y+(float(i)+.5-count*.5)*h/count
  board("edge",Vector3(x,v,z+.045),Vector3(w-.015,.012,.043),.003,Basis(R,.37))

func canister(at):
 var old=pose
 pose=pose.translated_local(at)
 turn("iron",[Vector2(0,0),Vector2(.062,0),Vector2(.077,.022),Vector2(.077,.329),Vector2(.063,.36),Vector2(.037,.374),Vector2(.032,.39),Vector2(0,.39)],Vector3.ZERO,U,18)
 disc("brass",U*.072,U,.078,.211)
 for y in [.034,.078,.277,.321]:
  disc("trim",U*y,U,.083,.022)
 solid=false
 for j in 2:
  var pts=[]
  for i in 25:
   var a=i*PI/8.*(1.-2.*j)
   pts.append(Vector3(.078*cos(a),.10+.0074*i,.078*sin(a)))
  tube("iron",pts,.004,5)
 solid=true
 pose=old

func vessel():
 # Eight folded faces share an uninterrupted rescue stripe and a deep impact skirt.
 var levels=[[.16,1.28],[.54,1.7],[.84,1.7],[1.51,1.7-.67*.32],[1.79,1.7-.95*.32],[2.09,1.3],[2.43,.99]]
 var rows=[]
 for level in levels:
  var points=[]
  for v in [Vector2(-.68,1),Vector2(.68,1),Vector2(1,.59),Vector2(1,-.59),Vector2(.68,-1),Vector2(-.68,-1),Vector2(-1,-.59),Vector2(-1,.59)]:
   points.append(Vector3(v.x*level[1],level[0],v.y*level[1]*.84))
  rows.append(points)
 for j in 6:
  var mat=["iron","steel","enamel","stripe","enamel","enamel"][j]
  for i in 8:
   var k=(i+1)%8
   var a=rows[j][i]
   var b=rows[j][k]
   var c=rows[j+1][k]
   var d=rows[j+1][i]
   panel(mat,a,b,c,d,a+b-U*(a.y+b.y))
   solid=false
   tube("steel",[a,d],.008,6)
   if j in [1,3,5]:
    tube("iron",[a,b],.008,6)
   solid=true
   if j in [2,3,4,5]:
    var out=(b-a).cross(d-a).normalized()
    rivets(a.lerp(b,.038).lerp(d.lerp(c,.038),.14),d.lerp(c,.038).lerp(a.lerp(b,.038),.14),2,out,.011,"steel")
 for j in [0,6]:
  for i in 8:
   var n=U if j else -U
   var a=rows[j][i]
   var b=rows[j][(i+1)%8]
   use("iron")
   tri([a,b,U*a.y],[n,n,n],[Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2.ZERO])
 # The hatch, service bay and tanks sit on the actual hull slope.
 for side in [0,1,2,3]:
  var yaw=Basis(U,side*PI*.5)
  var front=side%2==0
  var slope=atan(.32*(.84 if front else 1.))
  pose=Transform3D(yaw*Basis(R,-slope),yaw*Vector3(0,.84,1.428 if front else 1.7))
  if side==0:
   hatch()
  else:
   cover("steel",0,.59,1.38,1.24,.123,-.093,.116)
   cover("seal",0,.59,1.29,1.15,.103,.019,.016)
   cover("enamel",0,.59,1.24,1.10,.089,.032,.024)
   cover("stripe",0,.843,1.242,.29,.005,.055,.008)
   if side==2:
    grille(-.18,.48,.71,.61,.064,12)
    access(.37,.52,.32,.74,.062)
    handle(Vector3(.37,.67,.086),.20)
    for i in 3: disc("iron",Vector3(.29+i*.08,.319,.088),F,.031,.023)
   else:
    grille(0,.37,1.02,.39,.067,8)
    handle(Vector3(0,.92,.067),.56)
   for x in [-.567,.567]:
    rivets(Vector3(x,.17,.057),Vector3(x,1.02,.057),6,F,.014,"iron")
  # Twin recessed exhausts in the shoulders.
  for s in [-1.,1.]:
   if side==0 and s>0.: continue
   var x=s*(.766 if front else .701)
   cover("trim",x,1.127,.353,.252,.055,-.05,.08)
   cover("seal",x,1.127,.322,.219,.045,.028,.019)
   for dx in [-.073,.073]:
    turn("iron",[Vector2(.072,0),Vector2(.07,.071),Vector2(.062,.083),Vector2(.052,.08),Vector2(.049,.002)],Vector3(x+dx,1.13,.04),F,16)
    hoop("edge",Vector3(x+dx,1.13,.119),F,.061,.006,16,6)
 pose=Transform3D.IDENTITY
 gear()

func hatch():
 for band in [["steel",1.16,1.61,-.18,.025],["seal",1.103,1.558,.023,.052],["enamel",1.056,1.511,.046,.081],["steel",.958,1.411,.08,.089],["enamel",.937,1.39,.088,.102]]:
  cover(band[0],0,.563,band[1],band[2],.151,band[3],band[4]-band[3])
 for pair in [["trim",1.,.102,.131],["seal",.94,.13,.146],["pane",.85,.145,.153]]:
  var profile=rimline(0,0,.658,.435,.055).map(func(p): return Vector2(p.x*(1.-p.y*.48),p.y)*pair[1]+Vector2(0,.949))
  plate(pair[0],profile,pair[2],pair[3])
 for s in [-1.,1.]:
  for y in [.132,.869]:
   cover("seal",s*.534,y,.23,.151,.022,.02,.095)
   cover("steel",s*.534,y,.208,.13,.019,.11,.03)
   disc("edge",Vector3(s*.547,y-.084,.151),U,.032,.168)
   rivets(Vector3(s*.608,y-.038,.14),Vector3(s*.608,y+.038,.14),2,F,.012)
  rivets(Vector3(s*.396,.095,.103),Vector3(s*.396,.996,.103),5,F,.012,"steel")
  var grip=Vector3(s*.716,.411,.0)
  for y in [-.137,.137]: disc("steel",grip+U*y,F,.045,.039)
  tube("edge",[grip-U*.137,grip-U*.137+F*.102,grip-U*.11+F*.131,grip+U*.11+F*.131,grip+U*.137+F*.102,grip+U*.137],.023)
 var hub=Vector3(0,.362,.103)
 cover("iron",0,.362,.54,.061,.019,.1,.044)
 disc("trim",hub,F,.067,.103)
 hoop("edge",hub+F*.093,F,.168,.022,36,9)
 for i in 4:
  tube("steel",[hub+F*.093,hub+F*.093+R.rotated(F,i*PI*.5)*.166],.013)
 disc("brass",hub+F*.102,F,.041,.019,8)
 access(0,.602,.213,.087,.102)
 cover("steel",0,.602,.127,.041,.004,.126,.005)
 for i in 6:
  cover("ink",-.049+.018*i,.602,.006 if i%2 else .01,.03,.001,.13,.004)
 for s in [-1.,1.]:
  rivets(Vector3(.268*s,-.058,.103),Vector3(.268*s,1.204,.103),2,F,.02,"steel")
 access(-.915,.135,.329,.199,.0)
 access(-.928,.503,.22,.199,.0)
 cover("steel",-.928,.503,.139,.074,.008,.024,.006)
 for i in 4:
  cover("ink",-.997+.051*i,.14,.023,.081,.004,.024,.005)
 grille(-.728,.054,.162,.187,.003,6)
 cover("iron",.923,.255,.398,.533,.071,-.026,.058)
 for x in [.836,1.011]:
  canister(Vector3(x,.042,.097))
  for y in [.09,.35]: board("iron",Vector3(x,y,.05),Vector3(.074,.027,.08))
  tube("edge",[Vector3(x,.423,.083),Vector3(x,.473,.083),Vector3(x,.481,.02)],.017)
 # Stencilled 12 and four-point recovery star.
 solid=false
 for line in [[.658,1.026,.658,1.215],[.603,1.185,.67,1.215],[.614,1.027,.701,1.027],[.734,1.207,.831,1.207],[.816,1.206,.816,1.137],[.827,1.146,.746,1.066],[.754,1.076,.754,1.017],[.74,1.026,.842,1.026]]:
  strut("ink",Vector3(line[0],line[1],.013),Vector3(line[2],line[3],.013),.038,.005,F,.001)
 for i in 4:
  var a=PI*.5*i
  var at=Vector2(.891,1.097)
  plate("ink",[at+Vector2(.054,0).rotated(a),at+Vector2(0,.016).rotated(a),at-Vector2(0,.016).rotated(a)],.005,.011,.001)
 solid=true

func gear():
 for s in [-1.,1.]:
  var x=s*1.08
  board("iron",Vector3(x,.05,0),Vector3(.42,.192,3.15),.05)
  for e in [-1.,1.]:
   var shoe=Vector3(x,.105,1.385*e)
   board("steel",shoe,Vector3(.45,.194,.476),.049)
   for d in [-.122,.122]:
    board("trim",shoe+R*d,Vector3(.048,.207,.484),.016)
    strut("iron",shoe+R*d+U*.115,Vector3(x+d,.558,e*1.21),.132,.079,R,.016)
   for pivot in [shoe+U*.141,Vector3(x,.527,e*1.208)]:
    disc("edge",pivot-R*.198,R,.079,.396)
    for end in [-1.,1.]: disc("iron",pivot+R*.189*end,R*end,.053,.034,8)
   strut("steel",shoe+U*.114,Vector3(x,.51,e*1.19),.179,.134,R,.019)
  for z in [-.51,.51]:
   strut("steel",Vector3(x,.128,z),Vector3(x,.337,z),.2,.249)
  # Warning bars on the bumper and recessed latches on the skirt.
  cover("iron",s*.852,.698,.406,.118,.029,1.427,.015)
  cover("steel",s*.852,.698,.378,.098,.022,1.44,.012)
  rivets(Vector3(s*.701,.698,1.453),Vector3(s*.995,.698,1.453),2,F,.014)
  strut("coalwood",Vector3(s*.367,-.066,1.984),Vector3(s*.367,.672,1.41),.088,.113,R,.011)
  for z in [-.54,.54]:
   var at=Vector3(s*.56,2.445,z)
   tube("edge",[at-R*.1,at-R*.079+U*.128,at-R*.061+U*.147,at+R*.061+U*.147,at+R*.079+U*.128,at+R*.1],.023)
 for i in 2:
  var tread=Vector3(0,.184+.288*i,1.808-.229*i)
  board("split",tread,Vector3(.927,.088,.272),.014)
  rivets(tread+F*.136-R*.382,tread+F*.136+R*.382,2,F,.021,"iron")
  for d in [-.082,0,.082]: board("iron",tread+U*.045+F*d,Vector3(.81,.006,.016),.002)
 for v in [[1.01,2.427,.061,"steel"],[.913,2.48,.09,"iron"],[.815,2.56,.059,"steel"]]:
  turn(v[3],[Vector2(v[0],0),Vector2(v[0]-.019,v[2]-.013),Vector2(v[0]-.041,v[2]),Vector2(0,v[2])],U*v[1],U,16,Vector3(1,1,.817))
 for i in 14:
  var p=R.rotated(U,TAU*i/14.)*.737
  rivet(U*2.619+Vector3(p.x,0,p.z*.817),U,.02)
 turn("edge",[Vector2(.069,0),Vector2(.069,.124),Vector2(.031,.134),Vector2(.031,.26),Vector2(.016,.273),Vector2(.013,.735),Vector2(0,.748)],Vector3(.564,2.617,-.254),U,12)
 for y in [2.786,2.917,3.29]: disc("brass",Vector3(.564,y,-.254),U,.029,.035,12)
 # Saddle brackets tie the kitchen rails down to two lifting lugs.
 for z in [-.695,.695]:
  strut("iron",Vector3(.646,2.525,z),Vector3(1.152,2.534,z*1.52),.12,.123)
  rivet(Vector3(.973,2.591,z*1.33),U,.029,"edge")
 var b=Vector3(.21,2.616,.12)
 disc("iron",b,U,.151,.058)
 disc("brass",b+U*.054,U,.127,.028)
 turn("lamp",[Vector2(.114,.08),Vector2(.096,.21),Vector2(.08,.229),Vector2(0,.232)],b,U,24)



# A harvested cap split open over a rafter. The lower pleats and upper skin
# share a wandering lip, so the overlap holds up when seen from underneath.
func shingle(at,seed_angle):
 var old=pose
 pose=Transform3D(Basis(F,-.17)*Basis(U,seed_angle),at)
 var rings=[]
 var slices=80
 for section in [[.008,-.054],[.18,-.049],[.52,.013],[.89,.094],[1.,.112],[.986,.136],[.77,.199],[.43,.239],[.01,.257]]:
  var row=[]
  for i in slices:
   var a=TAU*i/slices
   var f=section[0]
   var scallop=sin(5*a+seed_angle)+.45*sin(9*a)+.2*sin(17*a)
   var r=f*(1.+.041*scallop)
   var y=section[1]+(.019*scallop+.024*cos(3*a))*f
   if rings.size() in [1,2,3] and i%2: y-=.037
   row.append(Vector3(.591*cos(a)*r,y,.56*sin(a)*r))
  rings.append(row)
 var uv=func(p): return Vector2(p.x,p.z)
 skin("gills",rings.slice(0,5),true,true,Vector3(0,.128,0),uv)
 skin("flax",rings.slice(4,6),true,true,Vector3(0,.128,0),uv)
 skin("cap" if rng.randf()>.37 else "russet",rings.slice(5),true,true,Vector3(0,.128,0),uv)
 # Narrow fibres break up the sun-bleached rim.
 solid=false
 for k in range(0,slices,3):
  var tip=rings[5][k]
  var end=tip.lerp(rings[6][k],rng.randf_range(.14,.69))
  tube("flax",[tip+U*.002,end+U*.002],[.004,.001],4)
 for i in 24:
  var k=rng.randi_range(0,slices-1)
  var j=rng.randi_range(5,6)
  var loc=rings[j][k].lerp(rings[j+1][k],rng.randf())
  var normal=Vector3(loc.x,.967,loc.z).normalized()
  var r=rng.randf_range(.008,.028)
  turn("flax",[Vector2(r,-.004),Vector2(.75*r,.003),Vector2(0,.005)],loc,normal,6)
 solid=true
 pose=old

func lash(at,axis,r):
 solid=false
 for k in [-1.,0.,1.]:
  var away=axis.normalized()
  var v=away.rotated(upright(away).x,.1*k)
  hoop("cord",at+away*.029*k,v,r,.017,20,7)
  hoop("cork",at+away*.029*k,v,r+.014,.003,20,4)
 solid=true

func rafters(x):
 return 2.49-(x-1.45)*.223

func galley():
 # Split floor, rail, braces and panels salvaged from the pod.
 for i in 12:
  board("coalwood",Vector3(1.704+i*.247,.016,0),Vector3(.244,.114,2.57),.01)
 for i in 5:
  var x=1.833+.587*i
  var h=rafters(x)-.08
  var left=x-.294
  var right=x+.294
  var old=pose
  pose=Transform3D(Basis.IDENTITY,Vector3(0,0,-1.104))
  plate("enamel",[Vector2(left,0),Vector2(right,0),Vector2(right,rafters(right)),Vector2(left,rafters(left))],-.038,.038,.011)
  pose=old
  if i>0:
   board("steel",Vector3(left,rafters(left)*.5,-1.104),Vector3(.016,rafters(left),.083),.002)
  for d in [-1.,1.]:
   board("stripe",Vector3(x,1.016,-1.104+d*.039),Vector3(.587,.257,.011),.003)
   for edge in [-.255,.255]:
    rivets(Vector3(x+edge,.15,-1.104+d*.038),Vector3(x+edge,h-.065,-1.104+d*.038),5,F*d,.012,"steel")
 for y in [.264,1.649]:
  board("coalwood",Vector3(3.03,y,-1.177),Vector3(2.96,.138,.096),.016)
  rivets(Vector3(1.72,y,-1.226),Vector3(4.32,y,-1.226),8,-F,.02)
 strut("coalwood",Vector3(1.658,1.625,-1.23),Vector3(3.461,.284,-1.23),.156,.089)
 board("coalwood",Vector3(3.48,.953,-1.24),Vector3(.147,1.99,.12))
 # A split trunk beneath the cap edges sheds rain away from the pods.
 for z in [-1.158,1.158]:
  timber(Vector3(.94,2.505,z),Vector3(1.63,2.36,z),.096)
  timber(Vector3(1.62,2.372,z),Vector3(1.07,2.41,.664*signf(z)),.081)
  lash(Vector3(1.491,2.403,z),Vector3(.69,-.145,0),.104)
 for i in 3:
  var z=-.79+.763*i
  var tilt=Basis(F,.154)
  var center=Vector3(4.616,.752,z)
  board("enamel",center,Vector3(.089,1.549,.748),.016,tilt)
  board("stripe",center+tilt*(R*.044-U*.178),Vector3(.012,.33,.748),.003,tilt)
  for e in [-1.,1.]:
   var batten=center+F*e*.343+tilt*(R*.053)
   board("steel",batten,Vector3(.046,1.572,.054),.008,tilt)
   rivets(batten-tilt*U*.68+R*.024,batten+tilt*U*.68+R*.024,5,R,.013)
 for x in [1.6,4.423]:
  for z in [-1.127,1.129]:
   var a=Vector3(x+(.183 if x>3 else .025),-.124,z)
   var b=Vector3(x,rafters(x)+.081,z)
   timber(a,b,.094)
   for f in [.71,.905]: lash(a.lerp(b,f),b-a,.101)
   strut("coalwood",b-U*.49,b+F*(-.498*signf(z))-U*.117,.098,.091,R)
 for z in [-1.15,-.412,.412,1.15]:
  var a=Vector3(.872,rafters(.872),z)
  var b=Vector3(4.667,rafters(4.667),z)
  timber(a,b,.084)
  for x in [1.337,1.818,4.19]:
   lash(Vector3(x,rafters(x),z),b-a,.091)
 for i in 5:
  var x=1.265+.778*i
  timber(Vector3(x,rafters(x)+.082,-1.31),Vector3(x,rafters(x)+.082,1.31),.06)
  for k in 4:
   var z=-1.133+k*.755+rng.randf_range(-.041,.041)
   shingle(Vector3(x+rng.randf_range(-.06,.06),rafters(x)+.146+.036*(k%2),z),rng.randf()*TAU)
 firepit()
 stores()
 lantern()

func firepit():
 var at=Vector3(2.56,.082,.855)
 for j in 2:
  for i in 9:
   if i==2 and j==1: continue
   var a=TAU*(i+j*.5)/9.
   var p=at+Vector3(cos(a)*.355,.125+j*.186,sin(a)*.355)
   lump("stone" if i%3 else "slab",p,Vector3(.347,.275 if j==0 else .233,.322),a,11)
 disc("coal",at+U*.082,U,.297,.06)
 for i in 6:
  var p=at+R.rotated(U,TAU*i/6.)*.19
  billet(p+U*.164,at+U*.22,.045,i)
 var base=at+U*.417
 for s in [-1.,1.]:
  strut("iron",base+R*s*.111-F*.331,base+R*s*.111+F*.331,.043,.042,R)
 turn("cast",[Vector2(0,0),Vector2(.147,0),Vector2(.191,.019),Vector2(.231,.06),Vector2(.25,.164),Vector2(.233,.283),Vector2(.217,.319),Vector2(.243,.336),Vector2(.241,.351),Vector2(.218,.355),Vector2(.198,.327),Vector2(.19,.258),Vector2(0,.21)],base,U,36)
 hoop("edge",base+U*.347,U,.235,.012,36,8)
 for s in [-1.,1.]:
  var a=base+R*.212*s+U*.246
  tube("iron",[a-F*.069,a+R*.076*s+U*.043-F*.069,a+R*.106*s+U*.052-F*.037,a+R*.106*s+U*.052+F*.037,a+R*.076*s+U*.043+F*.069,a+F*.069],.016)
 disc("stew",base+U*.301,U,.205,.009,28)
 solid=false
 for i in 23:
  var p=base+U*.307+R.rotated(U,i*2.4)*rng.randf_range(.028,.176)
  lump(["leaf","clay","fruit"][i%3],p,Vector3(.045,.026,.04),i,5)
 solid=true
 tube("edge",[base+Vector3(.082,.28,0),base+Vector3(.172,.516,0),base+Vector3(.159,.535,0),base+Vector3(.012,.556,0)],.014)
 tube("walnut",[base+Vector3(.13,.54,0),base+Vector3(.008,.557,0)],.024)

func stores():
 for x in [3.197,4.176]:
  for z in [.425,1.103]:
   strut("coalwood",Vector3(x,.067,z),Vector3(x,.826,z),.115,.113)
  board("walnut",Vector3(x,.718,.763),Vector3(.083,.108,.865))
 for j in 4:
  var z=.383+j*.251
  board("plank",Vector3(3.683,.839,z),Vector3(1.298,.091,.248),.011)
  rivets(Vector3(3.197,.885,z),Vector3(4.176,.885,z),2,U,.012,"iron")
 # Reused medical locker with reinforced corners, latch and a folded cloth.
 var crate=Vector3(3.57,.077,.772)
 board("enamel",crate+U*.263,Vector3(.604,.516,.671),.03)
 board("stripe",crate+U*.187,Vector3(.609,.124,.677),.012)
 board("steel",crate+U*.497,Vector3(.619,.034,.683))
 board("enamel",crate+U*.542,Vector3(.625,.078,.69),.014)
 for s in [-1.,1.]:
  board("trim",crate+R*.255*s+U*.285+F*.336,Vector3(.062,.553,.032))
  rivets(crate+R*.255*s+U*.048+F*.353,crate+R*.255*s+U*.543+F*.353,4,F)
 handle(crate+U*.389+F*.331,.211)
 for j in 2:
  board("clay",crate+U*(.606+j*.05),Vector3(.551,.063,.613),.03,Basis(U,.08))
 # Spare working stock rests in the shade beneath the rack.
 for x in [3.257,3.671,4.073]:
  canister(Vector3(x,.076,-.469))
 for x in [4.291,4.456]:
  canister(Vector3(x,.08,.937))
 board("block_c",Vector3(3.63,.91,.947),Vector3(.634,.048,.426),.011,Basis(U,-.072))
 for i in 4:
  var p=Vector3(3.523+i*.069,1.009,1.053-i*.078)
  var dir=Vector3(.49,.09,.82).normalized()
  disc("fruit",p,dir,.074,.055)
  disc("flax",p+dir*.055,dir,.066,.004)
  disc("cork",p+dir*.06,dir,.029,.003)
 # Paring knife, pinned scales and a honed edge.
 pose=Transform3D(Basis(U,.51),Vector3(4.042,.898,1.093))
 board("edge",Vector3.ZERO,Vector3(.086,.012,.213))
 board("trim",Vector3(.043,0,0),Vector3(.012,.005,.213))
 board("walnut",Vector3(0,0,-.186),Vector3(.041,.031,.173))
 rivets(Vector3(0,.015,-.227),Vector3(0,.015,-.143),2,U,.006,"brass")
 pose=Transform3D.IDENTITY
 bowl(Vector3(4.062,.884,.571),.193,.119)
 for j in 7:
  var p=Vector3(4.062,1.003,.571)+R.rotated(U,TAU*j/6.)*(.117 if j<6 else 0.)
  turn("fruit",[Vector2(0,-.05),Vector2(.056,-.034),Vector2(.062,.009),Vector2(.041,.047),Vector2(.011,.05),Vector2(0,.043)],p,U,12)
  disc("stem",p+U*.042,U,.007,.024,6)
 bowl(Vector3(3.257,.884,.54),.153,.131)
 board("plank",Vector3(2.611,1.483,-.893),Vector3(1.857,.077,.37))
 for x in [1.892,3.291]:
  strut("iron",Vector3(x,1.168,-1.065),Vector3(x,1.457,-.735),.049,.05,R)
 for i in 5:
  var at=Vector3(1.948+i*.274,1.523,-.911)
  var h=.153+.045*(i%3)
  disc("steel" if i%2==0 else "copper",at,U,.09,h)
  disc("iron",at+U*h,U,.098,.024)
  disc("brass",at+U*(h+.024),U,.028,.022)
  hoop("brass",at+U*.043,U,.089,.005,16,5)
 # Hanging slices and a bound herb bunch.
 for i in 5:
  var x=2.884+i*.158
  var p=Vector3(x,rafters(x),1.135)
  var length=.436+.055*(i%3)
  tube("cord",[p,p-U*length],.006,6)
  for j in 5:
   var disc_at=p-U*(length-.076*j)
   turn("amber",[Vector2(.006,-.027),Vector2(.071,-.008),Vector2(.075,.006),Vector2(.044,.016),Vector2(.009,.025)],disc_at,Vector3(sin(j+i)*.55,1,cos(j*2.)*.42),12)
 var bunch=Vector3(4.121,1.789,1.149)
 tube("cord",[bunch,bunch+U*.141],.009,6)
 for i in 19:
  var p=bunch+R.rotated(U,2.4*i)*rng.randf_range(.027,.118)-U*rng.randf_range(.186,.389)
  tube("leaf",[bunch,p],.004,5)
  for j in 4:
   var at=bunch.lerp(p,.36+.184*j)
   turn("leaf",[Vector2(0,0),Vector2(.016,.04),Vector2(0,.093)],at,(p-bunch).normalized()+R*.41*(1-2*(j%2)),5)

func lantern():
 var at=Vector3(2.07,1.772,1.27)
 turn("light",[Vector2(.048,.042),Vector2(.093,.094),Vector2(.086,.166),Vector2(.069,.213),Vector2(0,.219)],at,U,16)
 for y in [.04,.214]: disc("iron",at+U*(y-.018),U,.107,.036)
 turn("edge",[Vector2(.122,.223),Vector2(.119,.234),Vector2(.064,.265),Vector2(.045,.295),Vector2(0,.301)],at,U,16)
 for j in 6:
  var p=at+R.rotated(U,j*TAU/6.)*.101
  tube("brass",[p+U*.04,p+U*.214],.006,6)
 for y in [.081,.167]: hoop("brass",at+U*y,U,.103,.007,18,6)
 tube("iron",[at+Vector3(-.099,.228,0),at+Vector3(-.104,.344,0),at+Vector3(-.056,.394,0),at+Vector3(.056,.394,0),at+Vector3(.104,.344,0),at+Vector3(.099,.228,0)],.009)
 tube("cord",[at+U*.39,Vector3(at.x,rafters(at.x),1.196)],.012)
