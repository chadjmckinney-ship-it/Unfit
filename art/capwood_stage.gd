extends Node3D
# Flat ground for exercising the live character rig outside a world or save.
const Model=preload("res://capwood_beast.gd")
const Animals=preload("res://creatures.gd")
var g
var world
var grade=Vector2.ZERO
var c

func height(x,z):
 return grade.dot(Vector2(x,z))

func mount(kind):
 g=self
 world=self
 if c: c.free()
 c=Animals.Creature.new()
 c.kind=kind
 add_child(c)
 c.rig=Node3D.new()
 c.add_child(c.rig)
 c.beast=Model.make(kind)
 c.rig.add_child(c.beast)
 c.beast.setup(kind)
 c.head=Node3D.new()
 c.rig.add_child(c.head)
 c.head.position=c.beast.at("head")
 if c.beast.index.has("tail1"):
  var tail=Node3D.new()
  c.rig.add_child(tail)
  c.set_meta("tail",tail)
 return c.beast
