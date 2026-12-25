extends Node3D
# The player's side of a fight: health, blocking, spear and sling. g is landing.gd.

const BASE_HEALTH=60.
const WEAPONS=[
 {"id":"cutter","name":"Cutter","need":[0,0,0,0,0],"text":"Trees and rocks"},
 {"id":"spear","name":"Spear","need":[2,1,1,0,0],"text":"12 damage up close, 8 stamina a strike"},
 {"id":"sling","name":"Sling","need":[1,0,2,0,0],"text":"10 damage at range, 1 stone a shot"}]
const REACH=2.9
const BLOCK_COST=15.
const BENCH_RANGE=6.2

var g
var health=BASE_HEALTH
var owned=["cutter"]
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
 for i in 3:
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
 for o in view.find_children("*","MeshInstance3D",true,false): o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.cam.add_child(view)
 pose(0.)

func max_health(): return BASE_HEALTH+g.food.total("health")
func has(id): return id in owned

func select(i):
 if WEAPONS[i].id in owned: held=i
 else: g.say("Make a "+WEAPONS[i].name.to_lower()+" at the wreck first.",3.,"SUIT   /   TOOLS")

func near_bench():
 var d=g.WRECK_POS-g.pos
 d.y=0.
 return d.length()<BENCH_RANGE and g.aim.dot(d.normalized())>.35
func can_craft(i):
 for k in 5:
  if g.bag[k]<WEAPONS[i].need[k]: return false
 return not has(WEAPONS[i].id)
func craft(i):
 if not can_craft(i): return false
 for k in 5: g.bag[k]-=WEAPONS[i].need[k]
 owned.append(WEAPONS[i].id)
 held=i
 g.say("A sharpened stick. Your species conquered a planet with those. I’ve read the file twice." if i==1 else "You intend to throw rocks at it. Statistically, for humans, this works.",7.)
 g.save_game()
 return true

func tick(dt):
 cooldown=max(0.,cooldown-dt)
 swing=max(0.,swing-dt*3.6)
 flash=max(0.,flash-dt*1.8)
 since_hit+=dt
 health=min(health,max_health())
 if since_hit>8.: health=min(max_health(),health+dt*1.5*g.food.recovery())
 if not g.diagnostic:
  blocking=not g.building and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
  if held>0 and not g.building and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): attack()
 fly(dt)
 pose(dt)

func pose(_dt):
 for i in 3: models[i].visible=i==held and not (g.building or g.mode in ["intro","menu"])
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
 elif blocking: view.position.y+=.1

func attack():
 if cooldown>0. or blocking: return false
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
  ball.position=g.cam.global_position+dir*.5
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
  var wall=space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,3))
  # Rock collision is a tall column; above the visible stone a shot should sail over
  if not wall.is_empty() and wall.collider.has_meta("harvestable"):
   var rock=wall.collider.get_meta("harvestable")
   if rock.kind=="rock" and wall.position.y>rock.pos.y+rock.scale*.85: wall={}
  if not wall.is_empty() and (not struck or from.distance_to(wall.position)<from.distance_to(struck.position+Vector3.UP*.7)-.7): s.life=0.
  elif struck:
   g.creatures.hurt(struck,10.)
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
 if blocking and g.stamina>=BLOCK_COST and g.aim.dot(d.normalized())>.3:
  g.stamina-=BLOCK_COST
  amount*=.25
  result="blocked"
 else: flash=1.
 health-=amount
 if health<=0.: down()
 return result

func down():
 g.recoveries+=1
 g.food.active=[]
 g.food.coffee_left=0.
 g.elapsed=(floor(g.elapsed/360.)+1.)*360.
 g.warmth=80.
 health=30.
 g.stamina=g.food.max_stamina()
 since_hit=0.
 blocking=false
 g.creatures.clear_wild()
 g.set_player_pos(g.world.ground(g.SPAWN.x,g.SPAWN.z)+Vector3.UP*.05)
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 g.say("You were unconscious for nine hours. Most species call that dying. Your supplies are intact. Your dinner is not.",9.)
 g.save_game()

func serialize(): return {"health":health,"owned":owned,"held":held}
func deserialize(d):
 owned=["cutter"]
 held=0
 health=max_health()
 since_hit=99.
 if not d is Dictionary: return
 for id in d.get("owned",[]):
  if WEAPONS.any(func(w): return w.id==id) and not has(id): owned.append(id)
 health=clampf(float(d.get("health",health)),1.,max_health())
 var h=clampi(int(d.get("held",0)),0,2)
 if has(WEAPONS[h].id): held=h
