extends "res://beast.gd"
# The Strider's skeleton. strider.gd decides where it is and what it is doing; drive() works out how
# a four-metre leg gets there: hooves stay where they were put down, on whatever ground is there.

const EYES=[[.368,7.328,-5.16,.084],[.424,7.048,-5.18,.088],[.264,6.848,-5.408,.072]]
# When each hoof lands in a stride: front left, hind left, front right, hind right
const STEP=[.25,0.,.75,.5]
var facing=null
var spin=0.
# The same with its direction, so planted feet can stay where they are while it turns over them
var yawing=0.
var hang=0.
var kneel=0.
var fallen=0.
var raise=0.
var paw=0.
var bow=[0.,0.,0.]
var tail=0.

func mount(bone):
 var a=BoneAttachment3D.new()
 bones.add_child(a)
 a.bone_name=bone
 return a

func hoof(i):
 var l=limbs[i]
 return get_parent().transform*transform*(bones.get_bone_global_pose(l.m)*(l.ankle+l.toe-l.fetlock))

func stomp_lift(b):
 return smoothstep(0.,.64,1.-b.t/b.windup)*smoothstep(0.,.16,b.t)

func drive(b,dt):
 var ease=func(rate): return 1.-exp(-dt*rate) if dt>0. else 1.
 var dead=b.state=="dead"
 var tired=1.-clampf(b.wind/100.,0.,1.) if not b.relay else 0.
 kneel=b.pose_down
 fallen=b.pose_dead
 breath+=dt*(1.1+tired*2.6+(1.5 if b.state=="down" else 0.))
 var puff=0. if dead else sin(breath)*(.012+tired*.022+kneel*.014)
 bones.set_bone_pose_scale(index.chest,Vector3(1.+puff,1.+puff*.6,1.))
 for n in ["neck","fl1","fr1"]: bones.set_bone_pose_scale(index[n],Vector3(1./(1.+puff),1./(1.+puff*.6),1.))
 # Turning on the spot is stepping too
 var yaw=b.rotation_y()
 if facing!=null and dt>0.: yawing=lerpf(yawing,clampf(angle_difference(facing,yaw)/dt,-3.5,3.5),ease.call(9.))
 spin=absf(yawing)
 facing=yaw
 var stomping=b.state=="stomp_up"
 speed=lerpf(speed,b.speed,ease.call(14. if stomping else 6.))
 var pivot=smoothstep(.12,.5,spin)*(1.-smoothstep(.2,1.5,speed))
 var steps=maxf(smoothstep(.05,1.2,b.speed),pivot)
 if b.low() or b.state in ["kick","kick_up"] or (stomping and b.speed<=0.): steps=0.
 elif b.state in ["charge_up","roar","break"]: steps=pivot
 going=lerpf(going,steps,ease.call(14. if stomping else 7.))
 var run=smoothstep(4.5,9.,speed)
 var long=lerpf(4.1,6.6,run)+maxf(0.,speed-9.4)*.45
 # Short quick steps when it walks in on its hind legs
 if stomping: long=lerpf(2.,4.1,smoothstep(.5,4.5,speed))
 var duty=lerpf(.64,.4,run)-clampf((speed-9.4)*.012,0.,.07)
 var beat=speed/long+pivot*spin*.7
 phase=fposmod(phase+beat*dt,1.)
 # How far round it turns while a foot is down
 var round_=clampf(yawing*duty/maxf(beat,.4),-.8,.8)
 var turn=phase*TAU
 # Both front hooves come up slowly and go down all at once
 raise=stomp_lift(b) if stomping else 0.
 paw=lerpf(paw,1. if b.state=="charge_up" and b.t>b.LOCK and pivot<.4 else 0.,ease.call(7.))
 var up=1.-kneel
 var dip=going*(lerpf(-.2+.05*cos(turn*2.),-.34+.15*sin(turn*2.-.6),run))*up-.1*up
 var pitch=going*lerpf(.012*sin(turn*2.+.8),.04*cos(turn*2.-.5),run)*up
 var roll=going*lerpf(.035,.02,run)*sin(turn+.3)*up
 var arch=-going*lerpf(.01,.05,run)*cos(turn*2.)*up
 bones.set_bone_pose_position(index.body,at("body")+Vector3(-going*(1.-run)*.09*sin(turn+.3)*up,dip,0))
 bend("body",pitch,going*.03*cos(turn)*up,roll)
 bend("chest",arch,-going*.05*cos(turn)*up,-roll*.7)
 carry(b,dt,run,turn,tired,pitch+arch)
 # Everything a leg needs in one frame: standing at the Strider's feet, looking where it looks
 var home=Transform3D(Basis(Vector3.UP,yaw),Vector3(b.p.x,b.w.height(b.p.x,b.p.z),b.p.z))
 var inside=(b.rig.transform*transform).affine_inverse()
 var hips=bones.get_bone_pose(index.body)
 var ribs=hips*Transform3D(Basis(bones.get_bone_pose_rotation(index.chest)),at("chest")-at("body"))
 for i in 4:
  var l=limbs[i]
  var p=fposmod(phase-STEP[i],1.)
  var sweep=minf(duty*long,3.)*clampf(speed/1.3,0.,1.)
  var along=0.
  var stride=0.
  var lift=0.
  var foot=0.
  if p<duty: stride=.5-p/duty
  else:
   var u=(p-duty)/(1.-duty)
   stride=smoothstep(0.,1.,u)-.5+(duty-1.)/duty*u*(u-1.)*(2.*u-1.)
   var rise=sin(PI*(u+.12*u*(1.-u)))
   lift=rise*rise*lerpf(.5,1.05 if l.front else .85,run)
   foot=lerpf(.85,1.25,run)*smoothstep(.36,.9,u)
  along=stride*sweep
  foot-=lerpf(.85,1.25,run)*smoothstep(duty*lerpf(.7,.5,run),duty+.36*(1.-duty),p)
  foot*=going*.8
  var fold=folding(l,p,duty,run)*going
  var ball=(l.ankle+l.toe+Vector3(0,lift,-along)*going).rotated(Vector3.UP,stride*round_*going)
  if l.front:
   var high=raise*(1. if l.n=="fl" else .82)
   ball+=Vector3(0,1.75*high,-.55*high)
   foot-=.9*high
   fold-=1.35*high
   if l.n=="fr" and paw>.01:
    var k=fposmod(b.t*1.7,1.)
    var pick=pow(sin(PI*k),2.)*paw
    ball+=Vector3(0,.5*pick,(.75*cos(PI*2.*k)-.15)*paw)
    foot-=.6*pick
    fold-=.8*pick
  elif b.state in ["kick_up","kick"]:
   var coil=b.kick_power()
   var strike=coil*(1.-smoothstep(0.,.18,b.t) if b.state=="kick_up" else 1.)
   ball+=Vector3(0,.9*coil+.44*strike,2.38*strike-.43*coil)
   foot+=.74*strike
   fold+=.53*coil-.75*strike
  var parent=ribs if l.front else hips
  var frame=inside*home
  var stands=home*Vector3(ball.x,0,ball.z)
  var land=clampf(b.w.height(stands.x,stands.z)-home.origin.y,-1.1,1.1)
  stand(l,parent,frame,ball+Vector3.UP*land,foot,fold,along*going)
  # Lying down it folds like a cow: front shins back under it, hind feet flat beside the belly
  if kneel>.001:
   var was=[]
   for q in [l.i,l.j,l.k,l.m]: was.append(bones.get_bone_pose_rotation(q))
   var tuck=Vector3(ball.x*1.04,land+.15,-.45) if l.front else Vector3(ball.x*1.1,land+.93,.4)
   var rolled=-1.5 if l.front else 1.75
   var goal=parent.affine_inverse()*(frame*(tuck-Basis(Vector3.RIGHT,rolled)*l.toe))
   reach(l,goal-(l.root-at("chest" if l.front else "body")),0.)
   var above=parent.basis*Basis(bones.get_bone_pose_rotation(l.i)*bones.get_bone_pose_rotation(l.j))
   bones.set_bone_pose_rotation(l.k,(above.inverse()*frame.basis*Basis(Vector3.RIGHT,rolled)).orthonormalized().get_rotation_quaternion())
   bones.set_bone_pose_rotation(l.m,Quaternion(Vector3.RIGHT,-1.35 if l.front else -1.7))
   var n=0
   for q in [l.i,l.j,l.k,l.m]:
    bones.set_bone_pose_rotation(q,was[n].slerp(bones.get_bone_pose_rotation(q),smoothstep(0.,1.,kneel)))
    n+=1
  if fallen>.01:
   var to=([.25,-.35,-.3] if l.n=="fl" else [.6,-.8,-.7]) if l.front else ([-.1,-.2,.1] if l.n=="hl" else [-.4,.15,.35])
   for q in [[l.i,to[0]],[l.j,to[1]],[l.k,to[2]],[l.m,-.2]]:
    bones.set_bone_pose_rotation(q[0],bones.get_bone_pose_rotation(q[0]).slerp(Quaternion(Vector3.BACK,(-.42 if l.n[1]=="r" else .40) if q[0]==l.i else 0.)*Quaternion(Vector3.RIGHT,q[1]),fallen))

# Neck, head, jaw and tail
func carry(b,dt,run,turn,tired,steady):
 var ease=1.-exp(-dt*4.) if dt>0. else 1.
 hang=lerpf(hang,tired*(0. if b.low() else 1.),ease)
 var to=[-.12*run,-.1*run,.2*run]
 var gape=.05+tired*.12*(.5+.5*sin(breath))
 match b.state:
  "charge_up","charge": to=[-.72,-.42,.5]
  "stomp_up": to=[.3,.12,-.3]
  "roar","break":
   to=[.38,.28,-.18]
   gape=1.08
  "kick_up","kick": to=[-.52,-.34,.31]
  "square": to=[-.3,-.12,.3]
  "down": to=[-.72,-.68,1.55]
  "dead": to=[-.62,-.3,.25]
 if b.state in ["charge_up","charge","stomp_up"]: gape=.5
 elif b.state=="dead": gape=.35
 var alive=b.state!="dead"
 if b.state not in ["charge","charge_up","stomp_up","roar","break"]: to=[to[0]-hang*.22,to[1]-hang*.2,to[2]+hang*.22]
 for i in 3: bow[i]=lerpf(bow[i],to[i],ease)
 jaw=lerpf(jaw,gape,ease)
 var nod=going*.045*cos(turn*2.+.9)
 var look=sin(breath*.31)*.16*(1.-going*.6)*(1.-run) if alive else 0.
 var heave=sin(breath)*.03*(tired+b.pose_down) if alive else 0.
 bend("neck",bow[0]-steady*.6+nod+heave,look*.4+(.3*b.pose_dead))
 bend("neck2",bow[1]-steady*.3-heave*.5,look*.4+(.1*b.pose_dead))
 bend("head",bow[2]-nod,look*.6)
 bend("jaw",-jaw*.6)
 # The tail is a wet rope: it follows, late
 tail=lerpf(tail,clampf(speed*.045,0.,.5),1.-exp(-dt*2.) if dt>0. else 1.)
 var sway=going*.13*sin(turn-.7)+.03*sin(breath*.5)*(1. if alive else 0.)
 bend("tail1",-tail*.5+b.pose_down*-.25,sway)
 bend("tail2",-tail*.5+b.pose_down*-.5,sway*1.3)
 bend("tail3",-tail*.5+b.pose_down*-.45+going*.06*cos(turn*2.-1.5),sway*1.5)

# Bones with nothing holding them up: start from how the body fell, then let every limb drop to the ground
func lie(from):
 for i in bones.get_bone_count():
  bones.set_bone_pose_position(i,from.bones.get_bone_pose_position(i))
  bones.set_bone_pose_rotation(i,from.bones.get_bone_pose_rotation(i))
 for l in limbs:
  var upper=l.n[1]=="r"
  bend(l.n+"1",(.25 if upper else .05) if l.front else (-.35 if upper else -.05),0.,(-.5 if l.front else -.42) if upper else .36)
 # Lying on its side, a turn to the left is a drop to the ground
 bend("body",0.)
 bend("chest",0.)
 bend("neck",-.45,.42)
 bend("neck2",-.2,-.36)
 bend("head",.35,-.1)
 bend("tail1",-.2,-.5)
 bend("tail2",.1,.38)
 bend("tail3",.25,.1)
 bend("jaw",-.2)

# Everything you can walk into, as [end, end, thickness] in map coordinates, wherever the bones are now
func solid(bare=false,skinned=false):
 var to=get_parent().transform*transform
 var spot=func(n,off=Vector3.ZERO): return to*(bones.get_bone_global_pose(index[n])*off)
 var thin=.6 if bare else 1.
 var out=[
  [spot.call("chest",Vector3(0,-.08,-.8)),spot.call("body",Vector3(0,-.1,1.)),1.36 if not bare else 1.28],
  [spot.call("neck",Vector3(0,0,.3)),spot.call("neck2"),.78*thin],
  [spot.call("neck2"),spot.call("head"),.52*thin],
  [spot.call("head",Vector3(0,.3,-.25)),spot.call("head",Vector3(0,-1.55,-1.07)),.26],
  [spot.call("tail1"),spot.call("tail2"),.58*thin],
  [spot.call("tail2"),spot.call("tail3"),.36*thin],
  [spot.call("tail3"),spot.call("tail3",Vector3(0,-.38,.84)),.18*thin]]
 # Flesh the bones don't have: shoulders, hips and fans. The tall slate only matters lying down, and comes off with the hide
 if not bare:
  out.append([spot.call("chest",Vector3(-.75,-.05,-.8)),spot.call("chest",Vector3(.75,-.05,-.8)),1.14])
  out.append([spot.call("body",Vector3(-.75,-.05,1.4)),spot.call("body",Vector3(.75,-.05,1.4)),1.1])
  if not skinned: out.append([spot.call("chest",Vector3(0,1.6,-1.1)),spot.call("chest",Vector3(0,2.1,1.1)),.62])
  # The fans: the spine in front and two ribs
  for m in [-1.,1.]:
   for q in [[Vector3(.21*m,.44,-.23),Vector3(.89*m,1.82,.72)],[Vector3(.39*m,.64,-.08),Vector3(1.28*m,1.03,1.03)],[Vector3(.49*m,.4,0),Vector3(1.34*m,.43,1.01)]]:
    out.append([spot.call("head",q[0]),spot.call("head",q[1]),.17])
 for l in limbs:
  var knee=spot.call(l.n+"2")
  var hock=spot.call(l.n+"3")
  var ankle=spot.call(l.n+"4")
  out.append([spot.call(l.n+"1"),knee,.56*thin])
  out.append([knee,hock,.45*thin])
  out.append([hock,ankle,.42*thin])
  # The foot: a pad under the ankle, and toes spread to either side in front of it
  var pad=l.ankle+l.toe-l.fetlock+Vector3(0,.25,.1)
  out.append([ankle,spot.call(l.n+"4",pad),.55])
  for m in [-.24,.24]: out.append([spot.call(l.n+"4",pad),spot.call(l.n+"4",pad+Vector3(m,-.05,-.46)),.32])
 return out

# Where the skull is right now, in map coordinates
func crown(): return get_parent().transform*transform*(bones.get_bone_global_pose(index.head)*Vector3(0,.25,-.35))

# A hoof goes down twice a stride at the front; that is the beat you hear
func beat(): return int(floor(phase*2.+.5))
