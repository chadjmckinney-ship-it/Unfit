extends "res://cabin_furniture.gd"

# Static stonework, flexible bellows and the finished ingot have independent
# meshes. Each batch is built once per world, including the catalog preview.
var shapes={}
var rng=RandomNumberGenerator.new()
const CENTER=Vector3(.33,0.,-.13)

func build(b,parent,preview):
 if meshes.is_empty():
  rng.seed=45212
  for pair in [["oak","wall_log_b"],["heart","wall_log_c"],["peg","wood_dark"]]:
   var mat=b.pbr_mats[pair[1]].duplicate()
   mat.set_shader_parameter("furniture_uv",true)
   finishes[pair[0]]=mat
  finishes.stone=b.world.flora.rock_mat
  finishes.leather=b.pbr_mats.hide_pelt.duplicate()
  finishes.leather.albedo_color=Color("670909")
  finishes.leather.roughness=.96
  finishes.leather.metallic_specular=.16
  finishes.leather.uv1_scale=Vector3.ONE*2.3
  finishes.resin=_finish("d28838",.61)
  finishes.soot=_finish("251d25",.96)
  finishes.iron=_finish("c3845d",.46,.52)
  finishes.ember=_finish("4b150b",.96)
  finishes.ember.emission_enabled=true
  finishes.ember.emission=Color("f93809")
  finishes.ember.emission_energy_multiplier=1.4
  finishes.hot=finishes.ember.duplicate()
  finishes.hot.emission=Color("ff8016")
  finishes.hot.emission_energy_multiplier=2.4
  masonry()
  trestle()
  batch("Hearth")
  bellows()
  batch("Bellows")
  _board("iron",Vector3(.47,.536,.58),Vector3(.308,.084,.126),.015,Vector3.ZERO,.88)
  batch("Ingot")
  for i in 59:
   var p=Vector3(.33+rng.randf_range(-.25,.25),rng.randf_range(.48,.524),rng.randf_range(-.06,.34))
   rock(p,Vector3(.085,.061,.081),rng.randf()*TAU,"hot" if i%4==1 else "ember")
  batch("Embers")
 for key in ["Hearth","Bellows","Ingot"]:
  var m=MeshInstance3D.new()
  m.mesh=meshes[key]
  m.name=key
  if key=="Bellows": m.position=Vector3(-.545,.61,-.09)
  if key=="Ingot": m.visible=false
  parent.add_child(m)
 if preview: return
 var fire=Node3D.new()
 fire.name="Fire"
 fire.visible=false
 parent.add_child(fire)
 var coals=MeshInstance3D.new()
 coals.mesh=meshes.Embers
 fire.add_child(coals)
 var glow=OmniLight3D.new()
 glow.name="Glow"
 glow.position=Vector3(.33,.717,.385)
 glow.omni_range=2.55
 glow.light_color=Color("ff812b")
 fire.add_child(glow)
 plume(fire,true)
 plume(fire,false)

func batch(key):
 var mesh=ArrayMesh.new()
 for tone in surfaces:
  var st=surfaces[tone]
  st.set_material(finishes[tone])
  st.index()
  st.commit(mesh)
 surfaces.clear()
 meshes[key]=mesh

func fit(rec):
 for key in ["Bellows","Ingot"]:
  var part=rec.node.get_node(key)
  if not shapes.has(key):
   shapes[key]=preload("res://surface_collision.gd").from_faces(part.mesh.get_faces())
  var body=StaticBody3D.new()
  body.name="Solid"
  body.collision_layer=2 if part.visible else 0
  body.collision_mask=0
  body.set_meta("piece",rec)
  part.add_child(body)
  preload("res://surface_collision.gd").attach(body,shapes[key])

# Bevelled, uneven courses with staggered joints and a clear firebox.
func masonry():
 for course in 9:
  var y=.08+.158*course
  var radius=[.47,.47,.46,.46,.45,.43,.375,.307,.242][course]
  var count=[11,12,11,10,10,11,10,9,8][course]
  var open=course in [3,4]
  var gap=.77 if open else 0.
  var step=(TAU-gap*2.)/count
  for j in count:
   var a=gap+(j+.5)*step+(0. if open else course*.44)
   var loc=CENTER+Vector3(sin(a)*radius,y+rng.randf_range(-.023,.023),cos(a)*radius)
   rock(loc,Vector3(2.*(radius+.1)*tan(step*.5)*1.01,rng.randf_range(.184,.229),rng.randf_range(.222,.294)),a+rng.randf_range(-.085,.085))
 rock(Vector3(.33,.869,.313),Vector3(.89,.203,.353),.012)
 for i in 2:
  for j in 3:
   rock(Vector3(.014+i*.618,.078+j*.14,.44),Vector3(.29,.17,.47),.06*i)
 rock(Vector3(.33,.372,.466),Vector3(1.116,.188,.59),0.)
 _board("soot",Vector3(.33,.437,.01),Vector3(.81,.076,.71),.016)
 for i in 43:
  rock(Vector3(.33+rng.randf_range(-.27,.27),.497,rng.randf_range(-.12,.32)),Vector3(.09,.076,.092),rng.randf()*TAU,"soot")
 # Carved bed with a recessed, dark ingot mould in the front lip.
 _board("stone",Vector3(.33,.453,.526),Vector3(1.06,.086,.427),.032)
 _board("soot",Vector3(.47,.498,.58),Vector3(.325,.009,.146))
 for z in [.471,.689]:
  _board("stone",Vector3(.47,.506,z),Vector3(.408,.039,.066),.012)
 for x in [.286,.654]:
  _board("stone",Vector3(x,.506,.58),Vector3(.048,.039,.163),.01)

func rock(center,dim,angle,key="stone"):
 var rings=[]
 var rot=Basis(Vector3.UP,angle)
 for row in 4:
  var ring=[]
  for i in 8:
   var a=TAU*(i+.5)/8.
   var rim=Vector3(clampf(sin(a)*1.7,-1.,1.),0.,clampf(cos(a)*1.7,-1.,1.))
   rim*=rng.randf_range(.86,1.09)*[.72,1.,1.,.705][row]
   rim.y=[-1.,-.615,.53,1.][row]+rng.randf_range(-.09,.09)
   ring.append(center+rot*(rim*dim*.5))
  rings.append(ring)
 skin(key,rings)

func skin(key,rings):
 var st=_surface(key)
 for j in rings.size():
  for i in rings[j].size():
   var a=rings[j][i-1]
   var b=rings[j][i]
   if j:
    var c=rings[j-1][i]
    var d=rings[j-1][i-1]
    triangle(st,d,a,c)
    triangle(st,c,a,b)
   if i>=2:
    if j==0: triangle(st,rings[j][0],a,b)
    elif j==rings.size()-1: triangle(st,rings[j][0],b,a)

func triangle(st,a,b,c):
 var n=(c-a).cross(b-a).normalized()
 for v in [a,b,c]:
  st.set_normal(n)
  st.set_uv(Vector2(v.x,v.y))
  st.set_uv2(Vector2.ZERO)
  st.add_vertex(v)

func trestle():
 for z in [-.31,.13]:
  for x in [-.77,-.36]:
   _board("heart",Vector3(x,.286,z),Vector3(.079,.58,.085),.011,Vector3(0,0,.12*signf(-x-.5)))
   _pin("peg",Vector3(x,.48,z-.07),Vector3(x,.48,z+.075),.018)
  _board("oak",Vector3(-.555,.49,z),Vector3(.625,.093,.087),.01)
  _board("oak",Vector3(-.57,.278,z),Vector3(.57,.071,.069),.008,Vector3(0,0,.8))
  for i in 3:
   var x=-.778+i*.019
   _pin("leather",Vector3(x,.44,z+.063),Vector3(x+.04,.55,z+.063),.011)
 for x in [-.77,-.36]:
  _board("oak",Vector3(x,.55,-.09),Vector3(.105,.076,.61),.01)
 _board("heart",Vector3(-.55,.603,-.09),Vector3(.67,.06,.405),.015)
 _board("oak",Vector3(-.852,.601,-.09),Vector3(.252,.044,.118),.013)
 _pin("oak",Vector3(-.25,.684,-.09),Vector3(-.05,.684,-.09),.082)
 for j in 3:
  var a=Vector3(-.224+.021*j,.684,-.09)
  _pin("resin",a,a+Vector3.RIGHT*.012,.088)

func bellows():
 var rings=[]
 for i in 9:
  var ring=[]
  var fold=1. if i%2==1 else .842
  for j in 20:
   var a=TAU*j/20.
   var x=sin(a)*.35*fold
   ring.append(Vector3(x,(.336-.61*x)*i/8.,cos(a)*.235*fold*(1.-x)))
  rings.append(ring)
 skin("leather",rings)
 _board("oak",Vector3(0,.354,0),Vector3(.747,.052,.366),.014,Vector3(0,0,-.544))
 _board("heart",Vector3(-.326,.561,0),Vector3(.224,.055,.12),.015,Vector3(0,0,-.544))
 for side in [-1.,1.]:
  for j in 12:
   var a=j*.224*side+(.23*side)
   var x=sin(a)*.35*.848
   var p=Vector3(x,.326-.61*x,cos(a)*.235*.867*(1.-x))
   _pin("resin",p,p+Vector3(.014,.014,.005),.005,5)

func plume(parent,smoke):
 var p=CPUParticles3D.new()
 p.position=Vector3(.33,1.45,-.13) if smoke else Vector3(.33,.54,.26)
 p.amount=15 if smoke else 24
 p.lifetime=2.35 if smoke else .54
 p.direction=Vector3.UP
 p.spread=16. if smoke else 24.
 p.gravity=Vector3(.16,.065,0) if smoke else Vector3(0,-1.,.46)
 p.initial_velocity_min=.28 if smoke else .56
 p.initial_velocity_max=.49 if smoke else 1.14
 p.scale_amount_min=.11 if smoke else .006
 p.scale_amount_max=.25 if smoke else .014
 p.mesh=QuadMesh.new()
 var mat=StandardMaterial3D.new()
 mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 mat.billboard_keep_scale=true
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 var tex=GradientTexture2D.new()
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(.5,0)
 tex.gradient=Gradient.new()
 tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
 mat.albedo_texture=tex
 p.mesh.material=mat
 p.color_ramp=Gradient.new()
 p.color_ramp.colors=PackedColorArray([Color("6652548f"),Color("ada29800")] if smoke else [Color("ffef81"),Color("ff710000")])
 p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(p)
