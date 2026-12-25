extends RefCounted

# Wind rotates each complete canopy, including the suspended seed pods.
var bark=ShaderMaterial.new()
var tissue=ShaderMaterial.new()
var forms={}
var crowns={}
var cursor=0

func setup(grain):
 bark.shader=preload("res://basin_bark.gdshader")
 tissue.shader=preload("res://basin_parasol.gdshader")
 for mat in [bark,tissue]: mat.set_shader_parameter("strata",grain)

func instance(parent,mesh,mat):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.material_override=mat
 parent.add_child(node)
 return node

func join_ring(st,start,count):
 for j in count:
  var a=start+j
  var b=a+count+1
  for idx in [a,a+1,b,b,a+1,b+1]: st.add_index(idx)

# Parallel transport the cross section along the stem. Lobes spiral from
# the buttress into the fork, oriented independently from the UV seam.
func limb(st,path,widths,sides,turn,seed=0.,stalk_section=false):
 if sides>=9 and seed==0.:
  var smooth_path=[]
  var smooth_widths=[]
  for j in path.size()-1:
   var a=path[maxi(0,j-1)]
   var b=path[j]
   var c=path[j+1]
   var d=path[mini(j+2,path.size()-1)]
   for f in [0.,.3333,.6667]:
    smooth_path.append(b.cubic_interpolate(c,a,d,f))
    smooth_widths.append(lerpf(widths[j],widths[j+1],f))
  smooth_path.append(path[-1])
  smooth_widths.append(widths[-1])
  path=smooth_path
  widths=smooth_widths
 var origin=cursor
 cursor+=path.size()*(sides+1)
 var normal=Vector3.RIGHT
 var length=0.
 for i in path.size():
  var c=path[i]
  var axis=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
  if absf(axis.dot(normal))>.98: normal=Vector3.BACK
  normal=normal.slide(axis).normalized()
  var bitangent=normal.cross(axis)
  if i>0: length+=c.distance_to(path[i-1])
  var twist=length*turn
  for j in range(sides+1):
   var u=float(j)/sides
   var a=u*TAU+twist
   var lobe=sin(5.*u*TAU+.34*length)+.43*sin(3.*u*TAU+1.1)
   var direction=cos(a)*normal+sin(a)*bitangent
   var broad=(1.+lobe*.135) if sides>=10 else 1.
   st.set_uv(Vector2(u,length))
   st.set_uv2(Vector2(seed,seed*clampf((float(i)-2.)*.63,0.,1.)))
   st.set_color(Color(.87,.86,.86)*(.91+lobe*.17))
   st.set_normal(direction)
   var point=c+direction*widths[i]*broad
   if stalk_section: point*=Vector3(1.,.08333,1.)
   st.add_vertex(point)
  if i>0: join_ring(st,origin+(i-1)*(sides+1),sides)

func trunk(id):
 var rng=RandomNumberGenerator.new()
 rng.seed=19331+id
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 cursor=0
 var fork=Vector3(rng.randf_range(-.16,.24),2.31,rng.randf_range(-.19,.17))
 limb(st,[Vector3.DOWN*.48,Vector3.ZERO,Vector3(.025,.37,.04),Vector3(.18,.94,.06),Vector3(.07,1.63,-.09),fork,fork+Vector3.UP*.23],[.87,.71,.53,.4,.32,.31,.21],20,.69)
 for i in 7:
  var a=TAU*i/7.+rng.randf_range(-.2,.2)
  var d=Vector3(cos(a),0,sin(a))
  var b=d.cross(Vector3.UP)
  var r=rng.randf_range(1.15,1.91)
  var base=d*r
  limb(st,[Vector3(.14,1.35,0),d*.37+Vector3.UP*.62,d*.62+Vector3.UP*.3+b*.19,base*.77+Vector3.UP*.083+b*.09,base-Vector3.UP*.12,base*1.22-Vector3.UP*.62],[.135,.22,.235,.15,.092,.023],9,.36)
  # Fine roots split and run over the larger buttresses.
  var shoulder=d*.44+Vector3.UP*.65+b*.083
  limb(st,[Vector3(.11,1.14,.02),shoulder,d*.72+Vector3.UP*.34+b*.39,base*.82+b*.24+Vector3.UP*.071,base*1.14+b*.34-Vector3.UP*.17],[.045,.088,.074,.046,.006],6,.39)
 for i in 5:
  var a=i*TAU/5.+id
  var path=[]
  var widths=[]
  for k in 13:
   var t=k/12.
   var angle=a+1.55*t+.41*sin(6.*t+i)
   var axis=Vector3(cos(angle),0,sin(angle))
   var middle=Vector3(.15*sin(PI*t),.12+t*2.19,.065*sin(t*5.)).lerp(fork,t*t*t)
   middle.y=.12+t*2.19
   path.append(middle+axis*(.62-.62*t+.27*t*t))
   widths.append(.033+.069*sin(t*PI)+.036*(1.-t))
  limb(st,path,widths,7,.44)
 var heads=[]
 for j in 3:
  var sign_x=1. if j!=2 else -1.
  var x=[.18,1.86,-1.64][j]+rng.randf_range(-.29,.29)
  var end=Vector3(x,[5.36,3.89,3.52][j]+rng.randf_range(-.38,.37),rng.randf_range(-.63,.63))
  var curve=Vector3(.28*sign_x,.14,.14)
  var center=fork.lerp(end,.54)+Vector3(.12,-.22,-.16)
  var path=[fork-Vector3.UP*.27,fork,fork.lerp(center,.5)-curve*.3,center,
   center.lerp(end,.48)+curve*.18,end-Vector3.UP*.24-Vector3(x*.085,0,0),end+Vector3.UP*.12]
  limb(st,path,[.246,.274,.22,.191,.15,.128,.19],14,.62)
  for side in [-1,1]:
   var ridge=[]
   var widths=[.049,.084,.067,.051,.038,.029,.008]
   for k in path.size():
    var angle=side*1.51+.42*k+id
    ridge.append(path[k]+Vector3(cos(angle),0,sin(angle))*[.08,.2,.21,.18,.14,.11,.04][k])
   limb(st,ridge,widths,6,.13)
  var radius=[2.33,1.58,1.28][j]*rng.randf_range(.91,1.1)
  heads.append([end,radius,rng.randf_range(-.18,.18),rng.randf()*TAU,(id+j)%7])
 return [st.commit(),heads]

func parasol(id):
 if crowns.has(id): return crowns[id]
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng=RandomNumberGenerator.new()
 rng.seed=8869+id
 var sides=96
 var rings=[[.008,-.154],[.13,.021],[.32,.096],[.57,.136],[.81,.122],[.98,.065],[1.,.084],[.89,.156],[.7,.22],[.48,.28],[.23,.328],[.06,.36],[.001,.369]]
 for k in rings.size():
  var t=rings[k][0]
  for j in range(sides+1):
   var a=j*TAU/sides
   var curl=.053*sin(4.*a+id)+.026*sin(7.*a+1.)+.018*sin(16.*a+t)+.012*sin(33.*a+id)
   var r=t*(1.+.086*sin(3.*a+id)+.043*cos(7.*a)+.027*sin(a*13.+id))
   var h=rings[k][1]+t*t*curl-.048*t*absf(sin(a*8.+t*1.6))+.06*t*sin(2.*a+id)
   st.set_uv(Vector2(float(j)/sides,t))
   st.set_uv2(Vector2.ZERO)
   st.set_color(Color(.97,.86+.09*sin(a*3.),.89))
   st.add_vertex(Vector3(cos(a)*r,h,sin(a)*r*.92))
  if k>0: join_ring(st,(k-1)*(sides+1),sides)
 st.generate_normals()
 # Tendrils are batched with the canopy, not separate draw calls.
 var shell=st.commit()
 var stems=SurfaceTool.new()
 stems.begin(Mesh.PRIMITIVE_TRIANGLES)
 cursor=0
 for k in 5:
  var a=TAU*(k+.3*rng.randf())/5.
  var start=Vector3(.74*cos(a),.22,.68*sin(a))
  var end=start-Vector3.UP*rng.randf_range(.38,.86)
  var d=Vector3(.028*cos(a),0,.028*sin(a))
  limb(stems,[start,start.lerp(end,.48)+d,end,end-Vector3.UP*.05,end-Vector3.UP*.09,end-Vector3.UP*.102],[.007,.004,.005,.028,.023,.002],9,0.,1.)
 var pods=stems.commit()
 shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pods.surface_get_arrays(0))
 crowns[id]=shell
 return shell

# Sail trees are rooted at terrain height. Branches meet the midribs of
# both tiers of the crown, with a natural taper back into the trunk.
func stalk(variant,detail):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 cursor=0
 var elbow=Vector3(.28*cos(variant*2.),3.8,.33*sin(variant*2.+1.))
 var knot=Vector3(-.29,6.4,.17)
 var crown=Vector3(0,7.9,0)
 limb(st,[Vector3.DOWN*.86,Vector3.ZERO,Vector3(.09,.64,0),Vector3(.13,1.44,.1),elbow,knot,crown,Vector3.UP*8.18],
  [.83,.69,.51,.403,.326,.303,.23,.05],16 if detail else 7,.39)
 for j in 6:
  var d=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.)
  var upper=j%2==0
  var origin=crown if upper else knot
  var end=d*(1.32 if upper else 1.17)+Vector3.UP*(7.83-.14*floorf(j*.5)-(0. if upper else 1.12))
  limb(st,[origin-Vector3.UP*.52,origin.lerp(end,.35)-Vector3.UP*.31,end,end+d*.76+Vector3.UP*.32],
   [.23,.185,.114,.036],10 if detail else 5,.43)
  if not detail: continue
  var across=d.cross(Vector3.UP)
  var heel=d*(1.57+.48*cos(j*7.5+variant))
  var toe=heel+across*.26
  limb(st,[Vector3(.06,1.82,.04),d*.36+Vector3.UP*.88,d*.68+Vector3.UP*.39+across*.12,
   heel*.72+Vector3.UP*.13,toe-Vector3.UP*.09,toe*1.19-Vector3.UP*.67],
   [.094,.18,.225,.142,.096,.012],10,.48)
  limb(st,[d*.38+Vector3.UP*.72,heel*.42+Vector3.UP*.24-across*.22,heel*.81-across*.13,heel-across*.26-Vector3.UP*.47],[.114,.135,.061,.009],7,.31)
  var twist=[]
  var widths=[]
  for k in 14:
   var t=k/13.
   var axis=d.rotated(Vector3.UP,2.9*t+.39*sin(j+7.*t))
   var middle=elbow*sin(PI*t)+knot*smoothstep(.55,.88,t)*(1.-smoothstep(.88,1.,t))
   middle.y=.44+t*7.29
   twist.append(middle+axis*(.39-.19*t))
   widths.append(.034+.048*sin(t*PI)+.054*(1.-t))
  limb(st,twist,widths,6,.28)
 return st.commit()

func sail(detail):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows=21 if detail else 8
 var cols=17 if detail else 7
 for i in rows:
  var t=float(i)/(rows-1)
  var span=pow(maxf(0.,sin(t*PI)),.66)
  for j in cols:
   var s=2.*j/(cols-1)-1.
   var width=.014+.49*span*(1.+.058*cos(31.*t+2.*s))
   var lip=pow(absf(s),3.)*(.068*sin(t*29.+s)+.029*cos(t*52.-s))
   var rib=.068*cos(16.*s+3.*t)*span+.046*absf(s)
   var curl=.38*t*t-.18*sin(t*PI)+.26*s*s*span+lip+rib
   st.set_uv(Vector2(t,s*.5+.5))
   st.add_vertex(Vector3(t-.45,curl,width*s+.063*sin(5.*t)))
   if i>0 and j>0:
    var k=(i-1)*cols+j-1
    for n in [k,k+1,k+cols,k+cols,k+1,k+cols+1]: st.add_index(n)
 st.generate_normals()
 return st.commit()

func pendant():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 cursor=0
 limb(st,[Vector3.UP*.23,Vector3(.05,-.24,0),Vector3(0,-.67,.06),Vector3(.01,-.83,.07),
  Vector3(.04,-.94,.07),Vector3(.06,-1.03,.06),Vector3(.06,-1.08,.06)],
  [.018,.008,.011,.063,.092,.057,.001],8,.62)
 return st.commit()

func plant(w,root,id):
 var v=id%11
 if not forms.has(v): forms[v]=trunk(v)
 var shape=forms[v]
 instance(root,shape[0],bark)
 for item in shape[1]:
  var cap=w.group(root,item[0])
  cap.rotation=Vector3(0.,item[3],item[2])
  cap.scale=Vector3.ONE*item[1]
  var mesh=parasol(item[4])
  var node=instance(cap,mesh,tissue)
  # A material override applies to both the flesh and seed surfaces.
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
