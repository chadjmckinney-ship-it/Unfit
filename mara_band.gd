extends Node3D
# The emergency link stays with the left wrist, including during the rescue.
var screen
var speaking=false

func finish(tint,metal=.0,rough=.65):
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(tint)
 mat.metallic=metal
 mat.roughness=rough
 return mat

func piece(mesh,mat):
 var o=MeshInstance3D.new()
 o.mesh=mesh
 o.material_override=mat
 o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(o)
 return o

func strap(z,width,radius,mat):
 var mesh=CylinderMesh.new()
 mesh.radial_segments=48
 mesh.top_radius=radius+(z-width*.5-.064)*.17
 mesh.bottom_radius=radius+(z+width*.5-.064)*.17
 mesh.height=width
 var o=piece(mesh,mat)
 o.rotation.x=-PI/2
 o.position=Vector3(0,.001,z)

func plate(at,w,d,h,bevel,mat):
 # Chamfered corners and a small bevel around the top of the housing.
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rim=[]
 for corner in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
  for j in 5:
   var a=corner.angle()+(j-2)*PI/8
   rim.append(Vector3(corner.x*(w*.5-bevel)+cos(a)*bevel,0,corner.y*(d*.5-bevel)+sin(a)*bevel))
 for i in rim.size():
  var a=rim[i]
  var b=rim[(i+1)%rim.size()]
  var c=a*.94+Vector3.UP*h
  var e=b*.94+Vector3.UP*h
  var f=a+Vector3.UP*h*.74
  var g=b+Vector3.UP*h*.74
  for v in [a,g,f,a,b,g,f,e,c,f,g,e,c,e,Vector3.UP*h]:
   st.set_uv(Vector2(v.x/w+.5,v.z/d+.5))
   st.add_vertex(v)
 st.generate_normals()
 var o=piece(st.commit(),mat)
 o.position=at
 return o

func _init():
 var rubber=finish("242830",.09,.82)
 var rim=finish("737777",.72,.34)
 var case=finish("414952",.62,.46)
 var orange=finish("d26a32",.34,.48)
 strap(.064,.062,.052,rubber)
 for s in [-1,1]:
  strap(.064+s*.027,.004,.053,orange)
  strap(.064+s*.031,.003,.052,case)
 plate(Vector3(0,.038,.064),.072,.079,.016,.013,rubber)
 plate(Vector3(0,.050,.064),.068,.078,.009,.011,rim)
 plate(Vector3(0,.056,.064),.064,.074,.006,.009,case)
 plate(Vector3(.034,.048,.057),.008,.022,.008,.003,orange)
 for s in [-1,1]:
  plate(Vector3(-.034,.048,.064+s*.014),.007,.015,.007,.003,rim)
 screen=ShaderMaterial.new()
 screen.shader=preload("res://mara_band.gdshader")
 plate(Vector3(0,.061,.064),.056,.066,.002,.007,screen)
 # Flare the cuff around the wrist while keeping the screen compact.
 for o in get_children():
  if o.mesh is CylinderMesh:
   o.transform=o.transform.scaled(Vector3(2.02,2.02,1.23))
  else:
   o.transform=o.transform.scaled(Vector3(1.43,1.43,1.23))
   o.position.y+=.029

func update_link(game):
 var active=game.message_time>0. and game.channel.begins_with("MARA")
 if speaking!=active:
  speaking=active
  screen.set_shader_parameter("talking",active)
 screen.set_shader_parameter("health",clampf(game.combat.health/game.combat.max_health(),0.,1.))
