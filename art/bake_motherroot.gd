extends SceneTree
# Cuts the roots Old Mother Cap drives up through the ground out of her own right limb: the same bark, thorns and paint,
# bent upright three ways. Run after art/bake_painted.gd: godot --headless --path . -s art/bake_motherroot.gd
const SHAPES=[
 [[.86,.52,.02],[1.12,.40,.02],[1.24,.70,.0],[1.24,1.05,.02],[1.20,1.42,.0],[1.15,1.78,.0]],
 [[.86,.52,.02],[1.12,.40,.0],[1.27,.70,.04],[1.38,1.05,.02],[1.30,1.42,-.06],[.96,1.56,-.10]],
 [[.86,.52,.02],[1.12,.40,.02],[1.21,.70,-.06],[1.07,1.02,-.05],[1.14,1.38,.10],[1.42,1.62,.16]]]
# Everything below this stays in the ground
const CUT=.62
func _init():
 var b=load("res://mothercap_body.gd").new()
 root.add_child(b)
 var form=b.FORM
 var a=form.surface_get_arrays(0)
 var names=form.get_meta("bones").map(func(v): return v[0])
 var mine={}
 for i in range(1,8): mine[names.find("wr%d"%i)]=true
 for n in SHAPES.size():
  var l=b.limb(1)
  var like=l.ready
  var pose=l.lay(SHAPES[n].map(func(v): return Vector3(v[0],v[1],v[2])),like)
  var move=[]
  for i in names.size(): move.append(Transform3D())
  var at=b.rest[l.ids[0]]
  for i in l.JOINTS:
   var turn=l.frame(pose.a[i])*l.frame(l.ready.a[i]).inverse()
   move[l.ids[i]]=Transform3D(turn,at)*Transform3D(Basis(),-b.rest[l.ids[i]])
   if i<l.JOINTS-1: at+=turn*(b.rest[l.ids[i+1]]-b.rest[l.ids[i]])*pose.k
  var P=PackedVector3Array()
  var N=PackedVector3Array()
  var T=PackedFloat32Array(a[Mesh.ARRAY_TANGENT])
  for i in a[Mesh.ARRAY_VERTEX].size():
   var p=Vector3.ZERO
   var q=Vector3.ZERO
   var t=Vector3.ZERO
   var u=Vector3(T[i*4],T[i*4+1],T[i*4+2])
   if mine.has(a[Mesh.ARRAY_BONES][i*4]):
    for k in 4:
     var w=a[Mesh.ARRAY_WEIGHTS][i*4+k]
     if w<=0.: continue
     var m=move[a[Mesh.ARRAY_BONES][i*4+k]]
     p+=m*a[Mesh.ARRAY_VERTEX][i]*w
     q+=m.basis*a[Mesh.ARRAY_NORMAL][i]*w
     t+=m.basis*u*w
   P.append(p)
   N.append(q.normalized())
   T[i*4]=t.x
   T[i*4+1]=t.y
   T[i*4+2]=t.z
  # Its middle where it leaves the ground
  var mid=Vector3.ZERO
  var many=0
  var keep=PackedInt32Array()
  var ids=a[Mesh.ARRAY_INDEX]
  for i in range(0,ids.size(),3):
   var ok=true
   for k in 3:
    if not mine.has(a[Mesh.ARRAY_BONES][ids[i+k]*4]) or a[Mesh.ARRAY_TEX_UV2][ids[i+k]].x>.5 or P[ids[i+k]].y<CUT-.12 or P[ids[i+k]].x<1.0: ok=false
   if not ok: continue
   for k in 3:
    keep.append(ids[i+k])
    var p=P[ids[i+k]]
    if absf(p.y-CUT)<.03:
     mid+=p
     many+=1
  mid/=many
  mid.y=CUT
  # Only the points it uses
  var place={}
  var out=[]
  out.resize(Mesh.ARRAY_MAX)
  var o={"P":PackedVector3Array(),"N":PackedVector3Array(),"T":PackedFloat32Array(),"U":PackedVector2Array(),"V":PackedVector2Array(),"C":PackedColorArray(),"R":PackedFloat32Array(),"F":PackedByteArray(),"I":PackedInt32Array()}
  for i in keep:
   if not place.has(i):
    place[i]=o.P.size()
    o.P.append((P[i]-mid)*Vector3(1.05,.62,1.05)*5.)
    o.N.append((N[i]*Vector3(1.,1.6,1.)).normalized())
    for k in 4: o.T.append(T[i*4+k])
    o.U.append(a[Mesh.ARRAY_TEX_UV][i])
    o.V.append(a[Mesh.ARRAY_TEX_UV2][i])
    o.C.append(a[Mesh.ARRAY_COLOR][i])
    for k in 4: o.R.append(a[Mesh.ARRAY_CUSTOM0][i*4+k])
    for k in 4: o.F.append(a[Mesh.ARRAY_CUSTOM1][i*4+k])
   o.I.append(place[i])
  out[Mesh.ARRAY_VERTEX]=o.P
  out[Mesh.ARRAY_NORMAL]=o.N
  out[Mesh.ARRAY_TANGENT]=o.T
  out[Mesh.ARRAY_TEX_UV]=o.U
  out[Mesh.ARRAY_TEX_UV2]=o.V
  out[Mesh.ARRAY_COLOR]=o.C
  out[Mesh.ARRAY_CUSTOM0]=o.R
  out[Mesh.ARRAY_CUSTOM1]=o.F
  out[Mesh.ARRAY_INDEX]=o.I
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out,[],{},(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
  print("ROOT ",n," ",ResourceSaver.save(mesh,"res://models/motherroot_%d.res"%n,ResourceSaver.FLAG_COMPRESS)," triangles ",o.I.size()/3," box ",mesh.get_aabb())
 b.free()
 quit()
