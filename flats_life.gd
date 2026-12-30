extends RefCounted
# The Glass Flats' own animals. Out in the Copper Dunes a Sicklefin lies under the sand with its sail up among the glass,
# and Weatherjacks forage in twos and threes with one ear on it. Each has a file of its own, sicklefin.gd and weatherjack.gd.
# creatures.gd (h) runs these alongside its own and the Capwood's (life); g is landing.gd.

const Fin=preload("res://sicklefin.gd")
const Jack=preload("res://weatherjack.gd")
const KINDS=["sicklefin","weatherjack"]
const HP={"sicklefin":Fin.HP,"weatherjack":Jack.HP}
# A Settlement Core clears the same ground of these as it does of this Basin animal
const LIKE={"sicklefin":"grimmaw","weatherjack":"fleetling"}
# How hard a hit shoves each one, against a Grimmaw
const LIGHT={"sicklefin":.05,"weatherjack":1.3}
const HEARTH=8.
# Nothing else lives this near the Stormback's den, or where Seven came down
const HIS=70.
const HERS=34.
const CLEARED=90.

var h
var g
var fin=Fin.new()
var jack=Jack.new()
var life:
 get: return h.life
var inside=false
var look=0.
# A breath between one arrival and the next
var breath=0.
# Where you killed what, and until when it stays quiet there: [kind, x, z, until]
var cleared=[]
var rng=RandomNumberGenerator.new()

func setup(creatures):
 h=creatures
 g=h.g
 rng.seed=g.world.layout.stream(77131)
 fin.setup(self)
 jack.setup(self)

# ---- the ground ----

func flats(): return g.world.wilds.flats
# How much of the Glass Flats there is at p
func amount(p):
 var wild=g.world.wilds
 var at=Vector2(p.x,p.z)
 if not wild.layout.terrain: return float(wild.index_at(at)==2)
 return wild.flats.weight(wild.layout,at,wild.layout.terrain.sample(at))
# Loose dune, deep enough to swim in. Salt pan isn't, and neither is anything you have built on
func sand(p):
 var at=Vector2(p.x,p.z)
 if flats().pan(at)>.5 or amount(p)<.5 or g.world.wilds.water_at(at)>.1: return false
 return h.floor_at(p)-height(p.x,p.z)<.06
# The triangles you see and stand on
func height(x,z):
 var wild=g.world.wilds
 var q=Vector2(x,z)
 var id=wild.cell(q)
 var tile=wild.tiles.get(id)
 if not tile or not tile.has("verts"): return g.world.height(x,z)
 return wild.tile_height(tile.verts,q-Vector2(id)*wild.TILE)
func ground(p): return Vector3(p.x,height(p.x,p.z),p.z)
func steep(p,over=2.):
 return Vector2(height(p.x+over,p.z)-height(p.x-over,p.z),height(p.x,p.z+over)-height(p.x,p.z-over)).length()/(2.*over)
func allowed(p,kind):
 var at=Vector2(p.x,p.z)
 var sites=g.world.wilds.distress
 if sites.dens.has(2) and at.distance_to(sites.dens[2].p)<HIS: return false
 if sites.pods.has(2) and at.distance_to(sites.pods[2].p)<HERS: return false
 return not h.warded(p,LIKE[kind],3.) and not h.heater_near(p,HEARTH+3.) and g.world.margin(at)>8.
# Ground that calls a fight off once you are standing on it
func haven(): return h.warded(g.pos,LIKE.sicklefin) or h.heater_near(g.pos,HEARTH)!=null
func vacant(p,kind,apart):
 for c in h.all:
  if c.kind==kind and not c.pet and not c.state in ["dead","gone"] and c.position.distance_to(p)<apart: return false
 for e in cleared:
  if e[0]==kind and e[3]>g.elapsed and Vector2(e[1]-p.x,e[2]-p.z).length()<CLEARED: return false
 return true
func clear_out(c,secs):
 cleared.append([c.kind,snappedf(c.position.x,.1),snappedf(c.position.z,.1),snappedf(g.elapsed+secs,.1)])
 if cleared.size()>24: cleared.pop_front()
func ready(): return inside and breath<=0. and not g.stormback.busy()
func built_on(p,wide): return g.builder.pieces.any(func(b): return Vector2(b.pos.x-p.x,b.pos.z-p.z).length()<wide)
# One fight at a time, whichever part of the world it started in
func brawl(but=null): return life.brawl(but) or fin.up(but) or g.stormback.fighting()

# ---- each frame ----

func sense(dt):
 look-=dt
 if look>0.: return
 look=1.
 inside=amount(g.pos)>.45
 cleared=cleared.filter(func(e): return e[3]>g.elapsed)
func tick(dt,night):
 breath-=dt
 fin.tick(dt)
 jack.tick(dt,night)
func dozy(c): return c.kind in KINDS and not c.pet and c.state in ["lurk","roam","sleep"] and c.hold<=0. and c.push==Vector3.ZERO and c.position.distance_to(g.pos)>62.
func menacing(c): return c.kind=="sicklefin" and c.state in Fin.FIGHTING
func reset():
 fin.reset()
 jack.reset()
 look=0.
func spawn(kind,p):
 var c=h.spawn(kind,p)
 c.position=ground(p)
 c.rotation.y=rng.randf()*TAU
 c.dir=-c.global_basis.z
 if kind=="sicklefin": c.beast.settle_down()
 return c

func run(c,dt,night):
 c.t-=dt
 c.since+=dt
 c.rest-=dt
 if c.kind=="sicklefin": fin.run(c,dt)
 else: jack.run(c,dt,night)
func struck(c):
 if c.kind=="sicklefin": fin.struck(c)
 else: jack.struck(c)
func died(c):
 if c.kind=="sicklefin": fin.died(c)
 else: jack.died(c)
func prompt(c): return fin.prompt(c) if c.kind=="sicklefin" else "HOLD E    Skin the Weatherjack"
func reward(c):
 if c.kind=="sicklefin": fin.reward(c)
 else: jack.reward(c)

# ---- the look of them ----

func draw(c):
 c.calls=h.AnimalVoice.new(c.kind)
 c.add_child(c.calls)
 c.beast=(Fin.Body if c.kind=="sicklefin" else Jack.Body).new()
 c.rig.add_child(c.beast)
 c.beast.setup(c.kind)
 c.head=g.world.group(c.rig,c.beast.at("head"))
 if c.kind=="sicklefin": c.beast.stepped=fin.hand.bind(c)
func animate(c,dt):
 c.knock=maxf(0.,c.knock-dt*4.)
 if c.kind=="sicklefin": fin.pose(c,dt)
 else: jack.pose(c,dt)
# How the ground rises to its right and behind it, for the ones that lie along it
func lean(c,over):
 var side=c.dir.cross(Vector3.UP)*over
 var back=-c.dir*over
 var p=c.position
 return Vector2(height(p.x+side.x,p.z+side.z)-height(p.x-side.x,p.z-side.z),height(p.x+back.x,p.z+back.z)-height(p.x-back.x,p.z-back.z))/(2.*over)

# ---- saving ----

func serialize(): return {"cleared":cleared.duplicate(true)}
func deserialize(d):
 reset()
 fin.wait=0.
 jack.wait=0.
 cleared.clear()
 if not d is Dictionary: return
 var places=d.get("cleared")
 for e in places if places is Array else []:
  if e is Array and e.size()==4 and e[0] in KINDS and g.records.numbers(e.slice(1)) and e[3]<g.elapsed+Fin.AGAIN+1. and cleared.size()<24: cleared.append(e.duplicate())
