extends SceneTree
# What each part is made of, in the order the sculpt adds them; strands and spines are always horn.
# tile is how many times the texture repeats in a metre. Below hoof, in metres, it is horn too.
enum {HIDE,HORN,COAT,STONE,SLATE}
const SKIN={
 "grimmaw":{"tile":2.1,"parts":[HIDE,HIDE,HIDE,HIDE,HORN]},
 "fleetling":{"tile":3.9,"parts":[COAT,COAT,HIDE],"hoof":.076},
 "shardback":{"tile":5.2,"parts":[HIDE,HIDE,SLATE,SLATE]},
 "shardback_ball":{"tile":5.2,"parts":[HIDE,SLATE]},
 "shell_guard":{"tile":5.2,"parts":[HIDE,SLATE]},
 "strider":{"tile":.8,"parts":[HIDE,HIDE,STONE,HIDE],"hoof":.42},
 "strider_bones":{"tile":1.1,"parts":[HORN,HORN]},
 "relay":{"tile":1.,"parts":[STONE]}}
# Turns art/<name>.json into models/<name>.res, with simpler versions for distance.
# Run:  godot --headless --path . -s art/bake.gd -- grimmaw
func _init():
 for name in OS.get_cmdline_user_args():
  var d=JSON.parse_string(FileAccess.get_file_as_string("res://art/"+name+".json"))
  var a=[]
  a.resize(Mesh.ARRAY_MAX)
  var P=PackedVector3Array()
  var N=PackedVector3Array()
  var C=PackedColorArray()
  var U=PackedVector2Array()
  var n=d.p.size()/3
  var skin=SKIN[name]
  # Where each point sits on the resting animal, so its skin moves with it: position and material,
  # then which way it faced and how close it is to one of the Strider's lights
  var rest=PackedFloat32Array()
  var faced=PackedByteArray()
  var lights=load("res://strider_body.gd").GLOWS if name=="strider" else []
  var keep={}
  for i in d.bones.size(): keep[i]=d.bones[i][0] in ["head","jawl","jawr"] or d.bones[i][0].right(1) in ["3","4"]
  for i in n:
   P.append(Vector3(d.p[i*3],d.p[i*3+1],d.p[i*3+2]))
   N.append(Vector3(d.n[i*3],d.n[i*3+1],d.n[i*3+2]).normalized())
   var part=int(d.s[i])
   var made=HORN if part<0 or P[i].y<skin.get("hoof",-1.) else skin.parts[part]
   var q=P[i] if part>=0 else Vector3(d.t[i*2],d.t[i*2+1],0.)
   var f=N[i] if part>=0 else Vector3.BACK
   var halo=0.
   if part==0:
    for l in lights: halo=maxf(halo,exp(-pow(((Vector3(absf(P[i].x),P[i].y,P[i].z)-Vector3(l[0],l[1],l[2]))*Vector3(1.,1.25,.8)).length()/.2,2.)))
   rest.append_array([q.x*skin.tile,q.y*skin.tile,q.z*skin.tile,made])
   for v in [f.x*.5+.5,f.y*.5+.5,f.z*.5+.5,halo]: faced.append(int(round(clampf(v,0.,1.)*255.)))
   var c=Color(d.c[i*3],d.c[i*3+1],d.c[i*3+2])
   C.append(Color(sqrt(c.r),sqrt(c.g),sqrt(c.b),d.a[i]))
   var off=0.
   for j in 4: if not keep[int(d.b[i*4+j])]: off+=d.w[i*4+j]
   # Hair and spines count double: they go with the hide. V marks the blaze down the face.
   var v=P[i]
   var blaze=1. if d.b[i*4]==3 and d.e[i]==0 and absf(v.x)<.06 and v.y>1.12 and v.z>-1.44 and v.z<-.85 and N[i].y>.2 else 0.
   U.append(Vector2(smoothstep(.4,.6,off)*(1.+d.e[i]),blaze))
  a[Mesh.ARRAY_VERTEX]=P
  a[Mesh.ARRAY_NORMAL]=N
  a[Mesh.ARRAY_COLOR]=C
  a[Mesh.ARRAY_TEX_UV]=U
  a[Mesh.ARRAY_CUSTOM0]=rest
  a[Mesh.ARRAY_CUSTOM1]=faced
  a[Mesh.ARRAY_BONES]=PackedInt32Array(d.b)
  a[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array(d.w)
  a[Mesh.ARRAY_INDEX]=PackedInt32Array(d.i)
  var im=ImporterMesh.new()
  im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},null,"",(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
  im.generate_lods(60.,25.,[])
  var mesh=im.get_mesh()
  mesh.set_meta("bones",d.bones)
  print("BAKED ",name," ",ResourceSaver.save(mesh,"res://models/"+name+".res",ResourceSaver.FLAG_COMPRESS)," lods ",im.get_surface_lod_count(0))
 quit()
