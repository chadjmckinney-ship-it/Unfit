extends RefCounted
# Shared meshes for both Glass Flats landscapes.
var st
var rng=RandomNumberGenerator.new()
var mat
var meshes={}
var tip={}
var kind=0.

func setup():
 mat=ShaderMaterial.new()
 mat.shader=preload("res://flats_mineral.gdshader")
 for i in 4:
  rng.seed=8281+i*99
  start()
  sail(i)
  finish(i)
  start()
  lens(i)
  finish("seam"+str(i))
 rng.state=-6218864883701843072
 for id in ["clay","ironstone","iron_ore","salt","tuft","chips"]:
  start()
  match id:
   "clay":
    for j in 8:
     var a=j*2.4
     var d=sqrt(float(j))
     stone(Vector3(cos(a)*d*.49,.22-.08*d,sin(a)*d*.32),Vector3(.91,.56,.66),5.,10,4,.07)
   "ironstone","iron_ore":
    for j in 7:
     var a=j*2.4
     var d=sqrt(float(j))
     stone(Vector3(cos(a)*d*.46,.55-.23*d,sin(a)*d*.35),Vector3(.77,1.18-.16*d,.69),6. if id=="iron_ore" else 1.,9,5,.2)
   "salt":
    for j in 14:
     var a=j*2.4
     var d=sqrt(float(j))
     stone(Vector3(cos(a)*d*.23,.06-.035*d,sin(a)*d*.2),Vector3(.36,.32-.02*d,.28),2.,7,3,.26)
   "chips":
    for j in 7:
     stone(Vector3(rng.randf_range(-1.4,1.4),.012,rng.randf_range(-.8,.8)),Vector3(rng.randf_range(.05,.24),.038,.078),4.,6,2,.17)
   "tuft":
    for j in 11:
     var d=Vector3(cos(j*2.4),0,sin(j*2.4))
     var h=rng.randf_range(.22,.59)
     var root=d*.07-Vector3.UP*.06
     var mid=root+Vector3.UP*h*.5+d*.11
     var cross_=d.cross(Vector3.UP)*.021
     var end=root+Vector3.UP*h+d*(.68-h)
     kind=7.
     tri(root-cross_,mid+cross_,root+cross_)
     tri(root-cross_,mid-cross_,mid+cross_)
     tri(mid-cross_,end,mid+cross_)
  finish(id)
 # Decorative gravel clustered along irregular windrows.
 start()
 rng.seed=551783
 for j in 9:
  var at=Vector3(rng.randf_range(-.38,.38),-.003,rng.randf_range(-.18,.18))
  var d=rng.randf_range(.018,.096)
  kind=1.
  var ring=[]
  for a in 5:
   var angle=a*TAU/5.
   ring.append(at+Vector3(cos(angle)*1.32,-.15,sin(angle))*(rng.randf_range(.74,1.23)*d))
  var top=[]
  for a in 5:
   top.append(at+(ring[a]-at)*rng.randf_range(.35,.75)+Vector3(.18,rng.randf_range(.27,.78),.04)*d)
  band(ring,top)
  for a in range(2,5): tri(top[0],top[a-1],top[a])
 finish("gravel")

func start():
 st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)

func finish(id):
 st.generate_normals()
 st.index()
 st.set_material(mat)
 meshes[id]=st.commit()

func tri(a,b,c):
 for p in [a,b,c]:
  st.set_uv(Vector2(kind,p.y))
  st.add_vertex(p)

func band(low,high):
 for j in low.size():
  tri(low[j-1],low[j],high[j])
  tri(low[j-1],high[j],high[j-1])

func stone(c,s,id,n,rings,tilt):
 kind=id
 var last=[]
 var off=rng.randf()*TAU
 for k in rings+1:
  var row=[]
  var f=float(k)/rings
  var y=2.*f-1.
  var r=pow(maxf(.001,1.-y*y),.32)
  for j in n:
   var a=TAU*j/n+off
   var t=r*rng.randf_range(.84,1.16)
   var v=Vector3(cos(a)*t,y+sin(3.*a)*.052+t*rng.randf_range(-.09,.09),sin(a)*t)*s
   v.y+=tilt*v.x
   row.append(c+v)
  if k>0: band(last,row)
  if k==0 or k==rings:
   for j in n:
    if k==0: tri(row[j],row[j-1],c-Vector3.UP*s.y)
    else: tri(row[j-1],row[j],c+Vector3.UP*s.y)
  last=row

# Faceted basalt slabs. Cut corners and sides follow a shared bedding angle,
# with broken ledges on the low side. Bottoms run into the dune.
func slab(c,s,turn,dip):
 kind=8.
 var base=Basis(Vector3.UP,turn)
 var last=[]
 var n=7 if s.x>.46 else 5
 var corners=[]
 var phase=rng.randf_range(-.25,.25)
 for j in n:
  var a=phase+TAU*(j+.5)/n
  corners.append(Vector3(cos(a),0.,sin(a))*rng.randf_range(.82,1.16))
 for k in 4:
  if k==1 and s.x<.46: continue
  var row=[]
  for v in corners:
   var p=v*[1.32,1.,.76,.42][k]*rng.randf_range(.93,1.08)
   p.y=[-2.,-.09,.52,.94][k]+rng.randf_range(-.12,.12)
   p.x+=.21*p.y
   p.z-=.12*p.y
   p=base*(p*s)
   p.y+=dip*p.x-.19*p.z
   row.append(c+p)
  if k: band(last,row)
  last=row
 for j in n: tri(last[j-1],last[j],c+Vector3.UP*s.y)

func root(i):
 kind=8.
 # A flared pedestal eroded through the front face to leave a deep socket.
 var last=[]
 for k in 8:
  var row=[]
  for j in 32:
   var a=TAU*j/32.
   var r=1.+.085*sin(5.*a+i)+.038*sin(11.*a+.5*i)+rng.randf_range(-.032,.032)
   var width=[3.41,3.26,2.64,2.31,2.03,1.76,1.59,1.36][k]
   var depth=[2.14,1.96,1.74,1.51,1.33,1.12,1.04,.8][k]
   var x=cos(a)*r*width
   var z=sin(a)*r*depth
   var y=[-2.2,-.06,.33,.57,.89,1.16,1.33,1.49][k]+.07*sin(a*3.+i)-.035*x
   var cut=smoothstep(.34,.77,sin(a))
   z=lerpf(z,[2.12,1.98,1.52,.57,.38,.62,1.05,.88][k]+.11*sin(x*5.+k+i),cut)
   # Soften the foot of the pedestal under the sand.
   if k==1: y-=.08
   if k==2: y-=.052
   row.append(Vector3(x,y,z))
  if k: band(last,row)
  last=row
 for j in 32: tri(last[j-1],last[j],Vector3.UP*1.54)
 # Outward-leaning buttresses and partially buried toes.
 for side in [-1.,1.]:
  var dip=-side*.47
  var s=rng.randf_range(.9,1.1)
  slab(Vector3(side*1.85,.43,.31),Vector3(.73,.75*s,.99),side*.37,dip)
  slab(Vector3(side*1.66,.69,.71),Vector3(.47,.52*s,.55),side*.31,dip)
  slab(Vector3(side*2.15,.18,1.04),Vector3(.86,.57*s,.51),-side*.55,dip)
  slab(Vector3(side*2.53,-.095,.2),Vector3(.9,.49*s,.89),side*.32,dip*.64)
  slab(Vector3(side*2.07,.19,-.88),Vector3(.91,.77*s,.61),-side*.32,dip)
  slab(Vector3(side*1.46,.57,-.72),Vector3(.72,.79,.67),side*.35,dip)
  slab(Vector3(side*1.75,.19,1.33),Vector3(.58,.41,.52),side*.5,dip)
 for j in 8:
  var x=-1.47+.41*j
  slab(Vector3(x,.1+.05*sin(j*2.7+i),1.57-.075*x*x),Vector3(.48,.22+.075*absf(x),.51),rng.randf_range(-.58,.58),-.22)
 for j in 15:
  var a=j*2.4
  var d=rng.randf_range(.22,.56)
  slab(Vector3(3.02*cos(a),-.085,1.99*sin(a)),Vector3(d,d*.64,d*.72),a,-.25)
 # Fractured wedges inside the opening and loose fragments below.
 for j in 5:
  var x=(j-2)*.58
  slab(Vector3(x,.72+.14*sin(2.4*j),.36),Vector3(.63,.39,.36),j*.81,-.33)
 for j in 22:
  var a=j*2.4
  var d=rng.randf_range(.12,.36)
  slab(Vector3(3.13*cos(a),-.032+.05*sin(j*1.8),2.00*sin(a)),Vector3(d*1.56,d*.49,d),a,.21)
 # Small angular stone at the lip breaks up the bottom of the seam.
 for j in 11:
  var x=-1.43+.29*j
  var d=rng.randf_range(.12,.30)
  slab(Vector3(x,.206+.025*cos(j*1.2),1.56-.106*x*x),Vector3(d*1.54,d*.53,d*1.14),j*1.2,.18)
 # Chips that break up the straight roof of the recess.
 for j in 9:
  var x=(j-4)*.33
  slab(Vector3(x,1.39-.064*x*x,.94-.072*x*x),Vector3(.29,.10+.031*absf(x),.21),.34*sin(x*4.),-.13*x)

# Fracture faces run diagonally through a single mineable lens.
func lens(i):
 kind=9.
 var last=[]
 st.set_smooth_group(1)
 for k in 14:
  var row=[]
  var t=k/13.
  for j in 48:
   var a=TAU*j/48.
   var r=(1.-t)*(.99+.048*sin(5.*a+i)+.03*sin(a*9.))
   var x=1.77*cos(a)*r
   var y=.747+.65*sin(a)*r-.072*x*x+.041*sin(x*3.+i)
   y=minf(y,1.365-.07*x*x)
   var ridge=absf(sin(7.6*y-2.71*x+.6*sin(x*4.+i)))
   var z=.76+.78*sqrt(1.-(1.-t)*(1.-t))-.07*x*x+.086*sin(x*3.-y*6.+i)+.034*cos(x*6.-y*9.)+.09*ridge
   # Soften the foot of the pedestal under the sand.
   if k==1: y-=.08
   if k==2: y-=.052
   row.append(Vector3(x,y,z))
  if k:
   for j in 48:
    tri(last[j],last[j-1],row[j])
    if k<13: tri(last[j-1],row[j-1],row[j])
  last=row
 # Split laminae are part of the same mesh and disappear with the seam.
 st.set_smooth_group(-1)
 for j in 12:
  var x=(j%4-1.5)*.59+.13*sin(i+j*4.)
  var y=.44+.27*floorf(j/4.)+.06*sin(j*1.5+i)
  var z=1.47-.14*x*x-.79*pow(y-.76,2.)
  var length=.37+.097*sin(j*4.+i)
  var tilt=.25+.15*sin(x*3.+i)
  var u=Vector3(length,tilt*length,-x*.19)
  var v=Vector3(-.05,.16,0.)
  var center=Vector3(x,y,z)
  var rim=[center-u-v*.25,center-u*.63+v*.75,center+u*.1+v,center+u,center+u*.4-v*.84,center-u*.24-v]
  var crest=center+Vector3(.07,.036,.18+.058*cos(j))
  for k in rim.size():
   tri(rim[k-1],rim[k],crest)
   tri(rim[k],rim[k-1],center-Vector3.BACK*.29)

func sail(i):
 root(i)
 # Preserve the existing seeded salt crust exactly, independent of rock detail.
 rng.state=[7902073890875210587,4345674114066452786,789274337257694985,-2767125439551062816][i]
 var last=[]
 # The two Bezier edges of profile B meet in a swept point. Keep the
 # base fixed in the salt shelf and vary the exposed blade above it.
 var height=[1.,1.12,.94,.86][i]
 var lean=[.9676,1.0432,1.0972,.9064][i]
 var thickness=[1.,.93,1.11,1.05][i]
 var end=Vector2(2.42,4.91)
 kind=3.
 st.set_smooth_group(0)
 for k in 25:
  var t=float(k)/24.
  var outer=Vector2(-1.51,1.21).bezier_interpolate(Vector2(-1.22,3.36),Vector2(.55,5.05),end,t)
  var inner=Vector2(1.51,1.21).bezier_interpolate(Vector2(1.10,2.8),Vector2(1.45,4.49),end,t)
  var center=(outer+inner)*.5
  var radial=(inner-outer)*.5
  var c=Vector3(center.x*lean,1.21+(center.y-1.21)*height,.19*sin(t*4.+i))
  if k==24:
   tip[i]=c
   for j in 24: tri(last[j-1],last[j],c)
   break
  var scale=lerpf(1.,thickness,smoothstep(.04,.42,t))
  var edge=Vector3(radial.x,radial.y*height,0.)*scale
  var depth=.64*pow(1.-t,.82)*scale
  var row=[]
  for j in 24:
   var a=TAU*j/24.
   var r=1.+.032*sin(5.*a+2.*t)+.016*cos(9.*a-t+i)
   var v=c+edge*(cos(a)*r)+Vector3.BACK*(sin(a)*r*depth)
   v.z+=r*.042*sin(9.*a+4.*t)*(1.-t)
   row.append(v)
  if k: band(last,row)
  last=row
 st.set_smooth_group(-1)
 # Scalloped tide line, with an irregular broken outer crust.
 for j in 38:
  var a=TAU*j/38.
  var s=rng.randf_range(.76,1.18)
  stone(Vector3(cos(a)*1.41,1.47+.1*sin(a*3.+i)+.06*sin(7.*a),sin(a)*.84),Vector3(.32,.15,.21)*s,2.,8,3,.12)
