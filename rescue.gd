extends Node3D

# The radio is a hint. Only physically bringing Issa to warmth releases the suit.
enum { STRANDED, CARRYING, SAFE }
const DISTRESS=Color("ffbb77")
const Pod=preload("res://escape_pod.gd")
var game
var w
var stage=STRANDED
var pod
var issa
var pulse
var ship
var smoke
var home=Vector3.ZERO
var cook=preload("res://bodd_rescue.gd").new()
var seven=preload("res://seven_rescue.gd").new()
var residents=preload("res://residency.gd").new()
var company=preload("res://company.gd").new()
# Off, everybody stays by their bed
var roam=true
var spotted=false
var warned=false
var chart=preload("res://basin_map.gd").new()

func setup(g):
 game=g
 residents.g=g
 cook.g=g
 seven.g=g
 company.g=g
 residents.errands.setup(g,residents,0.)
 cook.errands.setup(g,cook,55.)
 seven.errands.setup(g,seven,105.)
 company.home=self
 w=g.world
 pod=w.group(self,w.ground(w.ISSA_SITE.x,w.ISSA_SITE.y))
 pod.rotation.y=Pod.heading(w)
 var hull=w.group(pod,Vector3(0,.12,-2.25))
 ship=Pod.new()
 hull.add_child(ship)
 ship.position.y=-.12
 var pose=w.global_transform.affine_inverse()*ship.global_transform
 # The hull keeps its old footprint: seeded worlds were laid out around it.
 w.register_block(pose.origin,1.54,Pod.shape(),pose)
 for f in Pod.FEET: w.footprint(pose*Vector3(f.x,0,f.y),Pod.PAD)
 smoke=ship.wisp(Vector3(.34,.62,1.62))
 pulse=w.group(hull,ship.beacon()+Vector3.DOWN*.12)
 w.rod(pulse,Vector3.ZERO,Vector3.UP*18.,.061,"ff9865",2.8)
 for i in 3:
  var torus=TorusMesh.new()
  torus.inner_radius=.46+i*.17
  torus.outer_radius=torus.inner_radius+.06
  w.part(pulse,torus,Vector3.UP*(.75+i*.53),Vector3.ONE,"ff9b61",3.)
 w.lamp(hull,Vector3(0,2.9,2.65),"ffac75",.72,5.)
 issa=preload("res://issa.gd").new()
 add_child(issa)
 reset_state()

func reset_state():
 w.rescued=stage==SAFE
 pulse.visible=stage==STRANDED
 smoke.emitting=stage==STRANDED
 ship.calling(stage==STRANDED)
 issa.position=home if stage==SAFE else pod.position
 issa.rotation.y=pod.rotation.y
 issa.cold=0. if stage==SAFE else 1.
 issa.pose(game,0.,stage==STRANDED,stage==CARRYING)

func serialize():
 var state=residents.serialize()
 return {"stage":stage,"spotted":spotted,"home":[home.x,home.y,home.z],"residency":state,"bodd":cook.serialize(),"seven":seven.serialize(),"company":company.serialize()}

func restore(data):
 stage=STRANDED
 spotted=false
 if data is Dictionary:
  if data.get("stage")==SAFE:
   stage=SAFE
   var h=data.get("home",[])
   home=Vector3(h[0],h[1],h[2]) if game.records.numbers(h) and h.size()==3 else w.ground(-2.,1.)
  elif data.get("stage")==CARRYING: stage=CARRYING
  spotted=data.get("spotted",false)==true
 reset_state()
 residents.restore(data.get("residency") if data is Dictionary else null)
 cook.restore(data.get("bodd") if data is Dictionary else null)
 seven.restore(data.get("seven") if data is Dictionary else null)
 company.restore(data.get("company") if data is Dictionary else null)

# ---- Everybody at home

func people():
 var out=[]
 if stage==SAFE: out.append(residents)
 for p in [cook,seven]:
  if p.stage==p.HOME: out.append(p)
 return out

func foul():
 var s=game.weather
 return s.rain>.2 or s.storm>.2 or s.bloom.storm_front>.2 or w.wilds.flats.weather.storm>.2

func fair():
 var s=game.weather
 return game.day>.8 and s.rain<.05 and s.fog<.4 and s.cloud<.75 and not foul()

func open_sky(p): return game.creatures.ray(p+Vector3.UP*2.2,p+Vector3.UP*14.).is_empty()

# You have walked up to them and are looking at them
func asked(p):
 var to=p.body().position-game.pos
 to.y=0.
 return game.mode=="play" and to.length()<2.6 and game.aim.dot(to.normalized())>.9

func talking(p):
 return company.speaker!="" and company.cast.has(p.person().to_upper())

# Somebody looked in the face, whatever stands behind them
func faced():
 return people().any(func(p): return p.body().position.distance_to(game.pos)<2.7 and in_the_eye(p.body(),p.eye_line()))

func in_the_eye(who,height):
 var target=who.global_position+Vector3.UP*height
 if (-game.cam.global_basis.z).dot(game.cam.global_position.direction_to(target))<=.965: return false
 var sight=PhysicsRayQueryParameters3D.create(game.cam.global_position,target,3)
 return game.get_world_3d().direct_space_state.intersect_ray(sight).is_empty()

# Issa's day. The other two look after their own.
func about(dt):
 var e=residents.errands
 var talk=talking(residents)
 e.tick(dt,talk,asked(residents))
 issa.stride=e.pace if stage==SAFE else 0.
 var busy=e.there and e.spot.key in ["bench","forge","brick_forge"] and not talk and not (asked(residents) and e.asked_for>.6)
 issa.working=busy
 issa.heading=e.heading if e.walking() else e.spot.turn if busy else null

func here()->Vector2:
 return Vector2(game.pos.x,game.pos.z)

func remaining():
 return w.TETHER-here().distance_to(w.WRECK)

func known():
 return game.heard or spotted

func tick(dt=0.):
 if stage==SAFE:
  residents.tick(dt)
  about(dt)
  cook.tick(dt)
  company.tick(dt)
  seven.tick(dt)
 var p=here()
 if stage==STRANDED and not known() and (p.distance_to(w.ISSA_SITE)<34. or (game.scanner>0 and p.distance_to(w.ISSA_SITE)<game.scan_range())):
  spotted=true
  game.say("Veln life sign at the escape pod. Get close and press E to carry her.",6.)
 issa.pose(game,dt,stage==STRANDED,stage==CARRYING)
 if not w.rescued and remaining()<18. and not warned:
  warned=true
  game.say("You’re near the edge of the crash transmitter’s range. Beyond it, your suit loses power.",6.)
 elif remaining()>26.: warned=false

func warm_target():
 var heater=game.builder.nearest_heat(game.pos)
 if heater and heater.pos.distance_to(game.pos)<game.pos.distance_to(game.WRECK_POS): return heater.pos
 return game.WRECK_POS

func can_deliver():
 return game.pos.distance_to(game.WRECK_POS)<7.5 or game.builder.has_heater_near(game.pos,3.5)

# Straight ahead with nothing else in reach, or looked in the face among the furniture
func meets(who,height):
 var to=who.position-game.pos
 to.y=0.
 if to.length()>=2.7: return false
 var facing=game.aim.dot(to.normalized())
 if facing>.83 and game.near_fixture()=="": return true
 return facing>.96 and in_the_eye(who,height)

func interaction():
 if stage==STRANDED and game.pos.distance_to(issa.position)<3.5: return "E    Carry Issa to warmth"
 if stage==CARRYING and can_deliver(): return "E    Set Issa down and repair the suit"
 if stage!=SAFE: return ""
 if company.prompt()!="": return company.prompt()
 if game.pos.distance_to(issa.position)<2.7 and meets(issa,1.36): return company.issa_prompt()
 if cook.stage==cook.HOME and meets(cook.actor,.95): return "E    Talk to Bodd"
 return seven.prompt() if seven.rescued() else ""

func interact():
 var what=interaction()
 if what=="": return false
 if stage==SAFE:
  if company.prompt()!="":
   company.press()
   return true
  if what=="E    Talk to Bodd":
   company.bodd()
   return true
  if what==seven.prompt(): return seven.interact()
 match stage:
  STRANDED:
   stage=CARRYING
   spotted=true
   game.heard=true
   game.say("You can carry me AND walk? Get me to a heater or the warm hull of your wreck. I can fix that suit.",9.,"ISSA   /   VELN ENGINEER")
  CARRYING:
   stage=SAFE
   home=game.pos
   game.say("Suit fixed. You’re free to roam. I added a Settlement Core to your plans. B, then Tab, then Stations.",10.,"ISSA   /   VELN ENGINEER")
  SAFE:
   if company.issa(): return true
   if not game.strider.relay:
    game.say("See the orange light walking the rim? That’s your long-range relay, stuck in something very large. MARA needs it to hear distant signals. You can’t catch it. You can make it regret running.",9.,"ISSA   /   VELN ENGINEER")
    return true
   game.say("The survey says no one can live here. You brought me home on foot. I’m filing a correction.",7.,"ISSA   /   VELN ENGINEER")
   return true
 reset_state()
 if stage==SAFE:
  # Settle beside the player on a reachable floor, clear of walls.
  for i in 12:
   var away=Vector3.FORWARD.rotated(Vector3.UP,game.yaw+i*TAU/12.)
   var candidate=game.pos+away*1.64
   if not w.clear_at(candidate,.44): continue
   var ray=PhysicsRayQueryParameters3D.create(game.pos+Vector3.UP,candidate+Vector3.UP,3)
   if not game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
   candidate.y=game.creatures.floor_at(candidate)
   if absf(candidate.y-game.pos.y)>.6: continue
   home=candidate
   break
  issa.cold=1.
  issa.position=home
  tick()
 game.save_game()
 return true

func objective():
 if stage==CARRYING: return ["Bring Issa to warmth","E at a heater or the warm wreck"]
 if stage==SAFE: return game.trip.objective()
 if known(): return ["Rescue Issa","Reach the pod and press E to carry her"]
 return ["Follow the SOS "+w.layout.bearing(),"E to carry   /   Bring her to wreck heat"]

# Only when the ground is running out. Where things are is the minimap's business
func draw_navigation(h):
 h.anchor_at(h.TOP,1.2)
 if w.rescued:
  if w.margin(here())<12.: h.outlined(Vector2(0,147),"World boundary   /   Turn inland",18,DISTRESS,h.bold,HORIZONTAL_ALIGNMENT_CENTER,1280)
 elif remaining()<18.: h.outlined(Vector2(0,147),"Crash tether   /   %d m remaining"%maxi(0,ceili(remaining())),18,DISTRESS,h.bold,HORIZONTAL_ALIGNMENT_CENTER,1280)
