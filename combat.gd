extends Node3D
# The player's side of a fight: health, blocking, dodging, parrying, spear and sling. g is landing.gd.

const BASE_HEALTH=60.
const WEAPONS=[{"id":"cutter","name":"Cutter"},{"id":"spear","name":"Spear"},{"id":"sling","name":"Sling"},{"id":"grader","name":"Grader"},
 {"id":"canopy_bow","name":"Canopy Bow"},{"id":"alloy_spear","name":"Alloy Spear"},
 {"id":"cinder_hatchet","name":"Cinder Hatchet"},{"id":"breaker_maul","name":"Breaker Maul"},
 {"id":"mothers_thorn","name":"Mother’s Thorn"}]
enum { BOW=4, ALLOY_SPEAR, HATCHET, MAUL, THORN }
const Forge=preload("res://cinder_weapons.gd")
const Thorn=preload("res://thorn.gd")
const DRAW_TIME=.8
var drawing=false
var tension=0.
const REACH=3.2
const Gear=preload("res://equipment.gd")
const SPEAR_DAMAGE=Gear.STATS.spear.Damage
const SPEAR_COST=Gear.STATS.spear["Stamina cost"]
# The thrust takes SWING seconds and connects at STRIKE
const SWING=.46
const STRIKE=.15
const MELEE={
 1:{"reach":REACH,"swing":SWING,"hit":STRIKE,"by":"spear"},
 ALLOY_SPEAR:{"reach":3.5,"swing":SWING,"hit":STRIKE,"by":"spear"},
 HATCHET:{"reach":2.1,"swing":.36,"hit":.16,"by":"hatchet"},
 MAUL:{"reach":2.65,"swing":.96,"hit":.48,"by":"maul"},
 THORN:{"reach":3.,"swing":.85,"hit":.34,"by":"thorn"}}
# The Breaker Maul in a right-hander's hands: where the butt is, which way the
# handle runs and which way the back of the head faces. Carried low across the
# body with the head down by the right hip, out of the way of the view, lifted up
# and back over the right shoulder, driven straight down in front. The swing
# follows Meshy's Heavy_Hammer_Swing on the Titan.
# The head is turned about the handle in each so that hands locked on the handle
# keep their forearms running back to the elbows without the wrists overreaching.
const MAUL_CARRY=[Vector3(-.20,-.66,-.45),Vector3(.70,.30,-.65),Vector3(.71,-.39,.58)]
const MAUL_RAISED=[Vector3(-.02,-.22,-.50),Vector3(.30,.80,.52),Vector3(0,-.74,.67)]
const MAUL_STRUCK=[Vector3(-.05,-.50,-.50),Vector3(.12,-.20,-.98),Vector3(.20,.97,-.17)]
const MAUL_GUARD=[Vector3(-.19,-.19,-.56),Vector3(.86,.38,-.34),Vector3(.51,-.57,.65)]
# The Cinder Hatchet follows the arm instead of being posed for the view: where the
# elbow is, which way the forearm runs from it and which way the edge faces. Carried
# low at his side, drawn up beside his head, brought down in front, followed through.
const HATCHET_CARRY=[Vector3(.40,-.80,-.08),Vector3(-.10,.30,-.95),Vector3(-.2,-.6,-.77)]
const HATCHET_RAISED=[Vector3(.46,-.50,-.12),Vector3(-.12,.80,.58),Vector3(0,.6,-.8)]
const HATCHET_STRUCK=[Vector3(.30,-.58,-.33),Vector3(-.33,-.02,-.94),Vector3(-.1,-.8,-.59)]
const HATCHET_THROUGH=[Vector3(.24,-.62,-.36),Vector3(-.42,-.30,-.86),Vector3(-.2,-.9,-.4)]
const HATCHET_GUARD=[Vector3(.44,-.66,-.16),Vector3(-.50,.52,-.69),Vector3(-.6,-.2,-.77)]
const BLOCK_COST=Gear.BASE["Block cost"]
# Charges that allow shield protection read the equipped guard's leakage.
var GUARD_LEAK:
 get: return (100-block_strength())*.01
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
# How far a chop has come down, from 0 to 1 and back
var chop=0.
# How far the hand has set a one-handed weapon for a blow, from 0 when it is only carried
var cocked=0.
var view=Node3D.new()
var models=[]
var arms=preload("res://arms.gd").new()
var strike=-1.
var guard_age=99.
var lowered=99.
var was_blocking=false
var dodging=0.
var dodge_wait=0.
var dodge_dir=Vector3.ZERO
var kick=Vector3.ZERO
# Metres a second, when something knocks you back
var shove=Vector3.ZERO
var mark=0.
var mark_big=false
var freeze=0.
var bits=[]
var taught=false
var parried_once=false
# Seconds of Drape venom left in you
var venom=0.

func setup(game):
 g=game
 for i in WEAPONS.size():
  var m=Node3D.new()
  view.add_child(m)
  models.append(m)
 arms.setup(self)
 for o in view.find_children("*","MeshInstance3D",true,false): o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 view.add_child(arms)
 g.cam.add_child(view)
 pose(0.)

func max_health(): return BASE_HEALTH+g.food.total("health")
func shield_id():
 return "" if g.inventory.off_hand_busy() else g.inventory.worn("Off hand")

func guard_active(): return shield_id()!=""
func guard_stats(): return Gear.STATS.get(shield_id(),Gear.BASE)
func block_cost(): return guard_stats()["Block cost"]
func block_strength(): return guard_stats()["Block strength"]
func parry_window(): return guard_stats()["Parry window"]
func damage_reduction(): return Gear.protection(Gear.bonus(g.inventory,"Damage reduction"))
func shove_scale(): return 1.-Gear.bonus(g.inventory,"Knockback resist")*.01
func has(id): return id=="cutter" or g.has_gear(id)

func select(i):
 if g.inventory.has_item(WEAPONS[i].id): g.inventory.use(WEAPONS[i].id)
 else: g.say("Make a "+WEAPONS[i].name.to_lower()+" at a workbench first.",3.,"SUIT   /   TOOLS")

func equip(id):
 for i in WEAPONS.size():
  if WEAPONS[i].id==id and held!=i:
   cancel_draw()
   strike=-1.
   swing=0.
   held=i
   return

func tick(dt):
 cooldown=max(0.,cooldown-dt)
 if freeze>0.: freeze-=dt
 else: swing=max(0.,swing-dt/(MELEE[held].swing if held in MELEE else .28))
 if strike>=0.:
  strike-=dt
  if strike<0.: land()
 dodging=max(0.,dodging-dt)
 dodge_wait=max(0.,dodge_wait-dt)
 mark=max(0.,mark-dt*4.)
 kick=kick.lerp(Vector3.ZERO,min(1.,dt*9.))
 if shove!=Vector3.ZERO:
  # Rising ground and walls turn it, they don't end it
  var into=g.player.move_and_collide(shove*dt*shove_scale())
  if into: g.player.move_and_collide(into.get_remainder().slide(into.get_normal()))
  g.pos=g.player.position-g.position
  shove=shove.move_toward(Vector3.ZERO,dt*24.)
 scatter(dt)
 flash=max(0.,flash-dt*1.8)
 since_hit+=dt
 if venom>0.: sicken(dt)
 health=min(health,max_health())
 if since_hit>8.: health=min(max_health(),health+dt*1.5*g.food.health_recovery())
 if not g.diagnostic:
  # Both hands are busy while you work a carcass; Grader uses RMB to cycle modes
  blocking=held!=3 and not g.building and not g.creatures.working and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
  if (held in MELEE or held==2) and not g.building and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): attack()
 if drawing:
  if blocking or g.building or g.creatures.working or held!=BOW: cancel_draw()
  else: tension=minf(1.,tension+dt/DRAW_TIME)
 if dodging>0.: blocking=false
 guard(dt)
 fly(dt)
 pose(dt)

# Tapping the block over and over is not a parry: the guard has to have been down a moment
func guard(dt):
 if blocking: g.trip.end_drive()
 if blocking and not was_blocking: guard_age=0. if lowered>.35 else 99.
 elif blocking: guard_age+=dt
 lowered=0. if blocking else lowered+dt
 was_blocking=blocking

func ready_to_dodge(): return not g.building and held!=3 and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
func dodge(way):
 if dodging>0. or dodge_wait>0. or g.stamina<DODGE_COST: return false
 g.creatures.life.drape.pull()
 way.y=0.
 dodge_dir=way.normalized() if way.length()>.01 else -g.aim
 g.stamina-=DODGE_COST
 dodging=DODGE_TIME
 dodge_wait=DODGE_TIME+.25
 g.creatures.sound("dodge")
 strike=-1.
 cancel_draw()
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
 if by=="maul":
  if c.state!="roll": c.push*=2.8
  freeze=.095
  kick=Vector3(-.045,0,.026)
 elif by=="hatchet":
  freeze=.032
  kick=Vector3(.012,0,-.016)
 elif by=="thorn":
  # Each one it goes through slows it a little
  freeze=minf(.12,maxf(0.,freeze)+.045)
  kick=Vector3(0,.022,.018)
 elif by=="spear":
  freeze=.07
  kick=Vector3(.016,0,0)
 var from=g.pos+Vector3.UP*1.35
 var middle=c.position+Vector3.UP*g.creatures.MIDDLE[c.kind][2]
 burst(middle+(from-middle).normalized()*.45,"ff8a70",11 if c.state in ["winded","stagger"] else 7)

# Turns one of the maul poses into the way the handle and head point
static func heft(pose):
 var y=pose[1].normalized()
 var z=(pose[2]-y*pose[2].dot(y)).normalized()
 return Quaternion(Basis(y.cross(z),y,z))

func pose(dt):
 for i in WEAPONS.size(): models[i].visible=i==(0 if g.creatures.working else held) and not (g.building or g.mode in ["intro","menu"])
 var push=sin(swing*PI)
 view.position=Vector3(.33,-.3,-.52)
 view.rotation=Vector3(.04,.09,0)
 # How far the block is up. It only moves the picture: blocking and parrying count from the button.
 var up=arms.brace(dt)
 if held in [1,ALLOY_SPEAR]:
  # Draw back, drive through the middle of the view, recover
  var p=1.-swing if swing>0. else 0.
  var out=-.22*sin(clampf(p/.18,0.,1.)*PI*.5) if p<.18 else lerpf(-.22,1.,smoothstep(.18,.33,p))*(1.-smoothstep(.5,1.,p))
  var centre=clampf(out,0.,1.)
  # Carry either spear low on the right. Angle upward into the original
  # point of impact, leaving the butt below and beside the forearm.
  view.rotation=Vector3(.155,.135,0.)
  view.position=Vector3(.34,-.433,-.69)
  var tip_length=1.43 if held==ALLOY_SPEAR else 1.415
  var thrust=Vector3(.07,-.17,-.52)+(view.basis.z-Basis(Vector3.RIGHT,.05).z)*tip_length
  view.position=view.position.lerp(thrust,centre)
  view.position.z-=out*.5
  view.position=view.position.lerp(Vector3(.12,-.12,-.75),up)
  # The spear swings straight up, then tips over across the body
  view.quaternion=view.quaternion.slerp(arms.UPRIGHT,arms.lift).slerp(arms.ACROSS,arms.tip)
  # Pivot around the rear grip during the lift. At full extension the tip
  # reaches its usual endpoint, and at full guard the shaft spans the chest.
  models[held].position=-arms.REAR_GRIP*lerpf(1.-centre,1.,arms.lift)*(1.-arms.tip)
 elif held==BOW:
  view.position=Vector3(-.30,-.21,-.64).lerp(Vector3(-.15,-.162,-.86),tension)
  view.rotation=Vector3(-.04,.53,-.27).lerp(Vector3(.016,.37,-.16),tension)
  view.rotation.z+=up*1.38
  view.position.y+=up*.09
 elif held in [HATCHET,MAUL]:
  var heavy=held==MAUL
  var p=1.-swing
  var wind=sin(PI*.5*clampf(p/.31,0.,1.))*(1.-smoothstep(.31,.49,p))
  chop=smoothstep(.29,.54,p)*(1.-smoothstep(.57,1.,p))
  if heavy:
   # Up over the shoulder, down gathering speed until it lands on the strike, then drawn back
   var rise=sin(PI*.5*clampf(p/.31,0.,1.))
   var fall=pow(clampf((p-.31)/.19,0.,1.),1.7)
   var back=smoothstep(.62,1.,p)
   chop=fall*(1.-back)
   view.position=MAUL_CARRY[0].lerp(MAUL_RAISED[0],rise).lerp(MAUL_STRUCK[0],fall).lerp(MAUL_CARRY[0],back)
   view.quaternion=heft(MAUL_CARRY).slerp(heft(MAUL_RAISED),rise).slerp(heft(MAUL_STRUCK),fall).slerp(heft(MAUL_CARRY),back)
   view.position=view.position.lerp(MAUL_GUARD[0],up)
   view.quaternion=view.quaternion.slerp(heft(MAUL_GUARD),up)
  else:
   # Up beside the head, down to land on the strike, on through, then back to his side
   var rise=sin(PI*.5*clampf(p/.30,0.,1.))
   var fall=pow(clampf((p-.30)/.144,0.,1.),1.6)
   var through=smoothstep(.444,.62,p)
   var back=smoothstep(.62,1.,p)
   var arm=[]
   for k in 3: arm.append(HATCHET_CARRY[k].lerp(HATCHET_RAISED[k],rise).lerp(HATCHET_STRUCK[k],fall).lerp(HATCHET_THROUGH[k],through).lerp(HATCHET_CARRY[k],back).lerp(HATCHET_GUARD[k],up))
   cocked=maxf(rise*(1.-back),up)
   view.transform=arms.led(arm[0],arm[1],arm[2],cocked)
 elif held==THORN: Thorn.pose(view,swing,up)
 elif held==2:
  view.position+=Vector3(-.08,.1,push*.18)
 elif held==3:
  view.rotation.x-=push*.58
  view.position.y-=push*.08
 else: view.position.y+=.1*up
 arms.follow(dt)

func attack():
 if cooldown>0. or blocking or g.creatures.working or dodging>0. or g.building: return false
 # With something over your face, every swing goes into getting it off
 if g.creatures.life.drape.rider():
  cooldown=.32
  return g.creatures.life.drape.pull()
 if held==BOW:
  if arrows()==0:
   var hint="Craft arrows at the workbench. Keep them in your pack."
   for id in Gear.ARROWS:
    if g.inventory.total(g.inventory.slots,id)>0:
     hint="Press Tab and click Ammo to switch to %s arrows."%Gear.ARROWS[id].label.to_lower()
   g.say(hint,3.,"SUIT   /   BOW")
   return false
  g.trip.end_drive()
  drawing=true
  return true
 if held in MELEE:
  var stats=Gear.STATS[WEAPONS[held].id]
  if g.stamina<stats["Stamina cost"]: return false
  g.trip.end_drive()
  g.stamina-=stats["Stamina cost"]
  cooldown=stats["Attack delay"]
  swing=1.
  strike=MELEE[held].hit
  g.creatures.sound(g.creatures.weapon_voice.SWINGS[MELEE[held].by])
  return true
 if held==2:
  if g.bag[1]<1:
   cooldown=.9
   g.say("The sling needs stone. Mine a boulder with the cutter.",3.,"SUIT   /   TOOLS")
   return false
  g.trip.end_drive()
  g.bag[1]-=1
  cooldown=Gear.STATS.sling["Attack delay"]
  swing=1.
  var ball=g.world.orb(self,Vector3.ZERO,Vector3.ONE*.13,"9bb1bf")
  var dir=-g.cam.global_basis.z
  ball.position=to_local(g.cam.global_position)+dir*.5
  shots.append({"node":ball,"by":"sling","damage":Gear.STATS.sling.Damage,"vel":dir*34.+Vector3.UP*.8,"life":2.5})
  g.creatures.sound("sling")
  return true
 return false

func arrows(): return g.inventory.total(g.inventory.slots,g.inventory.arrow_type())

func cancel_draw():
 drawing=false
 tension=0.

func loose():
 if not drawing: return false
 var power=tension
 cancel_draw()
 var stats=Gear.STATS.canopy_bow
 if held!=BOW or g.mode!="play" or blocking or g.building or g.creatures.working or dodging>0.: return false
 if g.stamina<stats["Stamina cost"]:
  g.say("Too tired to shoot.",2.,"SUIT   /   BOW")
  return false
 var id=g.inventory.arrow_type()
 var ammo=Gear.ARROWS[id]
 if not g.inventory.pay({id:1},"",0,true): return false
 g.stamina-=stats["Stamina cost"]
 cooldown=stats["Attack delay"]
 var dir=-g.cam.global_basis.z
 var shaft=Forge.mount(self,id)
 shaft.position=to_local(g.cam.global_position)
 shaft.basis=Basis.looking_at(dir)*Basis(Vector3.RIGHT,-PI*.5)
 shots.append({"node":shaft,"by":"arrow","damage":roundi(lerpf(ammo.min,ammo.max,power)),
  "vel":dir*lerpf(22.,54.,power)+Vector3.UP*.85,"life":3.})
 g.creatures.sound("bow")
 return true

# Use the weapon that actually connected, including shots still in flight.
func impact(by,at):
 var id=g.creatures.weapon_voice.IMPACTS.get(by,"thud")
 g.creatures.sound(id,at)

func land():
 strike=-1.
 if held not in MELEE: return null
 var hit=MELEE[held]
 var damage=Gear.STATS[WEAPONS[held].id].Damage
 if held==THORN: return Thorn.land(self,hit,damage)
 var c=g.creatures.in_reach(hit.reach,.62)
 if c: g.creatures.hurt(c,damage,hit.by)
 else:
  var at=g.strider.in_reach(hit.reach)
  if at!=null:
   g.strider.hurt(damage,hit.by,at+Vector3.UP*1.2)
   return g.strider
  var her=g.mother.in_reach(hit.reach)
  if her!=null:
   g.mother.hurt(damage,hit.by,her)
   return g.mother
  var him=g.stormback.in_reach(hit.reach)
  if him!=null:
   g.stormback.hurt(damage,hit.by,him)
   return g.stormback
  if hit.by=="spear": g.creatures.sound("miss")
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
  # Her heart lies in a hollow of her own shell, so it is asked about before the shell is
  var her=g.mother.on_path(from,to)
  if her!=null and (wall.is_empty() or g.mother.mine(wall.collider)):
   g.mother.hurt(s.damage,s.by,her)
   s.life=0.
  elif not wall.is_empty() and g.mother.mine(wall.collider):
   g.mother.hurt(s.damage,s.by,{"what":"bark","at":to_local(wall.position)})
   s.life=0.
  # He is on the move, so what a shot meets is worked out from where his parts are now
  elif g.stormback.on_path(from,to)!=null and (wall.is_empty() or g.stormback.mine(wall.collider) or from.distance_to(g.stormback.on_path(from,to).at)<from.distance_to(to_local(wall.position))):
   g.stormback.hurt(s.damage,s.by,g.stormback.on_path(from,to))
   s.life=0.
  elif not wall.is_empty() and (not struck or from.distance_to(to_local(wall.position))<from.distance_to(struck.position+Vector3.UP*.7)-.7):
   impact(s.by,to_local(wall.position))
   s.life=0.
  elif struck:
   g.creatures.hurt(struck,s.damage,s.by)
   s.life=0.
  elif g.strider.on_path(from,to):
   g.strider.hurt(s.damage,s.by,to)
   s.life=0.
  if s.by=="arrow": s.node.basis=Basis.looking_at(s.vel.normalized())*Basis(Vector3.RIGHT,-PI*.5)
  s.node.position=to
 for s in shots:
  if s.life<=0.: s.node.queue_free()
 shots=shots.filter(func(s): return s.life>0.)

# Something that has hold of you. Armor helps, and nothing you can raise does
func sap(amount):
 amount*=1.-damage_reduction()*.01
 since_hit=0.
 flash=maxf(flash,.55)
 health-=amount
 g.creatures.sound("damage")
 if health<=0.: down()
# Venom doesn't care what you are wearing. It keeps you from healing, and it can finish you
func poison(secs): venom=maxf(venom,secs)
func sicken(dt):
 var D=g.creatures.life.Drape
 venom-=dt*(D.WARM if g.shelter.warm_heater else 1.)
 since_hit=0.
 health-=D.VENOM*dt
 if health<=0.:
  venom=0.
  down()
 elif venom<=0.:
  venom=0.
  g.say("The venom has run its course. You are still here. I am updating the file.",5.)
func cure():
 if venom<=0.: return false
 venom=0.
 since_hit=6.
 return true

# Returns "dodged", "parried", "blocked" or "hit". A block has to face the attacker and costs stamina.
# Heavy blows can't be parried, and a block lets part of them through.
func take(amount,from,heavy=false,leak=.5):
 var d=from-g.pos
 d.y=0.
 if dodging>0.: return "dodged"
 since_hit=0.
 var facing=g.aim.dot(d.normalized())>.3
 var hands=g.pos+Vector3.UP*1.35+g.aim*.9
 if blocking and facing and guard_age<=parry_window() and not heavy:
  g.creatures.sound("parry")
  burst(hands,"fff0b0",14,4.5)
  kick=Vector3(.02,0,0)
  mark=1.
  if not parried_once:
   parried_once=true
   g.say("You hit it in the face at the exact moment it tried to eat you. It is reconsidering its career.",5.)
  return "parried"
 var result="hit"
 amount*=1.-damage_reduction()*.01
 var effort=block_cost()*(2. if heavy else 1.)
 if blocking and g.stamina>=effort and facing:
  g.stamina-=effort
  amount*=leak if heavy else GUARD_LEAK
  result="blocked"
  g.creatures.sound("block")
  burst(hands,"ffd489",6)
  kick=Vector3(-.03,0,0)
 else:
  if amount>0.: g.creatures.sound("damage")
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
 g.trip.end_drive()
 g.elapsed=(floor(g.elapsed/g.Clock.DAY)+1.)*g.Clock.DAY
 g.warmth=80.
 health=30.
 g.stamina=g.food.max_stamina()
 since_hit=0.
 venom=0.
 blocking=false
 dodging=0.
 strike=-1.
 cancel_draw()
 kick=Vector3.ZERO
 shove=Vector3.ZERO
 g.creatures.clear_wild()
 g.trip.recover()
 g.yaw=0.
 g.pitch=0.
 g.update_camera()
 g.say("You were unconscious for nine hours. Most species call that dying. Your supplies are intact. Your dinner is not.",9.)
 g.save_game()

func serialize(): return {"health":health,"held":held,"taught":taught,"venom":snappedf(venom,.1)}
func deserialize(d):
 g.creatures.weapon_voice.silence()
 cancel_draw()
 strike=-1.
 swing=0.
 cooldown=0.
 for shot in shots: shot.node.queue_free()
 shots.clear()
 held=0
 health=max_health()
 since_hit=99.
 venom=0.
 if not d is Dictionary: return
 if g.records.is_number(d.get("venom")): venom=clampf(d.venom,0.,g.creatures.life.Drape.LASTS)
 taught=d.get("taught",false)==true
 health=clampf(float(d.get("health",health)),1.,max_health())
 var h=clampi(int(d.get("held",0)),0,WEAPONS.size()-1)
 if has(WEAPONS[h].id): held=h
