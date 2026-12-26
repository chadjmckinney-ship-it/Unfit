extends RefCounted

# Static geometry only. Keep one local shape for repeated models, including
# concavities such as roof valleys and the gaps between chair legs.
static func from_faces(faces:PackedVector3Array) -> ConcavePolygonShape3D:
 assert(not faces.is_empty())
 var shape=ConcavePolygonShape3D.new()
 shape.backface_collision=true
 shape.set_faces(faces)
 return shape

static func from_model(model:Node3D) -> ConcavePolygonShape3D:
 var faces=PackedVector3Array()
 _collect(model,Transform3D.IDENTITY,faces)
 return from_faces(faces)

static func _collect(node:Node3D,pose:Transform3D,faces:PackedVector3Array):
 if node is MeshInstance3D and node.mesh:
  faces.append_array(pose*node.mesh.get_faces())
 for child in node.get_children():
  if child is Node3D and child.visible and not child is CollisionObject3D:
   _collect(child,pose*child.transform,faces)

static func attach(body:StaticBody3D,shape:Shape3D):
 var col=CollisionShape3D.new()
 col.shape=shape
 body.add_child(col)
 return col
