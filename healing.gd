extends RefCounted
# Bandages and health drinks. A bandage takes three slow seconds with both hands and then heals over the next few.
# A health drink works at once and on the move. Each has its own wait before the next, so neither can be spammed.
# What each one does is written with the food: see "heals" in food.gd.
const WRAP_SPEED=2.25
var g
# The one being put on, and how far along it is
var wrapping=""
var clock=0.
# Health still to come from the last bandage, and how fast
var mending=0.
var rate=0.
# Seconds before each can be used again
var waits={}

func setup(game): g=game
func reset():
 wrapping=""
 clock=0.
 mending=0.
 rate=0.
 waits={}
func busy(): return wrapping!=""
func part(): return clock/g.food.def(wrapping).wrap if busy() else 0.
func wait(id): return waits.get(id,0.)
func refuse(text):
 g.say(text,2.5,"SUIT   /   PACK")
 return false

func use(d,slot=-1):
 if busy() or g.food.pantry.get(d.id,0)<1: return false
 if g.combat.health>=g.combat.max_health()-.5: return refuse("You are not hurt.")
 if wait(d.id)>0.: return refuse("Next %s in %s."%[d.name.to_lower(),g.hud.clock(ceili(wait(d.id)))])
 if d.wrap<=0.: return finish(d,slot)
 if g.combat.dodging>0. or g.building: return false
 # It is put on in the world, not in a menu
 if g.mode=="pack": g.resume_play()
 g.trip.end_drive()
 g.combat.cancel_draw()
 g.combat.strike=-1.
 g.combat.swing=0.
 g.combat.blocking=false
 g.harvest_progress=0.
 g.beam.visible=false
 wrapping=d.id
 clock=0.
 return true

# Let go of before it was on: nothing is used up
func cancel():
 wrapping=""
 clock=0.

func finish(d,slot=-1):
 cancel()
 if not g.inventory.pay({d.id:1},"",0,true,slot): return false
 waits[d.id]=d.wait
 if d.over>0.:
  mending=d.heals
  rate=d.heals/d.over
 else: g.combat.health=minf(g.combat.max_health(),g.combat.health+d.heals)
 g.say(("Drank" if d.get("drink",false) else "Bandaged")+"  /  +%d health"%d.heals,2.,"SUIT   /   PACK")
 g.save_game()
 return true

func tick(dt):
 for id in waits.keys():
  waits[id]-=dt
  if waits[id]<=0.: waits.erase(id)
 if busy():
  # Running for it, building or butchering all take the hands it needs
  if g.building or g.trip.driving or g.creatures.working: cancel()
  else:
   clock+=dt
   if clock>=g.food.def(wrapping).wrap: finish(g.food.def(wrapping))
 if mending>0.:
  var some=minf(mending,rate*dt)
  mending-=some
  g.combat.health=minf(g.combat.max_health(),g.combat.health+some)

# Knocked out: whatever was on you is off, but the waits still count
func fallen():
 cancel()
 mending=0.

func serialize(): return {"mending":snappedf(mending,.01),"rate":rate,"waits":waits}
func deserialize(d):
 reset()
 if not d is Dictionary: return
 if g.records.is_number(d.get("mending")) and g.records.is_number(d.get("rate")) and d.rate>0.:
  mending=clampf(d.mending,0.,100.)
  rate=clampf(d.rate,0.,100.)
 if d.get("waits") is Dictionary:
  for id in d.waits:
   var f=g.food.def(id)
   if f.has("wait") and g.records.is_number(d.waits[id]): waits[id]=clampf(d.waits[id],0.,f.wait)
