extends "res://test_dunes.gd"
# The Mirror Fields' pair, played on the real salt: a herd that rasps until something comes over, and the something. Run from
# landing.gd verify().
var bill
var wing

func ready():
 super()
 bill.wait=INF
 wing.wait=INF
 b.alarm_wait=0.
 g.shelter.roof=false
# Salt, wide open and level, and the way it runs
func flat_salt():
 var pod=g.world.wilds.distress.pods[2].p
 for i in 2600:
  var p=pod+Vector2.from_angle(i*2.399)*sqrt(float(i))*15.
  if p.distance_to(pod)<140. or p.distance_to(g.world.wilds.distress.dens[2].p)<190.: continue
  var good=true
  for o in [Vector2.ZERO,Vector2(45,0),Vector2(-45,0),Vector2(0,45),Vector2(0,-45),Vector2(22,22),Vector2(-22,22),Vector2(22,-22),Vector2(-22,-22)]:
   if land.amount(Vector3(p.x+o.x,0,p.y+o.y))<.9 or land.flats().pan(p+o)<.8: good=false
  if good: return p
 return null
func open_salt(p,long=24.):
 for i in 6000:
  var q=p+Vector2.from_angle(i*2.4)*sqrt(i)*1.4
  var c=land.ground(Vector3(q.x,0,q.y))
  if not bill.fits(c) or not b.clear_at(c,1.4): continue
  for k in 8:
   var d=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/8.)
   var good=true
   for m in range(-14,int(long)+1,2):
    for side in [-9.,-6.,-3.,0.,3.,6.,9.]:
     var r=c+d*m+d.cross(Vector3.UP)*side
     if not b.clear_at(r,1.) or land.flats().pan(Vector2(r.x,r.z))<.6: good=false
    if not good: break
   if good:
    at=c
    way=d
    return true
 return false
func herd(m=16.,n=4):
 var one=bill.Herd.new()
 one.at=along(m)
 one.t=99.
 one.way=way
 var out=[]
 for k in n:
  var c=land.spawn("saltbill",bill.place(one,k))
  c.lot=one
  c.slot=k
  c.state="comb"
  c.t=60.
  c.rest=60.
  out.append(c)
 return out
func fly(p,state="soar"):
 var c=land.spawn("glarewing",p)
 c.high=c.position.y+wing.SOARS[1]
 c.lot.at=p
 c.lot.vel=way*11.
 c.state=state
 c.rest=99.
 return c
# One that is about to come at you, out of the sun
func due(state="stalk"):
 var c=fly(g.pos+way.cross(Vector3.UP)*wing.STALKS[0],state)
 c.high=g.pos.y+wing.STALKS[1]
 c.t=.1
 c.rest=0.
 return c
func over(p,c): return Vector2(c.position.x-p.x,c.position.z-p.z).length()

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
 bill=land.bill
 wing=land.wing
 life=b.life
 g.gear.spear=true
 g.gear.sling=true
 g.elapsed=g.Clock.DAY*5.
 hush()
 var p=flat_salt()
 assert(p!=null,"No Mirror Fields in this world")
 await enter(p)
 assert(open_salt(p),"No open salt")
 print("salt ",p," strip ",at," ",way)
 stand(at)
 await beat(2)
 land.look=0.
 land.sense(DT)
 var only=""
 for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): only=a.substr(7)
 if only!="": for part in only.split(","): await call(part)
 else:
  arrivals_()
  grazes()
  shies()
  runs_out()
  await hush_()
  await hunts()
  await strikes()
  shot()
  await pane()
  leaves()
  body_()
  await loot_()
  saves_()
  quiet()
  print("PASS Mirror Fields: a Saltbill herd that combs, startles, tires, falls silent and points; a Glarewing that circles, dives out of the sun, misses, blocks, parries, turns wide, is shot down, hits glass and goes home; hides, meat, saves")
 b.clear_wild()
 g.stamina=75.
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 g.difficulty=level

func arrivals_():
 ready()
 bill.wait=0.
 assert(land.inside,"Not in the Flats")
 assert(until(func(): return bill.herds().size()==1,40.)>=0.,"No herd")
 var all=bill.bills()
 assert(all.size() in [4,5])
 for c in all:
  assert(land.flats().pan(Vector2(c.position.x,c.position.z))>.5 and gap(c)>35. and c.hp==bill.HP and c.state in ["comb","walk"],"%s at %.0f"%[c.state,gap(c)])
  for o in all: assert(o==c or o.position.distance_to(c.position)>2.2,"On top of each other")
 # It comes for the herd, and it comes from high up and a long way off
 wing.wait=0.
 assert(until(func(): return wing.wings().size()==1,40.)>=0.,"No hunter")
 var w=wing.wings()[0]
 assert(gap(w)>60. and w.high-w.position.y>25. and w.state=="soar" and w.lot.at.distance_to(bill.herds()[0].at)<1.)
 act(5.)
 assert(bill.herds().size()==1 and wing.wings().size()<=1)
 # Neither of them out in the dunes, by the Stormback, on Seven's doorstep or by your fire
 var sites=g.world.wilds.distress
 assert(not land.allowed(land.ground(Vector3(sites.dens[2].p.x+20.,0,sites.dens[2].p.y)),"saltbill"))
 assert(not bill.fits(land.ground(Vector3(sites.pods[2].p.x+9.,0,sites.pods[2].p.y))))
 # And no hunter after dark, or in a storm
 ready()
 wing.wait=0.
 act(8.,null,1400.)
 assert(wing.wings().is_empty(),"Hunting in the dark")
 land.flats().weather.storm=1.
 act(8.)
 assert(wing.wings().is_empty(),"Hunting in a storm")
 land.flats().weather.storm=0.

# Heads down, comb on the salt, and the noise of it
func grazes():
 ready()
 var all=herd(34.)
 var rasps=0
 act(5.)
 for i in int(6./DT):
  var was=all.map(func(c): return c.beast.stroke)
  step(300.)
  for k in all.size():
   if all[k].state=="comb" and all[k].beast.down>.8 and all[k].beast.stroke<was[k]: rasps+=1
 assert(rasps>=14,"Only %d strokes"%rasps)
 for c in all:
  if c.state!="comb": continue
  var tip=b.to_local(c.beast.comb)
  assert(absf(tip.y-land.height(tip.x,tip.z))<.2,"Combing the air by %.2f"%(tip.y-land.height(tip.x,tip.z)))
 # They move on, without crossing the dunes or each other
 all[0].lot.t=0.
 var from=all[0].lot.at
 act(3.)
 assert(all[0].lot.at.distance_to(from)>8. and bill.fits(all[0].lot.at),"Rooted to the spot")
 for c in all:
  c.t=0.
  c.rest=99.
 act(26.,func(): stand(all[0].lot.at-way*34.))
 for c in all: assert(c.position.distance_to(all[0].lot.at)<11.,"Left %.0f behind"%c.position.distance_to(all[0].lot.at))
 # By night they fold up where they are
 act(2.,null,1500.)
 assert(all.all(func(c): return c.state=="sleep"))

func shies():
 # Standing there is fine. Walking up isn't, and running up is worse
 for row in [[0.,10.,true],[4.5,17.,true],[4.5,12.,false],[7.6,24.,false]]:
  ready()
  var all=herd(60.)
  var near=all[0]
  for c in all: if gap(c)<gap(near): near=c
  stand(near.position-way*(row[1]+row[0]*.7),near.position)
  life.stood=g.pos
  act(.7,func(): if row[0]>0.: going(way,row[0]))
  assert(all.all(func(c): return c.state!="bolt")==row[2],"%.1f m/s at %.0f m: %s"%[row[0],row[1],near.state])
 # Hit one and they all go, away from you
 ready()
 var all=herd(16.)
 act(.2)
 b.hurt(all[0],20.,"arrow")
 assert(all.all(func(c): return c.state=="bolt"))
 var was=all.map(func(c): return gap(c))
 act(2.)
 for k in all.size(): assert(gap(all[k])>was[k]+8.,"It ran %.0f m"%(gap(all[k])-was[k]))
 act(2.2)
 assert(all.all(func(c): return c.state in ["look","comb","walk"]))

func runs_out():
 ready()
 var all=herd(12.,1)
 var c=all[0]
 bill.flee(c,c.lot,g.pos)
 var secs=until(func(): return c.state=="winded",40.,func():
  # Somebody on its heels
  stand(g.pos+(c.position-g.pos).limit_length(1.)*7.6*DT if gap(c)>8. else g.pos,c.position)
  if c.state=="look": bill.flee(c,c.lot,g.pos))
 assert(secs>5. and secs<22.,"Winded after %.1f"%secs)
 stand(c.position-c.dir*2.+c.dir.cross(Vector3.UP)*.3,c.position)
 var hp=c.hp
 g.combat.cooldown=0.
 g.combat.strike=-1.
 assert(jab() and c.hp<hp-1.)
 # And in time it has its breath back
 act(bill.SPENT+1.)
 assert(c.state!="winded" and c.wind>0.)

# The quiet
func hush_():
 ready()
 var all=herd(40.)
 act(3.)
 assert(all.all(func(c): return c.state=="comb"))
 var w=fly(all[0].lot.at+way.cross(Vector3.UP)*(bill.WATCHES+25.))
 w.lot.at=w.position
 act(.5)
 assert(all.all(func(c): return c.state=="comb"))
 w.position=all[0].lot.at+way*70.
 w.lot.at=w.position
 step(300.)
 assert(all.all(func(c): return c.state=="alarm"),"Not all at once: "+str(all.map(func(c): return c.state)))
 await beat(3)
 assert(not all.any(func(c): return c.calls.slate.playing),"Still rasping")
 act(1.6)
 # Every bill points at it
 for c in all:
  assert(c.beast.up>.8 and c.beast.down<.2)
  var see=(b.to_global(Vector3(w.position.x,w.high,w.position.z))-c.beast.eyes[0].global_position)
  var to=Vector2(see.x,see.z).normalized()
  var nose=c.dir.rotated(Vector3.UP,c.beast.look.x)
  assert(Vector2(nose.x,nose.z).dot(to)>.9,"Looking somewhere else")
 # With their eyes up you can walk a good deal closer
 stand(all[0].position-way*14.,all[0].position)
 var near=INF
 for i in 60:
  going(way,4.5)
  step(300.)
  for c in all: near=minf(near,gap(c))
  if all[0].state!="alarm": break
 assert(near<bill.SHY-3. and near>3.,"They let you get to %.1f"%near)
 # It comes down among them and they scatter
 ready()
 all=herd(40.)
 act(1.)
 w=fly(all[0].lot.at+way*20.,"stoop")
 w.t=9.
 step(300.)
 assert(all.all(func(c): return c.state=="bolt"))
 # Once it has gone they go back to work
 b.clear_wild()
 all=herd(40.)
 w=fly(all[0].lot.at+way*50.)
 act(1.)
 assert(all[0].state=="alarm")
 w.state="gone"
 act(1.)
 assert(all[0].state=="alarm")
 act(5.)
 assert(all.all(func(c): return c.state in ["comb","walk"]))

# What it takes an interest in
func hunts():
 ready()
 var w=fly(at+way*50.)
 w.rest=.5
 act(1.)
 assert(w.state=="stalk","It is "+w.state)
 # Under a roof, by a fire or out on the dunes, no
 for how in ["roof","fire"]:
  ready()
  var fire=null
  if how=="roof": g.shelter.roof=true
  else:
   fire=g.builder.place_piece("heater",along(2.),0.)
   assert(fire!=null)
   await beat(2)
  assert(not wing.fair())
  w=due()
  act(12.,func(): if how=="roof": g.shelter.roof=true)
  assert(not w.state in wing.FIGHTING,"Came at you: "+how)
  if fire!=null: g.builder.remove_piece(fire)
  g.shelter.roof=false
  await beat(2)
 # One fight at a time
 ready()
 var c=land.spawn("sicklefin",along(40.))
 c.state="winded"
 c.t=99.
 w=due()
 act(3.)
 assert(w.state=="stalk")

# The dive: standing there, running straight on, stepping across, dodging, blocking and parrying
func strikes():
 for how in ["stand","run","walk","cross","early","dodge","block","parry"]:
  var got=0
  var tries=4
  for n in tries:
   ready()
   b.rng.seed=70+n
   land.rng.seed=170+n
   var w=due()
   w.side=1. if n%2 else -1.
   var warned=0.
   var out=null
   var locked=false
   g.message=""
   for i in int(24./DT):
    var f=w.lot
    if w.state in ["poise","stoop"]: warned+=DT
    if w.state=="poise" and out==null:
     out=Vector3(w.position.x,w.high,w.position.z)-g.pos
     # The sun is behind it, so its shadow is on you
     assert(out.normalized().dot(g.world.sun.global_basis.z)>.97,"It came from somewhere else")
    if w.state=="stoop" and f.locked: locked=true
    var side=f.line.cross(Vector3.UP)
    match how:
     "run": if w.state=="stoop": going(f.line,7.6)
     "walk": if w.state=="stoop": going(side,4.5)
     "early": if w.state in ["poise","stoop"]: going(side if w.state=="stoop" else f.from.cross(Vector3.UP)*-1.,7.6)
     "cross":
      if w.state=="stoop" and locked: going(side,7.6)
     "dodge": if w.state=="stoop" and (g.pos-w.position).dot(f.line)<4. and g.combat.dodging<=0. and g.combat.dodge_wait<=0.: g.combat.dodge(side)
     "block":
      g.combat.blocking=true
      g.combat.guard_age=9.
     "parry":
      var close=w.state=="stoop" and (g.pos-w.position).dot(f.line)<3.2
      g.combat.guard_age=.05 if close else 9.
      g.combat.blocking=close
    if not how in ["run","walk","cross","early"]: look(Vector3(w.position.x,g.pos.y,w.position.z))
    step(300.)
    g.combat.tick(DT)
    if w.state in ["pull","fall","stagger"]: break
   # Lead it past a stand of glass and it can hit that instead
   assert(w.state in (["fall","stagger"] if how=="parry" else ["pull","fall"] if how in ["cross","early","dodge"] else ["pull"]),"%s: %s"%[how,w.state])
   assert(warned>1.8 and warned<4.,"Warned for %.1f"%warned)
   var lost=g.combat.max_health()-g.combat.health
   if lost>1.: got+=1
   if how in ["stand","run","walk"]: assert(lost>15.,"%s: it took %.0f"%[how,lost])
   if how=="block": assert(lost>1. and lost<wing.RAKE*.5,"A block let %.0f through"%lost)
  print("%-6s hit %d of %d"%[how,got,tries])
  assert(got==(tries if how in ["stand","run","walk","block"] else 0),"%s: hit %d of %d"%[how,got,tries])
 g.combat.blocking=false
 # Then it needs the room to come round: low, slow, and near enough to shoot
 ready()
 var w=due()
 assert(until(func(): return w.state=="wheel",24.,func(): g.combat.dodging=1.)>=0.)
 g.combat.dodging=0.
 var least=INF
 var most=0.
 var high=0.
 var first=0.
 while w.state=="wheel":
  first+=DT
  if first>.8:
   least=minf(least,gap(w))
   most=maxf(most,gap(w))
   high=maxf(high,w.high-g.pos.y)
  step(300.)
 print("wheel %.1f s, %.0f to %.0f m off, up to %.1f m up"%[first,least,most,high])
 assert(first>3. and most<27. and high<10.)
 # Miss after miss, and it goes off to think about it
 var n=0
 for i in int(110./DT):
  g.combat.dodging=1.
  var was=w.state
  step(300.)
  if w.state=="stoop" and was!="stoop": n+=1
  if w.state=="soar": break
 g.combat.dodging=0.
 assert(w.state=="soar" and n in range(2,wing.MISSES+1),"%d more dives, %s"%[n,w.state])

func shot():
 # A full draw in the turn brings it down. The same arrow while it circles doesn't
 var arrow=g.gear_script.ARROWS.wooden_arrow.max[0] if "gear_script" in g else preload("res://equipment.gd").ARROWS.wooden_arrow.max[0]
 ready()
 var w=due()
 b.hurt(w,arrow,"arrow")
 assert(w.state=="stalk" and absf(w.hp-(wing.HP-arrow))<.1)
 w.state="wheel"
 w.t=3.
 w.lot.jolt=0.
 w.high=g.pos.y+6.5
 b.hurt(w,arrow,"arrow")
 assert(w.state=="fall" and absf(w.hp-(wing.HP-arrow*(1.+wing.OPEN)))<.1)
 var secs=until(func(): return w.state=="stagger",5.)
 assert(secs>.3 and secs<2.5 and wing.grounded(w) and b.lofted(w)<.4,"Fell for %.1f"%secs)
 # Down there everything hurts twice as much
 stand(w.position-way*1.5,w.position)
 var hp=w.hp
 g.combat.cooldown=0.
 g.combat.strike=-1.
 assert(jab() and hp-w.hp>=g.combat.power()*1.9)
 assert(until(func(): return w.state=="rise",wing.DOWN+1.)>=0. and until(func(): return w.state=="stalk",3.)>=0. and w.high-w.position.y>5.)
 # An arrow that is really in the air meets it where it is, not where its shadow is
 w.state="wheel"
 w.t=9.
 var up_=Vector3(w.position.x,w.high,w.position.z)
 assert(b.on_path(up_-way*3.,up_+way*3.)==w and b.on_path(w.position+Vector3.UP-way*3.,w.position+Vector3.UP+way*3.)==null)
 # Nor can you spear it up there
 stand(w.position-way*1.,w.position)
 assert(b.in_reach(2.6)==null)

# A stand of glass in the way
func pane():
 var spot=null
 for tile in g.world.wilds.tiles.values():
  for sail in tile.get("sails",[]):
   if spot!=null or sail.size<1.: continue
   for k in 16:
    var d=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/16.)
    var p=land.ground(sail.pos+d*(3.4*sail.size))
    var good=land.flats().pan(Vector2(p.x,p.z))>.4 and b.clear_at(p,.6)
    for m in range(0,14): if not b.clear_at(p+d*m,1.2): good=false
    if good:
     spot=[p,d]
     break
 assert(spot!=null,"No glass by the salt")
 ready()
 stand(spot[0],spot[0]+spot[1])
 life.stood=g.pos
 # It won't start one of those
 assert(not wing.clear_lane(spot[1],.6) and not wing.clear_lane(-spot[1],.6))
 # But if you stand in front of it at the last moment
 var w=fly(spot[0]+spot[1]*wing.OUT,"poise")
 w.lot.from=spot[1]
 w.high=g.pos.y+wing.drop_at(.62,wing.OUT)
 wing.stoop(w)
 g.combat.dodging=5.
 var secs=until(func(): return w.state!="stoop",6.,func(): g.combat.dodging=5.)
 g.combat.dodging=0.
 if w.state=="pull": secs=until(func(): return w.state!="pull",2.)
 assert(w.state=="fall","It flew through it: "+w.state)
 assert(until(func(): return w.state=="stagger",4.)>=0. and b.clear_at(w.position,.5))
 await beat(1)

func leaves():
 ready()
 var w=due()
 w.t=3.
 act(1.)
 # The light goes, and so does it
 assert(until(func(): return w.state=="gone" or not w in b.all,14.,null,1130.)>=0.,"Still here after sundown: "+str(w.state))
 # You go where it can't follow
 ready()
 w=due()
 w.t=60.
 act(1.)
 g.shelter.roof=true
 act(5.,func(): g.shelter.roof=true)
 g.shelter.roof=false
 assert(w.state=="soar")

# You go round one, standing, sitting or dead
func body_():
 ready()
 var c=herd(5.,1)[0]
 c.state="winded"
 c.t=99.
 for how in ["up","dead"]:
  if how=="dead": b.hurt(c,999.,"maul")
  act(2.)
  for from in [c.dir.cross(Vector3.UP)*2.6,-c.dir.cross(Vector3.UP)*2.6,-c.dir*2.6]:
   stand(c.position+from,c.position)
   for i in 60:
    var to=c.position-g.pos
    to.y=0.
    if to.length()<.15: break
    g.player.velocity=to.normalized()*4.5
    for v in [Vector3.UP*.3,to.normalized()*4.5*DT,Vector3.DOWN*.6]: g.player.move_and_collide(v)
    g.pos=g.player.position-g.position
    bill.skin.press(g,bill.solid(c),c.position,c.dir,0.,DT)
   var least=INF
   for q_ in bill.solid(c):
    var q=Geometry3D.get_closest_points_between_segments(g.pos+Vector3.UP*.3,g.pos+Vector3.UP*1.5,q_[0],q_[1])
    least=minf(least,q[0].distance_to(q[1])-q_[2])
   assert(least>.10 and least<1.2,"%s: inside it by %.2f"%[how,.3-least])
 # Its feet are on the salt, not in it or over it
 ready()
 var all=herd(20.)
 for c_ in all: c_.t=0.
 act(6.)
 for c_ in all:
  for l in c_.beast.legs:
   if l.step<1.: continue
   var foot=b.to_local(l.held)
   assert(absf(foot.y-land.height(foot.x,foot.z))<.06)

func loot_():
 for kind in ["saltbill","glarewing"]:
  ready()
  var c=herd(3.,1)[0] if kind=="saltbill" else fly(along(3.),"wheel")
  if kind=="glarewing": c.high=g.pos.y+6.
  act(.3)
  var meat=g.food.MEAT[kind]
  var had=[g.bag[5],int(g.food.pantry.get(meat,0)),g.inventory.stash("salt")]
  b.hurt(c,9999.,"arrow")
  assert(c.state=="dead" and "down" in g.message)
  if kind=="glarewing":
   # It has to land before you can start on it
   assert(b.lofted(c)>3. and b.carcass_near()!=c)
   act(2.5)
   assert(wing.grounded(c))
  else: act(2.)
  stand(c.position-c.dir*1.2,c.position)
  assert(b.carcass_near()==c and "Skin" in b.carcass_prompt(c))
  g.carcass=c
  for k in 2:
   for i in int(9./DT): if c.cuts==k: b.cut(DT,true)
   assert(c.cuts==k+1)
   await beat(1)
  assert(g.bag[5]-had[0]==3 and g.food.pantry[meat]-had[1]==(3 if kind=="saltbill" else 2))
  assert(g.inventory.stash("salt")-had[2]==(2 if kind=="saltbill" else 0))
  g.carcass=null
  assert(not land.vacant(along(5.),kind,0.))

func saves_():
 ready()
 var all=herd(8.,2)
 var w=fly(along(6.),"wheel")
 b.hurt(all[0],9999.,"spear")
 b.hurt(w,9999.,"arrow")
 act(3.)
 w.cuts=1
 b.dress(w)
 land.sense(9.)
 var kept=JSON.parse_string(JSON.stringify(b.serialize()))
 assert(kept.bodies.size()==2 and kept.flats.cleared.size()==2)
 b.deserialize(kept)
 # The dead are where they were, and nothing else is written down
 assert(b.all.filter(func(o): return o.kind in ["saltbill","glarewing"]).size()==2)
 var back=b.all.filter(func(o): return o.kind=="glarewing")[0]
 assert(back.state=="dead" and back.cuts==1 and wing.grounded(back) and back.beast.laid==1.)
 act(1.)
 assert(wing.grounded(back) and b.lofted(back)<.4)
 b.clear_wild()

func quiet():
 super()
