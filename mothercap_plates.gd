extends RefCounted
# The bark plates over her heart, solid. A dozen or so small blocks to a plate, carried by the bone that turns it, so an
# arrow stops on them while they are shut and goes past once they have swung aside. She herself is one still shell.
const Body=preload("res://mothercap_body.gd")
var solids={}
var stood=-1.

func setup(body,den):
 var blocks=Body.FORM.get_meta("plates")
 for id in blocks:
  var s=AnimatableBody3D.new()
  s.name="Plate_"+id
  s.sync_to_physics=false
  s.collision_mask=0
  for block in blocks[id]:
   var points=PackedVector3Array()
   for p in block: points.append((p-body.at(id))*Body.SIZE)
   var shape=ConvexPolygonShape3D.new()
   shape.points=points
   var col=CollisionShape3D.new()
   col.shape=shape
   s.add_child(col)
  den.add_child(s)
  solids[id]=s
 stood=-1.
 follow(body)
func follow(body):
 if absf(body.lid-stood)<.001: return
 stood=body.lid
 for id in solids:
  var pose=body.bones.get_bone_global_pose(body.index[id])
  solids[id].global_transform=Transform3D(body.global_basis.orthonormalized()*pose.basis.orthonormalized(),body.to_global(pose.origin))
func owns(thing): return thing in solids.values()
