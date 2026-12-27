extends RefCounted

const Atlas=preload("res://landing_surfaces.gd")
const TONES=["85828a","938f8c","696e7e","949294","958784","80848b","978f89"]
# Centre X/Z, bottom, width, depth, height (mm), then yaw in degrees.
# Place the broad base first, bridge its joints, then taper to a small crown.
# Every prefix is a stable display, so withdrawing stone reverses the stack.
const LAYOUT=[
 [-470,-295,180,320,370,218,23],[-132,-324,180,389,336,192,106],
 [209,-289,180,350,382,231,70],[493,-318,180,258,340,190,164],
 [-427,33,180,392,341,210,82],[-93,-12,180,306,338,253,17],
 [220,49,180,362,336,219,140],[506,-6,180,250,341,244,35],
 [-491,354,180,268,275,223,177],[-200,301,180,330,374,207,57],
 [124,343,180,340,294,236,115],[457,318,180,350,356,210,87],
 [-305,-292,348,415,346,228,142],[48,-281,366,332,388,232,80],
 [384,-250,359,415,384,186,199],[-470,-38,355,297,293,170,62],
 [-177,78,380,360,344,233,5],[165,68,380,359,352,217,221],
 [479,70,366,267,314,183,125],[-405,306,352,400,346,197,90],
 [-43,333,357,401,295,208,150],[329,345,363,383,269,188,35],
 [-425,-179,510,308,333,203,107],[-90,-228,534,414,359,215,60],
 [290,-203,526,410,372,238,117],[-292,133,542,377,363,182,27],
 [76,123,546,411,342,226,178],[401,179,517,297,336,183,11],
 [-53,375,520,259,205,155,83],[-246,-80,698,345,321,206,149],
 [153,-99,715,416,343,231,45],[-40,170,726,265,230,165,99],
]

var material=ShaderMaterial.new()
var meshes={}

func _init(world):
 material.shader=preload("res://foundation.gdshader")
 material.set_shader_parameter("strata",world.relief_texture())
 Atlas.bind_material(material,Atlas.BASALT)

func fill(flora,parent,count,special=0):
 var key=Vector2i(count,special)
 if not meshes.has(key):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.set_material(material)
  for i in count: _stone(st,flora,i,i>=count-special)
  st.index()
  meshes[key]=st.commit()
 var node=MeshInstance3D.new()
 node.mesh=meshes[key]
 parent.add_child(node)

func _stone(st,flora,i,black):
 var spec=LAYOUT[i]
 var rotation=Basis(Vector3.UP,deg_to_rad(spec[6]))
 var source=flora.stone(i%7)
 var vertices=Transform3D(rotation,Vector3.ZERO)*source.get_faces()
 var bounds=AABB(vertices[0],Vector3.ZERO)
 for p in vertices: bounds=bounds.expand(p)
 var size=Vector3(spec[3],spec[5],spec[4])*.001
 var scale=size/bounds.size
 var center=Vector3(spec[0],spec[2]+spec[5]*.5,spec[1])*.001
 var color=Color(TONES[(i*3+i/7)%TONES.size()]).srgb_to_linear()
 if black: color=Color(["313044","403b50","282837"][i%3]).srgb_to_linear()
 var offset=Vector2(i*.717,i*.353)
 for j in range(0,vertices.size(),3):
  var a=vertices[j]
  var n=((vertices[j+2]-a)*scale).cross((vertices[j+1]-a)*scale).normalized()
  var u=Vector3.RIGHT if absf(n.y)>.7 else n.cross(Vector3.UP).normalized()
  var v=n.cross(u).normalized()
  for k in 3:
   var p=center+(vertices[j+k]-bounds.get_center())*scale
   st.set_color(color)
   st.set_normal(n)
   st.set_uv(Vector2(p.dot(u),p.dot(v))*1.5+offset)
   st.add_vertex(p)
