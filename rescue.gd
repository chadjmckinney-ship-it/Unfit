extends Node3D

# The radio is a hint. Only physically bringing Issa to warmth releases the suit.
enum { STRANDED, CARRYING, SAFE }
const DISTRESS=Color("ffbb77")
const TEAL=Color("74ffe1")
var game
var w
var stage=STRANDED
var pod
var issa
var pulse
var home=Vector3.ZERO
var cook=preload("res://bodd_rescue.gd").new()
var residents=preload("res://residency.gd").new()
var spotted=false
var warned=false
var chart=preload("res://basin_map.gd").new()

func setup(g):
 game=g
 residents.g=g
 cook.g=g
 w=g.world
 pod=w.group(self,w.ground(w.ISSA_SITE.x,w.ISSA_SITE.y))
 pod.rotation.y=-.84 if w.layout.key=="" else -w.ISSA_SITE.angle()-PI*.5
 var hull=w.group(pod,Vector3(0,.12,-2.25))
 hull.rotation.z=-.18
 hull.rotation.x=.15
 w.orb(hull,Vector3(0,1.36,0),Vector3(3.,4.3,2.9),"a4bbc4")
 for side in [-1,1]:
  w.box(hull,Vector3(side*1.34,1.35,0),Vector3(.22,2.52,1.1),"db603a").rotation.z=-side*.17
  w.rod(hull,Vector3(.9*side,1.4,0),Vector3(2.25*side,-.6,.65),.13,"4f4557")
 w.orb(hull,Vector3(0,1.85,.73),Vector3(2.72,3.13,1.68),"182b40")
 for i in 7: w.box(hull,Vector3((i-3)*.21,3.12,1.1),Vector3(.14,.15,.18),"ffab55",2.)
 w.rod(hull,Vector3(.82,2.,-.3),Vector3(.82,6.,-.3),.06,"47394e")
 # Capture the shell, landing legs and aerial before adding the signal effect.
 var pose=w.global_transform.affine_inverse()*hull.global_transform
 w.register_block(pose.origin,1.54,w.SurfaceCollision.from_model(hull),pose)
 pulse=w.group(hull,Vector3(.82,6.,-.3))
 w.orb(pulse,Vector3.ZERO,Vector3.ONE*.48,"ff784a",4.)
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
 issa.position=home if stage==SAFE else pod.position
 issa.rotation.y=pod.rotation.y
 issa.cold=0. if stage==SAFE else 1.
 issa.pose(game,0.,stage==STRANDED,stage==CARRYING)

func serialize():
 var state=residents.serialize()
 return {"stage":stage,"spotted":spotted,"home":[home.x,home.y,home.z],"residency":state,"bodd":cook.serialize()}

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

func here()->Vector2:
 return Vector2(game.pos.x,game.pos.z)

func remaining():
 return w.TETHER-here().distance_to(w.WRECK)

func known():
 return game.heard or spotted

func tick(dt=0.):
 if stage==SAFE:
  residents.tick(dt)
  cook.tick(dt)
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

func interaction():
 if stage==STRANDED and game.pos.distance_to(issa.position)<3.5: return "E    Carry Issa to warmth"
 if stage==CARRYING and can_deliver(): return "E    Set Issa down and repair the suit"
 if stage==SAFE and game.pos.distance_to(issa.position)<2.7:
  var to=issa.position-game.pos
  to.y=0.
  var facing=game.aim.dot(to.normalized())
  if facing>.83 and game.near_fixture()=="": return "E    Talk to Issa"
  if residents.bed and facing>.96:
   var target=issa.global_position+Vector3.UP*1.36
   if (-game.cam.global_basis.z).dot(game.cam.global_position.direction_to(target))>.965:
    var sight=PhysicsRayQueryParameters3D.create(game.cam.global_position,target,3)
    if game.get_world_3d().direct_space_state.intersect_ray(sight).is_empty(): return "E    Talk to Issa"
 return ""

func interact():
 if interaction()=="": return false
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

func draw_navigation(h):
 var col=TEAL if w.rescued or remaining()>18. else DISTRESS
 h.panel(909,161,346,37,col)
 var t=game.trip
 var status="SUIT ONLINE" if w.rescued else "TETHER   %d / %d m"%[mini(int(w.TETHER),roundi(here().distance_to(w.WRECK))),int(w.TETHER)]
 if t.powered():
  var fraction=1.
  status="V   OVERDRIVE   READY"
  if t.driving:
   var left=t.active_until-game.elapsed
   status="OVERDRIVE   "+h.clock(ceili(left))
   fraction=left/t.DURATION
   col=h.ORANGE if left<=15. else h.ICE
  elif t.charge_left()>0.:
   status="RECHARGING   "+h.clock(ceili(t.charge_left()))
   fraction=1.-t.charge_left()/game.Clock.DAY
   col=h.DIM
  h.rect(926,191,215,3,Color("284857"))
  h.rect(926,191,215*fraction,3,h.ICE if not t.driving else col)
 h.label(926,185,status,col)
 h.label(1168,185,"M  MAP",h.PALE)
 h.anchor_at(h.TOP,1.2)
 if w.rescued:
  if w.margin(here())<12.: h.center(147,"World boundary   /   Turn inland",18,DISTRESS,h.bold)
 elif remaining()<18.:
  h.center(147,"Crash tether   /   %d m remaining"%maxi(0,ceili(remaining())),18,DISTRESS,h.bold)
 var aim_at=pod.position
 var marker="ISSA" if known() else "SOS"
 if stage==CARRYING:
  aim_at=warm_target()
  marker="WRECK" if aim_at==game.WRECK_POS else "HEATER"
 elif stage==SAFE:
  if chart.marks.compass(h,game.trip): return true
  var route=game.trip.route()
  if not route: return false
  aim_at=Vector3(route.p.x,game.pos.y,route.p.y)
  marker=route.label
 var diff=aim_at-game.pos
 var angle=atan2(game.aim.cross(Vector3.UP).dot(diff),game.aim.dot(diff))
 var x=clampf(640.+angle*270.,h.compass_min()+85,h.compass_max()-85)
 if diff.length()>3.5:
  h.panel(x-85,72,170,32,DISTRESS)
  h.txt(Vector2(x-85,94),("< " if angle<-.12 else "")+marker+" "+game.trip.distance_text(diff.length())+(" >" if angle>.12 else ""),16,DISTRESS,h.mono,HORIZONTAL_ALIGNMENT_CENTER,170)
 return true
