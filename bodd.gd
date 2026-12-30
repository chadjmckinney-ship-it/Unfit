extends Node3D
# At Breakwater the tile owns him. On departure the rescue system takes over.
const MODEL=preload("res://models/bodd.scn")
const IDLE="Idle_11"
const LOOK="Look_Around_Dumbfounded"
const OFFSET=Vector2(1.53,2.76)
const RADIUS=.276
const BLEND=.32
const HEIGHT=1.25
const STIR="Stir"
# His feet meet the ground at this speed
const STROLL=.6
var actor=MODEL.instantiate()
var player=actor.get_node("AnimationPlayer")
var chance=RandomNumberGenerator.new()
var remaining=0.
var mask

func _init(solid_body=true):
 name="Bodd"
 add_child(actor)
 actor.scale=Vector3.ONE*(HEIGHT/1.89)
 actor.rotation.y=-.34
 # Like Issa, he yields to the player while following and inside tight rooms.
 if solid_body: add_collision()
 chance.randomize()
 var clips=player.get_animation_library("")
 if not clips.has_animation(STIR): clips.add_animation(STIR,preload("res://models/home_clips.res").get_meta("bodd"))
 player.play(IDLE)
 player.advance(0.)
 remaining=chance.randf_range(6.,15.)

func add_collision():
 var body=StaticBody3D.new()
 add_child(body)
 var capsule=CapsuleShape3D.new()
 capsule.radius=RADIUS
 capsule.height=HEIGHT
 var solid=CollisionShape3D.new()
 solid.shape=capsule
 solid.position.y=HEIGHT*.5
 body.add_child(solid)

func stride(dt,speed):
 if speed<.1:
  if player.current_animation in ["Walking","Running"]:
   player.play(IDLE,.2)
   remaining=chance.randf_range(6.,15.)
  tick(dt)
  return
 var clip="Walking" if speed<2.8 else "Running"
 if player.current_animation!=clip:
  player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
  player.play(clip,.18)
 player.advance(dt*clampf(speed/(1.9 if clip=="Walking" else 4.6),.6,1.45))

func fit_mask(w):
 var socket=BoneAttachment3D.new()
 actor.get_node("Armature/Skeleton3D").add_child(socket)
 socket.bone_name="mixamorig_Head"
 var seal=w.group(socket,Vector3(0,.108,.286))
 mask=seal
 w.orb(seal,Vector3.ZERO,Vector3(.389,.192,.218),"342827")
 w.orb(seal,Vector3(0,0,.048),Vector3(.358,.171,.166),"37454a")
 w.orb(seal,Vector3(0,.048,.055),Vector3(.184,.154,.121),"37454a")
 for i in [-1,1]:
  w.rod(seal,Vector3(.014*i,.114,.081),Vector3(.088*i,.052,.11),.006,"c79762")
  w.rod(seal,Vector3(.034*i,-.06,.103),Vector3(.09*i,-.047,.116),.005,"9b744f")
 for side in [-1,1]:
  var strap=[Vector3(.134,.001,.047),Vector3(.239,-.014,-.048),Vector3(.281,-.013,-.101),Vector3(.302,-.011,-.178),Vector3(.292,-.003,-.306),Vector3(.226,.018,-.35)]
  for i in strap.size()-1:
   var a=strap[i]*Vector3(side,1,1)
   var b=strap[i+1]*Vector3(side,1,1)
   var band=w.box(seal,(a+b)*.5,Vector3(.014,.036,a.distance_to(b)+.006),"493732")
   band.quaternion=Quaternion(Vector3.BACK,(b-a).normalized())
  w.box(seal,Vector3(side*.294,-.011,-.131),Vector3(.027,.05,.037),"b38a60").rotation.y=-side*.38
  var cartridge=w.group(seal,Vector3(.131*side,-.011,.082))
  cartridge.rotation=Vector3(PI*.5,.45*side,0.)
  for row in [[0.,.065,.056,"273034"],[.021,.066,.006,"8e7353"],[.029,.062,.012,"bf9462"],[.037,.054,.006,"553425"],[.042,.05,.007,"e39234"],[.047,.045,.006,"231e1c"]]:
   w.taper(cartridge,Vector3.UP*row[0],row[1],row[1],row[2],row[3],.8 if row[3]=="e39234" else 0.,16)
  for i in range(-3,4):
   var width=sqrt(.00168-i*i*.000132)*2.
   w.box(cartridge,Vector3(0,.051,i*.0115),Vector3(width,.004,.004),"dba156",.15)
  for i in 8:
   var a=TAU*i/8.
   w.orb(cartridge,Vector3(.058*cos(a),.036,.058*sin(a)),Vector3.ONE*.006,"362a1c")
 var valve=w.group(seal,Vector3(0,.004,.132))
 valve.rotation.x=PI*.5
 for ring in [[.0,.05,.022,"233038"],[.016,.04,.012,"bb9366"],[.026,.033,.009,"24262b"]]:
  w.taper(valve,Vector3.UP*ring[0],ring[1],ring[1],ring[2],ring[3],0.,16)
 for i in [-1,0,1]: w.box(valve,Vector3(0,.032,.013*i),Vector3(.04,.005,.004),"85f6d4",.6)

# Off in clean air
func unmask(off):
 if mask: mask.visible=not off

# At home he takes his time
func stroll(dt,speed):
 if player.current_animation!="Walking":
  player.get_animation("Walking").loop_mode=Animation.LOOP_LINEAR
  player.play("Walking",.3)
 player.advance(dt*clampf(speed/STROLL,.5,1.7))

func stir(dt):
 if player.current_animation==LOOK and remaining>0.: return tick(dt)
 if player.current_animation!=STIR: player.play(STIR,.45)
 player.advance(dt)

# Caught by something he would rather not have heard
func startle():
 if player.current_animation not in [IDLE,STIR]: return
 player.play(LOOK,BLEND)
 remaining=player.get_animation(LOOK).length-BLEND

# Attending: somebody is talking to him, so he does not turn round to look about
func tick(dt,attending=false):
 if dt<=0.: return
 if player.current_animation not in ([IDLE] if attending else [IDLE,LOOK]):
  player.play(IDLE,.35)
  remaining=chance.randf_range(8.,20.)
 remaining=maxf(remaining-dt,4.) if attending else remaining-dt
 if remaining<=0.:
  if player.current_animation==IDLE:
   player.play(LOOK,BLEND)
   # Begin the return blend while the outgoing clip is still playing.
   remaining=player.get_animation(LOOK).length-BLEND
  else:
   player.play(IDLE,BLEND)
   remaining=chance.randf_range(18.,42.)
 player.advance(dt)
