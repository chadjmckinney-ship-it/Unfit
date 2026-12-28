extends "res://hushcap_quake.gd"
# What the Stormback does to the ground round him: the ring that shows where a bolt or a foot is coming down, the light a
# bolt leaves where it lands, and the dust and splits under his feet, which are the Hushcap's.
var him
var marks=[]
var lamps=[]
static var plate
static var lines_

func begin(h):
 him=h
 super(h)
func clear_all():
 for m in marks: if m.node: m.node.queue_free()
 for l in lamps: l[0].queue_free()
 for s in splits: s.node.queue_free()
 marks.clear()
 lamps.clear()
 splits.clear()
 if dust and wave_time<1.4:
  ripple(ground,0.)
  wave_time=2.
func drop(at,p): return Vector3(at.x+p.x,him.height(at.x+p.x,at.z+p.y)+.02,at.z+p.y)

# A ring on the ground, wide metres out from its middle. safe is 1 where a rod will take it. Whoever asked for it fills it
func mark(at,wide,safe=0.):
 var m={"at":at,"wide":wide,"fill":0.,"safe":safe,"node":null}
 marks.append(m)
 if not dust: return m
 if plate==null:
  plate=PlaneMesh.new()
  plate.size=Vector2(2.,2.)
  lines_=preload("res://storm_mark.gdshader")
 m.node=MeshInstance3D.new()
 m.node.mesh=plate
 m.node.material_override=ShaderMaterial.new()
 m.node.material_override.shader=lines_
 m.node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ground.add_child(m.node)
 place(m,at)
 return m
# Laid on the slope it is on
func place(m,at):
 m.at=at
 if not m.node: return
 var h=him.height(at.x,at.z)
 var x=Vector3(1.,him.height(at.x+.6,at.z)-him.height(at.x-.6,at.z),0.)
 x.y/=1.2
 var z=Vector3(0.,(him.height(at.x,at.z+.6)-him.height(at.x,at.z-.6))/1.2,1.)
 var up=z.cross(x).normalized()
 x=x.normalized()
 m.node.transform=Transform3D(Basis(x,up,x.cross(up)).scaled(Vector3.ONE*m.wide),Vector3(at.x,h+.05,at.z))
func lift(m):
 if m.node: m.node.queue_free()
 marks.erase(m)
# Light where something has just landed
func flare(at,tone,much,far=12.):
 if not dust: return
 var l=OmniLight3D.new()
 l.light_color=Color(tone)
 l.omni_range=far
 l.light_specular=.2
 l.shadow_enabled=false
 ground.add_child(l)
 l.position=at
 lamps.append([l,0.,much])

func tick(dt):
 for m in marks:
  if not m.node: continue
  m.node.material_override.set_shader_parameter("fill",m.fill)
  m.node.material_override.set_shader_parameter("safe",m.safe)
 for l in lamps:
  l[1]+=dt
  l[0].light_energy=l[2]*exp(-l[1]*7.)*(.7+.3*sin(l[1]*90.))
  if l[1]>.7: l[0].queue_free()
 lamps=lamps.filter(func(l): return l[1]<=.7)
 settle(dt)
