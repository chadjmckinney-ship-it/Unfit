import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Cinderling, from the concept of 2026-12-26: a knee-high pack scavenger on two sprung legs, hide like charred
# bark with embers down in the cracks, a hooked beak that splits three ways and a frill like a burning parasol.
# Sculpted at about four times its size, then brought down by BIG. The frill has ten bones round it so it can fold.
# Run: blender -b --python art/cinderling.py -- <folder>, then art/bake_painted.gd
BIG=.255; CHAR='41343a'
HIP,KNEE,HOCK,TOE=(.185,.84,.03),(.282,.625,-.165),(.272,.415,.118),(.305,.095,.020)
ARM,ELBOW,WRIST=(.205,1.075,-.375),(.300,.890,-.300),(.268,.890,-.495)
FRILL=V(0,1.455,-.400); LOBES=10
ROOT=lambda th:-.165*((1-np.cos(th))/2)**1.3      # the frill grows from a slanting ring: behind the skull on top, right under the jaw below
bones=[["body",-1,[0,.92,.05]],["chest",0,[0,1.05,-.26]],["neck",1,[0,1.22,-.37]],["head",2,[0,1.44,-.47]],["collar",3,FRILL.tolist()],
 ["tail1",0,[0,.88,.30]],["tail2",5,[0,.85,.68]],["tail3",6,[0,.895,1.05]]]
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones)
    bones+=[["f%s1"%s,1,f(ARM)],["f%s2"%s,n,f(ELBOW)],["f%s3"%s,n+1,f(WRIST)],["h%s1"%s,0,f(HIP)],["h%s2"%s,n+3,f(KNEE)],["h%s3"%s,n+4,f(HOCK)],["h%s4"%s,n+5,f(TOE)]]
bones+=[["jawl",3,[-.085,1.405,-.60]],["jawr",3,[.085,1.405,-.60]]]
bones+=[["rim%d"%i,4,(FRILL+V(.13*np.sin(2*np.pi*i/LOBES),.13*np.cos(2*np.pi*i/LOBES),ROOT(2*np.pi*i/LOBES))).tolist()] for i in range(LOBES)]
names=[b[0] for b in bones]; SOFT=lambda p:np.abs(p[...,0]); rgb=col
EYES=[(V(.107,1.512,-.768),.0375,unit(V(.78,.12,-.62))),(V(.138,1.512,-.684),.0295,unit(V(.93,.10,-.36)))]
BEADS=[(V(.112,1.574,-.706),.0150),(V(.133,1.474,-.727),.0095)]        # two more eyes too small to turn: painted

# ---- the animal itself ----
B=Body()
B.ball("chest",(0,1.020,-.295),(.200,.232,.262),CHAR,.08)
B.ball("body",(0,.925,-.010),(.188,.262,.290),CHAR,.12)
B.ball("body",(0,.900,.200),(.165,.190,.230),CHAR,.10)
B.cone("chest",(0,.905,-.42),(0,.760,-.12),.085,.090,CHAR,.09)
lobe(B,"chest",(.110,1.150,-.400),(.120,1.120,-.080),.075,.7,CHAR,.06,(0,1,0),True)
# Tail
for a,b,ra,rb,n in (((0,.885,.24),(0,.858,.50),.172,.128,"tail1"),((0,.858,.50),(0,.846,.74),.128,.086,"tail1"),((0,.846,.74),(0,.872,1.00),.086,.060,"tail2"),((0,.872,1.00),(0,.918,1.22),.060,.036,"tail3"),((0,.918,1.22),(0,.955,1.42),.036,.010,"tail3")): B.cone(n,a,b,ra,rb,CHAR,.05)
# Neck
B.cone("neck",(0,1.115,-.325),(0,1.330,-.430),.172,.140,CHAR,.08)
B.cone("neck",(0,1.330,-.430),(0,1.450,-.520),.140,.132,CHAR,.05)
lobe(B,"neck",(.085,1.060,-.480),(.075,1.330,-.545),.055,.8,CHAR,.05,pair=True)
# Head: broad at the back, a wedge in front of the eyes, then all beak
B.ball("head",(0,1.532,-.590),(.166,.138,.192),CHAR,.05,rot=-.36)
B.cone("head",(0,1.525,-.655),(0,1.478,-.800),.132,.078,CHAR,.05)
B.cone("head",(0,1.430,-.600),(0,1.412,-.770),.118,.062,CHAR,.04)
lobe(B,"head",(.070,1.556,-.800),(.128,1.596,-.620),.026,.8,CHAR,.030,(0,1,0),True)        # brow
lobe(B,"head",(.088,1.448,-.735),(.138,1.455,-.560),.040,.8,CHAR,.032,(1,0,0),True)        # cheek
for c,r,_ in EYES: B.ball("head",tuple(c-_*.004),(r*1.42,)*3,CHAR,.016,True)
for c,r in BEADS: B.ball("head",tuple(c),(r*1.05,)*3,CHAR,.006,True)
B.cone("head",(0,1.485,-.795),(0,1.440,-.868),.062,.047,CHAR,.026); horn(B,"head",(0,1.440,-.868),(0,1.376,-.944),(0,1.258,-.944),.048,.0085,CHAR,.012)      # the hook
B.cone("head",(0,1.415,-.780),(0,1.392,-.880),.050,.026,CHAR,.026)
# Plates standing off the back of its skull
def shingle(a,b,wide,thick,face,bone="head"):
    # A flat plate of bark, broad where it is rooted and pointed at b
    a,b=V(*a),V(*b); L=np.linalg.norm(b-a); y=(b-a)/L; z=V(*face); z=unit(z-y*(z@y)); x=np.cross(y,z)
    def f(p): q=p-a; t=np.clip(q@y/L,0,1); w=np.minimum(1,(1-t)*1.9+.02)**.62; return np.maximum((np.hypot((q@x)/(wide*w),(q@z)/(thick*(1-.45*t)))-1)*thick*.8,np.abs(q@y-L/2)-L/2)
    B.shapes.append(Made(bone,f,np.minimum(a,b)-wide-.02,np.maximum(a,b)+wide+.02,CHAR,.007))
for a,b,w in (((.000,1.655,-.70),(.000,1.700,-.520),.050),((.055,1.640,-.70),(.066,1.672,-.515),.044),((.098,1.600,-.69),(.120,1.625,-.505),.040),((.130,1.545,-.68),(.150,1.562,-.500),.038),((.142,1.485,-.66),(.164,1.490,-.490),.036),
 ((.028,1.655,-.60),(.036,1.722,-.418),.044),((.080,1.628,-.60),(.100,1.686,-.410),.042),((.122,1.580,-.60),(.150,1.622,-.402),.040),((.146,1.520,-.59),(.176,1.545,-.400),.038),((.148,1.455,-.57),(.172,1.462,-.405),.034)):
    for m in ((1,-1) if a[0] else (1,)): f_=V(m,1,1); mid=V(0,1.50,-.58); shingle(V(*a)*f_,V(*b)*f_,w,.021,(V(*a)*f_-mid)*V(1,1,.3))
# A saw edge of raised plates down its spine
z=-.215
while z<1.26:
    l=np.interp(z,[-.2,.3,1.2],[.086,.076,.046]); shingle((0,B.top(z)-.016,z),(0,B.top(min(z+l,1.38))+l*.30,z+l),l*.34,.0125,(0,1,.1),"chest" if z<-.12 else "body" if z<.24 else "tail1" if z<.62 else "tail2" if z<1. else "tail3"); z+=l*.74
MOUTH=np.array([(-.97,1.18),(-.930,1.19),(-.903,1.325),(-.86,1.350),(-.80,1.378),(-.70,1.412),(-.62,1.428),(-.50,1.432)])
lips=lambda z:np.interp(z,MOUTH[:,0],MOUTH[:,1])
B.shapes.append(Made("head",lambda p:np.maximum(p[...,1]-lips(p[...,2]),np.maximum(p[...,2]+.596+.75*np.clip(1.385-p[...,1],0,1),1.17-p[...,1]))*.9,(-.2,1.17,-1.),(.2,1.44,-.58),CHAR,.006,True))
def opening(e,m):
    # A round eye in a ring. Behind the eyeball lies a shut lid, seen when the game hides the eye
    c,ball,g=e; c=c*V(m,1,1); g=g*V(m,1,1); a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a)
    def f(p): q=p-c; u,v,w=q@a,q@b,q@g; return np.maximum(np.maximum((np.hypot(u/(ball*.90),v/(ball*.80))-1)*ball*.7,ball*.20-w),ball*.86-np.linalg.norm(q,axis=-1))
    return f
for e in EYES:
    for m in (1,-1): c=e[0]*V(m,1,1); B.shapes.append(Made("head",opening(e,m),c-.06,c+.06,CHAR,.004,True))
B.ball("head",(.036,1.462,-.846),(.0065,.0085,.0170),CHAR,.007,True,cut=True,rot=-.7)      # nostril
# Arms
lobe(B,"f*1",(.170,1.160,-.355),(.300,.880,-.300),.088,.75,CHAR,.05,pair=True)
B.cone("f*1",(.215,1.060,-.365),(.298,.895,-.302),.062,.048,CHAR,.04,True)
B.ball("f*2",(.303,.885,-.292),(.050,.052,.050),CHAR,.03,True)
B.cone("f*2",(.300,.892,-.315),(.272,.892,-.480),.052,.036,CHAR,.03,True)
lobe(B,"f*2",(.318,.905,-.320),(.292,.905,-.430),.030,.8,CHAR,.02,pair=True)
B.ball("f*3",(.258,.878,-.515),(.044,.032,.044),CHAR,.022,True)
FINGERS=[[(.262,.872,-.525),(.240,.852,-.588),(.222,.800,-.612),(.196,.685,-.602)],[(.276,.868,-.515),(.274,.836,-.572),(.264,.780,-.588),(.236,.660,-.566)],[(.236,.872,-.510),(.192,.862,-.556),(.166,.818,-.580),(.128,.732,-.590)]]
for a,b,c,_ in FINGERS: B.cone("f*3",a,b,.022,.019,CHAR,.012,True); B.ball("f*3",b,(.0215,)*3,CHAR,.008,True); B.cone("f*3",b,c,.019,.0165,CHAR,.008,True); B.ball("f*3",c,(.0185,)*3,CHAR,.006,True)
# Legs
B.ball("h*1",(.205,.795,.000),(.112,.212,.178),CHAR,.06,True,rot=-.30)
B.cone("h*1",(.210,.800,-.030),(.280,.640,-.150),.140,.088,CHAR,.05,True)
lobe(B,"h*1",(.250,.940,-.060),(.300,.640,-.185),.070,.7,CHAR,.03,pair=True)
lobe(B,"h*1",(.240,.900,.110),(.285,.640,-.070),.068,.7,CHAR,.03,pair=True)
B.ball("h*2",(.288,.640,-.190),(.060,.064,.050),CHAR,.026,True)
B.cone("h*2",(.262,.600,-.130),(.268,.440,.090),.108,.062,CHAR,.04,True)
lobe(B,"h*2",(.225,.640,-.080),(.250,.440,.095),.060,.75,CHAR,.026,pair=True)
lobe(B,"h*2",(.310,.640,-.100),(.295,.450,.085),.052,.75,CHAR,.024,pair=True)
B.ball("h*3",(.272,.415,.108),(.065,.060,.064),CHAR,.022,True)
B.cone("h*3",(.273,.400,.105),(.300,.160,.040),.056,.052,CHAR,.03,True)
lobe(B,"h*3",(.276,.390,.145),(.302,.130,.080),.022,.9,CHAR,.018,pair=True)
B.cone("h*3",(.300,.190,.045),(.305,.095,.015),.054,.060,CHAR,.03,True)
TOES=[(0.,.205,.030,.105),(.98,.160,.027,.090),(-.98,.150,.026,.085),(3.14,.110,.024,.075)]       # which way (0 ahead, out is more), how long, how thick, claw
def toe(t,far,up,m=1): a,l,r,c=t; return V(m*(TOE[0]+np.sin(a)*far),up,TOE[2]-np.cos(a)*far)
for t in TOES:
    a,l,r,c=t; q=[toe(t,.020,.085),toe(t,l*.42,.066),toe(t,l*.76,.046),toe(t,l,.040)]
    B.cone("h*4",q[0],q[1],r*1.25,r*1.02,CHAR,.026,True); B.ball("h*4",q[1],(r*1.10,)*3,CHAR,.012,True); B.cone("h*4",q[1],q[2],r*1.0,r*.92,CHAR,.010,True); B.ball("h*4",q[2],(r*1.03,)*3,CHAR,.010,True); B.cone("h*4",q[2],q[3],r*.92,r*.84,CHAR,.008,True)
    B.ball("h*4",tuple(V(*toe(t,l*.62,.014))),(r*.9,.014,r*.9),CHAR,.014,True)
B.block("h*4",(TOE[0],-.10,TOE[2]),(.32,.10,.40),CHAR,.004,.004,True,cut=True)
quick=float(os.environ.get("QUICK","1")); CELL=.0050*quick
JAWS=[]
for m,n in ((1,"jawr"),(-1,"jawl")):
    J=Body(); J.cone(n,(m*.070,1.385,-.585),(m*.034,1.352,-.790),.066,.040,CHAR,.03); J.cone(n,(m*.034,1.352,-.790),(m*.006,1.316,-.905),.036,.012,CHAR,.02); lobe(J,n,(m*.088,1.400,-.600),(m*.052,1.366,-.760),.030,.8,CHAR,.024,(1,0,0))
    J.shapes.append(Made(n,lambda p,m=m:np.minimum(lips(p[...,2])-.0035-p[...,1],p[...,0]*m-.0012),(-.2,1.2,-1.),(.2,1.5,-.45),CHAR,.004,True)); JAWS.append(J)

# ---- which way the skin runs ----
LINE=np.array([(-.62,1.50),(-.44,1.30),(-.30,1.06),(-.10,.97),(.10,.915),(.30,.885),(.50,.858),(.74,.846),(1.00,.872),(1.22,.918),(1.45,.960)]); FARL=np.r_[0,np.cumsum(np.linalg.norm(np.diff(LINE,axis=0),axis=1))]
def spine(p):
    # How far along from the back of the skull to the tail's end a spot is, how high over that line, and how far off to the side
    q=p[:,[2,1]]; best=np.full(len(p),9.); u=np.zeros(len(p)); hi=u.copy()
    for i in range(len(LINE)-1):
        a,b=LINE[i],LINE[i+1]; ba=b-a; l=ba@ba; t=np.clip(((q-a)@ba)/l,0,1); o=q-a-t[:,None]*ba; d=np.linalg.norm(o,axis=1); w=d<best; best=np.where(w,d,best); u=np.where(w,FARL[i]+t*np.sqrt(l),u); hi=np.where(w,(o@V(-ba[1],ba[0]))/np.sqrt(l),hi)
    return u,hi,SOFT(p)
WAY=[unit(V(0,-.30,-.95)),unit(V(0,.55,-.84)),unit(V(0,.80,.60)),unit(V(0,-.57,.82)),unit(V(0,.95,.31)),V(0,1,0),V(0,0,1),unit(V(0,.03,1))]
def zones(p):
    x,y,z=SOFT(p),p[:,1],p[:,2]; head=step(-.49,-.58,z)*step(1.24,1.32,y); foot=step(.46,.38,y); shin=step(.665,.60,y)*(1-foot)*step(.10,.16,x); hand=step(-.27,-.33,z)*step(.94,.91,y)*step(.150,.185,x)*(1-shin); arm=step(-.20,-.26,z)*step(.93,.96,y)*step(1.16,1.06,y)*step(.185,.225,x)*(1-hand)
    thigh=step(1.12,.92,np.hypot((y-.80-.35*z)/.235,(z+.01)/.205))*step(.125,.175,x)*(1-shin)*(1-foot)*(1-hand)*(1-arm); tail=step(.22,.40,z)*(1-thigh)*(1-foot)*(1-shin); rest=np.clip(1-head-foot-shin-hand-arm-thigh-tail,0,1); return head,rest,thigh,shin,foot,arm,hand,tail
def grain(p,size,seed,k=.10,z=None):
    # Noise drawn out along the way the skin runs on each part of it
    q=p+.010*np.stack([noise(p,.07,seed+1),noise(p,.07,seed+2),noise(p,.07,seed+3)],1); out=np.zeros(len(p))
    for w,d in zip(zones(p) if z is None else z,WAY):
        on=np.flatnonzero(w>.01)
        if len(on): a=q[on]; out[on]+=w[on]*noise(a-np.outer(a@d,d)*(1-k),size,seed)
    return out
def scutes(p):
    # Plates lapped down its back like roof slates, tips to the tail. Returns how thick each is here, how near its edge, its number, and how far they reach
    u,hi,x=spine(p); round_=np.arctan2(x,hi+.02); wide=np.interp(u,[0,.4,.8,1.1,1.6,2.2],[.10,.17,.19,.15,.08,.04]); lat=round_*wide; z=p[:,2]; jag=.0035*noise(p,.030,31)
    # Each plate comes to a point, and its point lies over the row behind
    phase=(u-.34*lat+jag)/.056; i=np.floor(phase)
    def row_(i): c=lat/.048+.5*(i%2)+.10*noise(np.stack([i*.37,lat*3,i*.11],1),1.,33); j=np.floor(c); g=np.abs(c-j-.5)*2; return j,g,.86*(1-g**1.35)
    j0,g0,e0=row_(i-1); j1,g1,e1=row_(i); front=phase-i<e0; i=np.where(front,i-1,i); j,g,e=(np.where(front,a,b) for a,b in ((j0,j1),(g0,g1),(e0,e1))); far=1+e-(phase-i); f=np.clip(1-far/1.86,0,1)
    reach=step(1.45,1.05,round_+.22*noise(p,.11,34))*step(-.47,-.36,z)*step(.70,.76,p[:,1]); num=np.abs(np.sin(i*12.99+j*78.2)*43758.5)%1; edge=np.maximum(far,0)*.040; return (.15+.85*f**1.1)*(1-.38*g*g),edge,num,reach
def ringed(p):
    # Bands of scale down the shins and toes and on the fingers: 0 in the joint between two
    x,y,z=SOFT(p),p[:,1],p[:,2]; a=np.stack([x-TOE[0],z-TOE[2]],1); far=np.linalg.norm(a,axis=1); out=np.zeros(len(p)); shin=step(.44,.39,y)*step(.085,.125,y+.25*np.maximum(far-.05,0)); w=noise(p,.05,35)
    s=np.abs(np.sin(((y+.35*(z-.05))/.0220+.20*w)*np.pi)); t=np.abs(np.sin((far/.0205+.2*w)*np.pi)); toes=step(.13,.10,y)*step(.045,.060,far); d=np.linalg.norm(np.stack([x,y,z],1)-V(*WRIST),axis=1); hand=step(.030,.055,d)*step(-.49,-.51,z)*step(.95,.93,y)*step(.10,.12,x)*step(-.72,-.69,z); h=np.abs(np.sin((d/.0190+.3*w)*np.pi)); return shin,s,toes,t,hand,h
def eyeward(p):
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1); return [np.linalg.norm(q-c,axis=1)/r for c,r,*_ in EYES],[np.linalg.norm(q-c,axis=1)/r for c,r in BEADS]
WIDE=lambda p:np.interp(p[:,2],[-.93,-.85,-.75,-.60],[.012,.040,.070,.112])      # half the width of its mouth
def horny(p): z=p[:,2]+.030*noise(p,.05,36); y=p[:,1]; return step(-.795,-.835,z-.32*(y-1.46))*step(1.19,1.21,y)
def folds(p):
    Z=zones(p); head,rest,thigh,shin,foot,arm,hand,tail=Z; big,_=eyeward(p); clear_=step(1.5,2.5,np.minimum(*big)); beak=horny(p); t,edge,num,on=scutes(p); on=on*(1-head)
    crease=lambda size,seed:step(0,.42,np.abs(grain(p,size,seed,.10,Z)+.4*grain(p,size*.5,seed+4,.12,Z)))
    h=(.0030*(crease(.080,21)-.6)+.0013*(crease(.032,26)-.6))*(1-on)*(1-beak)*(1-.75*foot)*(1-.6*hand)*(1-.45*head)+on*(.0098*t-.003)*(.9+.2*num)
    keel=np.exp(-(p[:,0]/.017)**2)*on*(.4+.6*t); s1,a,s2,b,s3,c=ringed(p); band=lambda v:step(0,.55,v); h=h+.005*keel+.0026*(s1*band(a)+s2*band(b)*.8+s3*band(c)*.6)*(1-.0)
    # The thin plates standing off its skull would be eaten away by all this
    h*=1-.85*step(-.560,-.515,p[:,2]+.10*(1.60-p[:,1]))*step(1.38,1.44,p[:,1])
    ring=sum(np.exp(-((d-1.22)/.16)**2) for d in big); return h*clear_+.0048*ring

# ---- colour ----
def hide(p,n):
    Z=zones(p); head,rest,thigh,shin,foot,arm,hand,tail=Z; big,small=eyeward(p); beak=horny(p)*step(1.7,2.2,np.minimum(*big)); t,edge,num,on=scutes(p); on=on*(1-head); lump=cloud(p,.060,40,3); patch=cloud(p,.20,41,3); grit=cloud(p,.0075,42,2)
    fib=grain(p,.0062,43,.045,Z); str_=grain(p,.0135,44,.045,Z); q=p+.008*np.stack([noise(p,.03,45),noise(p,.03,46),noise(p,.03,47)],1); split=step(0,.26,np.abs(grain(p,.024,48,.05,Z)+.3*grain(p,.011,52,.06,Z))); plate=step(.0,.0065,edge); comb=step(.30,.04,np.abs(grain(p,.0095,71,.035,Z)))
    s1,a,s2,b,s3,c=ringed(p); band=1-np.clip(s1*step(.42,.05,a)+s2*step(.45,.05,b)+s3*step(.45,.05,c),0,1); limb=np.clip(foot+hand*.8,0,1)
    # Charred bark: aubergine black in the cracks, ash brown where it is rubbed, warmer and barer down the limbs
    tone=np.clip(.42+.09*lump+.09*patch+.20*str_+.24*fib,0,1); C=over(rgb('261d25'),rgb('64555b'),tone); C=over(C,over(rgb('33262a'),rgb('715a52'),tone),limb*.75); C=over(C,rgb('4a3040'),np.clip(cloud(p,.14,57,3)*.9,0,1)*.30*(1-limb)); C=over(C,rgb('8c6d5c'),step(.30,.95,fib+.5*str_)*.30*(1-.4*on))
    gap=np.clip(comb*(.36-.16*on)*(1-.6*limb)+(1-split)*.30*(1-on)*(1-.7*limb)+(1-plate)*on*.62+(1-band)*.55,0,1); C=over(C,rgb('0d0809'),gap*.92); worn=np.clip(on*step(.55,1.,t)*plate*(.45+.3*num)+band*limb*.22,0,1); C=over(C,rgb('9a857c'),worn*.45)
    h=.0008*split*(1-on)*(1-.6*limb)+on*.0010*plate+.00055*fib+.0008*str_+.0001*grit+.0009*band*limb; rough=.68+.10*gap-.14*worn-.04*lump-.06*limb
    # Embers: down in the splits where the fire hasn't gone out, thickest along the back, on the thighs and round the eyes
    hot=.40*on+.28*thigh-.02*tail+.02*rest+.16*head*step(-.80,-.72,p[:,2])*step(1.44,1.50,p[:,1])-.05*arm-.05*shin; luck=cloud(p,.115,58,3)+.30*grain(p,.040,61,.22,Z); where=step(.62,1.02,luck+hot); strand=.12+.88*step(.10,.30,np.abs(grain(p,.0125,64,.05,Z))); slash=strand*step(.21,.05,np.abs(grain(p,.030,63,.045,Z)+.20*grain(p,.012,66,.07,Z))); fire=np.clip(np.where(on>.5,np.maximum(step(.006,.001,edge)*.40,slash*.90),slash),0,1)*where*(1-beak)*(1-foot)*(1-hand)*(1-.85*shin)*(1-.6*arm)*step(.40,.52,p[:,1])*step(1.35,1.9,np.minimum(*big)); fire=fire*step(.05,.45,fire)
    C=over(C,over(rgb('7a1604'),rgb('f4701a'),np.clip(fire*1.1+.35*fib-.25,0,1)),np.clip(fire*1.15,0,1)); glow=fire*(.55+.45*step(.4,1.,fire)); h-=.0032*fire; halo=np.clip(where*(1-fire)*step(.95,.35,np.abs(grain(p,.030,63,.07,Z))),0,1)*(1-beak); C=over(C,rgb('5a1c12'),halo*.35)
    # Beak: grey horn in long layers, scuffed pale down the ridge and at the point
    lay_=noise(p*V(1,1,.18),.010,67)*.5+.5*noise(p*V(1,.35,.12),.020,68); tip=step(1.40,1.28,p[:,1])*step(-.86,-.92,p[:,2]); ridge_=np.exp(-(p[:,0]/.013)**2)*step(-.1,.4,n[:,1]-n[:,2]); K=over(rgb('2b2628'),rgb('77706c'),np.clip(.42+.30*lay_+.25*lump+.25*ridge_,0,1)); K=over(K,rgb('c3b8a8'),np.clip(.22*tip+.24*ridge_*(.5+lay_),0,.6)); C=over(C,K,beak); h=np.where(beak>.5,.0010*lay_+.0003*grit,h); rough=rough*(1-beak)+beak*(.47-.08*lay_)
    # Mouth, seen when it opens
    inside=step(.95,.70,SOFT(p)/WIDE(p))*step(.55,.80,-n[:,1])*step(.020,.004,np.abs(p[:,1]-lips(p[:,2])))*step(-.585,-.60,p[:,2]); C=over(C,over(rgb('4c0b10'),rgb('a8302c'),np.clip(.5+.5*lump+.3*fib,0,1)),inside); rough=np.where(inside>.5,.28,rough); glow=glow*(1-inside)
    # Lids: bare dark skin in rings, shut behind the big eyes; the two little ones are painted beads
    near=np.minimum(*big); lid=step(1.75,1.25,near); C=over(C,over(rgb('1c1316'),rgb('5c4440'),np.clip(.4+.5*np.cos(near*16)+.3*fib,0,1)),lid*.85); C=over(C,rgb('0a0506'),step(1.02,.9,near)*step(.80,.86,near)*.7); rough=np.where(lid>.5,.50,rough); glow*=1-lid
    for d,(bc,br) in zip(small,BEADS):
        q=np.stack([SOFT(p),p[:,1],p[:,2]],1)-bc; face=unit(V(.95,.15,-.35)); side_=np.linalg.norm(q-np.outer(q@face,face),axis=1)/br; w=step(1.25,1.05,d)*(q@face>-.2*br); C=over(C,over(rgb('ffa02a'),rgb('190904'),step(.62,.42,side_)),w); C=over(C,rgb('120a0b'),step(1.45,1.2,d)*(1-w)*.8); rough=np.where(w>.5,.08,rough); glow=np.where(w>.5,.42*step(.42,.62,side_),glow); h=np.where(w>.5,0,h)
    return C,h,np.clip(rough,.06,.95),glow,np.zeros(len(p))
def maw(p,n):
    # The lower halves of the beak: horn to the front, hide behind, wet red where they meet
    C,h,rough,glow,x=hide(p,n); inner=np.clip(step(.95,.70,SOFT(p)/WIDE(p))*step(.55,.8,n[:,1])*step(.016,.004,lips(p[:,2])-p[:,1])+step(-.6,-.85,n[:,0]*np.sign(p[:,0]+1e-9))*step(.012,.004,SOFT(p)),0,1); lump=cloud(p,.03,70,2); beak=step(-.74,-.80,p[:,2]+.02*lump)*(1-inner); K=over(rgb('2b2628'),rgb('6d6662'),np.clip(.45+.4*lump+.3*noise(p*V(1,1,.18),.010,67),0,1)); C=over(C,K,beak); C=over(C,over(rgb('4c0b10'),rgb('a8302c'),np.clip(.5+.5*lump,0,1)),inner); return C,h*(1-inner),np.clip(rough*(1-inner)*(1-beak)+beak*.38+inner*.26,.06,.95),glow*(1-inner)*(1-beak),x

# ---- cut it up to lay it flat ----
def cut(p,n):
    who=weights(B,p,names,.03).argmax(1); right=(p[:,0]>0).astype(int); out=right+0; w=who==3; out[w]=2+right[w]; w=np.isin(who,[5,6,7]); out[w]=4+right[w]; at=lambda n:names.index(n)
    for m,s_ in ((1,"r"),(-1,"l")):
        q=p*V(m,1,1); base=10+(m>0)*30
        w=who==at("f"+s_+"1"); out[w]=base+(q[w][:,0]<np.interp(q[w][:,1],[.89,1.075],[.300,.215]))
        w=who==at("f"+s_+"2"); out[w]=base+2+(q[w][:,0]<np.interp(q[w][:,2],[-.495,-.30],[.268,.300]))
        w=who==at("f"+s_+"3"); D=np.stack([np.min([np.linalg.norm(q[w]-(V(*a)*(1-t)+V(*b)*t),axis=1) for a,b in ((g[0],g[1]),(g[1],g[2])) for t in (.25,.6,1.)],0) for g in FINGERS],1); on=D.argmin(1); palm=np.linalg.norm(q[w]-V(.258,.878,-.515),axis=1)<.047; up=n[w]@unit(V(m*.6,.35,-.6))>0; out[w]=np.where(palm,base+4,base+6+on*2)+up
        L=[V(.200,.95,.02),V(*HIP),V(*KNEE),V(*HOCK),V(.300,.160,.040)][::-1]
        for k,b in enumerate(("1","2","3")): w=who==at("h"+s_+b); out[w]=base+12+k*2+(q[w][:,0]<np.interp(q[w][:,1],[a[1] for a in L],[a[0] for a in L]))
        w=who==at("h"+s_+"4"); v=np.stack([q[w][:,0]-TOE[0],q[w][:,2]-TOE[2]],1); D=np.array([(np.sin(t[0]),-np.cos(t[0])) for t in TOES]); on=(v@D.T).argmax(1); lie=v[:,0]*D[on][:,1]-v[:,1]*D[on][:,0]; far=np.linalg.norm(v,axis=1); out[w]=np.where(far>.058,base+18+on*2+(lie>0),base+26+(v[:,0]>0)); sole=(n[w][:,1]<-.8)&(q[w][:,1]<.012); out[w]=np.where(sole,base+28,out[w])
    return out

# ---- build ----
N0=int(os.environ.get("SHEET","2048")); TALL=.640; Part.wide=1.4
body=Part(B,CELL,25000,folds,hide,cut,1.); body.prune([],few=120); body.denser={2:1.55,3:1.55}
jaws=[Part(J,CELL,1100,None,maw,lambda p,n:np.where(n[:,1]>.55,1,np.where(n[:,0]*np.sign(p[:,0].mean())<-.6,2,0)),1.4) for J in JAWS]
parts=[body]+jaws; flat=lay(parts,TALL); sheet=Skin(N0); M=Animal(names); Y=[]
def add(P,N,U,F,w,off,mark,T=None,tint=(1,1,1)): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(mark,float),(len(P),)))
for q,(P,N,U,F,_) in zip(parts,flat):
    N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T)
    if q is body: w=weights(B,P,names,.040); w/=w.sum(1,keepdims=True); firm=w[:,[names.index(a) for a in ("head","hl4","hr4","hl3","hr3","fl3","fr3")]].sum(1); add(P,N,U,F,w,1-step(.35,.65,firm),0.,T)
    else: add(P,N,U,F,M.one("jawr" if q is jaws[0] else "jawl"),0,0.,T)
say("skin painted")
# ---- the frill: two ruffled sheets, each with a front and a back ----
def rim(th,k):
    # Where its edge runs, th round from the top: how far out, and how far back from the middle. k is 1 for the sheet behind
    c=np.cos(th); r=(.5325+.045*c-.0275*np.cos(2*th))*(1+.050*np.sin(5*th+1+k)+.032*np.sin(9*th+2.2+k*2)+.014*np.sin(23*th+k)+.011*np.sin(41*th+2*np.sin(7*th)+k)); z=.0975+.225*c-.2525*np.cos(2*th); return (r*(.90-.03*c),z+.085-.045*c) if k else (r,z)
def leaf(th,t,k):
    r,z=rim(th,k); r0=.105; s_=t**1.10; w=t**2.1; a=.040*w*np.sin(13*th+.8*np.sin(3*th)+k*1.9)+.019*t**3*np.sin(29*th+1.3*np.sin(5*th)+k)+.013*t**6*np.sin(47*th+2*np.sin(6*th)+k); q=r0+(r-r0)*t; return FRILL+np.stack([np.sin(th)*(q+a*.35),np.cos(th)*(q+a*.35),z*s_+ROOT(th)*(1-s_)+a+.012*np.sin(th*7)*t-.030*np.sin(np.pi*np.clip(t,0,1))],-1)
TEARS=[(.27,.86,.030,.17),(.52,.80,.022,.12),(5.05,.90,.020,.10),(2.35,.93,.024,.09)]
def flesh(u,v,k,back):
    th=(u-.5)*2*np.pi; ring_=lambda R,z,size,seed:noise(np.stack([np.cos(th)*R,np.sin(th)*R,z],1),size,seed); curl=.018*ring_(1.,v*.5,.12,80); th2=th+curl; rg=lambda R,z,size,seed:noise(np.stack([np.cos(th2)*R,np.sin(th2)*R,z],1),size,seed)
    fold=np.abs(np.sin(th2*52+1.6*rg(1.,v*.10,.10,81))); fine=rg(1.,v*.022,.0110,82); hair=rg(1.,v*.016,.0052,83); blot=ring_(.5,v*.5,.055,84); t=np.clip(v+.13*fine+.07*blot+.05*(fold-.5),0,1.1)
    C=over(rgb('f08a1c'),rgb('d8560e'),step(.10,.36,t)); C=over(C,rgb('b8240f'),step(.34,.60,t)); C=over(C,rgb('8c1120'),step(.54,.80,t)); C=over(C,rgb('6a0c1c') if not back else rgb('58091a'),step(.74,1.0,t)*.8); groove=step(.50,.04,fold)*.80+step(.1,-.7,fine)*.50; C=over(C,over(rgb('5a1204'),rgb('26040a'),step(.2,.6,v)),np.clip(groove,0,.93)); C=over(C,over(rgb('ffcf62'),rgb('d8464a'),step(.25,.6,v)),np.clip(step(.30,1.,hair+.5*fine)*.26,0,1))
    # Lip of the frill, dry and pale; a scorched ring where it leaves the neck
    lip_=step(.955,.99,v+.012*fine); C=over(C,rgb('cf6a60'),lip_*.60); dew=step(.72,.9,rg(1.,v*1.,.020,85))*step(.45,.8,v); C=over(C,rgb('f0a090'),dew*.14); C=over(C,rgb('2a1016'),step(.075,.0,v)*.6)
    if back: C=C*(.86-.10*step(.3,.8,v))[:,None]
    h=.0060*fold*step(.02,.25,v)+.0022*fine+.0008*hair; glow=np.clip((.40*step(.66,.05,t)+.10*step(.95,.5,t))*np.clip(1-1.0*groove,0,1),0,1); hole=np.zeros(len(u))
    if not k:
        for a,b,wa,lb in TEARS: d=np.hypot((np.angle(np.exp(1j*(th-(a if a<3.2 else a-2*np.pi)))))/wa*(1+.5*hair),(v-b)/lb*2); hole=np.maximum(hole,step(1.,.86,d+.35*fine)); C=over(C,rgb('d9a090'),step(1.35,1.05,d+.35*fine)*.5)
    return C,h,.57-.10*fine+.10*groove,glow,np.where(hole>.5,.02,.25+.75*step(.05,.5,v))
x0=0; strips=[]
for i,(k,back,tall) in enumerate(((0,0,.105),(0,1,.085),(1,0,.060),(1,1,.055))):
    y0=int((TALL+.004+sum((.105,.085,.060,.055)[:i])+.003*i)*N0); h_=int(tall*N0); got=[]
    def f(u,v): C,h,rough,glow,thin=flesh(u,v,k,back); got.append((glow,thin)); return C,h,rough
    sheet.tile(0,y0,N0,h_,2.4,.46,f); sheet.H[y0:y0+h_,:,3]=got[0][0].reshape(h_,N0); sheet.X[y0:y0+h_,:]=got[0][1].reshape(h_,N0); strips.append((y0/N0,h_/N0))
def round_weights(th,t):
    # The middle goes with the ring it grows from, the rest with the two nearest of the ten bones
    W=np.zeros((len(th),len(names))); a=(th/(2*np.pi)*LOBES)%LOBES; i=np.floor(a).astype(int); f=a-i; f=f*f*(3-2*f); up=step(.0,.22,t); W[:,names.index("collar")]=1-up; R=names.index("rim0"); np.add.at(W,(np.arange(len(th)),R+i%LOBES),up*(1-f)); np.add.at(W,(np.arange(len(th)),R+(i+1)%LOBES),up*f); return W
for k,(nt,nv) in enumerate(((300,12),(190,8))):
    u=np.linspace(0,1,nt+1); v=np.linspace(0,1,nv+1)**.85; Ug,Vg=[a.ravel() for a in np.meshgrid(u,v,indexing='ij')]; th=(Ug-.5)*2*np.pi; P=leaf(th,Vg,k); e=1e-3; N=unit(np.cross(leaf(th+e,Vg,k)-leaf(th-e,Vg,k),leaf(th,np.clip(Vg+e,0,1),k)-leaf(th,np.clip(Vg-e,0,1),k))); N*=np.sign(-N[:,2:3].mean())
    j=np.arange((nt+1)*(nv+1)).reshape(nt+1,nv+1); F=np.concatenate([np.stack([j[:-1,:-1],j[1:,:-1],j[:-1,1:]],-1).reshape(-1,3),np.stack([j[1:,:-1],j[1:,1:],j[:-1,1:]],-1).reshape(-1,3)]); W=round_weights(th,Vg)
    for back in (0,1):
        Q=P-N*(.013*(1-Vg**2))[:,None]*back; n=N*(-1 if back else 1); G=F.copy(); c=np.cross(Q[G[:,1]]-Q[G[:,0]],Q[G[:,2]]-Q[G[:,0]]); bad=np.einsum('ij,ij->i',c,n[G].sum(1))<0; G[bad]=G[bad][:,::-1]; y0,h_=strips[k*2+back]; add(Q,n,np.stack([Ug*.999+.0005,y0+h_*(.01+.98*Vg)],1),G,W,2,1.+Vg)
# ---- claws, along the very bottom of the sheet ----
TILE=[(i/8+.004,.966,.117,.031) for i in range(8)]
for i in range(8):
    def strip(u,v,i=i):
        p=np.stack([np.cos(u*6.283)*.02+i,v*.12,np.sin(u*6.283)*.02],1); f=cloud(p*V(1,.12,1),.009,310+i,3); return over(over(rgb('1a1416'),rgb('4f4544'),np.clip(.45+.6*f,0,1)),rgb('b9a893'),step(.55,1.05,v+.12*f)*.75),.0006*f,.34+.08*f
    sheet.tile(int(TILE[i][0]*N0),int(TILE[i][1]*N0),int(TILE[i][2]*N0),int(TILE[i][3]*N0),.10,.12,strip)
n_=0
def claw(bone,a,b,c,r):
    global n_
    M.horn(bone,a,b,c,r,TILE[n_%8],0,8,6,flat=.80,blunt=.05); Y.append(np.zeros(len(M.b[-1]['P']))); n_+=1
for m,s_ in ((1,"r"),(-1,"l")):
    for t in TOES: a,l,r,c=t; claw("h"+s_+"4",toe(t,l-.012,.046,m),toe(t,l+c*.62,.082,m),toe(t,l+c,.004,m),r*.80)
    for a,b,c,d in FINGERS: f=V(m,1,1); c,d,b=V(*c)*f,V(*d)*f,V(*b)*f; g=unit(c-b); claw("f"+s_+"3",c-g*.004,c+g*.050+V(0,0,-.022),d,.0150)
claw("tail3",(0,.946,1.372),(0,.957,1.430),(0,.952,1.490),.0125)      # a point of horn on its tail
sheet.save("cinderling"); flags=np.concatenate(Y); M.finish("cinderling",bones,near=.06,reach=.50,flags=lambda P,N,off:flags,big=BIG)
print("EYES",[([round(float(x)*BIG,4) for x in c],round(r*BIG,4),[round(float(x),2) for x in g]) for c,r,g in EYES])
