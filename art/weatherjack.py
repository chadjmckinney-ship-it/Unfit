import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Weatherjack, from the concept of 2026-12-27: a knee-high desert forager that stands on two sprung legs and
# listens for storms with a pair of ears like leaves of green glass.
# Sculpted at about three times its size, then brought down by BIG. Its coat is drawn by weatherjack_fur.gdshader in
# thin layers, so each point also carries how long the fur is there (red) and which way it is combed (UV2.y). Green marks the ears.
# Run: blender -b --python art/weatherjack.py -- <folder>, then art/bake_painted.gd
BIG=.30; TAN='b5774a'; SOFT=lambda p:np.abs(p[...,0]); rgb=col
HIP,KNEE,HOCK,HEEL=(.160,.740,.090),(.205,.545,-.130),(.190,.315,.125),(.218,.070,-.030)
ARM,ELBOW,WRIST=(.150,1.140,-.200),(.212,1.000,-.150),(.150,1.058,-.390)
EAR=V(.205,1.665,-.105)       # where an ear leaves the head
bones=[["body",-1,[0,.76,.06]],["chest",0,[0,.98,-.08]],["neck",1,[0,1.22,-.19]],["head",2,[0,1.46,-.22]],["nose",3,[0,1.58,-.47]],
 ["tail1",0,[0,.62,.27]],["tail2",5,[0,.30,.62]],["tail3",6,[0,.185,1.04]]]
def frame(m):
    # Along the ear, up it, and out of its hollow side
    u=unit(V(m*.66,.05,.64)); v=unit(V(0,1,0)-u*u[1]); return u,v,np.cross(v,u)*m
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones); u,v,w=frame(m); E=V(*f(EAR))
    bones+=[["f%s1"%s,1,f(ARM)],["f%s2"%s,n,f(ELBOW)],["f%s3"%s,n+1,f(WRIST)],["h%s1"%s,0,f(HIP)],["h%s2"%s,n+3,f(KNEE)],["h%s3"%s,n+4,f(HOCK)],["h%s4"%s,n+5,f(HEEL)]]
    bones+=[["ear%s"%s,3,E.tolist()],["ear%so"%s,n+7,(E+u*.40+v*.05).tolist()],["ear%st"%s,n+7,(E+u*.12+v*.05).tolist()],["ear%sb"%s,n+7,(E+u*.12-v*.03).tolist()]]
names=[b[0] for b in bones]
EYE=(V(.1130,1.640,-.386),.0500,unit(V(.76,.10,-.64)))

def shape(q):
    # The ear as it sits in space: hollow side forward, its top edge rolled over, a ripple along its lower lobe
    a,b=q[...,0],q[...,1]; r2=((a-.47)/.40)**2+((b-.085)/.37)**2; w=.105*r2-.090+.030*step(.24,.45,b)*step(.75,.35,a)-.020*np.sin((a-.30)*13)*step(.0,-.20,b); return w*step(.02,.22,a)
def leaf(q,m): u,v,w=frame(m); E=EAR*V(m,1,1); return E+q[...,0:1]*u+q[...,1:2]*v+shape(q)[...,None]*w

# ---- the animal itself ----
B=Body()
for y,z,rx,rz in ((.70,.055,.215,.280),(.86,-.005,.205,.268),(1.01,-.085,.180,.222),(1.13,-.150,.160,.180)): B.ball("body" if y<.95 else "chest",(0,y,z),(rx,.19,rz),TAN,.10)
B.cone("chest",(0,1.10,-.165),(0,1.25,-.200),.166,.152,TAN,.08)
B.cone("neck",(0,1.22,-.200),(0,1.45,-.235),.153,.156,TAN,.07)
# Tail: thick at the root, a waist, then a long heavy brush lying on the sand
for a,b,ra,rb,n in (((0,.66,.22),(0,.50,.385),.178,.156,"tail1"),((0,.50,.385),(0,.335,.565),.156,.148,"tail1"),((0,.335,.565),(0,.225,.780),.148,.150,"tail2"),((0,.225,.780),(0,.185,1.03),.150,.157,"tail2"),((0,.185,1.03),(0,.180,1.34),.157,.162,"tail3"),((0,.180,1.34),(0,.186,1.52),.162,.150,"tail3"),((0,.186,1.52),(0,.190,1.62),.150,.110,"tail3")): B.cone(n,a,b,ra,rb,TAN,.06)
# Head: a rounded skull, full cheeks and a short soft muzzle
B.ball("head",(0,1.612,-.258),(.170,.116,.190),TAN,.05,rot=-.12)
B.ball("head",(.096,1.508,-.258),(.112,.096,.138),TAN,.07,True)
B.cone("head",(0,1.628,-.350),(0,1.598,-.500),.104,.060,TAN,.05)
B.cone("head",(0,1.528,-.300),(0,1.540,-.485),.116,.058,TAN,.05)
lobe(B,"head",(.088,1.690,-.430),(.150,1.692,-.290),.026,.8,TAN,.030,(0,1,0),True)        # brow
B.ball("head",tuple(EYE[0]-EYE[2]*.006),(EYE[1]*1.17,)*3,TAN,.034,True)
B.ball("nose",(.034,1.566,-.520),(.046,.040,.054),TAN,.022,True)          # whisker pads
B.ball("nose",(0,1.527,-.508),(.043,.031,.048),TAN,.016)                  # chin
B.ball("nose",(0,1.606,-.548),(.027,.022,.030),TAN,.018)                  # nose
B.ball("nose",(.0145,1.606,-.570),(.0125,.0120,.0115),TAN,.010,True)
def opening(m):
    # A round eye in a ring, a touch longer than it is tall. Behind the eyeball lies a shut lid, seen when the game hides the eye
    c,ball,g=EYE; c=c*V(m,1,1); g=g*V(m,1,1); a=unit(np.cross(V(0,1,0),g))*m; b=np.cross(g,unit(np.cross(V(0,1,0),g)))
    def f(p): q=p-c; u,v,w=q@a,q@b,q@g; v=v+.10*u; return np.maximum(np.maximum((np.hypot(u/(ball*.90),v/(ball*np.where(v>0,.80,.76)))-1)*ball*.7,ball*.20-w),ball*.86-np.linalg.norm(q,axis=-1))
    return f
for m in (1,-1): c=EYE[0]*V(m,1,1); B.shapes.append(Made("head",opening(m),c-.09,c+.09,TAN,.005,True))
B.ball("nose",(.0165,1.603,-.583),(.0062,.0050,.0120),TAN,.006,True,cut=True)
def lips(p):
    # The split under the nose, and a small smile either side of it
    x=np.abs(p[...,0]); y=1.545-.024*step(.0,.030,x)+.030*step(.030,.080,x); return np.minimum(np.hypot(p[...,1]-y,np.maximum(x-.066,0)),np.hypot(x,np.maximum(np.maximum(1.545-p[...,1],p[...,1]-1.590),0)*1.))
B.shapes.append(Made("nose",lambda p:np.maximum(lips(p)-.0024,p[...,2]+.485),(-.10,1.49,-.62),(.10,1.61,-.47),TAN,.007,True))
# Root of each ear: a funnel of gristle, with ribs running out into the glass
for m,s in ((1,"r"),(-1,"l")):
    u,v,w=frame(m); E=EAR*V(m,1,1); b="ear"+s; at=lambda x,y,z=0:E+u*x+v*y+w*z
    B.cone("head",(m*.105,1.600,-.150),at(-.02,-.01),.082,.066,TAN,.05); B.cone(b,at(-.02,-.01),at(.085,.015,-.010),.062,.040,TAN,.04)
    for path,r0,r1 in (((( -.01,.030),(.075,.058),(.145,.112),(.186,.195),(.210,.285),(.252,.366)),.046,.0100),(((.0,.004),(.09,.012),(.17,.026)),.046,.0100),(((-.01,-.028),(.08,-.050),(.17,-.070),(.27,-.086)),.042,.0085)):
        run=np.linspace(r0,r1,len(path)); Q=[leaf(V(*a)[None],m)[0] for a in path]
        for i in range(len(path)-1): B.cone(b,Q[i],Q[i+1],run[i],run[i+1],TAN,.030 if i==0 else .010)
    B.shapes.append(Lobe(b,at(-.012,-.012,.030),at(.085,.012,.030),.034,.8,TAN,.020,w,True))       # the hollow
# Arms, held up against the chest
lobe(B,"f*1",(.120,1.210,-.190),(.212,.985,-.150),.082,.8,TAN,.05,pair=True)
B.ball("f*2",(.210,1.002,-.158),(.058,.058,.060),TAN,.03,True)
B.cone("f*2",(.208,1.004,-.175),(.156,1.054,-.375),.062,.045,TAN,.03,True)
B.ball("f*3",(.143,1.052,-.415),(.043,.032,.046),TAN,.022,True)
FINGERS=[[(.168,1.044,-.428),(.173,1.004,-.474),(.166,.952,-.482),(.156,.888,-.452)],[(.141,1.046,-.440),(.138,1.002,-.492),(.131,.944,-.498),(.122,.872,-.464)],[(.114,1.046,-.430),(.103,1.008,-.474),(.095,.960,-.480),(.088,.900,-.450)]]
for a,b,c,_ in [(a,b,tuple(V(*c)*.55+V(*d)*.45),d) for a,b,c,d in FINGERS]: B.cone("f*3",a,b,.0200,.0180,TAN,.008,True); B.ball("f*3",b,(.0190,)*3,TAN,.005,True); B.cone("f*3",b,c,.0175,.0158,TAN,.005,True); B.ball("f*3",c,(.0165,.0175,.0165),TAN,.004,True)
# Legs: great round haunches, thin shins, a long foot flat on the ground
B.ball("h*1",(.162,.700,.058),(.150,.236,.250),TAN,.06,True,rot=-.18)
B.cone("h*1",(.165,.690,.000),(.205,.555,-.110),.146,.100,TAN,.07,True)
B.ball("h*2",(.206,.548,-.118),(.080,.080,.076),TAN,.03,True)
B.cone("h*2",(.202,.530,-.105),(.192,.350,.090),.102,.058,TAN,.05,True)
lobe(B,"h*2",(.200,.520,-.040),(.192,.330,.115),.046,.8,TAN,.024,pair=True)          # calf and heel cord
B.ball("h*3",(.190,.315,.116),(.058,.054,.054),TAN,.022,True)
B.cone("h*3",(.191,.300,.108),(.214,.100,-.040),.052,.054,TAN,.03,True)
for x in (-.018,.018): B.cone("h*3",(.191+x,.300,.095),(.214+x*1.5,.105,-.055),.022,.024,TAN,.014,True)      # long bones showing through
B.ball("h*4",(.218,.062,-.026),(.060,.062,.058),TAN,.026,True)
B.cone("h*4",(.220,.078,-.050),(.232,.060,-.260),.062,.058,TAN,.03,True)
TOES=[(-.092,-.420,.0340),(-.033,-.505,.0385),(.034,-.500,.0385),(.092,-.410,.0340)]       # across, how far forward, how thick
FOOT=lambda t,k:V(.222+.012*k+t[0]*(.62+.38*k),(.066,.057,.047,.043)[int(round(k*3))],-.120+(t[1]+.120)*k)
for t in TOES:
    q=[FOOT(t,k/3) for k in range(4)]; r=t[2]
    B.cone("h*4",q[0],q[1],r*1.05,r*.98,TAN,.022,True); B.cone("h*4",q[1],q[2],r*.98,r*1.02,TAN,.012,True); B.ball("h*4",tuple(q[2]+V(0,.004,0)),(r*1.10,)*3,TAN,.010,True); B.cone("h*4",q[2],q[3],r*1.02,r*.92,TAN,.008,True)
    B.ball("h*4",tuple(q[3]*V(1,0,1)+V(0,.016,.004)),(r*.95,.016,r*1.05),TAN,.012,True)
B.block("h*4",(.225,-.10,-.22),(.17,.10,.40),TAN,.004,.004,True,cut=True)
quick=float(os.environ.get("QUICK","1")); CELL=.0050*quick

# ---- which way the coat lies, and how long it is ----
WAYS={"body":(0,-.80,.55),"chest":(0,-.93,.34),"neck":(0,-.98,.16),"head":(0,-.22,.97),"nose":(0,.05,1.),"tail1":(0,-.66,.75),"tail2":(0,-.25,.97),"tail3":(0,.0,1.),
 "f*1":(.28,-.86,.40),"f*2":(-.26,.24,-.93),"f*3":(-.05,-.45,-.89),"h*1":(.10,-.99,.05),"h*2":(-.03,-.70,.70),"h*3":(.08,-.84,-.53),"h*4":(0,-.10,-1.),"ear*":(.60,.05,.70)}
COMB=np.array([unit(V(*WAYS[n if n in WAYS else n[0]+"*"+n[2:] if n[0] in "fh" else "ear*"])*V(-1 if n[0] in "fh" and n[1]=="l" or n[:4]=="earl" else 1,1,1)) for n in names])
LO=np.array([-.50,-.04,-.66]); GRID=.020; DIM=(np.array([.50,1.98,1.78])-LO)/GRID; DIM=np.ceil(DIM).astype(int)
_g=(np.stack(np.meshgrid(*[np.arange(k) for k in DIM],indexing='ij'),-1).reshape(-1,3)*GRID+LO); FIELD=spread(lambda q:(lambda w:w/w.sum(1,keepdims=True))(weights(B,q,names,.030)),_g,n=20000).reshape(*DIM,len(names)).astype(np.float32); say("coat mapped")
def belongs(p):
    def f(p):
        q=np.clip((p-LO)/GRID,0,DIM-1.001); i=q.astype(int); t=q-i; out=0
        for x in (0,1):
            for y in (0,1):
                for z in (0,1): out=out+FIELD[i[:,0]+x,i[:,1]+y,i[:,2]+z]*((t[:,0] if x else 1-t[:,0])*(t[:,1] if y else 1-t[:,1])*(t[:,2] if z else 1-t[:,2]))[:,None]
        return out
    return spread(f,p)
ID=lambda *a:[names.index(n) for n in a]
def pick(W,*a): return W[:,[i for i,n in enumerate(names) if n in a or (n[0] in "fh" and n[0]+"*"+n[2:] in a) or (n[:3]=="ear" and "ear*" in a)]].sum(1)
def front(p):
    # 1 down the middle of its throat, chest and belly, 0 on its sides and back
    y=p[:,1]; mid=np.interp(y,[.45,.70,.86,1.01,1.13,1.45],[.10,.045,-.010,-.085,-.150,-.215]); turn=np.arctan2(SOFT(p),-(p[:,2]-mid)+1e-9); return turn
def eyeward(p):
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1)-EYE[0]; g=EYE[2]; a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a); u,v=q@a,q@b; v=v+.10*u; return np.linalg.norm(q,axis=1)/EYE[1],np.hypot(u/(EYE[1]*.90),v/(EYE[1]*.78)),q@g,u/EYE[1],v/EYE[1]
def coatlong(p,W):
    x,y,z=SOFT(p),p[:,1],p[:,2]; t=front(p); bib=step(1.05,.60,t)*pick(W,"body","chest","neck"); head=pick(W,"head"); far=eyeward(p)[0]
    L=.034*pick(W,"body")+.033*pick(W,"chest")+.030*pick(W,"neck")+.034*pick(W,"h*1")+.004*pick(W,"f*3")*step(1.0,1.04,y)+.016*pick(W,"f*1")+.011*pick(W,"f*2")+.036*pick(W,"tail1")+.040*pick(W,"tail2")+.046*pick(W,"tail3")+head*np.interp(z,[-.50,-.40,-.28,-.14],[.005,.011,.018,.026])+.0055*pick(W,"ear*")
    L=L+.010*bib+pick(W,"h*2")*np.interp(y,[.31,.42,.56],[.005,.016,.032])+.002*pick(W,"h*3"); return L*step(1.08,1.34,far)*(1-.8*pick(W,"nose"))
_tail=[]
def tailwise(p):
    # Where a spot is on the tail as if it were pulled straight: across, out from its middle, and along
    if not _tail:
        c=smooth(np.array([(.80,.05),(.66,.22),(.50,.385),(.335,.565),(.225,.780),(.185,1.03),(.180,1.34),(.188,1.80)]),20); _tail.extend([c,np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))])])
    c,run=_tail; q=p[:,1:3]; best=np.full(len(p),9.); off=np.zeros(len(p)); s=np.zeros(len(p))
    for i in range(len(c)-1):
        ba=c[i+1]-c[i]; l=np.linalg.norm(ba); g=ba/l; r=q-c[i]; t=np.clip(r@g,0,l); d=np.linalg.norm(r-t[:,None]*g,axis=1); w=d<best; best=np.where(w,d,best); off=np.where(w,r@V(g[1],-g[0]),off); s=np.where(w,run[i]+t,s)
    return p[:,0],off,s
def hair(p,W,size,seed,k=.10):
    # Noise drawn out along the way the coat lies on each part of it
    q=p+.007*np.stack([noise(p,.05,seed+1),noise(p,.05,seed+2),noise(p,.05,seed+3)],1); out=np.zeros(len(p))
    for i,d in enumerate(COMB):
        on=np.flatnonzero(W[:,i]>.02)
        if len(on) and names[i][:4]=="tail": a,b_,c=tailwise(q[on]); out[on]+=W[on,i]*noise(np.stack([a,b_+3.,c*k],1),size,seed)
        elif len(on): a=q[on]; out[on]+=W[on,i]*noise(a-np.outer(a@d,d)*(1-k),size,seed)
    return out
def folds(p):
    W=belongs(p); L=coatlong(p,W); furry=step(.008,.028,L); y=p[:,1]; bare=pick(W,"h*3","h*4","f*3")+.6*pick(W,"f*2")+pick(W,"ear*")*.8
    lock=hair(p,W,.034,3,.22); h=.0042*furry*lock*(1-.7*pick(W,"tail1","tail2","tail3"))
    # Loose skin in fine creases round the ankles, knuckles and ear roots
    q=p+.012*np.stack([noise(p,.05,11),noise(p,.05,12),noise(p,.05,13)],1); w=np.abs(noise(q*V(1,1.7,1),.021,14)); joint=np.exp(-((y-.315)/.075)**2)*pick(W,"h*3","h*2")+np.exp(-((p[:,2]+.02)/.06)**2)*pick(W,"h*4")+.6*pick(W,"f*3")+.22*pick(W,"ear*"); h=h+.0022*(step(0,.30,w)-.7)*np.clip(joint,0,1)*(1-furry)
    far,lid,out,_,_=eyeward(p); return h*step(1.3,1.9,far)*(1-pick(W,"nose"))+.0016*np.exp(-((far-1.24)/.10)**2)*(out>-.02)

# ---- colour ----
STRIPE=np.array([(-.520,1.592,.006),(-.440,1.572,.0150),(-.340,1.540,.0225),(-.250,1.490,.0250),(-.190,1.440,.0150)])
def stripe(p):
    q=p[:,[2,1]]; best=np.full(len(p),9.); along=np.zeros(len(p))
    for i in range(len(STRIPE)-1):
        a,b=STRIPE[i],STRIPE[i+1]; ba=(b-a)[:2]; t=np.clip(((q-a[:2])@ba)/(ba@ba),0,1); d=np.linalg.norm(q-a[:2]-t[:,None]*ba,axis=1)/(a[2]+(b[2]-a[2])*t); w=d<best; best=np.where(w,d,best); along=np.where(w,(i+t)/(len(STRIPE)-1),along)
    return best,along
def coat(p,n):
    W=belongs(p); x,y,z=SOFT(p),p[:,1],p[:,2]; L=coatlong(p,W); furry=step(.004,.022,L); lump=cloud(p,.085,30,3); rag=cloud(p,.024,31,3); fine=hair(p,W,.0042,40,.055); lock=hair(p,W,.0100,50,.09); tuft=hair(p,W,.024,60,.16); fur=np.clip(.5+.42*fine+.42*lock+.28*tuft,0,1); q=p+.010*np.stack([noise(p,.05,11),noise(p,.05,12),noise(p,.05,13)],1)
    head,nose,body,neck,chest=[pick(W,a) for a in ("head","nose","body","neck","chest")]; thigh,shin,foot=pick(W,"h*1"),pick(W,"h*2"),pick(W,"h*3","h*4"); arm,fore,hand=pick(W,"f*1"),pick(W,"f*2"),pick(W,"f*3"); tail=pick(W,"tail1","tail2","tail3"); ear=pick(W,"ear*"); trunk=body+neck+chest
    ragged=.16*rag+.07*tuft+.08*lock
    # Cinnamon, deeper down the spine and on the haunches, sandier down the limbs
    warm=over(rgb('8e5338'),rgb('d29a72'),np.clip(.24+.58*fur,0,1)); sand=over(rgb('a6755a'),rgb('dbb196'),np.clip(.22+.62*fur,0,1)); cream=over(rgb('cfa983'),rgb('f7e4c9'),np.clip(.20+.75*fur,0,1))
    C=over(warm,rgb('a8633f'),np.clip(.35*lump+.10,0,.4)); spine=trunk*step(2.45,2.95,front(p)+.6*ragged)+tail*0; C=over(C,over(rgb('75402b'),rgb('ab694a'),fur),spine*.40)
    t=front(p); bib=np.clip(trunk*step(1.02,.74,t+.75*ragged)*step(.40,.50,y)+thigh*step(.80,.55,t+.6*ragged)*step(.12,.075,x)+(head+nose)*step(1.548,1.505,y+.10*(z+.4)+.10*ragged)*step(-.16,-.26,z+.05*ragged),0,1)
    limb=np.clip(foot+hand+.85*fore+.55*arm*step(-.10,-.22,z)+shin*step(.56,.40,y+.05*ragged),0,1); C=over(C,sand,limb*.85); C=over(C,cream,bib*.95)
    under=tail*step(-.05,-.55,n[:,1]+.5*ragged+.05)*step(1.45,1.10,z); C=over(C,cream,under*.85)
    # Tail tip dipped in slate blue, ragged where it starts, further along underneath
    dip=tail*step(1.10,1.34,z+.10*np.clip(n[:,1],-1,1)+.55*ragged); C=over(C,over(rgb('17333c'),rgb('4a7c8c'),np.clip(.10+.72*fur+.2*lump,0,1)),dip*.96); rim_=np.exp(-((dip-.5)/.25)**2)*tail; C=over(C,over(rgb('6f8f86'),rgb('b7c3ae'),fur),rim_*.35)
    # Face: paler round the eyes and down the muzzle, a charcoal bar under each eye with ivory flecks in it
    far,lid,out,eu,ev=eyeward(p); pale=(head+nose)*np.clip(step(2.1,1.35,far+1.2*ragged)*.60+step(-.40,-.50,z+.10*ragged)*step(1.63,1.59,y+.05*ragged)*.85+nose*.35,0,1); C=over(C,over(rgb('bd8f74'),rgb('e8cbb6'),np.clip(.2+.8*fur,0,1)),pale*.72)
    d,along=stripe(np.stack([x,y,z],1)); bar=(head+.7*nose)*step(1.12,.84,d+.55*rag+.35*lock)*step(.02,.05,x)*step(1.25,1.4,far); C=over(C,over(rgb('17161b'),rgb('4a474e'),np.clip(.15+.75*fur,0,1)),bar*.95); a=cells(p*V(1,1.35,.8),.0205,70); fleck=bar*step(.30,.16,a[0]+.10*rag)*step(.60,.64,a[2])*step(.80,.55,d); C=over(C,rgb('f6e6c0'),fleck)
    # Nose, lips and the dots its whiskers grow from
    N_=np.linalg.norm((np.stack([x,y,z],1)-V(.006,1.606,-.572))/V(.030,.0215,.027),axis=1); pink=nose*step(1.18,.88,N_+.10*rag); peb=cells(p,.0042,80); C=over(C,over(rgb('a9605a'),rgb('e2a596'),np.clip(.55+.45*lump+.35*step(.05,.3,peb[1])-.2,0,1)),pink); lip=nose*step(.0085,.0025,lips(p))*step(-.48,-.50,z); C=over(C,rgb('6b3531'),lip*.72)
    dots=np.zeros(len(p))
    for r in range(3):
        for k in range(4): c=V(.044+.012*k,1.579-.0165*r+.003*k,0); dots=np.maximum(dots,step(.0044,.0022,np.hypot(x-c[0],y-c[1]))*nose*step(-.49,-.51,z))
    C=over(C,rgb('5a3a2c'),dots*.75); hole=np.linalg.norm((np.stack([x,y,z],1)-V(.0165,1.603,-.580))/V(.0080,.0066,.013),axis=1); C=over(C,rgb('2a1110'),step(1.35,.85,hole)*nose)
    # Lids: a dark wet rim, bare skin in fine rings, and a shut lid of short fur behind the eye
    rim2=step(1.30,1.06,lid)*step(-.01,.012,out); C=over(C,rgb('2b1a12'),rim2*.92); shut=step(1.20,1.00,lid)*step(-.01,.012,out)*step(1.07,.99,far); C=over(C,over(rgb('b0845f'),rgb('e6c49c'),np.clip(.4+.5*fine+.3*lock,0,1)),shut); C=over(C,rgb('1a0f0c'),shut*step(.10,.04,np.abs(ev+.16+.16*np.cos(eu*1.9))))
    # Bare skin: pinker in the creases, grey-brown on the fingers
    crease=step(.22,.03,np.abs(noise(q*V(1,1.7,1),.021,14))); bare=np.clip(1-furry,0,1); C=over(C,rgb('8a5540'),crease*bare*np.clip(foot+hand+ear,0,1)*.24); tips=np.clip(hand*step(1.00,.93,y),0,1); C=over(C,over(rgb('4d4038'),rgb('8f7a69'),fur),tips*.85); toe=foot*step(-.36,-.50,z)*step(.06,.03,y); C=over(C,rgb('a98f78'),toe*.3)
    gristle=over(rgb('96583f'),rgb('d79c80'),np.clip(.50+.35*lump+.40*lock+.25*fine,0,1)); C=over(C,gristle,ear*.90); hollow=ear*step(.035,-.01,(np.stack([x,y,z],1)-EAR)@frame(1)[2]*-1+.012); C=over(C,rgb('8c4a3c'),hollow*0)
    h=(.0011*fine+.0019*lock+.0014*tuft)*(.25+.75*furry)-.0012*crease*bare*(1-nose)+.0005*nose*pink*step(.05,.3,peb[1]); h=h*(1-rim2)
    rough=np.clip(.86-.10*fur-.34*pink-.45*rim2*(1-shut)-.10*bare*np.clip(foot+hand+ear,0,1)+.04*lump,.15,.95); shade_=np.clip(.86+.26*fur,0,1.1); return C*shade_[:,None],h,rough,np.zeros(len(p)),np.zeros(len(p))

# ---- cut it up to lay it flat ----
def cut(p,n):
    who=belongs(p).argmax(1); right=(p[:,0]>0).astype(int); out=right+0; w=np.isin(who,ID("head","nose")); out[w]=2+right[w]; w=np.isin(who,ID("tail1","tail2","tail3")); out[w]=4+right[w]; at=lambda n:names.index(n)
    for m,s_ in ((1,"r"),(-1,"l")):
        q=p*V(m,1,1); base=10+(m>0)*30
        w=who==at("f"+s_+"1"); out[w]=base+(q[w][:,0]<np.interp(q[w][:,1],[1.00,1.14],[.205,.150]))
        w=who==at("f"+s_+"2"); out[w]=base+2+(q[w][:,1]<np.interp(q[w][:,2],[-.390,-.150],[1.058,1.000]))
        w=who==at("f"+s_+"3"); D=np.stack([np.min([np.linalg.norm(q[w]-(V(*a)*(1-t)+V(*b)*t),axis=1) for a,b in ((g[0],g[1]),(g[1],g[2])) for t in (.3,.65,1.)],0) for g in FINGERS],1); on=D.argmin(1); palm=np.linalg.norm(q[w]-V(.143,1.052,-.410),axis=1)<.044; up=n[w]@unit(V(m*.1,.35,-.9))>0; out[w]=np.where(palm,base+4,base+6+on*2)+up
        L=[V(.150,.95,.05),V(*HIP),V(*KNEE),V(*HOCK),V(*HEEL)][::-1]
        for k,b in enumerate(("1","2","3")): w=who==at("h"+s_+b); out[w]=base+12+k*2+(q[w][:,0]<np.interp(q[w][:,1],[a[1] for a in L],[a[0] for a in L]))
        w=who==at("h"+s_+"4"); g=q[w]; k=np.clip((-.120-g[:,2])/.36,0,1); X=np.stack([.222+.012*k+t[0]*(.62+.38*k) for t in TOES],1); on=np.abs(X-g[:,0:1]).argmin(1); far=g[:,2]<-.24; sole=(n[w][:,1]<-.8)&(g[:,1]<.012); out[w]=np.where(far,base+18+on*2+(g[:,0]>X[np.arange(len(g)),on]),base+26+(g[:,0]>.224)); out[w]=np.where(sole,base+28,out[w])
        w=np.isin(who,[at("ear"+s_+e) for e in ("","o","t","b")]); fr=frame(m); out[w]=base+8+((p[w]-EAR*V(m,1,1))@fr[2]>0)
    return out

# ---- the ears ----
RIM=np.array([(.076,.060),(.150,.120),(.190,.200),(.212,.285),(.255,.370),(.340,.425),(.430,.448),(.520,.443),(.610,.413),(.700,.350),(.775,.250),(.815,.150),(.828,.040),(.808,-.070),(.750,-.170),(.670,-.235),(.590,-.255),(.505,-.240),(.440,-.195),(.385,-.135),(.310,-.092),(.215,-.076),(.120,-.070)])
def smooth(q,k):
    # A curve through every point
    q=np.concatenate([[2*q[0]-q[1]],q,[2*q[-1]-q[-2]]]); out=[]
    for i in range(1,len(q)-2):
        for t in np.arange(k)/k: a,b,c,d=q[i-1:i+3]; out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(out+[q[-2]])
EDGE=smooth(RIM,4)
def inside(q):
    x,y=q[:,0],q[:,1]; a,b=EDGE,np.roll(EDGE,-1,0); c=np.zeros(len(q),bool)
    for (x0,y0),(x1,y1) in zip(a,b): c^=((y0>y)!=(y1>y))&(x<(x1-x0)*(y-y0)/(y1-y0+1e-12)+x0)
    return c
def rimward(q):
    d=np.full(len(q),9.)
    for a,b in zip(EDGE,EDGE[1:]): ba=b-a; t=np.clip(((q-a)@ba)/(ba@ba),0,1); d=np.minimum(d,np.linalg.norm(q-a-t[:,None]*ba,axis=1))
    return d
def grow():
    # Veins, laid out the way a leaf's are: each spot joins the vein that gives it the shortest run home, so a few trunks
    # leave the root and fork again and again on their way to the rim. Then every line is eased into a curve
    r=np.random.default_rng(21); root=V(.045,-.004)
    def scatter(gap,n,lo):
        q=r.uniform((.06,-.27),(.84,.46),(n,2)); q=q[inside(q)]; q=q[rimward(q)>lo]; out=[]
        while len(q): out.append(q[0]); q=q[np.linalg.norm(q-q[0],axis=1)>gap]
        return np.array(out)
    far=lambda q:np.linalg.norm(q-root,axis=1); at=[root]; up=[-1]; run=[0.]
    def join(q,home,reach):
        for p in q[np.argsort(far(q))]:
            Q=np.array(at); d=np.linalg.norm(Q-p,axis=1); cost=d**1.25*reach**-.25+home*np.array(run); cost[d>max(reach,d.min()*1.02)]=99; i=int(cost.argmin()); at.append(p); up.append(i); run.append(run[i]+d[i])
    rim=smooth(RIM[4:-3],6); rim=rim[::5]; join(np.concatenate([scatter(.046,7000,.030),rim]),.80,.125); main=len(at)
    join(scatter(.0165,16000,.007),.12,.05)
    # Each run between two joints is cut in three, then eased
    A=[at[0]]; U=[-1]; where=[0]
    for i in range(1,len(at)):
        a=A[where[up[i]]]; j=where[up[i]]
        for t in (1/3,2/3,1.): A.append(a+(at[i]-a)*t); U.append(j); j=len(A)-1
        where.append(j)
    A=np.array(A); U=np.array(U); load=np.zeros(len(A)); kids=np.bincount(U[1:],minlength=len(A))
    for i in range(len(A)-1,-1,-1):
        load[i]+=kids[i]==0
        if U[i]>=0: load[U[i]]+=load[i]
    held=(kids==0)|(U<0)
    for _ in range(14):
        S=np.zeros_like(A); w=np.zeros(len(A)); np.add.at(S,U[1:],A[1:]*load[1:,None]); np.add.at(w,U[1:],load[1:]); mean=S/np.maximum(w,1e-9)[:,None]; new=.36*A+.32*A[U]+.32*mean; A=np.where(held[:,None],A,new)
    return A,U,load
VAT,VUP,LOAD=grow(); say("veins",len(VAT),"ends",int((LOAD==1).sum()))
TALL=.600; N0=int(os.environ.get("SHEET","2048")); BOX=(.030,-.275,.815,.740); TW=.420; TH=TW*BOX[3]/BOX[2]; TY=TALL+.008
def veins(w,h):
    # How deep inside a vein each spot of the ear's picture is: 1 in its middle, 0 at its edge, under that outside it; and how thick it is
    best=np.full((h,w),-9.,np.float32); big=np.ones((h,w),np.float32); s=BOX[2]/w; soft=.0032
    for i,u in enumerate(VUP):
        if u<0: continue
        a,b=VAT[u],VAT[i]; r0,r1=[.00075+.00098*min(l,300.)**.50 for l in (LOAD[u] if VUP[u]>=0 else LOAD[i],LOAD[i])]; m=max(r0,r1)*2.2+.012; x0,y0=((np.minimum(a,b)-m-V(*BOX[:2]))/s).astype(int); x1,y1=((np.maximum(a,b)+m-V(*BOX[:2]))/s).astype(int)+1; x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,w),min(y1,h)
        if x1<=x0 or y1<=y0: continue
        gx=BOX[0]+(np.arange(x0,x1)+.5)*s-a[0]; gy=(BOX[1]+(np.arange(y0,y1)+.5)*s-a[1])[:,None]; ba=b-a; t=np.clip((gx*ba[0]+gy*ba[1])/(ba@ba),0,1); d=np.hypot(gx-t*ba[0],gy-t*ba[1]); r=r0+(r1-r0)*t; v=1-d/r; q=np.s_[y0:y1,x0:x1]; z=v>best[q]; best[q]=np.where(z,v,best[q]); big[q]=np.where(z,r,big[q])
    return best,big
def glass(u,v):
    w,h=int(TW*N0),int(TH*N0); q=np.stack([BOX[0]+u*BOX[2],BOX[1]+v*BOX[3]],1); p=np.stack([q[:,0],q[:,1],q[:,0]*0],1); e=rimward(q); V_,R_=[a.ravel() for a in veins(w,h)]; vein=step(-.05,.35,V_); near=np.exp(-np.maximum(-V_*R_,0)/.0070)*(1-vein)*step(.0012,.0045,R_); turn_=np.arctan2(q[:,1]+.004,q[:,0]-.02); away=np.hypot(q[:,0]-.02,q[:,1]); fibre=cloud(np.stack([turn_*.60,away*.20,0*u],1)+3.,.034,212,3)
    warp=.060*np.stack([noise(p,.16,201),noise(p,.16,202),0*u],1)+.018*np.stack([noise(p,.05,203),noise(p,.05,204),0*u],1); s=p+warp; swirl=cloud(s,.130,205,4); thread=1-step(0,.20,np.abs(noise(s+.5,.052,206)+.4*noise(s,.021,207))); bright=1-step(0,.16,np.abs(noise(s*V(1,1.6,1)+2.,.090,208)))
    # Deep teal over the middle, sea green outside it, and warm yellow-green where it thins toward the lower lobe
    low=np.clip(step(.10,-.20,q[:,1]+.10*swirl)+.45*step(.45,.80,q[:,0]+.12*swirl)*step(.05,-.12,q[:,1])+.25*step(.62,.82,q[:,0]),0,1); C=over(rgb('17706a'),rgb('4fbf9f'),np.clip(.46+.46*swirl+.34*fibre,0,1)); C=over(C,rgb('cdd274'),np.clip(low*.55+.30*step(.42,.10,away),0,.7)); C=over(C,rgb('a9e6cc'),np.clip(thread*.10+bright*.22+.25*step(.25,.9,fibre),0,.5)*(1-.4*low)); C=over(C,rgb('dfcf72'),near*.42)
    root=step(.25,.09,np.hypot(q[:,0]-.03,q[:,1]*1.1)); flesh=over(rgb('96583f'),rgb('d79c80'),np.clip(.45+.5*cloud(p,.030,210,3),0,1)); thick=step(.0022,.0085,R_); K=over(rgb('c2a052'),rgb('a4633f'),thick); K=over(K,rgb('d9a26c'),np.clip(V_,0,1)*.40); C=over(C,K,vein*(.50+.50*thick)); C=over(C,flesh,root); lip=step(.0150,.0040,e); C=over(C,rgb('24404a'),lip*.9)
    hgt=.0060*np.sqrt(np.clip(V_,0,1))*np.clip(R_/.009,.18,1)+.0010*swirl+.0009*thread; glow=np.clip(near*.55+vein*(1-thick)*.7+.15*bright,0,1)*(1-root)*(1-lip); thin=np.clip(1-.80*vein*(.35+.65*thick)-.9*root-.8*lip,.06,1); EXTRA.append((glow,thin)); return C,hgt,np.clip(.20+.32*vein+.42*root+.25*lip-.05*thread,.12,.8)
EXTRA=[]
def earweights(q,s):
    W=np.zeros((len(q),len(names))); f=np.degrees(np.arctan2(q[:,1]-.01,np.maximum(q[:,0]-.06,.001))); t=step(8,46,f)*step(.10,.24,np.hypot(q[:,0]-.06,q[:,1])); b=step(-4,-26,f)*step(.12,.28,np.hypot(q[:,0]-.06,q[:,1])); o=step(.26,.56,q[:,0])*(1-t)*(1-b); W[:,names.index("ear%st"%s)]=t; W[:,names.index("ear%sb"%s)]=b; W[:,names.index("ear%so"%s)]=o; W[:,names.index("ear"+s)]=np.clip(1-t-b-o,0,1); return W

# ---- build ----
Part.wide=1.5; body=Part(B,CELL,24000,folds,coat,cut,1.); body.prune([],few=120); body.denser={2:1.9,3:1.9,8+10:1.3,9+10:1.3,8+40:1.3,9+40:1.3}
P,N,U,F,_=lay([body],TALL)[0]; N=body.lean(P); T=tangents(P,N,U,F)[0]; sheet=Skin(N0); M=Animal(names); Y=[]; sheet.paint(body,P,N,U,F,T); say("skin painted")
def add(P,N,U,F,w,off,mark,T=None,tint=(0,0,0)): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(mark,float),(len(P),)))
W=belongs(P); d=W@COMB; d=unit(d-N*np.einsum('ij,ij->i',d,N)[:,None]); bi=np.cross(N,T[:,:3])*T[:,3:4]; turn=np.arctan2(np.einsum('ij,ij->i',d,bi),np.einsum('ij,ij->i',d,T[:,:3])); L=coatlong(P,W)
w=weights(B,P,names,.032); w/=w.sum(1,keepdims=True)
for m,s in ((1,"r"),(-1,"l")):
    # The gristle that runs out along the glass folds with it
    u_,v_,_w=frame(m); q=P-EAR*V(m,1,1); share=w[:,names.index("ear"+s)].copy(); w[:,names.index("ear"+s)]=0; w+=share[:,None]*earweights(np.stack([q@u_,q@v_],1),s)
firm=pick(w,"head","nose","h*4","h*3","f*3","ear*"); add(P,N,U,F,w,1-step(.35,.65,firm),turn,T,np.stack([L/.05,L*0,L*0],1)); print("FUR longest",L.max().round(3))
sheet.tile(0,int(TY*N0),int(TW*N0),int(TH*N0),BOX[2],BOX[3],glass); a=np.s_[int(TY*N0):int(TY*N0)+int(TH*N0),0:int(TW*N0)]; sheet.H[a[0],a[1],3]=EXTRA[0][0].reshape(int(TH*N0),int(TW*N0)); sheet.X[a]=EXTRA[0][1].reshape(int(TH*N0),int(TW*N0))
from mathutils.geometry import delaunay_2d_cdt
STEP=.030; g=np.stack(np.meshgrid(np.arange(.05,.85,STEP),np.arange(-.28,.47,STEP*.866)),-1); g[1::2,:,0]+=STEP/2; g=g.reshape(-1,2); g=g[inside(g)]; g=g[rimward(g)>STEP*.45]
pts=np.concatenate([EDGE,g]); n_=len(EDGE); got=delaunay_2d_cdt([tuple(map(float,q)) for q in pts],[(i,(i+1)%n_) for i in range(n_)],[],1,1e-6); q=np.array([v[:] for v in got[0]]); f3=np.array([f for f in got[2]])
STRIP=(.430,TY,.560,.030); say("ear",len(f3),"triangles")
def ridgeline(u,v):
    # The rolled rim: slate, with pale beads along it
    p=np.stack([np.cos(u*6.283)*.012,v*2.2,np.sin(u*6.283)*.012],1); f=cloud(p*V(1,.3,1),.006,320,3); bead=cells(p*V(1,.55,1),.020,322); dot=step(.24,.12,bead[0])*step(.45,.5,bead[2]); C=over(rgb('14262e'),rgb('3d6370'),np.clip(.42+.6*f,0,1)); return over(C,rgb('c9d8b8'),dot*.75),.0008*f+.0007*dot,.36+.1*f
def across(f): return lambda u,v:f(v,u)
sheet.tile(int(STRIP[0]*N0),int(STRIP[1]*N0),int(STRIP[2]*N0),int(STRIP[3]*N0),2.2,.075,across(ridgeline))
for m,s in ((1,"r"),(-1,"l")):
    P=leaf(q,m); e=1e-3; N=unit(np.cross(leaf(q+V(e,0),m)-leaf(q-V(e,0),m),leaf(q+V(0,e),m)-leaf(q-V(0,e),m)))*-m; N*=np.sign((N@frame(m)[2]).mean()); G=f3.copy(); c=np.cross(P[G[:,1]]-P[G[:,0]],P[G[:,2]]-P[G[:,0]]); bad=np.einsum('ij,ij->i',c,N[G].sum(1))<0; G[bad]=G[bad][:,::-1]
    add(P,N,np.stack([(q[:,0]-BOX[0])/BOX[2]*TW,TY+(q[:,1]-BOX[1])/BOX[3]*TH],1),G,earweights(q,s),0,np.clip(rimward(q)/.2,0,1),tint=(0,1,0))
    # Its rim, a cord running right round
    line=smooth(RIM[1:-1],5); C3=leaf(line,m); D=unit(np.gradient(C3,axis=0)); k=len(line); r=.0105*np.interp(np.linspace(0,1,k),[0,.12,.5,.9,1.],[1.5,1.05,1.,.8,.5]); sides=6; x=unit(np.cross(D,frame(m)[2])); y=np.cross(D,x); P=[];N=[];U=[];wt=[]; run=np.linspace(0,1,k)
    for j in range(sides+1): a=2*np.pi*j/sides; o=np.cos(a)*x+np.sin(a)*y; P.append(C3+o*r[:,None]); N.append(o); U.append(np.stack([STRIP[0]+STRIP[2]*(.01+.98*run),STRIP[1]+STRIP[3]*(.04+.92*np.full(k,j/sides))],1)); wt.append(earweights(line,s))
    P,N,U,wt=[np.concatenate(a) for a in (P,N,U,wt)]; G=[]
    for j in range(sides):
        for i in range(k-1): a=j*k+i; G+=[[a,a+1,a+k],[a+1,a+k+1,a+k]]
    G=np.array(G); c=np.cross(P[G[:,1]]-P[G[:,0]],P[G[:,2]]-P[G[:,0]]); bad=np.einsum('ij,ij->i',c,N[G].sum(1))<0; G[bad]=G[bad][:,::-1]; add(P,N,U,G,wt,0,0.)
# ---- claws and whiskers ----
TILE=[(.430+i*.070,TY+.040,.062,.060) for i in range(8)]; HAIR=[(.430+i*.070,TY+.108,.062,.050) for i in range(4)]
for i in range(8):
    def horn_(u,v,i=i): p=np.stack([np.cos(u*6.283)*.02+i,v*.10,np.sin(u*6.283)*.02],1); f=cloud(p*V(1,.12,1),.008,310+i,3); return over(over(rgb('4a4038'),rgb('8d8274'),np.clip(.45+.6*f,0,1)),rgb('2b2521') if i>3 else rgb('c9bda8'),step(.35,1.05,v+.12*f)*.6),.0005*f,.36+.08*f
    sheet.tile(*[int(a*N0) for a in TILE[i]],.08,.10,horn_)
for i in range(4):
    def hair_(u,v,i=i): return over(over(rgb('f3e6cf'),rgb('c9a57c'),np.full(len(u),i/5.)),rgb('8f6a4a'),step(.25,.0,v)*.6),0*u,.5+0*u
    sheet.tile(*[int(a*N0) for a in HAIR[i]],.01,.10,hair_)
def spike(bone,a,b,c,r,tile,**k): M.horn(bone,a,b,c,r,tile,0,tint=(0,0,0),**k); Y.append(np.zeros(len(M.b[-1]['P'])))
r=np.random.default_rng(4)
for m,s_ in ((1,"r"),(-1,"l")):
    f=V(m,1,1)
    for i,t in enumerate(TOES): e=FOOT(t,1.); spike("h"+s_+"4",(e+V(0,.012,.012))*f,(e+V(t[0]*.08,.012,-.034))*f,(e+V(t[0]*.12,-.026,-.046))*f,t[2]*.50,TILE[i],sides=8,rings=5,flat=.85,blunt=.10)
    for i,(a,b,c,d) in enumerate(FINGERS): b,c,d=V(*b),V(*c)*.55+V(*d)*.45,V(*d); g=unit(c-b); spike("f"+s_+"3",(c-g*.004)*f,(c+g*.026+V(0,0,-.004))*f,(d+V(0,-.004,.006))*f,.0125,TILE[4+i],sides=8,rings=5,blunt=.08)
    # Long whiskers off the pads, and a spray of feelers over each eye that stand up when the air is charged
    for i in range(3):
        for k in range(4): a=V(.044+.012*k,1.579-.0165*i+.003*k,-.548+.018*k+.002*i); l=r.uniform(.20,.34)*(1 if k<3 else .8); g=unit(V(.80+.1*k,.10-.24*i+r.normal(0,.06),-.30+.24*k)); spike("nose",a*f,(a+g*l*.55+V(0,.012,0))*f,(a+g*l+V(0,-.05-.02*i,.05))*f,.0021,HAIR[(i+k)%4],sides=3,rings=7,blunt=.20)
    for k in range(5): a=V(.060+.016*k,1.705+.003*k-.0012*k*k,-.375+.022*k); l=r.uniform(.16,.28); g=unit(V(.18+.18*k+r.normal(0,.05),.92,.12+r.normal(0,.12))); spike("head",a*f,(a+g*l*.5)*f,(a+g*l+V(.03,0,.05))*f,.0019,HAIR[k%4],sides=3,rings=6,blunt=.20)
sheet.save("weatherjack"); flags=np.concatenate(Y); M.finish("weatherjack",bones,near=.06,reach=.50,flags=lambda P,N,off:flags,big=BIG)
c,e,g=EYE; print("EYE",[round(float(x)*BIG,4) for x in c],round(e*BIG,4),[round(float(x),2) for x in g]); print("BONES",[(b[0],[round(c*BIG,4) for c in b[2]]) for b in bones if b[0] in ("head","earr","body","hr1","hr4")])
