extends "res://strider_impacts.gd"
# What the ground does when the Hushcap puts its foot down. The dust, the stones and the wave through the grass are the
# Strider's. The splits in the turf are its own: they run out from under the foot, with resin alight at the bottom of them.
const LASTS=8.
class Ground extends Node3D:
 var w
 var g
# It is dim under those trees, and dust that glows looks like steam
class Shade:
 var g
 var day:
  get: return g.day*.42
 var weather:
  get: return g.weather
var ground
var splits=[]
var look=RandomNumberGenerator.new()

func begin(h):
 if DisplayServer.get_name()=="headless": return
 ground=Ground.new()
 ground.w=h.g.world
 ground.g=Shade.new()
 ground.g.g=h.g
 h.add_child(ground)
 setup(ground)
func stamp(at,far):
 if not dust: return
 epicentre=at
 wave_time=0.
 spray(ground,at,.95)
 # Rolled out along the ground as far as it can hurt you
 for i in 12:
  var ray=Vector3.RIGHT.rotated(Vector3.UP,(i+rng.randf()*.6)*TAU/12.)
  spray(ground,at+ray*.8,.40,ray*far*.17)
 split(at,far)
func split(at,far):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var many=9
 var from=look.randf()*TAU
 for i in many:
  var a=from+(i+look.randf_range(-.28,.28))*TAU/many
  run(st,at,Vector2.from_angle(a)*.34,a,far*look.randf_range(.45,.92),look.randf_range(.15,.24),true)
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://hushcap_crack.gdshader")
 node.material_override=mat
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ground.add_child(node)
 splits.append({"node":node,"mat":mat,"age":0.,"far":far})
# One split, bending as it goes and running out to nothing, with a smaller one off the side of it
func run(st,at,p,a,long,wide,forks):
 var n=maxi(3,ceili(long/.24))
 var bend_=a
 var before=null
 for i in n+1:
  var u=float(i)/n
  var w=wide*(1.-u)*(.75+.5*look.randf())+.006
  var across=Vector2.from_angle(bend_+PI*.5)*w
  var now=[drop(at,p-across),drop(at,p),drop(at,p+across),p.length()]
  if before!=null:
   for q in [[before,0,-1.],[before,1,0.],[now,1,0.],[before,0,-1.],[now,1,0.],[now,0,-1.],[before,1,0.],[before,2,1.],[now,2,1.],[before,1,0.],[now,2,1.],[now,1,0.]]:
    st.set_normal(Vector3.UP)
    st.set_uv(Vector2(q[0][3],q[2]))
    st.add_vertex(q[0][q[1]])
  before=now
  if forks and i==n/2: run(st,at,p,bend_+look.randf_range(.55,.95)*(1. if look.randf()<.5 else -1.),long*.42,wide*.55,false)
  bend_=lerp_angle(a,bend_,.6)+look.randf_range(-.55,.55)
  p+=Vector2.from_angle(bend_)*long/n
func drop(at,p): return ground.w.ground(at.x+p.x,at.z+p.y)+Vector3.UP*.02
func settle(dt):
 if not dust: return
 if wave_time<1.4:
  wave_time+=dt
  ripple(ground,1.1 if wave_time<1.4 else 0.)
 if motes or dust.visible_instance_count or stones.visible_instance_count: particles(ground,dt)
 for s in splits:
  s.age+=dt
  s.mat.set_shader_parameter("reach",.4+s.far*1.3*(1.-exp(-s.age*13.)))
  s.mat.set_shader_parameter("hot",exp(-s.age*1.5)*1.6)
  s.mat.set_shader_parameter("left",1.-smoothstep(LASTS-2.5,LASTS,s.age))
  if s.age>LASTS: s.node.queue_free()
 splits=splits.filter(func(s): return s.age<=LASTS)
