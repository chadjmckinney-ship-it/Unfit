extends "res://capwood_mesh.gd"
# The trunk and the rib cage run down local +Z. End-on sight lines are
# deliberately open. Only sap, small shelf fungi and foliage are non-solid.
const BONE=6
const CUT=7
const VENT=8
const VEIN=10

func bones():
 start(false,false,1)
 for i in 8:
  var z=-3.+i*1.76
  var h=7.9-.105*pow(i-2.,2.)
  var r=4.76-.091*pow(i-2.,2.)
  var joint=Vector3(.26*sin(i*.7),h,z)
  var prev=Vector3(.26*sin((i-1)*.7),7.9-.105*pow(i-3.,2.),z-1.76)
  if i==0: prev=Vector3(0,4.,-5.6)
  var d=joint-prev
  limb([prev-d*.14,prev,prev+d*.23,joint-d*.32,joint,joint+d*.09],
   [.01,.78,.69,.56,.81,.03],14,BONE,true)
  limb([joint-Vector3.UP*.24,joint+Vector3.UP*.43,joint+Vector3(0,1.18+.13*cos(i),.38),joint+Vector3(0,1.44,.63)],
   [.5,.39,.22,.014],10,BONE,true)
  for s in [-1.,1.]:
   var drift=sin(i*13.7+s)*.24
   var side=Vector3(s,0,0)
   var path=[joint,joint+side*.9+Vector3.DOWN*.15,
    Vector3(s*r*.59,h*.87,z+drift),Vector3(s*r*.88,h*.62,z+drift+.23),
    Vector3(s*r,h*.31,z+.14),Vector3(s*r*.96,h*.12,z-.09),Vector3(s*r*.89,-1.64,z-.27)]
   var widths=[.63,.49,.37,.315,.34,.43,.28]
   if (s<0 and i in [1,2,5]) or (s>0 and i==6):
    # A snapped rib leaves a stump and a splintered end above the gap.
    var stub=path[4]+side*.15
    limb([path[6],path[5],stub,stub+Vector3(.18*s,.38,0)],[.25,.47,.34,.012],10,BONE,true)
    path.resize(3)
    widths.resize(3)
    path.append(path[2]+Vector3(.33*s,-.24,.1))
    widths.append(.008)
   limb(path,widths,12,BONE,true)
 return finish()

func fallen():
 start(false,false,0)
 # Two ragged nested arches meet on splintered lips.
 var n=68
 var profile=[[-5.65,1.71],[-5.89,1.94],[-5.62,2.43],[-5.24,2.49],[-3.6,2.42],[-1.,2.29],[1.,2.43],[2.8,2.66],[3.,2.42],[2.92,1.76],[1.,1.74],[-1.,1.69],[-3.6,1.76],[-5.65,1.71]]
 for k in profile.size():
  # The wood and broken end grain have separate UV islands. Never
  # interpolate a tissue ID across the triangles at the cut.
  var strip=[]
  for j in n+1:
   var u=float(j)/n
   var a=lerpf(-.88,PI+.88,u)
   var z=profile[k][0]
   var split=sin(a*9.)*.53+sin(a*36.)*.36+sin(a*61.)*.29
   z+=(split-.43)*smoothstep(3.6,5.6,-z)+(.52*cos(a*21.)-1.)*smoothstep(1.,3.,z)
   if z>0.: z+=smoothstep(0.,2.,z)*(3.34+1.2*sin(a))
   var r=profile[k][1]*(1.+.042*sin(a*17.+z*.28)+.048*cos(a*6.+z*.21))
   var pt=Vector3(cos(a)*r+.12*sin(z),.87+1.14*sin(a)*r,z)
   strip.append(pt)
  for face in [k-1,k]:
   if face<0 or face>=profile.size()-1: continue
   if face==k: ring(n)
   for j in n+1:
    vertex(strip[j],float(j)/n,strip[j].z,CUT if face in [0,1,2,8,9] else WOOD,.39 if face>=10 else .97)
 # Tilt the pleated disc onto its side. Give the lip a rolled, torn edge.
 var disc=[[.161,.266],[.161,-.16],[.36,-.03],[.6,.016],[.83,.032],[.954,.004],[.99,-.022],[1.,.023],[.985,.079],[.91,.14],[.72,.21],[.39,.26],[.161,.266]]
 n=192
 for k in disc.size():
  var t=disc[k][0]
  # A split in the gills lines up with the hollow trunk. Carry the
  # opening through both faces of the disc including the rolled inner rim.
  if k+1<disc.size(): ring(n)
  for j in n+1:
   var a=TAU*j/n
   var edge=rim(t,a,2.13)
   var z=disc[k][1]+edge.y*.68+.008*sin(71.*a+4.*t)
   var hole=1.-smoothstep(.161,.49,t)
   var p=Vector3(edge.x*7.9,2.37+edge.z*6.4,5.14+z*6.6+edge.z*.41)
   p.y-=hole*(1.35-1.29*sin(a))
   p.x+=hole*.27*cos(a)
   vertex(p,float(j)/n,t,GILL if k<6 else SHELL,.85+.18*t)
 return finish()

func shards():
 start(false,false,1)
 for j in 45:
  var a=PI*j/44.
  var z=-6.12+sin(a*9.)*.53+sin(a*36.)*.36+sin(a*61.)*.29
  var p=Vector3(cos(a)*2.16,.87+sin(a)*2.38,z)
  var d=Vector3(cos(a)*.18,sin(a)*.14,-.75-.38*cos(j*4.23))
  limb([p-d*.83,p,p+d*.23,p+d*.72],[.136,.17,.11,.003],6,CUT)
 return finish()

func trumpets():
 start(false,false,0)
 for i in 6:
  var d=radial(i*2.4)
  var r=[.47,.22,.24,.29,.16,.18][i]
  var p=d*(.03 if i==0 else .54)
  var h=r*2.3
  var profile=[[-.2,.16],[.03,.17],[.32,.13],[.62,.21],[.83,.49],[.96,.86],[1.,1.],[1.03,.99],[1.,.91],[.90,.58],[.71,.21],[.45,.04]]
  for k in profile.size():
   if k+1<profile.size(): ring(32)
   for j in 33:
    var u=j/32.
    var a=u*TAU
    var t=profile[k][0]
    var size=profile[k][1]
    var q=p*(.43+.62*t)+radial(a)*size*r*(1.+.055*sin(10.*a)+.12*cos(3.*a+i))
    q.y=h*(t+size*(.038*sin(a*7.+.81*i)+.12*cos(a+i)))
    vertex(q,u,k/11.,12,.97)
 return finish()

func puffball():
 start(false,false,0)
 var profile=[[-.31,.16],[.02,.64],[.28,.89],[.71,.92],[1.,.79],[1.21,.57],[1.31,.31],[1.48,.22],[1.55,.24],[1.54,.167],[1.34,.12],[.96,.001]]
 for k in profile.size():
  if k+1<profile.size(): ring(64)
  for j in 65:
   var a=TAU*j/64.
   var y=profile[k][0]
   var ridge=cos(a*12.+y*.91)
   var p=radial(a)*profile[k][1]*(1.+.087*ridge+.049*sin(a*3.))
   p.y=y+.05*sin(a*5.)*y
   p.x+=.097*y*y
   vertex(p,float(j)/64.,y,VENT,.73+.27*ridge)
 return finish()

func shelves():
 start(false,false,0)
 for i in 22:
  var s=1. if i%2 else -1.
  var t=i/2
  var size=.24+.29*absf(sin(i*2.31))
  var p=Vector3(s*(2.18+.12*sin(t*2.)),1.35+t*.044,-5.+sin(t*.7)*.84)
  fan(p,size,t*.61,SHELL)
 return finish()

func threads(height):
 start(false,false,0)
 for i in 10:
  var path=[]
  var radii=[]
  for j in 25:
   var p=radial(i*2.4+.11*sin(i+j*.5))*(.36+j*.32)
   p.y=height.call(p)+.037
   path.append(p)
   radii.append(.024*(1.-j/26.))
   if j%4==2:
    var shoot=[p]
    for k in range(1,6):
     var b=p+radial(i*2.4+k*.11+(1. if j%8==2 else -1.))*k*.27
     b.y=height.call(b)+.043
     shoot.append(b)
    limb(shoot,[.016,.013,.01,.008,.004,.001],3,VEIN)
  limb(path,radii,4,VEIN)
 return finish()
