extends RefCounted
# How the Living Filter and a loose piece of heart amber look, and what you bump into. clean_air.gd decides what it does.
const ID="living_filter"
const ROOM=Vector3(.80,1.20,.80)
const HEART=Vector3(0,.52,0)
const SurfaceCollision=preload("res://surface_collision.gd")
static var paints={}
static var solid_
static func coat(id):
 if not paints.has(id):
  var pics=load("res://models/"+id+".res").get_meta("skin")
  var m=ShaderMaterial.new()
  m.shader=preload("res://living_filter.gdshader")
  m.set_shader_parameter("paint",ImageTexture.create_from_image(pics[0]))
  m.set_shader_parameter("relief",ImageTexture.create_from_image(pics[1]))
  paints[id]=m
 return paints[id]
static func show(id):
 var m=MeshInstance3D.new()
 m.mesh=load("res://models/"+id+".res")
 m.material_override=coat(id)
 return m
static func lump(): return show("heart_amber")
func solid():
 if not solid_: solid_=SurfaceCollision.from_faces(load("res://models/living_filter.res").get_meta("solid"))
 return solid_

func build(b,parent,preview):
 var m=show(ID)
 m.name="Filter"
 parent.add_child(m)
 if preview: return
 var glow=b.world.lamp(parent,HEART+Vector3(0,.02,.24),"ff9a3c",1.1,3.6)
 glow.name="Ember"
 var gill=b.world.lamp(parent,Vector3(0,.86,0),"7ff0dc",.55,3.2)
 gill.name="Gills"
 breathe(parent,false)
# Awake in a sealed room, dim until it has one
func breathe(node,on):
 node.get_node("Filter").set_instance_shader_parameter("alive",1. if on else 0.)
 node.get_node("Ember").light_energy=1.1 if on else .3
 node.get_node("Gills").light_energy=.55 if on else .08
