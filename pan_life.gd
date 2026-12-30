extends Node
# What the mirrored salt does with animals. It throws back the sky, the dunes and the glass through flats_mirror.gd, and this
# stands the animals in that same reflection, sharing the bones they already have. It also lays a Glarewing's shadow down.
# flats_life.gd makes one of these. h is creatures.gd, g is landing.gd.
const NEAR=95.
const RODS=[["wl1",.30,"wl3",.36],["wl3",.36,"wl5",.30],["wl5",.30,"wl7",.07],["wr1",.30,"wr3",.36],["wr3",.36,"wr5",.30],["wr5",.30,"wr7",.07],
 ["neck",.17,"head",.12],["chest",.20,"rump",.17],["tl1",.06,"tl3",.05],["tl3",.05,"tl6",.03],["tr1",.06,"tr3",.05],["tr3",.05,"tr6",.03]]
var h
var g
var copies={}
var check=0.
var shade:MeshInstance3D
var ink=ShaderMaterial.new()

func setup(creatures):
 h=creatures
 g=h.g
 # After the animals have moved, and after the mirror's own camera
 process_priority=95
 ink.shader=preload("res://pan_shadow.gdshader")
 ink.render_priority=-20
 shade=MeshInstance3D.new()
 shade.mesh=BoxMesh.new()
 shade.material_override=ink
 shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shade.visible=false
 h.add_child(shade)
 h.add_child(self)
func flats(): return g.world.wilds.flats
func pan(p): return flats().pan(Vector2(p.x,p.z))
func _process(dt):
 shadow()
 var mirror=flats().weather.mirror if flats().ready else null
 if mirror==null or not mirror.active:
  if not copies.is_empty(): clear()
  return
 check-=dt
 if check<=0.:
  check=.3
  gather(mirror)
 for src in copies.keys():
  var one=copies[src]
  if not is_instance_valid(src) or not src.is_inside_tree() or one.c.state=="gone":
   drop(src)
   continue
  one.copy.visible=src.is_visible_in_tree()
  # The salt under its feet. Something in the air over a dune is still over the same salt as you
  var under=one.c.position if pan(one.c.position)>.5 else g.pos
  var pose=src.global_transform
  pose.origin.y-=2.*h.to_global(Vector3(under.x,h.flats.height(under.x,under.z),under.z)).y
  one.copy.global_transform=pose

func gather(mirror):
 var keep={}
 if h.flats.inside:
  for c in h.all:
   if c.state=="gone" or c.position.distance_squared_to(g.pos)>NEAR*NEAR: continue
   if pan(c.position)<.5 and h.lofted(c)<2.: continue
   for src in c.rig.find_children("*","MeshInstance3D",true,false):
    if src.mesh!=null: keep[src]=c
 for src in copies.keys():
  if not keep.has(src) or copies[src].mesh!=src.mesh: drop(src)
 for src in keep:
  if copies.has(src):
   copies[src].copy.material_override=src.material_override
   continue
  var m=MeshInstance3D.new()
  m.mesh=src.mesh
  m.material_override=src.material_override
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  m.extra_cull_margin=src.extra_cull_margin+1.
  mirror.add_child(m)
  var bones=src.get_skin_reference()
  if bones!=null: RenderingServer.instance_attach_skeleton(m.get_instance(),bones.get_skeleton())
  copies[src]={"copy":m,"c":keep[src],"mesh":src.mesh}
func drop(src):
 if is_instance_valid(copies[src].copy): copies[src].copy.queue_free()
 copies.erase(src)
func clear():
 for src in copies.keys(): drop(src)

# ---- the shadow ----

func shadow():
 shade.visible=false
 if not h.flats.inside or h.flats.wing==null: return
 var sun=g.world.sun.global_basis.z
 if sun.y<.2: return
 for c in h.flats.wing.wings():
  var up=h.lofted(c)
  # Where it lands, following the light down
  var run=Vector3(sun.x,0,sun.z)/sun.y
  var at=c.position-run*up
  var there=smoothstep(.35,.7,pan(at))*g.day*(1.-flats().weather.storm)
  if there<.02 or at.distance_to(g.pos)>70.: continue
  var y=h.flats.height(at.x,at.z)
  shade.position=Vector3(at.x,y,at.z)
  shade.rotation.y=atan2(sun.x,sun.z)
  shade.scale=Vector3(7.5,2.4,8.5/maxf(.35,sun.y))
  var from=PackedVector4Array()
  var to=PackedVector4Array()
  var b=c.beast
  var frame=b.bones.global_transform
  for r in RODS:
   var one=frame*b.bones.get_bone_global_pose(b.index[r[0]]).origin
   var two=frame*b.bones.get_bone_global_pose(b.index[r[2]]).origin
   from.append(Vector4(one.x,one.y,one.z,r[1]))
   to.append(Vector4(two.x,two.y,two.z,r[3]))
  ink.set_shader_parameter("from_",from)
  ink.set_shader_parameter("to_",to)
  ink.set_shader_parameter("rods",from.size())
  ink.set_shader_parameter("sun",sun)
  ink.set_shader_parameter("middle",frame.origin)
  # Sharper as it comes down
  ink.set_shader_parameter("soft",clampf(.05+up*.011,.05,.42))
  ink.set_shader_parameter("strength",there*lerpf(.62,.9,smoothstep(26.,6.,up)))
  shade.visible=true
  return
