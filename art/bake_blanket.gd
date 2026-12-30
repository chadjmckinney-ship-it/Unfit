extends SceneTree
# Weaves Seven's blanket: bands of clay, salt and glass blue, with a knotted fringe at each end.
# godot --headless --path . -s res://art/bake_blanket.gd   ->   models/seven_blanket.res
const WIDE=1.08
const LONG=2.06
const BANDS=[["8f4a2e",.10],["d9c6a2",.035],["8f4a2e",.045],["2f6f78",.05],["d9c6a2",.02],["b4643c",.17],["d9c6a2",.02],["2f6f78",.028],["d9c6a2",.02],["b4643c",.10]]
var cloth
var sheet

func _init():
 make()
 sheet.surface_set_material(0,cloth)
 print("BLANKET ",error_string(ResourceSaver.save(sheet,"res://models/seven_blanket.res",ResourceSaver.FLAG_COMPRESS)))
 quit()

# Half the bands, mirrored about the middle
func band(v):
 var a=absf(v*2.-1.)
 var at=0.
 var total=0.
 for b in BANDS: total+=b[1]
 for b in BANDS:
  at+=b[1]/total
  if 1.-a<=at: return Color(b[0])
 return Color(BANDS[-1][0])

func make():
 var noise=FastNoiseLite.new()
 noise.seed=7
 noise.frequency=.021
 var w=256
 var h=512
 var dye=Image.create(w,h,false,Image.FORMAT_RGB8)
 var bump=Image.create(w,h,false,Image.FORMAT_L8)
 for y in h:
  var base=band((y+.5)/h)
  for x in w:
   var over=(x/2+y/2)%2==0
   var worn=noise.get_noise_2d(x,y)*.13+noise.get_noise_2d(x*7,y*7)*.08
   dye.set_pixel(x,y,base*(.93 if over else .74)*(1.+worn))
   bump.set_pixel(x,y,Color.WHITE*(.78 if over else .32))
 bump.convert(Image.FORMAT_RGB8)
 bump.bump_map_to_normal_map(1.6)
 cloth=StandardMaterial3D.new()
 for image in [dye,bump]: image.generate_mipmaps()
 cloth.albedo_texture=ImageTexture.create_from_image(dye)
 cloth.normal_enabled=true
 cloth.normal_texture=ImageTexture.create_from_image(bump)
 cloth.roughness=.94
 cloth.metallic_specular=.2
 cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(0)
 var nx=18
 var nz=34
 for j in nz+1:
  for i in nx+1:
   var u=float(i)/nx
   var v=float(j)/nz
   var p=Vector3((u-.5)*WIDE,0,(v-.5)*LONG)
   # Soft creases, flat where she lies, edges down on the ground
   var edge=minf(minf(u,1.-u)*WIDE,minf(v,1.-v)*LONG)
   var out=smoothstep(.18,.5,absf(p.x)*1.1)
   p.y=.012+.024*smoothstep(0.,.05,edge)+out*(.017*sin(p.z*9.3+p.x*4.)+.012*sin(p.z*17.+1.7))*smoothstep(0.,.1,edge)
   p.x+=.012*sin(p.z*6.1)*absf(p.x)*2.
   st.set_uv(Vector2(u,v))
   st.add_vertex(p)
 for j in nz:
  for i in nx:
   var a=j*(nx+1)+i
   for k in [a,a+1,a+nx+1,a+1,a+nx+2,a+nx+1]: st.add_index(k)
 # Fringe
 var start=(nx+1)*(nz+1)
 for side in [-1.,1.]:
  for i in 27:
   var x=(i/26.-.5)*WIDE*.98
   var z=side*LONG*.5
   var lean=.012*sin(i*2.3)
   for p in [Vector3(x-.009,.016,z),Vector3(x+.009,.016,z),Vector3(x+lean,.01,z+side*.075)]:
    st.set_uv(Vector2(.5,.13))
    st.add_vertex(p)
   for k in 3: st.add_index(start+k)
   start+=3
 st.generate_normals()
 st.generate_tangents()
 sheet=st.commit()
