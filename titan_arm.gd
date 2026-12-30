extends Skeleton3D
# A continuous skinned arm for each side, derived from the full Titan GLB.
# Local Z runs down the grip from the index to the little finger. +Y points
# back to the elbow. The two hands have their own original weights and pivots.
const MODEL=preload("res://models/titan_arms.res")
const LIMIT=deg_to_rad(17.)
# A pole carried from underneath: its radius at the grip wrap, how far it lies
# diagonally across the palm, and how deep the palm and each finger joint are.
const POLE=.0243
const SLANT=.20
const PALM=.024
const PADS=[.018,.014,.011]
# No joint bends backwards. Knuckle, middle and end joint fold this far at most.
const FOLDS=[90.,110.,80.]
# The grips that lay every finger against a handle: the handle's radius where the hand
# sits, and how far it lies diagonally across the palm. A maul's haft sits squarer
# in the hands at rest (haft) than as the blow lands (haft_blow). A one-handed helve
# hangs square to the forearm while it is only carried (helve). Set for a blow it lies
# so that, with the wrist straight, its head sits 30 degrees above the forearm (helve_blow).
# A scythe's snath is thin. The right hand, up the shaft, holds it squarer carried (snath)
# than through the cut (snath_blow). The left hand, on its end, is the other way about (butt).
# A spear held in one hand lies in the fist as a helve set for a blow does, its point 30
# degrees above the forearm (lance). Across the body on guard it lies square (lance_blow).
# The rear hand on a pole holds it the same way (rear).
# A crossbow's fore end lies in the palm of the hand beneath it (stock).
const WRAPS={"carry":[POLE,SLANT],"haft":[.034,.6],"haft_blow":[.034,1.],"helve":[.036,-.12],"helve_blow":[.036,.87],"snath":[.022,.5],"snath_blow":[.022,.65],"butt":[.022,.8],"butt_blow":[.022,.65],"lance":[.027,.87],"lance_blow":[.027,-.12],"rear":[POLE,.87],"stock":[.0365,.22]}
static var skin_material
var surface=MeshInstance3D.new()
var rest
var sign_x
var axis
var wrist_angle=0.
var elbow=Vector3.ZERO
var wrist_frame=Transform3D.IDENTITY
var grip_point=Vector3.ZERO
var grip_name=""
var poses={}

func _init(side):
 sign_x=1. if side=="r" else -1.
 var mesh=MODEL.get_meta("Right" if side=="r" else "Left")
 rest=mesh.get_meta("rest")
 axis=rest[1].normalized()
 var names=mesh.get_meta("names")
 for i in names.size():
  add_bone(names[i])
  # Two branches from the wrist. The forearm follows the elbow while
  # the hand stays anchored on the tool even when the elbow moves.
  var parent=-1
  if i==1: parent=0
  if i>=3: parent=2 if i%3==0 else i-1
  if i==18: parent=1
  if parent>=0: set_bone_parent(i,parent)
  var frame=Transform3D(Basis.IDENTITY,rest[i])
  if i in [1,18]: frame.basis=Basis(Quaternion(Vector3.UP,axis))
  if parent>=0: frame=get_bone_global_rest(parent).affine_inverse()*frame
  set_bone_rest(i,frame)
 reset_bone_poses()
 if not skin_material:
  var mat=StandardMaterial3D.new()
  mat.albedo_texture=ImageTexture.create_from_image(MODEL.get_meta("albedo"))
  mat.normal_enabled=true
  mat.normal_texture=ImageTexture.create_from_image(MODEL.get_meta("normal"))
  mat.normal_scale=.72
  mat.roughness=.61
  mat.metallic_specular=.22
  mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  skin_material=mat
 surface.mesh=mesh
 surface.material_override=skin_material
 surface.skin=create_skin_from_rest_transforms()
 surface.skeleton=NodePath("..")
 surface.extra_cull_margin=1.1
 add_child(surface)
 for key in ["shaft","spear","narrow","wide","trigger","string","pouch","guard","support","carry","haft","haft_blow","helve","helve_blow","snath","snath_blow","butt","butt_blow","lance","lance_blow","rear","stock"]:
  poses[key]=pose_for(key)

func pose_for(key):
 # Bend each phalanx toward a tangent around the grip, accounting for
 # differences in the source knuckle positions and the splay of each digit.
 var angles=[60.,124.,185.]
 var radius=.026
 var thumb=[Vector3(-30,23,33),Vector3(3,40,19),Vector3(31,20,-7)]
 match key:
  "spear":
   # Wrap over the top, then point forward along the inside of the shaft.
   thumb=[Vector3(-41,68,74),Vector3(-65,70,18),Vector3(-49,38,-5)]
  "narrow","trigger":
   radius=.021
   angles=[63.,132.,194.]
   thumb=[Vector3(-28,23,31),Vector3(6,40,16),Vector3(31,19,-5)]
  "wide":
   radius=.032
   angles=[55.,117.,173.]
   thumb=[Vector3(-28,24,33),Vector3(1,38,23),Vector3(32,20,-6)]
  "guard":
   radius=.012
   angles=[74.,161.,235.]
  "support":
   radius=.064
   angles=[26.,53.,82.]
   thumb=[Vector3(-33,28,13),Vector3(-22,36,19),Vector3(-8,28,20)]
  "pouch","string":
   radius=.012 if key=="pouch" else .006
   angles=[68.,151.,231.]
   thumb=[Vector3(-31,25,30),Vector3(-6,32,23),Vector3(22,22,-3)]
  "carry","haft","haft_blow","helve","helve_blow","snath","snath_blow","butt","butt_blow","lance_blow":
   # Up the near side of the handle and over the top, ahead of the forefinger.
   thumb=[Vector3(-78,58,24),Vector3(-15,85,53),Vector3(0,91,-42)]
  "lance","rear","stock":
   # Over the top, then forward along the inside of the shaft, however far the shaft
   # lies across the palm. Each joint's direction is given as the shaft sees it.
   var lie=WRAPS[key][1]
   thumb=[]
   for along in [Vector3(-.20,-.22,-.955),Vector3(-.12,-.18,-.976),Vector3(.05,-.08,-.995)]:
    thumb.append(Vector3(-along.y*sin(lie)+along.z*cos(lie),-along.y*cos(lie)-along.z*sin(lie),-along.x))
 var offset=Vector3(sign_x*(radius+.037),.124,.042)
 if key=="support": offset.y=.112
 if key in ["string","pouch"]: offset=Vector3(sign_x*.066,.143,.097)
 # A wrapped handle rests on the palm at the base of the fingers.
 var wrap=WRAPS.get(key,[0.,0.])
 if WRAPS.has(key): offset=Vector3(sign_x*(wrap[0]+PALM),.130,.042)
 var rotations=[]
 for i in 5:
  var prev=Basis.IDENTITY
  # Where this finger's knuckle and the handle's centre sit in the plane the finger curls in
  var joint=Vector2(-rest[3+i*3].y,-sign_x*rest[3+i*3].x)
  var centre=Vector2(offset.y-(rest[3+i*3].z+offset.z)*tan(wrap[1]),wrap[0]+PALM)
  var bent=0.
  for j in 3:
   var k=3+i*3+j
   var from=rest[k+1]-rest[k] if j<2 else rest[k]-rest[k-1]
   var a=angles[j]+[0.,-6.,-1.,-7.,0.][i]
   var spread=[-.025,.045,-.06,-.09,0.][i]
   if WRAPS.has(key) and i<4:
    # Lay each joint of the finger against the handle, wrapping up the far side and over the top.
    var to=centre-joint
    var touch=wrap[0]+PADS[j]
    a=rad_to_deg(to.angle()-(asin(touch/to.length()) if to.length()>touch else PI*.5))
    a=clampf(fposmod(a-bent+180.,360.)+bent-180.,bent,bent+FOLDS[j])
    # Under a fore end they come up its side and stop short of the top, clear of the string
    if key=="stock": a=minf(a,[58.,88.,97.][j])
    bent=a
    joint+=Vector2.from_angle(deg_to_rad(a))*from.length()*(1. if j<2 else .88)
   if key=="trigger" and i==1:
    a=[42.,103.,182.][j]
    spread=-.12
   if key in ["string","pouch"] and i==1:
    a=[41.,117.,202.][j]
    spread=-.12
   if key=="string" and i==0: a=[48.,127.,212.][j]
   var target=Vector3(spread,cos(deg_to_rad(a)),sin(deg_to_rad(a)))
   if i==4: target=thumb[j]
   var d=Vector3(-sign_x*target.z,-target.y,target.x).normalized()
   var turn=Basis(Quaternion((prev*from).normalized(),d))
   rotations.append((prev.inverse()*turn*prev).orthonormalized().get_rotation_quaternion())
   prev=turn*prev
 return {"rot":rotations,"offset":offset}

func hold(at,key,shoulder,straight,release,guide,guard=0.,give=LIMIT,blow=0.):
 grip_point=at.origin
 grip_name=key
 var grip=poses[key]
 for i in 15:
  var q=grip.rot[i]
  # A grip that has a second shape for the moment a blow lands eases into it.
  if poses.has(key+"_blow"): q=q.slerp(poses[key+"_blow"].rot[i],blow)
  # Close the leading thumb around the shaft as the block comes up.
  if key=="spear" and i>=12: q=q.slerp(poses.shaft.rot[i],guard)
  if release>0.: q=q.slerp(Quaternion.IDENTITY,release)
  set_bone_pose_rotation(3+i,q)
 transform=Transform3D(at.basis,at*grip.offset)
 var natural=basis*axis
 var wish=(shoulder+guide-position).normalized()
 var angle=natural.angle_to(wish)
 var fore=natural if straight else natural.slerp(wish,minf(1.,give/maxf(.0001,angle))).normalized()
 wrist_angle=rad_to_deg(natural.angle_to(fore))
 var bend=Basis(Quaternion(axis,(basis.inverse()*fore).normalized()))
 set_bone_pose_rotation(0,bend.get_rotation_quaternion())
 elbow=position+fore*rest[1].length()
 # Bend the upper arm toward the shoulder, then extend past the elbow.
 var reach=shoulder-elbow
 var upper=(basis*bend).inverse()*reach.normalized()
 # Limit folding at the elbow while the weapon passes the camera.
 var angle_to_upper=axis.angle_to(upper)
 var target=axis.slerp(upper,minf(1.,.94/maxf(angle_to_upper,.0001)))
 var turn=Basis(Quaternion(axis,target))*get_bone_rest(1).basis
 var extra=clampf((reach.length()-rest[18].distance_to(rest[1]))/.077,1.,9.)
 set_bone_pose_rotation(1,turn.get_rotation_quaternion())
 set_bone_pose_scale(18,Vector3(1,extra,1))
 var x=(basis*bend*Vector3.RIGHT).normalized()
 var y=fore.cross(x).normalized()
 wrist_frame=Transform3D(Basis(y.cross(fore),y,fore),position)
