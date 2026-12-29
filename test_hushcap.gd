extends RefCounted
# Every rule the Hushcap lives by, played in the real Cinder Canopy. Run from test_capwood_life.gd (t), which has
# already found an open strip there and does the clearing up.
const DT=1./30.
var t
var g
var b
var s
var m

func fight(test):
 t=test
 g=t.g
 b=t.b
 s=t.s
 m=s.hush
 lets_go()
 arrives()
 await pretends()
 await rises()
 await caught()
 await swings()
 await stomps()
 await trunks()
 await leaves()
 await finds()
 await solid()
 loot()
 await saves()
 await downed()
 print("PASS Hushcap: a stump among roots, no bar, scan, reaching in, the first hit, two swings, block, parry, dodge, the stomp and ways out of it, trees stop it, walk away, ways round, solid body, cutting, saves")

func put(at,face,state="stalk"):
 var c=m.sit(at,face)
 if state=="stump": return c
 c.state=state
 c.t=20.
 c.beast.display=1.
 c.beast.shown=1.
 return c
func gap(c): return Vector2(c.position.x-g.pos.x,c.position.z-g.pos.z).length()
func lets_go():
 var spare=preload("res://capwood_life.gd").new()
 spare.setup(b)
 var seen=weakref(spare)
 spare=null
 assert(seen.get_ref()==null,"The forest outlives its world")

func arrives():
 for dark in [false,true]:
  t.ready()
  m.wait=0.
  var secs=t.until(func(): return m.giant()!=null,60.,null,1500. if dark else 300.)
  assert(secs>=0.,"No Hushcap came")
  var c=m.giant()
  assert(c.hp==m.HP and c.state=="stump" and gap(c)>38. and s.field(c.position).x>.55,"Came at "+str(gap(c)))
  # In among the roots of a tree, not in it, with its front to open ground
  var near=INF
  for tile in g.world.wilds.tiles.values():
   for tree in tile.trees: near=minf(near,Vector2(tree.pos.x-c.position.x,tree.pos.z-c.position.z).length()-1.61*tree.scale)
  assert(near>1.2 and near<2.6,"%.2f from a trunk"%near)
  assert(b.clear_at(c.position+c.dir*3.,1.))
  # Three to a stretch of forest, each at its own tree, and it never moves
  var was=c.position
  m.wait=0.
  assert(t.until(func(): return m.giants().size()==m.STUMPS,60.,null,1500. if dark else 300.)>=0.)
  t.act(4.,null,1500. if dark else 300.)
  for o in m.giants():
   for x in m.giants(): assert(o==x or o.position.distance_to(x.position)>s.APART-9.)
  assert(m.giants().size()==m.STUMPS and c.position.distance_to(was)<.01 and c.state=="stump")

func pretends():
 t.ready()
 g.scanner=0.
 var c=put(t.along(6.),-t.way,"stump")
 await t.beat(1)
 t.act(3.)
 assert(c.state=="stump" and c.beast.shown<.001 and not s.menacing(c) and not m.up())
 # Too far to reach, so there is nothing to press
 assert(b.prompt(c)=="")
 t.place(t.along(4.2),c.position)
 assert(b.prompt(c)=="E    Gather Amber resin    +2",b.prompt(c))
 g.find_target()
 assert(g.beast==c and g.prompt==b.prompt(c),"Prompt reads "+g.prompt)
 # Nothing to take from the back of it
 t.place(t.along(7.8),c.position)
 assert(b.prompt(c)=="")
 # A scan knows
 t.place(t.along(0.),c.position)
 s.told.erase("breathing")
 g.scanner=5.
 t.act(.2)
 g.scanner=0.
 assert(s.told.has("breathing") and c.state=="stump")

func rises():
 t.ready()
 var c=put(t.along(6.),-t.way,"stump")
 t.place(t.along(4.),c.position)
 await t.beat(1)
 g.find_target()
 var had=g.inventory.total(g.inventory.slots,"resin")
 assert(b.interact(c) and c.state=="rise" and g.inventory.total(g.inventory.slots,"resin")==had)
 assert(b.prompt(c)=="" and s.menacing(c) and m.up())
 var secs=t.until(func(): return c.state!="rise",3.)
 assert(absf(secs-m.Body.RISE)<.2 and c.beast.shown>.97 and g.combat.health==t.FULL,"Stood up in %.2f"%secs)
 # You get a second and more before anything can touch you
 secs=t.until(func(): return g.combat.health<t.FULL,6.)
 assert(secs>.9,"Hit you after %.2f"%secs)

func caught():
 t.ready()
 var c=put(t.along(3.),-t.way,"stump")
 await t.beat(1)
 b.hurt(c,15.,"spear")
 assert(c.hp==m.HP-45. and c.state=="rise","First hit left "+str(c.hp))
 b.hurt(c,15.,"spear")
 assert(c.hp==m.HP-60.)
 # A stone does it too, and it comes for whoever threw it
 t.ready()
 c=put(t.along(12.),-t.way,"stump")
 await t.beat(1)
 var from=g.pos+Vector3.UP*1.5
 assert(b.on_path(from,c.position+Vector3.UP*1.4)==c and b.on_path(from,c.position+Vector3.UP*4.6)==null)
 b.hurt(c,8.,"sling")
 assert(c.hp==m.HP-24. and c.state=="rise" and c.sure)
 # On its feet you can hit it anywhere from the knees to the chest
 t.act(1.6)
 for up in [2.2,2.9,3.6]: assert(b.on_path(from,c.position+Vector3.UP*up+c.dir*-.6)==c,"Stone at %.1f m missed"%up)
 var leg=c.dir.cross(Vector3.UP)*.42
 assert(b.on_path(from+leg,c.position+leg+Vector3.UP*1.2+c.dir*-.6)==c,"Stone at its shin missed")
 for up in [.7,1.8,3.2]:
  t.ready()
  c=put(t.along(2.2),-t.way)
  c.state="stagger"
  t.place(g.pos,c.position)
  g.pitch=atan2(up-1.6,2.2)
  g.update_camera()
  assert(b.in_reach(2.4,.62)==c,"Spear at %.1f m missed"%up)
 g.pitch=0.

func swings():
 t.ready()
 var c=put(t.along(2.6),-t.way)
 await t.beat(1)
 t.step(300.)
 assert(c.state=="draw",c.state)
 var first=c.side
 var tell=t.until(func(): return c.state=="sweep",3.)
 assert(absf(tell-m.DRAW[0])<.1 and g.combat.health==t.FULL)
 t.until(func(): return c.struck,1.)
 assert(g.combat.health==t.FULL-m.SWING,"Swing left "+str(g.combat.health))
 var stood=g.pos
 t.act(.5)
 # Thrown the way the hand was going, and clear of the second one unless you walk back in
 var across=(g.pos-stood).dot(t.way.cross(Vector3.UP))
 assert(absf(across)>.35,"Thrown %.2f"%across)
 # The other arm follows. Both miss if you stand off
 t.ready()
 c=put(t.along(2.6),-t.way)
 await t.beat(1)
 t.step(300.)
 first=c.side
 t.place(t.along(-1.6),c.position)
 t.until(func(): return c.state=="draw" and c.slot==2,4.)
 assert(c.side==-first and g.combat.health==t.FULL,"One arm twice")
 t.until(func(): return c.state=="stalk",4.)
 assert(g.combat.health==t.FULL and c.slot==0)
 # Behind it is a good place to be
 t.ready()
 c=put(t.along(2.6),-t.way,"draw")
 c.slot=1
 c.t=.2
 t.place(t.along(4.6),c.position)
 t.act(1.)
 assert(g.combat.health==t.FULL,"Hit you behind its back")
 # Block, parry, dodge
 for how in ["block","parry","dodge"]:
  t.ready()
  c=put(t.along(2.6),-t.way)
  await t.beat(1)
  t.until(func(): return c.struck or c.state=="stagger" or c.state=="recover",3.,func():
   if how=="block" and c.state=="draw" and not g.combat.blocking:
    g.combat.lowered=9.
    g.combat.blocking=true
    g.combat.was_blocking=true
    g.combat.guard_age=9.
   if how=="parry" and c.state=="sweep" and not g.combat.blocking:
    g.combat.lowered=9.
    g.combat.blocking=true
    g.combat.was_blocking=false
    g.combat.guard(DT)
   if how=="dodge" and c.state=="sweep" and g.combat.dodging<=0.: g.combat.dodge(t.way.cross(Vector3.UP)))
  if how=="block": assert(g.combat.health==t.FULL-m.SWING*.25 and g.stamina<75.,"Block left %.1f"%g.combat.health)
  if how=="dodge": assert(g.combat.health==t.FULL,"Dodge left %.1f"%g.combat.health)
  if how=="parry":
   assert(g.combat.health==t.FULL and c.state=="stagger","Parry left %.1f, %s"%[g.combat.health,c.state])
   var was=c.hp
   b.hurt(c,15.,"spear")
   assert(was-c.hp==30.)
   var open=t.until(func(): return c.state!="stagger",5.)
   assert(absf(open-m.OPENED)<.2,"Open "+str(open))

# In under its arms, or round behind it, you get the foot
func stomps():
 var side=t.way.cross(Vector3.UP)
 for how in ["stand","walk","near","jump","dodge","block","parry","behind"]:
  t.ready()
  var c=put(t.along(1.7),t.way if how=="behind" else -t.way)
  c.rounds=0 if how=="behind" else 1
  await t.beat(1)
  t.step(300.)
  assert(c.state=="lift",how+": "+c.state)
  var secs=t.until(func(): return c.state!="lift",3.,func():
   if how=="walk" and c.t<m.LIFT-.35: # Straight off it, at a walk, a third of a second after you see it
    var q=g.pos-t.way*4.5*DT
    t.place(g.world.ground(q.x,q.z),c.position)
   if how in ["near","jump"] and c.t<.1:
    # Clear of the foot, but not of what it does to the ground
    var q=m.foot(c)-t.way*2.
    t.place(g.world.ground(q.x,q.z),c.position)
    if how=="jump": g.pos.y+=.8
   if how=="dodge" and c.t<.1 and g.combat.dodging<=0.: g.combat.dodge(side)
   if how in ["block","parry"] and c.t<.05 and not g.combat.blocking:
    g.combat.lowered=9.
    g.combat.blocking=true
    g.combat.was_blocking=how=="block"
    g.combat.guard_age=9. if how=="block" else 0.)
  assert(absf(secs-m.LIFT)<.12,"%s: foot came down after %.2f"%[how,secs])
  assert(c.state=="stuck",how+": "+c.state)
  var left={"stand":t.FULL-m.STOMP,"walk":t.FULL,"near":t.FULL-m.TREMOR,"jump":t.FULL,"dodge":t.FULL,"block":t.FULL-m.STOMP*.6,"parry":t.FULL-m.STOMP*.6}.get(how,0.)
  if how=="behind": assert(g.combat.health in [t.FULL-m.STOMP,t.FULL-m.TREMOR],"Behind it left %.1f"%g.combat.health)
  else: assert(absf(g.combat.health-left)<.3,"%s left %.1f"%[how,g.combat.health])
  if how=="stand":
   # The foot you see is where the hurt is, flat on the ground
   t.act(.1)
   var b_=c.beast
   var sole=b.to_local(b_.global_transform*(b_.bones.get_bone_global_pose(b_.index["hr3" if c.side>0. else "hl3"])*Vector3(0,-.17,-.10)))
   var at=m.foot(c)
   assert(Vector2(sole.x-at.x,sole.z-at.z).length()<.22 and absf(sole.y-at.y)<.22,"Foot at %s, hurt at %s"%[sole,at])
  # Stuck there a while, and yours to hit
  var hp=c.hp
  b.hurt(c,15.,"spear")
  assert(hp-c.hp==15. and c.state=="stuck")
  t.full()
  var held=t.until(func(): return c.state!="stuck",3.)
  assert(absf(held-m.STUCK)<.25 and c.state=="stalk","Held for %.2f"%held)
 # Two and a half metres off it is mostly arms, with the foot now and then, and never the foot twice running
 t.ready()
 var c=put(t.along(2.6),-t.way)
 await t.beat(1)
 var seen=[]
 var was=""
 for i in 2400:
  t.full()
  g.combat.dodging=9.
  c.bored=0.
  t.place(t.along(0.),c.position)
  c.position=t.along(2.6)
  t.step(300.)
  if c.state!=was and c.state in ["draw","lift"]: seen.append(c.state)
  was=c.state
 var feet=seen.count("lift")
 assert(feet>=4 and seen.count("draw")>=feet*2,str(seen))
 for i in seen.size()-1: assert(seen[i]=="draw" or seen[i+1]=="draw","Twice running: "+str(seen))

# With a trunk beside you its arm finds the trunk first
func trunks():
 var tried=0
 for i in 260:
  for k in s.maw.near_trunks(t.at+Vector3(cos(i*2.4),0,sin(i*2.4))*(4.+i*.25)):
   for a in 12:
    var out=Vector3(1,0,0).rotated(Vector3.UP,a*TAU/12.)
    var here=Vector3(k.x,0,k.z)+out*(k.y*.78+2.0)
    var face=(-out).rotated(Vector3.UP,1.)
    if not b.clear_at(here,1.2) or not b.clear_at(here+face*2.4,.5) or tried: continue
    if absf(g.world.height(here.x,here.z)-g.world.height(here.x+face.x*2.4,here.z+face.z*2.4))>.5: continue
    tried+=1
    t.ready()
    t.place(g.world.ground(here.x+face.x*2.4,here.z+face.z*2.4),here)
    var c=put(g.world.ground(here.x,here.z),face)
    # Whichever arm has to come past it
    c.side=1. if m.bearing(c,-out,1.)>0. else -1.
    assert(m.in_the_way(c,face,c.side)!=null,"The trunk isn't in its way")
    c.state="draw"
    c.slot=1
    c.t=.3
    await t.beat(1)
    t.until(func(): return c.state=="recover",2.)
    assert(g.combat.health==t.FULL and c.turned>0. and c.t>1.2,"Went through a tree: %.0f, %.2f"%[g.combat.health,c.turned])
    # Left to itself it picks the arm with room
    c.state="stalk"
    c.slot=0
    c.rest=0.
    c.turned=0.
    c.position=g.world.ground(here.x,here.z)
    m.face(c,face)
    c.side=1. if m.bearing(c,-out,1.)>0. else -1.
    var blocked=c.side
    if m.in_the_way(c,face,-blocked)==null:
     m.pull_back(c,face)
     assert(c.side==-blocked,"Swung into a tree it could see")
 assert(tried==1,"No trunk to stand beside")

func leaves():
 # Fifteen metres away and it folds up where it stands
 t.ready()
 var c=put(t.along(9.),-t.way)
 t.place(t.along(-8.),c.position)
 await t.beat(1)
 var secs=t.until(func(): return c.state=="sink",3.)
 assert(secs>=0.,"Kept coming from %.1f m"%gap(c))
 t.until(func(): return c.state=="stump",4.)
 t.act(.3)
 assert(c.state=="stump" and c.beast.shown<.001 and not c.known)
 # A walk is enough to lose it
 t.ready()
 c=put(t.along(5.),-t.way)
 await t.beat(1)
 t.until(func(): return c.state=="sink",20.,func():
  var q=g.pos-t.way*4.5*DT
  t.place(g.world.ground(q.x,q.z),c.position))
 assert(c.state=="sink" and g.combat.health==t.FULL)
 # Home is home
 t.ready()
 c=put(t.along(6.),-t.way)
 g.builder.pieces.append({"id":"heater","pos":g.pos})
 t.until(func(): return c.state=="sink",4.)
 g.builder.pieces.pop_back()
 assert(c.state=="sink" and g.combat.health==t.FULL)

# Round trees and round what you build, whatever is in between
func finds():
 var worst=0.
 for i in 24:
  t.ready()
  var from=null
  for k in 60:
   var p=t.at+Vector3(3.+k*.35,0,0).rotated(Vector3.UP,k*2.4+i*.7)
   if not b.clear_at(p,1.25) or p.distance_to(g.pos)<8. or p.distance_to(g.pos)>14.5: continue
   if s.maw.lane(p,g.pos) and k<50: continue
   from=p
   break
  if from==null: continue
  var c=put(g.world.ground(from.x,from.z),b.flat(g.pos-from))
  c.sure=true
  var secs=t.until(func(): return c.state=="draw",20.)
  assert(secs>=0.,"Never got here from %.1f m"%from.distance_to(g.pos))
  worst=maxf(worst,secs)
 # A wall ten metres long
 t.ready()
 var walls=[]
 var side=t.way.cross(Vector3.UP)
 for i in range(-2,3):
  var p=t.along(1.6)+side*i*2.
  g.builder.place_piece("wall",Vector3(p.x,g.world.height(p.x,p.z)-.1,p.z),atan2(t.way.x,t.way.z))
  walls.append(g.builder.pieces[-1])
 await t.beat(2)
 var c=put(t.along(8.),-t.way)
 c.sure=true
 assert(not b.can_reach(c,g.pos))
 var secs=t.until(func(): return c.state=="draw",24.)
 for w in walls:
  w.node.queue_free()
  g.builder.pieces.erase(w)
 await t.beat(1)
 assert(secs>=0.,"A fence stopped it at %.1f m"%gap(c))
 print("Hushcap got round to you every time, slowest %.1f s, and %.1f s round a fence"%[worst,secs])

func solid():
 var side=t.way.cross(Vector3.UP)
 for state in ["stump","stagger","dead"]:
  t.ready()
  var c=put(t.along(6.),t.way,"stagger" if state=="dead" else state)
  c.t=99.
  if state=="dead":
   b.hurt(c,999.)
   t.act(2.)
  var near=INF
  t.place(t.along(6.,-4.))
  for i in 90:
   var q=g.pos+side*4.5*DT
   if (q-t.along(6.)).dot(side)<0.: t.place(g.world.ground(q.x,q.z))
   m.tick(DT)
   for p in c.beast.solid():
    var two=Geometry3D.get_closest_points_between_segments(g.pos+Vector3.UP*.3,g.pos+Vector3.UP*1.5,p[0],p[1])
    near=minf(near,two[0].distance_to(two[1])-p[2]-.3)
  assert(near>-.12 and near<.1,"%s: walked %.2f into it"%[state,-near])

func loot():
 t.ready()
 var c=put(t.along(2.4),t.way)
 b.hurt(c,99999.)
 assert(c.state=="dead" and s.cleared[-1][0]=="hushcap" and not s.vacant(c.position,"hushcap") and not m.up())
 t.act(2.)
 t.look(c.position)
 var bag=g.inventory
 var had=[bag.total(bag.slots,"hardcap"),bag.total(bag.slots,"resin"),g.bag[5],g.food.pantry.haunch]
 assert(b.carcass_near()==c and b.carcass_prompt(c).contains("its cap"),str(b.carcass_prompt(c)))
 var crowns=bag.total(bag.slots,"hushcap_crown")
 g.carcass=c
 for i in 400:
  b.cut(DT,true)
  if c.cuts==1: break
 assert(bag.total(bag.slots,"hardcap")==had[0]+3 and bag.total(bag.slots,"resin")==had[1])
 assert(bag.total(bag.slots,"hushcap_crown")==crowns+1 and m.life.told.has("crown"))
 assert(b.carcass_prompt(c).contains("resin"))
 for i in 400:
  b.cut(DT,true)
  if c.cuts==2: break
 # There is no meat on it
 assert(bag.total(bag.slots,"resin")==had[1]+3 and g.bag[5]==had[2] and g.food.pantry.haunch==had[3] and b.carcass_near()==null)
 assert(bag.total(bag.slots,"hushcap_crown")==crowns+1)
 assert(c.rig.visible and c.beast.shorn)
 b.working=false
 g.carcass=null
 luggage()

# The Basin's pack and the bigger one his crowns make
func luggage():
 var bag=g.inventory
 var find=func(id): return g.RECIPES.find_custom(func(r): return r.id==id)
 var small=find.call("field_pack")
 var big=find.call("hushcap_pack")
 # The Basin's pack is what it always was, and needs nothing from here
 assert(g.RECIPES[small].cost==[0,0,4,1,0,4] and not g.RECIPES[small].has("parts"))
 assert(bag.worn("Pack")=="" and bag.max_kg()==300 and bag.slots.size()==24)
 var kept=[bag.slots.duplicate(true),g.bag.duplicate(),g.food.pantry.duplicate()]
 bag.slots=bag.empty(24)
 bag.publish()
 # One crown is not enough. Two are, and both go into it
 for x in [["hull_alloy",3],["hide",8],["silk_reed",4],["spore_leather",4],["hushcap_crown",1]]: bag.give(x[0],x[1])
 assert(not g.can_craft(g.RECIPES[big]) and not g.craft_recipe(big))
 bag.give("hushcap_crown",1)
 assert(not bag.valid_slots([["hushcap_crown",21]],1,"pack") and not bag.valid_slots([["hushcap_crown",1]],1,"cupboard") and bag.valid_slots([["hushcap_crown",1]],1,"chest"))
 assert(g.craft_recipe(big),g.message)
 assert(bag.worn("Pack")=="hushcap_pack" and bag.stash("hushcap_crown")==0 and bag.stash("spore_leather")==0)
 assert(bag.slots.size()==56 and bag.max_kg()==500 and g.message.contains("luggage"))
 # Fill it, then make the smaller one: that goes in the bag, not on your back, and nothing is lost
 for n in range(44,56): bag.slots[n]=["resin",30]
 bag.publish()
 assert(g.craft_recipe(small),g.message)
 assert(bag.worn("Pack")=="hushcap_pack" and bag.slots.size()==56 and bag.total(bag.slots,"field_pack")==1 and bag.total(bag.slots,"resin")==360)
 # Down a size: only when what is in it still fits
 assert(bag.wear("field_pack") and bag.slots.size()==40 and bag.max_kg()==400 and bag.total(bag.slots,"resin")==360 and bag.total(bag.slots,"hushcap_pack")==1)
 assert(bag.wear("hushcap_pack") and bag.slots.size()==56 and bag.total(bag.slots,"field_pack")==1 and bag.total(bag.slots,"resin")==360)
 for n in 56:
  if bag.slots[n]==null: bag.slots[n]=["glowcap",30]
 bag.publish()
 var full=JSON.stringify(bag.slots)
 assert(not bag.wear("field_pack") and not bag.unwear("hushcap_pack") and bag.worn("Pack")=="hushcap_pack" and JSON.stringify(bag.slots)==full)
 # Saved with all 56, and a save that claims more room than its pack has is refused
 assert(g.save_game())
 var file=g.records.read_slot(g.save_path)
 assert(g.records.readable(file) and file.inventory.slots.size()==56)
 file.gear.erase("hushcap_pack")
 assert(not g.records.readable(file))
 for id in ["field_pack","hushcap_pack","hushcap_crown"]: assert(preload("res://item_icons.gd").has(id))
 g.gear.erase("hushcap_pack")
 bag.slots=kept[0]
 for n in 6: g.bag[n]=kept[1][n]
 for id in kept[2]: g.food.pantry[id]=kept[2][id]
 bag.publish()
 assert(bag.slots.size()==24 and bag.worn("Pack")=="")

func saves():
 t.ready()
 var c=put(t.along(4.),t.way)
 b.hurt(c,99999.)
 var kept=JSON.stringify(b.serialize())
 b.deserialize(JSON.parse_string(kept))
 assert(JSON.stringify(b.serialize())==kept,kept)
 assert(b.all.size()==1 and b.all[0].kind=="hushcap" and b.all[0].beast.fallen==1. and s.cleared.size()==1)
 for bad in [{"herd":1.,"pack":2.},{"hush":"x"},{"hush":-4.},{"hush":1e9}]:
  s.deserialize(bad)
  assert(m.wait==0. and s.cleared.is_empty())
 await t.beat(1)

func downed():
 t.ready()
 var c=put(t.along(2.6),-t.way)
 g.combat.health=5.
 await t.beat(1)
 var runs=g.recoveries
 t.until(func(): return g.recoveries>runs,6.)
 assert(g.recoveries==runs+1 and g.combat.health>0.)
 g.recoveries=runs
 g.elapsed=g.Clock.DAY*5.
 t.hush()
 await t.enter(t.area(false))
 assert(t.clearing(t.area(false)))
