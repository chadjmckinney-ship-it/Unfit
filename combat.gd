extends Node3D
# The player's side of a fight: health, blocking, dodging, parrying, spear and sling. g is landing.gd.

const BASE_HEALTH=60.
const WEAPONS=[{"id":"cutter","name":"Cutter"},{"id":"spear","name":"Spear"},{"id":"sling","name":"Sling"},{"id":"grader","name":"Grader"}]
const REACH=3.2
const SPEAR_DAMAGE=15.
const SPEAR_COST=6.
# The thrust takes SWING seconds and connects at STRIKE
const SWING=.46
const STRIKE=.15
const BLOCK_COST=10.
# Raise the block this soon before a bite to turn it aside
const PARRY=.25
const DODGE_COST=12.
const DODGE_TIME=.32
const DODGE_SPEED=11.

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
var strike=-1.
var guard_age=99.
var lowered=99.
var was_blocking=false
var dodging=0.
var dodge_wait=0.
var dodge_dir=Vector3.ZERO
var kick=Vector3.ZERO
var mark=0.
var mark_big=false
var freeze=0.
var bits=[]
var taught=false
var parried_once=false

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
 if freeze>0.: freeze-=dt
 else: swing=max(0.,swing-dt/(SWING if held==1 else .28))
 if strike>=0.:
  strike-=dt
  if strike<0.: land()
 dodging=max(0.,dodging-dt)
 dodge_wait=max(0.,dodge_wait-dt)
 mark=max(0.,mark-dt*4.)
 kick=kick.lerp(Vector3.ZERO,min(1.,dt*9.))
 scatter(dt)
 flash=max(0.,flash-dt*1.8)
 since_hit+=dt
 health=min(health,max_health())
 if since_hit>8.: health=min(max_health(),health+dt*1.5*g.food.recovery())
 if not g.diagnostic:
  # Both hands are busy while you work a carcass; Grader uses RMB to cycle modes
  blocking=held!=3 and not g.building and not g.creatures.working and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
  if held>0 and held<3 and not g.building and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): attack()
 if dodging>0.: blocking=false
 guard(dt)
 fly(dt)
 pose(dt)

# Tapping the block over and over is not a parry: the guard has to have been down a moment
func guard(dt):
 if blocking and not was_blocking: guard_age=0. if lowered>.35 else 99.
 elif blocking: guard_age+=dt
 lowered=0. if blocking else lowered+dt
 was_blocking=blocking

func ready_to_dodge(): return not g.building and held!=3 and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
func dodge(way):
 if dodging>0. or dodge_wait>0. or g.stamina<DODGE_COST: return false
 way.y=0.
 dodge_dir=way.normalized() if way.length()>.01 else -g.aim
 g.stamina-=DODGE_COST
 dodging=DODGE_TIME
 dodge_wait=DODGE_TIME+.25
 strike=-1.
 kick=Vector3(-.03,0,-.09*signf(dodge_dir.dot(g.aim.cross(Vector3.UP))))
 return true

func burst(at,tone,count=8,speed=3.2):
 for i in count:
  var b=g.world.box(self,at,Vector3.ONE*randf_range(.03,.075),tone,.6)
  b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  bits.append({"node":b,"vel":Vector3(randf_range(-1.,1.),randf_range(.1,1.3),randf_range(-1.,1.))*speed,"life":randf_range(.22,.45)})
func scatter(dt):
 for b in bits:
  b.life-=dt
  b.vel.y-=11.*dt
  b.node.position+=b.vel*dt
  if b.life<=0.: b.node.queue_free()
 bits=bits.filter(func(b): return b.life>0.)
# Called when something the player threw or thrust connects
func felt(c,by):
 mark=1.
 mark_big=c.state=="dead"
 if by=="spear":
  freeze=.07
  kick=Vector3(.016,0,0)
 var from=g.pos+Vector3.UP*1.35
 var middle=c.position+Vector3.UP*(.95 if c.kind=="grimmaw" else 1.1)
 burst(middle+(from-middle).normalized()*.45,"ff8a70",11 if c.state in ["winded","stagger"] else 7)

func pose(_dt):
 for i in WEAPONS.size(): models[i].visible=i==(0 if g.creatures.working else held) and not (g.building or g.mode in ["intro","menu"])
 var push=sin(swing*PI)
 view.position=Vector3(.33,-.3,-.52)
 view.rotation=Vector3(.04,.09,0)
 if held==1:
  # Draw back, drive through the middle of the view, recover
  var p=1.-swing if swing>0. else 0.
  var out=-.22*sin(clampf(p/.18,0.,1.)*PI*.5) if p<.18 else lerpf(-.22,1.,smoothstep(.18,.33,p))*(1.-smoothstep(.5,1.,p))
  var centre=clampf(out,0.,1.)
  view.position=view.position.lerp(Vector3(.07,-.17,-.52),centre)
  view.position.z-=out*.85
  view.rotation=view.rotation.lerp(Vector3(.05,0,0),centre)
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
  if g.stamina<SPEAR_COST: return false
  g.stamina-=SPEAR_COST
  cooldown=.6
  swing=1.
  strike=STRIKE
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

func land():
 strike=-1.
 var c=g.creatures.in_reach(REACH,.62)
 if c: g.creatures.hurt(c,SPEAR_DAMAGE,"spear")
 else:
  var at=g.strider.in_reach(REACH)
  if at!=null:
   g.strider.hurt(SPEAR_DAMAGE,"spear",at+Vector3.UP*1.2)
   return g.strider
  g.creatures.sound("whiff")
 return c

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
  elif g.strider.on_path(from,to):
   g.strider.hurt(10.,"sling",to)
   s.life=0.
  s.node.position=to
 for s in shots:
  if s.life<=0.: s.node.queue_free()
 shots=shots.filter(func(s): return s.life>0.)

# Returns "dodged", "parried", "blocked" or "hit". A block has to face the attacker and costs stamina.
# Heavy blows can't be parried, and a block only takes half.
func take(amount,from,heavy=false):
 var d=from-g.pos
 d.y=0.
 if dodging>0.: return "dodged"
 since_hit=0.
 var facing=g.aim.dot(d.normalized())>.3
 var hands=g.pos+Vector3.UP*1.35+g.aim*.9
 if blocking and facing and guard_age<=PARRY and not heavy:
  g.creatures.sound("clang")
  burst(hands,"fff0b0",14,4.5)
  kick=Vector3(.02,0,0)
  mark=1.
  if not parried_once:
   parried_once=true
   g.say("You hit it in the face at the exact moment it tried to eat you. It is reconsidering its career.",5.)
  return "parried"
 var result="hit"
 if g.has_gear("hide_vest"): amount*=.8
 var effort=BLOCK_COST*(2. if heavy else 1.)
 if blocking and g.stamina>=effort and facing:
  g.stamina-=effort
  amount*=.5 if heavy else .25
  result="blocked"
  g.creatures.sound("clang")
  burst(hands,"ffd489",6)
  kick=Vector3(-.03,0,0)
 else:
  flash=1.
  kick=Vector3(-.07,0,.07*(1. if g.aim.cross(Vector3.UP).dot(d)<0. else -1.))
 health-=amount
 if health<=0.: down()
 return result

func down():
 if g.end_run("Combat"): return
 g.recoveries+=1
 g.food.active=[]
 g.food.drinks.clear()
 g.elapsed=(floor(g.elapsed/g.Clock.DAY)+1.)*g.Clock.DAY
 g.warmth=80.
 health=30.
 g.stamina=g.food.max_stamina()
 since_hit=0.
 blocking=false
 dodging=0.
 strike=-1.
 kick=Vector3.ZERO
 g.creatures.clear_wild()
 g.trip.recover()
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 g.say("You were unconscious for nine hours. Most species call that dying. Your supplies are intact. Your dinner is not.",9.)
 g.save_game()

func serialize(): return {"health":health,"held":held,"taught":taught}
func deserialize(d):
 held=0
 health=max_health()
 since_hit=99.
 if not d is Dictionary: return
 taught=d.get("taught",false)==true
 health=clampf(float(d.get("health",health)),1.,max_health())
 var h=clampi(int(d.get("held",0)),0,WEAPONS.size()-1)
 if has(WEAPONS[h].id): held=h
