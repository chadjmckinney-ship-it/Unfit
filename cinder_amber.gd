extends "res://capwood_mesh.gd"
# Site-local resin only. Ordinary tree sap still uses the canopy material.
const POOL=0
const STREAM=1
const NUGGET=2
const DROP=3
const PERIOD=2.35
# A stream left of the entrance and a slow drip on the right. The same
# anchor coordinates drive the lip, impact rings and falling bead.
const FEEDS=[Vector3(-.91,2.96,-6.72),Vector3(.61,3.09,-6.36)]
const CENTER=Vector3(0,0,-7.)

static func radius(a):
 return 2.28+.25*sin(3.*a)+.14*cos(7.*a)+.13*sin(11.*a)

func pool(height):
 start(false,false,0)
 # A rounded raised meniscus rolls under the ground at the shoreline.
 var profile=[[.001,.061],[.11,.061],[.21,.059],[.31,.059],[.41,.056],
  [.52,.056],[.64,.054],[.76,.051],[.86,.044],[.94,.031],[.972,.029],
  [.989,.026],[.998,.015],[1.,.006],[1.,-.07]]
 for k in profile.size():
  var t=profile[k][0]
  if k+1<profile.size(): ring(112)
  for i in 113:
   var a=TAU*i/112.
   var p=radial(a)*radius(a)*t
   p.y=height.call(p)+profile[k][1]
   vertex(p,float(i)/112.,t,POOL,1.)
 return finish()

# A vertical sweep, using height and radius pairs in metres. A little
# asymmetry gives the slow strings a different silhouette at each end.
func pour(at,profile,width,phase_shift,tag=STREAM,travel=0.):
 for k in profile.size():
  var row=profile[k]
  if k+1<profile.size(): ring(16)
  for j in 17:
   var a=TAU*j/16.
   var p=at+Vector3.UP*row[0]
   var r=row[1]*width
   p+=radial(a)*r*(1.+.068*cos(3.*a+row[0]*2.+phase_shift))
   p.x+=r*.13*sin(phase_shift+row[0]*4.)
   p.z+=r*.25
   vertex(p,j/16.,travel if tag==DROP else row[0],tag,.82+.15*cos(phase_shift))

func drops(height):
 start(false,false,0)
 for i in FEEDS.size():
  var p=FEEDS[i]
  var ground=height.call(p)+.054
  var fall=p.y-ground
  # The vein follows the splinter from inside the trunk to its tip.
  limb([p+Vector3(0,.48,1.2),p+Vector3(.03,.3,.45),p+Vector3(0,.18,.09),p],
   [.11,.17,.146,.097],12,STREAM,true)
  if i==0:
   pour(p,[[.23,.097],[.08,.151],[-.08,.094],[-.21,.064],[-.5,.039],
    [-fall*.43,.042],[-fall*.74,.033],[-fall+.16,.046],[-fall+.067,.082],
    [-fall+.012,.144],[-fall-.045,.26]],1.,1.3)
  else:
   pour(p,[[.21,.09],[.06,.119],[-.05,.091],[-.23,.04],[-.34,.024],[-.42,.008]],1.,.6)
   pour(p+Vector3.DOWN*.38,[[.043,.006],[.008,.016],[-.086,.053],[-.126,.06],
    [-.156,.048],[-.179,.022],[-.184,.001]],1.,2.,DROP,fall-.38)
 # Small pendant droplets, clustered where the bark splits.
 for i in [9,11,12,15,16,17,21,22,23,24,26,30,31,33]:
  var a=PI*i/44.
  var z=-6.12+sin(a*9.)*.53+sin(a*36.)*.36+sin(a*61.)*.29
  var p=Vector3(cos(a)*2.16,.87+sin(a)*2.38,z)
  var size=.46+.41*(1.+sin(i*2.16))
  var h=.19+.63*pow(absf(sin(i*1.64)),4.)
  limb([p+Vector3.BACK*.62,p,p+Vector3.DOWN*.12],[.03,.108*size,.052*size],10,STREAM)
  pour(p,[[.096,.092],[0.,.105],[-h*.28,.043],[-h*.67,.022],[-h*.84,.047],
   [-h,.061],[-h-.038,.055],[-h-.065,.032],[-h-.076,.002]],size,i)
 return finish()

func nuggets():
 start(false,false,0)
 # Rounded inclusions with flat broken faces where the crust came away.
 for i in 8:
  var direction=radial(i*2.4)
  var p=direction*(.12 if i<2 else .32)
  var r=[.37,.25,.17,.126,.112,.144,.09,.07][i]
  var axis=Basis(Vector3.UP,i*2.74)*Basis(Vector3.RIGHT,.19+.39*sin(i*4.))
  var profile=[[-.54,.28],[-.17,.93],[.21,1.],[.64,.82],[1.03,.49],[1.19,.18],[1.2,.001]]
  for k in profile.size():
   if k+1<profile.size(): ring(9)
   for j in 10:
    var a=TAU*j/9.
    var v=radial(a)*profile[k][1]*(1.+.21*sin(a*3.+i+.48*k))
    v.z*=.79
    v.y=profile[k][0]+.12*cos(a*2.+i)*profile[k][1]
    vertex(p+axis*v*r,j/9.,k/6.,NUGGET,.72+.23*sin(i*1.6))
 return finish()
