extends Node3D
# Fleetlings by day, Grimmaws by night, and the one that stays. g is landing.gd.
# Every creature spends wind to flee or lunge. At zero it is helpless for WINDED seconds.

const WINDED=6.
const GrimmawVoice=preload("res://grimmaw_voice.gd")
const AnimalVoice=preload("res://animal_voice.gd")
const HEATER_RING=8.
# Spawn distances are relative to the player. Navigation follows the terrain rim.
const HERD=3
const BOLT=100./6.
const LUNGE=20.
# A lunge that finds nothing, or gets turned aside, costs it more
const MISS=30.
const PARRIED=40.
const BITE=27.
const CROUCH=1.2
# Run from it and it runs too, faster than you can, and jumps from close behind with less warning.
# It jumps at where you are going to be: turn, dodge or stand and block
const CHASE=9.2
const POUNCE=.45
const POUNCE_FROM=3.8
const FLARE=.4
const Clock=preload("res://planet_clock.gd")
const DUSK=Clock.SUNSET
const DAWN=Clock.DAY
const CARCASS_LIFE=300.
const CUT_TIME={"fleetling":3.,"grimmaw":5.,"shardback":3.,"lanternback":5.,"cinderling":1.6,"ambermaw":6.,"hushcap":5.,"drape":1.8,"sicklefin":6.,"weatherjack":1.2,"saltbill":4.,"glarewing":3.5}
# Middle of the body: to aim at, for a sling stone to hit, and for sparks
const MIDDLE={"fleetling":[1.,1.1,1.1],"grimmaw":[.75,.8,.95],"shardback":[.32,.34,.36],"lanternback":[1.8,1.95,1.95],"cinderling":[.5,.45,.5],"ambermaw":[1.25,1.2,1.3],"hushcap":[2.1,2.3,2.4],"drape":[.25,-.2,.25],"sicklefin":[.75,.8,.9],"weatherjack":[.32,.34,.36],"saltbill":[1.6,1.75,1.75],"glarewing":[0.,0.,.05]}
# Long backs, not balls: how far each reaches ahead of and behind its middle, and how thick it is
const LONG={"lanternback":[1.15,.95,.55],"ambermaw":[1.75,1.3,.8]}
const SCENT=12.
const Settlement=preload("res://settlement.gd")
const Beast=preload("res://beast.gd")
# What a Grimmaw's eyes look like until it means to kill you
const GLOW="ffd27a"
const Shards=preload("res://shardback.gd")
const Life=preload("res://capwood_life.gd")
const Flats=preload("res://flats_life.gd")
const Pets=preload("res://pets.gd")
# How far the part of it that hits a wall reaches from its middle, where that is more than usual
const BODY={"grimmaw":.42,"ambermaw":.9,"hushcap":.7,"sicklefin":.7,"saltbill":.36}
# A grazed-out or killed herd is replaced after this many seconds of daylight
const HERD_AGAIN=360.
# A hunter that can't get at you gives up after this long
const PATIENCE=90.
const LOST=110.
# By day a few wander their own ground. Come close and they warn you, then they mean it.
const ROAMERS=5
const ROAM_FAR=150.
const ROAM_LOST=190.
const ELBOW_ROOM=35.
# A killed one leaves its ground empty this long
const VACANT=300.
const WARN=12.
const LOSE_INTEREST=28.
const PROWL_RING=HEATER_RING+2.

class Creature extends CharacterBody3D:
 var kind=""
 var hp=30.
 var max_hp=30.
 var wind=100.
 var state="idle"
 var t=0.
 var dir=Vector3.FORWARD
 var goal=Vector3.FORWARD
 var side=1.
 var struck=false
 var known=false
 var fed=false
 var pet=false
 var foe=null
 var rig
 var beast
 var legs=[]
 var eyes=[]
 var head
 var stride=0.
 var pace=0.
 var knock=0.
 # Once dead: cuts made (1 skinned, 2 butchered), progress on the next one, and how long it lies there
 var cuts=0
 var work=0.
 var life=CARCASS_LIFE
 var stoned=0.
 var ragged=false
 var opened=0.
 var drew=false
 var lure=null
 var meal=0.
 var bored=0.
 var roams=false
 var anchor=Vector3.ZERO
 var stare=0.
 var hold=0.
 # Speed it still carries once it stops trying to run
 var slide=0.
 var push=Vector3.ZERO
 var flared=false
 var growl=0.
 var calls # grimmaw_voice.gd or animal_voice.gd
 # Shardbacks: the boulder it digs at, seconds since it heard mining and since its state changed, whether it has
 # made up its mind, how much of a roll is left, and how far over onto its back it is
 var home=null
 var heard=99.
 # How long you went on mining once it had warned you
 var noise=0.
 var since=0.
 var sure=false
 var left=0.
 var turned=0.
 # Capwood animals: its place in the pack, how long until it may go again, and whether there is meat on it
 var slot=0
 var rest=0.
 var plump=false
 # Hushcap: rounds of swings since it last stomped
 var rounds=0
 # Drape: how high it is, on the same scale as position. The rest of it stays on the ground below
 var high=0.
 # Who it runs with: a Cinderling's pack, a Lanternback's herd
 var lot=null
 var late=0.
 # Yours: told to stay (anchor is where), on its way somewhere, and the spot it is ambling to in its pen. Then how
 # long since it last went anywhere, what is left of a nap, of being up because you woke it, and of making room for you
 var stays=false
 var moving=false
 var spot=null
 var quiet=0.
 var nap=0.
 var woken=0.
 var shoved=0.
 # Where it was a moment ago, to notice it is walking into something
 var before=Vector3.ZERO
 var trying=0.
 var tried=0.

var g
var all=[]
var shards=Shards.new()
var life=Life.new()
var flats=Flats.new()
var pets=Pets.new()
# Your Grimmaw, which is the one that fights beside you
var companion:
 get: return pets.bonds.grimmaw.who
 set(c): pets.bonds.grimmaw.who=c
var feeds:
 get: return pets.bonds.grimmaw.feeds
 set(n): pets.bonds.grimmaw.feeds=n
var last_fed:
 get: return pets.bonds.grimmaw.last
 set(n): pets.bonds.grimmaw.last=n
var pet_name:
 get: return pets.bonds.grimmaw.name
 set(words): pets.bonds.grimmaw.name=words
var naming=""
var howled=false
var met=false
var herd_day=-1
var night_day=-1
var arrivals=[]
var arrived=0
var herd_wait=0.
var spawn_wait=0.
var roam_wait=0.
var vacant=[]
var alarm_wait=0.
var growl_wait=0.
var working=false
var skinned_one=false
var scraps_seen=false
var pat_wait=0.
var rng=RandomNumberGenerator.new()
var voice=AudioStreamPlayer.new()
# Carries direction only; sound() sets the loudness
var far_voice=AudioStreamPlayer3D.new()
var distant_call=AudioStreamPlayer.new()
var weapon_voice=preload("res://weapon_voice.gd").new()
var sounds={}

func setup(game):
 g=game
 rng.seed=g.world.layout.stream(77123)
 add_child(voice)
 add_child(weapon_voice)
 add_child(far_voice)
 far_voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
 far_voice.max_polyphony=3
 # First dusk has no hunter yet. Keep its distant call separate from player impacts.
 add_child(distant_call)
 distant_call.stream=GrimmawVoice.CLIPS.night
 distant_call.volume_db=linear_to_db(.46)
 sounds.thud=tone(.16,func(u): return 130.-90.*u,.7,.3)
 sounds.whiff=tone(.16,func(u): return 420.-180.*u,.16,.9)
 sounds.yelp=tone(.3,func(u): return 620.-260.*u,.35,.04)
 shards.setup(self)
 life.setup(self)
 flats.setup(self)
 pets.setup(self)

func tone(secs,pitch,loud,rough):
 var rate=16000
 var n=int(secs*rate)
 var data=PackedByteArray()
 data.resize(n*2)
 var phase=0.
 var r=RandomNumberGenerator.new()
 r.seed=5
 for i in n:
  var u=float(i)/n
  phase+=TAU*pitch.call(u)/rate
  var v=sin(phase)*.6+sin(phase*2.01)*.25+sin(phase*3.02)*.15
  v=v*(1.-rough)+v*r.randf_range(-1.,1.)*rough
  data.encode_s16(i*2,int(clampf(v*loud*sin(PI*pow(u,.6)),-1.,1.)*30000))
 var a=AudioStreamWAV.new()
 a.format=AudioStreamWAV.FORMAT_16_BITS
 a.mix_rate=rate
 a.data=data
 return a
func sound(id,at=null):
 if weapon_voice.CLIPS.has(id):
  weapon_voice.play(id,at)
  return
 var near=1.
 if at!=null: near=clampf(1.-at.distance_to(g.pos)/38.,.05,1.)
 var from=voice if at==null else far_voice
 if at!=null: far_voice.position=at+Vector3.UP
 from.stream=sounds[id]
 from.volume_db=linear_to_db(near*.7)
 from.play()

# ---- bodies ----

# What looks after animals of that kind, if they aren't the Basin's own
func region(kind): return life if kind in Life.KINDS else flats if kind in Flats.KINDS else null
# Somewhere with animals of its own, where the Basin's don't come
func abroad(): return life.inside or flats.inside
# About to do you harm, out of everything that isn't a Grimmaw
func menacing(c): return life.menacing(c) or flats.menacing(c)

func spawn(kind,p):
 var c=Creature.new()
 c.kind=kind
 c.collision_layer=8
 # Buildings only. Height places the feet, and shift() keeps it out of trees and rocks;
 # sweeping against the valley floor mesh cost milliseconds a step.
 c.collision_mask=2
 var cs=CollisionShape3D.new()
 var cap=CapsuleShape3D.new()
 # The capsule floats above the feet, so a foundation lip never stops a creature
 cap.radius=BODY.get(kind,.32)
 cap.height=maxf(1.,cap.radius*2.)
 cs.shape=cap
 cs.position.y=1.25 if kind=="ambermaw" else 1.0
 c.add_child(cs)
 c.rig=Node3D.new()
 c.add_child(c.rig)
 if kind=="fleetling": draw_fleetling(c)
 elif kind=="shardback":
  c.max_hp=shards.HP
  c.hp=shards.HP
  shards.draw(c)
 elif region(kind):
  c.max_hp=region(kind).HP[kind]
  c.hp=c.max_hp
  region(kind).draw(c)
 else:
  c.max_hp=90.
  c.hp=90.
  draw_grimmaw(c)
 add_child(c)
 c.position=Vector3(p.x,floor_at(p),p.z)
 c.side=1. if rng.randf()<.5 else -1.
 all.append(c)
 return c

func draw_fleetling(c):
 var w=g.world
 c.calls=AnimalVoice.new("fleetling")
 c.add_child(c.calls)
 sculpted(c,"fleetling")
 # Eyes out on the sides, with a flat pupil, riding the head bone
 var skull=BoneAttachment3D.new()
 skull.bone_name="head"
 c.beast.bones.add_child(skull)
 for s in [-1,1]:
  var socket=w.group(skull,Vector3(s*.074,.046,-.072))
  socket.rotation=Vector3(.05,-s*1.22,0)
  socket.scale=Vector3.ONE*.83
  c.eyes.append(w.orb(socket,Vector3.ZERO,Vector3.ONE*.075,"2fb4d6"))
  c.eyes[-1].material_override=Beast.gaze("fleetling")

func sculpted(c,kind):
 c.beast=Beast.new()
 c.rig.add_child(c.beast)
 c.beast.setup(kind)
 for n in ["fl1","hl1","fr1","hr1"]: c.legs.append(g.world.group(c.rig,c.beast.at(n)))
 c.head=g.world.group(c.rig,c.beast.at("head"))
 c.set_meta("tail",g.world.group(c.rig,c.beast.at("tail1")))

func draw_grimmaw(c):
 var w=g.world
 c.calls=GrimmawVoice.new()
 c.add_child(c.calls)
 sculpted(c,"grimmaw")
 # Two pairs: big ones under the brow, small ones further down the snout
 for s in [-1,1]:
  for i in 2:
   var socket=w.group(c.head,Vector3(s*.206,-.036,-.274) if i==0 else Vector3(s*.153,-.106,-.380))
   socket.scale=Vector3.ONE*(.72 if i==0 else .54)
   c.eyes.append(w.orb(socket,Vector3.ZERO,Vector3.ONE*.075,GLOW,1.25))
   c.eyes[-1].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A pale stripe marks the one you've been feeding
func mark(c):
 c.known=true
 if c.beast:
  c.beast.body.set_instance_shader_parameter("blaze",1.)
  if c.beast.ball: c.beast.ball.set_instance_shader_parameter("blaze",1.)
  return
 g.world.box(c.head,Vector3(0,.275,0),Vector3(.09,.03,.42),"ffd489",.7)

# ---- movement ----

func ray(a,b,mask=3):
 return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to_global(a),to_global(b),mask))
func floor_at(p):
 var top=(p.y if p.y>-50. else 0.)+1.1
 # Big dunes have to be stood on where you see them
 var land=flats.height(p.x,p.z) if flats.inside else g.world.height(p.x,p.z)
 top=max(top,land+.6)
 var hit=ray(Vector3(p.x,top,p.z),Vector3(p.x,land-1.,p.z),2)
 return max(land,hit.position.y) if not hit.is_empty() else land
func flat(v):
 v.y=0.
 return v.normalized() if v.length()>.001 else Vector3.ZERO
# Same answer as world.clear_at, but only looks at trees and rocks near p. A felled one keeps
# its slot with a negative radius, so the live radius is read every time.
const CELL=12.
const WIDEST=1.5
var near_blocks={}
var blocks_for=[]
func clear_at(p,r):
 var w=g.world
 var out=maxf(absf(p.x),absf(p.z))
 if r<=WIDEST and out>445.:
  for b in trunks_near(p):
   if Vector2(p.x-b.x,p.z-b.z).length_squared()<(r+b.y)*(r+b.y): return false
  return true
 if r>WIDEST or out>421.: return w.clear_at(p,r)
 for i in blocks_near(p):
  var b=w.blockers[i]
  if b.y>0. and Vector2(p.x-b.x,p.z-b.z).length()<r+b.y: return false
 return true
func blocks_near(p):
 var w=g.world
 var stamp=[w.get_instance_id(),w.blockers.size()]
 if blocks_for!=stamp:
  blocks_for=stamp
  near_blocks.clear()
  for i in w.blockers.size():
   var b=w.blockers[i]
   var reach=absf(b.y)+WIDEST
   for x in range(floori((b.x-reach)/CELL),floori((b.x+reach)/CELL)+1):
    for z in range(floori((b.z-reach)/CELL),floori((b.z+reach)/CELL)+1):
     var id=Vector2i(x,z)
     if not near_blocks.has(id): near_blocks[id]=[]
     near_blocks[id].append(i)
 return near_blocks.get(Vector2i(floori(p.x/CELL),floori(p.z/CELL)),[])
# Past the rim the trunks belong to streamed tiles: a short list for each patch of ground, made when first asked for
var far_blocks={}
var far_for=[]
func trunks_near(p):
 var wild=g.world.wilds
 var stamp=[wild.get_instance_id(),wild.chunks_built]
 if far_for!=stamp or far_blocks.size()>900:
  far_for=stamp
  far_blocks.clear()
 var id=Vector2i(floori(p.x/CELL),floori(p.z/CELL))
 if far_blocks.has(id): return far_blocks[id]
 var list=[]
 var lo=Vector2(id)*CELL
 var tile=wild.cell(lo+Vector2.ONE*CELL*.5)
 for x in range(tile.x-1,tile.x+2):
  for y in range(tile.y-1,tile.y+2):
   var here=wild.tiles.get(Vector2i(x,y))
   if here==null: continue
   var o=here.node.position
   for b in here.blocks:
    var at=Vector2(b.x+o.x,b.z+o.z)
    if at.distance_to(at.clamp(lo,lo+Vector2.ONE*CELL))<b.y+WIDEST: list.append(Vector3(at.x,b.y,at.y))
 far_blocks[id]=list
 return list
# Move, sliding along walls and round trunks
func shift(c,step):
 var was=c.position
 var wide=girth(c)*.7
 var hit=c.move_and_collide(step)
 if hit:
  var rest=hit.get_remainder().slide(hit.get_normal())
  rest.y=0.
  c.move_and_collide(rest)
 var p=c.position
 var out=maxf(absf(p.x),absf(p.z))
 if out>421. and out<=445.:
  if not clear_at(p,wide) and clear_at(was,wide): c.position=was
  return
 for b in trunks_near(p) if out>445. else blocks_near(p).map(func(i): return g.world.blockers[i]):
  var gap=Vector2(p.x-b.x,p.z-b.z)
  if b.y<=0. or gap.length()>=b.y+wide: continue
  gap=(gap.normalized() if gap.length()>.01 else Vector2.RIGHT)*(b.y+wide)
  # Through the body, so being pushed off a trunk can't push it through a wall
  c.move_and_collide(Vector3(b.x+gap.x-p.x,0,b.z+gap.y-p.z))
  p=c.position
# How much room it needs beside a trunk
func girth(c): return {"ambermaw":1.3,"hushcap":1.15,"sicklefin":1.1,"weatherjack":.3,"saltbill":.7}.get(c.kind,.5)
func open_way(p,d,reach,wide=.5):
 var end=p+d*reach
 if g.world.margin(Vector2(end.x,end.z))<2.: return false
 if not clear_at(p+d*min(reach,1.6),wide) or not clear_at(end,wide) or barred(p,end): return false
 return ray(p+Vector3.UP*1.,end+Vector3.UP*1.,2).is_empty()
func steer(c,want,reach=2.6):
 for a in [0.,.45,-.45,.9,-.9,1.4,-1.4,2.,-2.]:
  var d=want.rotated(Vector3.UP,a*c.side)
  if open_way(c.position,d,reach,girth(c)): return d
 return want
# The way to a place, going round whatever is between
func track(c,place,dt): return life.trails.way(c,place,girth(c),dt)
func arrives(c,place): return life.trails.arrives(c,place)
# A fence or a shut gate in between. A ray slips through the rails
func barred(a,b): return life.trails.barred(a,b)
# Ground a wild Grimmaw is driven off, as circles: under the Strider, the warmth of your heaters, and round your cores
func shuns(c):
 var out=[]
 if c.pet or c.kind!="grimmaw": return out
 if g.strider.scares(g.strider.p): out.append(Vector3(g.strider.p.x,g.strider.SHY+.5-girth(c),g.strider.p.z))
 for p in g.builder.pieces:
  if p.id in g.builder.HEAT: out.append(Vector3(p.pos.x,HEATER_RING+.8-girth(c),p.pos.z))
 out.append_array(Settlement.fields(g,c.position,c.kind).map(func(f): return Vector3(f.x,f.y+.2-girth(c),f.z)))
 return out
func turn(c,d,dt,rate=8.):
 if d==Vector3.ZERO: return
 c.dir=flat(c.dir.lerp(d,min(1.,dt*rate)))
 if c.dir==Vector3.ZERO: c.dir=d
 c.rotation.y=atan2(-c.dir.x,-c.dir.z)
func go(c,d,speed,dt):
 if d==Vector3.ZERO: return
 shift(c,d*speed*dt)
 var out=Vector2(c.position.x,c.position.z)
 if g.world.margin(out)<1.:
  out=g.world.confine(out,1.)
  c.position.x=out.x
  c.position.z=out.y
 c.pace=speed
 c.trying+=dt
 c.tried+=speed*dt
 if c.trying>=1.2:
  if c.position.distance_to(c.before)<c.tried*.3: c.side*=-1.
  c.before=c.position
  c.trying=0.
  c.tried=0.
 c.stride+=speed*dt*(3.4 if c.kind=="fleetling" else 3.8)
func settle(c,dt):
 var y=floor_at(c.position)
 c.position.y=y if y>c.position.y else move_toward(c.position.y,y,dt*9.)

# Which way out of a Settlement Core's protected ground, or zero when p is open country
func ward(p,kind,extra=0.): return Settlement.avoid(g,p,kind,extra)
func warded(p,kind,extra=0.): return ward(p,kind,extra)!=Vector3.ZERO
func heater_near(p,r): return g.builder.nearest_heat(p,r)

# ---- each frame ----

func tick(dt):
 var day_num=int(g.elapsed/Clock.DAY)
 var clock=fmod(g.elapsed,Clock.DAY)
 var night=clock>=DUSK and clock<DAWN
 if not night and clock<DUSK-26. and herd_day!=day_num:
  herd_day=day_num
  clear_wild(false)
  herd_wait=0.
  roam_wait=0.
  vacant.clear()
 # The Capwood and the Glass Flats have their own animals, and Basin ones stay out of both
 life.sense(dt)
 flats.sense(dt)
 if not night and clock<DUSK-26. and not abroad():
  if not all.any(func(c): return c.kind=="fleetling" and c.state!="dead" and c.position.distance_to(g.pos)<LOST):
   herd_wait-=dt
   if herd_wait<=0.: spawn_herd()
  roam_wait-=dt
  vacant=vacant.map(func(t): return t-dt).filter(func(t): return t>0.)
  if day_num>=1 and roam_wait<=0.:
   roam_wait=2.
   if all.filter(func(c): return c.roams and c.state!="dead").size()<ROAMERS-vacant.size(): spawn_roamer()
 shards.tick(dt,day_num)
 life.tick(dt,night)
 flats.tick(dt,night)
 if night:
  if day_num==0 and not howled and clock>DUSK+22.:
   howled=true
   distant_call.play()
   g.say("That was a Grimmaw. The survey lost two teams to them. It would like you to know it can smell the stew.",9.)
  if day_num>=1:
   if night_day!=day_num:
    night_day=day_num
    arrived=0
   arrivals=night_plan(day_num)
   # With the Strider still on its rounds they are warier; with it gone they are bolder
   if g.strider.spared: arrivals.pop_back()
   elif g.strider.killed: arrivals.append(545.)
   spawn_wait-=dt
   var due=arrivals.filter(func(t): return clock>=DUSK+t).size()
   if due>arrived and spawn_wait<=0. and not abroad():
    spawn_wait=5.
    # Any that were due while you were out of reach come as one
    if all.filter(hunting).size()<(3 if g.strider.killed else 2) and spawn_hunter():
     arrived=due
     spawn_wait=45.
 for c in all:
  var secs=dt
  # Far off in the haze with nothing on its mind, twenty looks a second is plenty
  if life.dozy(c) or flats.dozy(c):
   c.late+=dt
   if c.late<.05: continue
   secs=c.late
  c.late=0.
  c.pace=0.
  if c.hold>0.:
   c.hold-=secs
   continue
  if c.push!=Vector3.ZERO:
   shift(c,c.push*secs)
   c.push=c.push.move_toward(Vector3.ZERO,secs*22.)
  if c.state=="dead": rot(c,secs)
  elif c.pet:
   if pets.run(c,secs,night): continue
  elif c.kind=="fleetling": run_fleetling(c,secs,night)
  elif c.kind=="shardback": shards.run(c,secs,night)
  elif region(c.kind): region(c.kind).run(c,secs,night)
  else: run_grimmaw(c,secs,night)
  if c.calls: c.calls.tick(c,secs,g.pos)
  settle(c,secs)
  animate(c,secs)
 for c in all:
  if c.state=="gone": c.queue_free()
 all=all.filter(func(c): return c.state!="gone")
 if night and day_num>=1 and not abroad(): draw_scavenger()
 growl_wait-=dt
 alarm_wait-=dt
 pat_wait-=dt
 if companion and companion.state!="winded" and growl_wait<=0. and companion.position.distance_to(g.pos)<20.:
  for c in all:
   if (hunting(c) or menacing(c)) and c.position.distance_to(g.pos)<26.:
    growl_wait=25.
    companion.calls.call_out("growl")
    g.say(pet_name+" is growling at something out there.",3.5,"SUIT   /   MOTION")
    break

func hunting(c): return c.kind=="grimmaw" and not c.pet and c.state not in ["dead","leave","gone","eat","roam","warn"]

func spot(kind,near,far):
 for i in 300:
  var p=Vector3(rng.randf_range(near,far),0,0).rotated(Vector3.UP,rng.randf()*TAU)+g.pos
  if warded(p,kind,3.): continue
  if kind=="grimmaw" and g.strider.scares(p,55.): continue
  if g.world.margin(Vector2(p.x,p.z))<5. or not clear_at(p,1.2): continue
  if heater_near(g.world.ground(p.x,p.z),HEATER_RING+3.): continue
  if g.builder.pieces.any(func(b): return Vector2(b.pos.x-p.x,b.pos.z-p.z).length()<3.5): continue
  # Your pens are yours
  if life.trails.pen(p)!=null: continue
  return g.world.ground(p.x,p.z)
 return null
func spawn_herd():
 if life.field(g.pos).x>.35 or flats.amount(g.pos)>.45: return
 var center=spot("fleetling",17.,34.)
 # Nowhere wild within reach: look again soon
 herd_wait=5. if center==null else HERD_AGAIN
 if center==null: return
 for i in HERD:
  var p=center+Vector3(1.8,0,0).rotated(Vector3.UP,i*TAU/HERD)
  if clear_at(p,.6): spawn("fleetling",g.world.ground(p.x,p.z))
# Seconds after dusk. Drawn from the world seed and the day, so a reload meets the same night.
func night_plan(day_num):
 var r=RandomNumberGenerator.new()
 r.seed=g.world.layout.stream(88301+day_num)
 var plan=[r.randf_range(20.,100.),r.randf_range(230.,360.)]
 if day_num>=4: plan.append(r.randf_range(420.,510.))
 return plan
func spawn_roamer():
 var p=null
 for i in 12:
  p=spot("grimmaw",45.,ROAM_FAR)
  if p==null: return false
  # Never appear in plain view, or on top of another one
  var way=flat(p-g.pos)
  if (p.distance_to(g.pos)<100. and way.dot(g.aim)>.3) or all.any(func(o): return o.kind=="grimmaw" and not o.pet and o.state!="dead" and o.position.distance_to(p)<ELBOW_ROOM): p=null
  else: break
 if p==null: return false
 var c=spawn("grimmaw",p)
 c.roams=true
 c.state="roam"
 c.anchor=c.position
 pets.again(c)
 return true
func bearing(p):
 var d=p-g.pos
 return ["east","southeast","south","southwest","west","northwest","north","northeast"][posmod(roundi(atan2(d.z,d.x)/(PI*.25)),8)]
func spawn_hunter():
 var p=spot("grimmaw",20.,31.)
 if p==null: return false
 var c=spawn("grimmaw",p)
 c.state="stalk"
 # The one you have been feeding keeps coming until it has eaten tonight
 pets.again(c)
 if not met:
  met=true
  g.say("Large heat signature, circling. Survey guidance on Grimmaws is four words long. Do not approach. Do not feed.",8.)
 else: g.say("Grimmaw, "+bearing(p)+" of you. It is coming in.",4.,"SUIT   /   MOTION")
 c.calls.call_out("night")
 return true
func clear_wild(bodies=true):
 # A new day changes the Basin's animals over. The others come and go by themselves.
 var stays=func(c): return c.pet or (not bodies and (c.state=="dead" or region(c.kind)))
 for c in all:
  if not stays.call(c): c.queue_free()
 all=all.filter(stays)
 if bodies:
  g.carcass=null
  life.reset()
  flats.reset()

func wear(c,amount):
 c.wind-=amount
 if c.wind<=.01:
  c.wind=0.
  c.state="winded"
  c.t=WINDED
  if c.calls: c.calls.call_out("winded")
  if not c.pet: g.say(("Fleetling" if c.kind=="fleetling" else "Grimmaw")+" is winded. "+("Now." if c.kind=="fleetling" else ("Strike, or offer it some Fleetling meat." if g.food.pantry.haunch>0 else "Now.")),2.5,"SUIT   /   MOTION")
  return true
 return false

func run_fleetling(c,dt,night):
 c.t-=dt
 var d=c.position.distance_to(g.pos)
 if d>LOST+40.:
  c.state="gone"
  herd_wait=min(herd_wait,5.)
  return
 match c.state:
  "idle":
   var out=ward(c.position,c.kind)
   if night and d>14.: c.state="gone"
   elif d<9.: start_bolt(c)
   elif out!=Vector3.ZERO:
    var way=steer(c,out)
    turn(c,way,dt,3.)
    go(c,way,3.,dt)
   else:
    if d>20.: c.wind=min(100.,c.wind+dt*3.)
    if c.t<=0.:
     c.t=rng.randf_range(2.,5.)
     c.goal=Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU) if rng.randf()<.55 else Vector3.ZERO
    if c.goal!=Vector3.ZERO and warded(c.position+c.goal*3.,c.kind): c.goal=-c.goal
    if c.goal!=Vector3.ZERO:
     var way=steer(c,c.goal)
     turn(c,way,dt,3.)
     go(c,way,1.1,dt)
  "bolt":
   var way=steer(c,c.goal,3.4)
   turn(c,way,dt,10.)
   go(c,way,9.,dt)
   if c.t<=0.:
    if not wear(c,BOLT):
     c.state="idle"
     c.t=1.
     c.goal=Vector3.ZERO
  "winded":
   if c.t<=0.:
    c.wind=BOLT*2.
    c.state="idle"
func start_bolt(c):
 c.state="bolt"
 c.t=2.
 # One calls and they all go
 if alarm_wait<=0.:
  alarm_wait=2.5
  c.calls.call_out("alarm")
 var away=flat(c.position-g.pos)
 var best=-99.
 for i in 16:
  var d=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/16.)
  var end=c.position+d*14.
  var score=d.dot(away)*2.-max(0.,4.-g.world.margin(Vector2(end.x,end.z)))*.3
  if not open_way(c.position,d,3.): score-=2.
  if warded(end,c.kind): score-=1.5
  if score>best:
   best=score
   c.goal=d

func prey(c):
 if companion and not companion.stays and companion.state!="winded" and companion.position.distance_to(c.position)<5. and not barred(c.position,companion.position): return companion
 return null
func run_grimmaw(c,dt,night):
 c.t-=dt
 c.foe=prey(c)
 var at=c.foe.position if c.foe else g.pos
 var to=at-c.position
 to.y=0.
 var d=to.length()
 if c.position.distance_to(g.pos)>(ROAM_LOST if c.roams else LOST):
  c.state="gone"
  return
 if c.roams and night:
  c.roams=false
  if c.state in ["roam","warn"]:
   c.state="leave"
   c.t=12.
 if not night and not c.roams and c.state not in ["leave","eat"]:
  c.state="leave"
  c.t=9.
 # Nothing hunts under the Strider's feet
 if c.state not in ["winded","stagger","eat","leave"] and g.strider.scares(c.position):
  if c.state!="roam": c.state="roam" if c.roams else "stalk"
  c.anchor=c.position
  var from=flat(c.position-g.strider.p)
  var run=steer(c,from if from!=Vector3.ZERO else Vector3.BACK)
  turn(c,run,dt)
  go(c,run,6.5,dt)
  return
 if c.state in ["roam","warn"]: return roam(c,dt,c.position.distance_to(g.pos))
 # You went under its feet. It stops short and waits to see if you come back out
 if c.state=="stalk" and g.strider.scares(at) and g.strider.scares(c.position,g.strider.SHY+3.):
  if not give_up(c,dt): turn(c,flat(to),dt)
  return
 # A roamer defends its patch; it doesn't chase you home
 if c.roams and c.state in ["stalk","circle"] and (d>LOSE_INTEREST or safe_ground(at)):
  settle_down(c)
  return
 # Settlement ground: it turns back at the line, paces there, and in the end goes elsewhere
 if c.state not in ["winded","stagger","eat","leave"]:
  var out=ward(c.position,c.kind)
  if out!=Vector3.ZERO:
   if c.state in ["crouch","lunge","circle","recover"]: c.state="stalk"
   if give_up(c,dt): return
   var way=steer(c,out)
   turn(c,way,dt)
   go(c,way,6.5,dt)
   return
  out=ward(c.position,c.kind,4.)
  if out!=Vector3.ZERO and c.state!="lunge" and warded(at,c.kind):
   c.state="stalk"
   if give_up(c,dt): return
   var along=out.rotated(Vector3.UP,1.45*c.side)
   if not open_way(c.position,along,2.):
    c.side*=-1.
    along=out
   turn(c,along,dt,4.)
   go(c,along,2.6,dt)
   return
 # Light and heat keep wild ones back, even mid-hunt
 var fire=heater_near(c.position,HEATER_RING+.6)
 if fire and c.state not in ["winded","stagger","eat"]:
  if c.state in ["crouch","lunge"]: c.state="stalk"
  var out=flat(c.position-fire.pos)
  if out==Vector3.ZERO: out=Vector3.BACK
  turn(c,out,dt)
  go(c,out,6.5,dt)
  return
 if c.state in ["scent","feast"]:
  # It came for the meat, but it will settle for you if you stay close
  if d<9.: c.state="stalk"
  elif not is_instance_valid(c.lure) or c.lure.state!="dead" or (c.state=="scent" and c.t<=0.): c.state="stalk"
  elif c.state=="scent":
   var food_way=c.lure.position-c.position
   food_way.y=0.
   if food_way.length()<1.7:
    c.state="feast"
    c.t=8.
   else:
    var way=track(c,c.lure.position,dt)
    turn(c,way,dt)
    go(c,way,5.5,dt)
  elif c.t<=0.:
   c.lure.state="gone"
   c.state="leave"
   c.t=12.
  return
 match c.state:
  "stalk":
   if heater_near(at,HEATER_RING):
    c.state="prowl"
    return
   if d>20.: c.wind=min(100.,c.wind+dt*5.)
   # Close, but with a wall between you, it still has to come round
   var way=track(c,at,dt) if d>7. or not can_reach(c,at) or barred(c.position,at) else Vector3.ZERO
   if way!=Vector3.ZERO or d>7.:
    turn(c,way,dt)
    go(c,way,CHASE if fleeing(c,to) else 6.5 if d>12. else 5.2,dt)
   elif fleeing(c,to):
    turn(c,flat(to),dt)
    go(c,steer(c,flat(to)),CHASE,dt)
    if d<POUNCE_FROM:
     c.state="crouch"
     c.t=POUNCE
     c.bored=0.
     c.calls.call_out("crouch")
   else:
    c.state="circle"
    c.t=rng.randf_range(1.1,2.2)
  "prowl":
   var hearth=heater_near(at,HEATER_RING)
   if not hearth: c.state="stalk"
   elif not give_up(c,dt): prowl(c,hearth.pos,at,dt)
  "circle":
   if heater_near(at,HEATER_RING):
    c.state="prowl"
    return
   # With your fence between you it stands off a little, or it would catch on every post
   var lean=1.95 if barred(c.position,at) else 1.35
   var round_way=flat(to).rotated(Vector3.UP,lean*c.side)
   if circles(c,round_way,2.,at): go(c,round_way,3.4,dt)
   # The other way round only if there is some way to go, or it would shuffle on the spot
   elif circles(c,flat(to).rotated(Vector3.UP,-lean*c.side),3.6,at): c.side*=-1.
   turn(c,flat(to),dt)
   if d>10.: c.state="stalk"
   elif c.t<=0.:
    if can_reach(c,at): 
     c.state="crouch"
     c.t=CROUCH
     c.bored=0.
     c.calls.call_out("crouch")
     if not c.foe and not g.combat.taught:
      g.combat.taught=true
      g.say("It’s winding up to lunge. "+g.bindings.combat_hint(),7.)
    else: c.state="stalk"
  "crouch":
   turn(c,flat(to),dt)
   # Still running: it keeps pace while it gathers itself
   if d>2.2 and c.t<=POUNCE and fleeing(c,to): go(c,steer(c,flat(to)),8.,dt)
   if c.t<=0.:
    c.state="lunge"
    c.calls.call_out("lunge")
    c.t=.55
    c.struck=false
    c.goal=flat(to+life.drifting*.28 if not c.foe and life.drifting.length()>5. else to)
  "lunge":
   # Into your fence, not through it
   if barred(c.position,c.position+c.goal*(BODY.grimmaw+14.*dt+.05)): c.t=0.
   else: go(c,c.goal,14.,dt)
   if not c.struck and d<1.55 and abs(at.y-c.position.y)<1.3 and can_reach(c,at):
    c.struck=true
    c.t=min(c.t,.08)
    if c.foe:
     wear(c.foe,LUNGE)
     sound("thud",c.position)
    else:
     var day_was=int(g.elapsed/Clock.DAY)
     var met_with=g.combat.take(BITE,c.position)
     if met_with=="dodged": c.struck=false
     elif met_with=="parried":
      c.push=flat(c.position-g.pos)*8.
      if not wear(c,PARRIED):
       c.state="stagger"
       c.t=1.7+g.combat.dazzle()
      return
     if int(g.elapsed/Clock.DAY)!=day_was: return # the player went down and the night was cleared
   if c.t<=0.:
    if not wear(c,LUNGE if c.struck else MISS):
     c.state="recover"
     c.t=1.4 if c.struck else 1.9
  "recover":
   turn(c,flat(to),dt,3.)
   var off=steer(c,-flat(to))
   if d<3.2 and open_way(c.position,off,.9): go(c,off,3.,dt)
   if c.t<=0.: c.state="stalk"
  "stagger":
   if c.t<=0.: c.state="stalk"
  "winded":
   if c.t<=0.:
    c.wind=60.
    c.state="stalk"
  "eat":
   if c.t<=0.:
    c.state="leave"
    c.t=12.
  "leave":
   var out=ward(c.position,c.kind,6.)
   var way=steer(c,out if out!=Vector3.ZERO else flat(c.position-g.pos))
   turn(c,way,dt)
   go(c,way,6.5,dt)
   if c.t<=0. or (d>24. and c.t<9.):
    if c.roams and not night: settle_down(c)
    else: c.state="gone"
# You are running, and not at it
func fleeing(c,to): return not c.foe and life.drifting.length()>3.6 and flat(life.drifting).dot(flat(to))>-.2
func safe_ground(p): return warded(p,"grimmaw") or heater_near(p,HEATER_RING)!=null
func settle_down(c):
 c.state="roam"
 c.anchor=c.position
 c.bored=0.
 c.t=0.
func roam(c,dt,d):
 var to=g.pos-c.position
 to.y=0.
 c.wind=min(100.,c.wind+dt*5.)
 if c.state=="warn":
  turn(c,flat(to),dt)
  if d>WARN+4. or safe_ground(g.pos): settle_down(c)
  elif c.t<=0. or d<5.5: c.state="stalk"
  return
 if d<WARN and not safe_ground(g.pos) and can_reach(c,g.pos):
  c.state="warn"
  c.t=3.5
  c.calls.call_out("growl")
  g.say("Grimmaw, "+bearing(c.position)+". It has seen you. Back away, or be ready.",3.5,"SUIT   /   MOTION")
  return
 if c.t<=0.:
  c.t=rng.randf_range(3.,8.)
  c.goal=Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU) if rng.randf()<.7 else Vector3.ZERO
  if c.position.distance_to(c.anchor)>25.: c.goal=flat(c.anchor-c.position)
 var out=ward(c.position,c.kind,4.)
 if out!=Vector3.ZERO:
  c.goal=out
  c.anchor=c.position+out*20.
 if c.goal!=Vector3.ZERO:
  var way=steer(c,c.goal)
  turn(c,way,dt,3.)
  go(c,way,1.8,dt)
# Round and round just past the heat. When it finds a gap it can see you through, it stops and looks.
func prowl(c,hearth,at,dt):
 c.growl-=dt
 c.stare-=dt
 if c.growl<=0.:
  c.growl=rng.randf_range(9.,15.)
  c.calls.call_out("growl")
 var out=c.position-hearth
 out.y=0.
 var r=out.length()
 out=flat(out)
 if c.stare>0.:
  turn(c,flat(at-c.position),dt)
  return
 if c.stare<-8. and r<PROWL_RING+4. and ray(c.position+Vector3.UP*1.25,at+Vector3.UP*1.6,2).is_empty():
  c.stare=4.5
  return
 # On to the next open spot round the ring, past whatever stands in it
 var spot=hearth
 for k in 5:
  spot=hearth+out.rotated(Vector3.UP,(.5+.25*k)*c.side)*PROWL_RING
  if clear_at(spot,girth(c)+.15): break
 var way=track(c,spot,dt)
 turn(c,way,dt,5.)
 go(c,way,4.5 if r>PROWL_RING+3. else 2.4,dt)
# Room to go round you that way, still in sight of you and not under the Strider
func circles(c,d,reach,at): return open_way(c.position,d,reach) and not g.strider.scares(c.position+d*reach) and ray(c.position+d*1.2+Vector3.UP*.9,at+Vector3.UP*.9,2).is_empty()
func give_up(c,dt):
 c.bored+=dt
 if c.bored<PATIENCE: return false
 c.state="leave"
 c.t=12.
 return true
func can_reach(c,at):
 return ray(c.position+Vector3.UP*.9,at+Vector3.UP*.9,2).is_empty()

# ---- the body ----

func rot(c,dt):
 c.life-=dt
 if c.cuts>0 or c.work>0.: c.opened+=dt
 if c.life<=0.: c.state="gone"
func center(c): return c.position+Vector3.UP*.35
func carcass_near():
 var best=null
 var score=-9.
 for c in all:
  if c.state!="dead" or c.cuts>=2 or lofted(c)>.6: continue
  # Skin a long one from wherever you are standing beside it
  var to=(nearest(c,g.pos) if c.kind=="sicklefin" else c.position)-g.pos
  to.y=0.
  var d=to.length()
  var facing=g.aim.dot(to.normalized())
  if d>(3.4 if c.kind in ["ambermaw","hushcap"] else 2.5) or (facing<.45 and d>1.) or abs(c.position.y-g.pos.y)>1.5: continue
  if facing-d*.3>score:
   score=facing-d*.3
   best=c
 return best
func carcass_prompt(c):
 if c.cuts==0 and c.kind=="shardback": return "HOLD E    Take the shell"
 if region(c.kind): return region(c.kind).prompt(c)
 return "HOLD E    "+("Skin the " if c.cuts==0 else "Butcher the ")+c.kind.capitalize()
# Hold E to work. Finished cuts stay finished, and so does a half-made one.
func cut(dt,holding):
 var c=g.carcass
 working=false
 if not holding or g.building or not is_instance_valid(c) or c.state!="dead" or c.cuts>=2: return false
 working=true
 c.life=max(c.life,20.)
 c.work+=dt*(1.5 if g.has_gear("cutter_mk2") else 1.)/CUT_TIME[c.kind]
 if c.work<1.: return true
 c.work=0.
 c.cuts+=1
 dress(c)
 if region(c.kind): region(c.kind).reward(c)
 elif c.cuts==1 and c.kind=="shardback":
  g.inventory.give("shell_plate",2)
  g.say("Shell plate +2",3.,"SUIT   /   PACK")
 elif c.cuts==1:
  var hide=1 if c.ragged else (2 if c.kind=="fleetling" else 3)
  g.bag[5]+=hide
  if not skinned_one:
   skinned_one=true
   g.say("You are removing its outside. You intend to wear it. I have stopped updating the file and started a new one.",8.)
  else: g.say("Hide +%d"%hide+("    /    Torn up by sling stones" if c.ragged else ""),3.,"SUIT   /   PACK")
 else:
  c.life=60.
  var meat=1 if c.kind=="shardback" else 2
  g.say(g.food.butchered(c.kind,meat),3.,"SUIT   /   PACK")
 g.save_game()
 return true
func dress(c):
 var w=g.world
 if c.kind=="hushcap":
  # No bones in it. The cap comes off, then what is left is cut wood
  if c.cuts==1: c.beast.skinned()
  else: c.beast.gutted()
  return
 if c.cuts==1:
  # Without its shell it lies lower
  if c.kind=="shardback": c.rig.position.y-=.05
  var n=0
  for o in c.rig.find_children("*","MeshInstance3D",true,false):
   if c.head.is_ancestor_of(o): continue
   if c.beast:
    c.beast.skinned()
    break
   o.material_override=w.paint("c4695f" if n%3 else "e0a597")
   n+=1
 elif c.cuts==2:
  c.rig.visible=false
  var big={"grimmaw":1.3,"shardback":.72,"lanternback":1.7,"cinderling":.62,"ambermaw":2.1,"drape":.5,"sicklefin":2.4,"weatherjack":.4,"saltbill":1.5,"glarewing":1.1}.get(c.kind,1.)
  var b=Node3D.new()
  c.add_child(b)
  b.scale=Vector3.ONE*big
  if region(c.kind)==flats:
   # On the side of a dune they lie along it
   var lean=flats.lean(c,1.)
   b.basis=Basis.from_euler(Vector3(-atan(lean.y),0,atan(lean.x))).scaled(Vector3.ONE*big)
  w.rod(b,Vector3(0,.1,-.5),Vector3(0,.1,.55),.035,"ece3cb")
  for i in 5:
   for s in [-1,1]:
    var z=-.36+i*.16
    w.rod(b,Vector3(0,.12,z),Vector3(s*.2,.3,z),.018,"ece3cb")
    w.rod(b,Vector3(s*.2,.3,z),Vector3(s*.1,.44,z),.016,"d8cdb2")
  w.orb(b,Vector3(.06,.13,-.72),Vector3(.2,.2,.3),"ece3cb")
  w.box(b,Vector3(.06,.06,-.86),Vector3(.12,.06,.18),"d8cdb2")
  w.rod(b,Vector3(.3,.05,.3),Vector3(.62,.05,.52),.025,"d8cdb2")
  w.rod(b,Vector3(-.28,.05,.1),Vector3(-.6,.05,-.08),.025,"ece3cb")
# After dark an opened carcass carries on the wind and brings one more hunter
func draw_scavenger():
 for c in all:
  if c.state!="dead" or c.drew or c.opened<SCENT or warded(c.position,"grimmaw"): continue
  c.drew=true
  if all.filter(hunting).size()>=2: return
  var p=spot("grimmaw",18.,30.)
  if p==null: return
  var w=spawn("grimmaw",p)
  w.state="scent"
  w.t=40.
  w.lure=c
  w.calls.call_out("growl")
  g.say("Large heat signature, coming straight in. It smelled what you opened.",5.)
  return

# ---- the one that stays ----

func name_key(event):
 if not event is InputEventKey or not event.pressed: return
 if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
  if event.echo: return
  finish_name()
 elif event.keycode==KEY_BACKSPACE: naming=naming.left(-1)
 elif event.unicode>=32 and event.unicode!=127 and naming.length()<14: naming+=char(event.unicode)
func finish_name():
 g.resume_play()
 pets.named(naming.strip_edges())
 g.save_game()

# ---- what the player can do to them ----

func aimed(reach,wide=.78):
 var best=null
 var score=wide
 var look=-g.cam.global_basis.z
 for c in all:
  if c.state in ["dead","gone"] or (c.kind=="drape" and life.drape.untouchable(c)): continue
  var to=nearest(c,g.pos)+Vector3.UP*(MIDDLE[c.kind][0]+lofted(c))-g.cam.global_position+g.position
  # Tall enough to hit anywhere from the knees up
  if c.kind=="hushcap": to=life.hush.closest(c,look)
  if to.length()>reach+.5: continue
  var s=look.dot(to.normalized())
  # Up close, facing it is enough; nobody should have to stare at its feet
  if to.length()<2.6 and look.y>-.95:
   var facing=g.aim.dot(flat(to)) if flat(to)!=Vector3.ZERO else 1.
   # Your own are always underfoot, so one has to be right in front of you before it gets in the way of your hands
   if not c.pet or facing>.93: s=max(s,facing)
  if s>score and can_reach(c,g.pos):
   score=s
   best=c
 return best
# The part of it closest to you, along the ground. Up to the shoulders of something this long is close enough.
func nearest(c,from):
 if c.kind=="sicklefin": return flats.fin.nearest(c,from)
 if c.kind!="ambermaw": return c.position
 return Geometry3D.get_closest_point_to_segment(from,c.position+c.dir*LONG.ambermaw[0],c.position-c.dir*LONG.ambermaw[1])
# How far off the ground it is, for the two that leave it
func lofted(c): return maxf(0.,c.high-c.position.y) if c.kind in ["drape","glarewing"] else 0.
func in_reach(reach,wide=.78):
 var c=aimed(reach,wide)
 return null if c and c.pet else c
func on_path(a,b):
 for c in all:
  if c.pet or c.state in ["dead","gone"] or (c.kind=="drape" and life.drape.untouchable(c)): continue
  var mid=c.position+Vector3.UP*(MIDDLE[c.kind][1]+(c.rig.position.y if c.kind in ["cinderling","drape"] else 0.))
  if c.kind=="hushcap":
   if life.hush.met(c,a,b): return c
   continue
  if c.kind in ["sicklefin","saltbill","glarewing"]:
   if flats.keepers[c.kind].met(c,a,b): return c
   continue
  if LONG.has(c.kind):
   var long=LONG[c.kind]
   var near=Geometry3D.get_closest_points_between_segments(a,b,mid+c.dir*long[0],mid-c.dir*long[1])
   if near[0].distance_to(near[1])<long[2]: return c
   # Its neck and head reach out a long way past that
   if c.kind=="lanternback" and c.beast.solid().slice(1,4).any(func(p):
    var q=Geometry3D.get_closest_points_between_segments(a,b,p[0],p[1])
    return q[0].distance_to(q[1])<p[2]+.04): return c
   continue
  if Geometry3D.get_closest_point_to_segment(mid,a,b).distance_to(mid)<{"shardback":.5,"cinderling":.48,"drape":1.05,"weatherjack":.3}.get(c.kind,.72): return c
 return null

func hurt(c,amount,by=""):
 if c.pet or c.state in ["dead","gone"]: return
 if c.state in ["winded","stagger"]: amount*=2.
 # Slate turns half of anything, unless it is lying on it
 var plated=c.kind=="shardback" and c.state!="stagger"
 if plated:
  amount*=.5
  c.calls.call_out("clink")
 elif c.kind=="ambermaw": amount=life.maw.soak(c,amount,by)
 elif c.kind=="hushcap": amount=life.hush.soak(c,amount,by)
 elif c.kind in ["sicklefin","glarewing"]: amount=flats.keepers[c.kind].soak(c,amount,by)
 c.hp-=amount
 if by=="sling": c.stoned+=amount
 c.knock=1.
 if by=="": sound("thud",c.position)
 else: g.combat.impact(by,Vector3(c.position.x,c.high,c.position.z) if lofted(c)>1. else c.position+Vector3.UP)
 if by!="":
  # It feels every hit, but only a parry or its own exhaustion stops a lunge
  c.hold=.07 if by=="spear" else .03
  if c.state!="roll": c.push=flat(c.position-g.pos)*(4.6 if by=="spear" else 2.6)*(.4 if c.kind=="shardback" else region(c.kind).LIGHT[c.kind] if region(c.kind) else 1.)
 if c.hp<=0.:
  kill(c)
  if by!="": g.combat.felt(c,by)
  return
 # Through whole resin it hardly notices
 if c.calls and amount>0. and not (c.kind=="ambermaw" and c.wind>0.): c.calls.call_out("hurt")
 if by!="": g.combat.felt(c,by)
 if c.kind=="shardback": shards.struck(c)
 elif region(c.kind): region(c.kind).struck(c)
 if c.kind=="fleetling" and c.state=="idle": start_bolt(c)
 elif c.kind=="grimmaw" and c.state in ["eat","scent","feast","roam","warn"]: c.state="stalk"
 # No free shots from inside the line
 if c.kind=="grimmaw" and c.state!="winded" and warded(g.pos,c.kind):
  c.state="leave"
  c.t=12.
func kill(c):
 if c.roams: vacant.append(VACANT)
 c.state="dead"
 c.ragged=c.kind!="shardback" and c.stoned>=c.max_hp*.5
 if c.kind=="shardback": shards.killed+=1
 c.collision_layer=0
 if c.calls: c.calls.call_out("death")
 else: sound("yelp",c.position)
 if region(c.kind):
  region(c.kind).died(c)
  if pets.lost(c): g.save_game()
  return
 if pets.lost(c):
  g.save_game()
  return
 g.say(c.kind.capitalize()+" down. Hold E to "+("take its shell." if c.kind=="shardback" else "skin it."),4.,"SUIT   /   MOTION")
 g.save_game()

func prompt(c):
 if c.kind=="hushcap": return life.hush.prompt_live(c)
 return pets.prompt(c)
func interact(c):
 if c.kind=="hushcap": return life.hush.reached(c)
 return pets.interact(c)

# Tip the body onto its side, keeping it centered where it stood
func fall(c,amount):
 if c.kind=="ambermaw":
  life.maw.slump(c,amount)
  return
 if c.kind=="hushcap":
  life.hush.slump(c,amount)
  return
 if c.kind=="drape":
  life.drape.slump(c,amount)
  return
 if c.kind in ["sicklefin","saltbill","glarewing"]:
  flats.keepers[c.kind].slump(c,amount)
  return
 var a=move_toward(c.rig.rotation.z,1.45,amount)
 var h={"grimmaw":.9,"shardback":.36,"lanternback":1.95,"cinderling":.42,"weatherjack":.23}.get(c.kind,1.05)
 var half={"grimmaw":.43,"shardback":.27,"lanternback":.37,"cinderling":.15,"weatherjack":.06}.get(c.kind,.17)
 c.rig.rotation=Vector3(0,0,a)
 c.rig.position=Vector3(h*sin(a),(half-h*cos(1.45))*a/1.45,0)
 c.head.rotation.x=lerpf(c.head.rotation.x,-.5,.15)
 for i in c.legs.size(): c.legs[i].rotation.x=lerpf(c.legs[i].rotation.x,.25 if i%2 else -.2,.15)
 for e in c.eyes: e.visible=false
func animate(c,dt):
 c.knock=max(0.,c.knock-dt*4.)
 if c.state=="dead":
  fall(c,dt*5.)
  if c.beast and (c.cuts<2 or c.kind=="hushcap"): c.beast.follow(c,dt,.35)
  return
 if c.kind=="shardback":
  shards.animate(c,dt)
  return
 if region(c.kind):
  region(c.kind).animate(c,dt)
  return
 var swing=sin(c.stride)*clampf(c.pace/5.,0.,1.)*(.75 if c.kind=="fleetling" else .6)
 for i in c.legs.size(): c.legs[i].rotation.x=swing*(1. if i in [0,3] else -1.)
 var low=0.
 var nose=0.
 if c.state in ["winded","stagger"]:
  low=-.24
  nose=-.35+sin(g.world.world_time*9.)*.08
 elif c.state=="crouch":
  # Rear back, then drop flat just before it comes
  low=.1 if c.t>FLARE else -.3
  nose=.4 if c.t>FLARE else -.1
 elif c.state=="sleep":
  low=-.54 if c.beast else -.42
  if c.beast: nose=-.35
 elif c.state=="eat": nose=-.6+sin(g.world.world_time*11.)*.12
 elif c.state=="idle" and c.kind=="fleetling" and c.goal==Vector3.ZERO: nose=-.9
 c.rig.position.y=lerpf(c.rig.position.y,low,min(1.,dt*8.))
 c.rig.position.x=sin(c.knock*22.)*.13*c.knock
 c.rig.rotation.z=sin(c.knock*15.)*.16*c.knock
 c.rig.rotation.x=lerpf(c.rig.rotation.x,.16 if c.state=="lunge" else ((.3 if c.t>FLARE else -.2) if c.state=="crouch" else 0.),min(1.,dt*10.))
 c.head.rotation.x=lerpf(c.head.rotation.x,nose,min(1.,dt*7.))
 var flare=c.kind=="grimmaw" and not c.pet and (c.state=="lunge" or (c.state=="crouch" and c.t<=FLARE))
 if flare!=c.flared:
  c.flared=flare
  for e in c.eyes: e.material_override=g.world.paint("ff1808" if flare else GLOW,3.2 if flare else 1.25)
 var bright=2.8 if flare else 1.9 if c.state in ["crouch","prowl","warn"] else (.35 if c.state in ["winded","stagger","sleep"] else 1.)
 for e in c.eyes: e.scale=Vector3.ONE*(.075*(1.+(bright-1.)*.14) if c.beast else .06*bright)
 if c.state in ["winded","stagger","sleep"] or (c.state=="crouch" and c.t<=FLARE):
  for i in c.legs.size(): c.legs[i].rotation.x=(-.55 if i in [0,2] else .55)*(1.4 if c.state=="sleep" else 1.)
 if c.has_meta("tail"):
  var happy=max(0.,c.get_meta("happy",0.)-dt)
  c.set_meta("happy",happy)
  c.get_meta("tail").rotation.y=sin(g.world.world_time*(17. if happy>0. else 5.))*((.9 if happy>0. else .35) if c.pet else .08)

 if c.beast:
  for e in c.eyes: e.visible=c.state!="sleep"
  var open={"lunge":.75,"warn":.4,"winded":.38,"stagger":.5,"crouch":.55 if c.t<=FLARE else .15}.get(c.state,.03)
  if c.state=="eat": open=.2+.2*sin(g.world.world_time*11.)
  if c.state in ["winded","stagger"]: open+=.06*sin(g.world.world_time*9.)
  c.beast.follow(c,dt,open)

# ---- saving ----

func serialize():
 var bodies=[]
 for c in all:
  if c.state=="dead": bodies.append({"kind":c.kind,"x":snappedf(c.position.x,.01),"z":snappedf(c.position.z,.01),"turn":snappedf(c.rotation.y,.01),"cuts":c.cuts,"ragged":c.ragged,"drew":c.drew,"life":snappedf(c.life,.1)})
  if c.state=="dead" and c.plump: bodies[-1].plump=true
 return {"feeds":feeds,"last_fed":last_fed,"night":night_day,"arrived":maxi(0,arrived-all.filter(hunting).size()),"name":pet_name,"bonded":companion!=null,"howled":howled,"met":met,"skinned":skinned_one,"scraps":scraps_seen,"pets":pets.serialize(),"shards":shards.serialize(),"capwood":life.serialize(),"flats":flats.serialize(),"bodies":bodies}
func deserialize(d):
 distant_call.stop()
 for c in all: c.queue_free()
 all=[]
 companion=null
 g.carcass=null
 skinned_one=false
 scraps_seen=false
 herd_day=-1
 night_day=-1
 arrived=0
 herd_wait=0.
 spawn_wait=0.
 roam_wait=0.
 vacant.clear()
 feeds=0
 last_fed=-1
 pet_name=""
 pets.deserialize(null,false)
 howled=false
 met=false
 shards.deserialize(d.get("shards") if d is Dictionary else null)
 life.deserialize(d.get("capwood") if d is Dictionary else null)
 flats.deserialize(d.get("flats") if d is Dictionary else null)
 if not d is Dictionary: return
 feeds=int(d.get("feeds",0))
 last_fed=int(d.get("last_fed",-1))
 night_day=int(d.get("night",-1))
 arrived=int(d.get("arrived",0))
 pet_name=str(d.get("name",""))
 howled=bool(d.get("howled",false))
 met=bool(d.get("met",false))
 skinned_one=bool(d.get("skinned",false))
 scraps_seen=bool(d.get("scraps",false))
 var bodies=d.get("bodies",[])
 for b in bodies if bodies is Array else []:
  if not b is Dictionary or not b.get("kind") in ["fleetling","grimmaw","shardback"]+Life.KINDS+Flats.KINDS or not g.records.numbers([b.get("x"),b.get("z"),b.get("turn"),b.get("cuts"),b.get("life")]): continue
  var c=spawn(b.kind,g.world.ground(b.x,b.z))
  c.state="dead"
  c.collision_layer=0
  c.rotation.y=b.turn
  c.dir=Vector3(-sin(b.turn),0,-cos(b.turn))
  c.ragged=bool(b.get("ragged",false))
  c.drew=bool(b.get("drew",false))
  c.plump=b.get("plump",false)==true
  c.life=float(b.life)
  fall(c,9.)
  if c.kind in ["sicklefin","saltbill","glarewing"]: c.beast.settle_down()
  for i in clampi(int(b.cuts),0,2):
   c.cuts+=1
   dress(c)
 pets.deserialize(d.get("pets"),pets.yes(d.get("bonded")))
