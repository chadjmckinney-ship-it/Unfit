extends "res://test_creatures.gd"
# Every rule the Sicklefin and the Weatherjack live by, played in the real Copper Dunes. Run from landing.gd verify().
var b
var land
var fin
var jack
var life
# An open strip of deep sand: one end of it, and the way it runs
var at
var way
var frames_=0

func gap(c): return Vector2(c.position.x-g.pos.x,c.position.z-g.pos.z).length()
func along(m,side=0.):
 var q=at+way*m+way.cross(Vector3.UP)*side
 return land.ground(q)
func stand(p,face=null):
 place(land.ground(p),face)
 g.combat.shove=Vector3.ZERO
func full():
 g.food.active=[{"id":"breakwater_roast","left":1800.}]
 g.combat.health=g.combat.max_health()
func ready():
 b.clear_wild()
 hush()
 fin.wait=INF
 jack.wait=INF
 land.bill.wait=INF
 land.wing.wait=INF
 land.breath=0.
 land.cleared.clear()
 g.stormback.calm()
 life.drifting=Vector3.ZERO
 var f=g.combat
 full()
 f.blocking=false
 f.lowered=9.
 f.guard_age=99.
 f.was_blocking=false
 f.dodging=0.
 f.dodge_wait=0.
 f.held=1
 f.taught=true
 g.stamina=75.
 land.flats().weather.storm=0.
 stand(along(0.),along(5.))
 life.stood=g.pos
func act(secs,each=null,clock=300.):
 for i in int(secs/DT):
  if each!=null: each.call()
  step(clock)
  g.combat.tick(DT)
func until(test,secs=12.,each=null,clock=300.):
 for i in int(secs/DT):
  if test.call(): return i*DT
  if each!=null: each.call()
  step(clock)
  g.combat.tick(DT)
 return -1.
# Moving, the way feet do it
func going(d,speed): stand(g.pos+d*speed*DT,g.pos+way*5.)

func enter(p):
 g.set_player_pos(g.world.ground(p.x,p.y))
 for i in 900:
  if g.world.wilds.pending.is_empty(): break
  await g.get_tree().process_frame
 await beat(3)
# Dunes with nothing on them for a good way, and how salty they are allowed to be
func strip(p,long=22.):
 for i in 5000:
  var q=p+Vector2.from_angle(i*2.4)*sqrt(i)*1.6
  var c=land.ground(Vector3(q.x,0,q.y))
  if not land.sand(c) or not b.clear_at(c,1.4) or not land.allowed(c,"sicklefin"): continue
  for k in 8:
   var d=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/8.)
   var good=true
   for m in range(-6,int(long)+1,2):
    for side in [-3.,0.,3.]:
     var r=c+d*m+d.cross(Vector3.UP)*side
     if not b.clear_at(r,1.) or not land.sand(r) or absf(land.height(r.x,r.z)-land.height(r.x+d.x,r.z+d.z))>.4: good=false
    if not good: break
   if good:
    at=c
    way=d
    return true
 return false
func dunes():
 var pod=g.world.wilds.distress.pods[2].p
 for i in 1500:
  var p=pod+Vector2.from_angle(i*2.399)*sqrt(float(i))*16.
  if p.distance_to(pod)<130. or p.distance_to(g.world.wilds.distress.dens[2].p)<180.: continue
  var good=true
  for o in [Vector2.ZERO,Vector2(60,0),Vector2(-60,0),Vector2(0,60),Vector2(0,-60)]:
   if land.amount(Vector3(p.x+o.x,0,p.y+o.y))<.95 or land.flats().pan(p+o)>.3: good=false
  if good: return p
 return null
func put(p,face,state="lurk"):
 var c=land.spawn("sicklefin",p)
 fin.face(c,face)
 c.beast.settle_down()
 c.state=state
 return c

func run(game,_home=null):
 g=game
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var level=g.difficulty
 g.difficulty="Normal"
 assert(g.save_game())
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.world.Layout.VERSION,true)
 g.mode="play"
 g.rescue.restore({"stage":2,"home":[-7,0,-3]})
 b=g.creatures
 land=b.flats
 fin=land.fin
 jack=land.jack
 life=b.life
 g.gear.spear=true
 g.gear.sling=true
 g.elapsed=g.Clock.DAY*5.
 hush()
 var p=dunes()
 assert(p!=null,"No Copper Dunes in this world")
 await enter(p)
 assert(strip(p),"No open sand in the dunes")
 print("dunes ",p," strip ",at," ",way)
 stand(at)
 await beat(2)
 land.look=0.
 land.sense(DT)
 var only=""
 for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): only=a.substr(7)
 if only!="": for part in only.split(","): await call(part)
 elif "--dunes-trial" in OS.get_cmdline_user_args(): await trial()
 else:
  await arrivals()
  senses()
  await lunges()
  await aground()
  await swims()
  solid()
  loot()
  saves()
  bands()
  fed()
  yours()
  quiet()
  print("PASS Dunes: Sicklefins under the sand, what wakes one, the lunge, block, parry, dodge, salt and stone, diving, its body, cutting, saves; Weatherjacks that run, look, eat, stay and warn")
 b.clear_wild()
 g.stamina=75.
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 g.difficulty=level
# Somebody who knows the fight: steps aside when the sail shivers, and hits it while it is down
func trial():
 for kit in [["seared","ribs"],["cinder_steak","spore_ribs"]]:
  ready()
  g.food.active=kit.map(func(id): return {"id":id,"left":1800.})
  g.combat.health=g.combat.max_health()
  var c=put(along(9.),-way)
  var was=""
  var side=1.
  var hits=0
  for i in int(70./DT):
   var secs=i*DT
   if g.combat.strike<0. and c.state=="gone": break
   var to=c.position-g.pos
   to.y=0.
   if c.state in ["lurk","swim"] : going(way.cross(Vector3.UP)*side,3. if secs>.5 else 0.)
   elif c.state=="shiver": stand(g.pos,c.position)
   elif c.state=="lunge" and c.since<.12: g.combat.dodge(to.normalized().cross(Vector3.UP))
   elif c.state in ["winded","stagger","recover","surface"]:
    var near=fin.nearest(c,g.pos)
    var gapto=Vector2(near.x-g.pos.x,near.z-g.pos.z).length()
    if gapto>1.6: stand(g.pos+(near-g.pos).normalized()*7.*DT,near)
    else: look(near)
    if gapto<2.2 and g.combat.strike<0.:
     var hp=c.hp
     g.stamina=75.
     if jab(): hits+=1
   if g.combat.dodging>0.: stand(g.pos+g.combat.dodge_dir*11.*DT,c.position)
   step(300.)
   g.combat.tick(DT)
   if c.state!=was:
    print("%5.2f %-8s d %.1f hp %.0f you %.0f hits %d"%[secs,c.state,gap(c),c.hp,g.combat.health,hits])
    was=c.state
    if was in ["gone","dead"] or gap(c)>200.: break
   if not land.sand(c.position): print("off sand ",secs)

func arrivals():
 ready()
 fin.wait=0.
 jack.wait=0.
 assert(land.inside,"Not in the Flats")
 var secs=until(func(): return fin.fins().size()==fin.COUNT and jack.bands().size()==jack.BANDS,60.)
 assert(secs>=0.,"Nothing lives here")
 for c in b.all:
  if c.pet: continue
  assert(land.sand(c.position) and gap(c)>35. and land.allowed(c.position,c.kind),"%s at %.0f"%[c.kind,gap(c)])
  if c.kind!="sicklefin": continue
  assert(c.state=="lurk" and c.hp==fin.HP)
  var glass=INF
  for tile in g.world.wilds.tiles.values():
   for sail in tile.get("sails",[]): glass=minf(glass,Vector2(sail.pos.x-c.position.x,sail.pos.z-c.position.z).length())
  assert(glass<13.,"Nothing to hide among")
 assert(fin.fins()[0].position.distance_to(fin.fins()[1].position)>=fin.APART)
 for band in jack.bands(): assert(jack.mates(band).size() in [2,3])
 # No more than that, and none of the Basin's
 act(12.)
 assert(fin.fins().size()==fin.COUNT and jack.bands().size()==jack.BANDS)
 b.herd_wait=0.
 b.roam_wait=0.
 b.spawn_herd()
 act(4.)
 assert(not b.all.any(func(c): return c.kind in ["fleetling","grimmaw"] and not c.pet),"A Basin animal in the dunes")
 b.herd_wait=INF
 b.roam_wait=INF
 # None by the Stormback, or on Seven's doorstep, or by your fire
 var sites=g.world.wilds.distress
 assert(not land.allowed(land.ground(Vector3(sites.dens[2].p.x+20.,0,sites.dens[2].p.y)),"sicklefin"))
 assert(not land.allowed(land.ground(Vector3(sites.pods[2].p.x+9.,0,sites.pods[2].p.y)),"sicklefin"))
 var fire=g.builder.place_piece("heater",along(3.),0.)
 if fire!=null:
  assert(not land.allowed(along(5.),"sicklefin") and land.haven())
  var c=put(along(11.),-way)
  var n=[0]
  act(3.,func():
   n[0]+=1
   going(way.cross(Vector3.UP)*(1. if (n[0]/8)%2 else -1.),4.5))
  assert(c.state=="lurk","It came at somebody by their fire")
  g.builder.remove_piece(fire)
  await beat(3)

# What it feels, and what it leaves alone
func senses():
 for row in [[0.,6.,false],[4.5,9.,true],[4.5,14.,false],[7.6,15.,true],[0.,3.2,true]]:
  ready()
  var c=put(along(row[1]),-way)
  var side=way.cross(Vector3.UP)
  var n=[0]
  act(1.6,func():
   n[0]+=1
   # Back and forth, so the distance holds
   if row[0]>0. and c.state=="lurk": going(side*(1. if (n[0]/8)%2 else -1.),row[0]))
  assert((c.state!="lurk")==row[2],"%.1f m/s at %.0f m: %s"%[row[0],row[1],c.state])
 # Hit it while it is lying there and it takes a third of that, and it is awake
 ready()
 var c=put(along(7.),-way)
 b.hurt(c,40.,"sling")
 assert(is_equal_approx(c.hp,fin.HP-40.*(1.-fin.COVERED)) and c.state in ["shiver","swim"],c.state)
 # One at a time
 var other=put(along(-7.),way)
 act(.2,func(): going(way.cross(Vector3.UP),4.5))
 assert(other.state=="lurk")
 # You can shoot the sail, and not what is under it
 ready()
 c=put(along(8.),-way)
 act(.1)
 var sail=c.position+Vector3.UP*.5
 assert(b.on_path(sail-way*2.,sail+way*1.)==c)
 var nose=c.position-way*2.+Vector3.UP*.25
 assert(b.on_path(nose-way.cross(Vector3.UP)*2.,nose+way.cross(Vector3.UP)*2.)==null)

# One lunge from m metres off, with what you do about it
func one(m,each=null,held="hp"):
 ready()
 var c=put(along(m),-way)
 fin.shiver(c)
 var t=until(func(): return not c.state in ["shiver","lunge"],4.,func(): if each!=null: each.call(c))
 assert(t>=0.)
 return c
func lunges():
 # Stand there and it has you
 for m in [4.,6.,8.]:
  var c=one(m)
  assert(c.state=="recover" and is_equal_approx(g.combat.health,g.combat.max_health()-fin.LUNGE*(1.-g.combat.damage_reduction()*.01)),"%.0f m: %s"%[m,c.state])
 # Walk straight on across it and it leads you. Turn back as it comes and it goes by
 var side=way.cross(Vector3.UP)
 var c=one(6.5,func(c): going(side,4.5))
 assert(c.struck,"Walking on should not be an answer")
 c=one(6.5,func(c): going(side*(1. if c.state=="shiver" else -1.),7.))
 assert(not c.struck and c.state=="winded")
 # Winded, everything counts double
 var hp=c.hp
 b.hurt(c,10.,"spear")
 assert(is_equal_approx(hp-c.hp,20.) and c.t>2.)
 # A dodge
 c=one(6.5,func(c):
  if c.state=="lunge" and c.since>.10 and g.combat.dodging<=0.: g.combat.dodge(side)
  if g.combat.dodging>0.: stand(g.pos+g.combat.dodge_dir*11.*DT,c.position))
 assert(not c.struck and g.combat.health==g.combat.max_health())
 # A block takes most of it, and throws you back
 c=one(6.5,func(c):
  g.combat.blocking=true
  g.combat.guard_age=9.
  look(c.position))
 assert(is_equal_approx(g.combat.health,g.combat.max_health()-fin.LUNGE*fin.LEAK*(1.-g.combat.damage_reduction()*.01)) and c.state=="recover")
 # A block at the last moment turns it over
 c=one(6.5,func(c):
  g.combat.blocking=c.state=="lunge" and c.since>.2
  g.combat.guard_age=.05 if g.combat.blocking else 9.
  look(c.position))
 assert(c.state=="stagger" and g.combat.health==g.combat.max_health() and c.t>3.)
 # Beached, left alone, it comes round and goes under. Stay close and it bites
 c=one(6.5,func(c): going(side*(1. if c.state=="shiver" else -1.),7.))
 stand(c.position-c.dir*14.,c.position)
 assert(until(func(): return c.state=="dive",8.)>3. and until(func(): return c.state=="swim",3.)>0.)
 c=one(6.5,func(c): going(side*(1. if c.state=="shiver" else -1.),7.))
 var bit=[false]
 var t=until(func():
  if c.state=="bite": bit[0]=true
  return bit[0] and c.state=="recover",14.,func(): stand(c.position+c.dir*2.6,c.position))
 assert(t>0. and g.combat.health<g.combat.max_health(),"It never bit")
 # Going down to it: nothing of it is left over the next day's first steps
 ready()
 g.food.active=[]
 g.combat.health=60.
 var falls=g.recoveries
 c=put(along(6.),-way)
 fin.shiver(c)
 for i in 90:
  g.creatures.tick(DT)
  if g.recoveries>falls: break
 assert(g.recoveries==falls+1,"Unfed and unarmored, one lunge should be the end of you")
 await beat(2)

# It can't dig in salt, and glass and stone are harder than it is
func aground():
 var wild=g.world.wilds
 var was=[at,way]
 var edge=null
 for i in 9000:
  var q=g.world.wilds.distress.pods[2].p+Vector2.from_angle(i*2.399)*sqrt(float(i))*9.
  if q.distance_to(wild.distress.pods[2].p)<90. or q.distance_to(wild.distress.dens[2].p)<120.: continue
  for k in 8:
   var d=Vector2.from_angle(k*TAU/8.)
   if land.flats().pan(q)<.42 and land.flats().pan(q+d*3.)>.62 and land.flats().pan(q+d*9.)>.8 and land.flats().pan(q-d*6.)<.35 and land.amount(Vector3(q.x,0,q.y))>.95:
    edge=[q,d]
    break
  if edge: break
 assert(edge!=null,"No salt beside the sand")
 await enter(edge[0])
 land.sense(9.)
 at=land.ground(Vector3(edge[0].x,0,edge[0].y))
 way=Vector3(edge[1].x,0,edge[1].y)
 # Find a clear way out onto it
 for i in 400:
  var q=at+Vector3(sqrt(i)*1.5,0,0).rotated(Vector3.UP,i*2.4)
  var ok=land.sand(q) and not land.sand(q+way*4.) and land.flats().pan(Vector2(q.x,q.z)+edge[1]*7.)>.7
  for m in range(-3,12): if not b.clear_at(q+way*m,1.2) or absf(land.height((q+way*m).x,(q+way*m).z)-land.height((q+way*(m+1)).x,(q+way*(m+1)).z))>.4: ok=false
  if ok:
   at=land.ground(q)
   break
 ready()
 stand(along(6.5),along(0.))
 var c=put(along(0.),way)
 fin.shiver(c)
 g.combat.dodging=0.
 var side=way.cross(Vector3.UP)
 var t=until(func(): return c.state in ["winded","recover"],4.,func(): going(side*(1. if c.state=="shiver" else -1.),7.))
 assert(t>0. and c.state=="winded" and not land.sand(c.position) and c.t>fin.BEACHED,"On salt: %s %.1f"%[c.state,c.t])
 # It hauls itself back to the sand, and only then goes under
 stand(c.position+way*20.,c.position)
 t=until(func(): return c.state=="dive",30.)
 assert(t>0. and land.sand(c.position),"It dived in salt")
 # Out on the salt you can stand and look at it. It gives up
 ready()
 stand(along(13.),along(0.))
 c=put(along(-2.),way)
 fin.rouse(c,9.)
 c.state="swim"
 c.left=0.
 t=until(func():
  assert(land.sand(c.position),"It swam out into the salt")
  return c.state=="lurk",50.)
 assert(t>10. and g.combat.health==g.combat.max_health(),"It should give up, %s after %.0f s"%[c.state,t])
 at=was[0]
 way=was[1]
 await enter(Vector2(at.x,at.z))
 land.sense(9.)
 # Into something solid
 ready()
 var tile=wild.tiles[wild.cell(Vector2(at.x,at.z))]
 var o=tile.node.position
 var stone=along(3.6)
 tile.blocks.append(Vector3(stone.x-o.x,1.1,stone.z-o.z))
 b.far_blocks.clear()
 c=put(along(8.),-way)
 assert(not fin.lane(c),"It would jump at you through a rock")
 fin.shiver(c)
 until(func(): return not c.state in ["shiver","lunge"],4.)
 assert(c.state=="stagger" and g.combat.health==g.combat.max_health(),"Rock: "+c.state)
 # And swimming, it goes round
 stand(along(-9.),along(0.))
 c=put(along(9.),-way,"swim")
 c.left=6.
 var close=INF
 for i in 240:
  step(300.)
  close=minf(close,Vector2(c.position.x-stone.x,c.position.z-stone.z).length())
 assert(close>1.7,"Through the rock, %.2f"%close)
 tile.blocks.pop_back()
 b.far_blocks.clear()

# Half a minute of being hunted: never out of the sand, never far off, and it comes at you again and again
func swims():
 ready()
 var c=put(along(9.),-way)
 fin.rouse(c,9.)
 var jumps=[0]
 var last=[""]
 var side=way.cross(Vector3.UP)
 act(45.,func():
  g.combat.health=g.combat.max_health()
  g.combat.dodging=1.
  if c.state=="shiver" and last[0]!="shiver": jumps[0]+=1
  frames_+=1
  if last[0]!=c.state and "--trace" in OS.get_cmdline_user_args():
   frames_=0 if frames_>9999 else frames_
   print("%.1f %s gap %.1f dir %.2f fair %s"%[frames_*DT,c.state,gap(c),c.dir.dot(b.flat(g.pos-c.position)),fin.fair(c)])
  last[0]=c.state
  assert(land.sand(c.position) or not c.state in fin.UNDER,"Swimming in "+str(land.flats().pan(Vector2(c.position.x,c.position.z))))
  assert(gap(c)<fin.LOST+6.)
  assert(c.beast.under==(1. if c.state!="shiver" else .82) or not c.state in fin.UNDER))
 assert(jumps[0]>=3,"Only %d lunges in 45 s"%jumps[0])
 g.combat.dodging=0.
 # Get far enough away and it lies down again
 stand(along(-46.),along(0.))
 assert(until(func(): return c.state=="lurk",30.)>=0.,c.state)

func solid():
 ready()
 var c=put(along(0.),way,"winded")
 c.t=60.
 act(.6)
 # Walk into it from the side and from behind. You stop at its skin
 for from in [way.cross(Vector3.UP)*3.,-way.cross(Vector3.UP)*3.,way*4.,-way*3.+way.cross(Vector3.UP)*2.]:
  stand(c.position+from,c.position)
  g.set_player_pos(g.pos+Vector3.UP*.3)
  for i in 80:
   var to=c.position-g.pos
   to.y=0.
   if to.length()<.3: break
   g.player.velocity=to.normalized()*4.5
   # A step, over the ground as it really is
   for v in [Vector3.UP*.3,to.normalized()*4.5*DT,Vector3.DOWN*.6]: g.player.move_and_collide(v)
   g.pos=g.player.position-g.position
   fin.skin.press(g,fin.solid(c),c.position,c.dir,0.,DT)
  var least=INF
  for p in fin.solid(c):
   var q=Geometry3D.get_closest_points_between_segments(g.pos+Vector3.UP*.3,g.pos+Vector3.UP*1.5,p[0],p[1])
   least=minf(least,q[0].distance_to(q[1])-p[2])
  if least<=.12:
   print(from)
   var ps=fin.solid(c)
   for k in ps.size():
    var q=Geometry3D.get_closest_points_between_segments(g.pos+Vector3.UP*.3,g.pos+Vector3.UP*1.5,ps[k][0],ps[k][1])
    print(k," ",fin.PARTS[k][0]," ",q[0].distance_to(q[1])-ps[k][2]," ",q[0]-g.pos," ",q[1]-g.pos)
  assert(least>.12 and least<.6,"Inside it by %.2f"%(.3-least))
 # Hits land all along it, not only at the shoulders
 var hip=c.position-c.dir*2.4
 stand(hip+way.cross(Vector3.UP)*1.6,hip)
 assert(b.aimed(2.6)==c,"Can't reach its flank")
 var hp=c.hp
 g.combat.cooldown=0.
 g.combat.strike=-1.
 g.stamina=75.
 assert(jab() and c.hp<hp)

func loot():
 ready()
 var c=put(along(2.6),-way,"winded")
 c.t=60.
 act(.4)
 var had=[g.bag[5],int(g.food.pantry.get("sicklefin_meat",0)),g.inventory.total(g.inventory.slots,"stormglass")]
 b.hurt(c,fin.HP,"maul")
 assert(c.state=="dead" and b.carcass_near()==c and "Skin" in b.carcass_prompt(c))
 act(1.)
 g.carcass=c
 for k in 2:
  for i in int(9./DT): if c.cuts==k: b.cut(DT,true)
  assert(c.cuts==k+1)
 assert(g.bag[5]-had[0]==6 and g.inventory.total(g.inventory.slots,"stormglass")-had[2]==3)
 if g.food.pantry.has("sicklefin_meat"): assert(g.food.pantry.sicklefin_meat-had[1]==4)
 g.carcass=null
 # That stretch of sand stays empty for a while
 assert(not land.vacant(along(20.),"sicklefin",0.) and land.vacant(along(20.),"weatherjack",0.))
 g.elapsed+=fin.AGAIN+2.
 land.sense(9.)
 assert(land.vacant(along(20.),"sicklefin",0.))

func saves():
 ready()
 var c=put(along(4.),way)
 var d=band(2)
 b.hurt(c,9999.,"spear")
 c.cuts=1
 b.dress(c)
 land.sense(9.)
 var kept=JSON.parse_string(JSON.stringify(b.serialize()))
 assert(kept.bodies.size()==1 and kept.bodies[0].kind=="sicklefin" and kept.flats.cleared.size()==1)
 b.deserialize(kept)
 var back=b.all.filter(func(o): return o.kind=="sicklefin")
 assert(back.size()==1 and back[0].state=="dead" and back[0].cuts==1 and not b.all.any(func(o): return o.kind=="weatherjack" and not o.pet))
 assert(land.cleared.size()==1 and not land.vacant(along(4.),"sicklefin",0.))
 act(1.)
 # Anything odd in there is left out
 kept.flats.cleared=[["sicklefin",1,2],["grimmaw",1,2,g.elapsed+5.],["sicklefin","x",2,3],["weatherjack",1.,2.,g.elapsed+20.]]
 land.deserialize(kept.flats)
 assert(land.cleared.size()==1)
 land.deserialize(null)
 assert(land.cleared.is_empty())
 # An old save knows nothing of any of this
 kept.erase("flats")
 b.deserialize(kept)

# ---- Weatherjacks ----

func band(n=3,m=16.):
 var lot=jack.Band.new()
 lot.at=along(m)
 lot.t=99.
 var out=[]
 for k in n:
  var c=land.spawn("weatherjack",along(m+k*.9,(k%2)*1.4))
  c.lot=lot
  c.slot=k
  c.state="roam"
  out.append(c)
 return out
func bands():
 ready()
 var three=band()
 act(8.)
 # They get on with it, and perhaps one of them wonders about you
 assert(three.all(func(c): return c.state in ["roam","creep"] and gap(c)<34.),str(three.map(func(c): return [c.state,gap(c)])))
 # Walk at them
 var ran=until(func(): return three.all(func(c): return c.state=="bolt"),8.,func(): going(way,4.5))
 assert(ran>0.)
 var far=three.map(func(c): return gap(c))
 act(2.)
 for i in 3: assert(gap(three[i])>far[i]+9.,"It hardly ran")
 # You can't run one down
 ready()
 three=band()
 act(6.,func(): going(three[0].position-g.pos if gap(three[0])<.1 else b.flat(three[0].position-g.pos),7.6))
 assert(three.all(func(c): return c.state=="gone" or not is_instance_valid(c) or gap(c)>6.),"Caught one on foot")
 # Its ears go to what is under the sand, and stay off you
 ready()
 three=band(1,8.)
 var c=three[0]
 var lurks=put(along(8.)+way.cross(Vector3.UP)*18.,way)
 act(.5)
 var to=c.dir.signed_angle_to(b.flat(lurks.position-c.position),Vector3.UP)
 assert(absf(angle_difference((c.beast.hear[0].x+c.beast.hear[1].x)*.5,to))<.05)
 # Dead: hide, no meat
 ready()
 c=band(1,2.)[0]
 c.lot.shy=99.
 var had=[g.bag[5],g.food.pantry.duplicate()]
 b.hurt(c,99.,"spear")
 g.carcass=c
 for i in 90: if c.cuts<2: b.cut(DT,true)
 assert(c.cuts==2 and g.bag[5]==had[0]+1 and g.food.pantry==had[1])
 g.carcass=null

func fed():
 var pets=b.pets
 var was=pets.bonds.weatherjack
 pets.bonds.weatherjack=pets.Bond.new()
 var roots=g.food.pantry.get("emberroot",0)
 for day in 3:
  ready()
  g.elapsed=g.Clock.DAY*(8+day)+300.
  hush()
  var three=band(3,14.)
  jack.still=0.
  # Hold still and one of them comes. Only one
  assert(until(func(): return three.any(func(c): return c.state=="near"),40.)>jack.CALM,"Nobody came to look")
  var c=three.filter(func(o): return o.state=="near")[0]
  assert(gap(c)<=jack.COMES+.3 and three.filter(func(o): return o.state in ["creep","near"]).size()==1)
  if "emberroot" in g.food.pantry: g.food.pantry.emberroot=0
  else: while g.inventory.total(g.inventory.slots,"emberroot")>0: g.inventory.pay({"emberroot":1},"",0,true)
  look(c.position)
  assert("No emberroot" in b.prompt(c) and not b.interact(c))
  g.inventory.give("emberroot",2)
  assert("Offer an emberroot" in b.prompt(c) and b.interact(c))
  assert(pets.bonds.weatherjack.feeds==day+1 and c.known)
  if day<2:
   assert(c.state=="munch" and not c.pet)
   # Once a day
   act(4.4)
   c.state="near"
   assert(b.prompt(c)=="" and not b.interact(c))
   # And it doesn't forgive being run at
   act(1.,func(): going(b.flat(c.position-g.pos),7.6))
   assert(c.state=="bolt")
  else:
   assert(c.pet and g.mode=="name")
   b.naming="Static"
   b.finish_name()
   assert(pets.bonds.weatherjack.name=="Static" and pets.bonds.weatherjack.who==c)
 pets.set_meta("before",was)
func yours():
 var pets=b.pets
 var c=pets.bonds.weatherjack.who
 ready()
 assert(c in b.all)
 c.position=along(-1.)
 # Keeps up with you at a run
 act(6.,func(): going(way if g.pos.distance_to(at)<20. else -way,7.6))
 act(2.)
 assert(gap(c)<4.,"Left behind, %.1f"%gap(c))
 # Tells you about what is under the sand, once
 ready()
 c.position=along(-1.)
 jack.said.clear()
 g.message=""
 life.told.sicklefin=true
 var lurks=put(along(26.),-way)
 act(1.)
 assert("Static" in g.message and "sand" in g.message and b.bearing(lurks.position) in g.message,g.message)
 g.message=""
 act(3.)
 assert(g.message=="")
 # When that gets up, it is behind you
 lurks.position=along(9.)
 lurks.state="swim"
 lurks.left=9.
 act(1.2)
 assert(c.state=="guard" and c.position.distance_to(lurks.position)>gap(lurks),"It should be hiding behind you")
 # And about the weather
 ready()
 jack.said.clear()
 var sky=land.flats().weather
 var n=floori(g.elapsed/(2.5*sky.DAY))+1
 g.elapsed=sky.start(n)-60.
 assert(absf(jack.storm_in()-60.)<.1)
 g.message=""
 jack.warns(c)
 assert("lightning" in g.message,g.message)
 # Ears go down before each strike, and up again after
 sky.storm=1.
 g.elapsed=sky.start(n)+28.-.5
 assert(jack.ducks()==1.)
 g.elapsed=sky.start(n)+28.+4.
 assert(jack.ducks()==0.)
 g.elapsed=sky.start(n)+28.+11.-.6
 assert(jack.ducks()==1.)
 sky.storm=0.
 g.elapsed=g.Clock.DAY*12.+300.
 # Told to stay, and saved
 pets.order(c)
 assert(c.stays)
 var kept=JSON.parse_string(JSON.stringify(pets.serialize()))
 assert(kept.kept.any(func(r): return r.kind=="weatherjack" and r.name=="Static" and r.stays))
 pets.bonds.weatherjack=pets.get_meta("before")
 b.all.erase(c)
 c.queue_free()

# Neither one looks after itself forever: nothing here may keep the other alive after the world is gone
func quiet():
 ready()
 var spare=load("res://flats_life.gd").new()
 spare.setup(b)
 var seen=weakref(spare)
 spare=null
 assert(seen.get_ref()==null,"The dunes outlive their world")
