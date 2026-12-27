extends SceneTree
# godot --headless -s art/bake_titan.gd
# Extract only the two arms from the original character, without importing
# a full animated body or needing editor-generated files in Play.cmd.
const SOURCE="res://models/characters/Meshy_AI_Titan_Physique_20261227_animate.glb"
const FOREARM_LENGTH=.35
const DIGITS=["Middle","Index","Ring","Pinky","Thumb"]
var rig
var src
var skin
var out=Resource.new()

func _init():
 var glb=GLTFDocument.new()
 var state=GLTFState.new()
 var err=glb.append_from_file(ProjectSettings.globalize_path(SOURCE),state)
 if err!=OK:
  push_error(error_string(err))
  quit(1)
  return
 var actor=glb.generate_scene(state)
 rig=actor.find_children("*","Skeleton3D",true,false)[0]
 var body=actor.find_children("*","MeshInstance3D",true,false)[0]
 skin=body.skin
 src=body.mesh.surface_get_arrays(0)
 for side in ["Left","Right"]: extract(side)
 var mat=body.mesh.surface_get_material(0)
 for key in ["albedo","normal"]:
  var im=mat.get(key+"_texture").get_image()
  im.convert(Image.FORMAT_RGB8)
  im.generate_mipmaps()
  out.set_meta(key,im)
 actor.free()
 err=ResourceSaver.save(out,"res://models/titan_arms.res",ResourceSaver.FLAG_COMPRESS)
 print("Titan arms ",error_string(err))
 quit(err)

# Broader hands and a thicker, tapered forearm for the close first-person
# lens. Apply the same profile to the joints and skin, leaving Titan intact.
func build_up(p,axis,elbow):
 var along=p.dot(axis)
 var radial=p-axis*along
 var hand=p*Vector3(1.92,1.16,1.66)
 var bulk=1.98-.20*smoothstep(.08,.18,along)+.19*smoothstep(.18,.27,along)
 # Keep a continuous ring of arm vertices beyond the elbow. The shoulder
 # weights of the full-body character start just above this cut.
 # Lengthen only the shaft between the cuff and the elbow. Translate
 # the upper arm by the same amount so its bend stays on the joint.
 var extended=along+1.6*maxf(0.,along-.315)
 extended+=(FOREARM_LENGTH-elbow)*smoothstep(.12,elbow,along)
 return hand.lerp(axis*extended+radial*bulk,smoothstep(-.08,.03,along))

func extract(side):
 var ids=[]
 var prefix="mixamorig_"+side
 var names=["ForeArm","Arm","Hand"]
 for d in DIGITS:
  for j in 3: names.append("Hand"+d+str(j+1))
 for n in names:
  var i=rig.find_bone(prefix+n)
  assert(i>=0)
  ids.append(i)
 var slots=[]
 for j in skin.get_bind_count(): slots.append(ids.find(skin.get_bind_bone(j)))
 var rest=[]
 for i in ids: rest.append(rig.get_bone_global_rest(i).origin)
 # At the wrist: Z points to the pinky, Y back down the palm. Keep right-handed axes on both sides.
 var z=(rest[12]-rest[6]).normalized()
 var x=z.cross(rest[3]-rest[2]).normalized()
 var to_local=Transform3D(Basis(x,z.cross(x),z),rest[2]).affine_inverse()
 for j in rest.size(): rest[j]=to_local*rest[j]
 # Measure each arm independently before moving the elbow.
 rest[1]=rest[0]
 rest[0]=Vector3.ZERO
 var axis=rest[1].normalized()
 var elbow=rest[1].length()
 for i in rest.size(): rest[i]=build_up(rest[i],axis,elbow)
 assert(is_equal_approx(rest[1].length(),FOREARM_LENGTH))
 # A separate extension bone keeps the skin near the elbow at its real scale.
 names.append("Extension")
 rest.append(axis*(.435+FOREARM_LENGTH-elbow))
 var mapping=PackedInt32Array()
 var p=PackedVector3Array()
 var n=PackedVector3Array()
 var tan=PackedFloat32Array()
 var uv=PackedVector2Array()
 var bones=PackedInt32Array()
 var weights=PackedFloat32Array()
 var idx=PackedInt32Array()
 for i in src[Mesh.ARRAY_VERTEX].size():
  mapping.append(-1)
  var local=to_local*src[Mesh.ARRAY_VERTEX][i]
  if local.dot(axis)>.399: continue
  var sum=0.
  for k in 4:
   if slots[src[Mesh.ARRAY_BONES][4*i+k]]>=0: sum+=src[Mesh.ARRAY_WEIGHTS][4*i+k]
  if sum<.8: continue
  mapping[i]=p.size()
  p.append(build_up(local,axis,elbow))
  var normal=to_local.basis*src[Mesh.ARRAY_NORMAL][i]
  # Transform the shading frame with the same taper as the skin.
  var gradient=Basis()
  for k in 3:
   var step=Basis.IDENTITY[k]*.0005
   gradient[k]=(build_up(local+step,axis,elbow)-build_up(local-step,axis,elbow))/.001
  n.append((gradient.inverse().transposed()*normal).normalized())
  var t=src[Mesh.ARRAY_TANGENT]
  var v=to_local.basis*Vector3(t[4*i],t[4*i+1],t[4*i+2])
  v=(gradient*v).normalized()
  tan.append_array(PackedFloat32Array([v.x,v.y,v.z,t[4*i+3]]))
  uv.append(src[Mesh.ARRAY_TEX_UV][i])
  # Keep extension of the upper arm out of the broad forearm muscles.
  # Tiny shoulder weights pull a visible dent through the elbow on a thrust.
  # Use the source coordinates for weights, independent of forearm length.
  var along=local.dot(axis)
  along+=1.6*maxf(0.,along-.315)
  if along>.425:
   var extension=smoothstep(.425,.502,along)
   bones.append_array(PackedInt32Array([1,18,0,0]))
   weights.append_array(PackedFloat32Array([1.-extension,extension,0.,0.]))
   continue
  var blend=smoothstep(.185,.32,along)
  for k in 4:
   var j=slots[src[Mesh.ARRAY_BONES][4*i+k]]
   bones.append(maxi(0,j))
   var w=src[Mesh.ARRAY_WEIGHTS][4*i+k]/sum if j>=0 else 0.
   if j==1:
    w*=blend
   weights.append(w)
  var base=weights.size()-4
  var total=weights[base]+weights[base+1]+weights[base+2]+weights[base+3]
  assert(total>0.)
  for k in 4: weights[base+k]/=total
 var f=src[Mesh.ARRAY_INDEX]
 for j in range(0,f.size(),3):
  var a=mapping[f[j]]
  var b=mapping[f[j+1]]
  var c=mapping[f[j+2]]
  if mini(a,mini(b,c))>=0:
   idx.append(a)
   idx.append(b)
   idx.append(c)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=p
 arrays[Mesh.ARRAY_NORMAL]=n
 arrays[Mesh.ARRAY_TANGENT]=tan
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_BONES]=bones
 arrays[Mesh.ARRAY_WEIGHTS]=weights
 arrays[Mesh.ARRAY_INDEX]=idx
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.set_meta("rest",rest)
 mesh.set_meta("names",names)
 out.set_meta(side,mesh)
 print(side," ",p.size()," verts, ",idx.size()/3," triangles, wrist to elbow ",snappedf(rest[1].length()*100.,.01)," cm")
