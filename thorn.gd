extends RefCounted
# Mother's Thorn: a two-handed scythe. It goes through everything in front of you, and never through your own animals.
const LF=preload("res://living_filter.gd")
const ID="mothers_thorn"
# How far round to each side it bites, as the cosine of the angle
const WIDE=.34
const GIRTH={"hushcap":.55,"ambermaw":.55,"shardback":.25,"lanternback":.35,"sicklefin":.35,"saltbill":.25,"glarewing":.3}
# A right-hander's scythe: the left hand holds the end of the shaft and the right hand is
# further up it, toward the blade. His body does the sweeping: it turns under a still head,
# to the right to wind up and to the left to follow through, and the arms ride on it. While
# he only carries it or holds it on guard he faces where he looks. Where the shaft points,
# which way the blade hooks off it and where the left hand is, all in camera space, then how
# far his body is turned to the left under the view. The hands were put where a body turned
# that far carries them, and the scythe follows the hands.
const CARRY=[Vector3(.49,.17,-.85),Vector3(-.81,-.25,-.52),Vector3(.05,-.72,-.15),0.]
const WOUND=[Vector3(.94,.34,-.08),Vector3(-.09,0.,-1.),Vector3(.25,-.66,.07),-1.13]
const THROUGH=[Vector3(.26,.09,-.96),Vector3(-.95,-.17,-.27),Vector3(.10,-.48,-.28),0.]
const PAST=[Vector3(-.57,.09,-.82),Vector3(-.80,-.26,.54),Vector3(-.28,-.48,-.10),1.13]
const GUARD=[Vector3(.56,.50,-.66),Vector3(-.82,.22,-.52),Vector3(.15,-.56,-.18),0.]

static func mount(parent):
 var o=LF.show(ID)
 parent.add_child(o)
 return o

static func way(key):
 var y=key[0].normalized()
 var x=(-key[1]+y*key[1].dot(y)).normalized()
 return Basis(x,y,x.cross(y)).get_rotation_quaternion()

# Wind up to the right, take it across, let it run out to the left, bring it home. swing runs from 1 to 0.
# Gives back how far the body has turned with it, and how far the hands have set for the cut.
static func pose(view,swing,up):
 var p=1.-swing if swing>0. else 1.
 var turn=way(CARRY)
 var at=CARRY[2]
 var body=CARRY[3]
 var cut=0.
 for leg in [[WOUND,0.,.27,0.],[THROUGH,.27,.42,1.],[PAST,.42,.58,1.],[CARRY,.64,1.,0.]]:
  var t=clampf((p-leg[1])/(leg[2]-leg[1]),0.,1.)
  if leg[1]==.27: t*=t
  elif leg[1]==.42: t=1.-(1.-t)*(1.-t)
  else: t=smoothstep(0.,1.,t)
  turn=turn.slerp(way(leg[0]),t)
  at=at.lerp(leg[0][2],t)
  body=lerpf(body,leg[0][3],t)
  cut=lerpf(cut,leg[3],t)
 view.quaternion=turn.slerp(way(GUARD),up)
 view.position=at.lerp(GUARD[2],up)
 return [lerpf(body,GUARD[3],up),cut*(1.-up)]

# Everything within its arc, nearest first
static func caught(g,reach):
 var got=[]
 for c in g.creatures.all:
  if c.pet or c.state in ["dead","gone"]: continue
  var to=g.creatures.nearest(c,g.pos)-g.pos
  if absf(to.y)>2.2 or (c.kind in ["drape","glarewing"] and c.high-g.pos.y>2.4): continue
  to.y=0.
  var far=to.length()-GIRTH.get(c.kind,.1)
  if far>reach or (far>.6 and g.aim.dot(to.normalized())<WIDE): continue
  if not g.creatures.can_reach(c,g.pos): continue
  got.append([far,c])
 got.sort_custom(func(a,b): return a[0]<b[0])
 return got.map(func(o): return o[1])

static func land(fight,hit,damage):
 var g=fight.g
 var got=caught(g,hit.reach)
 for c in got: g.creatures.hurt(c,damage,hit.by)
 var at=g.strider.in_reach(hit.reach)
 if at!=null:
  g.strider.hurt(damage,hit.by,at+Vector3.UP*1.2)
  got.append(g.strider)
 var her=reach_her(g,hit.reach)
 if her!=null:
  g.mother.hurt(damage,hit.by,her)
  got.append(g.mother)
 var him=g.stormback.in_reach(hit.reach)
 if him!=null:
  g.stormback.hurt(damage,hit.by,him)
  got.append(g.stormback)
 return got[0] if got.size()>0 else null

# Her limbs and her heart are worth more than her bark, so it looks along the whole sweep for one of those first
static func reach_her(g,reach):
 var mid=g.mother.in_reach(reach)
 if not is_instance_valid(g.mother.body) or g.mother.dist()>g.mother.RADIUS+6. or (mid!=null and mid.what!="bark"): return mid
 var eye=g.pos+Vector3.UP*1.62
 for a in [.25,-.25,.5,-.5,.8,-.8]:
  var got=g.mother.touch(eye,eye-g.cam.global_basis.z.rotated(Vector3.UP,a)*reach,.24)
  if got: return got
 return mid
