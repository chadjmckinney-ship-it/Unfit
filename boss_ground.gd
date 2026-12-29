extends RefCounted
# Nothing goes up on a boss's ground until it is beaten, so nobody walls it in or camps beside a fire.
# Lightning rods are the exception: the Stormback's fight is built around them.
const Rod=preload("res://lightning_rod.gd")
# How far round a den, by region. Mother Cap gives up on you at 46 m; the Stormback roams 40 m from his bed.
const DEN=[0.,50.,60.,50.,50.]
# The Strider keeps no den. He carries his ground with him, only while he is fighting you.
const STRIDER=60.

static func beaten(g,region):
 return g.mother.won if region==1 else g.stormback.won if region==2 else false

static func limit(g,id,p:Vector2)->String:
 if id==Rod.ID: return ""
 var s=g.strider
 if s.engaged() and not s.low() and Vector2(s.p.x,s.p.z).distance_to(p)<STRIDER: return "Not while the Strider is after you"
 var dens=g.world.wilds.distress.dens
 for region in dens:
  if dens[region].p.distance_to(p)<DEN[region] and not beaten(g,region): return "Something big lives here. Beat it or build farther away"
 return ""
