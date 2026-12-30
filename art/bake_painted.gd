extends SceneTree
# Packs an animal that art/painted.py made (its <name>.bin and two pictures) into models/<name>.res,
# with simpler versions for distance and the skin kept inside the model.
# Run: godot --headless --path . -s art/bake_painted.gd -- <folder> <name>...
# How many times the bare-muscle texture repeats in a metre once the hide is off
const REPEAT={"grimmaw":2.1,"strider":1.3,"relay":1.,"fleetling":3.,"shardback":4.2,"shardback_ball":4.2,"shell_guard":4.2,"ambermaw":1.6,"lanternback":1.5,"cinderling":4.,"hushcap":1.8,"hushcap_pack":2.,"mothercap":1.,"living_filter":1.,"heart_amber":1.,
 "mothers_thorn":1.,"heartbed":1.,"breathing_post":1.,"feeding_trough":1.,"feed_haunch":1.,"feed_emberroot":1.,"feed_resin":1.,"stormback":1.4,"weatherjack":3.4,"sicklefin":1.6,"saltbill":1.7,"glarewing":2.4}
# These never move, so they carry no bones
const STILL=["living_filter","heart_amber","mothers_thorn","heartbed","breathing_post","feeding_trough","feed_haunch","feed_emberroot","feed_resin"]
# Things you bump into, and about how many triangles are enough to do it with
const SOLID={"living_filter":5000,"heartbed":4000,"breathing_post":5000,"feeding_trough":3500}
func _init():
 var from=OS.get_cmdline_user_args()[0]
 for name in Array(OS.get_cmdline_user_args()).slice(1):
  var f=FileAccess.open("%s/%s.bin"%[from,name],FileAccess.READ)
  var d=JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
  var n=int(d.points)
  var take=func(k): return f.get_buffer(n*k*4).to_float32_array()
  var p=take.call(3)
  var q=take.call(3)
  var a=[]
  a.resize(Mesh.ARRAY_MAX)
  var P=PackedVector3Array()
  var N=PackedVector3Array()
  var rest=PackedFloat32Array()
  var faced=PackedByteArray()
  for i in n:
   P.append(Vector3(p[i*3],p[i*3+1],p[i*3+2]))
   N.append(Vector3(q[i*3],q[i*3+1],q[i*3+2]).normalized())
   var at=P[i]*REPEAT[name]
   rest.append_array([at.x,at.y,at.z,0.])
   for v in [N[i].x,N[i].y,N[i].z,1.]: faced.append(int(round(clampf(v*.5+.5,0.,1.)*255.)))
  a[Mesh.ARRAY_VERTEX]=P
  a[Mesh.ARRAY_NORMAL]=N
  a[Mesh.ARRAY_TANGENT]=take.call(4)
  var two=func():
   var raw=take.call(2)
   var out=PackedVector2Array()
   for i in n: out.append(Vector2(raw[i*2],raw[i*2+1]))
   return out
  a[Mesh.ARRAY_TEX_UV]=two.call()
  # Tint at half strength, and how open each point is to the light
  var c=take.call(4)
  var C=PackedColorArray()
  for i in n: C.append(Color(c[i*4]*.5,c[i*4+1]*.5,c[i*4+2]*.5,c[i*4+3]))
  a[Mesh.ARRAY_COLOR]=C
  a[Mesh.ARRAY_TEX_UV2]=two.call()
  a[Mesh.ARRAY_CUSTOM0]=rest
  a[Mesh.ARRAY_CUSTOM1]=faced
  a[Mesh.ARRAY_WEIGHTS]=take.call(4)
  a[Mesh.ARRAY_BONES]=f.get_buffer(n*16).to_int32_array()
  a[Mesh.ARRAY_INDEX]=f.get_buffer(int(d.corners)*4).to_int32_array()
  if name in STILL:
   a[Mesh.ARRAY_WEIGHTS]=null
   a[Mesh.ARRAY_BONES]=null
  var im=ImporterMesh.new()
  im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},null,"",(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
  im.generate_lods(60.,25.,[])
  var mesh=im.get_mesh()
  mesh.set_meta("bones",d.bones)
  var skin=[]
  for part in ["c","r"]:
   var pic=Image.new()
   pic.load_png_from_buffer(FileAccess.get_file_as_bytes("%s/%s_%s.png"%[from,name,part]))
   pic.generate_mipmaps()
   pic.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC)
   skin.append(pic)
  # How much of the sheet a metre of animal takes up, for skins you can see into
  var flat_=0.
  var true_=0.
  var ids=a[Mesh.ARRAY_INDEX]
  for i in range(0,ids.size(),3):
   var u=a[Mesh.ARRAY_TEX_UV]
   flat_+=absf((u[ids[i+1]]-u[ids[i]]).cross(u[ids[i+2]]-u[ids[i]]))
   true_+=(P[ids[i+1]]-P[ids[i]]).cross(P[ids[i+2]]-P[ids[i]]).length()
  mesh.set_meta("metre",sqrt(flat_/true_))
  mesh.set_meta("lod_count",im.get_surface_lod_count(0))
  if SOLID.has(name):
   # What you bump into: a lighter cut of the same shape, gaps between the roots and all
   var light=ids
   for i in im.get_surface_lod_count(0):
    if im.get_surface_lod_indices(0,i).size()/3>SOLID[name]: light=im.get_surface_lod_indices(0,i)
   var solid=PackedVector3Array()
   for i in light: solid.append(P[i])
   mesh.set_meta("solid",solid)
   print("SOLID ",solid.size()/3)
  if name=="mothercap":
   # What you bump into: a lighter cut of the same shape, without the lids that turn
   var light=ids
   for i in im.get_surface_lod_count(0):
    if im.get_surface_lod_indices(0,i).size()/3>9000: light=im.get_surface_lod_indices(0,i)
   var solid=PackedVector3Array()
   for i in range(0,light.size(),3):
    if a[Mesh.ARRAY_TEX_UV2][light[i]].x>2.5: continue
    for k in 3: solid.append(P[light[i+k]])
   mesh.set_meta("solid",solid)
   # The plates turn, so each is a dozen small blocks fitted to it, kept with the bone that carries them
   var plates={}
   for b in d.bones.size():
    if not d.bones[b][0].begins_with("lid"): continue
    var mine=PackedVector3Array()
    for i in n:
     if a[Mesh.ARRAY_TEX_UV2][i].x>2.5 and a[Mesh.ARRAY_BONES][i*4]==b: mine.append(P[i])
    var box=AABB(mine[0],Vector3.ZERO)
    for v in mine: box=box.expand(v)
    var cells={}
    for v in mine:
     var u=(v-box.position)/box.size
     var cell=Vector2i(mini(3,int(u.x*4.)),mini(3,int(u.y*4.)))
     if not cells.has(cell): cells[cell]=PackedVector3Array()
     cells[cell].append(v)
    var blocks=[]
    for cell in cells.values():
     var hull={}
     for k in 34:
      var h=1.-2.*(k+.5)/34.
      var way=Vector3(cos(k*2.39996)*sqrt(1.-h*h),h,sin(k*2.39996)*sqrt(1.-h*h))
      var far=cell[0]
      for v in cell:
       if v.dot(way)>far.dot(way): far=v
      hull[far]=true
     if hull.size()>3: blocks.append(PackedVector3Array(hull.keys()))
    plates[d.bones[b][0]]=blocks
   mesh.set_meta("plates",plates)
   print("PLATES ",plates.values().map(func(v): return v.size()))
   print("SOLID ",solid.size()/3)
  # Kept as pictures: a texture comes out empty when saved without a screen
  mesh.set_meta("skin",skin)
  var steps=[]
  for i in im.get_surface_lod_count(0): steps.append(im.get_surface_lod_indices(0,i).size()/3)
  print("BAKED ",name," ",ResourceSaver.save(mesh,"res://models/"+name+".res",ResourceSaver.FLAG_COMPRESS)," lods ",steps," ",snappedf(FileAccess.get_file_as_bytes("res://models/"+name+".res").size()/1048576.,.1)," MB")
 quit()
