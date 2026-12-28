import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
from painted import _box
# The Stormback, from the concept of 2026-12-27: the Keeper of the Glass Flats. A low armoured giant on four trunks of legs,
# plated in ironstone, with six pairs of amber blades standing out of the grooves between the plates of its back.
# Measured straight off the three-view sheet, and sculpted at a fifth of its size: the game stands it up SIZE times as big
# (stormback_body.gd), which makes it 13 m from nose to tail and nearly 6 m to the tips of its blades.
# Q() turns a spot on the sheet's side view into a place on the animal. z is 0 half way along its back.
# Run: blender -b --python art/stormback.py -- <folder>, then art/bake_painted.gd
HIDE='4b343a'; rgb=col; SOFT=lambda p:np.abs(p[...,0]); quick=float(os.environ.get("QUICK","1")); CELL=.0085*quick
K=.003016; X0,Y0=800.,635.
def Q(x,y,X=0.): return V(X,(Y0-y)*K,(x-X0)*K)
def sheet_(p): return p[...,2]/K+X0,Y0-p[...,1]/K
def rbox(a,b,r): return np.sqrt(np.maximum(a+r,0)**2+np.maximum(b+r,0)**2)+np.minimum(np.maximum(a,b)+r,0)-r
def raw(q,size=1.,seed=0):
    # The same noise as painted.noise, but safe to call from inside a shape while it is being sculpted
    q=q/size+seed*17.31; i=np.floor(q).astype(int); t=q-i; t=t*t*(3-2*t); out=0
    for x in (0,1):
        for y in (0,1):
            for z in (0,1): out=out+_box[(i[...,0]+x)&63,(i[...,1]+y)&63,(i[...,2]+z)&63]*(t[...,0] if x else 1-t[...,0])*(t[...,1] if y else 1-t[...,1])*(t[...,2] if z else 1-t[...,2])
    return out
def nearest(q,L):
    best=np.full(q.shape[:-1],1e9); s=np.zeros_like(best); w=np.zeros_like(best); run=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(L,axis=0),axis=1))])
    for i in range(len(L)-1): a,b=L[i],L[i+1]; ba=b-a; e=q-a; t=np.clip((e@ba)/(ba@ba),0,1); d=np.linalg.norm(e-t[...,None]*ba,axis=-1); k=d<best; best=np.where(k,d,best); s=np.where(k,run[i]+t*(run[i+1]-run[i]),s); w=np.where(k,np.sign(ba[0]*e[...,1]-ba[1]*e[...,0]),w)
    return best,s,w
def within(q,E):
    x,y=q[:,0],q[:,1]; c=np.zeros(len(q),bool)
    for (x0,y0),(x1,y1) in zip(E,np.roll(E,-1,0)): c^=((y0>y)!=(y1>y))&(x<(x1-x0)*(y-y0)/(y1-y0+1e-12)+x0)
    return c
def signed(q,E): d=nearest(q,np.concatenate([E,E[:1]]))[0]; return np.where(within(q,E),d,-d)

# ---- trunk and head: their outlines from the side, how wide they are and how square ----
class Tube:
    # rows of: sheet x, top, bottom, the height it is widest at, half its width in metres, how square above that, and below
    def __init__(s,keys):
        k=np.array(keys,float); x=np.arange(k[0,0],k[-1,0]+.25,.5); r=np.stack([np.interp(x,k[:,0],k[:,i]) for i in range(1,7)],1); g=np.exp(-(np.arange(-40,41)/14.)**2); g/=g.sum()
        sm=np.stack([np.convolve(np.pad(c,40,mode='edge'),g,'valid') for c in r.T],1); w=np.clip(np.minimum(x-x[0],x[-1]-x)/22.,0,1)[:,None]; t=r*(1-w)+sm*w
        s.Z=(x-X0)*K; s.T=np.stack([(Y0-t[:,0])*K,(Y0-t[:,1])*K,(Y0-t[:,2])*K,t[:,3],t[:,4],t[:,5]],1)
    def section(s,z): return [np.interp(z,s.Z,s.T[:,i]) for i in range(6)]
    def ring(s,x,y,z):
        top,bot,mid,half,nu,nd=s.section(z); up=y>mid; hy=np.where(up,top-mid,mid-bot)+1e-4; n=np.where(up,nu,nd); u,v=np.abs(x)/half+1e-6,np.abs(y-mid)/hy+1e-6; return (u**n+v**n)**(1/n),u,v,n,half,hy
    def d(s,p):
        z=p[...,2]; f,u,v,n,hx,hy=s.ring(p[...,0],p[...,1],z); g=s.ring(p[...,0],p[...,1],z+.012)[0]-s.ring(p[...,0],p[...,1],z-.012)[0]; k=f**(1-n); q=np.sqrt((u**(n-1)*k/hx)**2+(v**(n-1)*k/hy)**2+(g/.024)**2); return np.maximum((f-1)/q,np.maximum(s.Z[0]-z,z-s.Z[-1]))
    def skin(s,x,X):
        # How high the hide is at a spot on the back
        top,bot,mid,half,nu,nd=s.section((x-X0)*K); return mid+(top-mid)*np.maximum(1-(np.abs(X)/half)**nu,0)**(1/nu)
TRUNK=Tube([(536,452,541,500,.200,2.1,2.2),(560,442,549,498,.245,2.1,2.2),(572,428,555,497,.278,2.1,2.2),(580,419,560,496,.300,2.1,2.2),(600,411,571,496,.352,2.1,2.3),(620,406,582,497,.405,2.1,2.3),(640,401,591,499,.443,2.15,2.4),(660,396,597,500,.466,2.2,2.5),(700,390,603,502,.486,2.2,2.5),
 (740,387,605,503,.494,2.2,2.5),(780,385,607,503,.496,2.2,2.5),(820,386,607,503,.494,2.2,2.5),(860,390,604,503,.487,2.2,2.5),(900,397,604,503,.474,2.2,2.5),(940,407,606,505,.450,2.2,2.4),(980,427,610,512,.403,2.1,2.2),(1010,452,613,522,.345,2.0,2.0),
 (1040,476,617,535,.285,2.0,1.85),(1070,498,620,551,.250,2.0,1.8),(1100,519,622,566,.225,2.0,1.8),(1140,539,624,580,.192,2.0,1.8),(1180,555,624,589,.160,2.0,1.85),(1220,569,624,597,.126,2.0,1.9),(1260,583,623,604,.092,2.0,2.0),(1295,597,622,610,.056,2.0,2.0),(1314,607,620,614,.026,2.0,2.0),(1322.5,613.5,616.5,615,.004,2.0,2.0)])
# Its skull is narrow on top and heavy in the jowl, under a brow plate far wider than it is
SKULL=Tube([(459.5,496,511,503,.034,2.2,2.2),(462,488,520,504,.084,2.5,2.4),(466,485,526,505,.113,2.7,2.6),(472,482,530,506,.129,2.8,2.6),(480,479,534,508,.139,2.6,2.5),(490,474,538,510,.146,2.3,2.4),(500,468,540,512,.151,1.7,2.3),(510,462,541,512,.158,1.38,2.3),
 (520,457,541,512,.178,1.36,2.3),(530,453,541,510,.198,1.6,2.3),(540,452,542,506,.218,1.8,2.2),(550,448,544,502,.234,2.0,2.2),(562,443,547,499,.248,2.1,2.2)])

# ---- joints ----
F1,F2,F3,FP=Q(652,474,.30),Q(676,546,.44),Q(645,606,.40),Q(640,621,.40)
H1,H2,H3,HP=Q(948,470,.28),Q(918,546,.43),Q(952,606,.40),Q(946,621,.40)
SPINE=[("body",-1,(900,500)),("chest",0,(800,497)),("neck",1,(588,492)),("head",2,(548,494)),("jaw",3,(545,516)),("tail1",0,(1040,545)),("tail2",5,(1100,570)),("tail3",6,(1160,586)),("tail4",7,(1215,597)),("tail5",8,(1268,605))]
bones=[[n,p,Q(*q).tolist()] for n,p,q in SPINE]
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones); bones+=[["f%s1"%s,1,f(F1)],["f%s2"%s,n,f(F2)],["f%s3"%s,n+1,f(F3)],["h%s1"%s,0,f(H1)],["h%s2"%s,n+3,f(H2)],["h%s3"%s,n+4,f(H3)]]
# Its eye: where the ball sits, how big, which way it looks
GAZE=unit(V(.74,.06,-.67)); BALL=.027; _t=np.linspace(.30,0.,3001); _q=np.stack([_t,np.full_like(_t,Q(516,481)[1]),np.full_like(_t,Q(516,481)[2])],1); EYE=(_q[np.argmax(SKULL.d(_q)<0)]-GAZE*BALL*.62,BALL,GAZE)
# Blades, front to back: where each stands (sheet x, then how far off the middle), its tip (sheet x, sheet y, off the middle), half its breadth, half its thickness
BLADES=[((640,17),(668,304,26),.056,.035),((707,30),(755,275,61),.064,.040),((785,50),(849,256,100),.070,.044),((857,66),(951,246,144),.072,.045),((916,72),(1021,274,187),.066,.041),((971,75),(1060,322,204),.058,.036)]
ROOTS=[]; TIPS=[]
for (x,X),(tx,ty,tX),W_,T_ in BLADES: tip=Q(tx,ty,tX*K); on=V(X*K,float(TRUNK.skin(x,X*K)),(x-X0)*K); ROOTS.append(on); TIPS.append(tip)
for s,m in (("l",-1),("r",1)):
    for j in range(6): n=len(bones); bones+=[["b%s%d"%(s,j+1),1 if j<3 else 0,(ROOTS[j]*V(m,1,1)).tolist()],["t%s%d"%(s,j+1),n,(TIPS[j]*V(m,1,1)).tolist()]]
    bones.append(["eye"+s,3,(EYE[0]*V(m,1,1)).tolist()])
names=[b[0] for b in bones]

# ---- the animal under its armour ----
B=Body(); B.shapes.append(Made("body",TRUNK.d,V(-.56,Q(0,630)[1],TRUNK.Z[0]-.04),V(.56,Q(0,378)[1],TRUNK.Z[-1]+.04),HIDE,.05)); B.shapes.append(Made("head",SKULL.d,V(-.30,Q(0,552)[1],SKULL.Z[0]-.04),V(.30,Q(0,434)[1],SKULL.Z[-1]+.04),HIDE,.045))
lobe(B,"head",Q(514,519,.095),Q(548,511,.200),.078,.8,HIDE,.05,(1,.2,0),True)                      # jowls
horn(B,"head",Q(497,474,.040),Q(508,465,.100),Q(534,462,.150),.016,.016,HIDE,.035,True)          # the ridge over each eye
_d=unit(V(.62,.10,-.78)); _t=np.linspace(0,.2,2001); _q=Q(480,494,.030)+_t[:,None]*_d; NOSTRIL=_q[np.argmax(SKULL.d(_q)>0)]
B.ball("head",tuple(NOSTRIL-_d*.022),(.038,.027,.036),HIDE,.03,True)                                # the swell round each nostril
B.ball("head",Q(527,520.5,.176),(.020,.020,.024),HIDE,.02,True)                                # the knot of skin at the corner of its mouth
lobe(B,"head",Q(504,489,.088),Q(524,491,.120),.020,.8,HIDE,.025,(1,.3,-.4),True)               # the bag under each eye
B.cone("head",Q(463,516,0),Q(470,523,0),.030,.034,HIDE,.03)                                     # a blunt beak in the middle of the lip
for m in (1,-1): B.shapes.append(Shape('ball',"head",HIDE,.030,(EYE[0]-GAZE*.006)*V(m,1,1),r=V(BALL,BALL,BALL)*1.16))
# Mouth: the face stops along a line, and the jaw is a piece of its own below it
LIP=[(440,527.5),(466,527.8),(480,527.5),(492,527),(505,525.5),(515,523.3),(523,520.8),(530,525),(540,531),(553,539)]
MOUTH=np.array(LIP+[(553,600),(440,600)],float); MOUTHJ=np.array([(x,y-1.4) for x,y in LIP]+[(553,600),(440,600)],float)
def gape(p): x,y=sheet_(p); q=np.stack([x.ravel(),y.ravel()],1); return -signed(q,MOUTH).reshape(x.shape)*K
B.shapes.append(Made("head",gape,V(-.30,Q(0,560)[1],Q(455,0)[2]),V(.30,Q(0,514)[1],Q(554,0)[2]),HIDE,.006,True))
# Legs like trunks: a boulder of a shoulder, two fat lengths, a round pad
B.ball("f*1",Q(654,517,.35),(.158,.150,.190),HIDE,.09,True); B.cone("f*1",Q(656,518,.36),Q(668,556,.40),.168,.158,HIDE,.07,True); lobe(B,"f*1",Q(642,512,.43),Q(662,552,.455),.080,.8,HIDE,.05,(1,0,0),True)
B.cone("f*2",Q(668,556,.40),Q(647,598,.40),.156,.148,HIDE,.06,True); B.cone("f*3",Q(646,598,.40),Q(641,616,.40),.148,.152,HIDE,.05,True); B.ball("f*3",FP,(.176,.052,.140),HIDE,.04,True)
B.ball("h*1",Q(946,500,.315),(.180,.215,.235),HIDE,.09,True); B.cone("h*1",Q(946,502,.33),Q(926,552,.385),.172,.152,HIDE,.07,True); lobe(B,"h*1",Q(966,500,.405),Q(940,548,.44),.085,.8,HIDE,.05,(1,0,0),True)
B.cone("h*2",Q(926,552,.385),Q(951,598,.40),.150,.142,HIDE,.06,True); B.cone("h*3",Q(951,598,.40),Q(947,616,.40),.142,.146,HIDE,.05,True); B.ball("h*3",HP,(.166,.052,.130),HIDE,.04,True)
# Three fat toes on each foot, a claw on every one
TOES=[]
for leg,pad,xk in (("f",FP,618.),("h",HP,926.)):
    for j in ((-2,-1,0,1) if leg=="f" else (-1,0,1)):
        # A small one on the inside of each forefoot, set back, as the sheet has it
        small=j==-2; X=pad[0]+(-.160 if small else j*.094); out=-.016 if small else j*.012; back=14 if small else 3*abs(j)
        B.cone(leg+"*3",Q(xk+12+back,616,X),Q(xk+2+back,618.5,X+out*.3),.048*(.7 if small else 1),.043*(.7 if small else 1),HIDE,.012,True)
        TOES.append((leg,j,Q(xk-7+back,619 if not small else 624,X+out*.4),None,Q(xk-52+back+(10 if small else 5*abs(j)),632.5,X+out),.058*(.60 if small else 1-.07*abs(j))))
    for g in ((-1.5,-.5,.5) if leg=="f" else (-.5,.5)): B.ball(leg+"*3",Q(xk-4+(8 if g<-1 else 0),622,pad[0]+(g*.094 if g>-1 else -.130)),(.0065,.060,.034),HIDE,.012,True,cut=True)
ROOFS=[q for q in B.shapes if not q.cut and (q.bone in ("body","head") or q.bone[2:]=="1") and not (isinstance(q,Shape) and q.kind=="ball" and q.r.max()<.06)]
# A low gum of hide round the root of every blade
for j,((x,X),_,W_,T_) in enumerate(BLADES): B.ball("chest" if j<3 else "body",ROOTS[j],(T_*2.0,.026,W_*1.25),HIDE,.03,True)
_l=unit(V(.62,-.55,.50)); _l=unit(_l-_d*(_l@_d)); _s=np.cross(_d,_l)
def nostril(p):
    # A slit lying across the corner of its snout, its outer end low. Less than 0 inside
    q=np.concatenate([np.abs(p[...,:1]),p[...,1:]],-1)-(NOSTRIL-_d*.003); return (np.sqrt((q@_l/.0175)**2+(q@_s/.0088)**2+(q@_d/.016)**2)-1)*.0088
B.shapes.append(Made("head",nostril,V(-.12,NOSTRIL[1]-.03,NOSTRIL[2]-.03),V(.12,NOSTRIL[1]+.03,NOSTRIL[2]+.03),'1a0f10',.005,True))         # nostrils: slits on the corners of its snout
FORE=np.sign(-unit(np.cross(V(0,1,0),EYE[2]))[2])
def lids(q):
    c,ball,g=EYE; a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a); u,v,w=(q-c)@a,(q-c)@b,(q-c)@g; v=v+.22*u*FORE; return u,v,w,np.hypot(u/(ball*1.0),v/(ball*np.where(v>0,.74,.80)))
def opening(p): q=np.concatenate([np.abs(p[...,:1]),p[...,1:]],-1); u,v,w,l=lids(q); ball=EYE[1]; return np.maximum(np.maximum((l-1)*ball*.7,ball*.12-w),ball*.89-np.linalg.norm(q-EYE[0],axis=-1))
for m in (1,-1): c=EYE[0]*V(m,1,1); B.shapes.append(Made("head",opening,c-.05,c+.05,HIDE,.004,True))
B.shapes.append(Made("body",lambda p:p[...,1]-.004,V(-.62,-.24,-.80),V(.62,.03,.62),HIDE,.006,True))
LEGS={n:[q for q in B.shapes if q.bone==n and not q.cut] for n in names if n[0] in "fh" and n[1] in "lr"}
# Its lower jaw: what the mouth cut away, a hair taller so the lips meet
def jawd(p): x,y=sheet_(p); q=np.stack([x.ravel(),y.ravel()],1); fore=np.stack([p[...,0]/(1+.07*step(538,492,x)),p[...,1],p[...,2]+.0105*step(538,492,x)],-1); return np.maximum(np.minimum(SKULL.d(fore),TRUNK.d(p)+np.where(x<548,9.,0.)),-signed(q,MOUTHJ).reshape(x.shape)*K)
J=Body(); J.shapes.append(Made("jaw",jawd,V(-.30,Q(0,552)[1],Q(455,0)[2]),V(.30,Q(0,514)[1],Q(554,0)[2]),HIDE,.004))

# ---- what belongs to what ----
ORDER=["tail5","tail4","tail3","tail2","tail1","body","chest","neck","head"]; CUTS=[1268,1215,1160,1100,1040,800,588,548]; SOFTEN=[13,13,14,15,18,30,16,10]
def belongs(p):
    def f(p):
        W=np.zeros((len(p),len(names))); x,y=sheet_(p); t=np.minimum(TRUNK.d(p),SKULL.d(p)); by=(y>452)&(x>560)&(x<1030); near={}; pb=p[by]
        for n,q in LEGS.items():
            d=np.full(len(p),9.)
            if len(pb): d[by]=np.min([k.d(pb) for k in q],0)+np.where(pb[:,0]*(1 if n[1]=='r' else -1)<0,9.,0.)
            near[n]=d
        L=np.stack([t-.020]+list(near.values()),1); w=np.exp(-(L-L.min(1,keepdims=True))/.035); w/=w.sum(1,keepdims=True)
        for i,n in enumerate(near): W[:,names.index(n)]=w[:,i+1]
        for i,n in enumerate(ORDER): a=1. if i==0 else step(CUTS[i-1]+SOFTEN[i-1],CUTS[i-1]-SOFTEN[i-1],x); b=0. if i==len(ORDER)-1 else step(CUTS[i]+SOFTEN[i],CUTS[i]-SOFTEN[i],x); W[:,names.index(n)]=w[:,0]*a*(1-b)
        return W
    return spread(f,p)
def pick(W,*a): return W[:,[i for i,n in enumerate(names) if n in a or (n[0] in "fh" and n[1] in "lr" and len(n)==3 and n[0]+"*"+n[2:] in a)]].sum(1)
def legline(p):
    # How far down a leg: 0 at the shoulder or hip, 1 the elbow or knee, 2 the wrist or ankle, 3 the toes
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1); best=np.full(len(p),9.); s=np.zeros(len(p))
    for L in ([F1,F2,F3,FP+V(0,-.03,-.16)],[H1,H2,H3,HP+V(0,-.03,-.15)]):
        for i in range(3): ba=L[i+1]-L[i]; t=np.clip((q-L[i])@ba/(ba@ba),0,1); d=np.linalg.norm(q-L[i]-t[:,None]*ba,axis=1); w=d<best; best=np.where(w,d,best); s=np.where(w,i+t,s)
    return s
def eyeward(p): q=np.stack([SOFT(p),p[:,1],p[:,2]],1); u,v,w,l=lids(q); return np.linalg.norm(q-EYE[0],axis=1)/EYE[1],l,w,u*FORE/EYE[1],v/EYE[1]
def marks(p):
    # Where its skin folds: close wrinkles lying side by side, with a deeper fold every few. They ring the legs, the neck and the tail,
    # sweep down and back along its sides, and run back from the eye over its cheeks
    x,y=sheet_(p); W=belongs(p); leg=pick(W,"f*1","f*2","f*3","h*1","h*2","h*3"); low=pick(W,"f*2","f*3","h*2","h*3"); hd=pick(W,"head"); tail=step(1020,1075,x); neck=step(655,600,x)*(1-hd)
    q=p+.012*np.stack([noise(p,.12,11),noise(p,.12,12),noise(p,.12,13)],1); a1,a2,b1,b2=noise(p,.10,24),noise(p,.035,25),noise(p,.14,64),noise(p,.05,65); bare=1-.85*hd*step(522,500,x); on=step(.3,.7,leg)
    def lie(across,gap):
        # How far a spot is from the nearest wrinkle, 0 in the crease and 1 on the crown between two: fine ones, then the deep ones
        ph=across/gap+1.5*a1+.45*a2; ph2=across/(gap*3.1)+1.2*b1+.35*b2+.37; return np.stack([np.abs(ph-np.round(ph))*2,np.abs(ph2-np.round(ph2))*2],1)
    r=lie(q[:,1]*.45+q[:,2]*.89+.20*q[:,0],.0125); r=r+(lie(q[:,2]+.15*q[:,1],.0140)-r)*neck[:,None]; r=r+(lie(q[:,2],.0170)-r)*tail[:,None]; r=r+(lie(q[:,1]+.10*q[:,2],.0150)-r)*on[:,None]; r=r+(lie(q[:,1]*.50+q[:,2]*.87,.0105)-r)*hd[:,None]
    # A wrinkle runs a way and gives out, and another takes up beside it
    runs=step(-.45,.05,noise(p*V(.5,.5,.5),.045,66)+.6*a2); c=cells(q,.0125,26)
    return dict(x=x,y=y,X=SOFT(p),W=W,leg=leg,low=low,hd=hd,tail=tail,neck=neck,fold=step(.22,.05,r[:,1])*bare,swell=(1-(1-r[:,1])**2)*bare,line=step(.26,.07,r[:,0])*runs*bare,crown=r[:,0]*bare,crack=step(.10,.02,c[1])*(1-hd)*.5,cell=c[2])
LINES=[np.array(q,float) for q in ([(520,490),(530,500),(534,515),(530,530)],[(540,455),(556,470),(562,490),(560,515),(550,538)],[(522,527),(530,536),(545,546),(562,552)],[(470,498),(482,503),(497,508.5),(512,514.5),(523,520)],[(509,486),(498,489.5),(486,491.5),(477,492)],[(531,468),(543,480),(549,497),(546,514),(538,530),(528,544)],[(552,462),(566,478),(572,498),(568,520),(558,540)],[(502,477),(512,471.5),(524,471),(535,475)])]
def creases(x,y,X):
    # How far below the line of its lips (sheet px, less than 0 above it), and how near the nearest crease of its face
    dy=np.where((x<545)&(y>490)&(y<556),y-np.interp(x,[a for a,b in LIP],[b for a,b in LIP]),99.); w=(x<580)&(y>455)&(y<550)&(X>.03); d=np.full(len(x),99.); q=np.stack([x[w],y[w]],1)
    if w.any(): d[w]=np.min([nearest(q,L)[0] for L in LINES],0)
    return dy,d
def muzzle(p,m):
    # Small close scales down its muzzle, and the groove under its nose
    on=m['hd']*step(516,498,m['x']); sc=cells(p,.0080,27); return on,step(.16,.03,sc[1])*on,sc[2],np.exp(-(m['X']/.0065)**2)*(m['x']<472)*(m['y']>499)*(m['y']<528)
BASES=np.array([a for leg,j,a,b,c,r in TOES])
def arches(p):
    # The creases over the root of each claw: how near one is
    w=(p[:,1]<.16)&(np.abs(p[:,2])<.75); out=np.zeros(len(p)); q=np.stack([SOFT(p[w]),p[w][:,1],p[w][:,2]],1)
    if w.any(): d=np.min([np.linalg.norm(q-a,axis=1) for a in BASES],0); out[w]=np.exp(-((d-.060)/.0045)**2)+.8*np.exp(-((d-.078)/.0045)**2)+.6*np.exp(-((d-.097)/.005)**2)
    return out
def folds(p):
    m=marks(p); far,lid,out,eu,ev=eyeward(p); clear=step(1.3,2.4,far); depth=.0040+.0030*m['leg']+.0012*m['tail']-.0020*m['hd']
    h=(-depth*m['fold']+.35*depth*m['swell']-.0003*m['crack'])*clear+.0030*np.cos((far-1.30)*13.)*step(2.1,1.45,far)*step(1.02,1.16,far)*(out>-.03); dy,dc=creases(m['x'],m['y'],m['X']); front=step(532,520,m['x']); on,edge,_,groove=muzzle(p,m); h=h-.0038*arches(p); return h+.0016*cloud(p,.25,14,2)*(1-.7*m['hd'])+(np.where(dy>0,.0062,.0026)*np.exp(-((np.abs(dy)-3.6)/2.5)**2)-.0018*np.exp(-((dy+9.)/2.4)**2))*front-.0075*np.exp(-(dc/2.6)**2)*m['hd']+.0026*np.exp(-((dc-5.5)/3.)**2)*m['hd']-.0006*edge-.0036*groove

# ---- armour ----
# Every plate lies a little off the hide. The hide is mapped once so they can all ask how far out they are
ROOF=Body(); ROOF.shapes=ROOFS
_c=.0125; _l3=V(-.68,-.03,-1.10); _m=np.array([110,70,222]); _ax=[_l3[k]+np.arange(_m[k])*_c for k in range(3)]
SOLID=np.concatenate(list(pool.map(lambda x:ROOF.dist(np.stack(np.meshgrid(_ax[0][x:x+6],_ax[1],_ax[2],indexing='ij'),-1)),range(0,_m[0],6)))).astype(np.float32)
def hide_at(q):
    f=np.clip((q-_l3)/_c,0,_m-1.001); i=f.astype(int); t=f-i; out=0
    for x in (0,1):
        for y in (0,1):
            for z in (0,1): out=out+SOLID[i[:,0]+x,i[:,1]+y,i[:,2]+z]*(t[:,0] if x else 1-t[:,0])*(t[:,1] if y else 1-t[:,1])*(t[:,2] if z else 1-t[:,2])
    return out
def roof(q):
    # How far off the hide, and how far round from the top of its back
    top,bot,mid,half,nu,nd=TRUNK.section(q[:,2]); return hide_at(q),np.arctan2(np.abs(q[:,0])/half,(q[:,1]-mid)/(top-mid))
say("hide mapped")
def boxof(f,lo,hi,st=.02):
    ax=[np.arange(lo[k],hi[k],st) for k in range(3)]; w=np.argwhere(f(np.stack(np.meshgrid(*ax,indexing='ij'),-1))<st); return lo+w.min(0)*st-.035,lo+w.max(0)*st+.035
class Plate:
    k=.003; cut=False; thick=.022
    def wobble(s,q): return .0035*raw(q,.040,s.seed)+.002*raw(q,.014,s.seed+1)+.008*np.clip(raw(q,.05,s.seed+2)*2.4-.9,0,1)     # chipped edges
    def flat(s,q):
        # In from its edge (less than 0 inside), how far up off its underside, and where on it for the grain. Every blade stands in a socket
        e,up,g=s.lie(q); X=np.abs(q[:,0])
        for r,(_,_,W_,T_) in zip(ROOTS,BLADES): e=np.maximum(e,-(np.hypot((X-r[0])/(T_*1.75),(q[:,2]-r[2])/(W_*1.22))-1)*T_*1.75)
        return e,up,g
    def d(s,p): sh=p.shape[:-1]; e,up,_=s.flat(p.reshape(-1,3)); return rbox(e,np.abs(up-s.thick/2)-s.thick/2,.005).reshape(sh)
    def fit(s,weight): s.tone=col('8a4630'); s.lo,s.hi=boxof(s.d,V(-.66,.22,-1.08),V(.66,.82,1.0)); s.weight=weight; return s
class Band(Plate):
    # A plate bent over its back: from x0 to x1 along the spine, running down each side as far as te and sweeping back as it goes
    def __init__(s,x0,x1,slant,te,lift=(-.004,-.004),taper=.12,seed=1): s.x0,s.x1,s.slant,s.te,s.lift,s.taper,s.seed=x0,x1,slant,te,lift,taper,seed
    def lie(s,q):
        bd,th=roof(q); x=q[:,2]/K+X0; f=np.clip(th/s.te,0,1.6); xc=(s.x0+s.x1)/2+s.slant*f**1.3; hl=(s.x1-s.x0)/2*(1-s.taper*np.minimum(f,1)**2); w=s.wobble(q)
        u=np.clip((x-(xc-hl))/(2*hl+1e-6),0,1); return rbox((np.abs(x-xc)-hl)*K+w,(th-s.te)*.40+w,.016),bd-(s.lift[0]+(s.lift[1]-s.lift[0])*u),np.stack([q[:,2],th*.42],1)
class Shield(Plate):
    # A plate that is a roof of its own: pointed or rounded at the front, a ridge down the middle, falling away to each side, and swept back at its hind edge
    def __init__(s,rx,ry,fall,half,rear,seed,thick=.024,hug=False,bow=1.8): s.RX,s.RY,s.FALL,s.HALF,s.rear,s.seed,s.thick,s.hug,s.bow=rx,ry,fall,half,rear,seed,thick,hug,bow
    def lie(s,q):
        x,y=sheet_(q); X=np.abs(q[:,0]); half=np.interp(x,s.RX,s.HALF)+1e-4; surf=(Y0-(np.interp(x,s.RX,s.RY)+np.interp(x,s.RX,s.FALL)*np.minimum(X/half,1.4)**s.bow))*K
        if s.hug: surf=np.maximum(surf,TRUNK.skin(x,np.minimum(X,.49))+s.thick/2-.004)
        slope=(np.interp(x+1,s.RX,s.HALF)-np.interp(x-1,s.RX,s.HALF))/(2*K); w=s.wobble(q); back=s.rear[0]+(s.rear[1]-s.rear[0])*np.minimum(X/max(s.HALF),1)**1.5
        return rbox((X-half)/np.sqrt(1+slope**2)+w,np.maximum(s.RX[0]-x,x-back)*K+w,.014),q[:,1]-surf+s.thick/2,np.stack([q[:,0],q[:,2]*.5],1)
YS,XS=Q(0,517)[1],.35
class Pauldron(Plate):
    # A leaf of plate over each shoulder, standing off the leg at its lower edge
    thick=.024
    def __init__(s,m): s.m=m; s.seed=80+m
    def lie(s,q):
        bd,_=roof(q); x=q[:,2]/K+X0; X=q[:,0]*s.m; phi=np.arctan2(q[:,1]-YS,X-XS); u=(x-651)/60; v=(phi-(.74+.0040*(x-651)))/.72
        e=((np.abs(u)**2.3+np.abs(v)**2.3+1e-9)**(1/2.3)-1)*.15+s.wobble(q); return np.where(X<.05,np.maximum(e,.05),e),bd-(-.004+.030*step(0.,-1.,v)),np.stack([q[:,2],phi*.2],1)
def one(*a):
    w=np.zeros(len(names))
    for n,k in zip(a[::2],a[1::2]): w[names.index(n)]=k
    return w
PLATES=[Shield([463,470,480,500,520,540,556,562],[485,480,472,462,454,446,441,439],[0,2,4,9,14,19,23,23],[.0,.062,.125,.210,.236,.232,.215,.20],(557,557),71,.028,False,1.25).fit(one("head",1.)),
 Shield([523,540,560,580,600,612],[441,438,435,431,428,426],[6,16,26,34,38,40],[.10,.20,.25,.265,.265,.25],(578,611),72,.030,True,1.5).fit(one("neck",1.)),
 Shield([565,580,600,630,655,678],[410,407.5,404.5,400,397,400],[8,22,36,50,58,58],[.16,.28,.35,.385,.39,.37],(628,677),73,.030,True,1.5).fit(one("chest",1.))]
for m,s in ((1,"r"),(-1,"l")): PLATES.append(Pauldron(m).fit(one("chest",.5,"f%s1"%s,.5)))
#      from  to   sweep  how far down
BANDS=[(650,702,60,1.38),(713,778,40,1.42),(792,852,15,1.38),(863,912,5,1.25),(921,969,10,1.34),(974,1006,12,1.28),(1010,1034,10,1.15),(1039,1057,6,.95),(1062,1078,5,.78),(1084,1097,4,.60)]
for i,(a,b,sl,te) in enumerate(BANDS):
    k=float(step(800+30,800-30,(a+b)/2)); t1=float(step(1040-18,1040+18,(a+b)/2)); PLATES.append(Band(a,b,sl,te,seed=40+i).fit(one("chest",k,"body",(1-k)*(1-t1),"tail1",(1-k)*t1)))
SC=Body(); SC.shapes=PLATES; say("plates",len(PLATES))
def which(p):
    # The plate each spot is on, how far in from its edge, how far up through it (0 to 1) and where on it
    best=np.full(len(p),9.); k=np.zeros(len(p),int); E=np.zeros(len(p)); U=np.zeros(len(p)); G=np.zeros((len(p),2))
    for i,s in enumerate(PLATES):
        w=np.flatnonzero(np.all((p>s.lo)&(p<s.hi),1))
        if not len(w): continue
        e,up,g=s.flat(p[w]); d=rbox(e,np.abs(up-s.thick/2)-s.thick/2,.005); b=d<best[w]; w=w[b]; best[w]=d[b]; k[w]=i; E[w]=e[b]; U[w]=up[b]/s.thick; G[w]=g[b]
    return k,E,U,G
def strata(p):
    # Ironstone comes away in sheets: terraces, pits, and a raised lip round every plate
    k,E,U,G=spread(which,p); g=np.stack([G[:,0],G[:,1],k*.37],1); t=cloud(g*V(1,.35,1),.070,91,3)*2.2; lay_=np.floor(t)+step(.0,.22,t-np.floor(t)); pit=cells(g,.034,92)
    return (.0016*lay_-.0030*step(.30,.12,pit[0])*step(.72,.80,pit[2])+.0016*cloud(g,.018,93,3)-.0030*step(.045,.008,cells(g*V(.6,1,1),.075,98)[1]))*step(.25,.6,U)
def ironstone(p,n):
    k,E,U,G=spread(which,p); g=np.stack([G[:,0],G[:,1],k*.37],1); streak=cloud(g*V(.16,1,1),.012,94,3); lump=cloud(g,.11,95,3); fine=cloud(g,.016,96,3); grit=cloud(p,.006,97,2); t=cloud(g*V(1,.35,1),.070,91,3)*2.2; edge_=step(.0,.10,t-np.floor(t))*step(.30,.12,t-np.floor(t)); pit=cells(g,.034,92); hole=step(.30,.12,pit[0])*step(.72,.80,pit[2]); cr=step(.045,.008,cells(g*V(.6,1,1),.075,98)[1])
    C=over(rgb('653228'),rgb('9c573e'),np.clip(.48+.22*streak+.24*lump+.12*fine+.14*(np.floor(t)%2-.5),0,1)); C=over(C,rgb('c0734c'),np.clip(.45*step(.25,.85,streak+.5*lump)+.25*step(.4,.95,fine),0,.75)*.40); C=over(C,rgb('3a1814'),np.clip(hole*.7+cr*.42+edge_*.35,0,.9))
    rim=step(.0075,.001,-E)*step(.45,.9,U); C=over(C,over(rgb('a86a4c'),rgb('d2a280'),np.clip(.5+.6*fine+.4*grit,0,1)),np.clip(rim*(.35+.5*lump),0,.6)); dust=step(.45,.95,n[:,1])*np.clip(.35+grit+.6*fine,0,1)*step(.5,.9,U); C=over(C,rgb('b79a8c'),dust*.14)
    under=step(.34,.12,U)*step(.0,-.012,E+.004); C=over(C,rgb('1c1110'),np.clip(under,0,1)*.88); h=.0010*streak+.0009*fine+.0004*grit-.0016*cr-.0010*hole+.0012*edge_; return C*np.clip(.94+.12*fine,.7,1.2)[:,None],h,np.clip(.72-.10*streak+.10*cr-.10*rim+.12*under,.3,.95),np.zeros(len(p)),np.zeros(len(p))
def plate_cut(p,n):
    # Each plate comes apart into its top and its underside, and each of those into left and right, so none is laid out as a closed shell
    k,E,U,G=spread(which,p); k2,E2,U2,G2=spread(which,p+n*.005); under=((U2-U)*np.array([q.thick for q in PLATES])[k]<-.0015)&(k2==k); return k*4+under.astype(int)*2+(p[:,0]>0)

# ---- claws ----
class Claw:
    k=.006; cut=False
    def __init__(s,bone,a,c,r): s.bone,s.tone,s.a,s.c,s.r=bone,col('e0cbaa'),a,c,r; s.L=np.linalg.norm(c-a); s.u=(c-a)/s.L; s.s=unit(np.cross(s.u,V(0,1,0))); s.v=np.cross(s.s,s.u); s.lo=np.minimum(a,c)-r-.03; s.hi=np.maximum(a,c)+r+.03
    def where(s,p): e=p-s.a; return (e@s.u)/s.L,e@s.s,e@s.v
    def d(s,p):
        # Fat where it leaves the toe, round over the top, and down to a blunt point
        t,x,y=s.where(p); tc=np.clip(t,0,1); radial=np.hypot(x/.80,y)-s.r*((1-tc**1.25)**.86*.96+.04); along=(t-tc)*s.L; return np.where(np.abs(along)>0,np.hypot(np.maximum(radial,0),along),radial)*.8
KL=Body(); CLAWS=[]
for leg,j,a,b,c,r in TOES:
    for m,side_ in ((1,"r"),(-1,"l")): CLAWS.append(Claw(leg+side_+"3",a*V(m,1,1),c*V(m,1,1),r)); KL.shapes.append(CLAWS[-1])
KL.shapes.append(Made("fl3",lambda p:p[...,1]-.003,V(-.62,-.05,-.80),V(.62,.02,.62),'e0cbaa',.004,True))
def clawed(p):
    # Which claw, how far along it from the toe (0 to 1), and how far round it
    d=np.stack([q.d(p) for q in CLAWS]); k=d.argmin(0); t=np.zeros(len(p)); ang=np.zeros(len(p))
    for i,q in enumerate(CLAWS): w=k==i; a,x,y=q.where(p[w]); t[w]=a; ang[w]=np.arctan2(y,x)
    return k,t,ang
def ivory(p,n):
    # Ivory, grooved along its length, stained brown where the skin closes over it and worn pale at the point
    k,t,ang=clawed(p); lump=cloud(p,.03,301,3); fine=cloud(p,.008,300,3); groove=np.sin(ang*7+2.2*noise(p,.03,302)+k); line=step(.70,.98,groove)
    C=over(rgb('8f6f48'),rgb('d2b888'),np.clip(.62+.20*lump+.16*fine+.10*groove-.30*step(.30,.02,t),0,1)); C=over(C,rgb('6a4c34'),np.clip(step(.16,-.02,t+.05*lump)*.80+line*.26*step(.95,.3,t),0,.9)); C=over(C,rgb('eadcb8'),step(.72,1.,t)*.45)
    return C,.0003*groove*step(.95,.6,t)+.0006*fine+.0006*lump,np.clip(.40-.08*fine+.18*step(.25,0.,t)+.06*line,.25,.9),np.zeros(len(p)),np.zeros(len(p))
def claw_cut(p,n): k,t,ang=clawed(p); return k*2+(ang>0).astype(int)

# ---- paint for the hide ----
def leather(p,n):
    m=marks(p); x,y,X=m['x'],m['y'],m['X']; lump=cloud(p,.16,31,3); patch=cloud(p,.40,32,3); fine=cloud(p,.020,33,3); grit=cloud(p,.007,34,2)
    C=over(rgb('553f3d'),rgb('84655f'),np.clip(.52+.09*lump+.08*patch+.08*fine+.04*(m['cell']-.5),0,1)); rose=over(rgb('664a47'),rgb('a27e78'),np.clip(.50+.12*lump+.14*fine+.06*(m['cell']-.5),0,1)); C=over(C,rose,np.clip(m['leg']*.85+m['tail']*.55,0,1))
    # Its face is greyer, and paler down the muzzle
    face=m['hd']*step(536,486,x); C=over(C,over(rgb('57463f'),rgb('907d75'),np.clip(.42+.25*lump+.22*fine+.30*step(505,468,x),0,1)),face*.92)
    C=over(C,rgb('2a1c1c'),np.clip((m['fold']*.46+m['line']*.40)*(1+.25*m['leg'])+m['crack']*.08+arches(p)*.55,0,.9)); C=over(C,rgb('a98a86'),m['crown']**2*.10); C=over(C,rgb('9a6c70'),m['swell']*np.clip(.3+fine,0,1)*.22*(.4+.8*m['leg'])); C=over(C,rgb('2a1a1e'),step(.0,-.7,n[:,1])*(1-m['low'])*(1-.8*m['hd'])*.35)
    # Salt dust up its feet and along its belly, and old rust in scales down the top of its tail
    C=over(C,rgb('a08a82'),step(.17,.02,p[:,1]+.04*lump)*np.clip(.5+grit+.5*fine,0,1)*.42); sc=cells(p*V(1,1,.7),.030,35); scale=step(.30,.18,sc[0])*m['tail']*step(.2,.7,n[:,1])*step(1235,1095,x+70*sc[2]); C=over(C,over(rgb('6a2f24'),rgb('a85a3a'),sc[2]),scale*.8)
    # Eyes: a dark socket, a black rim, and a lid behind for when the ball is hidden
    far,lid,out,eu,ev=eyeward(p); C=over(C,rgb('1d1214'),step(1.75,1.1,far)*(out>-.04)*.55); edge=step(1.22,1.04,lid)*step(-.01,.012,out); C=over(C,rgb('0c0708'),edge*.9); shut=step(1.16,1.0,lid)*step(-.01,.012,out)*step(1.06,.98,far); C=over(C,over(rgb('3a2c2a'),rgb('6d5d57'),np.clip(.5+.4*fine,0,1)),shut); C=over(C,rgb('100a0a'),shut*step(.08,.03,np.abs(ev+.10)))
    hole=nostril(p)/.0088+1; C=over(C,rgb('0a0606'),step(1.30,.90,hole)); C=over(C,rgb('2a1c1c'),np.exp(-((hole-1.8)/.45)**2)*.40)
    # Mouth: a hard dark lip, and wet flesh where it opens
    q=np.stack([x,y],1); lipd=np.where((x<556)&(y>505)&(y<556),nearest(q,np.array(LIP[1:],float))[0],99.); flesh=over(rgb('32101a'),rgb('7a3238'),np.clip(.45+.4*lump+.3*fine-.5*step(480,540,x),0,1)); inside=step(3.2,1.2,lipd)*step(-.30,-.62,n[:,1])*(x<552); C=over(C,rgb('1a1010'),step(1.5,.5,lipd)*(1-inside)*.45); C=over(C,flesh,inside*.95)
    dy,dc=creases(x,y,X); on,edge,tint,groove=muzzle(p,m); C=over(C,rgb('1e1414'),np.clip(np.exp(-(dc/2.2)**2)*.72*m['hd']+np.exp(-((dy+9.)/2.2)**2)*step(532,520,x)*.25+edge*.30+groove*.5,0,.8)); C=C*(1+.10*(tint-.5)*on)[:,None]
    # The blades are lit from their roots, and it runs out a little way into the hide
    q3=np.stack([X,p[:,1],p[:,2]],1); seep=np.zeros(len(p))
    for r,(_,_,W_,T_) in zip(ROOTS,BLADES): e=(q3-r)/V(T_*3.2,.05,W_*1.9); seep=np.maximum(seep,np.exp(-(e*e).sum(1)*1.6))
    seep=seep*np.clip(.55+.6*fine+.5*m['crack'],0,1.2); C=over(C,over(rgb('7a3408'),rgb('f0901c'),np.clip(seep,0,1)),np.clip(seep*1.15,0,.9))
    h=-.0018*m['fold']-.0010*m['line']+.0007*m['crown']-.0003*m['crack']+.0004*fine+.0003*grit+(.0026*np.exp(-((lid-1.30)/.13)**2)-.0016*np.exp(-((lid-1.60)/.12)**2))*(out>-.03)
    rough=np.clip(.80+.06*lump-.08*m['swell']+.06*m['fold']-.30*edge*(1-shut)-.25*inside-.25*np.clip(seep,0,1),.18,.96); return C*np.clip(.94+.12*fine,.7,1.2)[:,None],h,rough,np.clip(seep,0,1),np.clip(seep,0,1)
def chin(p,n):
    # The jaw: the same hide, with a tongue's worth of wet flesh on top
    C,h,rough,glow,extra=leather(p,n); x,y=sheet_(p); q=np.stack([x,y],1); top=step(.35,.70,n[:,1])*step(1.0,.0,y-(np.interp(x,[a for a,b in LIP],[b for a,b in LIP])-1.4))*(x<550)
    lump=cloud(p,.05,131,3); C=C*(1+.32*step(545,505,x)*(1-top))[:,None]; C=over(C,over(rgb('3a1016'),rgb('8a3a3e'),np.clip(.45+.5*lump-.5*step(480,540,x),0,1)),top*.95); return C,h*(1-top)+.0012*lump*top,np.where(top>.5,.55,rough),glow*0,extra*0

# ---- cut up to lay flat ----
def cut(p,n):
    W=belongs(p); x,y=sheet_(p); right=(p[:,0]>0).astype(int); out=right.copy(); hd=pick(W,"head")>.5; nk=(pick(W,"neck")>.5)&~hd; tl=x>1050; out[nk]=2+right[nk]; out[hd]=4+right[hd]; out[tl]=6+right[tl]
    belly=(n[:,1]<-.55)&(y>565)&(x>600)&(x<1050); out[belly]=8
    for i,leg in enumerate("fh"):
        for m,s in ((1,"r"),(-1,"l")):
            w3=np.stack([W[:,names.index(leg+s+str(j))] for j in (1,2,3)],1); A=w3.sum(1)>.5; k=w3.argmax(1); base=10+(i*2+(m>0))*6; back=(n[:,2]>0).astype(int)
            out[A&(k==0)]=base+back[A&(k==0)]; out[A&(k==1)]=base+2+back[A&(k==1)]; sole=(n[:,1]<-.7)&(p[:,1]<.02); out[A&(k==2)]=base+4+sole[A&(k==2)]
    return out

# ---- build ----
Part.wide=1.5; TALL=.905; N0=int(os.environ.get("SHEET","4096"))
hidep=Part(B,CELL,int(44000/quick),folds,leather,cut,1.); hidep.prune([],few=200); hidep.denser={4:1.7,5:1.7,2:1.15,3:1.15,8:.7}
for i in range(4): hidep.denser[10+i*6+5]=.4
plates=Part(SC,.0060*quick,int(27000/quick),strata,ironstone,plate_cut,1.,2); plates.prune([hidep],.015,few=40)
for i in range(len(PLATES)): plates.denser[i*4+2]=.4; plates.denser[i*4+3]=.4
jawp=Part(J,.0058*quick,int(2800/quick),folds,chin,lambda p,n:np.where(n[:,1]>.45,2,(p[:,0]>0).astype(int)),1.5,2); jawp.prune([hidep],.022,few=40)
clawp=Part(KL,.0050*quick,int(6500/quick),None,ivory,claw_cut,1.25,2); clawp.prune([hidep],.012,few=30)
PARTS=[hidep,plates,jawp,clawp]; LAID=lay(PARTS,TALL); sheet=Skin(N0); M=Animal(names); Y=[]
def add(P,N,U,F,w,off,mark,T=None,tint=(1,1,1)): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(mark,float),(len(P),)))
for part,(P,N,U,F,_) in zip(PARTS,LAID):
    N=part.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(part,P,N,U,F,T)
    if part is hidep: add(P,N,U,F,belongs(P),1.,0.,T,(1,0,0))
    elif part is plates: k=spread(which,P)[0]; add(P,N,U,F,np.stack([q.weight for q in PLATES])[k],0.,0.,T,(0,0,1))
    elif part is jawp: add(P,N,U,F,M.one("jaw"),1.,0.,T,(1,0,0))
    else: w=np.zeros((len(P),len(names))); w[np.arange(len(P)),[names.index(("f" if z<0 else "h")+("r" if x>0 else "l")+"3") for x,z in P[:,[0,2]]]]=1; add(P,N,U,F,w,0.,0.,T,(1,0,1))
say("skin painted")

# ---- blades: amber you can see into. Three lengths of it are painted along the bottom of the sheet, and every blade is cut out of one ----
LMAX,UW,VH=.64,.324,.080; SCALE=UW/LMAX; CHORD=VH/SCALE; TILE=[(.004+i*.332,TALL+.007,UW,VH) for i in range(3)]; EXTRA=[]
def amber_(u,v,i):
    P=np.stack([u*LMAX,(v-.5)*CHORD,np.full(len(u),i*1.7)],1); warp=.02*np.stack([noise(P,.07,400),noise(P,.07,401),0*u],1); flame=ridge((P+warp)*V(.34,1,1),.030,402+i); flame2=ridge((P+warp*.6)*V(.5,1,1),.013,412+i)
    hot=step(.34,.0,flame)*step(-.35,.25,cloud(P,.11,403+i,2)); vein=step(.085,.0,flame)+.6*step(.075,.0,flame2)*step(.0,.5,cloud(P,.06,404,2)); cloudy=cloud(P+warp,.085,405+i,4); fine=cloud(P,.011,406,3); c=cells(P*V(.6,1,1),.020,407+i); bub=step(.20,.08,c[0])*step(.84,.92,c[2])
    crack=step(.040,.0,cells(P*V(.45,1,1)+warp,.062,409+i)[1])*step(.05,.55,cloudy)
    C=over(rgb('a84e08'),rgb('ee9620'),np.clip(.50+.50*cloudy+.20*fine,0,1)); C=over(C,rgb('ffd27a'),np.clip(.55*hot+.75*np.clip(vein,0,1)+.5*crack,0,1)*.85); C=over(C,rgb('6a2c06'),step(.20,.70,-cloudy)*.55); C=over(C,rgb('fff0c0'),bub*.7)
    return C,.0007*fine+.0012*cloudy+.0010*crack,np.clip(.09+.07*np.abs(fine)+.05*crack,.05,.4),np.clip(.55*hot+np.clip(vein,0,1)*.9+.7*crack+bub,0,1),np.clip(.82+.30*cloudy-.35*step(.2,.7,-cloudy),.25,1)
def amber(i):
    def f(u,v): C,h,rough,flaw,thin=spread(lambda a,b:amber_(a,b,i),np.asarray(u),np.asarray(v),n=30000); EXTRA.append((flaw,thin)); return C,h,rough
    return f
for i,(u0,v0,uw,vh) in enumerate(TILE): x0,y0,w_,h_=int(u0*N0),int(v0*N0),int(uw*N0),int(vh*N0); sheet.tile(x0,y0,w_,h_,LMAX,CHORD,amber(i)); a=np.s_[y0:y0+h_,x0:x0+w_]; sheet.H[a[0],a[1],3]=EXTRA[i][0].reshape(h_,w_); sheet.X[a]=EXTRA[i][1].reshape(h_,w_)
say("amber painted")
def blade(j,m):
    (x,X),_,W_,T_=BLADES[j]; root=ROOTS[j]*V(m,1,1); tip=TIPS[j]*V(m,1,1); d=unit(tip-root); root=root-d*.035; L=np.linalg.norm(tip-root); fore=V(0,0,-1.); c=unit(fore-d*(fore@d)); out=np.cross(d,c); mid=(root+tip)/2+c*L*.075
    NT,NA=22,8; t=np.linspace(0,1,NT+1); S_=root*((1-t)**2)[:,None]+mid*(2*t*(1-t))[:,None]+tip*(t*t)[:,None]; w=W_*np.interp(t,[0,.08,.25,.5,.75,.9,1],[.84,.96,1.,.92,.68,.40,.03]); th=T_*np.interp(t,[0,.3,.6,.85,1],[1.,.94,.74,.42,.04]); a=np.linspace(-1,1,NA+1); u0,v0,uw,vh=TILE[(j+(0 if m>0 else 1))%3]
    for face in (1,-1):
        P=S_[:,None,:]+c*(w[:,None]*a[None,:])[...,None]+out*face*(th[:,None]*(1-np.abs(a)**1.7)[None,:])[...,None]; N=unit(np.cross(np.gradient(P,axis=1),np.gradient(P,axis=0))); N=N*np.sign((N*out*face).sum(-1,keepdims=True)+1e-9)
        U=np.stack([u0+SCALE*(t[:,None]*L+0*a[None,:]),v0+vh/2+SCALE*(w[:,None]*a[None,:])],-1); F=[]
        for i in range(NT):
            for k in range(NA): q=i*(NA+1)+k; F+=[[q,q+1,q+NA+1],[q+1,q+NA+2,q+NA+1]]
        P,N,U,F=P.reshape(-1,3),N.reshape(-1,3),U.reshape(-1,2),np.array(F); g=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',g,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]
        # Its tint says where on the blade a spot is: how near an edge, that it is amber, and how far up
        tint=np.stack([np.tile(np.abs(a),NT+1),np.ones(len(P)),np.repeat(t,NA+1)],1); add(P,N,U,F,M.one("b%s%d"%("r" if m>0 else "l",j+1)),0.,1.+j*2+(m>0),None,tint)
for j in range(6):
    for m in (1,-1): blade(j,m)
say("blades")
sheet.save("stormback"); flags=np.concatenate(Y); M.finish("stormback",bones,rays=int(40/quick),near=.12,reach=.70,flags=lambda P,N,off:flags)
c,e,g=EYE; print("EYE",[round(float(x),4) for x in c],e,[round(float(x),3) for x in g]); print("BONES",[(b[0],[round(float(c),3) for c in b[2]]) for b in bones]); print("SHEET",SCALE)
