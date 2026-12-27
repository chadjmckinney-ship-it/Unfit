extends "res://art/carve.gd"
# The Outpost kitchen, after the 2026-12-26 concepts. Bakes models/kitchen_*.res.
# Run: godot --headless --path . -s art/kitchen.gd -- [hearth range press counter rack]
# Wall pieces have their origin on the floor at the wall and come out along +Z.
func shades(a,b,c): return Color(a,b,c)
func _init():
 skins={
  "walnut":[0,1.1,shades(1.12,1.10,1.05)],"plank":[0,1.1,shades(1.30,1.26,1.18)],"dusk":[0,1.1,shades(.95,.91,.87)],"spoon":[1,.42,shades(.118,.094,.098)],"bark":[0,1.1,shades(.55,.52,.5)],"split":[0,1.1,shades(1.95,1.75,1.5)],"cut":[10,1.,shades(1.,1.,1.)],
  "block_a":[1,.9,shades(.86,.72,.55)],"block_b":[1,.9,shades(.68,.54,.38)],"block_c":[1,.9,shades(1.0,.86,.68)],"block_d":[1,.9,shades(.62,.48,.34)],
  "hood":[2,1.4,shades(1.02,.98,.93)],"hull":[2,1.1,shades(.60,.58,.56)],"edge":[3,.55,shades(1.72,1.72,1.74)],"iron":[3,.55,shades(.82,.82,.83)],"cast":[3,.55,shades(1.30,1.28,1.26)],"rivet":[3,.3,shades(2.,2.,2.)],
  "copper":[4,.30,shades(.95,.88,.80)],"rim":[4,.80,shades(1.30,1.16,1.0)],"valve":[6,.12,shades(.92,.50,.33)],"brass":[8,.25,shades(.92,.52,.155)],
  "stone":[5,.8,shades(1.12,.99,.84)],"slab":[5,.8,shades(1.16,1.02,.87)],"mortar":[5,.5,shades(.55,.48,.40)],
  "brick":[6,.5,shades(.92,.86,.8)],"soot":[7,.3,shades(.045,.04,.038)],"ink":[7,.3,shades(.05,.04,.04)],
  "clay":[7,.4,shades(.44,.355,.225)],"dial":[7,.5,shades(1.35,1.22,.95)],"cork":[7,.12,shades(.92,.55,.27)],"stem":[7,.1,shades(.45,.24,.12)],"herb":[7,.1,shades(1.25,1.08,.66)],
  "fruit":[11,.16,shades(.98,.35,.032)],"spice":[11,.08,shades(.40,.052,.03)],"amber":[11,.1,shades(1.3,.42,.02),.24],
  "coal":[9,.30,shades(1.,1.,1.)],"glass":[0,1.,shades(1.,1.,1.)],"juice":[1,1.,shades(1.,1.,1.)]}
 work()

func work():
 var want=Array(OS.get_cmdline_user_args())
 for name in ["hearth","range","press","counter","rack"]:
  if not want.is_empty() and name not in want: continue
  start(name)
  match name:
   "hearth":
    hearth()
    await bake("kitchen_hearth",.045,.0025,[[Vector3(0,.60,.30),.055],[Vector3(-.13,.55,.33),.035],[Vector3(.13,.55,.33),.035],[Vector3(0,.72,.30),.03]])
   "range":
    stove()
    await bake("kitchen_range",.045,.0015,[[Vector3(-.285,.835,.41),.010],[Vector3(.285,.835,.41),.010],[Vector3(-.10,.50,.56),.010],[Vector3(.10,.50,.56),.010],[Vector3(0,.56,.52),.010]])
   "press":
    press()
    await bake("kitchen_press",.05,.0025,[],false)
   "counter":
    counter()
    await bake("kitchen_counter",.05,.0022)
   "rack":
    rack()
    await bake("kitchen_rack",.045,.002)
 quit()

func timber(a,b,r):
 turn("bark",[Vector2(r*.97,0),Vector2(r,.01),Vector2(r*1.03,a.distance_to(b)*.5),Vector2(r*.97,a.distance_to(b))],a,b-a,12)
 for e in [[a,a-b],[b,b-a]]: butt(e[0],e[1],r)

func butt(at,out,r):
 use("cut")
 shift=Vector2.ZERO
 var f=upright(out)
 for k in 12:
  var p=[Vector2.ZERO,Vector2(cos(TAU*k/12.),sin(TAU*k/12.)),Vector2(cos(TAU*(k+1)/12.),sin(TAU*(k+1)/12.))]
  tri(p.map(func(q): return at+f*Vector3(q.x*r*.97,.001,q.y*r*.97)),[f.y,f.y,f.y],p.map(func(q): return q*.46+Vector2(.5,.5)))

# Firewood split off a round: bark on the back, torn grain on the faces
func billet(a,b,r,roll):
 var f=upright(b-a)
 var line=[]
 var start_at=rng.randf_range(.55,.75)
 var pts=[Vector2(rng.randf_range(-.25,.05),rng.randf_range(-.1,.1))-Vector2(.25,0)]
 for i in 7: 
  var t=(i/6.-.5)*TAU*start_at
  pts.append(Vector2(cos(t),sin(t))*rng.randf_range(.93,1.05)-Vector2(.25,0))
 pts=pts.map(func(q): return q.rotated(roll)*r)
 var at=func(q,k): return a.lerp(b,k)+f*Vector3(q.x,0,q.y)*(1.+(.07*sin(k*9.+q.x*40.)))
 for i in pts.size():
  var j=(i+1)%pts.size()
  var rows=range(6).map(func(k): return [at.call(pts[i],k/5.),at.call(pts[j],k/5.)])
  skin("bark" if i>0 and i<pts.size()-1 else "split",rows,false,true,(a+b)*.5)
 for e in [[0.,-f.y],[1.,f.y]]:
  use("cut")
  shift=Vector2.ZERO
  var ring=pts.map(func(q): return at.call(q,e[0]))
  var mid=Vector3.ZERO
  for q in ring: mid+=q/ring.size()
  for i in pts.size():
   var j=(i+1)%pts.size()
   tri([mid,ring[i],ring[j]],[e[1],e[1],e[1]],[Vector2(.5,.5)+(pts[0]*.2/r).rotated(-roll),Vector2(.5,.5)+(pts[i]/r+Vector2(.25,0).rotated(roll)).rotated(-roll)*.44,Vector2(.5,.5)+(pts[j]/r+Vector2(.25,0).rotated(roll)).rotated(-roll)*.44])

func tones(): return rng.randf_range(.80,1.14)
func block(low,high,yaw=0.,key="stone",wear=.013):
 var mid=(low+high)*.5
 var by=Basis(Vector3.UP,yaw)
 var corners=[]
 for c in 8: corners.append(mid+by*(Vector3(high.x if c&1 else low.x,high.y if c&2 else low.y,high.z if c&4 else low.z)-mid)+Vector3(rng.randf_range(-.004,.004),rng.randf_range(-.0025,.0025),0))
 stone(corners,tones(),wear,key)

# Courses of uneven stones on a face, with the odd pair of small ones stacked
func courses(at,along,out,length,heights,size,deep):
 var y=at.y
 var odd=rng.randf()<.5
 for h in heights:
  var cuts=[0.]
  var next=size*(.6 if odd else 1.)*rng.randf_range(.85,1.15)
  while next<length-size*.42:
   cuts.append(next)
   next+=size*rng.randf_range(.72,1.3)
  cuts.append(length)
  for i in cuts.size()-1:
   var a=at+along*(cuts[i]+.004)-out*deep
   var b=at+along*(cuts[i+1]-.004)+out*rng.randf_range(-.005,.007)
   var split=h>.105 and cuts[i+1]-cuts[i]<size*.85 and rng.randf()<.45
   for k in (2 if split else 1):
    var y0=y+(h*.5*k if split else 0.)
    a.y=y0+.004
    b.y=y0+(h*.5 if split else h)-.004
    block(a.min(b),a.max(b),rng.randf_range(-.012,.012))
  y+=h
  odd=not odd

func bracket(at,size,out,key="edge",r=.0125):
 board(key,at,size,.007,Basis.IDENTITY,1.55)
 var u=Vector3.RIGHT if absf(out.x)<.5 else Vector3.BACK
 var face=at+out*size.dot(out.abs())*.5
 for x in [-1.,1.]:
  for y in [-1.,1.]: rivet(face+u*x*(size.dot(u)*.5-.026)+Vector3.UP*y*(size.y*.5-.026),out,r)

# ---- hearth ----

func hearth():
 # Raised step, hollow in front for firewood
 for side in [-1.,1.]: board("mortar",Vector3(side*.485,.145,.41),Vector3(.38,.28,.79))
 board("mortar",Vector3(0,.145,.17),Vector3(.62,.28,.32))
 board("mortar",Vector3(0,.33,.41),Vector3(1.36,.085,.80))
 board("soot",Vector3(0,.004,.55),Vector3(.62,.012,.54))
 var low=[.10,.092,.098]
 for side in [-1.,1.]:
  courses(Vector3(-.70 if side<0. else .30,0,.825),Vector3.RIGHT,Vector3.BACK,.40,low,.155,.27)
  courses(Vector3(side*.70,0,0),Vector3.BACK,Vector3.RIGHT*side,.57,low,.18,.14)
 var ring=.678
 for i in 7:
  var corners=[]
  for c in 8:
   var x=-.305+.61*(i+(.975 if c&1 else .025))/7.
   corners.append(Vector3(x*(1.06 if c&2 else 1.),.286 if c&2 else -.433+sqrt(ring*ring-x*x),.825+rng.randf()*.004 if c&4 else .56))
  stone(corners,tones(),.009)
 # Thick hearth slabs, front row then the wings
 var x=-.735
 for w in [.205,.24,.185,.215,.23,.19,.205]:
  block(Vector3(x+.003,.293,.545),Vector3(x+w-.003,.405,.858+rng.randf_range(-.006,.006)),rng.randf_range(-.01,.01),"slab",.017)
  x+=w
 for side in [-1.,1.]:
  for z in [[0.,.27],[.27,.548]]: block(Vector3(minf(side*.735,side*.50),.293,z[0]+.003),Vector3(maxf(side*.735,side*.50),.403,z[1]-.003),0.,"slab",.016)
 for row in [[-.205,-.103,.0,.105,.207],[-.155,-.05,.054,.157]]:
  for bx in row:
   var y=.055 if row.size()==5 else .142
   billet(Vector3(bx,y,.44+rng.randf()*.04),Vector3(bx+rng.randf_range(-.014,.014),y+rng.randf_range(0.,.01),.775+rng.randf()*.045),rng.randf_range(.052,.060),rng.randf()*TAU)
 # Piers and the arch. Stones beside the arch are cut to its curve.
 for side in [-1.,1.]:
  board("mortar",Vector3(side*.45,.765,.265),Vector3(.205,.73,.50))
  board("mortar",Vector3(side*.40,1.02,.265),Vector3(.30,.22,.50))
 board("mortar",Vector3(0,1.095,.265),Vector3(.8,.07,.50))
 var rows=[.125,.118,.125,.115,.115,.122]
 var bow=func(y): return .337 if y<.80 else sqrt(maxf(.0,.449*.449-pow(y-.621,2.)))+.006
 for side in [-1.,1.]:
  var y=.405
  for i in rows.size():
   var h=rows[i]
   var a=bow.call(y+.004)
   var b=maxf(bow.call(y+h-.004),.045)
   var cuts=[1.]
   if i==0 or i==3: cuts=[.45,1.]
   if i==2: cuts=[.6,1.]
   if i>3: cuts=[.42 if i==4 else .5,1.]
   var last=0.
   for k in cuts:
    var corners=[]
    var deep=rng.randf_range(-.004,.006)
    for c in 8:
     var t=k if c&1 else last
     if side<0.: t=last if c&1 else k
     var inner=b if c&2 else a
     corners.append(Vector3(side*lerpf(inner,.562,t)+(-.003 if c&1 else .003),y+(h-.004 if c&2 else .004),.545+deep if c&4 else .30))
    stone(corners,tones())
    last=k
   y+=h
  courses(Vector3(side*.562,.405,0),Vector3.BACK,Vector3.RIGHT*side,.305,rows,.19,.13)
 for i in 9:
  var corners=[]
  for c in 8:
   var a=deg_to_rad(-64.+128.*(i+(.985 if c&1 else .015))/9.)
   var r=.446 if c&2 else .342
   corners.append(Vector3(sin(a)*r,.621+cos(a)*r,.556+rng.randf()*.005 if c&4 else .36))
  stone(corners,tones()*1.04,.011)
 # Brick firebox
 board("soot",Vector3(0,.70,.045),Vector3(.76,.72,.05))
 for row in 8:
  var y=.44+row*.077
  for j in 6:
   var bx=-.4+(j+.5*(row%2))*.165
   if absf(bx)<.40: board("brick",Vector3(clampf(bx,-.29,.29),y,.095),Vector3(.158 if absf(bx)<.27 else .10,.069,.05),.007,Basis(Vector3.BACK,rng.randf_range(-.01,.01)),1.1)
  if row<5:
   for side in [-1.,1.]:
    for j in 3: board("brick",Vector3(side*.336,y,.18+(j+.4*(row%2))*.135),Vector3(.05,.069,.128),.007,Basis(Vector3.RIGHT,rng.randf_range(-.01,.01)),1.1)
 for i in 11:
  var a=deg_to_rad(-62.+124.*(i+.5)/11.)
  for z in [.17,.31]: board("brick",Vector3(sin(a)*.366,.621+cos(a)*.366,z),Vector3(.066,.05,.133),.006,Basis(Vector3.BACK,-a),1.1)
 for i in 5:
  for j in 3: board("brick",Vector3(-.262+i*.131,.396,.17+j*.142),Vector3(.124,.03,.135),.006,Basis.IDENTITY,1.1)
 # Coals heaped on a grate, charred logs on top
 solid=false
 for i in 95:
  var a=rng.randf()*TAU
  var k=sqrt(rng.randf())
  lump("coal",Vector3(cos(a)*k*.235,.43+.075*(1.-k*k)+rng.randf()*.015,.315+sin(a)*k*.135),Vector3(.062,.046,.055)*rng.randf_range(.7,1.2),rng.randf()*TAU,7)
 solid=true
 for l in [[Vector3(-.21,.50,.25),Vector3(.13,.545,.38),.034],[Vector3(.22,.50,.235),Vector3(-.10,.56,.39),.031],[Vector3(-.10,.545,.22),Vector3(.10,.575,.40),.027]]:
  turn("coal",[Vector2(0,0),Vector2(l[2]*.9,.004),Vector2(l[2],.02),Vector2(l[2]*1.05,l[0].distance_to(l[1])*.5),Vector2(l[2]*.96,l[0].distance_to(l[1])-.01),Vector2(0,l[0].distance_to(l[1]))],l[0],l[1]-l[0],9)
 # Fender
 for y in [.437,.515]: tube("iron",[Vector3(-.272,y,.50),Vector3(.272,y,.50)],.0085 if y<.5 else .0105)
 for i in 15: tube("iron",[Vector3(-.245+i*.035,.432,.50),Vector3(-.245+i*.035,.515,.50)],.0046,6)
 for side in [-1.,1.]:
  tube("iron",[Vector3(side*.275,.405,.50),Vector3(side*.275,.56,.50)],.0125)
  turn("iron",[Vector2(.013,0),Vector2(.019,.004),Vector2(.013,.010),Vector2(.018,.02),Vector2(.015,.032),Vector2(0,.040)],Vector3(side*.275,.555,.50),Vector3.UP,12)
  turn("iron",[Vector2(.024,0),Vector2(.022,.008),Vector2(.0125,.014)],Vector3(side*.275,.405,.50),Vector3.UP,12)
  tube("iron",[Vector3(side*.275,.515,.50),Vector3(side*.275,.515,.33)],.008)
 # Crane, trammel hook and kettle
 board("iron",Vector3(-.262,.62,.43),Vector3(.030,.43,.030),.005)
 for y in [.42,.66,.825]: board("iron",Vector3(-.262,y,.43),Vector3(.044,.022,.044),.005)
 turn("iron",[Vector2(.019,0),Vector2(.014,.014),Vector2(0,.022)],Vector3(-.262,.836,.43),Vector3.UP,10)
 tube("iron",curve([Vector3(-.262,.79,.43),Vector3(-.17,.808,.41),Vector3(-.06,.838,.375),Vector3(.03,.845,.35)],4),.0115)
 tube("iron",curve([Vector3(-.262,.675,.43),Vector3(-.225,.735,.424),Vector3(-.16,.782,.408),Vector3(-.10,.815,.388)],4),.0085)
 hoop("iron",Vector3(.038,.845,.348),Vector3.BACK,.015,.006,14,7)
 tube("iron",curve([Vector3(.038,.862,.348),Vector3(.052,.848,.348),Vector3(.040,.826,.348),Vector3(.026,.806,.348),Vector3(.038,.788,.348),Vector3(.052,.800,.348)],4),.0058,8)
 kettle("iron",Vector3(.038,.586,.348),.092)
 # Beam mantel on shaped corbels
 board("walnut",Vector3(0,1.20,.325),Vector3(1.38,.15,.77),.012,Basis.IDENTITY,1.35)
 for side in [-1.,1.]:
  pose=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(side*.40,0,0))
  plate("walnut",[Vector2(.53,1.128),Vector2(.53,1.005),Vector2(.585,1.012),Vector2(.635,1.038),Vector2(.665,1.075),Vector2(.672,1.128)],-.048,.048,.006)
  pose=Transform3D.IDENTITY
 hood()

# Salvaged sheet drawn in to a square flue that runs up through the ceiling
func hood():
 var foot=[.528,.655]
 var neck=[.205,.335]
 var y0=1.274
 var y1=1.975
 var at=func(t): 
  var k=pow(1.-t,1.13)
  return [lerpf(y0,y1,t),lerpf(neck[0],foot[0],k),lerpf(neck[1],foot[1],k)]
 var rows=range(13).map(func(i): return at.call(i/12.))
 skin("hood",rows.map(func(r): return range(9).map(func(i): return Vector3(lerpf(-r[1],r[1],i/8.),r[0],r[2]))),false,true,Vector3(0,1.5,0))
 for side in [-1.,1.]:
  skin("hood",rows.map(func(r): return range(7).map(func(i): return Vector3(side*r[1],r[0],lerpf(-.06,r[2],i/6.)))),false,true,Vector3(0,1.5,.2))
  # Angle iron down each corner, in one length
  var bars=[]
  for r in rows:
   var c=Vector3(side*r[1],r[0],r[2])
   bars.append([Vector2(-.052,0),Vector2(-.052,.009),Vector2(.009,.009),Vector2(.009,-.052),Vector2(0,-.052)].map(func(q): return c+Vector3(side*q.x,0,q.y)))
  skin("edge",bars,true,false,Vector3(side*.2,1.6,.2))
  for i in 6:
   var r=at.call(.17+i*.145)
   rivet(Vector3(side*(r[1]-.024),r[0],r[2]+.009),Vector3(0,.35,1).normalized())
   rivet(Vector3(side*(r[1]+.009),r[0],r[2]-.028),Vector3(side,.35,0).normalized())
  # Gusset plates at the foot
  var g=[Vector2(.542,1.277),Vector2(.355,1.277),Vector2(.355,1.325),Vector2(.425,1.415),Vector2(.480,1.415)]
  pose=Transform3D(Basis(Vector3.RIGHT,-atan2(.40,.70)),Vector3(0,1.277,.659))*Transform3D(Basis.IDENTITY,Vector3(0,-1.277,0))
  plate("edge",g.map(func(q): return Vector2(q.x*side,q.y)),.006,.020)
  for q in [Vector2(.503,1.312),Vector2(.395,1.312),Vector2(.452,1.378)]: rivet(Vector3(side*q.x,q.y,.020),Vector3.BACK,.0145)
  pose=Transform3D.IDENTITY
  board("edge",Vector3(side*.535,1.288,.30),Vector3(.016,.034,.71),.004)
 board("edge",Vector3(0,1.288,.660),Vector3(1.08,.034,.016),.004)
 rivets(Vector3(-.27,1.289,.668),Vector3(.27,1.289,.668),5,Vector3.BACK,.0085)
 # Collar
 board("edge",Vector3(0,2.018,.145),Vector3(.452,.125,.41),.008)
 board("hull",Vector3(0,2.018,.352),Vector3(.30,.10,.008),.003)
 for side in [-1.,1.]:
  board("edge",Vector3(side*.190,2.018,.352),Vector3(.084,.135,.014),.005)
  for y in [1.978,2.058]:
   rivet(Vector3(side*.190,y,.359),Vector3.BACK,.014)
   for z in [.08,.27]: rivet(Vector3(side*.226,y,z),Vector3.RIGHT*side,.013)
 # Flue
 var f=[2.07,2.215,2.36,2.5]
 skin("hood",f.map(func(y): return range(5).map(func(i): return Vector3(lerpf(-.19,.19,i/4.),y,.315))),false,true,Vector3(0,2.3,0))
 for side in [-1.,1.]:
  skin("hood",f.map(func(y): return range(5).map(func(i): return Vector3(side*.19,y,lerpf(-.06,.315,i/4.)))),false,true,Vector3(0,2.3,.1))
  skin("edge",[2.075,2.5].map(func(y): return [Vector2(-.045,0),Vector2(-.045,.008),Vector2(.008,.008),Vector2(.008,-.045),Vector2(0,-.045)].map(func(q): return Vector3(side*(.19+q.x),y,.315+q.y))),true,false,Vector3(side*.1,2.3,.2))
  for y in [2.14,2.26,2.38]:
   rivet(Vector3(side*.169,y,.323),Vector3.BACK)
   rivet(Vector3(side*.198,y,.292),Vector3.RIGHT*side)
 panel("soot",Vector3(-.19,2.47,.315),Vector3(.19,2.47,.315),Vector3(.19,2.47,-.06),Vector3(-.19,2.47,-.06),Vector3.UP)
 board("edge",Vector3(0,2.482,.317),Vector3(.41,.034,.014),.004)

func kettle(key,at,r):
 turn(key,[Vector2(0,0),Vector2(r*.84,0),Vector2(r*.95,r*.05),Vector2(r*1.0,r*.2),Vector2(r*1.0,r*.52),Vector2(r*.95,r*.80),Vector2(r*.83,r*1.03),Vector2(r*.66,r*1.17),Vector2(r*.62,r*1.19),Vector2(r*.62,r*1.24)],at,Vector3.UP,32)
 turn(key,[Vector2(r*.67,r*1.22),Vector2(r*.68,r*1.27),Vector2(r*.62,r*1.31),Vector2(r*.36,r*1.42),Vector2(r*.13,r*1.46),Vector2(r*.10,r*1.53),Vector2(r*.19,r*1.60),Vector2(r*.19,r*1.67),Vector2(r*.12,r*1.73),Vector2(0,r*1.75)],at,Vector3.UP,24)
 tube(key,curve([at+Vector3(r*.80,r*.34,0),at+Vector3(r*1.18,r*.52,0),at+Vector3(r*1.38,r*.92,0),at+Vector3(r*1.55,r*1.28,0),at+Vector3(r*1.74,r*1.36,0)],3),[.30,.29,.27,.24,.21,.18,.155,.14,.13,.125,.12,.12,.125].map(func(q): return q*r),12)
 for side in [-1.,1.]:
  turn(key,[Vector2(r*.13,-.004),Vector2(r*.13,r*.06),Vector2(r*.07,r*.10),Vector2(0,r*.11)],at+Vector3(side*r*.86,r*1.0,0),Vector3(side,.6,0),12)
  hoop(key,at+Vector3(side*r*.93,r*1.13,0),Vector3.BACK,r*.09,r*.04,12,6)
 tube(key,range(19).map(func(i):
  var a=PI*i/18.
  return at+Vector3(cos(a)*r*.93,r*1.17+pow(sin(a),.8)*r*1.12,0)),r*.075,9)

# ---- range ----

static func arch(w,h0,h1,rise,n=8):
 var o=[Vector2(-w,h0),Vector2(w,h0)]
 for i in n+1:
  var t=1.-2.*i/n
  o.append(Vector2(w*t,h1+rise*(1.-t*t)))
 return o

func stove():
 var top=[Vector3(-.555,.81,.05),Vector3(.555,.81,.05),Vector3(.555,.81,.70),Vector3(-.555,.81,.70)]
 var foot=[Vector3(-.465,.25,.10),Vector3(.465,.25,.10),Vector3(.465,.25,.61),Vector3(-.465,.25,.61)]
 for i in [0,1,3]: panel("hull",foot[i],foot[(i+1)%4],top[(i+1)%4],top[i],(foot[i]+foot[(i+1)%4])*.5-Vector3(0,.25,.355))
 panel("hull",foot[0],foot[1],foot[2],foot[3],Vector3.DOWN)
 # Raked front plate with the fire door let into it
 var lean=atan2(.09,.56)
 var face=Transform3D(Basis(Vector3.RIGHT,lean),Vector3(0,.53,.655))
 var half=func(y): return lerpf(.465,.555,(y+.2835)/.567)
 pose=face
 for q in [[Vector2(-half.call(-.2835),-.2835),Vector2(-.17,-.2835),Vector2(-.17,.2835),Vector2(-half.call(.2835),.2835)],[Vector2(.17,-.2835),Vector2(half.call(-.2835),-.2835),Vector2(half.call(.2835),.2835),Vector2(.17,.2835)],[Vector2(-.17,-.2835),Vector2(.17,-.2835),Vector2(.17,-.13),Vector2(-.17,-.13)],[Vector2(-.17,.16),Vector2(.17,.16),Vector2(.17,.2835),Vector2(-.17,.2835)]]:
  var p=q.map(func(v): return Vector3(v.x,v.y,0))
  panel("hull",p[0],p[1],p[2],p[3],Vector3.BACK)
 # Firebox behind the bars
 for w in [[Vector3(-.17,-.13,0),Vector3(-.17,-.13,-.24),Vector3(-.17,.16,-.24),Vector3(-.17,.16,0),Vector3.RIGHT],[Vector3(.17,-.13,0),Vector3(.17,-.13,-.24),Vector3(.17,.16,-.24),Vector3(.17,.16,0),Vector3.LEFT],[Vector3(-.17,-.13,-.24),Vector3(.17,-.13,-.24),Vector3(.17,.16,-.24),Vector3(-.17,.16,-.24),Vector3.BACK],[Vector3(-.17,.16,-.24),Vector3(.17,.16,-.24),Vector3(.17,.16,0),Vector3(-.17,.16,0),Vector3.DOWN],[Vector3(-.17,-.13,-.24),Vector3(.17,-.13,-.24),Vector3(.17,-.13,0),Vector3(-.17,-.13,0),Vector3.UP]]: panel("brick",w[0],w[1],w[2],w[3],w[4])
 solid=false
 for i in 46: lump("coal",Vector3(rng.randf_range(-.15,.15),-.115+rng.randf()*.05+.03*absf(sin(i)),rng.randf_range(-.21,-.03)),Vector3(.055,.045,.055)*rng.randf_range(.7,1.2),rng.randf()*TAU,7)
 solid=true
 # Door surround, door, bars
 window("cast",arch(.236,-.19,.175,.035),arch(.172,-.13,.128,.03),-.004,.016)
 window("edge",arch(.198,-.158,.142,.033),arch(.146,-.110,.108,.027),.014,.036,.006)
 for i in 7:
  var x=-.120+i*.04
  board("edge",Vector3(x,.008,.022),Vector3(.0145,.262,.014),.004)
 for y in [-.105,.092]:
  board("edge",Vector3(-.222,y,.024),Vector3(.072,.040,.014),.004)
  tube("edge",[Vector3(-.206,y-.034,.040),Vector3(-.206,y+.034,.040)],.0135,12)
  rivet(Vector3(-.240,y,.031),Vector3.BACK,.009)
 for q in [Vector2(-.176,-.137),Vector2(.176,-.137),Vector2(.176,.140),Vector2(-.176,.140)]: rivet(Vector3(q.x,q.y,.036),Vector3.BACK,.0095)
 board("brass",Vector3(.182,.0,.042),Vector3(.046,.095,.012),.005)
 for y in [-.034,.034]: rivet(Vector3(.182,y,.048),Vector3.BACK,.0075,"brass")
 turn("brass",[Vector2(.021,0),Vector2(.021,.008),Vector2(.013,.013),Vector2(.013,.034),Vector2(.019,.040),Vector2(.017,.052),Vector2(0,.056)],Vector3(.182,0,.046),Vector3.BACK,18)
 tube("brass",[Vector3(.170,-.001,.080),Vector3(.200,0,.083),Vector3(.215,.001,.084),Vector3(.222,.001,.084),Vector3(.262,.003,.084),Vector3(.284,.004,.084),Vector3(.292,.004,.084)],[.0085,.0085,.0085,.0125,.0105,.0150,.0105],14)
 for side in [-1.,1.]:
  # Seams in the plating
  strut("hull",Vector3(side*.262,-.275,.004),Vector3(side*.262,.275,.004),.036,.010,Vector3.BACK,.003)
  for i in 5: rivet(Vector3(side*.262,-.21+i*.105,.009),Vector3.BACK,.0095)
  for y in [-.2,.2]: rivet(Vector3(side*(half.call(y)-.085),y,.002),Vector3.BACK,.0085)
 pose=Transform3D.IDENTITY
 # Angle iron at the corners
 for i in 4:
  var side=signf(foot[i].x)
  var way=1. if i>1 else -1.
  var bars=[]
  for k in 5:
   var c=foot[i].lerp(top[i],k/4.)
   bars.append([Vector2(-.056,-.002),Vector2(-.056,.011),Vector2(.011,.011),Vector2(.011,-.056),Vector2(-.002,-.056)].map(func(q): return c+Vector3(side*q.x,0,way*q.y)))
  skin("cast",bars,true,false,Vector3(side*.4,.5,.355+way*.15))
  if i<2: continue
  for k in 4:
   rivet(foot[i].lerp(top[i],.13+k*.245)+Vector3(-side*.026,0,.011),face.basis.z)
   rivet(foot[i].lerp(top[i],.13+k*.245)+Vector3(side*.011,0,-.028),Vector3(side,-.16,0).normalized())
 # Skirt and legs
 board("cast",Vector3(0,.262,.355),Vector3(.968,.082,.548),.010)
 rivets(Vector3(-.40,.264,.629),Vector3(.40,.264,.629),6,Vector3.BACK,.0125)
 for side in [-1.,1.]: rivets(Vector3(side*.484,.264,.15),Vector3(side*.484,.264,.56),3,Vector3.RIGHT*side,.0125)
 for x in [-1.,1.]:
  for z in [-1.,1.]: leg(Vector3(x*.392,0,.355+z*.182),Vector3(x,0,z).normalized())
 hob()
 # Splashback, water tap and pressure dial
 var back=[Vector2(-.585,.855),Vector2(.245,.855),Vector2(.245,1.075),Vector2(.180,1.135),Vector2(-.52,1.135),Vector2(-.585,1.075)]
 plate("hull",back,.012,.034)
 var rim=back.map(func(q): return Vector2(clampf(q.x,-.557,.217),clampf(q.y,.855,1.107)))
 rim[2].y=1.063
 rim[5].y=1.063
 window("cast",back,rim,.030,.046)
 rivets(Vector3(-.49,1.121,.045),Vector3(.15,1.121,.045),6,Vector3.BACK,.0095)
 for y in [.90,1.0]:
  for x in [-.571,.231]: rivet(Vector3(x,y,.045),Vector3.BACK,.0095)
 var tap=Vector3(-.285,1.015,.034)
 turn("brass",[Vector2(.034,0),Vector2(.034,.006),Vector2(.026,.012),Vector2(.015,.016),Vector2(.015,.050),Vector2(.020,.054),Vector2(.020,.080),Vector2(0,.084)],tap,Vector3.BACK,20)
 turn("brass",[Vector2(0,-.082),Vector2(.013,-.080),Vector2(.015,-.070),Vector2(.0115,-.050),Vector2(.0115,-.030),Vector2(.0205,-.020),Vector2(.0205,.018),Vector2(.010,.026),Vector2(.009,.044),Vector2(.018,.052),Vector2(.023,.062),Vector2(.021,.072),Vector2(0,.078)],tap+Vector3(0,0,.068),Vector3.UP,18)
 dial(Vector3(-.03,1.005,.034))
 # Flue box and pipe
 board("cast",Vector3(.42,.945,.125),Vector3(.30,.175,.215),.018)
 for q in [Vector2(.30,1.005),Vector2(.54,1.005),Vector2(.30,.895),Vector2(.54,.895)]: rivet(Vector3(q.x,q.y,.2325),Vector3.BACK,.011)
 turn("iron",[Vector2(.098,1.028),Vector2(.098,1.044),Vector2(.080,1.052),Vector2(.074,1.058)]+range(9).map(func(i): return Vector2(.074,1.07+i*.17876)),Vector3(.42,0,.125),Vector3.UP,28)
 for y in [1.18,1.72,2.26]: turn("edge",[Vector2(.073,-.018),Vector2(.080,-.016),Vector2(.080,.016),Vector2(.073,.018)],Vector3(.42,y,.125),Vector3.UP,28)
 strut("edge",Vector3(.494,1.058,.125),Vector3(.494,2.49,.125),.020,.005,Vector3.RIGHT,.002)
 turn("soot",[Vector2(.074,2.47),Vector2(0,2.471)],Vector3(.42,0,.125),Vector3.UP,28)
 turn("edge",[Vector2(.073,2.47),Vector2(.081,2.472),Vector2(.081,2.498),Vector2(.070,2.5),Vector2(.068,2.47)],Vector3(.42,0,.125),Vector3.UP,28)

func leg(at,out):
 var rows=[]
 for s in [[.285,.158,-.002],[.24,.158,0.],[.205,.145,.003],[.170,.122,.010],[.135,.100,.020],[.100,.086,.031],[.070,.084,.041],[.050,.092,.048],[.040,.112,.052],[.034,.126,.054],[.004,.128,.054],[.0,.122,.054]]:
  var c=at+out*s[2]
  var ring=[]
  for i in 4:
   for q in [[1.,.62],[.90,.90],[.62,1.]]:
    var p=Vector2(q[0],q[1])*.5*s[1]
    p=p.rotated(-PI*.5*i) if true else p
    ring.append(p)
  ring.sort_custom(func(u,v): return u.angle()<v.angle())
  rows.append(ring.map(func(p): return c+Vector3(p.x,s[0],p.y)))
 skin("cast",rows,true,true,at+Vector3(0,.12,0)+out*.02)

func hob():
 var c=Vector2(0,.38)
 var h=Vector2(.605,.368)
 var inside=func(p): # rounded rectangle
  var q=(p-c).abs()-(h-Vector2(.045,.045))
  return Vector2(maxf(q.x,0.),maxf(q.y,0.)).length()+minf(maxf(q.x,q.y),0.)-.045<0.
 var edge=func(inset):
  var o=[]
  for i in 4:
   for k in 6:
    var a=PI*.5*(i+k/5.)
    var m=(h-Vector2(.045,.045))*Vector2([1.,-1.,-1.,1.][i],[1.,1.,-1.,-1.][i])
    o.append(c+m+Vector2(cos(a),sin(a))*(.045-inset))
  return o
 var rows=[[.010,.800],[.002,.804],[0.,.812],[0.,.846],[.003,.854],[.010,.858]].map(func(r): return edge.call(r[0]).map(func(q): return Vector3(q.x,r[1],q.y)))
 skin("cast",rows,true,true,Vector3(0,.82,.38))
 use("cast")
 var under=edge.call(.010)
 for i in under.size()-2: tri([Vector3(under[0].x,.80,under[0].y),Vector3(under[i+1].x,.80,under[i+1].y),Vector3(under[i+2].x,.80,under[i+2].y)],[Vector3.DOWN,Vector3.DOWN,Vector3.DOWN],[under[0],under[i+1],under[i+2]])
 rivets(Vector3(-.52,.829,.748),Vector3(.52,.829,.748),8,Vector3.BACK,.0125)
 for side in [-1.,1.]: rivets(Vector3(side*.605,.829,.09),Vector3(side*.605,.829,.67),4,Vector3.RIGHT*side,.0125)
 for side in [-1.,1.]:
  var eye=Vector2(side*.290,.415)
  var rx=.222
  var rz=.190
  # Plate from the ring out to the edge of its half
  use("cast")
  var angles=range(48).map(func(i): return TAU*i/48.)
  for q in [Vector2(0,.022),Vector2(0,.738),Vector2(side*.595,.022),Vector2(side*.595,.738)]: angles.append(posmod((q-eye).angle()*1000.,TAU*1000.)/1000.)
  angles.sort()
  var reach=func(a):
   var d=Vector2(cos(a),sin(a))
   var lo=0.
   var hi=1.2
   for i in 22:
    var m=(lo+hi)*.5
    var p=eye+d*m
    var q=(p-c).abs()-(h-Vector2(.045,.045))
    if p.x*side>=0. and Vector2(maxf(q.x,0.),maxf(q.y,0.)).length()+minf(maxf(q.x,q.y),0.)<.035: lo=m
    else: hi=m
   return eye+d*lo
  for i in angles.size():
   var a=angles[i]
   var b=angles[(i+1)%angles.size()]
   var p=[eye+Vector2(cos(a)*rx,sin(a)*rz)*1.0,reach.call(a),reach.call(b),eye+Vector2(cos(b)*rx,sin(b)*rz)*1.0]
   # Point on the ring along the same direction as the edge point
   for k in [0,3]:
    var t=a if k==0 else b
    var d=Vector2(cos(t),sin(t))
    p[k]=eye+d/sqrt(pow(d.x/rx,2.)+pow(d.y/rz,2.))
   quad(p.map(func(q): return Vector3(q.x,.858,q.y)),[Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP],p)
  var at=Vector3(eye.x,.858,eye.y)
  var flat=Vector3(1.,1.,rz/rx)
  turn("edge",[Vector2(rx+.016,0),Vector2(rx+.014,.007),Vector2(rx+.004,.010),Vector2(rx-.012,.009),Vector2(rx-.015,.004),Vector2(rx-.015,-.045)],at,Vector3.UP,44,flat)
  turn("soot",[Vector2(rx-.01,-.045),Vector2(0,-.044)],at,Vector3.UP,44,flat)
  solid=false
  for i in 70:
   var a=rng.randf()*TAU
   var k=sqrt(rng.randf())
   lump("coal",at+Vector3(cos(a)*k*.185,-.032+rng.randf()*.010,sin(a)*k*.158),Vector3(.050,.030,.048)*rng.randf_range(.7,1.15),rng.randf()*TAU,7)
  solid=true
  for i in 9:
   var x=-.168+i*.042
   var z=sqrt(maxf(0.,1.-pow(x/(rx-.006),2.)))*(rz-.008)
   board("iron",at+Vector3(x,.004,0),Vector3(.0165,.016,z*2.),.004)
  board("iron",at+Vector3(0,.002,0),Vector3(rx*2.-.03,.013,.020),.004)
 # A seam between the two halves
 board("edge",Vector3(0,.858,.405),Vector3(.014,.006,.62),.002)
 skillet(Vector3(-.290,.870,.415),Vector3.UP,.155,Vector3(-.80,.10,-.50).normalized())
 # The pot draws no luck from the rest of the stove, so its plates keep their grain
 var luck=rng.state
 pot(Vector3(.290,.870,.405))
 rng.state=luck
 for i in 12: use("brass")

func pot(at):
 # Straight-sided, rolled rim, and a low lid that sits down inside it
 turn("copper",[Vector2(0,0),Vector2(.114,0),Vector2(.127,.003),Vector2(.137,.010),Vector2(.143,.021),Vector2(.1455,.036),Vector2(.1455,.088),Vector2(.1455,.146),Vector2(.1475,.153)],at,Vector3.UP,52)
 turn("rim",[Vector2(.1470,.151),Vector2(.1530,.1525),Vector2(.1568,.1565),Vector2(.1575,.1610),Vector2(.1555,.1650),Vector2(.1515,.1668),Vector2(.1475,.1655),Vector2(.1450,.1625),Vector2(.1440,.1560)],at,Vector3.UP,60)
 turn("copper",[Vector2(.1445,.1575),Vector2(.1370,.1585),Vector2(.1310,.1615),Vector2(.1260,.1660),Vector2(.112,.1715),Vector2(.090,.1778),Vector2(.062,.1828),Vector2(.032,.1855),Vector2(0,.1862)],at,Vector3.UP,52)
 # Lid handle, bent square from one bar
 tube("brass",curve([at+Vector3(-.036,.181,0),at+Vector3(-.0365,.200,0),at+Vector3(-.033,.2135,0),at+Vector3(-.021,.2185,0),at+Vector3(.021,.2185,0),at+Vector3(.033,.2135,0),at+Vector3(.0365,.200,0),at+Vector3(.036,.181,0)],3),.0068,12)
 for side in [-1.,1.]:
  turn("brass",[Vector2(.0165,-.002),Vector2(.0165,.0015),Vector2(.0140,.0045),Vector2(.0090,.0065),Vector2(0,.0070)],at+Vector3(side*.036,.1838,0),Vector3(side*.10,1,0),18)
  # Side handles spring from riveted pads and sweep up and out
  var bar=curve([at+Vector3(side*.1390,.092,-.050),at+Vector3(side*.1530,.096,-.053),at+Vector3(side*.1720,.112,-.052),at+Vector3(side*.1920,.131,-.041),at+Vector3(side*.2030,.139,-.017),at+Vector3(side*.2030,.139,.017),at+Vector3(side*.1920,.131,.041),at+Vector3(side*.1720,.112,.052),at+Vector3(side*.1530,.096,.053),at+Vector3(side*.1390,.092,.050)],3)
  tube("brass",bar,range(bar.size()).map(func(i): return .0074+.0026*sin(PI*i/(bar.size()-1.))),12)
  for z in [-.050,.050]:
   var out=Vector3(side*.1370,0,z).normalized()
   var pad=at+Vector3(0,.088,0)+out*.1450
   turn("brass",[Vector2(.0175,-.003),Vector2(.0175,.0015),Vector2(.0145,.0038),Vector2(0,.0042)],pad,out,20,Vector3(1.,1.,1.))
   rivet(pad-Vector3(0,.0095,0)+out*.0036,out,.0052,"brass")

# A turned outline with its corners eased, so light runs over it without bands
func flow(points,r):
 var out=[Vector2(points[0][0],points[0][1])*r]
 for q in curve(points.slice(1).map(func(p): return Vector3(p[0],p[1],0.)),3): out.append(Vector2(q.x,q.y)*r)
 return out

# The rack's kettle: a tall bell with a stepped lid and a slim swan neck
func bell(at,r):
 turn("copper",flow([[0.,0.],[.90,0.],[.965,.018],[.995,.06],[1.,.13],[1.,.42],[.985,.60],[.945,.78],[.87,.95],[.765,1.10],[.655,1.205],[.60,1.245]],r),at,Vector3.UP,52,Vector3.ONE,1.,true)
 turn("rim",[[.575,1.235],[.605,1.240],[.612,1.262],[.590,1.275],[.560,1.280],[.556,1.335]].map(func(q): return Vector2(q[0],q[1])*r),at,Vector3.UP,44)
 turn("rim",[[.545,1.328],[.600,1.332],[.618,1.350],[.612,1.372],[.585,1.384],[.560,1.386]].map(func(q): return Vector2(q[0],q[1])*r),at,Vector3.UP,44)
 turn("copper",[[.565,1.382],[.520,1.420],[.420,1.482],[.290,1.530],[.150,1.556],[.090,1.566]].map(func(q): return Vector2(q[0],q[1])*r),at,Vector3.UP,40)
 turn("rim",[[.105,1.558],[.080,1.590],[.075,1.625],[.105,1.655],[.128,1.700],[.122,1.745],[.085,1.780],[0.,1.792]].map(func(q): return Vector2(q[0],q[1])*r),at,Vector3.UP,24)
 # Spout: wide at the root, slim at the throat, with a turned-out lip
 var line=curve([Vector3(.86,.44,0),Vector3(1.05,.52,0),Vector3(1.21,.70,0),Vector3(1.285,.94,0),Vector3(1.33,1.17,0),Vector3(1.43,1.34,0),Vector3(1.60,1.42,0)].map(func(q): return at+q*r),5)
 var n=line.size()-1.
 tube("copper",line,range(line.size()).map(func(i): return r*(.092+.165*pow(1.-i/n,1.6)+(.022 if i>=n-1. else 0.))),18)
 # Black iron ears and a smooth bail
 for side in [-1.,1.]:
  var out=Vector3(side*.80,.60,0).normalized()
  turn("iron",[Vector2(.155*r,-.02*r),Vector2(.155*r,.03*r),Vector2(.115*r,.06*r),Vector2(0,.065*r)],at+Vector3(side*.775,1.085,0)*r,out,18)
  hoop("iron",at+Vector3(side*.845,1.205,0)*r,Vector3.BACK,.092*r,.036*r,18,9)
 tube("rim",range(29).map(func(i):
  var a=PI*i/28.
  return at+Vector3(signf(cos(a))*pow(absf(cos(a)),.82)*(.865-.05*pow(absf(cos(a)),6.)),1.215+1.37*pow(sin(a),.86),0)*r),.050*r,12)

func skillet(at,axis,r,handle):
 turn("iron",[Vector2(0,0),Vector2(r*.76,0),Vector2(r*.82,.003),Vector2(r*.97,.046),Vector2(r*1.03,.050),Vector2(r*1.03,.055),Vector2(r*.97,.057),Vector2(r*.93,.052),Vector2(r*.79,.012),Vector2(r*.74,.008),Vector2(0,.008)],at,axis,40)
 var root=at+axis*.046+handle*(r*.98)
 var side=axis.cross(handle).normalized()
 var rows=[]
 for s in [[0.,.052,.016],[.022,.032,.014],[.055,.021,.012],[.105,.024,.012],[.150,.031,.012],[.178,.033,.011],[.192,.024,.009]]:
  var c=root+handle*s[0]*(r/.15)
  rows.append([Vector2(.5,.28),Vector2(.28,.5),Vector2(-.28,.5),Vector2(-.5,.28),Vector2(-.5,-.28),Vector2(-.28,-.5),Vector2(.28,-.5),Vector2(.5,-.28)].map(func(q): return c+side*q.x*s[1]+axis*q.y*s[2]))
 skin("iron",rows,true,true,root+handle*.09)
 hoop("iron",root+handle*.208*(r/.15),axis,.0145,.0062,16,8)

func dial(at):
 turn("brass",[Vector2(.068,0),Vector2(.070,.018),Vector2(.066,.028),Vector2(.060,.030),Vector2(.057,.022)],at,Vector3.BACK,36)
 turn("dial",[Vector2(.059,.0205),Vector2(.053,.0205),Vector2(.042,.0206),Vector2(.028,.0207),Vector2(.014,.0208),Vector2(0,.0209)],at,Vector3.BACK,36)
 solid=false
 for i in 25:
  var a=deg_to_rad(-135.+i*11.25)
  var way=Vector3(sin(a),cos(a),0)
  var long=i%4==0
  strut("ink",at+way*(.038 if long else .043)+Vector3.BACK*.0215,at+way*.050+Vector3.BACK*.0215,.0028 if long else .0014,.0012,Vector3.BACK,.0002)
 var way=Vector3(sin(.8),cos(.8),0)
 strut("ink",at-way*.018+Vector3.BACK*.024,at+way*.026+Vector3.BACK*.024,.0052,.0016,Vector3.BACK,.0003)
 strut("ink",at+way*.024+Vector3.BACK*.024,at+way*.042+Vector3.BACK*.024,.0026,.0016,Vector3.BACK,.0003)
 turn("brass",[Vector2(.008,.021),Vector2(.007,.027),Vector2(0,.028)],at,Vector3.BACK,12)
 solid=true
 turn("brass",[Vector2(.012,-.092),Vector2(.014,-.082),Vector2(.010,-.074),Vector2(.013,-.064)],at+Vector3(0,0,.014),Vector3.UP,12)

# ---- press ----

func press():
 for z in [-.28,.28]: board("walnut",Vector3(0,.060,z),Vector3(.78,.092,.112),.009,Basis.IDENTITY,1.35)
 for x in [-.345,.345]: board("walnut",Vector3(x,.060,0),Vector3(.108,.086,.5),.009)
 for i in 4: board(["plank","walnut","dusk","plank"][i],Vector3(0,.070,-.175+i*.117),Vector3(.62,.030,.114),.005)
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   strut("walnut",Vector3(x*.350,.075,z*.280),Vector3(x*.292,.425,z*.215),.108,.108,Vector3(0,0,z),.010)
   bracket(Vector3(x*.352,.066,z*.279),Vector3(.132,.128,.132),Vector3(0,0,z),"edge",.0135)
   for y in [.032,.100]:
    for d in [-.036,.036]: rivet(Vector3(x*.418,y,z*.279+d),Vector3(x,0,0),.0135)
 for z in [-.212,.212]: board("walnut",Vector3(0,.440,z),Vector3(.74,.088,.106),.009,Basis.IDENTITY,1.35)
 for i in 4: board(["walnut","plank","walnut","dusk"][i],Vector3(0,.454,-.125+i*.0835),Vector3(.70,.052,.081),.005)
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   bracket(Vector3(x*.325,.440,z*.217),Vector3(.112,.102,.112),Vector3(0,0,z),"edge",.0125)
   for y in [.415,.465]: rivet(Vector3(x*.381,y,z*.217),Vector3(x,0,0),.0125)
 # Uprights, head beam and iron cheeks
 for x in [-1.,1.]:
  strut("walnut",Vector3(x*.322,.475,0),Vector3(x*.248,1.10,0),.112,.112,Vector3.BACK,.010)
  for z in [-1.,1.]:
   strut("edge",Vector3(x*.3215,.482,z*.058),Vector3(x*.306,.612,z*.058),.126,.014,Vector3(0,0,z),.004)
   for q in [[.319,.512],[.309,.582]]:
    for d in [-.040,.040]: rivet(Vector3(x*q[0]+d,q[1],z*.065),Vector3(0,0,z),.013)
   board("edge",Vector3(x*.3805,.545,0),Vector3(.010,.125,.110),.003,Basis(Vector3.BACK,x*.118))
   strut("edge",Vector3(x*.270,.930,z*.067),Vector3(x*.250,1.188,z*.067),.136,.014,Vector3(0,0,z),.004)
   for q in [[.268,.962],[.260,1.060],[.252,1.155]]:
    for d in [-.043,.043]: rivet(Vector3(x*q[0]+d,q[1],z*.074),Vector3(0,0,z),.0145)
 board("walnut",Vector3(0,1.125,0),Vector3(.665,.118,.122),.012,Basis.IDENTITY,1.4)
 # Nut
 turn("cast",[Vector2(.04,1.012),Vector2(.066,1.010),Vector2(.070,1.030),Vector2(.108,1.036),Vector2(.112,1.042),Vector2(.112,1.064),Vector2(.106,1.070),Vector2(.092,1.074),Vector2(.088,1.082),Vector2(.088,1.192),Vector2(.084,1.200),Vector2(.036,1.204)],Vector3.ZERO,Vector3.UP,36)
 for i in 8:
  var a=TAU*(i+.5)/8.
  for y in [1.10,1.17]: rivet(Vector3(cos(a)*.088,y,sin(a)*.088),Vector3(cos(a),0,sin(a)),.0125)
 # Copper tray and slatted tub
 turn("copper",[Vector2(0,.480),Vector2(.175,.480),Vector2(.20,.484),Vector2(.238,.510),Vector2(.256,.532),Vector2(.264,.537),Vector2(.265,.542),Vector2(.258,.545),Vector2(.250,.538),Vector2(.232,.518),Vector2(.196,.494),Vector2(0,.492)],Vector3.ZERO,Vector3.UP,52)
 turn("soot",[Vector2(.180,.496),Vector2(.180,.742),Vector2(0,.742)],Vector3.ZERO,Vector3.UP,24)
 for i in 28:
  var a=TAU*i/28.
  board(["plank","walnut","split"][i%3] if i%5 else "dusk",Vector3(sin(a)*.194,.635+.002*(i%3),cos(a)*.194),Vector3(.0365,.272+.007*((i*7)%3),.022),.005,Basis(Vector3.UP,a),1.35)
 for y in [.560,.712]:
  turn("edge",[Vector2(.204,-.021),Vector2(.2105,-.020),Vector2(.2105,.020),Vector2(.204,.021)],Vector3(0,y,0),Vector3.UP,44)
  for i in 12: rivet(Vector3(sin(TAU*i/12.)*.2105,y,cos(TAU*i/12.)*.2105),Vector3(sin(TAU*i/12.),0,cos(TAU*i/12.)),.0105)
 for q in [[.125,0.,.052],[.130,1.05,.050],[.122,2.1,.053],[.130,3.2,.050],[.124,4.25,.052],[.132,5.3,.048],[.070,.55,.050],[.074,2.65,.052],[.072,4.75,.050],[.150,.55,.040],[.152,2.62,.041],[.150,3.72,.040],[.152,4.78,.040]]:
  pear(Vector3(cos(q[1])*q[0],.768+.034*(1.-q[0]/.16),sin(q[1])*q[0]),q[2])
 tube("brass",curve([Vector3(0,.503,.215),Vector3(0,.505,.262),Vector3(0,.497,.292),Vector3(0,.472,.312),Vector3(0,.446,.317)],3),[.018,.018,.018,.0185,.0185,.0185,.019,.0195,.020,.0205,.021,.022,.023],16)
 turn("brass",[Vector2(.030,0),Vector2(.030,.006),Vector2(.020,.010)],Vector3(0,.504,.243),Vector3.BACK,18)
 jug(Vector3(0,.107,.300))
 # The screw turns, so it is its own part
 part="screw"
 var thread=[Vector2(0,.80),Vector2(.058,.80),Vector2(.060,.806),Vector2(.060,.822),Vector2(.040,.828)]
 for i in 30:
  thread.append(Vector2(.0285,.832+i*.0162))
  thread.append(Vector2(.0375,.8375+i*.0162))
  thread.append(Vector2(.0375,.8425+i*.0162))
 thread.append(Vector2(.026,1.318))
 thread.append(Vector2(0,1.32))
 turn("cast",thread,Vector3.ZERO,Vector3.UP,22)
 var hub=Vector3(0,1.316,0)
 hoop("valve",hub,Vector3.UP,.150,.0145,48,12)
 for i in 8:
  var a=TAU*i/8.
  var out=Vector3(cos(a),0,sin(a))
  turn("valve",[Vector2(.0140,-.024),Vector2(.0185,-.017),Vector2(.0205,0),Vector2(.0185,.017),Vector2(.0140,.024)],hub+out*.150,Vector3(-out.z,0,out.x),12)
  if i%2==0: tube("valve",curve([hub+out*.026,hub+out*.070+Vector3.UP*.008,hub+out*.112+Vector3.UP*.004,hub+out*.148],2),[.0155,.013,.011,.0105,.0105,.012,.014],10)
 turn("cast",[Vector2(.036,-.028),Vector2(.040,-.022),Vector2(.040,.012),Vector2(.034,.018),Vector2(.026,.020),Vector2(.026,.032),Vector2(.020,.037),Vector2(0,.038)],hub,Vector3.UP,18)
 part="main"

func pear(at,r):
 var axis=Vector3(at.x*2.6+rng.randf_range(-.35,.35),1.,at.z*2.6+rng.randf_range(-.35,.35)).normalized()
 turn("fruit",[Vector2(0,-r),Vector2(r*.35,-r*.96),Vector2(r*.72,-r*.72),Vector2(r*.97,-r*.22),Vector2(r*.98,r*.15),Vector2(r*.82,r*.58),Vector2(r*.56,r*.98),Vector2(r*.42,r*1.32),Vector2(r*.33,r*1.58),Vector2(r*.18,r*1.74),Vector2(0,r*1.78)],at,axis,18)
 var side=upright(axis).x
 tube("stem",curve([at+axis*r*1.70,at+axis*r*2.0+side*r*.05,at+axis*r*2.32+side*r*.20],3),[.0048,.0038,.0034,.0034,.0036,.0042,.0052],6)

func jug(at):
 turn("glass",[Vector2(0,0),Vector2(.045,0),Vector2(.066,.018),Vector2(.072,.045),Vector2(.066,.072),Vector2(.048,.108),Vector2(.038,.135),Vector2(.037,.150),Vector2(.045,.170),Vector2(.047,.176),Vector2(.044,.177),Vector2(.034,.150),Vector2(.035,.135),Vector2(.045,.108),Vector2(.063,.072),Vector2(.069,.045),Vector2(.063,.020),Vector2(0,.004)],at,Vector3.UP,32)
 turn("juice",[Vector2(0,.0045),Vector2(.044,.0045),Vector2(.0625,.0205),Vector2(.0685,.045),Vector2(.0635,.070),Vector2(0,.0705)],at,Vector3.UP,32)
 tube("glass",curve([at+Vector3(.036,.152,0),at+Vector3(.066,.160,0),at+Vector3(.092,.140,0),at+Vector3(.092,.105,0),at+Vector3(.062,.076,0)],4),.0068,10)

# ---- counter ----

func bowl(at,r,h):
 turn("clay",[Vector2(0,0),Vector2(r*.50,0),Vector2(r*.54,h*.04),Vector2(r*.70,h*.16),Vector2(r*.88,h*.42),Vector2(r*.96,h*.66),Vector2(r*.96,h*.72),Vector2(r*.99,h*.76),Vector2(r*1.0,h*.94),Vector2(r*.98,h),Vector2(r*.94,h),Vector2(r*.90,h*.92),Vector2(r*.84,h*.55),Vector2(r*.66,h*.24),Vector2(r*.35,h*.12),Vector2(0,h*.10)],at,Vector3.UP,34)

func counter():
 # Butcher block: staves glued up from short lengths
 for row in 13:
  var z=.0288+row*.0577
  var cuts=[-.8]
  var x=-.8+rng.randf_range(.18,.5)
  while x<.68:
   cuts.append(x)
   x+=rng.randf_range(.26,.55)
  cuts.append(.8)
  var last=-1
  for i in cuts.size()-1:
   var k=rng.randi()%7
   if k==last: k=(k+2)%7
   last=k
   board(["block_a","block_b","block_c","block_a","block_c","block_a","block_d"][k],Vector3((cuts[i]+cuts[i+1])*.5,.8785,z),Vector3(cuts[i+1]-cuts[i]-.0008,.083,.0572),.0016 if row>0 and row<12 else .003,Basis.IDENTITY,.86)
 for z in [.115,.635]: board("walnut",Vector3(0,.785,z),Vector3(1.3,.104,.054),.007)
 for x in [-.69,.69]: board("walnut",Vector3(x,.785,.375),Vector3(.054,.104,.45),.007)
 for x in [-1.,1.]:
  for z in [.108,.642]:
   var out=signf(z-.375)
   board("walnut",Vector3(x*.695,.43,z),Vector3(.126,.81,.126),.011,Basis.IDENTITY,1.4)
   for b in [[.750,.168],[.125,.176]]:
    bracket(Vector3(x*.695,b[0],z),Vector3(.146,b[1],.146),Vector3(0,0,out),"edge",.0145)
    for y in [-1.,1.]:
     for d in [-.045,.045]: rivet(Vector3(x*.768,b[0]+y*(b[1]*.5-.028),z+d),Vector3(x,0,0),.0145)
   board("edge",Vector3(x*.695,.020,z),Vector3(.168,.040,.168),.007)
 # Slatted shelf with stacked bowls
 for z in [.115,.635]: board("walnut",Vector3(0,.200,z),Vector3(1.3,.078,.054),.007)
 for i in 12: board(["walnut","plank","dusk","walnut","plank"][i%5],Vector3(-.578+i*.105+rng.randf_range(-.002,.002),.250+rng.randf_range(-.002,.002),.375),Vector3(.097,.030,.575),.006,Basis(Vector3.UP,rng.randf_range(-.008,.008)),1.3)
 for i in 4:
  for j in [4,5,5,5][i]: bowl(Vector3(-.43+i*.262+rng.randf_range(-.003,.003),.266+j*.040,.43+.02*(i%2)),[.118,.108,.104,.100][i],.098)
 # Rail on the end for tongs and ladles
 tube("iron",[Vector3(-.808,.745,.125),Vector3(-.808,.745,.625)],.0125,14)
 for z in [.125,.625]: turn("iron",[Vector2(0,-.014),Vector2(.018,-.012),Vector2(.021,0),Vector2(.018,.012),Vector2(0,.014)],Vector3(-.808,.745,z),Vector3.BACK,14)
 for z in [.215,.535]:
  board("edge",Vector3(-.722,.775,z),Vector3(.014,.105,.050),.004)
  tube("edge",[Vector3(-.722,.745,z),Vector3(-.808,.745,z)],.011,10)
  hoop("edge",Vector3(-.808,.745,z),Vector3.BACK,.0165,.0065,18,8)
  rivet(Vector3(-.729,.805,z),Vector3.LEFT,.010)
 ladle(Vector3(-.820,.752,.400),.30,0.)
 ladle(Vector3(-.820,.752,.465),.335,.35)
 tongs(Vector3(-.820,.750,.300))
 # Board, cleaver and a pinch bowl
 var by=Basis(Vector3.UP,.06)
 board("split",Vector3(-.03,.9345,.42),Vector3(.47,.029,.27),.008,by,.75)
 pose=Transform3D(Basis(Vector3.UP,.24),Vector3(-.045,.951,.42))
 plate_flat("edge",[Vector2(-.100,-.045),Vector2(.092,-.050),Vector2(.092,.030),Vector2(.080,.044),Vector2(-.104,.047)],0.,.0062)
 var rows=[]
 for s in [[.085,.022,.012],[.100,.026,.017],[.150,.028,.019],[.200,.031,.020],[.224,.027,.017],[.230,.014,.009]]:
  rows.append(range(10).map(func(i): return Vector3(s[0],.008+sin(TAU*i/10.)*s[2]*.62,-.020+cos(TAU*i/10.)*s[1]*.62)))
 skin("dusk",rows,true,true,Vector3(.16,.008,-.02))
 for x in [.118,.158,.198]: rivet(Vector3(x,.0195,-.020),Vector3.UP,.0055,"brass")
 pose=Transform3D.IDENTITY
 bowl(Vector3(.40,.920,.36),.072,.055)

# The cleaver's blade: an outline laid flat with a ground edge
func plate_flat(key,outline,y0,y1):
 var was=pose
 pose=was*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)
 plate(key,outline.map(func(q): return Vector2(q.x,-q.y)),y0,y1,.0016)
 var low=outline[-1]
 board("rivet",Vector3((outline[-1].x+outline[-2].x)*.5,-low.y+.008,y1-.0010),Vector3(.182,.017,.0030),.001)
 pose=was

func ladle(at,long,turned):
 var spin=Basis(Vector3.UP,turned)
 tube("iron",curve([at+Vector3(.028,-.018,0),at+Vector3(.026,.008,0),at+Vector3(.010,.020,0),at+Vector3(-.008,.008,0),at+Vector3(-.012,-.04,0),at+Vector3(-.010,-long*.55,0),at+Vector3(-.014,-long,0)],3),[.0045,.005,.0055,.006,.006,.006,.006,.0065,.0065,.0065,.0065,.0065,.0065,.007,.007,.0075,.008,.0085,.009],10)
 turn("iron",[Vector2(0,-.040),Vector2(.026,-.036),Vector2(.046,-.020),Vector2(.056,.002),Vector2(.058,.010),Vector2(.055,.011),Vector2(.051,.003),Vector2(.042,-.015),Vector2(.024,-.031),Vector2(0,-.035)],at+Vector3(-.014,-long-.012,0)+spin*Vector3(-.050,0,.010),spin*Vector3(-.42,1,.12),30)

func tongs(at):
 for side in [-1.,1.]:
  tube("iron",curve([at+Vector3(-.008,-.002,side*.006),at+Vector3(-.010,-.018,side*.030),at+Vector3(-.012,-.060,side*.034),at+Vector3(-.012+side*.004,-.115,side*.010),at+Vector3(-.012+side*.004,-.150,-side*.016),at+Vector3(-.012,-.260,-side*.030),at+Vector3(-.012,-.400,-side*.022)],3),[.007,.008,.009,.0095,.0095,.0095,.0095,.010,.0105,.0105,.010,.009,.0085,.008,.0075,.007,.0065,.006,.0055],10)
 turn("rivet",[Vector2(.013,-.014),Vector2(.013,.012),Vector2(.008,.016),Vector2(0,.017)],at+Vector3(-.012,-.118,0),Vector3.LEFT,14)

# ---- rack ----

func hook(at,lean=0.):
 pose=Transform3D(Basis(Vector3.UP,lean),at)
 tube("iron",curve([Vector3(0,-.004,-.022),Vector3(0,.014,-.017),Vector3(0,.022,0),Vector3(0,.012,.017),Vector3(0,-.012,.016),Vector3(0,-.036,.004),Vector3(0,-.058,.002),Vector3(0,-.076,.012),Vector3(0,-.072,.030),Vector3(0,-.056,.034)],3),.0062,9)
 pose=Transform3D.IDENTITY

func jar(at,r,h,what):
 turn("glass",[Vector2(0,0),Vector2(r*.88,0),Vector2(r*.98,.008),Vector2(r,.018),Vector2(r,h*.72),Vector2(r*.95,h*.80),Vector2(r*.76,h*.875),Vector2(r*.72,h*.90),Vector2(r*.72,h*.93),Vector2(r*.84,h*.945),Vector2(r*.86,h*.965),Vector2(r*.84,h*.985),Vector2(r*.72,h),Vector2(r*.66,h)],at,Vector3.UP,34)
 turn("cork",[Vector2(r*.62,h*.90),Vector2(r*.65,h*1.0),Vector2(r*.73,h*1.12),Vector2(r*.72,h*1.135),Vector2(r*.68,h*1.14),Vector2(0,h*1.14)],at,Vector3.UP,24)
 solid=false
 if what=="herb":
  for i in 34:
   var a=rng.randf()*TAU
   var y=.010+rng.randf()*h*.50
   var pts=[]
   var turnaround=rng.randf_range(.5,1.4)*(1. if rng.randf()<.5 else -1.)
   for k in 6: pts.append(at+Vector3(cos(a+k*turnaround)*r*rng.randf_range(.45,.90),clampf(y+k*.013*rng.randf_range(-1.2,1.6),.007,h*.70),sin(a+k*turnaround)*r*rng.randf_range(.45,.90)))
   tube("herb",curve(pts,2),rng.randf_range(.0022,.0034),5)
 else:
  var grainy=what=="spice"
  turn(what,[Vector2(0,.008),Vector2(r*.84,.008),Vector2(r*.86,.018),Vector2(r*.86,h*.56),Vector2(0,h*.58)],at,Vector3.UP,24)
  var size=.0085 if grainy else .017
  var rows=int(h*.60/(size*1.35))
  for j in rows:
   var n=int(TAU*r*.90/(size*1.45))
   for i in n:
    var a=TAU*(i+.5*(j%2)+rng.randf_range(-.2,.2))/n
    grit(what,at+Vector3(cos(a)*r*.89,.010+(j+rng.randf_range(-.15,.15))*size*1.35,sin(a)*r*.89),size*rng.randf_range(.85,1.15),grainy)
  for i in (60 if grainy else 24):
   var a=i*2.39996
   var q=r*.84*sqrt((i+.5)/(60. if grainy else 24.))
   grit(what,at+Vector3(cos(a)*q,h*.60+.012*(1.-q/r)+rng.randf()*.004,sin(a)*q),size*rng.randf_range(.9,1.3),grainy)
 solid=true

func grit(key,at,r,round_):
 if round_: turn(key,[Vector2(0,-r*.7),Vector2(r*.62,-r*.35),Vector2(r*.70,r*.1),Vector2(r*.45,r*.55),Vector2(0,r*.7)],at,Vector3(rng.randf()-.5,1,rng.randf()-.5),7)
 else: lump(key,at,Vector3.ONE*r*1.5,rng.randf()*TAU,6)

func rack():
 board("walnut",Vector3(0,1.70,.022),Vector3(1.28,.42,.044),.010,Basis.IDENTITY,1.45)
 # Packed out to the plaster behind
 board("dusk",Vector3(0,1.66,-.040),Vector3(.72,.22,.08),.004)
 board("plank",Vector3(0,1.772,.140),Vector3(1.37,.050,.240),.010,Basis.IDENTITY,1.45)
 board("walnut",Vector3(0,1.800,.249),Vector3(1.37,.038,.022),.007,Basis.IDENTITY,1.4)
 for x in [-.50,.50]:
  board("edge",Vector3(x,1.625,.052),Vector3(.078,.225,.016),.006)
  for y in [1.545,1.705]: rivet(Vector3(x,y,.060),Vector3.BACK,.0165)
  tube("iron",[Vector3(x,1.632,.055),Vector3(x,1.632,.126)],.0145,12)
  hoop("iron",Vector3(x,1.632,.126),Vector3.RIGHT,.0175,.0075,20,9)
 tube("iron",range(15).map(func(i): return Vector3(-.565+i*1.13/14.,1.632+rng.randf_range(-.0012,.0012),.126)),range(15).map(func(i): return .0145+rng.randf_range(-.0008,.0008)),14)
 for x in [-.572,.572]: turn("iron",[Vector2(0,-.017),Vector2(.020,-.015),Vector2(.0235,0),Vector2(.020,.015),Vector2(0,.017)],Vector3(x,1.632,.126),Vector3.RIGHT,16)
 jar(Vector3(-.225,1.797,.128),.074,.215,"amber")
 jar(Vector3(.040,1.797,.124),.068,.200,"spice")
 jar(Vector3(.285,1.797,.128),.066,.190,"herb")
 hook(Vector3(-.255,1.632,.126),.2)
 hook(Vector3(.170,1.632,.126),-.15)
 hook(Vector3(.425,1.632,.126),.1)
 bell(Vector3(-.255,1.243,.135),.1215)
 # Two nested pans on one hook
 skillet(Vector3(.170,1.208,.098),Vector3(0,.04,1).normalized(),.148,Vector3(0,1,-.04).normalized())
 skillet(Vector3(.186,1.222,.140),Vector3(0,.05,1).normalized(),.128,Vector3(-.06,1,-.05).normalized())
 spoon(Vector3(.425,0,.146))

# Carved from one piece, so the grain runs from the end of the handle right through the bowl
func spoon(at):
 var rows=[]
 var top=1.568
 var neck=1.306
 var tip=1.150
 var ys=[top,top-.0015,top-.005,top-.011]
 for i in range(1,9): ys.append(lerpf(top-.011,neck,i/8.))
 for i in range(1,23): ys.append(lerpf(neck,tip,(1.-cos(PI*i/22.))*.5*.35+.65*i/22.))
 for y in ys:
  var bowl=clampf((neck+.030-y)/(neck+.030-tip),0.,1.)
  var into=smoothstep(.0,.42,bowl)
  # Half width: a broad end, a narrow neck, then an egg
  var stem=lerpf(.0200,.0132,smoothstep(0.,1.,clampf((top-y)/(top-neck-.045),0.,1.)))
  stem*=sqrt(clampf(1.-pow(1.-clampf((top-y)/.011,0.,1.),2.),.06,1.))
  var egg=.0470*sqrt(maxf(0.,1.-pow(absf(bowl-.61)/(.39 if bowl>.61 else .53),2.15)))
  var w=maxf(maxf(stem*(1.-into),egg) if bowl>.02 else stem,.0022)
  if bowl>.02 and bowl<.45: w=maxf(w,lerpf(.0132,egg,smoothstep(.04,.40,bowl)))
  var thick=lerpf(.0082,.0065,smoothstep(top,neck,y))*minf(1.,w/.010)
  var belly=lerpf(thick,.0280*sqrt(maxf(0.,1.-pow((bowl-.60)/.62,2.))),into)*minf(1.,w/.016)
  var dish=.0290*smoothstep(.17,.44,bowl)*smoothstep(.985,.80,bowl)
  var lip=lerpf(thick,.0048,into)*minf(1.,w/.010)
  var ring=[]
  for i in 14: # round the back
   var a=PI*i/13.
   ring.append(at+Vector3(cos(a)*w,y,-sin(a)*belly))
  for i in range(1,18): # and across the front
   var u=-cos(PI*i/18.)
   var hollow=dish*(1.-.42*u*u/.72-.58*smoothstep(.56,.88,absf(u)))*(1. if absf(u)<.88 else 0.)
   ring.append(at+Vector3(u*w,y,lip*pow(1.-u*u,.5 if into<.5 else .22)-hollow))
  rows.append(ring)
 skin("spoon",rows,true,true,at+Vector3(0,1.25,-.006),func(p): return Vector2(p.x+p.z*.55,-p.y))
 for z in [-1.,1.]: turn("ink",[Vector2(.0078,.0),Vector2(0,.0004)],at+Vector3(0,1.549,z*.0084),Vector3.BACK*z,18)
