extends "res://residency.gd"

# A single world-bound item progresses from the heart to Bodd. No pack slot,
# drop bag or storage transfer can consume or duplicate the last filter.
enum { WAITING, FILTER, ORGAN, READY, ESCORT, HOME }
const Bodd=preload("res://bodd.gd")
const SPECIAL="breakwater_roast"
const VOICE="BODD   /   ORRUN COOK"
var stage=WAITING
var actor
var stove
var bedside=Vector3.ZERO
var at_stove=false
var work_revision=-1
var path=[]
var last=Vector3.ZERO
var blocked=0.
var order_list=[]

func person(): return "Bodd"
func colleague(): return g.rescue.residents
func station_id(): return "outpost_range"
func duty_name(): return "cook"
func home_position(): return actor.position if actor else g.pos
func rescued(): return stage>=ESCORT
func products():
 if order_list.is_empty(): order_list=[SPECIAL]+g.food.CINDERCAP+g.food.BASIC+["stew","broth","mash","ember_tea"]
 return order_list
func quantity(): return 1
func recipe(): return g.food.def(product)
func needs(): return recipe().need
func outputs(): return g.inventory.CABINETS+g.inventory.CHESTS

func carried():
 if stage==ORGAN: return "filter_organ"
 if stage==READY: return "respirator"
 return ""

func status():
 return ["Waiting at Breakwater","Filter available","Filter organ recovered","Respirator ready","Following you",core.title if core else "Settled"][stage]

func return_bearing():
 var sites=g.trip.radio.layout()
 var d=sites.pods[1].p-g.trip.here()
 if d.length()<6.: return "At Breakwater"
 return "%s %s"%[g.trip.distance_text(d.length()),sites.bearing(d)]

# Easy breathing makes a quicker cook
func pace(): return 1.25 if bed and g.air.at(bed.pos) else 1.
func breathe():
 var clear=stage==HOME and g.air.at(actor.position)
 actor.unmask(clear)
 if clear and not g.air.told.has("bodd") and g.message_time<=0. and g.pos.distance_to(actor.position)<8.:
  g.air.told.bodd=true
  g.say("I can smell the pan. I haven’t smelled a pan since the pod. Whatever that thing is, human, never move it.",8.,VOICE)

func hint():
 match stage:
  WAITING: return "I can’t leave without a filter. Defeat Old Mother Cap and take the organ from her open heart. You can leave her alive."
  FILTER: return "Approach Old Mother Cap and press E to take the filter organ."
  ORGAN: return "Build an Orrun Respirator at the workbench under Tools. Bring 3 alloy, 4 hide and 8 mycelium fiber."
  READY: return "Breakwater    /    "+return_bearing()+"\nStand beside me and press E to fit the respirator."
  ESCORT: return "Take me to an online Settlement Core. Select Bodd in Housing and give me a warm, enclosed room."
  _: return "I live at "+core.title+". Assign an Outpost stove in Residents and set a kitchen order in Production."

# The den can stream out between victory and collection. Latch the reward
# only after surrender or death. Neither discovery nor closing up counts.
func mother_defeated():
 if stage!=WAITING or not g.world.rescued: return false
 stage=FILTER
 g.trip.radio.found[1]=true
 g.say("The filter organ is intact. Approach Old Mother Cap and press E to take it.",7.)
 g.save_game()
 return true

func can_take(rec):
 return stage==FILTER and rec.keeper and rec.region==1 and g.trip.here().distance_to(rec.p)<=8.

func collect():
 var rec=g.trip.radio.near()
 if not rec or not can_take(rec): return false
 stage=ORGAN
 g.mother.gift.first()
 g.say("Filter organ and 2 heart amber recovered. The organ makes Bodd’s respirator, at a workbench under Tools. The amber will grow a Living Filter: look under Stations when you build.",9.)
 return true

func fabricate(need):
 if stage!=ORGAN or need.get("filter_organ")!=1: return false
 var payment=need.duplicate()
 payment.erase("filter_organ")
 if not g.inventory.pay(payment): return false
 stage=READY
 return true

func detach_camp():
 var wild=g.world.wilds
 wild.distress.bodd_away=true
 var camp=wild.distress.pods.get(1)
 if not camp: return
 var tile=wild.tiles.get(wild.cell(camp.p))
 if tile and tile.has("bodd"):
  tile.blocks.erase(tile.bodd_block)
  tile.bodd.free()
  tile.erase("bodd")
  tile.erase("bodd_block")

func spawn(p):
 detach_camp()
 actor=Bodd.new(false)
 g.rescue.add_child(actor)
 actor.actor.rotation.y=0.
 actor.fit_mask(g.world)
 actor.position=p
 last=g.pos
 path.clear()
 blocked=0.

func depart():
 var site=g.trip.radio.near()
 if stage!=READY or not site or not g.trip.radio.by_bodd(site): return false
 var spot=site.p+Bodd.OFFSET
 stage=ESCORT
 spawn(g.world.ground(spot.x,spot.y))
 g.say("I can smell the trees. I’d forgotten they had a smell. Lead on, human. I’ll need a bed at your Settlement Core.",9.,VOICE)
 return true

# Keep the route the player actually walked, including decks and bends.
# Use the player’s last safe footing after a Waystone jump, recovery or reload.
func regroup(here):
 for i in [0,1,-1,2,-2,3,-3,4]:
  var p=here+Vector3.BACK.rotated(Vector3.UP,g.yaw+PI*.25*i)*1.55
  var lift=Vector3.UP*.72
  if not g.creatures.ray(here+lift,p+lift).is_empty(): continue
  p.y=g.creatures.floor_at(p)
  if absf(p.y-here.y)<.48 and g.world.clear_at(p,Bodd.RADIUS): return p
 return here

func follow(dt):
 if dt<=0.: return
 var here=g.pos
 if actor.position.distance_to(here)>24. or last.distance_to(here)>8. or blocked>2. or path.size()>96:
  path.clear()
  actor.position=regroup(here)
  last=here
  blocked=0.
 if last.distance_to(here)>.34:
  path.append(here)
  last=here
 while path.size()>0 and actor.position.distance_to(path[0])<.17: path.pop_front()
 var gap=actor.position.distance_to(here)
 var speed=0.
 if gap>1.85 or path.size()>7:
  var goal=path[0] if path else here
  var delta=goal-actor.position
  var step=clampf(1.7+(gap-1.85)*1.7,1.7,8.5)
  var p=actor.position.move_toward(goal,step*dt)
  var up=Vector3.UP*.68
  if g.creatures.ray(actor.position+up,p+up).is_empty():
   p.y=g.creatures.floor_at(p)
   if absf(p.y-actor.position.y)<.68:
    speed=Core.flat(p-actor.position).length()/dt
    actor.position=p
  blocked=blocked+dt if speed<.1 else 0.
  if speed>0.: actor.rotation.y=lerp_angle(actor.rotation.y,atan2(delta.x,delta.z),minf(1.,dt*12.))
 else:
  path.clear()
  blocked=0.
  if gap>.4:
   var to=here-actor.position
   actor.rotation.y=lerp_angle(actor.rotation.y,atan2(to.x,to.z),minf(1.,dt*5.))
 actor.stride(dt,speed)

func assign(c,it):
 if stage==ESCORT and (g.pos.distance_to(c.pos)>4. or actor.position.distance_to(c.pos)>9.): return "Bring Bodd to this Core first."
 var moved=not is_same(it,bed) or not at_home(c)
 var issue=super.assign(c,it)
 if issue!="": return issue
 stage=HOME
 path.clear()
 if moved: stop_order()
 return ""

func place(p):
 bedside=p
 at_stove=false
 work_revision=-1
 refit_on_load=false
 actor.position=p
 actor.rotation.y=bed.rot_y
 actor.stride(.01,0.)

func release():
 if not rescued(): return
 stage=ESCORT
 core=null
 bed=null
 stop_order()
 problem=""
 last=g.pos
 path.clear()
 if actor.position.distance_to(g.pos)>10.: actor.position=regroup(g.pos)

func stop_order():
 super.stop_order()
 stove=null

func available_stoves():
 if not bed: return []
 return g.builder.pieces.filter(func(it): return it.id==station_id() and it.pos.distance_to(bed.pos)<=WALK)

func set_stove(it):
 sync()
 if not bed or problem!="" or it not in available_stoves(): return false
 stove=it
 on_duty=true
 work_revision=-1
 position_cook()
 return true

func sync():
 super.sync()
 if stove and stove not in g.builder.pieces:
  stove=null
  on_duty=false

# Keep his bed position independent of his shift. Recheck clearance after
# construction, never put him in the range, in a worktop or across a wall.
func position_cook():
 if not bed: return
 var working=on_duty and stove!=null and problem==""
 if not working:
  if at_stove: place(bedside)
  return
 if work_revision==g.builder.housing_revision: return
 var shape=CapsuleShape3D.new()
 shape.radius=Bodd.RADIUS
 shape.height=Bodd.HEIGHT
 var test=PhysicsShapeQueryParameters3D.new()
 test.shape=shape
 test.collision_mask=3
 var space=g.get_world_3d().direct_space_state
 at_stove=false
 var front=Vector3.BACK.rotated(Vector3.UP,stove.rot_y)
 var right=Vector3.RIGHT.rotated(Vector3.UP,stove.rot_y)
 for side in [.53,-.53,0.]:
  var p=stove.pos+front*1.18+right*side
  p.y=g.creatures.floor_at(p)
  if absf(p.y-stove.pos.y)>.4 or p.distance_to(g.rescue.home)<.75: continue
  test.transform=Transform3D(Basis.IDENTITY,g.to_global(p+Vector3.UP*(Bodd.HEIGHT*.5+.035)))
  if not space.intersect_shape(test,1).is_empty(): continue
  if not g.creatures.ray(p+Vector3.UP*.82,stove.pos+front*.8+Vector3.UP*.82).is_empty(): continue
  actor.position=p
  actor.rotation.y=stove.rot_y+PI+side*.7
  at_stove=true
  break
 if not at_stove: place(bedside)
 work_revision=g.builder.housing_revision

func work_problem():
 if not on_duty or not stove: return "Assign a stove under Residents."
 return ""

func production_sound(sound):
 if sound.audible(g,stove.pos): sound.cook(product,stove.pos+Vector3.UP)

func tick(dt):
 if stage==WAITING:
  var body=g.weather.veil.actor
  if is_instance_valid(body) and body.is_visible_in_tree():
   # Kneeling also covers taking the filter before deciding her fate.
   # A sleeping, guarded or merely injured Keeper never yields the organ.
   if body.spent>=.999 or (body.heart<=0. and body.caps.is_zero_approx() and body.shut<.01):
    mother_defeated()
 if not rescued(): return
 if stage==HOME:
  super.tick(dt)
  if stage==HOME:
   position_cook()
   breathe()
   if actor.position.distance_squared_to(g.pos)<10000.: actor.tick(dt)
   return
 follow(dt)

func serialize():
 var room=super.serialize()
 var state={"stage":stage}
 if stage==HOME:
  state.room=room
  var p=bedside
  state.at=[p.x,p.y,p.z]
  if stove: state.stove=[stove.pos.x,stove.pos.y,stove.pos.z]
 return state

func restore(data):
 at_stove=false
 work_revision=-1
 if is_instance_valid(actor): actor.free()
 actor=null
 stage=WAITING
 super.restore(null)
 if not g.world.rescued or not data is Dictionary: return
 var s=data.get("stage")
 if not g.records.is_number(s) or s!=floor(s) or s<WAITING or s>HOME: return
 stage=int(s)
 if not rescued(): return
 var xyz=data.get("at")
 if stage==HOME and g.records.numbers(xyz) and xyz.size()==3:
  bedside=Vector3(xyz[0],xyz[1],xyz[2])
  spawn(bedside)
  super.restore(data.get("room"))
  if bed and actor.position.distance_to(bed.pos)<3.:
   actor.rotation.y=bed.rot_y
   stove=locate(available_stoves(),data.get("stove"))
   if not stove: on_duty=false
   return
  release()
 else:
  stage=ESCORT
  spawn(regroup(g.pos))
