extends "res://escort.gd"

# A single world-bound item progresses from the heart to Bodd. No pack slot,
# drop bag or storage transfer can consume or duplicate the last filter.
enum { WAITING, FILTER, ORGAN, READY, ESCORT, HOME }
const Bodd=preload("res://bodd.gd")
const SPECIAL="breakwater_roast"
const VOICE="BODD   /   ORRUN COOK"
var stage=WAITING
var stove
var bedside=Vector3.ZERO
var at_stove:
 get: return errands.at("stove")
var order_list=[]

func person(): return "Bodd"
func station_id(): return "outpost_range"
func duty_name(): return "cook"
func home_position(): return bedside if stage==HOME else actor.position if actor else g.pos
func body(): return actor
func anchor(): return bedside
func eye_line(): return .95

func _init():
 walk_pace=.88
 girth=Bodd.RADIUS+.02
 rise=Bodd.HEIGHT

func haunts():
 var h=hour()
 if h<40. or h>1350.: return ["home"]
 # Supper
 if h>850. and h<1100.: return ["stove","fire"]
 if h>=1100.: return ["fire","stove","fire"]
 return ["stove","stove","stove","pantry"] if on_duty and stove else ["stove","pantry","stove","press","stove","fire"]

func place_for(key):
 match key:
  "home": return {"p":bedside,"turn":bed.rot_y if bed else actor.rotation.y}
  "fire": return dry(errands.round_fire(g.builder.nearest_heat(bedside,10.)))
  "press": return dry(errands.beside(errands.nearest("juice_press"),[Vector2(-.4,.78),Vector2(.4,.78),Vector2(0,.8)]))
  "stove":
   var rec=stove if stove else errands.nearest(station_id(),WALK)
   return dry(errands.beside(rec,[Vector2(.53,1.18),Vector2(-.53,1.18),Vector2(0,1.18)],Vector3(.18,0,.4)))
  "pantry":
   for id in g.inventory.CABINETS+g.inventory.CHESTS:
    var at=dry(errands.beside(errands.nearest(id,12.),[Vector2(-.3,.88),Vector2(.3,.88)]))
    if at!=null: return at
 return null

# His day: to the stove and back, a look in the larder, supper, the fire, bed
func about(dt):
 var talk=g.rescue.talking(self)
 var met=g.rescue.asked(self)
 errands.tick(dt,talk,met)
 if errands.walking(): return actor.stroll(dt,errands.pace)
 var other=g.rescue.company.eyes("BODD")
 var turn=errands.spot.get("turn",actor.rotation.y) if errands.there else actor.rotation.y
 if other!=null: turn=atan2(other.x-actor.position.x,other.z-actor.position.z)
 elif talk or met and (not at_stove or errands.asked_for>.8): turn=atan2(g.pos.x-actor.position.x,g.pos.z-actor.position.z)
 actor.rotation.y=lerp_angle(actor.rotation.y,turn,1.-exp(-3.5*dt))
 if at_stove and not talk: actor.stir(dt)
 else: actor.tick(dt,talk or met)
func rescued(): return stage>=ESCORT
func products():
 if order_list.is_empty(): order_list=[SPECIAL]+g.food.CINDERCAP+g.food.BASIC+["stew","broth","mash","ember_tea"]+g.food.FLATS+g.food.SEARS
 return order_list
# What he will offer to make
func menu(): return products().filter(func(id): return id==product or g.food.shown(g.food.def(id)))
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
  ORGAN: return "Build an Orrun Respirator at the workbench under Tools. Bring 3 alloy and 8 mycelium fiber."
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
 refit_on_load=false
 actor.position=p
 actor.rotation.y=bed.rot_y
 errands.settle(p,bed.rot_y)
 actor.stride(.01,0.)

func release():
 if not rescued(): return
 stage=ESCORT
 core=null
 bed=null
 stop_order()
 problem=""
 stir()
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
 errands.look=0.
 return true

func sync():
 super.sync()
 if stove and stove not in g.builder.pieces:
  stove=null
  on_duty=false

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
   breathe()
   about(dt)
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
