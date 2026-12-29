extends RefCounted

# Local metres. UV2 packs the tissue type and species, UV follows the
# length of the fibres. All stands share a small set of indexed meshes.
const WOOD=0
const GILL=1
const SHELL=2
const BEAD=3
const CUP=4
const LEATHER=5
var st
var cursor:int
var wet:bool
var far:bool
var phase:float
# While a hanging strand is being drawn: how high it is tied, and which one it is. The wind moves it from there down
var tied=null

func start(garden:bool,distant:bool,variant:int):
 wet=garden
 far=distant
 phase=variant*2.31+.71
 cursor=0
 tied=null
 st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)

func ring(n:int):
 for j in n:
  var a=cursor+j
  var b=a+n+1
  for k in [a,a+1,b,b,a+1,b+1]: st.add_index(k)

func vertex(p:Vector3,u:float,v:float,tag:int,shade:float):
 st.set_uv(Vector2(u,v))
 st.set_uv2(Vector2(tag+(.25 if tied else 0.),float(wet)))
 st.set_color(Color(shade,clampf((tied.x-p.y)/8.,0.,1.),tied.y) if tied else Color(shade,shade,shade))
 st.add_vertex(p)
 cursor+=1

func finish():
 st.generate_normals()
 return st.commit()

func radial(a:float)->Vector3:
 return Vector3(cos(a),0.,sin(a))

func limb(points:Array,widths:Array,n:int,kind=WOOD,curve=false):
 if not far and (curve or (n>=9 and kind==WOOD)):
  var spine=[]
  var sizes=[]
  for i in points.size()-1:
   for t in [0.,.5]:
    spine.append(points[i].cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(points.size()-1,i+2)],t))
    sizes.append(lerpf(widths[i],widths[i+1],t))
  points=spine+[points[-1]]
  widths=sizes+[widths[-1]]
 var side=Vector3.RIGHT
 var length=0.
 for i in points.size():
  var axis=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
  if absf(axis.dot(side))>.98: side=Vector3.BACK
  side=side.slide(axis).normalized()
  var along=side.cross(axis)
  if i>0: length+=points[i].distance_to(points[i-1])
  if i<points.size()-1: ring(n)
  for j in n+1:
   var u=float(j)/n
   var a=u*TAU+.09*length
   var ridge=sin(a*7.+length*.31+phase)+.48*cos(a*3.-length*.37)
   var r=widths[i]*(1.+.127*ridge if kind==WOOD else 1.)
   var p=points[i]+(cos(a)*side+sin(a)*along)*r
   vertex(p,u,length,kind,.74+.16*ridge if kind==WOOD else 1.)

func rim(t:float,a:float,seed:float)->Vector3:
 var wave=sin(a*3.+seed)+.41*cos(a*7.+seed)+.27*sin(a*13.-t*3.)
 var r=t*(1.+wave*.098+.043*sin(a*2.+seed))
 var curl=.106*wave+.076*sin(a*2.+phase)+.016*sin(a*31.+t*3.)
 return radial(a)*r+Vector3.UP*t*(.084*sin(a+seed)+t*curl)

func fan(p:Vector3,r:float,seed:float,kind=GILL):
 var cup=kind==CUP
 var n=(16 if far else 88) if kind==GILL else (24 if cup else 14)
 var profile=[[.012,-.39],[.157,-.18],[.32,-.042],[.62,.052],[.91,.036],[.989,.011],[1.012,.034],[.982,.081],[.91,.119],[.68,.181],[.4,.232],[.16,.259],[.002,.274]]
 if far: profile=[[.018,-.28],[.47,.018],[1.,.026],[.81,.151],[.001,.26]]
 if cup: profile=[[.046,-1.51],[.12,-.81],[.39,-.33],[.8,-.07],[1.,.12],[.98,.14],[.63,-.1],[.18,-.65],[.01,-.88]]
 for k in profile.size():
  var t=profile[k][0]
  var underside=k<=(1 if far else 4)
  var tag=SHELL if kind==GILL and not underside else kind
  if k<profile.size()-1: ring(n)
  for j in n+1:
   var a=TAU*j/n
   var q=rim(t,a,seed)
   q.y+=profile[k][1]
   if wet and not cup: q.y+=.205*t*t-.13*t
   if cup: q.y+=.18*t*sin(a+seed)
   if kind in [SHELL,LEATHER]: q.y*=.56
   vertex(p+q*r,float(j)/n,t,tag,.64+.28*t+.07*sin(3.*a+seed))
 if far or kind!=GILL: return
 for i in (11 if wet else 6):
  var a=i*2.4+seed
  var reach=.62+.16*sin(i*7.+seed)
  var at=p+(rim(reach,a,seed)+Vector3.UP*(.04+(.205*reach*reach-.13*reach if wet else 0.)))*r
  var length=minf(p.y-2.,r*(.32+.37*(.5+.5*sin(i*8.1+seed)))*(1.33 if wet else 1.))
  var end=at-Vector3.UP*length+radial(a)*.24
  tied=Vector2(at.y,fposmod(a*.37,1.))
  limb([at+Vector3.UP*.31,at.lerp(end,.56)+radial(a)*.15,end],[.027,.019,.012],4)
  for k in (4 if wet else 2):
   var drop=end+Vector3.UP*(k*.51)
   var size=.091+.035*cos(k+a)
   limb([drop-Vector3.UP*size,drop-Vector3.UP*size*.53,drop,drop+Vector3.UP*size*1.7],[.01,.78*size,size,.012],7,BEAD)
  tied=null

func tree(garden:bool,distant:bool,variant:int,trunk_only=false):
 start(garden,distant,variant)
 var lean=radial(phase)
 var top=Vector3.UP*(10. if wet else 13.)+lean*(2.73 if wet else 1.76)
 var waist=Vector3.UP*4.5-lean*.41
 var bend=top*.58-lean*1.09
 var path=[Vector3.DOWN*2.,Vector3.ZERO,Vector3.UP*1.3-lean*.16,waist,bend,top*.8,top,top+Vector3.UP*.71]
 var widths=[2.1,1.63,1.34,1.05,1.,1.07,1.44,1.89]
 limb(path,widths,12 if trunk_only else (9 if far else 32))
 if trunk_only: return finish()
 if not far:
  for i in 7:
   var d=radial(i*TAU/7.+phase)
   var side=d.cross(Vector3.UP)
   var foot=d*(3.81+.68*sin(i*8.+phase))
   limb([waist*.83,d*.8+Vector3.UP*2.,d*1.49+Vector3.UP*.83,foot*.69+side*.24+Vector3.UP*.26,foot,foot*1.25-Vector3.UP*.97],[.35,.65,.56,.34,.19,.043],9)
   limb([foot*.55,foot*.71+side*.64,foot*.92+side*.93-Vector3.UP*.46],[.21,.115,.021],6)
  for i in 6:
   var strand=[]
   for j in path.size():
    strand.append(path[j]+radial(phase+i*1.047+j*.31)*widths[j]*.95)
   limb(strand,[.32,.34,.28,.19,.14,.16,.21,.06],6)
 fan(top,9.6 if wet else 10.4,phase)
 if wet or variant==1:
  for i in (2 if wet else 1):
   var d=radial(phase+2.81*i+1.)
   var end=d*(5.6+i)+Vector3.UP*(7.+i*1.27)
   limb([waist*.72,waist+d*1.35,end*.72+Vector3.UP*.21,end,end+Vector3.UP*.44],[.81,.82,.61,.82,1.31],6 if far else 14)
   fan(end,4.7+i*.6,phase+2.1+i)
 return finish()

func cluster(id:String):
 start(id!="hardcap",false,1)
 match id:
  "resin":
   for i in 6:
    var d=radial(i*2.4)*.18
    var h=.37+.29*(1.+sin(i*2.1))
    limb([d-Vector3.UP*.15,d+Vector3.UP*.21,d*.6+Vector3.UP*h*.82,d*.51+Vector3.UP*h],[.09,.18,.105,.008],9,BEAD)
  "hardcap":
   for i in 5:
    var d=radial(i*2.4)*.31
    var p=d+Vector3.UP*(.44+.16*sin(i*4.))
    limb([d-Vector3.UP*.14,p],[.065,.12],8)
    fan(p,.31+.068*sin(i*4.),i,SHELL)
  "spore_leather":
   for i in 7:
    var d=radial(i*2.4)*.31
    var p=d+Vector3.UP*(.24+.062*i)
    limb([d*.4-Vector3.UP*.13,p],[.052,.074],6)
    fan(p,.39+.04*sin(i*3.),i,LEATHER)
  "cup":
   for i in 6:
    var r=.29+.087*sin(i*1.4)
    var d=radial(i*2.4)*(.11+i*.088)
    fan(d+Vector3.UP*r*1.37,r,i,CUP)
 return finish()
