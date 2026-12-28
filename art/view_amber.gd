extends "res://art/view_pack.gd"
# godot --path . -s art/view_amber.gd
# The icon of heart amber, taken from the model itself.
func run():
 root.add_child(stage)
 stage.setup()
 stage.size=Vector2i(1024,1024)
 stage.camera.environment.tonemap_exposure=.95
 stage.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 stage.actor.rotation=Vector3.ZERO
 stage.dress([])
 stage.pieces.base.hide()
 stage.pieces.titan.hide()
 var item=preload("res://living_filter.gd").lump()
 item.basis=Basis.from_euler(Vector3(.30,.35,0.),EULER_ORDER_XYZ)
 stage.actor.add_child(item)
 await shot(item,"heart_amber")
 quit()
