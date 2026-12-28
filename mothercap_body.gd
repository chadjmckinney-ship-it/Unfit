extends Node3D
# Old Mother Cap's body: her bones, her skin, and how she stands when nothing is happening. Everything in here is in
# sculpted metres, facing -Z, and stands her SIZE times that. It decides nothing.
const FORM=preload("res://models/mothercap.res")
const SHADE=preload("res://mothercap.gdshader")
const SIZE=5.
# A limb has just struck: where its tip is in the world, whether it drove into the ground (a slam) or went across (a sweep),
# and which side it came from, 1 her right and -1 her left
signal landed(at,slammed,side)
# The bark plates over the heart, topmost first. Each turns on a hinge down its outer edge, which comes with the model.
# They lie over one another, so the top one has to lift before the next can
const LIDS=["lido","lidp","lidr","lidq"]
static var paint
static var shell
var bones
var body
var index={}
var rest=[]
var breath:=0.
# 0 shut over the heart, 1 open
var open:=1.
# How alive each cap is: the great one, her right, her left
var caps:=Vector3.ONE
var flash:=0.
var heart:=1.
# How brightly she burns altogether: low in her sleep
var lit:=1.
# 0 asleep, limbs laid round her feet like any other root, 1 reared up and ready
var awake:=1.
# Breath held: 1 full, -1 let go
var lungs:=0.
# 1 when there is nobody she can reach: shut tight, limbs crossed over her heart, nothing gets through
var shut:=0.
var guard:=0.
# Given up: limbs down, caps hanging
var spent:=0.
# Emptied out by a great breath: her limbs lie where they fell until she has some more
var slack:=0.
var drained:=0.
# Down to her last cap: how far the light has burned through the cracks in her bark, and how fast her limbs go
var mad:=0.
# Cut up after she is dead: the heart taken out of her, and her bark stripped as high as a man can reach
var hollow:=0.
var bare:=0.
var pace:=1.
# The warning that runs from her heart out along a limb before it strikes: how far it has got on her right and her left
var tell:=Vector2.ZERO
# Where she is in her heartbeat. It quickens as her caps go out
var throb:=0.
var hinge={}
# What she lights up round her: under the great cap, and in front of the heart
var above
var ember

static func skin():
 if not paint:
  var pics=FORM.get_meta("skin")
  paint=ShaderMaterial.new()
  paint.shader=SHADE
  paint.set_shader_parameter("paint",ImageTexture.create_from_image(pics[0]))
  paint.set_shader_parameter("relief",ImageTexture.create_from_image(pics[1]))
  paint.set_shader_parameter("close",grain())
 return paint
# Her standing still, for walking into and between
static func solid():
 if not shell: shell=preload("res://surface_collision.gd").from_faces(Transform3D(Basis.from_scale(Vector3.ONE*SIZE),Vector3.ZERO)*FORM.get_meta("solid"))
 return shell
# Fine bark for standing right up against her
static func grain():
 var n=FastNoiseLite.new()
 n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 n.frequency=.024
 n.fractal_octaves=5
 n.fractal_type=FastNoiseLite.FRACTAL_RIDGED
 var im=n.get_seamless_image(256,256,false,false,.2)
 im.generate_mipmaps()
 return ImageTexture.create_from_image(im)

func _init():
 scale=Vector3.ONE*SIZE
 bones=Skeleton3D.new()
 add_child(bones)
 for b in FORM.get_meta("bones"):
  var i=bones.add_bone(b[0])
  index[b[0]]=i
  var p=Vector3(b[2][0],b[2][1],b[2][2])
  rest.append(p)
  if b.size()>3: hinge[b[0]]=[Vector3(b[3][0],b[3][1],b[3][2]),float(b[3][3])]
  if b[1]>=0: bones.set_bone_parent(i,int(b[1]))
  bones.set_bone_rest(i,Transform3D(Basis(),p-(rest[b[1]] if b[1]>=0 else Vector3.ZERO)))
 bones.reset_bone_poses()
 for n in 2: limbs.append(Limb.new(self,n))
 body=MeshInstance3D.new()
 body.mesh=FORM
 body.material_override=skin()
 body.extra_cull_margin=.6
 bones.add_child(body)
 body.skin=bones.create_skin_from_rest_transforms()
 body.skeleton=NodePath("..")
 above=light(Color("8feadb"),3.4,Vector3(0,1.34,-.62))
 ember=light(Color("ff8f2e"),1.5,Vector3(0,.46,-.86))
 pose(0.)
func light(tint,reach,where):
 var l=OmniLight3D.new()
 l.light_color=tint
 l.omni_range=reach*SIZE
 l.omni_attenuation=1.3
 l.light_specular=.2
 l.position=where
 add_child(l)
 return l
func at(id): return rest[index[id]]
func bend(id,x,y,z): bones.set_bone_pose_rotation(index[id],Quaternion.from_euler(Vector3(x,y,z)))
func swell(id,k:Vector3): bones.set_bone_pose_scale(index[id],k)

# Weight that follows late and swings past before it settles: x tips her forward, z to her right
class Sway:
 var now:=Vector3.ZERO
 var speed:=Vector3.ZERO
 var stiff:=14.
 var drag:=3.
 func _init(k,c):
  stiff=k
  drag=c
 func step(goal,dt):
  var left=dt
  while left>0.:
   var h=minf(left,.02)
   speed+=((goal-now)*stiff-speed*drag)*h
   now+=speed*h
   left-=h
  return now
var trunk=Sway.new(16.,5.5)
var top=Sway.new(11.,2.6)
var sides=[Sway.new(24.,3.2),Sway.new(21.,3.)]
var lean:=Vector3.ZERO
var lid:=1.
var held:=0.
var limbs=[]
var sting:=0.

# One thorned limb. Everything is worked out as if on her right, then turned over for her left. Lines are in sculpted
# metres: a limb's eight bones are bent to lie along one, and drawn out a little when it has far to go.
class Limb:
 const JOINTS=8
 const LONGEST=1.42
 var her
 var side
 var ids=[]
 var joints=[]
 var steps=[]
 var long:=0.
 var ready
 var asleep
 var down
 var crossed
 # What it is doing: [when, pose, how it gets there], and how far through it is
 var track=[]
 var clock:=0.
 var from
 var last
 var strike:=0.
 var struck:=false
 var heavy:=false
 var news:=false
 var shape
 func _init(h,n):
  her=h
  side=n
  var s="rl"[n]
  for i in JOINTS:
   ids.append(her.index["w%s%d"%[s,i]])
   joints.append(turned(her.rest[ids[i]]))
  joints.append(Vector3(.800,1.755,-.350))
  var a=[]
  for i in JOINTS:
   steps.append(joints[i+1]-joints[i])
   long+=steps[i].length()
   a.append(aim(steps[i],a[i-1] if i else Vector2(1.6,.2)))
  ready={"a":a,"k":1.}
  asleep=lay([[.92,.90,.13],[1.20,.66,.20],[1.36,.30,.20],[1.52,.10,.08],[1.60,.055,-.16],[1.52,.04,-.42],[1.36,.03,-.62]],ready)
  down=lay([[.90,.84,.02],[1.18,.60,-.10],[1.42,.26,-.26],[1.60,.08,-.52],[1.62,.05,-.86],[1.46,.04,-1.15]],ready)
  # One limb over the other, not through it
  var up=.0 if side==0 else .27
  crossed=lay([[.88,.90,-.16],[.93,.74+up*.5,-.56],[.68,.50+up,-.98],[.30,.42+up,-1.13],[-.08,.44+up,-1.10],[-.40,.50+up,-.98]],ready)
  from=ready
  last=ready
  shape=ready
 func turned(p): return Vector3(p.x if side==0 else -p.x,p.y,p.z)
 # Bearing from straight ahead towards her side, and climb, which may go on past upright. Kept near what came before
 func aim(d,like):
  d=d.normalized()
  var y=atan2(d.x,-d.z)
  var p=asin(clampf(d.y,-1.,1.))
  var best=null
  for q in [Vector2(y,p),Vector2(y+PI,PI-p),Vector2(y-PI,PI-p)]:
   for turn in [-TAU,0.,TAU]:
    for over in [-TAU,0.,TAU]:
     var c=q+Vector2(turn,over)
     if best==null or c.distance_to(like)<best.distance_to(like): best=c
  return best
 func frame(a): return Basis(Vector3.UP,-a.x)*Basis(Vector3.RIGHT,a.y)
 func span(through):
  var q=[joints[0]]+through
  var sum=0.
  for i in q.size()-1:
   var a=q[maxi(i-1,0)] if i else q[0]*2.-q[1]
   var d=q[i+2] if i+2<q.size() else q[i+1]*2.-q[i]
   var was=q[i]
   for k in 14:
    var p=q[i].cubic_interpolate(q[i+1],a,d,(k+1.)/14.)
    sum+=p.distance_to(was)
    was=p
  return sum
 func lay(through,like):
  var q=[joints[0]]
  for p in through: q.append(p if p is Vector3 else Vector3(p[0],p[1],p[2]))
  var line=[q[0]]
  var far=[0.]
  for i in q.size()-1:
   var a=q[maxi(i-1,0)] if i else q[0]*2.-q[1]
   var d=q[i+2] if i+2<q.size() else q[i+1]*2.-q[i]
   for k in 14:
    line.append(q[i].cubic_interpolate(q[i+1],a,d,(k+1.)/14.))
    far.append(far[-1]+line[-1].distance_to(line[-2]))
  var k=clampf(far[-1]/long,.92,LONGEST)
  var spot=q[0]
  var gone=0.
  var got=[]
  for i in JOINTS:
   gone+=steps[i].length()*k
   var j=1
   while j<line.size()-1 and far[j]<gone: j+=1
   var next=line[j-1].lerp(line[j],(gone-far[j-1])/maxf(1e-4,far[j]-far[j-1]))
   got.append(aim(next-spot,like.a[i]))
   spot=next
  return {"a":got,"k":k}
 func base(i):
  var w=clampf(her.awake*1.7-(1.-i/7.)*0.-(i/7.)*.7,0.,1.)
  w=smoothstep(0.,1.,w)
  var a=asleep.a[i].lerp(ready.a[i],w)
  var k=lerpf(asleep.k,1.,smoothstep(0.,1.,her.awake))
  if her.guard>0.:
   var c=smoothstep(0.,1.,clampf(her.guard*1.35-i/7.*.35,0.,1.))
   a=a.lerp(crossed.a[i],c)
   k=lerpf(k,crossed.k,c)
  var low=maxf(her.spent,her.drained*.92)
  if low>0.:
   var v=smoothstep(0.,1.,clampf(low*1.5-i/7.*.5,0.,1.))
   a=a.lerp(down.a[i],v)
   k=lerpf(k,down.k,v)
  return [a,k]
 func ease_(x,how):
  match how:
   "fall": return pow(x,2.3)
   "out": return 1.-pow(1.-x,2.6)
   "even": return x
  return smoothstep(0.,1.,x)
 # Where bone i is at a moment of the track. The base pose stands in for null, and may itself be moving
 func along(i,t):
  var was=[from.a[i],from.k]
  var then=0.
  for step in track:
   var goal=base(i) if step[1]==null else [step[1].a[i],step[1].k]
   if t<step[0]:
    var x=ease_(clampf((t-then)/maxf(.001,step[0]-then),0.,1.),step[2])
    return [was[0].lerp(goal[0],x),lerpf(was[1],goal[1],x)]
   was=goal
   then=step[0]
  return was
 func go(steps_,hit):
  from={"a":last.a.duplicate(),"k":last.k}
  track=steps_
  clock=0.
  strike=hit
  struck=false
 func busy(): return not track.is_empty()
 func tick(dt,breath):
  clock+=dt*her.pace
  if busy() and clock>track[-1][0]+.35: track=[]
  if busy() and not struck and clock>=strike:
   struck=true
   news=true
   if heavy: her.jar(1. if side==0 else -1.)
  var a=[]
  var k=0.
  # The tip runs a little behind the shoulder
  for i in JOINTS:
   var got=along(i,clock-i*LATE/7.) if busy() else base(i)
   a.append(got[0])
   k+=got[1]/JOINTS
  last={"a":a.duplicate(),"k":k}
  # Never quite still, but only just, and hardly at all asleep
  var calm=lerpf(.12,1.,her.awake)*(1.-.75*her.spent)*(.35 if busy() else 1.)
  var k2=1. if side==0 else -1.3
  for i in JOINTS:
   var far=(i+1.)/JOINTS
   a[i]+=Vector2(sin(breath*1.05-i*.62+k2*2.),sin(breath*1.35-i*.70+k2))*(.010+.055*far)*calm
   a[i]+=Vector2(sin(her.sting*31.-i*.9),sin(her.sting*27.-i*.8+k2))*.16*far*her.sting
  shape={"a":a,"k":k}
  var before=Quaternion()
  for i in JOINTS:
   var turn=(frame(a[i])*frame(ready.a[i]).inverse()).get_rotation_quaternion()
   var local=before.inverse()*turn
   before=turn
   her.bones.set_bone_pose_rotation(ids[i],local if side==0 else Quaternion(local.x,-local.y,-local.z,local.w))
   if i: her.bones.set_bone_pose_position(ids[i],(her.rest[ids[i]]-her.rest[ids[i-1]])*k)
 # Where the limb runs now, shoulder to tip, on her own side, in sculpted metres
 func line():
  var p=joints[0]
  var got=[turned(p)]
  for i in JOINTS:
   p+=frame(shape.a[i])*frame(ready.a[i]).inverse()*steps[i]*shape.k
   got.append(turned(p))
  return got

func limb(s): return limbs[0 if s>0 else 1]
# How far the tip runs behind the shoulder
const LATE=.077
# The thorned tip comes over from above and drives into the ground at a spot, in her own metres. It sticks there a while
# Seconds from the first twitch to the blow. Quick: the light along the limb is the warning
const SLAM=.92
func slam(s,spot:Vector3,stuck=1.4):
 var l=limb(s)
 var t=Vector3(spot.x*signf(s),spot.y,spot.z)/SIZE
 var o=l.joints[0]
 var flat=Vector3(t.x-o.x,0,t.z-o.z)
 # It can only reach so far, and not in under itself
 t=Vector3(o.x,t.y,o.z)+flat.normalized()*clampf(flat.length(),.80,1.62)
 # Out past her side cap and its stem, up as high as the length of the limb needs, and down
 var arc=func(up):
  var e=o.lerp(t,.42)
  # The nearer to straight ahead, the further round the cap it has to go
  var round_=smoothstep(1.5,.9,t.x)
  e=Vector3(maxf(e.x,.92*round_),.98+up*.75,e.z)
  var f=o.lerp(t,.80)
  return [Vector3(.82,.935,o.z-.13*round_),e,Vector3(f.x+.10*round_,t.y+.56+up*.55,f.z),t+Vector3(0,-.07,0)]
 var low=0.
 var high=1.5
 for i in 12:
  var mid=(low+high)*.5
  if l.span(arc.call(mid))<l.long*1.12: low=mid
  else: high=mid
 var line=arc.call(low)
 var raised=l.lay([[.95,1.0,.08],[1.30,1.20,.10],[1.52,1.58,.12],[1.56,2.00,.08],[1.42,2.34,-.04],[1.20,2.48,-.24]],l.ready)
 var higher=l.lay([[.95,1.0,.10],[1.29,1.21,.16],[1.52,1.60,.24],[1.58,2.05,.26],[1.46,2.44,.18],[1.24,2.64,.0]],raised)
 var away=Vector3(t.x-o.x,0,t.z-o.z).normalized()
 var over=l.lay([[.96,1.0,.0],line[1]+Vector3(.20,.10,.04),o.lerp(t,.72)+Vector3(.22,1.05,0),t+away*.12+Vector3(.10,1.10,0)],raised)
 var hit=l.lay(line,over)
 var tug=l.lay([line[0],line[1]+Vector3(.02,.09,.02),line[2]+Vector3(.03,.10,.03),t+Vector3(0,-.05,0)],hit)
 var free=l.lay([[.93,.97,-.02],line[1]+Vector3(.14,.06,.02),line[2]+Vector3(.14,.22,.0),t+Vector3(.10,.62,.0)],tug)
 var w=SLAM-LATE
 var h=SLAM+stuck
 l.go([[.10,curled(l),"soft"],[.36,raised,"out"],[w-.26,higher,"out"],[w-.12,over,"fall"],[w,hit,"even"],[SLAM+stuck*.50,hit,"even"],[SLAM+stuck*.62,tug,"out"],[SLAM+stuck*.70,hit,"soft"],[SLAM+stuck*.84,tug,"out"],[h,free,"out"],[h+.38,aside(l,free),"soft"],[h+.72,curled(l),"soft"],[h+1.0,null,"soft"]],SLAM)
 l.heavy=true
# As she rests, only a stride further out, so the tip goes round the edge of the big cap and not through it
func curled(l): return l.lay([[.96,1.0,.05],[1.24,1.12,-.05],[1.46,1.34,-.15],[1.50,1.58,-.23],[1.40,1.74,-.29],[1.24,1.78,-.33],[1.11,1.71,-.35]],l.ready)
# Held out to her side, clear of the cap, on its way back up
func aside(l,like): return l.lay([[.97,1.03,-.08],[1.32,1.10,-.26],[1.62,1.24,-.44],[1.80,1.52,-.56],[1.76,1.82,-.60]],like)
# Drawn back low, then across the front of her at a man's waist
const SWEEP=[.74,1.04]
func sweep(s):
 var l=limb(s)
 var back=l.lay([[.93,.98,.20],[1.26,.80,.44],[1.52,.50,.66],[1.68,.32,.94],[1.66,.32,1.24]],l.ready)
 var further=l.lay([[.92,.98,.24],[1.22,.80,.52],[1.44,.52,.80],[1.52,.34,1.10],[1.40,.34,1.38]],back)
 var out=l.lay([[.96,1.0,.06],[1.32,.74,.12],[1.60,.36,.16],[1.90,.22,.16],[2.24,.19,.12]],back)
 var half=l.lay([[.96,1.0,-.05],[1.30,.76,-.32],[1.52,.38,-.64],[1.72,.22,-.98],[1.90,.19,-1.30]],out)
 var front=l.lay([[.94,.98,-.12],[1.16,.78,-.56],[1.18,.40,-1.0],[1.05,.22,-1.42],[.86,.19,-1.78]],half)
 var across=l.lay([[.90,.96,-.18],[.94,.76,-.74],[.70,.40,-1.18],[.30,.24,-1.42],[-.12,.21,-1.52]],front)
 l.go([[.34,back,"out"],[.58,further,"out"],[.68,out,"fall"],[.76,half,"even"],[.84,front,"even"],[.97,across,"out"],[1.10,across,"even"],[1.50,aside(l,half),"soft"],[1.86,curled(l),"soft"],[2.14,null,"soft"]],SWEEP[0])
 l.heavy=false
# Up it goes, high and shaking, and stays there while she roars
func rear(s):
 var l=limb(s)
 var up=l.lay([[.95,1.0,.08],[1.30,1.20,.10],[1.52,1.58,.12],[1.56,2.00,.08],[1.42,2.34,-.04],[1.20,2.48,-.24]],l.ready)
 var higher=l.lay([[.95,1.0,.10],[1.31,1.21,.12],[1.60,1.60,.14],[1.80,2.05,.10],[1.92,2.46,-.02],[1.90,2.80,-.22]],up)
 var forward=l.lay([[.95,1.0,.02],[1.33,1.20,-.04],[1.66,1.54,-.14],[1.88,1.96,-.30],[1.94,2.36,-.50],[1.80,2.66,-.72]],higher)
 l.go([[.55,up,"out"],[.85,higher,"out"],[1.15,forward,"soft"],[1.45,higher,"soft"],[1.75,forward,"soft"],[2.05,higher,"soft"],[2.6,aside(l,higher),"soft"],[2.95,curled(l),"soft"],[3.25,null,"soft"]],99.)
 l.heavy=false
# Knocked back the way it came
func bounce(s):
 var l=limb(s)
 var flung=l.lay([[.95,1.0,.10],[1.32,1.05,.22],[1.64,1.10,.34],[1.92,1.24,.40],[2.10,1.46,.38]],l.ready)
 l.go([[.16,flung,"out"],[.55,flung,"even"],[1.0,aside(l,flung),"soft"],[1.4,curled(l),"soft"],[1.7,null,"soft"]],0.)
 l.struck=true
 l.heavy=false
# Something got through to the heart
func hurt(much=1.):
 sting=much
 top.speed+=Vector3(-.55,0,randf_range(-.25,.25))*much
 trunk.speed+=Vector3(-.16,0,0)*much
 for c in sides: c.speed+=Vector3(-.5,0,randf_range(-.6,.6))*much
# The ground taking a blow, or a cap letting go
func jar(s,much=1.):
 trunk.speed+=Vector3(.10,0,-.10*s)*much
 top.speed+=Vector3(.34,0,-.30*s)*much
 for c in sides: c.speed+=Vector3(.45,0,-.35*s)*much

# Two knocks close together, then a rest
static func thump(t):
 var x=fposmod(t,1.)
 return exp(-pow((x-.12)/.07,2.))+.6*exp(-pow((x-.36)/.09,2.))

func pose(dt):
 breath+=dt
 sting=maxf(0.,sting-dt*1.7)
 guard=move_toward(guard,shut,dt*(2.6 if shut>guard else 1.3))
 drained=move_toward(drained,slack,dt*(1.5 if slack>drained else 1.1))
 var fold=smoothstep(0.,1.,guard)
 held=lerpf(held,lungs,1.-exp(-dt*3.2))
 lid=move_toward(lid,open,dt*(7. if open<lid else 1.6)) if dt>.02 or lid!=open else open
 var life=lerpf(.45,1.,awake)
 # Rooted: a few degrees is all the rest of her ever gives. She leans into what a limb is doing
 lean=Vector3.ZERO
 for l in limbs:
  var s=1. if l.side==0 else -1.
  if not l.busy(): continue
  if l.strike>50.: lean+=Vector3(-.022,0,.004*sin(l.clock*19.))
  elif not l.struck: lean+=Vector3(-.018,0,-.030*s)*smoothstep(0.,1.,l.clock/.6)
  else: lean+=Vector3(.030,0,.026*s)*(1.-smoothstep(l.strike+.3,l.track[-1][0],l.clock))
 # Her warning runs out along the limb while it gathers itself, and drains back once it has struck
 for l in limbs:
  var go=smoothstep(0.,1.,l.clock/(l.strike*.80))*1.06 if l.busy() and not l.struck else maxf(0.,(tell.x if l.side==0 else tell.y)-dt*1.5)
  if l.side==0: tell.x=go
  else: tell.y=go
 var a=trunk.step(lean+Vector3(.045*spent+.030*drained-.012*held,0,0),dt)
 var b=top.step(lean*1.5+Vector3(.085*spent+.060*drained+.05*fold-.03*held,0,0),dt)
 bend("trunk",a.x*-1.+.006*sin(breath*.41)*life,.008*sin(breath*.27)*life,-a.z+.009*sin(breath*.33)*life)
 bend("neck",a.x*-.6+.008*sin(breath*.41-.5)*life,0.,-a.z*.6+.010*sin(breath*.33-.6)*life)
 bend("crown",-b.x+.014*sin(breath*.62)*life,0.,-b.z+.012*sin(breath*.47+1.)*life)
 var slow=sin(breath*.9)*(1.-absf(held))*life
 swell("trunk",Vector3(1.+.030*held,1.,1.+.030*held))
 swell("crown",Vector3(1.+.010*slow+.030*held-.10*fold,1.-.014*slow+.050*held-.03*fold,1.+.010*slow+.030*held-.10*fold))
 var n=0
 for q in ["r","l"]:
  var k=1. if n==0 else -1.
  var c=sides[n].step(lean*1.2+Vector3(.16*spent+.10*drained+.14*fold-.05*held,0,.05*spent*k),dt)
  bend("s%s2"%q,-c.x*.4+.014*sin(breath*.7+k)*life,0.,-c.z*.4+.016*sin(breath*.55+k*1.3)*life)
  bend("cap"+q,-c.x+.022*sin(breath*.7-.6+k)*life,0.,-c.z+.020*sin(breath*.55-.7+k*1.3)*life)
  swell("cap"+q,Vector3.ONE*(1.+.012*sin(breath*.9-.9)*life+.035*held-.08*fold))
  n+=1
 for l in limbs:
  l.tick(dt,breath)
  if l.news:
   l.news=false
   landed.emit(to_global(l.line()[-1]),l.heavy,1 if l.side==0 else -1)
 for i in LIDS.size():
  var turn=hinge[LIDS[i]]
  bones.set_bone_pose_rotation(index[LIDS[i]],Quaternion(turn[0],turn[1]*smoothstep(0.,1.,clampf(lid*1.36-i*.12,0.,1.))))
 # In beats: slow asleep, and quicker with every cap she has lost
 throb+=dt*lerpf(.30,.62+.36*(3.-caps.x-caps.y-caps.z)+.5*sting+.35*mad,awake)*(1.-.45*spent)
 var beat=thump(throb)
 swell("heart",Vector3.ONE*(1.+.035*beat+.05*held)*maxf(.02,1.-hollow))
 # Shut, she goes nearly dark
 var glow=lit*(1.-.82*fold)
 above.light_color=Color("8feadb").lerp(Color("ffa355"),mad*.75)
 above.light_energy=.7*glow*(.86+.14*sin(breath*.9))*(caps.x*.6+caps.y*.2+caps.z*.2)*(1.+flash)
 ember.light_energy=1.3*heart*lerpf(.45,1.,glow)*lerpf(.12,1.,lid)*(.8+.2*beat)
 for v in [["caps",caps],["flash",flash],["heart",heart*lerpf(.45,1.,glow)],["lids",lid],["lit",glow],["tell",tell],["mad",mad*glow],["bare",bare],["throb",fposmod(throb,64.)]]: body.set_instance_shader_parameter(v[0],v[1])
