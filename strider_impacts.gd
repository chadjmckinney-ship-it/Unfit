extends RefCounted
# Effects live under this Strider and have no collision. The two MultiMeshes are
# fixed pools shared by the running feet, kick, landing and impact wave.
const STRENGTH=2
var rng=RandomNumberGenerator.new()
var dust
var stones
var motes=[]
var ribbon
var rim
var wave_time=2.
var epicentre=Vector3.ZERO
var paint
var current=false
# The bright ring is for a wave that hurts you
var ring=true

func setup(b):
 if DisplayServer.get_name()=="headless": return
 rng.seed=2399
 var smoke=ShaderMaterial.new()
 smoke.shader=preload("res://strider_dust.gdshader")
 dust=pool(b,QuadMesh.new(),smoke,128*STRENGTH)
 var chip=SphereMesh.new()
 chip.radial_segments=6
 chip.rings=3
 chip.radius=.5
 chip.height=.77
 stones=pool(b,chip,b.w.paint("766059"),128*STRENGTH)
 paint=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true
 paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 paint.cull_mode=BaseMaterial3D.CULL_DISABLED
 ribbon=strip(b)
 rim=strip(b)

func strip(b):
 var node=MeshInstance3D.new()
 node.mesh=ImmediateMesh.new()
 node.material_override=paint
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 b.add_child(node)
 return node.mesh

func pool(b,mesh,mat,limit):
 var node=MultiMeshInstance3D.new()
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.mesh=mesh
 mm.instance_count=limit
 mm.visible_instance_count=0
 node.multimesh=mm
 node.material_override=mat
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 b.add_child(node)
 return mm

func impact_sound():
 # A short crack, low falling thump and delayed gravel rattle.
 var sample=AudioStreamWAV.new()
 sample.format=AudioStreamWAV.FORMAT_16_BITS
 sample.mix_rate=24000
 var data=PackedByteArray()
 data.resize(2*sample.mix_rate)
 var noise=RandomNumberGenerator.new()
 noise.seed=754
 var rumble=0.
 var phase=0.
 for i in sample.mix_rate:
  var t=float(i)/sample.mix_rate
  phase+=TAU*(45.+80.*exp(-t*25.))/sample.mix_rate
  var r=noise.randf_range(-1.,1.)
  rumble=lerpf(rumble,r,.11)
  var bass=(.69*sin(phase)+.21*sin(phase*1.98))*exp(-5.*t)
  var grit=r*.4*exp(-43.*t)+rumble*.85*exp(-3.6*t)*(.7+.3*sin(t*79.))
  var v=(bass+grit)*smoothstep(.0,.003,t)*(1.-smoothstep(.78,1.,t))
  data.encode_s16(i*2,int(31000.*clampf(v,-1.,1.)))
 sample.data=data
 return sample

func spray(b,pos,scale,outward=Vector3.ZERO):
 if not dust: return
 var at=b.w.ground(pos.x,pos.z)
 var count=roundi((6+b.w.quality*2)*scale)
 for i in count*STRENGTH:
  var rock=(i%count)%2==0
  var axis=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
  var vel=axis*rng.randf_range(.8,3.3)*scale+outward*(6. if rock else 8.)
  vel.y=rng.randf_range(2.1,4.2)*scale if rock else rng.randf_range(.56,1.5)*scale
  var size=rng.randf_range(.09,.23) if rock else rng.randf_range(1.35,2.6)
  motes.append({"at":at+axis*.24+Vector3.UP*.13,"vel":vel,"rock":rock,"age":0.,
   "life":rng.randf_range(.65,1.1),"size":size*scale,"seed":rng.randf()*65.})

func slam(b):
 if not dust: return
 epicentre=b.p
 wave_time=0.
 ring=true
 for side in [-1.,1.]:
  spray(b,b.p+b.face*2.4+b.face.cross(Vector3.UP)*1.42*side,2.1)
 # Carry the outer spray along the ground with the pressure front.
 for i in 12:
  var ray=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12.)
  spray(b,b.p+ray*2.8,.67,ray)

# All of it hitting the ground: dirt thrown out from under the whole length of it, and the grass laid flat around it
func crash(b,size):
 if not dust: return
 if size>=1.:
  epicentre=b.p
  wave_time=0.
  ring=false
 var across=b.face.cross(Vector3.UP)
 for i in 5:
  for side in [-1.,1.]:
   spray(b,b.p+b.face*lerpf(-4.5,5.,i/4.)+across*2.1*side,1.5*size,across*side)
 for i in 10:
  var ray=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10.)
  spray(b,b.p+ray*4.2,.9*size,ray*1.5)

func ripple(b,amplitude):
 var p=b.to_global(epicentre)
 var wave=Vector4(p.x,p.z,wave_time,amplitude)
 for mat in b.w.grass: mat.set_shader_parameter("hoof_wave",wave)
 b.w.forest.tissue.set_shader_parameter("hoof_wave",wave)
 if b.g.weather and b.g.weather.air:
  for mat in b.g.weather.air.crowns: mat.set_shader_parameter("hoof_wave",wave)

func clear(b):
 if not dust: return
 if wave_time<1.4: ripple(b,0.)
 wave_time=2.
 motes.clear()
 dust.visible_instance_count=0
 stones.visible_instance_count=0
 ribbon.clear_surfaces()
 rim.clear_surfaces()
 current=false

func particles(b,dt):
 var clouds=0
 var rocks=0
 var keep=0
 for m in motes:
  m.age+=dt
  var t=m.age/m.life
  if t>=1.: continue
  if m.rock:
   m.vel.y-=15.*dt
   m.at+=m.vel*dt
   if m.vel.y<0. and m.at.y<b.w.height(m.at.x,m.at.z): continue
   if rocks>=stones.instance_count: continue
   var turn=Basis(Vector3(.21,.76,.53).normalized(),m.seed+13.*m.age)
   var size=Vector3(1.,.74,1.35)*m.size*(1.-smoothstep(.65,1.,t))
   stones.set_instance_transform(rocks,Transform3D(turn.scaled_local(size),m.at))
   rocks+=1
  else:
   if clouds>=dust.instance_count: continue
   m.at+=m.vel*dt
   m.vel*=exp(-dt*1.5)
   dust.set_instance_transform(clouds,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*m.size*(.29+t)),m.at))
   dust.set_instance_custom_data(clouds,Color(t,m.seed,.84,.36+.64*b.g.day))
   clouds+=1
  motes[keep]=m
  keep+=1
 motes.resize(keep)
 stones.visible_instance_count=rocks
 dust.visible_instance_count=clouds

# Lay both edges on the actual slope so windups remain visible on hills.
func point(b,mesh,p,color):
 mesh.surface_set_color(color)
 mesh.surface_add_vertex(b.w.ground(p.x,p.z)+Vector3.UP*.18)

func circle(b,mesh,centre,radius,width,ink):
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
 for i in 73:
  var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/72.)
  point(b,mesh,centre+d*radius,ink)
  point(b,mesh,centre+d*(radius-width),Color(ink,ink.a*.12))
 mesh.surface_end()

func warning(b):
 var ink=Color("ffad4c") if b.t>b.LOCK else Color("ff4e29")
 if b.state=="stomp_up":
  circle(b,ribbon,b.p,b.STOMP_REACH,.28,ink)
  circle(b,ribbon,b.p,maxf(.5,b.STOMP_REACH*(1.-b.t/b.windup)),.34,ink)
 elif b.state=="kick_up":
  var across=b.face.cross(Vector3.UP)
  for side in [-1.,1.]:
   ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
   for i in 13:
    var at=b.p-b.face*lerpf(1.45,b.KICK_REACH,i/12.)
    point(b,ribbon,at+across*2.2*side,ink)
    point(b,ribbon,at+across*1.95*side,Color(ink,.16))
   ribbon.surface_end()
  ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
  for i in 13:
   var end=b.p+across*lerpf(-2.2,2.2,i/12.)
   point(b,ribbon,end-b.face*b.KICK_REACH,ink)
   point(b,ribbon,end-b.face*(b.KICK_REACH-.25),Color(ink,.16))
  ribbon.surface_end()
 elif b.state=="charge_up":
  for side in [-1.,1.]:
   ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
   for i in 41:
    var u=i/40.
    var at=b.p+b.path_offset(b.charge_length*u)
    var across=b.aim_dir.rotated(Vector3.UP,b.arc*u).cross(Vector3.UP)*side
    point(b,ribbon,at+across*2.3,ink)
    point(b,ribbon,at+across*2.,Color(ink,.05))
   ribbon.surface_end()

func advance(b,dt):
 if not dust: return
 if current: ribbon.clear_surfaces()
 current=b.state in ["stomp_up","kick_up","charge_up"]
 if current: warning(b)
 if wave_time<1.4:
  wave_time+=dt
  ripple(b,STRENGTH if wave_time<1.4 else 0.)
  rim.clear_surfaces()
  var u=wave_time/.42
  if u<1. and ring:
   var front=1.8+u*6.
   var fade=1.-u*u
   circle(b,rim,epicentre,front,.93*STRENGTH,Color(1.,.62,.19,.95*fade))
   circle(b,rim,epicentre,front+.08,.26,Color(1.,.93,.68,fade))
 if motes or dust.visible_instance_count or stones.visible_instance_count: particles(b,dt)
