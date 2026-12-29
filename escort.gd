extends "res://residency.gd"
# A resident who walks home with you before they have a bed.
var actor
var path=[]
var last=Vector3.ZERO
var blocked=0.

func floor_at(p): return g.creatures.floor_at(p)

# Keep the route the player actually walked, including decks and bends.
# Use the player’s last safe footing after a Waystone jump, recovery or reload.
func regroup(here):
 for i in [0,1,-1,2,-2,3,-3,4]:
  var p=here+Vector3.BACK.rotated(Vector3.UP,g.yaw+PI*.25*i)*1.55
  var lift=Vector3.UP*.72
  if not g.creatures.ray(here+lift,p+lift).is_empty(): continue
  p.y=floor_at(p)
  if absf(p.y-here.y)<.48 and g.world.clear_at(p,.28): return p
 return here

func follow(dt):
 if dt<=0.: return
 var here=g.pos
 if actor.position.distance_to(here)>24. or last.distance_to(here)>8. or blocked>2. or path.size()>96:
  path.clear()
  actor.position=regroup(here)
  last=here
  blocked=0.
 if last.distance_to(here)>.34:
  path.append(here)
  last=here
 while path.size()>0 and actor.position.distance_to(path[0])<.17: path.pop_front()
 var gap=actor.position.distance_to(here)
 var speed=0.
 if gap>1.85 or path.size()>7:
  var goal=path[0] if path else here
  var delta=goal-actor.position
  var step=clampf(1.7+(gap-1.85)*1.7,1.7,8.5)
  var p=actor.position.move_toward(goal,step*dt)
  var up=Vector3.UP*.68
  if g.creatures.ray(actor.position+up,p+up).is_empty():
   p.y=floor_at(p)
   if absf(p.y-actor.position.y)<.68:
    speed=Core.flat(p-actor.position).length()/dt
    actor.position=p
  blocked=blocked+dt if speed<.1 else 0.
  if speed>0.: actor.rotation.y=lerp_angle(actor.rotation.y,atan2(delta.x,delta.z),minf(1.,dt*12.))
 else:
  path.clear()
  blocked=0.
  if gap>.4:
   var to=here-actor.position
   actor.rotation.y=lerp_angle(actor.rotation.y,atan2(to.x,to.z),minf(1.,dt*5.))
 actor.stride(dt,speed)
