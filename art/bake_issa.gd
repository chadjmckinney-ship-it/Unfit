extends SceneTree
# godot --headless --path . -s art/bake_issa.gd -- <Issa_LiveWire_02.glb>
# Convert the GLB once. Play.cmd needs no editor import or external textures.
const OUT="res://models/issa.res"
const FPS=24.
const Hands=preload("res://art/issa_hands.gd")
# Sole offsets in metres, measured from the lowest point in each source take.
const FLOOR={"Idle_7":.0285,"Idle_6":.0335,"Hand_on_Hip_Gesture":.031,
 "Walking":-.016,"Walking_Woman":-.022,"Running":-.015,
 "Sit_Cross_Legged":.047,"Sit_to_Stand_Transition_F":.041}
var bones=[]
var index={}
var textures={}

func _initialize(): bake.call_deferred()

func bone(key,parent,p):
 index[key]=bones.size()
 bones.append([key,parent,p])

# Keep the rescue poses in model axes. Strip the Mixamo bind rotation on
# each side of a local rotation so the rest pose has identity rotations.
func motions(sk,player):
 var rest=[]
 for i in sk.get_bone_count():
  var at=sk.get_bone_global_rest(i)
  bone(sk.get_bone_name(i).trim_prefix("mixamorig_"),sk.get_bone_parent(i),at.origin)
  rest.append(at.basis.get_rotation_quaternion())
 var clips={}
 for key in player.get_animation_list():
  var anim=player.get_animation(key)
  var count=roundi(anim.length*FPS)+1
  var frames=[]
  var roots=PackedVector3Array()
  for f in count:
   var frame=[]
   frame.resize(rest.size())
   frame.fill(Quaternion.IDENTITY)
   frames.append(frame)
  for track in anim.get_track_count():
   var i=sk.find_bone(anim.track_get_path(track).get_concatenated_subnames())
   assert(i>=0)
   match anim.track_get_type(track):
    Animation.TYPE_POSITION_3D:
     assert(i==index.Hips)
     for f in count:
      roots.append(anim.position_track_interpolate(track,f/FPS)+Vector3.UP*FLOOR[key])
    Animation.TYPE_ROTATION_3D:
     var parent=sk.get_bone_parent(i)
     var before=rest[parent] if parent>=0 else Quaternion.IDENTITY
     for f in count:
      var q=anim.rotation_track_interpolate(track,f/FPS)
      frames[f][i]=(before*q*rest[i].inverse()).normalized()
  assert(roots.size()==count)
  clips[key]={"frames":frames,"roots":roots}
 return clips

# The fingers follow Seven's in the same takes. See issa_hands.gd.
func fingers(clips):
 Hands.joints(bones,index)
 var her=load("res://models/seven.scn").instantiate()
 root.add_child(her)
 var sk=her.find_children("*","Skeleton3D",true,false)[0]
 var player=her.find_children("*","AnimationPlayer",true,false)[0]
 player.playback_default_blend_time=0.
 for key in clips:
  var from=Hands.OTHER.get(key,key)
  player.play(from)
  var length=player.get_animation(from).length
  for f in clips[key].frames.size():
   player.seek(minf(f/FPS,length-.0001) if from==key else 0.,true)
   Hands.pose(Hands.bends(sk),clips[key].frames[f],index)
 her.free()

func pack_material(mat):
 mat.metallic_specular=.24
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 for prop in ["albedo_texture","normal_texture","roughness_texture","metallic_texture"]:
  var tex=mat.get(prop)
  if not tex: continue
  if not textures.has(tex):
   var im=tex.get_image().duplicate()
   if im.is_compressed(): im.decompress()
   im.convert(Image.FORMAT_RGB8)
   im.generate_mipmaps()
   im.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC)
   textures[tex]=ImageTexture.create_from_image(im)
  mat.set(prop,textures[tex])

# The Meshy head is rigid. Give the chin and both ear fins the procedural
# joints used by speech and the cold pose. Leave the eye sockets alone.
func fit_head(a):
 var points=a[Mesh.ARRAY_VERTEX]
 var ids=a[Mesh.ARRAY_BONES]
 var weights=a[Mesh.ARRAY_WEIGHTS]
 for i in points.size():
  var p=points[i]
  if p.y<1.61: continue
  var j=i*4
  var ear=smoothstep(.073,.106,absf(p.x))*smoothstep(1.685,1.73,p.y)
  var chin=(1.-smoothstep(1.673,1.685,p.y))*smoothstep(1.614,1.65,p.y)
  chin*=smoothstep(.014,.073,p.z)*(1.-smoothstep(.033,.064,absf(p.x)))
  if maxf(chin,ear)<=0.: continue
  ids[j]=index.Head
  ids[j+1]=index.jaw if chin>ear else index["fin1" if p.x>0. else "fin-1"]
  weights[j+1]=maxf(chin,ear)
  weights[j]=1.-weights[j+1]
  weights[j+2]=0.
  weights[j+3]=0.
 a[Mesh.ARRAY_BONES]=ids
 a[Mesh.ARRAY_WEIGHTS]=weights

func body_mesh(mesh):
 var a=mesh.surface_get_arrays(0)
 var mat=mesh.surface_get_material(0)
 pack_material(mat)
 fit_head(a)
 Hands.skin(a,bones,index)
 var model=ImporterMesh.new()
 model.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},mat)
 model.generate_lods(60.,25.,[])
 return model.get_mesh()

func bake():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:
  push_error("Supply the path to Issa_LiveWire_02.glb after --")
  quit(1)
  return
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var err=doc.append_from_file(args[0],state)
 if err!=OK:
  push_error(error_string(err))
  quit(err)
  return
 var scene=doc.generate_scene(state)
 root.add_child(scene)
 var sk=scene.find_children("*","Skeleton3D",true,false)[0]
 var player=scene.find_children("*","AnimationPlayer",true,false)[0]
 var clips=motions(sk,player)
 fingers(clips)
 bone("jaw",index.Head,Vector3(0,1.689,.011))
 for s in [-1,1]: bone("fin"+str(s),index.Head,Vector3(.076*s,1.727,-.035))
 var model
 var parts={}
 for obj in scene.find_children("*","MeshInstance3D",true,false):
  var mesh=obj.mesh
  for i in obj.skin.get_bind_count(): assert(obj.skin.get_bind_bone(i)==i)
  if obj.find_blend_shape_by_name("Blink_Lower")>=0:
   mesh.surface_get_material(0).vertex_color_use_as_albedo=true
   parts.lids=mesh
  elif obj.find_blend_shape_by_name("GazeX_Lower_R")>=0:
   parts.eyes=mesh
  elif mesh.surface_get_material(0).albedo_texture:
   model=body_mesh(mesh)
  else:
   var mat=mesh.surface_get_material(0)
   mat.vertex_color_use_as_albedo=true
   # The earring follows the base of her right fin.
   var a=mesh.surface_get_arrays(0)
   var ids=a[Mesh.ARRAY_BONES]
   ids.fill(index["fin-1"])
   a[Mesh.ARRAY_BONES]=ids
   parts.pendant=ArrayMesh.new()
   parts.pendant.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
   parts.pendant.surface_set_material(0,mat)
 assert(model and parts.eyes.get_blend_shape_count()==8 and parts.lids.get_blend_shape_count()==2 and parts.pendant)
 assert(clips.size()==FLOOR.size() and index.Hips==0)
 model.resource_name="Issa - Live Wire 02"
 for key in parts: model.set_meta(key,parts[key])
 model.set_meta("bones",bones)
 model.set_meta("clips",clips)
 model.set_meta("fps",FPS)
 err=ResourceSaver.save(model,OUT,ResourceSaver.FLAG_COMPRESS)
 print("Issa Live Wire 02 ",error_string(err)," ",bones.size()," bones, ",clips.keys())
 scene.free()
 quit(err)
