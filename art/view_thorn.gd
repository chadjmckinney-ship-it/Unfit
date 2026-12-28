extends "res://art/view_pack.gd"
# godot --path . -s art/view_thorn.gd
# The icon of Mother's Thorn, taken from the model itself.
func run():
 root.add_child(stage)
 stage.setup()
 stage.size=Vector2i(1024,1024)
 stage.camera.environment.tonemap_exposure=1.05
 stage.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 stage.actor.rotation=Vector3.ZERO
 stage.dress([])
 stage.pieces.base.hide()
 stage.pieces.titan.hide()
 var item=preload("res://living_filter.gd").show("mothers_thorn")
 item.basis=Basis.from_euler(Vector3(.05,.25,-.62),EULER_ORDER_XYZ)
 stage.actor.add_child(item)
 await shot(item,"mothers_thorn")
 quit()
