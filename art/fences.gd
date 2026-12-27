extends "res://art/kitchen.gd"
# godot --headless --path . -s art/fences.gd [-- frontier outpost]
# All spans run along X. Gate leaves are carved from their hinge towards +X.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var forged=false

func work():
 skins.merge({
  "peeled":[16,.82,shades(1.75,1.49,1.18)],"honey":[1,.8,shades(1.15,.93,.68)],
  "heart":[16,.94,shades(.83,.79,.79)],"pale":[16,.97,shades(1.03,.93,.84)],
  "line":[1,.077,shades(1.65,1.39,.96)],"lash":[1,.089,shades(1.40,1.09,.68)],
  "plate":[14,.46,shades(1.14,1.14,1.17)],"oxide":[15,.51,shades(.73,.83,.87)],
  "basalt":[5,.64,shades(.27,.29,.34)],"pitch":[0,.65,shades(.42,.4,.39)]})
 coarse={3:.25,14:.25,15:.25,16:.16}
 var want=OS.get_cmdline_user_args()
 for style in ["frontier","outpost"]:
  if not want.is_empty() and style not in want: continue
  forged=style=="outpost"
  var items=["post","tall","short","rail","stakes","single","pair"]
  if not forged: items.append_array(["ties","bindings","pintle"])
  for item in items:
   var file="pen_"+style+"_"+item
   start(file)
   solid=true
   match item:
    "post","tall": upright_post(item=="tall")
    "short","rail": rails(.5 if item=="short" else 1.)
    "stakes": stakes()
    "ties","bindings":
     solid=false
     var high=item=="bindings"
     for y in ([.383,1.573] if high else [.249,.662,1.098]): lashing(Y*y,high)
    "pintle": pintle()
    "single","pair": leaf(item=="pair")
   await bake(file,.159,.0015,[],false)
 quit()

func pin(p,axis,r=.021):
 rivet(p,axis,r,"rivet" if forged else "honey")

func peeled(a,b,r,key="peeled",point=false):
 var h=a.distance_to(b)
 var d=(b-a)/h
 var f=upright(d)
 var row=[]
 var phase=rng.randf()*TAU
 for j in 8:
  var ring=[]
  var s=j/7.
  for i in 12:
   var t=TAU*i/12.
   var radius=r*(.977+.046*sin(t*3.+phase)+.035*cos(t*5.+s*2.)+.025*sin(s*7.+phase))
   var loc=a.lerp(b,s)+f.x*(.09*r*sin(PI*s)*cos(phase))
   var q=loc+f*Vector3(cos(t)*radius,0,sin(t)*radius)
   if j==7: q+=d*.009*sin(t*3.+phase)
   ring.append(q)
  row.append(ring)
 skin(key,row,true,true,(a+b)*.5)
 for e in [0,7]:
  use("cut")
  shift=Vector2.ZERO
  var end=b if e else a
  for i in 12:
   var u=row[e][i]
   var v=row[e][(i+1)%12]
   if point and e:
    use("honey")
    var tip=b+d*r*2.35+f.x*r*.13
    var n=(u-tip).cross(v-tip).normalized()
    if n.dot(u-b)<0.: n=-n
    tri([u,v,tip],[n,n,n],[Vector2.ZERO,Vector2(r*.5,0),Vector2(r*.25,r*2.35)])
   else:
    var n=d if e else -d
    tri([end,u,v],[n,n,n],[end,u,v].map(func(q): return Vector2(.5,.5)+Vector2((q-end).dot(f.x),(q-end).dot(f.z))*.44/r))
 # Thin remnants of bark interrupt each light strip along the grain.
 solid=false
 for i in 7:
  var k=rng.randi_range(0,11)
  var j=rng.randi_range(1,4)
  var patch=[]
  for t in 3:
   var edge=row[j+t][k]
   var w=.11 if t!=1 else .73
   var offset=f*Vector3(cos(TAU*k/12.),0,sin(TAU*k/12.))*.002
   patch.append([edge+offset,edge.lerp(row[j+t][(k+1)%12],w)+offset])
  skin("pitch" if i%3==0 else "walnut",patch,false,true,(a+b)*.5)
 solid=true

# Three plies. Vary the section and shade the grooves as the cord turns.
func rope(path,r,key="line"):
 var old=solid
 solid=false
 use(key)
 var side=Vector3.ZERO
 var run=0.
 var prev=[]
 var first=[]
 var steps=path.size()
 var total=0.
 for i in steps: total+=path[i].distance_to(path[(i+1)%steps])
 var turns=roundf(total/(r*5.5))
 for i in steps+1:
  var j=i%steps
  var p=path[j]
  var tangent=(path[(j+1)%steps]-path[(i+steps-1)%steps]).normalized()
  if i: run+=p.distance_to(path[i-1])
  if i==0: side=upright(tangent).x
  side=side.slide(tangent).normalized()
  var up=tangent.cross(side)
  var ring=[]
  for k in 9:
   var a=TAU*k/9.
   var phase=(a-TAU*turns*run/total)*3.
   var out=side*cos(a)+up*sin(a)
   var n=(out+(.31*sin(phase))*(up*cos(a)-side*sin(a)-tangent)).normalized()
   ring.append([p+out*r*(.945+.095*cos(phase)),n,.86+.14*cos(phase)])
  if i==0: first=ring
  elif i==steps: ring=first
  if i:
   for k in 9:
    var t=(k+1)%9
    var face=[prev[k],prev[t],ring[t],ring[k]]
    var u=k*r*.698
    var v=run-p.distance_to(path[i-1])
    quad(face.map(func(q):return q[0]),face.map(func(q):return q[1]),[Vector2(u,v),Vector2(u+r*.698,v),Vector2(u+r*.698,run),Vector2(u,run)],face.map(func(q):return q[2]))
  prev=ring
 solid=old

# One binding per joint. Each diagonal passes behind the post and
# the second rides over the first where they cross on either face.
func lashing(p,high):
 for hand in [-1.,1.]:
  var pts=[]
  for i in 80:
   var a=TAU*i/80.
   var x=cos(a)
   var y=(.089 if high else .094)*hand*x
   var z=.124*sin(a)
   if high:
    # Round the top and bottom of the crosspiece before wrapping behind it.
    x=signf(x)*pow(absf(x),.55)
    y=.090*hand*x
    z=.214*signf(z)*pow(absf(sin(a)),.47)
   if hand>0.: z+=signf(z)*.031*exp(-x*x*13.)
   pts.append(p+Vector3(.126*x,y,z))
  rope(pts,.017,"lash" if hand<0. else "line")

# Stationary eyes bind the hinge pins to the post. Only the leaf swings.
func pintle():
 solid=false
 for y in [.245,1.085]:
  var p=Y*y
  for l in [-1.,0.,1.]:
   var path=[]
   for i in 48:
    var t=TAU*i/48.
    var v=Vector3(cos(t),0,sin(t))
    path.append(p+Y*l*.024+(v*.125 if v.x<.455 else X*.155+v*.055))
   rope(path,.013,"line" if l==0 else "lash")
  for k in [-1.,1.]:
   hoop("lash",p+X*(.117+k*.01),X,.067,.012,16,6)
 solid=true

func shoe(y,r,h):
 board("plate",Y*y,Vector3(r,h,r),.013)
 for s in [-1.,1.]:
  for k in [-1.,1.]:
   pin(Vector3(k*r*.302,y,s*r*.5),Z*s,.016)
   pin(Vector3(s*r*.5,y,k*r*.302),X*s,.016)
  board("oxide",Vector3(0,y,s*r*.5),Vector3(r*.32,h*.96,.006),.002)

func upright_post(tall):
 var h=(2.15 if forged else 1.86) if tall else 1.34
 if not forged:
  peeled(Y*-.16,Y*h,.116)
  return
 board("heart",Y*(h*.5+.024),Vector3(.221,h-.048,.226),.014)
 for i in 2:
  for k in 2:
   var y=-.121+i*.164
   var a=Vector3(-.198+k*.2,y,-.188)
   var b=a+Vector3(.199,.165,.376)
   if i:
    a=Vector3(-.19,y,-.19+k*.19)
    b=a+Vector3(.38,.165,.19)
   block(a,b,.035*(k-i),"basalt",.019)
 shoe(.263,.25,.142)
 shoe(h-.032,.263,.113)
 board("plate",Y*(h+.033),Vector3(.296,.055,.296),.016)
 board("edge",Y*(h+.069),Vector3(.23,.039,.23),.014)
 for s in [-1.,1.]:
  for k in [-1.,1.]:
   var p=Vector3(s*.098,h-.086,k*.114)
   strut("plate",p,p+Vector3(-s*.192,-.152,0),.064,.023)
   pin(p+Vector3(-s*.159,-.125,k*.011),Z*k,.011)

func rails(w):
 if not forged:
  for y in [.249,.662,1.098]:
   peeled(Vector3(-w+.043,y,0),Vector3(w-.043,y,0),.077)
  return
 for y in [.358,1.105]:
  board("pale",Y*y,Vector3(2*w-.172,.157,.137),.014)
 for s in [-1.,1.]:
  var p=X*s*(w-.094)
  var reach=minf(.374,w*.55)
  strut("heart",p+Y*(1.069-reach),p-X*reach*s+Y*1.051,.103,.103)
  for k in [-1.,1.]:
   pin(p+Vector3(-s*.084,.997-reach+.141,k*.051),Z*k,.016)
   pin(p+Vector3(-s*.105,1.103,k*.069),Z*k,.016)

func stakes():
 if forged:
  for i in 3:
   var cuts=[-.865,-.49,-.13,.35,.865] if i%2==0 else [-.865,-.62,-.29,.129,.52,.865]
   for j in cuts.size()-1:
    var a=Vector3(cuts[j],i*.215-.065,-.145)
    var b=Vector3(cuts[j+1],i*.215+.148,.147)
    block(a,b,rng.randf_range(-.015,.015),"basalt",.023)
  board("mortar",Y*.251,Vector3(1.76,.583,.221),.01)
 for i in 9:
  var x=(i-4)*.198
  var h=1.918+.104*cos(i*2.4)+rng.randf_range(-.046,.061)
  var bottom=.522 if forged else -.134
  peeled(Vector3(x,bottom,0),Vector3(x,h,.009*sin(i)),.108,"heart" if forged else "peeled",true)
 for k in [-1.,1.]:
  for y in ([.663,1.584] if forged else [.383,1.573]):
   var at=Vector3(0,y,k*.132)
   if forged:
    board("pale",at,Vector3(1.89,.15,.11),.014)
    for x in [-.762,0.,.762]:
     board("plate",at+X*x,Vector3(.121,.193,.143),.014)
     board("oxide",at+X*x+Z*.072*k,Vector3(.101,.067,.008),.002)
     pin(at+X*x+Z*.078*k,Z*k)
   else:
    peeled(at-X*1.065,at+X*1.065,.069)
    for x in [-.591,0.,.591]: pin(at+X*x+Z*.069*k,Z*k)

func leaf(pair):
 # Hinge pivot is 155 mm in from the post centre. A paired leaf reaches
 # the middle of the opening, a single stops short of the far post.
 var end=1.826 if pair else 1.694
 var mid=end*.5
 var frame="heart" if forged else "peeled"
 for x in [.062,end-.062]:
  board(frame,Vector3(x,.677,0),Vector3(.124,1.117,.116),.016)
 for y in [.221,1.11]:
  board("pale" if forged else "peeled",Vector3(mid,y,0),Vector3(end-.177,.119,.096),.013)
 if forged:
  var step=(end-.24)/10.
  for j in 10:
   var h=.391+.018*sin(j*2.)
   board("heart" if j%3 else "pale",Vector3(.12+step*(j+.5),.25+h*.5,0),Vector3(step-.004,h,.065),.007)
   for side in [-1.,1.]:
    pin(Vector3(.12+step*(j+.5),.307,.033*side),Z*side,.009)
 else:
  board("peeled",Vector3(mid,.667,0),Vector3(end-.19,.089,.083))
 for s in [-1.,1.]:
  strut(frame,Vector3(.066,.228,s*.069),Vector3(end-.066,1.111,s*.069),.10,.044)
  pin(Vector3(.146,.273,s*.091),Z*s)
  pin(Vector3(end-.142,1.067,s*.091),Z*s)
  for y in [.245,1.085]:
   if forged:
    board("plate",Vector3(.124,y,.106*s),Vector3(.302,.075,.026),.009)
    for x in [.052,.232]: pin(Vector3(x,y,.119*s),Z*s,.013)
   else:
    pin(Vector3(.059,y,.083*s),Z*s)
  var p=Vector3(end-.071,.759,s*.085)
  board("plate" if forged else "honey",p,Vector3(.091,.21,.054),.012)
  if forged:
   hoop("iron",p+Vector3(0,-.141,s*.034),Z,.073,.014,22,7)
   hoop("edge",p+Vector3(0,-.061,s*.031),X,.035,.011,12,6)
  else:
   var pull=[]
   for i in 56:
    var t=i*TAU/56.
    pull.append(p+Vector3(.049*sin(t)*(1.-.39*cos(t)),-.183+.126*cos(t),s*(.073-.054*cos(t))))
   rope(pull,.012)
   for k in 3: hoop("lash",p+Vector3(0,-.072-k*.012,.026*s),Y,.029,.008,12,6)
  for x in [end-.215,end-.042]:
   board("edge" if forged else "honey",Vector3(x,.775,s*.13),Vector3(.039,.112,.069),.009)
   pin(Vector3(x,.775,s*.166),Z*s,.011)
  board("iron" if forged else "peeled",Vector3(end-.136,.775,s*.125),Vector3(.319,.048,.047),.009)
 for y in [.245,1.085]:
  var p=Y*y
  var key="plate" if forged else "honey"
  turn(key,[Vector2(0,-.124),Vector2(.038,-.124),Vector2(.041,-.1),Vector2(.031,-.09),Vector2(.031,.087),Vector2(.041,.088),Vector2(.038,.117),Vector2(0,.12)],p,Y,12)
  if forged:
   board("iron",p-X*.036,Vector3(.112,.133,.084),.011)
   for k in [-.073,.073]: hoop("edge",p+Y*k,Y,.04,.012,14,6)
