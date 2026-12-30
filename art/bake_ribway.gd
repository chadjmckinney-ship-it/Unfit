extends SceneTree
# Blender -b -P art/ribway.py -- <binary>, then Godot -s art/bake_ribway.gd -- <binary>.
func vectors(f,count):
 var raw=f.get_buffer(count*12).to_float32_array()
 var ret=PackedVector3Array()
 ret.resize(count)
 for i in count: ret[i]=Vector3(raw[3*i],raw[3*i+1],raw[3*i+2])
 return ret

func _init():
 var f=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ)
 var n=f.get_32()
 var size=f.get_32()
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=vectors(f,n)
 data[Mesh.ARRAY_NORMAL]=vectors(f,n)
 data[Mesh.ARRAY_INDEX]=f.get_buffer(4*size).to_int32_array()
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 print("Fossil ",mesh.get_aabb(),"  faces ",size/3)
 var error=ResourceSaver.save(mesh,"res://models/ribway.res",ResourceSaver.FLAG_COMPRESS)
 quit(error)
