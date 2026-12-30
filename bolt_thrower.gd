extends RefCounted
# The Bolt Thrower: a crossbow. The string stays back on the nut until you shoot, so it stays loaded while you
# walk or use something else. Loading it is his own work and only goes on while it is in his hands.
const Forge=preload("res://cinder_weapons.gd")
const Titan=preload("res://titan_arm.gd")
const ID="bolt_thrower"
const BOLT="iron_bolt"
# Seconds from one bolt to the next
const LOAD=2.2
const SPEED=62.
# With no bolt to fetch, loading waits here: string back, groove empty
const EMPTY=.85
# When each part of it is done, in seconds after the shot. The hand leaves the trigger for the claw, runs it
# forward to the string, hauls that back to the nut, goes down for a bolt, lays it in the groove and comes home.
const LEAVE=.16
const CLAW=.40
const HOOK=.60
const LATCH=1.10
const FETCH=1.36
const LAY=1.72
const SET=1.84
# The art lies down: its +Y is forward and its +Z is up
const LIE=Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
# On the weapon, -Z forward: the string held back and at rest, the root of each arm, and how far they bend
const NUT=Vector3(0,.045,-.100)
const SLACK=Vector3(0,.045,-.325)
const ROOT=Vector3(.030,.018,-.414)
const TIP=Vector3(0,.300,.063)
const FLEX=.33
const POINT=Vector3(0,.0455,-.442)
# Where the hands are: on the grip, under the fore end, and on the claw's bar from the string
const GRIP=Vector3(0,-.094,.075)
const GRIP_UP=Vector3(0,.128,-.026)
const FORE=Vector3(0,-.001,-.262)
const BAR=Vector3(0,.048,.024)
# How far the claw folds down behind the nut when he is done with it, out of the way of the bolt
const FOLD=1.05
# How it is held, in camera space: where, and what its nose points at. Then while he works the claw, and on guard.
const HELD=[Vector3(.135,-.205,-.47),Vector3(0.,-.02,-9.),0.]
const LOADING=[Vector3(.075,-.265,-.41),Vector3(-.35,.85,-3.),.10]
const GUARD=[Vector3(.10,-.20,-.50),Vector3(-2.6,1.7,-2.),.5]
# His right elbow swings out while that hand works on top, so his arm stays off the view
const WIDE=Vector3(.34,-.06,.10)
# He stands a little side-on to it, left shoulder forward
const TURN=-.45
var body
var limbs=[]
var strings=[]
var claw
var bolt
# How far the string is back, from 0 to 1
var draw=1.

func mount(parent):
 body=Forge.mount(parent,ID)
 body.basis=LIE
 for i in 2:
  limbs.append(Forge.mount(parent,"prod"))
  var s=MeshInstance3D.new()
  s.mesh=Forge.Arms.PARTS.get_meta("parts").strand
  for k in s.mesh.get_surface_count(): s.set_surface_override_material(k,Forge.Arms.look(int(s.mesh.surface_get_name(k))))
  parent.add_child(s)
  strings.append(s)
 claw=Forge.mount(parent,"claw")
 claw.basis=LIE
 bolt=Forge.mount(parent,BOLT)
 seat()
 string_to(1.)
 return parent

# The bolt in its groove
func seat(): bolt.transform=Transform3D(LIE,POINT)

# The string this far back, and the arms bent to match
func string_to(d):
 draw=d
 var mid=SLACK.lerp(NUT,d)
 for i in 2:
  var side=1.-2.*i
  var out=Vector3(side,0,0)
  limbs[i].transform=Transform3D(Basis(Vector3.UP,-side*FLEX*d)*Basis(out.cross(Vector3.BACK),out,Vector3.BACK),Vector3(ROOT.x*side,ROOT.y,ROOT.z))
  var run=limbs[i].transform*TIP-mid
  strings[i].transform=Transform3D(Basis.looking_at(run.normalized(),Vector3.UP).scaled_local(Vector3(.62,.62,run.length())),mid)
 return mid

static func way(row): return Transform3D(Basis.looking_at(row[1]-row[0],Vector3.UP)*Basis(Vector3.BACK,row[2]),row[0])

# How far into loading he is, in seconds after the shot
static func since(c): return LOAD-c.wind

func pose(c,up):
 var t=since(c)
 var busy=smoothstep(LEAVE,CLAW+.08,t)*(1.-smoothstep(LAY,LOAD,t))
 # The kick of the shot, and the haul on the string rocking it back toward him
 var jolt=(1.-smoothstep(0.,.24,t)) if t<.24 else 0.
 var haul=sin(PI*clampf((t-HOOK)/(LATCH-HOOK),0.,1.))
 var at=way(HELD).interpolate_with(way(LOADING),busy).interpolate_with(way(GUARD),up)
 at.basis=at.basis*Basis(Vector3.RIGHT,.075*jolt+.05*haul)
 at.origin+=Vector3(0,.006*jolt+.012*haul,.045*jolt+.028*haul)
 c.view.transform=at
 c.turned=TURN

# A hand somewhere: the pose of its fingers, and where its wrist is
static func hand(arm,key,at): return [key,Transform3D(at.basis,at*arm.poses[key].offset)]

func follow(arms,c,shown):
 var t=since(c)
 var ready=c.wind<=0.
 # The string flies forward, waits for the claw and comes back with it
 var pull=clampf((t-HOOK)/(LATCH-HOOK),0.,1.)
 pull=pull*pull*(3.-2.*pull)
 string_to(1. if ready else maxf(1.-t/.035,pull))
 var run=smoothstep(CLAW,HOOK,t)*(1.-pull)
 var flat=1.
 if not ready and t<LATCH: flat=1.-smoothstep(LEAVE+.06,CLAW,t)
 elif not ready: flat=smoothstep(LATCH,LATCH+.16,t)
 claw.transform=Transform3D(Basis(Vector3.RIGHT,FOLD*flat)*LIE,NUT.lerp(SLACK,0. if ready else run))
 var grab=claw.position+Basis(Vector3.RIGHT,FOLD*flat)*BAR
 var arm=arms.arms.r
 var to=c.view.transform.affine_inverse()
 var home=hand(arm,"trigger",arms.grip(GRIP,GRIP_UP,Vector3(.24,0.,1.)))
 # Over the top of the claw's bar, knuckles forward, the forearm running back and down to his shoulder
 var bar=hand(arm,"guard",arms.grip(grab,Vector3(-1.,0.,-.18),Vector3(0.,-.42,.90)))
 # A bolt by its tail, held as he held the bar: down at his hip, then slid into the groove
 var hold=arms.grip(Vector3.ZERO,Vector3(-1.,0.,-.18),Vector3(0.,-.42,.90)).basis
 var pinch=POINT+Vector3(0.,.012,.300)
 var laid=hand(arm,"pouch",Transform3D(hold,pinch))
 var hip=hand(arm,"pouch",Transform3D(to.basis*Basis(Vector3.RIGHT,-.35)*hold,to*Vector3(.25,-.66,-.36)))
 var from=home
 var goal=home
 var u=0.
 if not ready:
  if t<CLAW:
   goal=bar
   u=smoothstep(LEAVE,CLAW,t)
  elif t<LATCH:
   from=bar
   goal=bar
  elif t<FETCH:
   from=bar
   goal=hip
   u=smoothstep(LATCH+.03,FETCH,t)
  elif t<SET:
   from=hip
   goal=laid
   u=smoothstep(FETCH,LAY,t)
  else:
   from=laid
   u=smoothstep(SET,LOAD-.04,t)
 var frame=from[1].interpolate_with(goal[1],u)
 var key=from[0] if u<.5 else goal[0]
 # The fingers open on the way from one thing to the next
 var open=sin(PI*u)*.6 if from[0]!=goal[0] else 0.
 arms.hold("r",shown,Transform3D(frame.basis,frame.origin-frame.basis*arm.poses[key].offset),key,false,arms.swung(arms.RIGHT,c.turned)*.5+WIDE*smoothstep(LEAVE,CLAW,t)*(1.-smoothstep(SET,LOAD,t)),open,arms.HINGE)
 # The bolt comes up with the hand and stays in the groove when it lets go
 bolt.visible=c.arrows()>0 and (ready or t>FETCH)
 seat()
 if not ready and t<LAY:
  var held=laid[1].affine_inverse()*bolt.transform
  bolt.transform=frame*held
 # The fore end lies in the palm of the left hand, elbow tucked in to the ribs
 var fist=arms.grip(FORE,Vector3.FORWARD,Vector3(-.90,-.43,0.))
 fist.basis=fist.basis.rotated(fist.basis.x,Titan.WRAPS.stock[1])
 arms.hold("l",shown,fist,"stock",false,Vector3(.25,-.40,0.)+arms.swung(arms.LEFT,c.turned))
