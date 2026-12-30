extends MeshInstance3D
# Seven's blanket, out while she lies on it. Nothing to bump into. Woven by art/bake_blanket.gd.
func _init():
 name="Blanket"
 mesh=preload("res://models/seven_blanket.res")

# Under the middle of her: she lies with her head toward -Z
func spread(at,turned):
 rotation.y=turned
 position=at+Basis(Vector3.UP,turned)*Vector3(0,0,.12)
