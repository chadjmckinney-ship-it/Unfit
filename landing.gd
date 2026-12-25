extends Node3D
var save_path="user://landing_01.json"
const LABELS=["Hull alloy","Silk reed","Flux crystal"]
const TINT=["ffab64","d4f18a","65e8ff"]
const SPAWN=Vector3(0,0,6)
const WRECK_POS=Vector3(-5.9,0,-4.9)
const INTRO=[
 ["MARA   /   EMERGENCY LINK","Autumn Star broke apart on entry. One human life sign. I’m on your wrist now. Try to keep that arm."],
 ["SURVEY   /   KHEPRI  IX","Atmosphere breathable. Gravity 1.14 g. Category 9 deathworld. Permanent habitation deemed impossible."],
 ["MARA   /   SHIP AI","I checked your homeworld. Earth rates a twelve. You can stop looking so pleased with yourself."]]
var world=preload("res://basin.gd").new()
var builder=preload("res://build.gd").new()
var hud=preload("res://hud.gd").new()
var player=CharacterBody3D.new()
var cam=Camera3D.new()
var pos=SPAWN
var yaw=0.
var pitch=0.
var bag=[0,0,0]
var elapsed=0.
var warmth=100.
var stamina=100.
var mode="intro"
var page=0
var target=null
var prompt=""
var message=""
var message_time=0.
var channel="MARA   /   SHIP AI"
var building=false
var valid_site=false
var scanner=0.
var bob=0.
var save_timer=0.
var recoveries=0
var night_seen=false
var opening_time=0.
var touchdown=false
var heard=false
var has_save=false
var reset_armed=false
var diagnostic=false
var day=1.
var aim=Vector3.FORWARD
var test_arg=""
var shelter={"sheltered":false,"roof":false,"walls":0,"warm_heater":false}
var torch=SpotLight3D.new()

func _ready():
 var args=OS.get_cmdline_user_args()
 diagnostic="--verify" in args or "--capture" in args
 if diagnostic: test_arg="--capture" if "--capture" in args else "--verify"
 add_child(world)
 world.build()
 add_child(builder)
 builder.setup(world)
 setup_player()
 add_child(cam)
 cam.current=true
 cam.fov=75
 cam.near=.035
 cam.add_child(torch)
 torch.spot_range=17.
 torch.spot_angle=32
 torch.light_color=Color("b8e1ff")
 torch.light_energy=2.8
 torch.visible=false
 add_child(hud)
 hud.game=self
 if diagnostic: save_path="user://verify_"+str(OS.get_process_id())+".json"
 has_save=FileAccess.file_exists(save_path) and not diagnostic
 touchdown=has_save or diagnostic
 set_player_pos(world.ground(SPAWN.x,SPAWN.z)+Vector3.UP*.05)
 update_camera()
 if diagnostic: call_deferred("verify")

func setup_player():
 player.collision_layer=4
 player.collision_mask=3
 player.floor_max_angle=deg_to_rad(56.0)
 player.floor_snap_length=0.25
 var cs=CollisionShape3D.new()
 var cap=CapsuleShape3D.new()
 cap.radius=0.30
 cap.height=1.80
 cs.shape=cap
 cs.position=Vector3(0,0.90,0)
 player.add_child(cs)
 add_child(player)

func set_player_pos(p):
 pos=p
 player.position=p
 player.velocity=Vector3.ZERO

func say(text,seconds=6.,sender="MARA   /   SHIP AI"):
 message=text
 message_time=seconds
 channel=sender

func begin():
 touchdown=true
 set_player_pos(world.ground(SPAWN.x,SPAWN.z)+Vector3.UP*.05)
 update_camera()
 mode="play"
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if not diagnostic else Input.MOUSE_MODE_VISIBLE
 reset_armed=false
 say("Strip the orange cargo cases for alloy, then press B to build your shelter piece by piece. Q scans nearby supplies.",8.)

func pause_play():
 mode="pause"
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 save_game()

func resume_play():
 mode="play"
 reset_armed=false
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if not diagnostic else Input.MOUSE_MODE_VISIBLE

func _notification(what):
 if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and mode=="play" and not diagnostic: pause_play()
 if what==NOTIFICATION_WM_CLOSE_REQUEST and mode=="play": save_game()

func _input(event):
 if diagnostic: return
 if event is InputEventMouseMotion and mode=="play":
  yaw-=event.relative.x*.00235
  pitch=clamp(pitch-event.relative.y*.00235,-1.43,1.4)
  return
 if event is InputEventMouseButton and event.pressed and mode=="play" and building:
  if event.button_index==MOUSE_BUTTON_WHEEL_UP:
   builder.rotate_piece(1)
   return
  if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
   builder.rotate_piece(-1)
   return
  if event.button_index==MOUSE_BUTTON_RIGHT:
   dismantle_aimed()
   return
 var primary=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
 var key=0
 if event is InputEventKey and event.pressed and not event.echo: key=event.keycode
 if key==0 and not primary: return
 if key==KEY_F11:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
  return
 if mode=="intro":
  if not touchdown and (primary or key in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER,KEY_E]):
   touchdown=true
   update_camera()
   return
  if has_save and key==KEY_N:
   if reset_armed:
    has_save=false
    reset_armed=false
   else: reset_armed=true
  elif primary or key in [KEY_E,KEY_ENTER,KEY_SPACE]:
   if has_save: load_game()
   elif page<INTRO.size()-1: page+=1
   else: begin()
  elif key==KEY_ESCAPE and not has_save: begin()
  return
 if mode=="pause":
  if key==KEY_X: get_tree().quit()
  if key in [KEY_ESCAPE,KEY_ENTER] or primary: resume_play()
  return
 if mode=="contact":
  if primary or key in [KEY_ENTER,KEY_E,KEY_SPACE]:
   page+=1
   if page>2:
    heard=true
    resume_play()
    say("New entry in the survey record. Permanent habitation confirmed. Population, one very stubborn human.",9.)
    save_game()
  return
 if building:
  var num_keys=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0]
  var idx=num_keys.find(key)
  if idx!=-1:
   builder.select_piece(idx)
   return
  if key==KEY_R:
   builder.rotate_piece(-1 if Input.is_key_pressed(KEY_SHIFT) else 1)
   return
 match key:
  KEY_ESCAPE:
   if building:
    building=false
    builder.set_ghost_visible(false)
   else: pause_play()
  KEY_E: interact()
  KEY_Q: scanner=8.
  KEY_SPACE:
   if player.is_on_floor() and stamina>=8:
    player.velocity.y=5.9
    stamina-=8
  KEY_B:
   building=not building
   builder.set_ghost_visible(building)
  KEY_F: torch.visible=not torch.visible
  KEY_F5:
   if save_game(): say("Flight record saved.",2.)
 if primary and building: interact()

func update_camera():
 aim=Vector3(-sin(yaw),0,-cos(yaw))
 cam.position=pos+Vector3.UP*(1.66+sin(bob)*.029)
 cam.rotation=Vector3(pitch,yaw,0)

func move_player(delta,move,sprint):
 var speed=4.5
 if sprint and stamina>1 and move.length()>.1:
  speed=7.6
  stamina=max(0.,stamina-delta*12)
 else: stamina=min(100.,stamina+delta*15)
 var horiz=move.normalized()*speed if move.length()>.01 else Vector3.ZERO
 player.velocity.x=horiz.x
 player.velocity.z=horiz.z
 if not player.is_on_floor():
  player.velocity.y-=11.2*delta
 elif player.velocity.y<0:
  player.velocity.y=0.
 player.move_and_slide()
 var flat=Vector2(player.position.x,player.position.z)
 if flat.length()>37.:
  flat=flat.normalized()*37.
  player.position.x=flat.x
  player.position.z=flat.y
  if message_time<=0: say("Suit tether limit. The valley beyond is outside this survey.",3.)
 pos=player.position
 if player.is_on_floor() and move.length()>.05:
  bob+=move.length()*speed*delta*1.8
 update_camera()

func find_target():
 target=null
 prompt=""
 if building:
  var free_place=Input.is_key_pressed(KEY_ALT)
  valid_site=builder.update_preview(cam,pos,bag,free_place)
  var d=builder.piece_def(builder.selected)
  if valid_site:
   var tag="SNAP" if builder.preview_snapped else "FREE"
   prompt="LMB / E    Place "+d.name+" ("+builder.cost_text(d.cost)+")  ["+tag+"]"
  else:
   prompt=d.name+"    /    "+(builder.preview_reason if builder.preview_reason!="" else "Cannot place here")
  return
 var best=4.
 for n in world.nodes:
  if n.taken: continue
  var d=n.root.position+Vector3.UP*.7-cam.position
  var dist=d.length()
  var alignment=aim.dot(Vector3(d.x,0,d.z).normalized())
  if dist>3.35 or (alignment<.45 and dist>1.55): continue
  var score=dist-alignment*1.4
  if score<best:
   best=score
   target=n
 if target:
  prompt="E    Gather "+LABELS[target.type]+"    +"+str([2,2,1][target.type])
  return
 var beacon=builder.nearest_piece(pos,"beacon",3.5)
 if beacon:
  prompt="E    Listen for survivors" if not heard else "E    Rest until morning"
  return
 var heater=builder.nearest_piece(pos,"heater",3.5)
 if heater and heard and shelter.sheltered:
  prompt="E    Rest until morning"

func dismantle_aimed():
 if not building or not builder.aim_dismantle:
  return
 var rec=builder.aim_dismantle
 var d=builder.piece_def(rec.id)
 var refund=builder.remove_piece(rec)
 if refund:
  for i in 3: bag[i]+=refund[i]
  builder.aim_dismantle=null
  say("Dismantled "+d.name+"  /  Refunded "+builder.cost_text(refund),2.4,"SUIT   /   BUILD")
  save_game()

func interact():
 find_target()
 if building:
  if not valid_site:
   say(builder.preview_reason if builder.preview_reason!="" else "Find clear ground or snap to an existing piece.",3.)
   return
  var d=builder.piece_def(builder.selected)
  for i in 3: bag[i]-=d.cost[i]
  var placed=builder.place_piece(d.id,builder.preview_pos,builder.preview_rot)
  if builder.pieces.size()==1:
   say("First piece down. Snap walls, doorways, floors, or roofs onto it — use 1-0 to switch, R or scroll to rotate, RMB to dismantle.",7.)
  elif d.id=="beacon" and not heard:
   say("Distress beacon online. Press B to exit build mode, then E at the beacon to listen on the emergency band.",6.)
  elif d.id=="heater":
   say("Heater online. Put a roof and walls around it to hold the warmth through the night.",5.)
  else:
   say("Built "+d.name,1.5,"SUIT   /   BUILD")
  find_target()
  save_game()
  return
 if target:
  var t=target.type
  target.taken=true
  target.root.visible=false
  bag[t]+=[2,2,1][t]
  if t==0 and bag[0]==2 and builder.pieces.size()==0: say("Press B to open Build Mode. Pick pieces with 1-0, rotate with R or scroll, left-click to place.",7.)
  elif t==1 and bag[t]==2: say("Reed fiber is waterproof. Good for sloped roofing panels.",5.)
  elif t==2 and bag[t]==1: say("Flux crystal — powers heaters and the distress beacon.",5.)
  else: say("Recovered  /  "+LABELS[t]+"  +"+str([2,2,1][t]),1.8,"SUIT   /   PACK")
  find_target()
  return
 var beacon=builder.nearest_piece(pos,"beacon",3.5)
 if beacon:
  if not heard:
   mode="contact"
   page=0
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  else:
   elapsed=(floor(elapsed/360.)+1.)*360.
   warmth=100.
   say("Morning. Your shelter held through the cold. Updating the survey.",5.)
   save_game()
  return
 var heater=builder.nearest_piece(pos,"heater",3.5)
 if heater and heard and shelter.sheltered:
  elapsed=(floor(elapsed/360.)+1.)*360.
  warmth=100.
  say("Morning. Warm and dry. Updating the survey.",5.)
  save_game()
  return
 scanner=5.

func climate(dt):
 var cycle=fmod(elapsed,360.)
 day=1.-smoothstep(195.,252.,cycle)+smoothstep(326.,360.,cycle)
 world.set_day(day)
 shelter=builder.shelter_state(pos)
 if day>.44:
  warmth=min(100.,warmth+dt*6.)
 else:
  if not night_seen:
   say("Temperature falling. Get under a roof with walls, place a heater, or return to the wreck for emergency heat.",7.)
   night_seen=true
  if shelter.sheltered and shelter.warm_heater:
   warmth=min(100.,warmth+dt*8.)
  elif shelter.sheltered:
   warmth=min(100.,warmth+dt*2.5)
  elif shelter.warm_heater:
   warmth=min(100.,warmth+dt*4.)
  elif pos.distance_to(WRECK_POS)<7.5:
   warmth=min(100.,warmth+dt*3.)
  else:
   warmth-=dt*1.85
 if warmth<=0.:
  recoveries+=1
  warmth=80.
  set_player_pos(world.ground(SPAWN.x,SPAWN.z)+Vector3.UP*.05)
  yaw=0.
  pitch=0.
  elapsed=(floor(elapsed/360.)+1.)*360.
  say("Emergency retrieval. I used the last of the pod’s heat to get you through the night. Your supplies are intact.",9.)

func _process(delta):
 hud.queue_redraw()
 if not touchdown and mode=="intro":
  opening_time+=min(delta,.05)
  var t=clampf(opening_time/4.2,0.,1.)
  var descent=pow(1.-t,1.35)
  cam.position=Vector3(12.*descent,1.66+descent*65.,6.+descent*46.)
  cam.rotation=Vector3(-.87*descent+.025*sin(t*89.),.16*descent,-.58*descent+.035*sin(t*43.))
  if t>=1.:
   touchdown=true
   update_camera()
  return
 if diagnostic or mode!="play": return
 var dt=min(delta,.06)
 elapsed+=dt
 var move=Vector3.ZERO
 if Input.is_physical_key_pressed(KEY_W): move+=aim
 if Input.is_physical_key_pressed(KEY_S): move-=aim
 if Input.is_physical_key_pressed(KEY_D): move+=aim.cross(Vector3.UP)
 if Input.is_physical_key_pressed(KEY_A): move-=aim.cross(Vector3.UP)
 move_player(dt,move,Input.is_key_pressed(KEY_SHIFT))
 find_target()
 climate(dt)
 scanner=max(0.,scanner-dt)
 message_time-=dt
 save_timer+=dt
 if save_timer>20: save_game()

func save_game():
 if mode=="intro": return false
 var taken=[]
 for i in world.nodes.size():
  if world.nodes[i].taken: taken.append(i)
 var data={"version":2,"pos":[pos.x,pos.y,pos.z],"yaw":yaw,"pitch":pitch,"bag":bag,"elapsed":elapsed,"warmth":warmth,"taken":taken,"pieces":builder.serialize(),"heard":heard,"recoveries":recoveries}
 var f=FileAccess.open(save_path+".tmp",FileAccess.WRITE)
 if not f:
  say("Could not write the save.",4.)
  return false
 f.store_string(JSON.stringify(data))
 f.close()
 save_timer=0.
 var err=DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path+".tmp"),ProjectSettings.globalize_path(save_path))
 if err!=OK: say("Save could not be replaced.",4.)
 return err==OK

func load_game():
 var data=JSON.parse_string(FileAccess.get_file_as_string(save_path))
 if not data is Dictionary or not data.has("pieces"):
  reset_armed=true
  return
 builder.deserialize(data.pieces)
 for i in data.taken:
  var idx=int(i)
  if idx>=0 and idx<world.nodes.size():
   var n=world.nodes[idx]
   n.taken=true
   n.root.visible=false
 for i in 3: bag[i]=int(data.bag[i])
 if data.pos.size()==3:
  set_player_pos(Vector3(float(data.pos[0]),float(data.pos[1]),float(data.pos[2])))
 else:
  set_player_pos(world.ground(float(data.pos[0]),float(data.pos[1]))+Vector3.UP*.05)
 yaw=float(data.yaw)
 pitch=float(data.pitch)
 elapsed=float(data.elapsed)
 warmth=float(data.warmth)
 heard=bool(data.heard)
 recoveries=int(data.recoveries)
 update_camera()
 resume_play()
 say("Link restored. B opens Build Mode, Q scans for supplies.",4.)

func shot(name):
 if test_arg!="--capture": return
 await get_tree().process_frame
 await RenderingServer.frame_post_draw
 var img=get_viewport().get_texture().get_image()
 var path=OS.get_environment("LANDING_CAPTURES")
 if path!="": print("SHOT ",name," ",img.save_png(path+"/"+name+".png"))

func verify():
 await get_tree().physics_frame
 await get_tree().physics_frame
 touchdown=false
 for i in 45: _process(.05)
 await shot("Entry")
 for i in 85: _process(.05)
 assert(touchdown)
 await shot("Landing")
 begin()
 scanner=5.
 find_target()
 await shot("Scanner")
 # Gather resources: 3 alloy (+6), 3 reeds (+6), 2 crystals (+2)
 for i in [0,1,2,3,4,5,6,7]:
  var n=world.nodes[i]
  set_player_pos(n.root.position+Vector3(0,0.05,1.2))
  yaw=0.
  pitch=0.
  update_camera()
  interact()
  assert(n.taken,"Failed pickup "+str(i))
 assert(bag==[6,6,2],"Unexpected bag: "+str(bag))
 # Give enough alloy to test full modular shelter + heater + beacon + dismantle
 bag[0]+=6
 # Build a modular 1x1 cabin with foundation, 2 walls, doorway, floor-roof, heater, beacon
 var base_y=world.height(0.0,8.0)+0.30
 var base_p=Vector3(0.0,base_y,8.0)
 var f1=builder.place_piece("foundation",base_p,0.0)
 var w1=builder.place_piece("wall",base_p+Vector3(0,0,-1.0),0.0)
 var w2=builder.place_piece("wall",base_p+Vector3(-1.0,0,0),PI*0.5)
 var w3=builder.place_piece("wall",base_p+Vector3(1.0,0,0),-PI*0.5)
 var d1=builder.place_piece("doorway",base_p+Vector3(0,0,1.0),PI)
 var r1=builder.place_piece("floor",base_p+Vector3(0,2.5,0),0.0)
 var h1=builder.place_piece("heater",base_p+Vector3(-0.5,0,-0.4),0.0)
 var b1=builder.place_piece("beacon",base_p+Vector3(0.3,0,-0.4),0.0)
 assert(builder.pieces.size()==8)
 # Test socket snapping: aim near f1's +X edge to snap a second foundation
 await get_tree().physics_frame
 await get_tree().physics_frame
 building=true
 builder.select_piece(0) # foundation
 set_player_pos(base_p+Vector3(2.0,0.1,3.5))
 yaw=0.0
 pitch=-0.55
 update_camera()
 valid_site=builder.update_preview(cam,pos,bag,false)
 assert(valid_site and builder.preview_snapped,"Expected snapped foundation")
 var snapped_rec=builder.place_piece("foundation",builder.preview_pos,builder.preview_rot)
 assert(builder.pieces.size()==9)
 # Test dismantle + refund
 var before_alloy=bag[0]
 var refund=builder.remove_piece(snapped_rec)
 assert(refund==[1,0,0])
 bag[0]+=refund[0]
 assert(bag[0]==before_alloy+1 and builder.pieces.size()==8)
 building=false
 builder.set_ghost_visible(false)
 # Test night cold outside
 elapsed=276.
 set_player_pos(world.ground(8.0,8.0)+Vector3.UP*.05)
 await get_tree().physics_frame
 climate(7.)
 assert(not shelter.sheltered,"Should be outside")
 assert(warmth<100.,"Should lose warmth outside at night")
 # Test walking inside doorway onto foundation and warming up
 set_player_pos(base_p+Vector3(0,0.05,0.2))
 await get_tree().physics_frame
 climate(10.)
 assert(shelter.sheltered and shelter.warm_heater,"Should be sheltered with heater")
 assert(warmth==100.,"Should recover warmth inside")
 await shot("Beacon")
 # Trigger distress beacon
 interact()
 assert(mode=="contact","Expected contact mode at beacon")
 await shot("Contact")
 heard=true
 mode="play"
 assert(save_game())
 assert(FileAccess.file_exists(save_path))
 # Reload into fresh world/builder
 builder.free()
 world.free()
 world=preload("res://basin.gd").new()
 add_child(world)
 world.build()
 builder=preload("res://build.gd").new()
 add_child(builder)
 builder.setup(world)
 bag=[0,0,0]
 heard=false
 load_game()
 await get_tree().physics_frame
 await get_tree().physics_frame
 assert(builder.pieces.size()==8,"Reloaded piece count mismatch: "+str(builder.pieces.size()))
 assert(heard and world.nodes[7].taken and world.nodes[0].taken)
 shelter=builder.shelter_state(pos)
 assert(shelter.sheltered and shelter.warm_heater,"Reloaded shelter check failed")
 assert(save_game())
 DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
 print("PASS pickups, modular build, snapping, dismantle, physics, shelter, heater, beacon, save and reload")
 get_tree().quit()
