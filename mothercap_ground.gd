extends "res://hushcap_quake.gd"
# What Old Mother Cap does out in her clearing: roots driven up through the ground, and pods shaken out of her caps.
# Both warn you first. Where a root is coming the ground splits and glows. Under a pod a ring fills in until it lands.
const SkinPress=preload("res://solid_animal.gd")
# Seconds of warning, then up, stay and back down
const WARN=.95
const RISE=.12
const STAYS=.95
const SINKS=.6
# How near its middle a root catches you, and how high it reaches
const WIDE=1.15
const TALL=2.7
const ROOT=29.
const BOMB=2.1
const FLIGHT=1.75
const SHELL=22.
# How long the split a root came through stays in the ground
const HEALS=4.5
static var forms=[]
static var pod
static var skin_
var her
var roots=[]
var bombs=[]
var lamps=[]
var skin=SkinPress.new()

func begin(h):
 her=h
 super(h)
func clear_all():
 for r in roots: if r.node: r.node.queue_free()
 for b in bombs:
  for id in ["node","mark"]: if b[id]: b[id].queue_free()
 for s in splits: s.node.queue_free()
 roots.clear()
 bombs.clear()
 splits.clear()
 if dust and wave_time<1.4:
  ripple(ground,0.)
  wave_time=2.

# The triangles you see and stand on. Asking the land itself works out the same few corners hundreds of times
func height(x,z):
 var wild=her.w.wilds
 var p=Vector2(x,z)
 var id=wild.cell(p)
 var tile=wild.tiles.get(id)
 if not tile or not tile.has("verts"): return her.w.height(x,z)
 return wild.tile_height(tile.verts,p-Vector2(id)*wild.TILE)
func floor_at(x,z): return Vector3(x,height(x,z),z)
func drop(at,p): return floor_at(at.x+p.x,at.z+p.y)+Vector3.UP*.02

# ---- roots ----

func strike(at,wait=WARN):
 at=floor_at(at.x,at.z)
 var r={"at":at,"t":-wait,"node":null,"turn":look.randf()*TAU,"size":look.randf_range(.92,1.16),"tip":Vector2.from_angle(look.randf()*TAU)*look.randf_range(.02,.16),"wait":wait}
 roots.append(r)
 if not dust: return
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 6:
  var a=r.turn+(i+look.randf_range(-.25,.25))*TAU/6.
  run(st,at,Vector2.from_angle(a)*.05,a,WIDE*look.randf_range(.85,1.25),look.randf_range(.10,.17),i%2==0)
 crack(st,WIDE*1.3,wait)
# A split running straight out over the ground, ahead of a line of roots
func tear(from,to,wait):
 if not dust: return
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var way=Vector2(to.x-from.x,to.z-from.z)
 run(st,from,Vector2.ZERO,way.angle(),way.length(),.26,true)
 crack(st,way.length()*1.1,wait)
func crack(st,far,wait):
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://hushcap_crack.gdshader")
 mat.set_shader_parameter("reach",0.)
 node.material_override=mat
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ground.add_child(node)
 splits.append({"node":node,"mat":mat,"age":0.,"far":far,"wait":wait})
func burst(r):
 her.sound("burst",r.at)
 her.shake(r.at,.016)
 if dust:
  spray(ground,r.at,.95)
  r.node=MeshInstance3D.new()
  r.node.mesh=form(look.randi()%3)
  r.node.material_override=preload("res://mothercap_body.gd").skin()
  ground.add_child(r.node)
  r.node.set_instance_shader_parameter("heart",.55)
 var off=her.g.pos-r.at
 if Vector2(off.x,off.z).length()<WIDE and off.y<TALL and off.y>-1.5:
  var out=her.flat(off)
  if out==Vector3.ZERO: out=her.flat(her.g.pos-her.base)
  her.strike(ROOT,r.at,true,out*7.)
static func form(i):
 if forms.is_empty(): for k in 3: forms.append(load("res://models/motherroot_%d.res"%k))
 return forms[i]
# How much of it stands out of the ground, 0 to 1
func out_(t):
 if t<0.: return 0.
 if t<RISE: return 1.-pow(1.-t/RISE,2.4)
 if t<RISE+STAYS: return 1.
 return 1.-pow(clampf((t-RISE-STAYS)/SINKS,0.,1.),1.6)

# ---- pods ----

func shed(from,to,wait=FLIGHT):
 var b={"from":from,"to":floor_at(to.x,to.z),"t":0.,"wait":wait,"node":null,"mark":null,"spin":Vector3(look.randf_range(-3.,3.),look.randf_range(-2.,2.),look.randf_range(-3.,3.))}
 bombs.append(b)
 if not dust: return
 if pod==null:
  pod=SphereMesh.new()
  pod.radius=.42
  pod.height=.80
  pod.radial_segments=20
  pod.rings=12
  skin_=ShaderMaterial.new()
  skin_.shader=preload("res://mother_pod.gdshader")
 b.node=MeshInstance3D.new()
 b.node.mesh=pod
 b.node.material_override=skin_
 b.node.position=from
 ground.add_child(b.node)
 b.mark=MeshInstance3D.new()
 b.mark.mesh=disc(b.to,BOMB)
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://mother_mark.gdshader")
 b.mark.material_override=mat
 b.mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ground.add_child(b.mark)
func disc(at,far):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows=4
 var round_=26
 var spots=[]
 for j in rows+1:
  var row=[]
  for i in round_: row.append(drop(at,Vector2.from_angle(i*TAU/round_)*far*j/rows))
  spots.append(row)
 for j in rows:
  for i in round_:
   var k=(i+1)%round_
   for v in [[j,i],[j+1,i],[j+1,k],[j,i],[j+1,k],[j,k]]:
    st.set_normal(Vector3.UP)
    st.set_uv(Vector2(float(v[0])/rows,float(v[1])/round_))
    st.add_vertex(spots[v[0]][v[1]])
 return st.commit()
func pop(b):
 her.sound("pop",b.to)
 her.g.creatures.life.puff(b.to)
 if dust:
  for i in 5: spray(ground,b.to+Vector3.RIGHT.rotated(Vector3.UP,i*1.257)*.5,.42)
  var l=OmniLight3D.new()
  l.light_color=Color("ffb648")
  l.omni_range=9.
  l.light_specular=.1
  ground.add_child(l)
  l.position=b.to+Vector3.UP*.9
  lamps.append([l,0.])
 var off=her.g.pos-b.to
 if Vector2(off.x,off.z).length()<BOMB and absf(off.y)<2.2:
  var cap=her.w.wilds.cap
  cap.exposure+=.14
  her.strike(SHELL,b.to,true,her.flat(off)*5.)

func tick(dt):
 for r in roots:
  var was=r.t
  r.t+=dt
  if was<0. and r.t>=0.: burst(r)
  if not r.node: continue
  var up=out_(r.t)
  var shake_=(1.-up)*.3+.06*exp(-r.t*4.)*sin(r.t*46.)
  r.node.transform=Transform3D(Basis.from_euler(Vector3(r.tip.x+shake_*.4,r.turn,r.tip.y+shake_))*Basis.from_scale(Vector3(r.size,r.size,r.size)),r.at-Vector3.UP*(1.-up)*3.7)
  r.node.set_instance_shader_parameter("tell",Vector2(1.06*exp(-maxf(0.,r.t-.1)*2.6),0.))
 var done=RISE+STAYS+SINKS
 for r in roots: if r.t>=done and r.node: r.node.queue_free()
 roots=roots.filter(func(r): return r.t<done)
 # You can't walk through one while it is up
 var parts=[]
 for r in roots: if r.t>0. and out_(r.t)>.5: parts.append([r.at-Vector3.UP*.4,r.at+Vector3.UP*2.1,.30])
 if parts and her.g.combat.dodging<=0.: skin.press(her.g,parts,her.g.pos,Vector3.FORWARD,0.,dt)
 for b in bombs:
  b.t+=dt
  if b.node:
   var u=clampf(b.t/b.wait,0.,1.)
   b.node.position=b.from.lerp(b.to,u)+Vector3.UP*(1.5*4.*u*(1.-u)+.3*u)
   b.node.rotation=b.spin*b.t
   b.node.scale=Vector3.ONE*smoothstep(0.,.18,u)*(1.+.10*sin(b.t*17.)*u)
   b.mark.material_override.set_shader_parameter("fill",u)
  if b.t>=b.wait:
   pop(b)
   for id in ["node","mark"]: if b[id]: b[id].queue_free()
 bombs=bombs.filter(func(b): return b.t<b.wait)
 for l in lamps:
  l[1]+=dt
  l[0].light_energy=5.*exp(-l[1]*9.)
  if l[1]>.5: l[0].queue_free()
 lamps=lamps.filter(func(l): return l[1]<=.5)
 settle(dt)
func settle(dt):
 if not dust: return
 if wave_time<1.4:
  wave_time+=dt
  ripple(ground,1.1 if wave_time<1.4 else 0.)
 if motes or dust.visible_instance_count or stones.visible_instance_count: particles(ground,dt)
 for s in splits:
  s.age+=dt
  var u=clampf(s.age/maxf(.01,s.wait),0.,1.)
  s.mat.set_shader_parameter("reach",.2+s.far*1.15*smoothstep(0.,.7,u))
  s.mat.set_shader_parameter("hot",2.6*u*u*(.8+.2*sin(s.age*31.)) if s.age<s.wait else 2.6*exp(-(s.age-s.wait)*2.2))
  s.mat.set_shader_parameter("left",1.-smoothstep(s.wait+HEALS-1.8,s.wait+HEALS,s.age))
  if s.age>s.wait+HEALS: s.node.queue_free()
 splits=splits.filter(func(s): return s.age<=s.wait+HEALS)
