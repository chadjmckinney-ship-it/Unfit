extends "res://art/view_pack.gd"
# godot --path . -s art/view_sling.gd
# Icons of the Capwood Sling and the Capwood bench, taken from the models themselves.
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
 var Arms=preload("res://arms.gd")
 var hold=Node3D.new()
 stage.actor.add_child(hold)
 var parts=[]
 for id in ["sling","pouch","pebble","strand","strand"]:
  var o=MeshInstance3D.new()
  o.mesh=Arms.CAPWOOD.get_meta("parts")[id]
  for i in o.mesh.get_surface_count(): o.set_surface_override_material(i,Arms.look(int(o.mesh.surface_get_name(i))))
  hold.add_child(o)
  parts.append(o)
 # The pouch hangs a little back from the fork
 var at=Vector3(.075,.045,.105)
 for i in [1,2]:
  parts[i].position=at
  parts[i].basis=Basis.looking_at((Vector3(0,.17,0)-at).normalized())
 for k in 2:
  var tie=parts[1].transform*Vector3((k*2-1)*.027,0,0)
  var d=Arms.FORK[k]-tie
  parts[3+k].transform=Transform3D(Basis.looking_at(d.normalized(),Vector3.UP).scaled_local(Vector3(1,1,d.length())),tie)
 hold.basis=Basis.from_euler(Vector3(.16,.30,-.62),EULER_ORDER_XYZ)
 # One mesh, so the framing sees all of it
 var whole=MeshInstance3D.new()
 whole.mesh=ArrayMesh.new()
 for o in parts:
  for i in o.mesh.get_surface_count():
   var st=SurfaceTool.new()
   st.append_from(o.mesh,i,o.transform)
   whole.mesh=st.commit(whole.mesh)
   whole.set_surface_override_material(whole.mesh.get_surface_count()-1,o.get_surface_override_material(i))
 whole.basis=hold.basis
 hold.queue_free()
 stage.actor.add_child(whole)
 await shot(whole,"capwood_sling")
 whole.hide()
 var bench=preload("res://bench_model.gd").new()
 bench.kitchen=preload("res://kitchen_model.gd").new()
 var top=Node3D.new()
 stage.actor.add_child(top)
 var item=bench.show(top,2)
 top.get_node("Slate").reparent(item)
 item.basis=Basis.from_euler(Vector3(.36,-.55,0.),EULER_ORDER_XYZ)
 await shot(item,"bench_2")
 quit()
