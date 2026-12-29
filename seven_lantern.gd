extends Node3D
# The placement point is the existing Indigo distress record, in unshifted metres.
const Collision=preload("res://surface_collision.gd")
const LOOP="GlassWind-loop"
const EARSHOT=64.
var game
var model
var player
var voices=[]
var breeze=0.
var next_strike=.17
var previous=-1
# The rescue drives this one
var beacon
var noise=RandomNumberGenerator.new()

func setup(wild,body,data,p):
 var blocks=data.blocks
 var w=wild.w
 game=w.get_parent()
 name="SevenLantern"
 noise.seed=wild.layout.stream(759316)
 model=load("res://models/lantern.scn").instantiate()
 add_child(model)
 # Local surfaces only. A convex hull over the whole sail would close the arch.
 for piece in model.get_children():
  if piece is MeshInstance3D and piece.name.ends_with("-col"):
   Collision.attach(body,w.surface_shape(piece.mesh)).transform=piece.transform
 # Carry the local copper ripple across the seam with the salt pan.
 var anchor=data.node.position+Vector3(p.x,0.,p.y)
 var bank=model.get_node("CopperDrift-col")
 bank.material_override=wild.surface
 bank.set_instance_shader_parameter("lantern_drift",Vector3(anchor.x,anchor.z,2.))
 for patch in data.node.get_children():
  if patch is MeshInstance3D and patch.material_override==wild.surface:
   patch.set_instance_shader_parameter("lantern_drift",Vector3(anchor.x,anchor.z,1.))
 # Keep the original navigation circle and cover the outlying basalt separately.
 blocks.append(Vector3(p.x,1.95,p.y))
 blocks.append(Vector3(p.x+3.42,2.68,p.y-1.28))
 blocks.append(Vector3(p.x+4.9,1.42,p.y+.52))
 for i in 6:
  var bell=model.get_node("Stormglass_%02d"%(i+1))
  moving_parts(bell,i)
  var voice=AudioStreamPlayer3D.new()
  voice.stream=load("res://audio/lantern/chime_%d.res"%(i+1))
  voice.position.y=bell.get_aabb().position.y*.62
  voice.unit_size=8.
  voice.max_distance=EARSHOT
  voice.max_db=-4.
  bell.add_child(voice)
  voices.append(voice)
 player=model.get_node("AnimationPlayer")
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 player.get_animation(LOOP).loop_mode=Animation.LOOP_LINEAR
 player.play(LOOP)
 player.advance(0.)
 beacon=w.lamp(self,Vector3(.58,3.49,.17),"ff9738",1.45,2.7)
 w.lamp(self,Vector3(.60,1.33,1.65),"ff962b",.65,1.5)
 w.lamp(self,Vector3(-1.71,1.96,1.72),"6ce8dc",.46,2.55)

# Each moving blade, ferrule and suspension cord follows its own pivot.
# Keep the space alongside the thin cord open. Dimensions match the six drops.
static func moving_parts(bell,i):
 var joint=AnimatableBody3D.new()
 joint.name="Swing"
 joint.sync_to_physics=false
 bell.add_child(joint)
 var cord=.128+.01*i
 var glass=PackedVector3Array()
 var cap=PackedVector3Array()
 for k in bell.mesh.get_surface_count():
  var m=bell.mesh.surface_get_material(k).resource_name
  var points=bell.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
  if m in ["Brass","Bronze"]: cap.append_array(points)
  elif m!="Cord": glass.append_array(points)
 for points in [glass,cap]:
  var hull=ConvexPolygonShape3D.new()
  hull.points=points
  hull.margin=.001
  Collision.attach(joint,hull)
 var line=CylinderShape3D.new()
 line.radius=.0063
 line.height=cord
 Collision.attach(joint,line).position.y=-.5*cord
 # The suspension eye is an open ring, with its normal along local Z.
 for k in 10:
  var a=TAU*k/10.
  var link=CapsuleShape3D.new()
  link.radius=.005
  link.height=.0242
  var col=Collision.attach(joint,link)
  col.position=Vector3(.023*cos(a),.023*sin(a)-.012,0.)
  col.rotation.z=a

func _physics_process(dt):
 if game.diagnostic: return
 var audio=game.weather.audio
 if game.mode!="play" or global_position.distance_squared_to(game.player.global_position)>86.*86.:
  silence()
  return
 var climate=game.world.wilds.flats.weather
 var level=audio.volume if audio and not audio.was_quiet else 0.
 if game.weather.sheltered: level*=.24
 tick(dt,game.weather.flurry,climate.storm,level)

func silence():
 for voice in voices:
  if voice.playing: voice.stop()

func tick(dt,wind,storm,level):
 # The steady breeze on the salt pan strengthens in a dry squall.
 breeze=clampf(.17+.39*wind+.61*storm,0.,1.)
 player.advance(dt*(.51+breeze*1.18))
 if level<=0.:
  silence()
  return
 next_strike-=dt*(.43+1.8*breeze)
 if next_strike>0.: return
 next_strike=noise.randf_range(.19,1.08)
 var index=noise.randi_range(0,5 if previous<0 else 4)
 if previous>=0 and index>=previous: index+=1
 previous=index
 var voice=voices[index]
 voice.pitch_scale=noise.randf_range(.98,1.02)
 voice.volume_db=linear_to_db(level*(.39+.53*breeze)*noise.randf_range(.68,1.))
 voice.play()
