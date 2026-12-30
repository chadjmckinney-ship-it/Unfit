extends "res://hushcap_quake.gd"
# Sand thrown up by whatever lives under it, or salt by whatever lands on it. The pools and the dust are the Strider's, in
# the dunes' own red unless it is told otherwise.
var trail=0.

class Bright:
 var g
 var day:
  get: return g.day
 var weather=null

func begin(h,shade=Color(.20,.052,.022),lit=Color(.92,.36,.14),stone="8a4526"):
 super(h)
 if not dust: return
 ground.g=Bright.new()
 ground.g.g=h.g
 # Copper, and finer than what the Strider kicks up
 ground.get_child(0).material_override.set_shader_parameter("shade",shade)
 ground.get_child(0).material_override.set_shader_parameter("lit",lit)
 ground.get_child(0).material_override.set_shader_parameter("soft",.8)
 ground.get_child(1).material_override=h.g.world.paint(stone)
func clear_all():
 motes.clear()
 if not dust: return
 dust.visible_instance_count=0
 stones.visible_instance_count=0
func burst(at,size,way=Vector3.ZERO): spray(ground,at,size,way)
# A low plume off its back while it swims
func wake(at,dir,dt):
 trail-=dt
 if trail>0. or not dust: return
 trail=.09
 spray(ground,at,.30,-dir*.05)
func settle(dt):
 if dust and (motes or dust.visible_instance_count or stones.visible_instance_count): particles(ground,dt)
