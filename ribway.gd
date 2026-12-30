extends RefCounted

# The first field study is a surveyed clearing in ASH. Do not transplant the
# coordinates into another seed or change a single existing resource roll.
const CELL=Vector2i(-17,37)
const CENTER=Vector2(-17.68878,-7.325844)
const ANGLE=4.*PI/3.

static func solid(w,parent,pose):
 var fossil=load("res://models/ribway.res")
 var body=StaticBody3D.new()
 body.name="Ribway"
 body.transform=pose
 body.collision_layer=1
 parent.add_child(body)
 w.SurfaceCollision.attach(body,w.surface_shape(fossil))
 if DisplayServer.get_name()!="headless":
  var view=MeshInstance3D.new()
  view.mesh=fossil
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://ribway.gdshader")
  mat.set_shader_parameter("mineral",w.relief_texture())
  view.material_override=mat
  view.visibility_range_end=495.
  body.add_child(view)
 return body

static func place(wild,id,tile):
 if id!=CELL or wild.layout.key!="ASH" or wild.layout.generator!=4 or wild.lookup(id): return
 var h=wild.tile_height(tile.verts,CENTER)
 var pose=Transform3D(Basis(Vector3.UP,ANGLE),Vector3(CENTER.x,h,CENTER.y))
 var player=wild.cap.wearer
 if player:
  for rec in player.g.builder.pieces:
   var p=pose.affine_inverse()*(rec.pos-tile.node.position)
   if absf(p.x)<10. and absf(p.z)<34.: return
 tile.ribway=solid(wild.w,tile.node,pose)
 # Footprints are for routing only. The real openings, cheeks and all curved
 # surfaces use the rendered triangles, including the stumps of broken ribs.
 for z in [-28.,-25.,-22.,-19.5,14.,16.,18.,20.,22.,24.,26.,28.]:
  var pt=pose*Vector3(.43*sin((z+17.)*.235)+pow(maxf(0.,z-9.),2.)*.015,0.,z)
  tile.blocks.append(Vector3(pt.x,2.6 if z<0. else 1.04,pt.z))
 for side in [-1.,1.]:
  var cheek=pose*Vector3(4.55*side,0.,-20.4)
  tile.blocks.append(Vector3(cheek.x,1.,cheek.z))
  for i in 8:
   var z=-11.62+3.02*i
   var r=(6.48-.44*i+.35*sin(i*.69))*(1.+side*.05*sin(i*1.8))
   var foot=pose*Vector3(.43*sin((z+17.)*.235)+side*r*.94,0.,z+(1.48+.43*sin(i*1.17+side))*1.13)
   tile.blocks.append(Vector3(foot.x,.96-.046*i,foot.z))
