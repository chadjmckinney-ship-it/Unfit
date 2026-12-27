extends RefCounted
# Keeps you out of an animal too big to walk through. Parts are capsules, [one end, other end, radius]. They push you
# out sideways, so gaps stay open and it is never something to stand on.
const YOU=.3
var footing=null

func press(g,parts,at_,face,speed,dt):
 var from=g.pos
 var at=g.pos
 var clear=false
 for turn_ in 4:
  clear=true
  for part in parts:
   var near=Geometry3D.get_closest_points_between_segments(at+Vector3.UP*YOU,at+Vector3.UP*1.5,part[0],part[1])
   var gap=near[0]-near[1]
   var room=part[2]+YOU
   if gap.length()>=room: continue
   clear=false
   var out=flat(gap)
   if out==Vector3.ZERO: out=flat((part[1]-part[0]).cross(Vector3.UP))
   if out==Vector3.ZERO: out=face.cross(Vector3.UP)
   # Coming at speed it knocks you aside; it doesn't carry you along in front of it
   if speed>6. and out.dot(face)>0.:
    var side=face.cross(Vector3.UP)
    out=side*(1. if side.dot(at-at_)>=0. else -1.)
   # How far along out until the gap is wide enough
   var along=gap.dot(out)
   at+=out*(-along+sqrt(maxf(0.,along*along+room*room-gap.length_squared()))+.002)
  if clear: break
 # Wedged in a corner: stay at the last spot that was clear, if it still is
 if not clear and footing!=null and footing.distance_to(from)<.6 and room_at(footing,parts): at=footing
 footing=at if clear else footing
 var push=at-from
 push.y=0.
 if push.length()<.0005: return
 # Fast enough that you never get inside it, slow enough not to throw you
 var you=Vector2(g.player.velocity.x,g.player.velocity.z).length()
 push=push.limit_length(maxf(12.,you+6.)*dt)
 # Real walls and trees still stop you. Lifted a little so rising ground doesn't
 g.player.move_and_collide(Vector3.UP*.25)
 var lifted=g.player.position.y-(from.y+g.position.y)
 g.player.move_and_collide(push)
 g.player.move_and_collide(Vector3.DOWN*lifted)
 g.pos=g.player.position-g.position
 g.update_camera()

func room_at(at,parts):
 for part in parts:
  var near=Geometry3D.get_closest_points_between_segments(at+Vector3.UP*YOU,at+Vector3.UP*1.5,part[0],part[1])
  if near[0].distance_to(near[1])<part[2]+YOU-.004: return false
 return true
func flat(v):
 v.y=0.
 return v.normalized() if v.length()>.001 else Vector3.ZERO
