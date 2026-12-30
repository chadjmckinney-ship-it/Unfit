extends "res://escort.gd"
# She can leave her pod whenever she likes. She stays for the lamp that would guide her six people in.
enum { WAITING, ASKED, FIRING, READY, ESCORT, HOME }
const Seven=preload("res://seven.gd")
const Pod=preload("res://seven_pod.gd")
const Kiln=preload("res://kiln.gd")
const VOICE="SEVEN   /   TIK GLASSMAKER"
const LENS={"stormglass":4,"clay":4,"salt":3}
const FIRE_TIME=14.
const NEIGHBOUR=8.
const EVENING=1000.
const SEAT="Sit_Cross_Legged_on_Floor"
const RISE="Stand_Up3"
const MEETING=[
 "I thought I was the only one left. Come in out of the sun before you fall over.",
 "I’m Seven. I make glass. Twenty years of it, and the last few weeks for nobody at all.",
 "Six more of us were meant for this pod. They never reached it. They may have got out in others. I call, and nobody answers.",
 "That lamp is the only thing that would tell them where to come, and its glass is going. I’m not walking away and leaving it dark.",
 "Bring me 4 stormglass, 4 clay and 3 salt and I’ll fire a new lens. It’s all out there on the Flats. Then you can show me where you live."]
const TALKS=[
 ["I’ve had nobody to talk to since the crash, and I got a human who crosses a desert to say hello. I’m not complaining.",
  "You never asked me to just leave the lamp. Most people would have. I noticed.",
  "My people are raised in sevens. We eat together, sleep in one room, learn one trade. I’d never had a quiet evening in my life.",
  "I thought I’d hate it. I hate it a lot less with you sitting there."],
 ["Do you know what I made, before? Windows for ships. You could stand a hand’s width from nothing and feel fine, because I’d done my job.",
  "The night we broke up, every one of them held. I ran past them on the way to the pod. That’s the part I keep.",
  "I checked my pod’s recorder. It has the height we broke up at. Your MARA says your Autumn Star came apart at exactly the same height. Two ships. I don’t like that.",
  "Not tonight, though. Tonight there’s a fire and good company. Stay a while."],
 ["Issa asked what I’d want if a rescue ship landed tomorrow. I said a proper furnace. She laughed at me.",
  "The truth is I never thought about the ship. I thought about this. The wall, the fire, you coming in covered in dust.",
  "There was always somebody looking for me, before. You don’t know you’ve got that until it stops.",
  "I don’t need looking after. I’d like to be looked for, though. Now and then. By you."]]
const ROAD=["Go at your own pace. I’ll keep up.","I should have packed more. I had one bag and it’s mostly tools.","If we stop, let’s stop somewhere with a fire."]
const AT_HOME=["It’s warm, it’s dry, and somebody snores through that wall. I haven’t slept this well since the crash.",
 "If you’re going back to the Flats, go early. By midday the sand will cook you.",
 "I think about that lamp some nights. Then I remember it’s lit."]
const AT_WORK=["Mind the door. It’s hotter than it looks.",
 "The salt turns the tile pale. It also gets into everything I own.",
 "Stormglass wants a slow fire. Rush it and you get very expensive gravel."]
var stage=WAITING
var talks=0
var talk_day=-1
var fire=0.
var told={}
var seen=0.
var missed=false
var lines=[]
var finish=""
var speaking=0.
var turn=0
var bedside=Vector3.ZERO
# Sitting down with you: where to, and which part of it she is on
var seat={}
var tried=false
var was=Vector3.ZERO
var drift=Vector3.ZERO
var side=1.
var detour=0.
var look=0.
var outside=false
# How many of each to keep in store, and where she stands to make them
var targets={}
var post=null
var post_for=[]
var hot=false
var glance=0.
var goal=null
var clear_way=false
var arrived=false

func person(): return "Seven"
func station_id(): return "kiln"
func duty_name(): return "glass"
func products(): return Kiln.ITEMS.keys()
func quantity(): return Kiln.ITEMS[product].make
func needs(): return Kiln.ITEMS[product].need
func outputs(): return ["fired_stack"] if product in g.inventory.STACKED else g.inventory.CHESTS
func home_position(): return actor.position if actor else g.pos
func rescued(): return stage>=ESCORT
func away(): return actor.position.distance_to(g.pos) if actor else INF
func settled(): return stage==HOME or told.has("housed")
func shading(): return stage==ESCORT and away()<10.

func status():
 return ["Waiting at her pod","Needs glass for her lamp","Firing the lens","The lens is ready","Walking with you",core.title if core else "Settled"][stage]

func short():
 var parts=[]
 for id in LENS: parts.append("%s %d/%d"%[g.inventory.defs[id].name,mini(g.inventory.stash(id),LENS[id]),LENS[id]])
 return "   /   ".join(parts)

func has_glass(): return LENS.keys().all(func(id): return g.inventory.stash(id)>=LENS[id])

func hint():
 match stage:
  WAITING: return "Find her pod on the Glass Flats."
  ASKED: return "Bring 4 stormglass, 4 clay and 3 salt to her pod. Stormglass is in the spires, clay in the red banks, salt on the pan."
  FIRING: return "She is firing the lens at her pod."
  READY: return "Go back to her pod and fit the lens with her."
  ESCORT: return "Take her to an online Settlement Core. Give her a warm, enclosed room with a bed within 8 m of another resident’s."
  _: return "She lives here. Order brick, tile and glass at the Core under Production. Sit by the fire or her bed in the evening and she will join you."

func objective():
 match stage:
  ASKED: return ["A lens for Seven’s lamp","Take it to her pod" if has_glass() else short()]
  READY: return ["Fit the lens","With Seven at her pod"]
  ESCORT: return ["Walk Seven home","A bed within 8 m of another resident’s"]
 return []

# ---- Talking

func speak(list,then=""):
 lines=list.duplicate()
 finish=then
 go_on()

func go_on():
 var text=lines.pop_front()
 speaking=clampf(text.length()*.075,5.,11.)
 g.say(text,speaking+1.,VOICE)
 if lines.is_empty() and finish=="talk":
  talks+=1
  talk_day=day()
 if lines.is_empty(): finish=""

func day(): return floori(g.elapsed/g.Clock.DAY)

func talk_ready():
 if talks>=TALKS.size() or not rescued(): return false
 if talks==0: return true
 return stage==HOME and day()>talk_day and fmod(g.elapsed,g.Clock.DAY)>=EVENING

func seated(): return seat.get("part")=="sit"

func facing():
 var to=actor.position-g.pos
 to.y=0.
 if to.length()>(4.6 if seated() else 2.7): return false
 var straight=g.aim.dot(to.normalized())
 if straight>.83 and g.near_fixture()=="": return true
 if straight<.93: return false
 return g.creatures.ray(g.pos+Vector3.UP*1.4,actor.position+Vector3.UP*(.8 if seated() else 1.4)).is_empty()

func prompt():
 if not actor: return ""
 if lines: return "E    Go on" if away()<5.5 else ""
 match stage:
  WAITING: return "E    Talk to Seven"
  ASKED: return "E    Give her 4 stormglass, 4 clay and 3 salt" if has_glass() else "E    Talk to Seven"
  FIRING: return ""
  READY: return "E    Fit the lens with Seven"
 if seated() and talk_ready() and away()<4.6: return "E    Talk to Seven"
 if not facing(): return ""
 if talk_ready() and not seated(): return "E    Talk to Seven    /    X by a fire to sit together"
 return "E    Talk to Seven"

func interact():
 if prompt()=="": return false
 if lines:
  go_on()
  if lines.is_empty(): g.save_game()
  return true
 match stage:
  WAITING:
   stage=ASKED
   speak(MEETING+["One more thing. "+g.trip.radio.clue(2)+" Give him room."])
  ASKED:
   if not g.inventory.pay(LENS):
    speak(["The lens takes 4 stormglass, 4 clay and 3 salt. Cut the glass from a spire, dig the clay from a red bank, and the salt is out on the pan."])
   else:
    stage=FIRING
    fire=FIRE_TIME
    speak(["Good clean glass. Stand back a step, this part gets bright."])
  READY:
   stage=ESCORT
   actor.block(false)
   last=g.pos
   was=g.pos
   seen=g.elapsed
   path.clear()
   speak(["That’ll burn longer than either of us. I’ve left them a note on the hatch, so they’ll know where I went.","All right. Show me where you live."])
  _:
   if seated() and talk_ready(): speak(TALKS[talks],"talk")
   else:
    var list=ROAD if stage!=HOME else AT_WORK if at_kiln() else AT_HOME
    speak([list[turn%list.size()]])
    turn+=1
 g.save_game()
 return true

# A remark of her own, once ever. Never over somebody else.
func remark(key,text):
 if told.has(key) or g.message_time>0. or lines or away()>9.: return
 told[key]=true
 speak([text])

func notice():
 if away()<25.:
  if stage==HOME and g.elapsed-seen>g.Clock.DAY: missed=true
  seen=g.elapsed
 if missed and away()<7. and g.message_time<=0. and not lines:
  missed=false
  speak(["You’re late. I’m not worried, I just happened to be standing at the door."])
 if stage==HOME and kiln():
  if hot: remark("firing","First load out of a new kiln and nothing cracked. I’m keeping one of these.")
  else: remark("kiln","That’s a proper kiln. Fill the stores with clay and timber, then tell me at the Core what you need.")
 if stage!=ESCORT: return
 var flats=g.world.wilds.flats.weather
 if flats.heat>.25: remark("heat","Stay close to me. There’s shade out here if you know where to walk.")
 if g.world.wilds.index_at(g.trip.here())!=2: remark("green","I’ve never walked on anything that grew. Is it meant to be this soft?")
 if g.builder.cores.any(func(c): return c.pos.distance_to(g.pos)<35.): remark("home","You built all this? Out here? I’m going to like it.")

# ---- At her pod

# The sand banked round her pod is part of the model, not the land or a deck
func floor_at(p):
 var y=g.creatures.floor_at(p)
 var rec=site()
 if not rec or Vector2(p.x,p.z).distance_to(rec.p)>9.: return y
 var hit=g.creatures.ray(Vector3(p.x,p.y+.7,p.z),Vector3(p.x,y,p.z),1)
 return maxf(y,hit.position.y-g.global_position.y) if hit and hit.normal.y>.6 else y

func site(): return g.trip.radio.layout().pods.get(2)

func pod():
 var rec=site()
 if not rec: return null
 var tile=g.world.wilds.tiles.get(g.world.wilds.cell(rec.p))
 return tile.get("seven_pod") if tile else null

func lamp():
 if stage in [FIRING,READY]: return Pod.OUT
 return Pod.BRIGHT if rescued() else Pod.FAILING

func spawn(p):
 if is_instance_valid(actor): actor.free()
 actor=Seven.new()
 g.rescue.add_child(actor)
 actor.position=p
 last=g.pos
 was=g.pos
 drift=Vector3.ZERO
 path.clear()
 blocked=0.
 seat={}

func camp(dt):
 var rec=site()
 if not rec or g.trip.here().distance_to(rec.p)>150.:
  if is_instance_valid(actor): actor.free()
  actor=null
  lines=[]
  return
 if not actor:
  var p=rec.p+Pod.STAND
  spawn(g.world.ground(p.x,p.y))
  actor.rotation.y=.25
  actor.block(true)
 if stage==FIRING:
  fire-=dt
  face(Vector3(rec.p.x+Pod.FURNACE.x,0,rec.p.y+Pod.FURNACE.y)-actor.position,dt,4.)
  if fire<=0.:
   stage=READY
   speak(["There. You could look at the sun through that. Come on, it takes two to seat it."])
   g.save_game()
  else: actor.play("Work",.4)
 elif away()<7.: face(g.pos-actor.position,dt,2.4)
 if stage!=FIRING: gesture()

func gesture():
 actor.rate=1.
 actor.play("Talking" if speaking>0. else "Idle_4",.35)

func face(to,dt,quick):
 actor.rotation.y=lerp_angle(actor.rotation.y,atan2(to.x,to.z),1.-exp(-quick*dt))

# ---- Walking home beside you

func open(way):
 var from=actor.position+Vector3.UP*.72
 if not g.creatures.ray(from,from+way*1.05).is_empty(): return false
 return g.world.clear_at(actor.position+way*.45,actor.RADIUS)

# Walls, doors and stairs: there she keeps to the way you went
func in_the_open():
 if g.shelter.roof: return false
 return not g.builder.pieces.any(func(it): return it.pos.distance_squared_to(g.pos)<64. or it.pos.distance_squared_to(actor.position)<30.)

func beside(dt):
 var here=g.pos
 var gap=away()
 var speed=drift.length()
 var goal=here
 if speed<.5:
  if gap<3.2:
   if gap>.4: face(here-actor.position,dt,3.)
   actor.stride(dt,0.)
   if actor.pace<.25: gesture()
   return true
  goal=here+(actor.position-here).normalized()*1.7
 else:
  var ahead=drift/speed
  var right=ahead.cross(Vector3.UP)
  var off=(actor.position-here).dot(right)
  if absf(off)>.9: side=signf(off)
  goal=here+ahead*1.25+right*side*1.55
 var to=goal-actor.position
 to.y=0.
 var far=to.length()
 if far<.03:
  actor.stride(dt,speed)
  return true
 var step=minf(far/dt,minf(speed+far*1.8,9.))
 # Drifting back a little is not worth turning round for
 if speed>.5 and to.dot(drift)<0.: step=maxf(0.,speed-far*1.5)
 var way=to/far if speed<=.5 or to.dot(drift)>=0. else drift/speed
 var found=false
 for swerve in [0.,.55,-.55,1.1,-1.1]:
  var turned=way.rotated(Vector3.UP,swerve*side)
  if open(turned):
   way=turned
   found=true
   break
 if not found: return false
 var p=actor.position+way*step*dt
 p.y=floor_at(p)
 if absf(p.y-actor.position.y)>.5: return false
 actor.position=p
 if step>.3: face(way,dt,9.)
 actor.stride(dt,step)
 return true

func follow(dt):
 if dt<=0.: return
 drift=drift.lerp(Vector3(g.pos.x-was.x,0,g.pos.z-was.z)/dt,1.-exp(-6.*dt)).limit_length(12.)
 if was.distance_to(g.pos)>8.: drift=Vector3.ZERO
 was=g.pos
 detour-=dt
 look-=dt
 if look<=0.:
  look=.25
  outside=in_the_open()
 if detour<=0. and outside and away()<16.:
  if beside(dt):
   path.clear()
   last=g.pos
   blocked=0.
   return
  detour=1.5
  path=[g.pos]
 super.follow(dt)

# ---- Sitting down with you

func fits(p):
 for o in others():
  if o.rescued() and p.distance_to(o.home_position())<.75: return false
 var hull=CapsuleShape3D.new()
 hull.radius=actor.RADIUS
 hull.height=1.6
 var test=PhysicsShapeQueryParameters3D.new()
 test.shape=hull
 test.collision_mask=3
 test.exclude=[g.player.get_rid()]
 test.transform=Transform3D(Basis.IDENTITY,g.to_global(p+Vector3.UP*.88))
 return g.get_world_3d().direct_space_state.intersect_shape(test,1).is_empty()

func walkable(a,b):
 var n=ceili(a.distance_to(b)/.3)
 var y=a.y
 for i in range(1,n+1):
  var p=a.lerp(b,float(i)/n)
  p.y=y
  p.y=floor_at(p)
  if absf(p.y-y)>.4 or not fits(p): return false
  y=p.y
 return true

func spot():
 var ahead=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
 for reach in [1.6,2.,1.3]:
  for turned in [.6,-.6,.3,-.3,1.,-1.,1.5,-1.5]:
   var p=g.pos+ahead.rotated(Vector3.UP,turned)*reach
   p.y=floor_at(p)
   if absf(p.y-g.pos.y)>.4 or g.builder.nearest_heat(p,1.)!=null: continue
   if fits(p) and walkable(actor.position,p): return p
 return null

func walk_to(p,dt):
 var to=p-actor.position
 to.y=0.
 if to.length()<.06: return true
 var next=actor.position.move_toward(Vector3(p.x,actor.position.y,p.z),actor.WALK*dt)
 next.y=floor_at(next)
 actor.position=next
 face(to,dt,8.)
 actor.stride(dt,actor.WALK)
 return false

func join(dt):
 var sitting=g.comfort.sitting
 if not sitting: tried=false
 if seat.is_empty():
  if not sitting or tried: return false
  tried=true
  if away()>9.: return false
  var p=spot()
  if p==null: return false
  seat={"part":"go","at":p,"from":actor.position}
 if away()>24.:
  seat={}
  if stage==HOME: place(bedside)
  return false
 match seat.part:
  "go":
   if not sitting: seat.part="back"
   elif walk_to(seat.at,dt):
    seat.part="sit"
    actor.rate=1.
    actor.play(SEAT,.5)
  "sit":
   var to=g.pos-actor.position
   var heat=g.builder.nearest_heat(actor.position,5.)
   if heat: to=to.normalized()+(heat.pos-actor.position).normalized()*.7
   face(to,dt,3.)
   if not sitting:
    seat.part="rise"
    actor.play(RISE,.3)
    seat.left=actor.player.current_animation_length
  "rise":
   seat.left-=dt
   if seat.left<=0.: seat.part="back"
  "back":
   if stage!=HOME or walk_to(seat.from,dt):
    seat={}
    actor.stride(dt,0.)
    actor.play("Idle_4",.3)
    last=g.pos
    was=g.pos
    path.clear()
    return stage==HOME
 return true

# ---- A home of her own, within earshot of somebody

func neighbour(it):
 var best=INF
 for o in others():
  if o.bed and not is_same(o.bed,it): best=minf(best,o.bed.pos.distance_to(it.pos))
 return best

func room(c,it):
 var info=super.room(c,it)
 info.walk=neighbour(it)
 var close=info.walk<=NEIGHBOUR
 info.score=int(info.roof)+int(info.closed)+int(info.heat)+int(close)
 if info.reason=="" and not close: info.reason="House Issa or Bodd within 8 m first." if info.walk==INF else "Too far from another resident’s bed."
 return info

func assign(c,it):
 if stage==ESCORT and (g.pos.distance_to(c.pos)>4. or actor.position.distance_to(c.pos)>9.): return "Bring Seven to this Core first."
 var first=stage==ESCORT
 var issue=super.assign(c,it)
 if issue!="": return issue
 stage=HOME
 path.clear()
 seen=g.elapsed
 told.housed=true
 if first: speak(["A door, four walls and a neighbour. You have no idea. Thank you.","I can’t sit still, though. Put up a kiln near my bed and I’ll make you brick, tile and window glass. Twelve clay, eight ironstone, four Blackstone."])
 return ""

func place(p):
 bedside=p
 refit_on_load=false
 seat={}
 goal=null
 actor.position=p
 if bed: actor.rotation.y=bed.rot_y
 actor.pace=0.
 actor.play("Idle_4",0.)

func release():
 if not rescued(): return
 stage=ESCORT
 core=null
 bed=null
 stop_order()
 problem=""
 seat={}
 stir()
 last=g.pos
 was=g.pos
 path.clear()
 if away()>10.: actor.position=regroup(g.pos)

# ---- The Kiln

# Keep each at what was asked for. The one furthest short goes in next.
func set_target(id,n):
 targets[id]=clampi(n,0,LIMIT)
 on_duty=targets.values().any(func(v): return v>0)
 if not on_duty: progress=0.
 target=most()
 glance=0.

func most(): return targets.values().max() if targets else 0

func stop_order():
 super.stop_order()
 targets={}
 hot=false

func kiln(): return g.builder.nearest_piece(bed.pos,Kiln.Model.ID,WALK+.001) if bed else null
func work_problem(): return "" if kiln() else "Build a Kiln within 12 m of her bed."

func batch(commit=false):
 sync()
 if not core or problem!="": return super.batch(commit)
 if work_problem()!="": return work_problem()
 if not on_duty: return "Nothing on order."
 var boxes=g.inventory.network(core.pos)
 var short_=[]
 for id in targets:
  if targets[id]==0: continue
  product=id
  var have=count_stock(boxes)
  if have<targets[id]: short_.append([float(have)/targets[id],id])
 short_.sort()
 var first="" if short_ else "Everything you asked for is in store."
 for row in short_:
  product=row[1]
  target=targets[product]
  var issue=super.batch(commit)
  if issue=="":
   target=most()
   return ""
  if first=="": first=issue
 target=most()
 return first

func production_sound(sound):
 var rec=kiln()
 if rec and sound.audible(g,rec.pos): sound.fired(product,rec.pos+Vector3.UP*.8)

# Is she the reason this one is lit? It burns through the night, whoever is minding it.
func firing(rec): return stage==HOME and hot and is_same(rec,kiln())

func at_kiln(): return stage==HOME and post!=null and actor.position.distance_to(post)<.12

# Someone in the way of the Kiln's door is who you mean
func speaks():
 if not actor or stage!=HOME: return false
 if lines: return away()<5.5
 var to=actor.position-g.pos
 to.y=0.
 return to.length()<2.7 and g.aim.dot(to.normalized())>.95

func working_hours(): return fmod(g.elapsed,g.Clock.DAY)<EVENING

# In front of the mouth, or a step to either side
func find_post():
 var rec=kiln()
 if not rec: return null
 var turn_=Basis(Vector3.UP,rec.rot_y)
 for x in [0.,.32,.6]:
  var p=rec.pos+turn_*Vector3(Kiln.Model.MOUTH.x+x,0,1.36)
  p.y=floor_at(p+Vector3.UP*.3)
  if absf(p.y-rec.pos.y)<.45 and fits(p): return p
 return null

func in_sight(p):
 var eye=g.cam.position
 var to=p+Vector3.UP*1.1-eye
 if to.length()>45.: return false
 return to.length()<1.5 or (-g.cam.basis.z).dot(to.normalized())>.5 and g.creatures.ray(eye,p+Vector3.UP*1.1).is_empty()

# Days at the Kiln, evenings by her bed. She walks where the way is clear. Round walls and
# doors she goes while you are not looking.
func at_home_now(dt):
 glance-=dt
 if glance<=0.:
  glance=2.
  hot=on_duty and problem=="" and batch()==""
  var key=[kiln(),g.builder.housing_revision]
  if key!=post_for:
   post_for=key
   post=find_post()
  var next=post if hot and working_hours() and post!=null else bedside
  if goal==null or goal.distance_to(next)>.01 or not clear_way:
   goal=next
   clear_way=actor.position.distance_to(goal)<14. and walkable(actor.position,goal)
 if goal==null: return
 if actor.position.distance_to(goal)>.08:
  if not arrived or not in_sight(actor.position) and not in_sight(goal):
   actor.position=goal
   actor.pace=0.
   if goal==bedside: actor.rotation.y=bed.rot_y
  elif clear_way:
   walk_to(goal,dt)
   return
 arrived=true
 if at_kiln() and speaking<=0.:
  var rec=kiln()
  if rec:
   face(rec.pos+Basis(Vector3.UP,rec.rot_y)*Kiln.Model.MOUTH-actor.position,dt,5.)
   actor.rate=1.
   actor.play("Work",.4)
   return
 if away()<5.: face(g.pos-actor.position,dt,2.)
 gesture()

func tick(dt):
 speaking=maxf(0.,speaking-dt)
 if lines and away()>7.: lines=[]
 if rescued():
  if stage==HOME: super.tick(dt)
  notice()
  if not join(dt):
   if stage==ESCORT: follow(dt)
   else: at_home_now(dt)
 else: camp(dt)
 if actor and (stage<ESCORT or actor.position.distance_squared_to(g.pos)<10000.):
  actor.pose(dt,g.pos+Vector3.UP*(1.62-g.comfort.drop()) if away()<8. and stage!=FIRING and (speaking>0. or not at_kiln()) else null)
 var hull=pod()
 if hull: hull.tick(dt,lamp(),stage==FIRING,g)

func serialize():
 var room=super.serialize()
 var state={"stage":stage,"talks":talks,"talk_day":talk_day,"fire":fire,"told":told.keys(),"seen":seen}
 if stage==HOME:
  state.room=room
  state.targets=targets.duplicate()
  state.at=[bedside.x,bedside.y,bedside.z]
 return state

func restore(data):
 if is_instance_valid(actor): actor.free()
 actor=null
 stage=WAITING
 talks=0
 talk_day=-1
 fire=0.
 told={}
 seen=0.
 missed=false
 lines=[]
 speaking=0.
 seat={}
 goal=null
 post=null
 post_for=[]
 arrived=false
 glance=0.
 super.restore(null)
 if not g.world.rescued or not data is Dictionary: return
 var s=data.get("stage")
 if not g.records.is_number(s) or s!=floor(s) or s<WAITING or s>HOME: return
 stage=int(s)
 if g.records.is_number(data.get("talks")): talks=clampi(int(data.talks),0,TALKS.size())
 if g.records.is_number(data.get("talk_day")): talk_day=clampi(int(data.talk_day),-1,day())
 if g.records.is_number(data.get("fire")): fire=clampf(data.fire,0.,FIRE_TIME)
 if g.records.is_number(data.get("seen")): seen=clampf(data.seen,0.,g.elapsed)
 if data.get("told") is Array:
  for key in data.told:
   if key is String: told[key]=true
 if not rescued(): return
 var xyz=data.get("at")
 if stage==HOME and g.records.numbers(xyz) and xyz.size()==3:
  bedside=Vector3(xyz[0],xyz[1],xyz[2])
  spawn(bedside)
  super.restore(data.get("room"))
  if bed and bedside.distance_to(bed.pos)<3.:
   actor.rotation.y=bed.rot_y
   var saved=data.get("targets")
   if saved is Dictionary:
    for id in saved:
     if Kiln.ITEMS.has(id) and g.records.is_number(saved[id]): targets[id]=clampi(int(saved[id]),0,LIMIT)
   on_duty=most()>0
   target=most()
   return
  release()
 else:
  stage=ESCORT
  spawn(regroup(g.pos))
