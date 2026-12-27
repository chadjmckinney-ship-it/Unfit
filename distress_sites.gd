extends RefCounted
# Independent of ordinary POIs. Each streamed tile owns its visuals and
# exact static mesh collider. Position is in unshifted world metres.
const Bodd=preload("res://bodd.gd")
const Collision=preload("res://surface_collision.gd")
const DARK="233039"
const IRON="42505a"
const BONE="dbb88a"
const AMBER="ff9b34"
const SHELL="b9b7a6"

static func build(wild,data,at,rec):
 var w=wild.w
 var p=rec.p-at
 var foot=Vector3(p.x,wild.altitude(rec.p),p.y)
 var root=w.group(data.node,foot)
 root.name="KeeperDen" if rec.keeper else "SurvivorShelter"
 var body=StaticBody3D.new()
 root.add_child(body)
 var breakwater=not rec.keeper and rec.region==1
 if breakwater:
  preload("res://breakwater.gd").build(w,root,body,data.blocks,p)
 elif not rec.keeper:
  shelter(w,root,rec.region)
  data.blocks.append(Vector3(p.x,1.95,p.y))
 else:
  match rec.region:
   1: mother(w,root)
   2: stormback(w,root)
   3: undertow(w,root)
   4: warden(w,root)
  data.blocks.append(Vector3(p.x,3.7,p.y))
 if not breakwater: Collision.attach(body,Collision.from_model(root))
 data.encounter=root
 # Attach after collecting static faces so the rest pose never blocks movement.
 if breakwater:
  var cook=Bodd.new()
  root.add_child(cook)
  var offset=Bodd.OFFSET
  cook.position=Vector3(offset.x,wild.altitude(rec.p+offset)-foot.y,offset.y)
  data.bodd=cook
  # Soft spill from the hatch keeps his face readable under the canopy.
  w.lamp(root,Vector3(.82,2.05,3.85),"ffedce",1.3,2.4)
  data.blocks.append(Vector3(p.x+offset.x,Bodd.RADIUS,p.y+offset.y))

static func shelter(w,n,r):
 var trim=["","b84b28","477ea1","2d8886","8a6eaa"][r]
 # Pressure vessel, segmented armour, sealed hatch and recessed viewport.
 w.taper(n,Vector3.UP*.31,1.89,2.08,.84,DARK,0.,12)
 w.taper(n,Vector3.UP*1.54,1.6,1.84,2.16,IRON,0.,12)
 w.taper(n,Vector3.UP*2.83,1.07,1.77,.63,SHELL,0.,12)
 for i in 12:
  var rib=w.group(n,Vector3.ZERO)
  rib.rotation.y=i*TAU/12.
  w.rod(rib,Vector3(.48,.4,1.79),Vector3(.42,2.6,1.54),.076,DARK)
  if i==0: continue
  var panel=w.box(rib,Vector3(0,1.65,1.68),Vector3(.84,1.8,.12),trim if i%3 else SHELL)
  panel.rotation.x=-.105
  w.box(rib,Vector3(0,2.26,1.65),Vector3(.61,.10,.055),AMBER if i%3==0 else DARK,1.9 if i%3==0 else 0.)
  for j in 4: w.box(rib,Vector3(0,.94+j*.095,1.81),Vector3(.57,.042,.035),DARK)
 for h in [.62,.75,2.56,2.66,3.14]:
  var radius=1.93 if h<1. else (1.79 if h<3. else 1.1)
  w.taper(n,Vector3.UP*h,radius,radius,.09,trim if h==.75 else DARK,0.,12)
 w.box(n,Vector3(0,1.56,1.77),Vector3(.97,1.91,.25),DARK)
 w.box(n,Vector3(0,1.56,1.92),Vector3(.83,1.7,.07),SHELL)
 w.box(n,Vector3(0,1.9,1.97),Vector3(.73,.59,.09),IRON)
 w.box(n,Vector3(0,1.9,2.02),Vector3(.62,.47,.045),"154154",.65)
 for i in 5:
  w.box(n,Vector3(-.19+i*.096,1.13,1.982),Vector3(.043,.07+.19*absf(sin(i)),.04),"89ffea",1.8)
 for side in [-1.,1.]:
  w.rod(n,Vector3(side*1.1,.9,.86),Vector3(side*1.95,.1,1.22),.12,IRON)
  w.box(n,Vector3(side*1.95,.05,1.22),Vector3(.56,.18,.47),DARK)
  w.taper(n,Vector3(side*1.51,1.33,1.04),.23,.23,1.66,DARK,0.,12)
  for h in [.7,1.3,1.9]: w.taper(n,Vector3(side*1.51,h,1.04),.27,.27,.09,SHELL,0.,12)
  w.rod(n,Vector3(side*1.51,2.17,1.04),Vector3(side*.72,2.7,.62),.06,IRON)
 w.box(n,Vector3(0,.19,2.11),Vector3(1.35,.38,.86),IRON)
 w.box(n,Vector3(0,.4,2.01),Vector3(1.24,.11,.68),DARK)
 w.box(n,Vector3(0,2.54,1.88),Vector3(.74,.09,.1),AMBER,3.)
 w.lamp(n,Vector3(0,2.42,2.37),AMBER,2.3,5.)
 w.taper(n,Vector3.UP*3.37,.4,.61,.5,IRON)
 for i in 3:
  w.taper(n,Vector3.UP*(4.7+2.25*i),.095-i*.021,.12-i*.021,2.31,DARK)
  w.taper(n,Vector3.UP*(5.62+2.25*i),.164,.164,.29,AMBER,3.)
  w.rod(n,Vector3(-.97+i*.2,5.3+2.25*i,0),Vector3(.97-i*.2,5.3+2.25*i,0),.045,SHELL)
 w.orb(n,Vector3.UP*10.4,Vector3.ONE*.46,AMBER,4.)
 w.lamp(n,Vector3.UP*10.52,AMBER,3.,6.)

static func mother(w,n):
 # Resting colony cradled in its root legs, with three mature fruiting bodies.
 var bark="543039"
 var gill="ff9762"
 w.orb(n,Vector3(0,2.6,0),Vector3(6.,5.6,5.3),bark)
 for i in 10:
  var leg=w.group(n,Vector3.ZERO)
  leg.rotation.y=TAU*i/10.
  var knee=Vector3(.52,3.7+.55*sin(i*3.),3.28)
  var toe=Vector3(-.37,-.18,4.55+.5*cos(i*5.))
  w.rod(leg,Vector3(0,2.1,1.3),knee,.52,bark)
  w.rod(leg,knee,toe,.32,"84443b")
  w.orb(leg,knee,Vector3(1.34,1.76,1.29),"ad5140")
  for j in 3:
   w.orb(leg,knee+Vector3(-.27+.28*j,.32+.21*sin(j),.56),Vector3(.18,.3,.18),gill,1.1)
 for side in [-1.,1.]:
  for j in 3:
   var pos=Vector3(side*(.46+.53*j),2.45+.23*j,2.45-.16*j)
   w.orb(n,pos,Vector3(.64,.59,.53),"301e33")
   w.orb(n,pos+Vector3(0,0,.2),Vector3(.44,.14,.17),"ffbc51",2.5)
 for i in 3:
  var crown=w.group(n,[Vector3(0,3.,-1.3),Vector3(-2.,2.8,1.),Vector3(2.2,2.7,.45)][i])
  crown.rotation.z=[.06,.39,-.29][i]
  crown.scale=Vector3.ONE*[1.3,.74,.89][i]
  w.taper(crown,Vector3.UP*2.42,.72,1.,5.1,"98514a",0.,14)
  w.orb(crown,Vector3.UP*4.74,Vector3(6.9,1.1,6.9),"af4936",.35)
  for j in 26:
   var ray=w.group(crown,Vector3.ZERO)
   ray.rotation.y=TAU*j/26.
   w.rod(ray,Vector3(0,4.06,.58),Vector3(0,4.64,3.47),.063,gill,1.45)
   w.orb(ray,Vector3(0,4.93,3.25),Vector3(.97,.6+.17*sin(j*3.),1.06),BONE)
   if j%3==0: w.orb(ray,Vector3(0,5.61,2.41),Vector3(.55,.34,.63),"fff0ba")
  w.orb(crown,Vector3.UP*5.02,Vector3(7.21,1.61,7.21),"e1b385")
  w.orb(crown,Vector3.UP*5.49,Vector3(4.87,1.19,4.87),"f1d2a7")
  w.lamp(crown,Vector3(0,3.36,1.8),gill,2.,6.)

static func stormback(w,n):
 w.orb(n,Vector3(0,1.96,0),Vector3(5.6,4.1,8.1),"453042")
 for j in 6:
  var z=-3.5+j*1.12
  var y=2.4+sin(PI*j/6.)
  w.orb(n,Vector3(0,y,z),Vector3(5.47,1.65,2.36),"784544" if j%2 else "9b6245")
  for side in [-1.,1.]:
   var blade=w.group(n,Vector3(side*1.23,y,z))
   blade.rotation.z=-side*(.23+.09*j)
   blade.rotation.x=-.46
   var size=3.3+sin(PI*j/6.)*3.5
   w.taper(blade,Vector3.UP*size*.5,.025,.78,size,"d68125",.38,5)
   w.rod(blade,Vector3(0,.7,.61),Vector3.UP*size,.067,"ffe886",2.2)
 for side in [-1.,1.]:
  for z in [-2.,2.]:
   w.orb(n,Vector3(side*2.2,1.25,z),Vector3(2.3,3.,2.),"59323c")
   for i in 3: w.taper(n,Vector3(side*(1.61+.54*i),.21,z+.6),.14,.34,.75,BONE)
  w.orb(n,Vector3(side*1.32,2.,3.74),Vector3(.55,.24,.61),"ffbf3f",2.8)
 w.orb(n,Vector3(0,1.67,3.98),Vector3(3.05,1.92,2.07),"58373d")
 for i in 9: w.orb(n,Vector3(0,.68,-3.5-i*.61),Vector3.ONE*(1.9-.15*i),"85443d")

static func undertow(w,n):
 w.orb(n,Vector3(0,1.82,0),Vector3(6.3,4.1,5.9),"173c52")
 w.orb(n,Vector3(0,2.66,-.34),Vector3(6.64,3.13,5.7),"246769")
 for i in 8:
  var arm=w.group(n,Vector3.ZERO)
  arm.rotation.y=TAU*i/8.
  var prev=Vector3(0,1.6,1.6)
  for j in 7:
   var p=Vector3(1.56*sin(j*.68),.37+.83*exp(-j*.84),2.3+j*.73)
   w.rod(arm,prev,p,.71-j*.083,"256479")
   w.orb(arm,p,Vector3.ONE*(1.5-.17*j),"337b81")
   w.orb(arm,p+Vector3.UP*(.72-.09*j),Vector3.ONE*.24,"6afbd6",1.4)
   prev=p
 for side in [-1.,1.]:
  w.orb(n,Vector3(side*1.5,2.3,2.45),Vector3(1.,.63,.68),"5effd3",2.2)
  var a=Vector3(side*5.,-.5,-2.)
  for j in range(1,7 if side<0 else 8):
   var t=j*.18
   var b=Vector3(side*5.*cos(t),8.5*sin(t),-2.)
   w.rod(n,a,b,1.-j*.07,"b65951")
   w.orb(n,b,Vector3.ONE*(2.1-j*.14),"dc7258")
   var c=b+Vector3(side*1.4,.98,.54)
   w.rod(n,b,c,.27,"cc6656")
   w.rod(n,c,c+Vector3(-.3,1.35,.47),.18,"ffab76")
   a=b

static func warden(w,n):
 w.taper(n,Vector3.UP*1.7,3.4,4.4,4.,DARK,0.,6)
 for i in 6:
  var fin=w.group(n,Vector3.ZERO)
  fin.rotation.y=i*TAU/6.
  var high=18. if i in [1,4] else 10.
  var plate=w.box(fin,Vector3(0,high*.5,2.61),Vector3(1.66,high,1.25),"151b31")
  plate.rotation.x=.15
  w.rod(fin,Vector3(0,.5,3.38),Vector3(0,high-.14,3.21+high*.15),.092,"82f2ff",2.8)
  for j in 4: w.box(fin,Vector3(0,2.4+j*.6,3.72),Vector3(1.88,.15,.46),IRON)
 for i in 4:
  var ring=TorusMesh.new()
  ring.inner_radius=2.96+i*.28
  ring.outer_radius=3.18+i*.28
  ring.rings=24
  ring.ring_segments=8
  w.part(n,ring,Vector3.UP*(5.+i*1.21),Vector3.ONE,"74bde9",1.6)
 w.orb(n,Vector3.UP*11.,Vector3.ONE*3.6,"55d5ed",2.4)
 w.lamp(n,Vector3.UP*11.,"63d4ff",4.,8.)
