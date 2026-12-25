extends Node3D
# The player's side of a fight: health, blocking, spear and sling. g is landing.gd.

const BASE_HEALTH=60.
const WEAPONS=[{"id":"cutter","name":"Cutter"},{"id":"spear","name":"Spear"},{"id":"sling","name":"Sling"},{"id":"grader","name":"Grader"}]
const REACH=2.9
const BLOCK_COST=15.

var g
var health=BASE_HEALTH
var held=0
var blocking=false
var cooldown=0.
var since_hit=99.
var flash=0.
var shots=[]
var swing=0.
var view=Node3D.new()
var models=[]

func setup(game):
 g=game
 for i in WEAPONS.size():
  var m=Node3D.new()
  view.add_child(m)
  models.append(m)
 var w=g.world
 w.rod(models[1],Vector3(0,0,.75),Vector3(0,0,-1.05),.022,"7c5949")
 w.taper(models[1],Vector3(0,0,-1.2),0.,.055,.34,"9bb1bf",0.,5).rotation.x=-PI/2
 w.rod(models[1],Vector3(0,0,-.98),Vector3(0,0,-1.06),.036,"d4f18a")
 w.rod(models[2],Vector3(0,-.24,0),Vector3(0,.04,0),.024,"7c5949")
 for side in [-1,1]: w.rod(models[2],Vector3(0,.04,0),Vector3(side*.1,.2,0),.019,"7c5949")
 w.rod(models[2],Vector3(-.1,.2,0),Vector3(0,.13,.14),.007,"d4f18a")
 w.rod(models[2],Vector3(.1,.2,0),Vector3(0,.13,.14),.007,"d4f18a")
 # Grader / Hoe viewmodel
 w.rod(models[3],Vector3(0,-.12,.55),Vector3(0,.08,-.72),.024,"7c5949")
 w.box(models[3],Vector3(0,-.04,-.76),Vector3(.34,.18,.04),"586878").rotation.x=.32
 w.box(models[3],Vector3(0,-.11,-.79),Vector3(.35,.035,.045),"7fffe4",1.4).rotation.x=.32
 for o in view.find_children("*","MeshInstance3D",true,false): o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.cam.add_child(view)
 pose(0.)

func max_health(): return BASE_HEALTH+g.food.total("health")
func has(id): return id=="cutter" or g.has_gear(id)

func select(i):
 if has(WEAPONS[i].id): held=i
 else: g.say("Make a "+WEAPONS[i].name.to_lower()+" at a workbench first.",3.,"SUIT   /   TOOLS")

func equip(id):
 for i in WEAPONS.size():
  if WEAPONS[i].id==id: held=i

func tick(dt):
 cooldown=max(0.,cooldown-dt)
 swing=max(0.,swing-dt*3.6)
 flash=max(0.,flash-dt*1.8)
 since_hit+=dt
 health=min(health,max_health())
 if since_hit>8.: health=min(max_health(),health+dt*1.5*g.food.recovery())
 if not g.diagnostic:
  # Both hands are busy while you work a carcass; Grader uses RMB to cycle modes
  blocking=held!=3 and not g.building and not g.creatures.working and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
  if held>0 and held<3 and not g.building and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): attack()
 fly(dt)
 pose(dt)

func pose(_dt):
 for i in WEAPONS.size(): models[i].visible=i==(0 if g.creatures.working else held) and not (g.building or g.mode in ["intro","menu"])
 var push=sin(swing*PI)
 view.position=Vector3(.33,-.3,-.52)
 view.rotation=Vector3(.04,.09,0)
 if held==1:
  view.position.z-=push*.75
  if blocking:
   view.position=Vector3(.12,-.12,-.75)
   view.rotation=Vector3(0,1.25,.25)
 elif held==2:
  view.position+=Vector3(-.08,.1,push*.18)
 elif held==3:
  view.rotation.x-=push*.58
  view.position.y-=push*.08
 elif blocking: view.position.y+=.1

func attack():
 if cooldown>0. or blocking or g.creatures.working: return false
 if held==1:
  if g.stamina<8.: return false
  g.stamina-=8.
  cooldown=.6
  swing=1.
  var c=g.creatures.in_reach(REACH)
  if c: g.creatures.hurt(c,12.)
  return true
 if held==2:
  if g.bag[1]<1:
   cooldown=.9
   g.say("The sling needs stone. Mine a boulder with the cutter.",3.,"SUIT   /   TOOLS")
   return false
  g.bag[1]-=1
  cooldown=.9
  swing=1.
  var ball=g.world.orb(self,Vector3.ZERO,Vector3.ONE*.13,"9bb1bf")
  var dir=-g.cam.global_basis.z
  ball.position=to_local(g.cam.global_position)+dir*.5
  shots.append({"node":ball,"vel":dir*34.+Vector3.UP*.8,"life":2.5})
  return true
 return false

func fly(dt):
 var space=get_world_3d().direct_space_state
 for s in shots:
  var from=s.node.position
  s.vel.y-=8.*dt
  var to=from+s.vel*dt
  s.life-=dt
  var struck=g.creatures.on_path(from,to)
  var wall=space.intersect_ray(PhysicsRayQueryParameters3D.create(to_global(from),to_global(to),3))
  # Rock collision is a tall column; above the visible stone a shot should sail over
  if not wall.is_empty() and wall.collider.has_meta("harvestable"):
   var rock=wall.collider.get_meta("harvestable")
   if rock.kind=="rock" and wall.position.y>rock.pos.y+rock.scale*.85: wall={}
  if not wall.is_empty() and (not struck or from.distance_to(to_local(wall.position))<from.distance_to(struck.position+Vector3.UP*.7)-.7): s.life=0.
  elif struck:
   g.creatures.hurt(struck,10.,"sling")
   s.life=0.
  s.node.position=to
 for s in shots:
  if s.life<=0.: s.node.queue_free()
 shots=shots.filter(func(s): return s.life>0.)

# Returns "blocked" or "hit". A block has to face the attacker and costs stamina.
func take(amount,from):
 var d=from-g.pos
 d.y=0.
 since_hit=0.
 var result="hit"
 if g.has_gear("hide_vest"): amount*=.8
 if blocking and g.stamina>=BLOCK_COST and g.aim.dot(d.normalized())>.3:
  g.stamina-=BLOCK_COST
  amount*=.25
  result="blocked"
 else: flash=1.
 health-=amount
 if health<=0.: down()
 return result

func down():
 if g.end_run("Combat"): return
 g.recoveries+=1
 g.food.active=[]
 g.food.coffee_left=0.
 g.elapsed=(floor(g.elapsed/g.Clock.DAY)+1.)*g.Clock.DAY
 g.warmth=80.
 health=30.
 g.stamina=g.food.max_stamina()
 since_hit=0.
 blocking=false
 g.creatures.clear_wild()
 g.trip.recover()
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 g.say("You were unconscious for nine hours. Most species call that dying. Your supplies are intact. Your dinner is not.",9.)
 g.save_game()

func serialize(): return {"health":health,"held":held}
func deserialize(d):
 held=0
 health=max_health()
 since_hit=99.
 if not d is Dictionary: return
 health=clampf(float(d.get("health",health)),1.,max_health())
 var h=clampi(int(d.get("held",0)),0,WEAPONS.size()-1)
 if has(WEAPONS[h].id): held=h
