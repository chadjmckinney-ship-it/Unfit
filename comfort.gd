extends RefCounted
# How good a place is to sleep, and what a night there does for you. Rest until morning and health and stamina come
# back faster until the next dawn: a tenth for resting anywhere, and a little more for each point of comfort.
const Core=preload("res://settlement.gd")
const Home=preload("res://residency.gd")
const BASE=.10
const STEP=.025
const MOST=.30
const WARM=8.
const NEAR=6.
# One point for each kind, however many of it there are. Later pieces join the kind they belong to
const FURNITURE=[{"any":["chair"],"name":"add a chair"},{"any":["table"],"name":"add a table"},{"any":["rug"],"name":"add a rug"},{"any":["lamp"],"name":"add a lamp"}]
const FULL=8
var g
var until=0.
var score=0
var seen=null
var seen_at=Vector3.INF
var seen_when=-1000

func setup(game): g=game
func reset():
 until=0.
 score=0
 seen=null
 sitting=false
 low=0.

# What the spot you would sleep in has, and the first few things it lacks
func look():
 var b=g.builder
 var bed=b.nearest_bed(g.pos,2.5)
 var p=b.bed_center(bed) if bed else g.pos
 var roof=false
 var walls=[]
 var kinds={}
 for rec in b.pieces:
  var dy=rec.pos.y-p.y
  if dy< -1.5 or dy>5.: continue
  var kind=Core.encloses(b,rec)
  if kind=="wall" and dy<1.: walls.append(rec)
  elif dy>1. and (kind=="roof" or rec.id=="floor"):
   var off=(p-rec.pos).rotated(Vector3.UP,-rec.rot_y)
   if absf(off.x)<=1.05 and absf(off.z)<=1.05: roof=true
  if dy<1.8 and Core.flat(rec.pos-p).length()<=NEAR: kinds[rec.id]=true
 var fire=b.nearest_heat(p)
 var has=[[roof,"add a roof"],[Home.enclosed(walls,Core.flat(p)),"close the walls"],[fire!=null and fire.pos.distance_to(p)<WARM,"add a heater"],[bed!=null,"add a bed"]]
 for f in FURNITURE: has.append([f.any.any(func(id): return kinds.has(id)),f.name])
 var lacks=has.filter(func(h): return not h[0]).map(func(h): return h[1])
 return {"score":FULL-lacks.size(),"lacks":lacks}

# The same, but only worked out again when you have moved or a moment has passed
func here():
 var now=Time.get_ticks_msec()
 if seen==null or now-seen_when>400 or seen_at.distance_to(g.pos)>.5:
  seen=look()
  seen_at=g.pos
  seen_when=now
 return seen
func line():
 var at=here()
 return "Comfort %d of %d"%[at.score,FULL]+(", "+at.lacks[0] if not at.lacks.is_empty() else "")

# Sit down by a fire, a heater, a stove or a bed and you mend much faster. Anything you do with your hands or
# feet gets you up again, and so does being hit. Nobody sits down in the middle of a boss.
const FIRESIDE=4.
const BEDSIDE=3.
func homely(): return g.builder.nearest_heat(g.pos,FIRESIDE)!=null or g.builder.nearest_bed(g.pos,BEDSIDE)!=null

var sitting=false
# How far down he is, for the camera
var low=0.
var quiet=0.
func boss():
 return (g.strider.engaged() and not g.strider.low()) or (g.mother.busy() and g.mother.state!="spent") or (g.stormback.busy() and g.stormback.state!="yielding")
func sit():
 if sitting: return stand()
 if g.building or g.creatures.working or g.combat.dodging>0. or absf(g.player.velocity.y)>1.: return
 if boss(): return g.say("Not in the middle of this.",2.5,"SUIT")
 if not homely(): return g.say("Sit by a fire, a heater or a bed to mend faster.",3.,"SUIT")
 sitting=true
 quiet=g.combat.since_hit
 g.trip.end_drive()
 g.combat.cancel_draw()
 g.combat.blocking=false
func stand(): sitting=false
func tick(dt):
 var c=g.combat
 if sitting:
  if c.since_hit<quiet or c.blocking or c.drawing or c.swing>0. or c.dodging>0. or g.building or g.creatures.working or g.harvest_progress>0. or g.trip.driving or g.player.velocity.y>1. or boss() or not homely(): stand()
  quiet=c.since_hit
 low=move_toward(low,1. if sitting else 0.,dt*2.2)
func drop(): return .72*smoothstep(0.,1.,low)

static func worth(points): return minf(MOST,BASE+STEP*points)
func left(): return until-g.elapsed
func rested(): return left()>0. and left()<=g.Clock.DAY+1.
func bonus(): return worth(score) if rested() else 0.
func percent(): return roundi(bonus()*1000.)/10.
func percent_text():
 var n=percent()
 return "%d%%"%n if n==floorf(n) else "%.1f%%"%n

# Called at dawn, still in the spot you slept in
func slept():
 score=look().score
 until=g.elapsed+g.Clock.DAY
func lost():
 until=0.
 score=0
 stand()

func serialize(): return {"until":until,"score":score}
func deserialize(d):
 reset()
 if not d is Dictionary or not g.records.is_number(d.get("until")) or not g.records.is_number(d.get("score")): return
 until=clampf(d.until,0.,g.elapsed+g.Clock.DAY)
 score=clampi(int(d.score),0,FULL)
