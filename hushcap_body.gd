extends "res://capwood_beast.gd"
# How the Hushcap stands, walks, swings and folds itself away. Everything in here is in sculpted metres, and the
# game stands it 2.26 times that. hushcap.gd says what it is doing; nothing in here moves it about.
# Hands and feet are given a place to be, and the arms and legs work out how to get there.

# Seconds to stand up, and to fold down again
const RISE=1.15
const SINK=2.4
# How much of a stride each foot stays down
const DUTY=.63
const DIGITS=["i","m","p","t"]
# The arm it is swinging with, 1 for the right, and how far through: 0 to 1 drawing back, to 2 sweeping, to 3 recovering. -1 is not at all
var arm:=1.
var blow:=-1.
# The stomp: 0 to 1 the foot goes up, hangs there and comes down, landing at 1. To 2 it is stuck, and has to be pulled out.
# Then which foot, 1 for the right, and where its ankle lands. -1 is not at all
var stamp:=-1.
var heel:=1.
var mark:=Vector3.ZERO
# Knocked back after a parry, 0 to 1 through it. -1 is not at all
var reel:=-1.
# How far through falling down dead it is, and how much of the glow it has left
var fallen:=0.
var glow:=1.
# Counts every foot that comes down, so the ground can answer
var steps:=0
var chains={}
# Where everything is just now: hips, hands, and how hard the cap is swinging behind them
var hips=[]
var hands=[]
var turned=[]
var flop:=Vector3.ZERO
var flap:=Vector3.ZERO
var was:=Vector3.ZERO
var roots=[]
var flinch:=0.
var feet=[true,true]

func setup(kind):
 super.setup(kind)
 for s in ["l","r"]:
  chains["f"+s]=link("f%s1"%s,"f%s2"%s,"f%s3"%s)
  chains["h"+s]=link("h%s1"%s,"h%s2"%s,"h%s3"%s)
 for i in 7:
  var p=at("root%d"%i)
  roots.append(Vector3(p.x,0,p.z-.03).normalized())
 shown=display
 pose(0.)
func link(a,b,c):
 var u=at(b)-at(a)
 var v=at(c)-at(b)
 var h=u.cross(v).normalized()
 return {"i":index[a],"j":index[b],"k":index[c],"roll":0.,"la":u.length(),"lb":v.length(),"one":Basis(u.normalized(),h,u.normalized().cross(h)).inverse(),"two":Basis(v.normalized(),h,v.normalized().cross(h)).inverse()}
# Puts the end of an arm or leg at a spot, bending toward the pole, with the hand or foot turned as asked
func grip(l,to:Vector3,pole:Vector3,end:Basis):
 var parent=bones.get_bone_global_pose(bones.get_bone_parent(l.i))
 var root=parent*bones.get_bone_pose_position(l.i)
 var way_=to-root
 var full=l.la+l.lb
 var d=clampf(way_.length(),absf(l.la-l.lb)+.03,full*2.)
 # Ease into a straight limb; a hard stop makes the joint snap
 if d>full*.93: d=full*(.995-.065*exp(-(d/full-.93)/.065))
 var line=way_.normalized()
 var side_=(pole-line*pole.dot(line)).normalized()
 var a=acos(clampf((l.la*l.la+d*d-l.lb*l.lb)/(2.*l.la*d),-1.,1.))
 var u=line*cos(a)+side_*sin(a)
 var v=(line*d-u*l.la).normalized()
 var h=u.cross(v).normalized()
 var one=Basis(u,h,u.cross(h))*l.one
 var two=Basis(v,h,v.cross(h))*l.two
 # When the wrist has to roll over, the whole arm shares the turn, or it wrings like a cloth
 var q=(two.inverse()*end).get_rotation_quaternion()
 var axis=(two.inverse()*v).normalized()
 var roll=2.*atan2(Vector3(q.x,q.y,q.z).dot(axis),q.w)
 roll=wrapf(roll,l.roll-PI,l.roll+PI)
 l.roll=clampf(roll,-2.9,2.9)
 one=Basis(u,l.roll*.24)*one
 two=Basis(v,l.roll*.66)*two
 bones.set_bone_pose_rotation(l.i,(parent.basis.orthonormalized().inverse()*one).get_rotation_quaternion())
 bones.set_bone_pose_rotation(l.j,(one.inverse()*two).get_rotation_quaternion())
 bones.set_bone_pose_rotation(l.k,(two.inverse()*end).get_rotation_quaternion())
# A hand with its fingers pointing one way and the back of it facing another
func palm(fingers:Vector3,back:Vector3,k):
 var f=fingers.normalized()
 var o=(back-f*back.dot(f)).normalized()
 var o0=Vector3(.62*k,0,-.78).normalized()
 var f0=Vector3.DOWN
 return Basis(f,o,f.cross(o))*Basis(f0,o0,f0.cross(o0)).inverse()

func follow(c,dt,_open):
 var dead=c.state=="dead"
 if dead: fallen=move_toward(fallen,1.,dt/1.5)
 var now=c.global_rotation.y
 if faced!=null and dt>0.: coming=lerpf(coming,clampf(angle_difference(faced,now)/dt,-4.,4.),1.-exp(-dt*8.))
 faced=now
 # Turning on the spot takes steps too
 var pace=0. if dead or shown<.95 else maxf(c.pace/stands,absf(coming)*.24)
 speed=lerpf(speed,pace,1.-exp(-dt*7.))
 going=lerpf(going,1. if pace>.05 else 0.,1.-exp(-dt*5.))
 if last!=null:
  var moved=c.global_basis.inverse()*(c.global_position-last)
  moved.y=0.
  if moved.length()>.002: heading=heading.lerp(moved.normalized(),1.-exp(-dt*6.))
 last=c.global_position
 flinch=c.knock
 tilt(c,dt)
 pose(dt,speed,0.,c.head.rotation if c.head else Vector3.ZERO,dead)
 if c.head: c.head.position=bones.get_bone_global_pose(index.head).origin*stands

func pose(dt,_pace=0.,_open=0.,look=Vector3.ZERO,dead=false):
 if chains.is_empty(): return
 if not dead: breath+=dt*1.7
 shown=move_toward(shown,clampf(display,0.,1.),dt/(RISE if display>shown else SINK)) if not dead else move_toward(shown,1.,dt/.6)
 var up=smoothstep(.18,.88,shown)
 var fold=1.-up
 # ---- walking ----
 var long=lerpf(.80,1.28,smoothstep(.15,.95,speed))
 phase=fposmod(phase+speed*dt/long,1.)
 var turn=TAU*(phase-DUTY*.5)
 var stamping=smoothstep(0.,.10,stamp)*(1.-smoothstep(1.9,2.,stamp)) if stamp>=0. and not dead else 0.
 var walk=going*up*(1.-stamping)
 var side=cos(turn)*walk
 var lead=sin(turn)*walk
 # Hips: across, up, along. Then lean, twist and tip of the hips, and the same again for the chest
 var want=[-.060*side,-.075*walk+.020*cos(turn*2.)*walk,0.,-.05*walk,.10*lead,-.045*side,-.06*walk+.018*sin(breath)+.02*cos(turn*2.+.6)*walk,-.24*lead,.060*side]
 var quick=7.
 # Standing still it is never quite still: the weight goes slowly from one foot to the other
 want[0]+=.022*sin(breath*.31)*up*(1.-walk)
 want[5]+=.014*sin(breath*.31)*up*(1.-walk)
 var reachs=[]
 var spin=[]
 var bow=[]
 var curl=[.16,.16]
 var splay=0.
 for i in 2:
  var k=-1. if i==0 else 1.
  # Arms hang from wherever the shoulders are, and swing against the legs a beat late
  var lag=sin(turn-.45)*walk*k
  reachs.append(Vector3(k*(.285+.02*walk),-.795+.03*absf(lag),-.03+.21*lag-.02*sin(breath*.5+i)))
  bow.append(Vector3(k*.35,0,1.))
  spin.append(Basis(Vector3.RIGHT,-.30*lag))
 # ---- a stump ----
 if fold>0. and not dead:
  # It breathes: one slow swell every seven seconds
  var swell=sin(breath*.52)
  var push=sin(PI*smoothstep(.10,.95,shown))
  want=[.0,lerpf(want[1],-.665+.006*swell,fold),lerpf(want[2],.050,fold),lerpf(want[3],-.08,fold)-.34*push,want[4]*up+.16*push,want[5]*up-.05*push,lerpf(want[6],-.08+.014*swell,fold)-.24*push,want[7]*up+.20*push,want[8]*up]
  quick=60.
 # ---- a swing ----
 var other=0 if arm>0. else 1
 var mine=1-other
 var draw_=0.
 var sweep=0.
 if blow>=0. and not dead:
  draw_=smoothstep(0.,.8,blow)*(1.-smoothstep(1.,1.25,blow))
  sweep=clampf(blow-1.,0.,1.)
  var fast=sweep*sweep*(3.-2.*sweep)
  var done=smoothstep(2.,3.,blow)
  var low=smoothstep(.55,1.35,blow)*(1.-done)
  var round_=lerpf(-1.,1.05,fast)*smoothstep(0.,.8,blow)*(1.-done)
  want[0]+=arm*(.10*draw_-.08*low*fast)
  want[1]-=.06*draw_+.27*low
  want[2]+=.06*draw_-.05*low
  want[3]-=.36*low-.06*draw_
  want[4]+=arm*.42*round_
  want[5]+=-arm*.10*draw_
  want[6]-=.34*low-.10*draw_
  want[7]+=arm*.70*round_
  want[8]+=arm*(-.12*draw_+.16*low*fast)
  quick=lerpf(9.,26.,smoothstep(.85,1.1,blow)*(1.-smoothstep(2.,2.6,blow)))
 # ---- a stomp ----
 # Weight over onto the other leg, the knee comes right up, it hangs there, and then all of it comes down at once
 var aloft=0.
 var fell=0.
 var tug=0.
 if stamping>0.:
  var load_=smoothstep(0.,.34,stamp)*(1.-smoothstep(.86,.97,stamp))
  aloft=smoothstep(.14,.60,stamp)*(1.-smoothstep(.85,.96,stamp))
  fell=smoothstep(.86,1.,stamp)*(1.-smoothstep(1.45,1.95,stamp))
  tug=sin(PI*smoothstep(1.26,1.40,stamp))*.6+sin(PI*smoothstep(1.46,1.66,stamp))
  want[0]+=-heel*.140*load_+heel*.075*fell-heel*.03*tug
  want[1]-=.045*load_+.235*fell-.075*tug
  want[2]+=.05*aloft-.13*fell+.04*tug
  want[3]+=.17*aloft-.36*fell+.13*tug
  want[4]+=heel*(.24*aloft+.12*fell)
  want[5]+=heel*(.17*aloft-.05*fell+.05*tug)
  want[6]+=.13*aloft-.28*fell+.08*tug
  want[7]-=heel*(.20*aloft+.05*fell)
  want[8]-=heel*(.07*aloft-.04*fell)
  quick=lerpf(8.,34.,smoothstep(.83,.88,stamp)*(1.-smoothstep(1.08,1.25,stamp)))
 # ---- knocked back ----
 if reel>=0. and not dead:
  var back=smoothstep(0.,.10,reel)*(1.-smoothstep(.16,.42,reel))
  var hangs=smoothstep(.20,.45,reel)*(1.-smoothstep(.84,1.,reel))
  want[1]-=.06*back+.20*hangs
  want[2]+=.16*back+.03*hangs
  want[3]+=.20*back-.40*hangs
  want[4]+=arm*-.35*back
  want[6]+=.30*back-.42*hangs+.05*hangs*sin(breath*3.)
  want[7]+=arm*-.40*back
  want[8]+=.05*hangs*sin(breath*1.7)
  quick=lerpf(8.,20.,back)
 # ---- down for good ----
 var drop=0.
 if dead:
  # The knees go, then all of it goes over on its front with the cap uppermost
  var kneel=smoothstep(0.,.42,fallen)
  drop=smoothstep(.34,1.,fallen)
  drop*=drop
  want=[.0,-.52*kneel-.29*drop,.10*kneel+.42*drop,-.25*kneel-1.20*drop,.06*drop,.05*drop,-.30*kneel*(1.-drop)-.03*drop,.10*drop,0.]
  quick=30.
 if hips.is_empty(): hips=want.duplicate()
 for i in 9: hips[i]=lerpf(hips[i],want[i],1.-exp(-dt*quick))
 # A hit rocks it a little. It is a very big thing to rock
 var jar=flinch*flinch
 bones.set_bone_pose_position(index.body,at("body")+Vector3(hips[0],hips[1],hips[2]))
 bend("body",hips[3]+.05*jar,hips[4],hips[5])
 bend("chest",hips[6]+.10*jar,hips[7]+.08*jar*sin(flinch*19.),hips[8])
 bones.set_bone_pose_scale(index.chest,Vector3.ONE*(1.+.010*sin(breath*.52)*fold+.006*sin(breath)*up))
 # The hollow stays on you while the rest of it turns
 var level=-(hips[3]+hips[6])
 var droop=0. if reel<0. else smoothstep(.2,.45,reel)*(1.-smoothstep(.8,1.,reel))
 bend("neck",level*.38*up*(1.-droop)-.10*droop+.42*drop,look.y*.40-hips[7]*.35*up,0.)
 bend("head",look.x+level*.40*up*(1.-droop)-.22*droop+.30*drop,look.y*.50-hips[7]*.35*up,look.z)
 bones.set_bone_pose_position(index.head,at("head")-at("neck")-Vector3(0,.10*fold,0) if not dead else at("head")-at("neck"))
 # Folded, the cap comes down level over the top of it
 bend("hood",-.20*fold-.02*sin(breath*.52)*fold,0.,.33*fold)
 bones.set_bone_pose_position(index.hood,at("hood")-at("head")-Vector3(0,(.030-.010*sin(breath*.52))*fold,-.04*fold))
 swing_cap(dt,fold,drop)
 # ---- hands ----
 for i in 2:
  var k=-1. if i==0 else 1.
  var s="l" if i==0 else "r"
  # Folded, the shoulders draw in and down inside the shell
  bend("s"+s,0.,0.,-k*.38*fold if not dead else 0.)
  var from=bones.get_bone_global_pose(index["s"+s])*(at("f%s1"%s)-at("s"+s))
  var to=from+reachs[i]
  var pole=bow[i]
  var how=spin[i]
  var hold=7.
  if fold>0. and not dead:
   # Its hands lie among the roots, and look like two more. To stand, it plants the right one well out and shoves
   var lies=Vector3(.55,.17,-.30) if k>0. else Vector3(-.61,.16,.10)
   var flat_=palm(Vector3(.50,-.34,-.80) if k>0. else Vector3(-.92,-.34,-.12),Vector3(.1*k,1.,-.15),k)
   var brace=lies.lerp(Vector3(1.02,.21,-.62) if k>0. else Vector3(-.80,.30,-.05),smoothstep(.03,.24,shown))
   brace.y+=.20*sin(PI*smoothstep(.03,.24,shown))
   brace.y+=slope.x*brace.x+slope.y*brace.z
   var free=smoothstep(.62 if k>0. else .30,.98 if k>0. else .80,shown)
   to=brace.lerp(to,free)
   pole=Vector3(k*.25,.3,.8).lerp(Vector3(k*1.,.75,.35),smoothstep(.03,.24,shown)).lerp(pole,free)
   how=Basis(flat_.get_rotation_quaternion().slerp(Quaternion(how),free))
   curl[i]=lerpf(-.10,curl[i],free)
   splay=maxf(splay,1.-free)
   hold=60.
  if blow>=0. and not dead:
   if i==mine:
    var on=smoothstep(0.,.35,blow)*(1.-smoothstep(2.05,2.95,blow))
    var fast=sweep*sweep*(3.-2.*sweep)
    # Back past its own shoulder, then flat round the front of it at the height of your chest
    var a=lerpf(1.95,-1.25,fast)
    var high=lerpf(1.62,.66,smoothstep(.0,.38,fast))+.42*smoothstep(.72,1.,fast)
    var wide=.98+.10*sin(PI*fast)
    var out=Vector3(sin(a)*k,0,-cos(a))
    var there=Vector3(hips[0],0,hips[2]*.5-.10)+out*wide+Vector3.UP*(high+slope.x*out.x*wide+slope.y*out.z*wide)
    to=to.lerp(there,on)
    pole=pole.lerp(Vector3(k*.5,.9,.5),on)
    var along=Vector3(cos(a)*k,0,sin(a))
    var whip=lerpf(.55,-.35,smoothstep(.25,.9,fast))*smoothstep(.9,1.15,blow)
    how=Basis(Quaternion(how).slerp(palm(out+along*whip+Vector3.DOWN*lerpf(.05,.42,smoothstep(0.,.4,fast)),along+Vector3.UP*.35,k).get_rotation_quaternion(),on))
    curl[i]=lerpf(curl[i],lerpf(.55,.12,smoothstep(.95,1.2,blow)),on)
    splay=maxf(splay,on*.7)
    hold=lerpf(9.,34.,smoothstep(.85,1.1,blow)*(1.-smoothstep(2.,2.6,blow)))
   else:
    # The other one goes out behind for balance
    to+=Vector3(k*.22,.16,.30)*smoothstep(.2,1.,blow)*(1.-smoothstep(2.,3.,blow))
  if stamping>0.:
   # Both arms go out and up to balance it, higher on the side it is standing on, and are thrown down and back by the landing
   var near=k==heel
   to=to.lerp(from+Vector3(k*(.60 if near else .66),-.06 if near else .22,-.16 if near else .02),aloft)
   to=to.lerp(from+Vector3(k*.50,-.56,.24 if near else -.10),fell)
   to+=Vector3(k*.05,.05,.03)*tug
   pole=pole.lerp(Vector3(k*.25,-.55,.8),aloft)
   how=Basis(Quaternion(how).slerp(palm(Vector3(k,.12 if near else .42,-.35),Vector3(-.2*k,1.,.25),k).get_rotation_quaternion(),aloft*.85))
   how=Basis(Quaternion(how).slerp(palm(Vector3(k*.7,-.75,.1),Vector3(k*.6,.7,0),k).get_rotation_quaternion(),fell*.7))
   curl[i]=lerpf(curl[i],.10,maxf(aloft,fell))
   splay=maxf(splay,maxf(aloft,fell)*.9)
   hold=lerpf(8.,26.,smoothstep(.84,.90,stamp)*(1.-smoothstep(1.1,1.3,stamp)))
  if reel>=0. and not dead:
   var back=smoothstep(0.,.08,reel)*(1.-smoothstep(.16,.40,reel))
   var hangs=smoothstep(.20,.45,reel)*(1.-smoothstep(.84,1.,reel))
   to=to.lerp(from+Vector3(k*.66,.28 if i==mine else -.15,.34),back)
   to+=Vector3(k*.02+.05*sin(breath*1.3+i),0.,.05*sin(breath*1.7+i*2.))*hangs
   curl[i]=lerpf(curl[i],.5,back)
   hold=lerpf(8.,24.,back)
  if dead:
   var lies=Vector3(k*(.78 if k>0. else .62),.10,-1.02 if k>0. else -.52)
   lies.y+=slope.x*lies.x+slope.y*lies.z
   to=to.lerp(lies,smoothstep(.30,.85,fallen))
   pole=pole.lerp(Vector3(k,.5,.4),drop)
   how=Basis(Quaternion(how).slerp(palm(Vector3(.35*k,-.12,-1.),Vector3(.15*k,1.,0),k).get_rotation_quaternion(),smoothstep(.4,.9,fallen)))
   curl[i]=.28
   hold=22.
  # Never into the ground, however low the rest of it goes
  var dangle=clampf(-(how*Vector3.DOWN).y,0.,1.)
  to.y=maxf(to.y,slope.x*to.x+slope.y*to.z+.09+.36*dangle)
  if hands.size()<=i:
   hands.append(to)
   turned.append(Quaternion(how))
  # Its hands are heavy: they lag what the arm is told and carry on past it
  hands[i]=hands[i].lerp(to,1.-exp(-dt*hold))
  turned[i]=turned[i].slerp(Quaternion(how).normalized(),1.-exp(-dt*hold))
  grip(chains["f"+s],hands[i],pole,Basis(turned[i]))
  for j in 4:
   var d=DIGITS[j]
   var thumb=j==3
   var bent=curl[i]+.05*sin(breath*.8+j*.9+i*2.)*up
   bend("f%s%s1"%[s,d],-bent*(.5 if thumb else .8),0.,k*(j-1)*.16*splay if not thumb else -k*.25*splay)
   bend("f%s%s2"%[s,d],-bent*(.7 if thumb else 1.15))
 # ---- feet ----
 for i in 2:
  var k=-1. if i==0 else 1.
  var s="l" if i==0 else "r"
  var l=chains["h"+s]
  var p=fposmod(phase+.5*i,1.)
  var along=0.
  var lift=0.
  var foot=0.
  var toes=0.
  if p<DUTY:
   along=(.5-p/DUTY)*DUTY*long
   # Heel down first, then it rolls over the toes
   foot=.20*(1.-smoothstep(0.,.10,p/DUTY))-.42*smoothstep(.72,1.,p/DUTY)
   toes=.42*smoothstep(.72,1.,p/DUTY)
  else:
   var v=(p-DUTY)/(1.-DUTY)
   var drag=(DUTY-1.)/DUTY
   along=(smoothstep(0.,1.,v)-.5+drag*v*(v-1.)*(2.*v-1.))*DUTY*long
   lift=.150*pow(sin(PI*v),1.4)
   foot=lerpf(-.42,.20,smoothstep(.05,.9,v))-.25*sin(PI*v)
   toes=.42*(1.-smoothstep(0.,.35,v))-.15*sin(PI*v)
  var down=p<DUTY or walk<.4
  if down and not feet[i] and walk>.4: steps+=1
  feet[i]=down
  var spot=at("h%s3"%s)+(heading*along+Vector3.UP*lift)*walk
  spot.x-=k*.045*walk
  # As its heel comes up the ankle has to rise and go forward over the toes
  spot+=Vector3(0,.10,-.05)*maxf(0.,-foot)*walk*(1.-smoothstep(0.,.15,lift))
  foot*=walk
  toes*=walk
  var knee=Vector3(k*.16,.0,-1.)
  if blow>=0. and not dead:
   # Feet planted wide, the far one stepping in as it comes round
   var wide=smoothstep(.1,.7,blow)*(1.-smoothstep(2.2,3.,blow))
   spot+=Vector3(k*.10,0,(.16 if i==mine else -.12)*lerpf(1.,-.2,sweep))*wide*(1.-walk)
  if stamping>0.:
   if k==heel:
    var rest=at("h%s3"%s)
    # The knee comes up in front of it and you get a good look at the sole
    var top=rest+Vector3(k*.05,.66+.035*smoothstep(.55,.84,stamp)+.006*sin(stamp*95.)*aloft,-.34)
    var raised=smoothstep(.12,.60,stamp)
    var v=smoothstep(.84,1.,stamp)
    var out=smoothstep(1.62,1.96,stamp)
    var there=Vector3(mark.x,rest.y-.040+.030*tug,mark.z)
    spot=rest.lerp(top,raised).lerp(there,v*v) if stamp<1. else there.lerp(rest,out)+Vector3.UP*.17*sin(PI*out)
    foot=.52*raised*(1.-v)-.30*smoothstep(1.50,1.70,stamp)*(1.-smoothstep(1.72,1.95,stamp))
    toes=.34*raised*(1.-v)-.16*fell+.30*smoothstep(1.50,1.70,stamp)*(1.-smoothstep(1.72,1.9,stamp))
    knee=knee.lerp(Vector3(k*.42,.35,-1.),aloft)
   else:
    # The one it stands on, a little further out for as long as it is alone
    spot+=Vector3(k*.02,0,.05)*maxf(aloft,fell)
    knee=knee.lerp(Vector3(k*.45,.0,-1.),maxf(aloft,fell))
  if reel>=0. and not dead:
   var back=smoothstep(0.,.12,reel)*(1.-smoothstep(.75,1.,reel))
   spot+=Vector3(k*.06,.0,.30 if i==mine else -.04)*back
  if dead:
   # On its knees, then its legs lie out behind it
   spot=spot.lerp(Vector3(k*.25,.13,.42),smoothstep(0.,.42,fallen)).lerp(Vector3(k*.27,.13,1.18 if i==0 else 1.06),drop)
   foot=lerpf(-1.0*smoothstep(0.,.4,fallen),-1.45,drop)
   knee=knee.lerp(Vector3(k*.35,-.6,-.6),drop)
  elif fold>0.:
   spot=spot.lerp(at("h%s3"%s)+Vector3(-k*.03,0,.02),fold)
   knee=knee.lerp(Vector3(k*.28,.5,-1.),fold)
  spot.y+=slope.x*spot.x+slope.y*spot.z
  var lay_=Basis(Vector3.RIGHT,foot+atan(slope.y)*-(1.-absf(foot)*.5))*Basis(Vector3.UP,-k*(.30*fold+.06))*Basis(Vector3.BACK,atan(slope.x))
  grip(l,spot,knee,lay_)
  bend("h%s4"%s,toes)
 # ---- the roots ----
 # They let go one after another, topple outward and slide away into the ground
 for i in 7:
  var j=index["root%d"%i]
  var start=.02+.045*((i*3)%7)
  var gone=smoothstep(start,start+.42,shown) if not dead else 1.
  var d=roots[i]
  var tall=lerpf(1.,.06,smoothstep(.25,1.,gone))
  bones.set_bone_pose_rotation(j,Quaternion(Vector3.UP.cross(d).normalized(),1.05*gone))
  bones.set_bone_pose_position(j,at("root%d"%i)+d*.16*gone+Vector3.UP*(slope.x*at("root%d"%i).x+slope.y*at("root%d"%i).z-.34*gone))
  bones.set_bone_pose_scale(j,Vector3.ONE*tall)
 # The resin smoulders in a stump, burns when it is up, and goes out for good
 var bright=lerpf(.75,1.15,up)+1.1*draw_+1.2*aloft+1.8*fell*(1.-smoothstep(1.,1.3,stamp))+(.9 if reel>=0. else 0.)
 glow=lerpf(glow,0. if dead else bright,1.-exp(-dt*(1.1 if dead else 7.)))
 body.set_instance_shader_parameter("lit",0. if shorn else glow)

# The cap is a big loose sheet. Its three free edges carry on when it stops and hang back when it goes
func swing_cap(dt,fold,drop):
 var here=bones.get_bone_global_pose(index.hood).origin
 var facing=bones.get_bone_global_pose(index.hood).basis.get_euler()
 if dt>0.:
  var push=(here-was)/dt
  push=push.limit_length(3.)
  var pull_=Vector3(push.y*.40,facing.y,push.z*.25+speed*.03)
  flap+=((pull_-flop)*70.-flap*7.5)*dt
  flop=(flop+flap*dt).clamp(Vector3.ONE*-1.2,Vector3.ONE*1.2)
 was=here
 var late=clampf(flop.y-facing.y,-.5,.5)
 bend("hoodr",.25*flop.x-.10*fold,late*.5,.45*flop.x-.16*fold+.02*sin(breath*.9)+.62*drop)
 bend("hoodl",-.10*flop.x,late*.5,-.35*flop.x+.14*fold+.02*sin(breath*.8+1.)+.10*drop)
 bend("hoodb",.45*flop.x+.18*flop.z+.10*fold+.02*sin(breath*.7+2.)-.10*drop)

# Its cap has been cut away
func skinned(): body.set_instance_shader_parameter("stripped",1.)
func gutted():
 shorn=true
 body.set_instance_shader_parameter("lit",0.)

# Everything of it you can walk into, wherever that is now, as [end, end, thickness] in map coordinates.
# The space between its legs and under its arms stays open, and the cap is soft
func solid():
 var to=get_parent().get_parent().transform*get_parent().transform*transform
 var spot=func(n,off=Vector3.ZERO): return to*(bones.get_bone_global_pose(index[n])*off)
 var s_=stands
 var out=[[spot.call("body",Vector3(0,.02,0)),spot.call("chest",Vector3(0,.22,0)),.225*s_],[spot.call("neck"),spot.call("head",Vector3(0,.10,0)),.15*s_]]
 for s in ["l","r"]:
  out.append([spot.call("h%s1"%s,Vector3(0,-.04,0)),spot.call("h%s2"%s),.125*s_])
  out.append([spot.call("h%s2"%s),spot.call("h%s3"%s),.095*s_])
  out.append([spot.call("h%s3"%s,Vector3(0,-.09,.05)),spot.call("h%s4"%s,Vector3(0,.02,-.07)),.085*s_])
  out.append([spot.call("f%s1"%s),spot.call("f%s2"%s),.115*s_])
  out.append([spot.call("f%s2"%s),spot.call("f%s3"%s),.095*s_])
  out.append([spot.call("f%s3"%s),spot.call("f%s3"%s,Vector3(.045*(1. if s=="r" else -1.),-.26,0)),.10*s_])
 if shown<.45:
  # The bulk of the stump, and each root from where it leaves the trunk to where it goes under
  out.append([to*Vector3(0,.15,.04),to*Vector3(0,.95,.02),.40*s_])
  for i in 7:
   var n="root%d"%i
   var d=roots[i]
   out.append([spot.call(n,d*-.13+Vector3.UP*.42),spot.call(n,d*.22+Vector3.UP*.10),.062*s_])
 return out
