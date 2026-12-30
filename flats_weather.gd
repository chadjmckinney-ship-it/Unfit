extends RefCounted
const DAY=preload("res://planet_clock.gd").DAY
const DURATION=208.
var seed:int
var heat=0.
var cooling=false
var shade=false
var strength=0.
var storm=0.
var glare=0.
var bolt
var lamp
var last_slot=-1
var last_time=-1.
var next_refresh=0.
var thunder_at=-1.
var target=null
var feet=PackedVector4Array()
var last_search=Vector3.INF
var mirror
var dust

# One dry squall per five half-days. A storm also renews seams in unloaded cells.
func start(n):
 return (float(n)*2.5+.27+float(hash(Vector2i(seed,n))%541)/DAY)*DAY

func next_storm(t):
 var n=floori(t/(2.5*DAY))
 var event=start(n)+28.
 return event if event>t else start(n+1)+28.

func recovery():
 return 1.-.44*smoothstep(.05,1.,heat)

func nearby(g):
 var wild=g.world.wilds
 var around=[]
 var p=Vector2(g.pos.x,g.pos.z)
 var id=wild.cell(p)
 for x in range(id.x-1,id.x+2):
  for y in range(id.y-1,id.y+2):
   var tile=wild.tiles.get(Vector2i(x,y))
   if tile:
    for sail in tile.get("sails",[]):
     var d=g.pos.distance_squared_to(sail.pos)
     if d<260.*260.: around.append([d,sail])
 around.sort_custom(func(a,b):return a[0]<b[0])
 feet.clear()
 for i in 8:
  if i<around.size():
   var s=around[i][1]
   feet.append(Vector4(s.pos.x,s.pos.z,s.pos.y,s.size))
  else: feet.append(Vector4.ZERO)
 wild.surface.set_shader_parameter("glass_feet",feet)
 last_search=g.pos
 return around

func in_shadow(g):
 if g.shelter.roof: return true
 var eye=g.player.global_position+Vector3.UP*1.44
 var ray=PhysicsRayQueryParameters3D.create(eye,eye+g.world.sun.global_basis.z*32.,3)
 return not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func tick(s,dt):
 var g=s.g
 var wild=s.w.wilds
 var f=wild.flats
 var p=Vector2(g.pos.x,g.pos.z)
 var t=g.elapsed
 var warp=last_time<0. or t<last_time or t-last_time>4. or (dt<=0. and (t!=last_time or last_search.distance_squared_to(g.pos)>9.))
 last_time=t
 if warp or t>=next_refresh:
  f.refresh(wild,t)
  next_refresh=floor(t)+1.
 var geo=wild.layout.terrain.sample(p) if wild.layout.terrain else Vector4.ZERO
 strength=smoothstep(.08,.86,f.weight(wild.layout,p,geo)) if wild.layout.terrain else float(wild.index_at(p)==2)
 var phase=t-start(floori(t/(2.5*DAY)))
 var combat=g.stormback.fighting()
 storm=strength*smoothstep(0.,22.,phase)*(1.-smoothstep(DURATION-26.,DURATION,phase))
 if combat: storm=0.
 var noon=fposmod(t,DAY)
 var hot=strength*smoothstep(245.,420.,noon)*(1.-smoothstep(860.,1035.,noon))*(1.-storm)
 shade=hot>.05 and in_shadow(g)
 cooling=shade or hot<.08 or not g.food.drinks.is_empty() or combat
 if cooling: heat=maxf(0.,heat-dt*.065)
 else: heat=minf(1.,heat+dt*hot/92.*(.5 if g.rescue.seven.shading() else 1.)*g.combat.heat_scale())
 if strength>.36: s.label="Dry lightning" if storm>.4 else ("Midday heat" if hot>.55 else "Glass Flats")
 var slot=floori((phase-28.)/11.)
 var age=phase-28.-slot*11.
 glare=0.
 if warp or storm<.32 or (target and not is_instance_valid(target.body)):
  target=null
  thunder_at=-1.
  last_slot=-1
 if strength>0. and (warp or last_search.distance_squared_to(g.pos)>9.): nearby(g)
 if strength<=0.: last_search=Vector3.INF
 if storm>.32 and slot>=0 and slot!=last_slot and age<.74:
  last_slot=slot
  var options=nearby(g)
  target=null
  if options.size()>0:
   var index=posmod(slot*5,mini(options.size(),11))
   target=options[index][1]
   thunder_at=t+.22+sqrt(options[index][0])/342.
   if DisplayServer.get_name()!="headless": strike(g,target,slot)
 if thunder_at>0. and t>=thunder_at:
  if s.audio: s.audio.thunder(s.sheltered)
  thunder_at=-1.
 if target and age<.85 and storm>.32:
  glare=storm*exp(-age*4.)*(.72+.28*cos(age*42.))
 if bolt:
  bolt.visible=glare>.05
  lamp.light_energy=glare*10.
  lamp.visible=bolt.visible
 if DisplayServer.get_name()!="headless" and (strength>0. or dust):
  if not dust:
   dust=MeshInstance3D.new()
   var patch=QuadMesh.new()
   patch.size=Vector2(2.,2.)
   dust.mesh=patch
   dust.extra_cull_margin=1000.
   dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   var effect=ShaderMaterial.new()
   effect.render_priority=-100
   effect.shader=preload("res://flats_air.gdshader")
   dust.material_override=effect
   g.cam.add_child(dust)
   # The camera outlives the current world.
   s.tree_exiting.connect(dust.queue_free)
  dust.visible=strength>.005
  if dust.visible: dust.material_override.set_shader_parameter("wind",Vector4(strength,storm,g.day,hot))

func strike(g,sail,slot):
 if not bolt:
  bolt=MeshInstance3D.new()
  g.world.add_child(bolt)
  bolt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  lamp=OmniLight3D.new()
  lamp.light_color=Color("bcaaff")
  lamp.omni_range=23.
  g.world.add_child(lamp)
 lamp.position=sail.tip
 bolt.position=sail.tip
 var mesh=ImmediateMesh.new()
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.albedo_color=Color(3.3,2.67,4.8)
 var rng=RandomNumberGenerator.new()
 rng.seed=seed+slot
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
 var spine=[Vector3.ZERO]
 for i in 280:
  var h=float(i+1)*.27
  var x=sin(h*1.3)*.37+sin(h*.61)*.68+sin(.161*h)*2.8+rng.randf_range(-.19,.19)
  spine.append(Vector3(x,h,rng.randf_range(-.17,.17)+sin(h*.44)))
 for j in 15:
  var idx=rng.randi_range(6,71)
  var prev=spine[idx] if j else Vector3.ZERO
  var way=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.43,.17),rng.randf_range(-1.,1.))*.28
  var steps=rng.randi_range(10,33) if j else spine.size()-1
  for k in steps:
   var pt=prev+way+Vector3(rng.randf_range(-.22,.22),rng.randf_range(-.14,.14),rng.randf_range(-.18,.18)) if j else spine[k+1]
   var off=(pt-prev).cross(g.pos-sail.tip).normalized()*(.013*(1.-.78*float(k)/steps) if j else .021)
   for v in [prev-off,prev+off,pt+off,prev-off,pt+off,pt-off]: mesh.surface_add_vertex(v)
   prev=pt
 mesh.surface_end()
 bolt.mesh=mesh

func apply(s):
 var g=s.g
 var w=s.w
 var wild=w.wilds
 var sky=w.sky_mat
 var battle=g.stormback.gloom
 var front=maxf(storm,battle)
 var light=maxf(glare,g.stormback.glare)
 var air=Vector4(g.day,front,glare,(1.-g.day)*strength)
 sky.set_shader_parameter("flats",Vector3(strength,front,light))
 wild.surface.set_shader_parameter("flats_air",air)
 if wild.flats.ready:
  var mat=wild.flats.forms.mat
  mat.set_shader_parameter("air",air)
  if target and glare>.001:
   mat.set_shader_parameter("strike",target.pos+g.position)
  if strength>.005 and not mirror and DisplayServer.get_name()!="headless":
   mirror=preload("res://flats_mirror.gd").new()
   mirror.setup(g)
 if strength<=0.: return
 var clear=1.-front
 var sun=g.day
 w.env.ssao_enabled=w.quality>=2
 w.sun.directional_shadow_max_distance=92. if w.quality<3 else 138.
 w.sun.shadow_normal_bias=1.16
 w.sun.light_energy=w.sun.light_energy*(1.-.68*storm)+strength*clear*sun*1.29+glare*.25
 w.sun.light_color=w.sun.light_color.lerp(Color("ffc085"),strength*clear).lerp(Color("ffcdb4"),front*.6)
 w.env.ambient_light_energy=w.env.ambient_light_energy*(1.-.39*storm)+glare*.09
 w.env.ambient_light_color=w.env.ambient_light_color.lerp(Color("c1cafa").lerp(Color("9797d4"),front),strength)
 w.env.fog_light_color=w.env.fog_light_color.lerp(Color("323266").lerp(Color("ffccb0").lerp(Color("685779"),front),sun),strength)
 if not s.bloom.depth_fog:
  w.env.fog_density=lerpf(w.env.fog_density,.0034+.0012*front,strength)
  w.env.fog_sky_affect=lerpf(w.env.fog_sky_affect,.082,strength)
