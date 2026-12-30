extends SubViewport

# Render only the sky, dune relief and nearby mineral meshes. Never stream a second landscape,
# run physics, or feed the terrain's own reflection back into this viewport.
const FLIP=Basis(Vector3.RIGHT,Vector3.DOWN,Vector3.BACK)
var lens=Camera3D.new()
var sun=DirectionalLight3D.new()
var air=Environment.new()
var g
var wild
var material
var copies={}
var ridges={}
var levels={}
var sand=ShaderMaterial.new()
var arc
var last=Vector3.INF
var refresh=0.
var tile_count=0
var active=false

func setup(game):
 g=game
 wild=g.world.wilds
 world_3d=World3D.new()
 # Leave headroom for a hot bolt through the LDR viewport. Decode on the pan.
 air.tonemap_exposure=.25
 air.fog_enabled=true
 air.fog_sky_affect=0.
 air.fog_density=.0036
 msaa_3d=Viewport.MSAA_2X
 air.background_mode=Environment.BG_SKY
 air.sky=g.world.env.sky
 air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 air.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 world_3d.environment=air
 render_target_update_mode=SubViewport.UPDATE_DISABLED
 process_priority=90
 wild.add_child(self)
 add_child(lens)
 add_child(sun)
 sand.shader=preload("res://flats_ridge.gdshader")
 arc=copy()
 material=wild.flats.forms.mat.duplicate()
 material.set_shader_parameter("under_glass",true)
 wild.surface.set_shader_parameter("pan_mirror",get_texture())

func copy():
 var m=MeshInstance3D.new()
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(m)
 return m

# Mirror each ridge around the underlying pan, not the player's current height.
# This keeps a jump or a step up a bank from moving the whole reflected horizon.
func ridge(tile):
 var root=tile.node
 if ridges.has(root): return
 var arrays=root.get_child(0).mesh.surface_get_arrays(0)
 var vertices=arrays[Mesh.ARRAY_VERTEX]
 var fields=arrays[Mesh.ARRAY_TEX_UV2]
 var heights=PackedVector3Array()
 for i in vertices.size():
  var v=vertices[i]
  var p=root.position+v
  var h=wild.flats.height(Vector2(p.x,p.z),fields[i].x,fields[i].y) if wild.layout.terrain else 0.
  heights.append(Vector3(v.x,h,v.z))
  vertices[i].y=2.*h-v.y
  fields[i].x=h
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_TEX_UV2]=fields
 var m=copy()
 m.mesh=ArrayMesh.new()
 m.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 m.material_override=sand
 ridges[root]={"mesh":m,"relief":heights}

func gather():
 var keep={}
 var terrain={}
 var id=wild.cell(Vector2(g.pos.x,g.pos.z))
 for x in range(id.x-1,id.x+2):
  for y in range(id.y-1,id.y+2):
   var tile=wild.tiles.get(Vector2i(x,y))
   if not tile or not tile.has("sails"): continue
   terrain[tile.node]=true
   ridge(tile)
   for s in tile.get("sails",[]):
    if g.pos.distance_squared_to(s.pos)<140.*140.: keep[s.body]=true
   for item in tile.get("minerals",[]):
    var radius=100. if item.id=="stormglass" else 25.
    if g.pos.distance_squared_to(item.pos)<radius*radius: keep[item.body]=true
 for root in ridges.keys():
  if not terrain.has(root):
   ridges[root].mesh.queue_free()
   ridges.erase(root)
 for body in copies.keys():
  if not keep.has(body):
   copies[body].queue_free()
   copies.erase(body)
   levels.erase(body)
 for body in keep:
  if copies.has(body): continue
  var pos=body.position
  levels[body]=wild.tile_height(ridges[body.get_parent()].relief,Vector2(pos.x,pos.z))
  var src=body.get_child(1)
  var m=copy()
  m.mesh=src.mesh
  m.material_override=material
  var plane=src.get_instance_shader_parameter("dune_plane")
  if plane!=null: m.set_instance_shader_parameter("dune_plane",plane)
  copies[body]=m
 last=g.pos
 tile_count=wild.tiles.size()
 refresh=.4

func _process(delta):
 var w=g.world
 var weather=wild.flats.weather
 var enabled=weather.strength>.005 and g.cam.is_inside_tree()
 if active!=enabled:
  active=enabled
  render_target_update_mode=SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
  wild.surface.set_shader_parameter("has_mirror",active)
  last=Vector3.INF
 if not active: return
 var screen=g.cam.get_viewport().get_visible_rect().size
 var width=minf(screen.x,[480.,640.,800.,960.][w.quality])
 var dims=Vector2i(int(width),maxi(2,roundi(width*screen.y/maxf(1.,screen.x))))
 if size!=dims: size=dims
 # Invert the camera and reverse local up to keep a right-handed basis.
 # Each foot has its own level because the salt beds aren't quite horizontal.
 var at=g.cam.get_camera_transform()
 lens.transform=Transform3D(FLIP*at.basis*FLIP,FLIP*at.origin)
 lens.keep_aspect=g.cam.keep_aspect
 lens.fov=g.cam.fov
 lens.near=g.cam.near
 lens.far=g.cam.far
 sun.transform=w.sun.global_transform
 sun.light_color=w.sun.light_color
 sun.light_energy=w.sun.light_energy
 air.fog_light_color=w.env.fog_light_color
 air.ambient_light_color=w.env.ambient_light_color
 air.ambient_light_energy=w.env.ambient_light_energy
 material.set_shader_parameter("air",wild.flats.forms.mat.get_shader_parameter("air"))
 refresh-=delta
 if refresh<=0. or g.pos.distance_squared_to(last)>36. or tile_count!=wild.tiles.size(): gather()
 for root in ridges:
  var patch=ridges[root].mesh
  patch.visible=is_instance_valid(root) and root.is_inside_tree()
  if patch.visible: patch.position=root.global_position
 for body in copies:
  var m=copies[body]
  m.visible=is_instance_valid(body) and body.is_visible_in_tree()
  if m.visible:
   var pose=body.global_transform
   pose.origin.y=2.*levels[body]-pose.origin.y
   m.transform=pose
 arc.visible=weather.bolt!=null and weather.bolt.visible and weather.target!=null and is_instance_valid(weather.target.body)
 if arc.visible:
  var foot=weather.target.body.global_position
  var base=foot.y-levels.get(weather.target.body,0.)
  material.set_shader_parameter("strike",foot-Vector3.UP*2.*base)
  arc.mesh=weather.bolt.mesh
  arc.transform=weather.bolt.global_transform
  arc.position.y-=2.*base

func _exit_tree():
 if is_instance_valid(wild) and wild.surface:
  wild.surface.set_shader_parameter("has_mirror",false)
  wild.surface.set_shader_parameter("pan_mirror",null)
