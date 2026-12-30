import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Glarewing, from the concept of 2026-12-27: the hunter over the Mirror Fields, 4.2 m across, slate leather on top and
# silver scales like shingled mirrors under each wing. Measured off the three-view sheet. Sculpted with its wings held out
# flat; the droop of the glide comes from its bones. Shoulders at z 0, looking along -z, y 0 through the middle of its body.
# Run: blender -b --python art/glarewing.py -- <folder>, then art/bake_painted.gd
HIDE='5f5b6c'; rgb=col; SOFT=lambda p:np.abs(p[...,0]); quick=float(os.environ.get("QUICK","1")); CELL=.0066*quick
def curve(q,k):
    q=np.array(q,float); q=np.concatenate([[2*q[0]-q[1]],q,[2*q[-1]-q[-2]]]); out=[]
    for i in range(1,len(q)-2):
        for t in np.arange(k)/k: a,b,c,d=q[i-1:i+3]; out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(out+[q[-2]])
def nearest(q,L):
    # Distance from each spot to a line of points, how far along it that is, and which side of it (left of travel is +)
    best=np.full(q.shape[:-1],1e9); s=np.zeros_like(best); w=np.zeros_like(best); run=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(L,axis=0),axis=1))])
    for i in range(len(L)-1): a,b=L[i],L[i+1]; ba=b-a; e=q-a; t=np.clip((e@ba)/(ba@ba),0,1); d=np.linalg.norm(e-t[...,None]*ba,axis=-1); k=d<best; best=np.where(k,d,best); s=np.where(k,run[i]+t*(run[i+1]-run[i]),s); w=np.where(k,np.sign(ba[0]*e[...,1]-ba[1]*e[...,0]),w)
    return best,s,w
def within(q,E):
    x,y=q[:,0],q[:,1]; c=np.zeros(len(q),bool)
    for (x0,y0),(x1,y1) in zip(E,np.roll(E,-1,0)): c^=((y0>y)!=(y1>y))&(x<(x1-x0)*(y-y0)/(y1-y0+1e-12)+x0)
    return c
length=lambda L:np.linalg.norm(np.diff(L,axis=0),axis=1).sum()

# ---- the trunk: its outline from the side, how wide it is and how square ----
#      z     top   bottom widest half upper lower
KEYS=[(-.655,-.052,-.090,-.070,.022,2.0,2.0),(-.630,-.022,-.114,-.068,.048,2.0,2.0),(-.590,.012,-.126,-.062,.070,2.1,2.0),(-.540,.042,-.136,-.052,.090,2.2,2.0),(-.480,.070,-.142,-.042,.106,2.2,2.0),(-.420,.092,-.144,-.034,.116,2.1,2.0),(-.340,.112,-.146,-.026,.124,2.0,2.0),
 (-.240,.134,-.154,-.018,.140,2.0,2.0),(-.120,.158,-.174,-.010,.166,2.0,2.0),(.0,.172,-.194,-.006,.190,2.0,2.1),(.140,.174,-.204,-.004,.198,2.0,2.1),(.300,.166,-.194,.0,.188,2.0,2.0),(.460,.152,-.166,.004,.166,2.0,2.0),(.620,.134,-.128,.010,.138,2.0,2.0),
 (.770,.116,-.090,.016,.110,2.0,2.0),(.900,.098,-.054,.022,.086,2.0,2.0),(1.020,.080,-.024,.026,.066,2.0,2.0),(1.100,.064,-.004,.028,.050,2.0,2.0),(1.150,.044,.014,.028,.030,2.0,2.0)]
_k=np.array(KEYS); Z=np.linspace(-.665,1.16,913); _raw=np.stack([np.interp(Z,_k[:,0],_k[:,i]) for i in range(1,7)],1); _g=np.exp(-(np.arange(-40,41)/14.)**2); _g/=_g.sum(); _sm=np.stack([np.convolve(np.pad(c,40,mode='edge'),_g,'valid') for c in _raw.T],1); _w=(step(-.655,-.60,Z)*step(1.15,1.10,Z))[:,None]; TABLE=_raw*(1-_w)+_sm*_w
def section(z): return [np.interp(z,Z,TABLE[:,i]) for i in range(6)]
def ring(x,y,z):
    top,bot,mid,half,nu,nd=section(z); up=y>mid; hy=np.where(up,top-mid,mid-bot)+1e-4; n=np.where(up,nu,nd); u,v=np.abs(x)/half+1e-6,np.abs(y-mid)/hy+1e-6; return (u**n+v**n)**(1/n),u,v,n,half,hy
def trunk(p):
    z=p[...,2]; f,u,v,n,hx,hy=ring(p[...,0],p[...,1],z); g=ring(p[...,0],p[...,1],z+.010)[0]-ring(p[...,0],p[...,1],z-.010)[0]; k=f**(1-n); s=np.sqrt((u**(n-1)*k/hx)**2+(v**(n-1)*k/hy)**2+(g/.020)**2); return np.maximum((f-1)/s,np.maximum(-.658-z,z-1.154))
def lipline(z): return np.interp(z,[-.74,-.66,-.60,-.54,-.46],[-.098,-.094,-.089,-.086,-.092])
CORNER=-.500

# ---- the wing, seen from straight above: x out, z back ----
LEAD=curve([(.10,.02),(.20,-.030),(.38,-.095),(.60,-.190),(.80,-.222),(1.05,-.222),(1.30,-.182),(1.55,-.092),(1.76,.045),(1.92,.205),(2.03,.375),(2.085,.560)],8)
TIP=LEAD[-1]
TRAIL=curve([(2.085,.560),(2.010,.445),(1.900,.345),(1.770,.285),(1.640,.272),(1.510,.310),(1.420,.375),(1.365,.455)],7)[:-1]
TRAIL=np.concatenate([TRAIL,curve([(1.365,.455),(1.290,.418),(1.180,.420),(1.060,.450),(.950,.505),(.860,.600)],6)[:-1],curve([(.860,.600),(.790,.540),(.680,.512),(.540,.515),(.400,.545),(.270,.600),(.150,.675),(.050,.720)],6)])
EDGE=np.concatenate([LEAD,TRAIL[1:]]); INNER=np.array([(.05,.72),(.05,.05),(.10,.02)])
RIBA=curve([(.600,-.190),(.800,-.170),(1.000,-.105),(1.160,.010),(1.275,.160),(1.340,.310),(1.367,.450)],7); RIBB=curve([(.600,-.190),(.700,-.060),(.780,.110),(.830,.290),(.855,.450),(.861,.594)],6)
def sheet_y(x,z):
    # How high the skin lies: down a little toward the back, ballooned up between the fingers
    q=np.stack([np.ravel(x),np.ravel(z)],-1); q=q*V(1,1); a=nearest(q,LEAD)[0]; r=np.minimum(nearest(q,RIBA)[0],nearest(q,RIBB)[0]); b=nearest(q,TRAIL)[0]; y=.070-.080*step(.0,.95,a)+.026*(1-np.exp(-np.minimum(np.minimum(a,r),b*1.3)/.09))*step(.12,.40,q[:,0]); return y.reshape(np.shape(x))

# ---- joints ----
HIP,KNEE,HEEL,FOOT=V(.120,-.050,.205),V(.205,-.165,.310),V(.186,-.300,.485),V(.178,-.412,.385)
lead_at=lambda x:float(np.interp(x,LEAD[:,0],LEAD[:,1])); WX=[.15,.38,.60,.92,1.24,1.54,1.80]
bones=[["body",-1,[0,.01,.30]],["chest",0,[0,.0,.22]],["neck",1,[0,.03,-.16]],["head",2,[0,-.005,-.40]],["jaw",3,[0,-.082,-.485]],["rump",0,[0,.02,.56]]]
TAILZ=[1.06,1.34,1.64,1.96,2.28,2.58]; TAILE=2.92
tailx=lambda z:.034+.036*np.clip((np.asarray(z)-1.0)/1.9,0,1)
for s,m in (("l",-1),("r",1)):
    n=len(bones); bones+=[["w%s%d"%(s,i+1),1 if i==0 else n+i-1,[m*x,.070,lead_at(x)]] for i,x in enumerate(WX)]
    n=len(bones); bones+=[["h%s%d"%(s,i+1),0 if i==0 else n+i-1,[m*q[0],q[1],q[2]]] for i,q in enumerate((HIP,KNEE,HEEL,FOOT))]; bones+=[["h%s5"%s,n+3,[m*FOOT[0],FOOT[1]-.052,FOOT[2]-.10]],["h%s6"%s,n+3,[m*FOOT[0],FOOT[1]-.034,FOOT[2]+.045]]]
    n=len(bones); bones+=[["t%s%d"%(s,i+1),5 if i==0 else n+i-1,[m*float(tailx(z)),.030,z]] for i,z in enumerate(TAILZ)]
names=[b[0] for b in bones]
EYE=(V(.0790,-.014,-.548),.0300,unit(V(.74,.03,-.67)))

# ---- the animal ----
B=Body(); B.shapes.append(Made("body",trunk,V(-.24,-.24,-.70),V(.24,.22,1.19),HIDE,.05))
# Flight muscle: a keel of breast, a slab over each shoulder blade, and a shoulder like a ham
lobe(B,"chest",(.085,-.120,-.150),(.080,-.130,.300),.105,.80,HIDE,.06,(.5,-1,0),True)
lobe(B,"chest",(.120,.120,-.100),(.080,.140,.330),.095,.55,HIDE,.06,(.35,1,0),True)
AR=[(.12,.02,.112),(.24,-.045,.098),(.38,-.095,.080),(.50,-.146,.066),(.60,-.190,.062),(.72,-.212,.046),(.92,-.226,.041),(1.10,-.216,.037),(1.30,-.182,.033),(1.55,-.092,.028),(1.76,.045,.022),(1.92,.205,.0165)]
def limb(p,m=1):
    # The leading edge: arm, wrist and first finger in one, deeper than it is thick
    x=p[...,0]*m; best=np.full(p.shape[:-1],9.)
    for (x0,z0,r0),(x1,z1,r1) in zip(AR,AR[1:]):
        a,b=V(x0,.070,z0),V(x1,.070,z1); q=np.stack([x,p[...,1],p[...,2]],-1); ba=b-a; t=np.clip((q-a)@ba/(ba@ba),0,1); e=q-a-t[...,None]*ba; best=np.minimum(best,np.sqrt((e[...,0]**2+e[...,2]**2)*.80+(e[...,1]*1.10)**2)-(r0+(r1-r0)*t))
    return best
for m,s in ((1,"r"),(-1,"l")): B.shapes.append(Made("w%s1"%s,lambda p,m=m:limb(p,m),V(min(.0,1.95*m),-.08,-.36),V(max(.0,1.95*m),.22,.26),HIDE,.050))
lobe(B,"w*1",(.150,.115,.030),(.360,.098,-.060),.075,.75,HIDE,.05,(0,1,0),True); lobe(B,"w*1",(.120,-.020,.020),(.330,.040,-.050),.080,.75,HIDE,.06,(0,-1,.2),True)
lobe(B,"w*2",(.385,.088,-.060),(.560,.080,-.150),.048,.80,HIDE,.04,(0,1,0),True)
B.ball("w*3",(.598,.098,-.206),(.050,.040,.046),HIDE,.035,True)         # the knuckle that stands up at the wrist
# Legs carried under it: thigh, drumstick, a thin scaly shank and a hand of hooks
lobe(B,"h*1",(.105,-.010,.215),(.215,-.180,.305),.108,.85,HIDE,.06,(0,.2,1),True)
B.cone("h*2",KNEE+V(-.004,.012,-.006),HEEL+V(0,.030,-.022),.074,.040,HIDE,.045,True); lobe(B,"h*2",KNEE+V(0,-.012,.03),KNEE*.4+HEEL*.6,.052,.9,HIDE,.04,(1,0,0),True)
B.ball("h*3",HEEL,(.042,.042,.042),HIDE,.025,True); B.cone("h*3",HEEL,FOOT,.036,.036,HIDE,.022,True); B.ball("h*4",FOOT+V(0,-.006,-.010),(.054,.042,.056),HIDE,.030,True)
#     root of the toe, its knuckle, its last joint, thickness; the fourth points back
TOES=[((-.030,-.020,-.030),(-.066,-.030,-.112),(-.082,-.085,-.176),.0255),((.002,-.018,-.040),(.004,-.026,-.136),(.006,-.086,-.212),.0275),((.032,-.020,-.028),(.070,-.030,-.104),(.090,-.085,-.164),.0255),((0,-.020,.030),(.002,-.038,.092),(.002,-.098,.122),.0260)]
for i,(a,b,c,r) in enumerate(TOES):
    a,b,c=FOOT+V(*a),FOOT+V(*b),FOOT+V(*c); n="h*4" if i<3 else "h*4"; o="h*5" if i<3 else "h*6"; B.cone(n,a,b,r*1.08,r,HIDE,.016,True); B.ball(o,b,(r*1.16,)*3,HIDE,.010,True); B.cone(o,b,c,r,r*.86,HIDE,.010,True); B.ball(o,c,(r*.98,)*3,HIDE,.008,True)
# The two whips leave its rump already as thick as a wrist
B.cone("rump",(.030,.032,.90),(.0365,.030,1.17),.052,.0285,HIDE,.035,True)
# Head: brows like shelves over the eyes, cheeks behind them
def brow(m,a,b,c,r0,r1,k): horn(B,"head",tuple(V(*a)*V(m,1,1)),tuple(V(*b)*V(m,1,1)),tuple(V(*c)*V(m,1,1)),r0,r1,HIDE,k)
for m in (1,-1):
    brow(m,(.046,.002,-.606),(.094,.026,-.560),(.104,.040,-.440),.0215,.0130,.040)
    c,e,g=EYE; B.shapes.append(Shape('ball',"head",HIDE,.024,(c-g*.007)*V(m,1,1),r=V(e,e,e)*1.13))
lobe(B,"head",(.084,-.066,-.520),(.104,-.058,-.390),.040,.7,HIDE,.04,(1,0,0),True)
for m in (1,-1): B.shapes.append(Shape('cone',"head",HIDE,.022,V(.090*m,-.012,-.590),V(.058*m,-.028,-.650),.013,.007,cut=True))
def slot(p):
    z=p[...,2]; y=p[...,1]-lipline(z); t=trunk(p); a=np.maximum(np.abs(y)-.0062*step(CORNER+.004,CORNER-.030,z)-.0004,z-CORNER); deep=np.maximum(np.maximum(t+.020,np.abs(y+.004)-.030*step(.018,.050,-t)-.005),z+.440); return np.minimum(a,deep)
B.shapes.append(Made("jaw",slot,V(-.16,-.16,-.70),V(.16,-.02,-.42),'5a2320',.004,True))
def tongue(p): z=p[...,2]; w=np.interp(z,[-.655,-.62,-.52,-.45],[.008,.022,.030,.026]); return (np.sqrt((p[...,0]/w)**2+((p[...,1]-lipline(z)+.020)/.011)**2+np.maximum((-.640-z)/.010,0)**2)-1)*.010
B.shapes.append(Made("jaw",tongue,V(-.05,-.15,-.67),V(.05,-.07,-.43),'b0605a',.004))
FORE=np.sign(-unit(np.cross(V(0,1,0),EYE[2]))[2])
def lids(q):
    c,ball,g=EYE; a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a); u,v,w=(q-c)@a,(q-c)@b,(q-c)@g; v=v+.30*u*FORE; return u,v,w,np.hypot(u/(ball*.88),v/(ball*np.where(v>0,.46,.60)))
def opening(p): q=np.concatenate([np.abs(p[...,:1]),p[...,1:]],-1); u,v,w,l=lids(q); ball=EYE[1]; return np.maximum(np.maximum((l-1)*ball*.6,ball*.12-w),ball*.89-np.linalg.norm(q-EYE[0],axis=-1))
for m in (1,-1): c=EYE[0]*V(m,1,1); B.shapes.append(Made("head",opening,c-.055,c+.055,HIDE,.004,True))
LEGS={n:[q for q in B.shapes if q.bone==n and not q.cut] for n in names if n[0]=="h" and n[1] in "lr"}; WINGS={n:[q for q in B.shapes if q.bone[:2]==n and not q.cut] for n in ("wl","wr")}

# ---- the beak, in two halves ----
_up=Horn("head",(0,-.050,-.580),(0,-.036,-.702),(0,-.160,-.698),.054,.0050,'d8c8a8',.0); _lo=Horn("jaw",(0,-.108,-.570),(0,-.114,-.632),(0,-.107,-.664),.027,.007,'d8c8a8',.0)
def upper(p): d=_up.d(p*V(1.22,1,1)); y=lipline(p[...,2])+.0035-.011*step(-.668,-.700,p[...,2]); cutp=np.where(p[...,2]<-.668,-9.,y-p[...,1]); k=np.maximum(.010-np.abs(d-cutp),0)/.010; return np.maximum(d,cutp)+k*k*.010*.25
def lower(p): d=_lo.d(p*V(1.10,1,1)); y=p[...,1]-lipline(p[...,2])+.0035; k=np.maximum(.008-np.abs(d-y),0)/.008; return np.maximum(d,y)+k*k*.008*.25
U_=Body(); U_.shapes.append(Made("head",upper,V(-.07,-.22,-.80),V(.07,.02,-.54),'d8c8a8',.004)); L_=Body(); L_.shapes.append(Made("jaw",lower,V(-.05,-.17,-.72),V(.05,-.08,-.53),'d8c8a8',.004))

# ---- what belongs to what ----
def alongwing(x,soft=.075):
    # Shares of the seven wing bones by how far out a spot is
    x=np.abs(x); W=np.zeros((len(x),7)); e=WX+[9.]
    for i in range(7): so=soft*(1 if i<4 else .8); W[:,i]=(step(e[i]-so,e[i]+so,x) if i else 1.)*(1-step(e[i+1]-so,e[i+1]+so,x))
    return W
def spine(z):
    W=np.zeros((len(z),len(names))); s=.085
    for n,a,b,so,so2 in (("head",-9,-.40,1,.055),("neck",-.40,-.15,.055,.09),("chest",-.15,.24,.09,s),("body",.24,.56,s,s),("rump",.56,9,s,1)): W[:,names.index(n)]=(1. if a<-8 else step(a-so,a+so,z))*(1. if b>8 else 1-step(b-so2,b+so2,z))
    return W
def belongs(p):
    def f(p):
        W=np.zeros((len(p),len(names))); x,y,z=SOFT(p),p[:,1],p[:,2]; right=p[:,0]>0; near={n:np.full(len(p),9.) for n in list(LEGS)+["wl","wr"]}
        by=(y<.10)&(z>.02)&(z<.80)&(x<.40)
        for n,q in LEGS.items():
            w=by&(right==(n[1]=="r"))
            if w.any(): near[n][w]=np.min([k.d(p[w]) for k in q],0)
        for n,q in WINGS.items():
            w=(x>.05)&(z<.40)&(y>-.09)&(right==(n[1]=="r"))
            if w.any(): near[n][w]=np.min([k.d(p[w]) for k in q],0)
        t=trunk(p)-.008; L=np.stack([t]+list(near.values()),1); w=np.exp(-(L-L.min(1,keepdims=True))/.024); w/=w.sum(1,keepdims=True); W+=spine(z)*w[:,:1]; wing=alongwing(p[:,0])
        for i,n in enumerate(near):
            if n in LEGS: W[:,names.index(n)]+=w[:,i+1]
            else:
                k=w[:,i+1]*step(.09,.24,x); W+=spine(z)*(w[:,i+1]-k)[:,None]
                for j in range(7): W[:,names.index(n+str(j+1))]+=k*wing[:,j]
        # The jaw is what lies under the line of its lips
        g=y-lipline(z); wide=.004+.040*step(-.555,-.455,z); j=step(wide,-wide,g)*step(-.425,-.500,z); tg=step(.006,.001,tongue(p))*step(-.44,-.50,z); j=np.maximum(j,tg); h=W[:,names.index("head")]+W[:,names.index("neck")]; W[:,names.index("head")]*=1-j; W[:,names.index("neck")]*=1-j; W[:,names.index("jaw")]=j*h; return W
    return spread(f,p)
def pick(W,*a): return W[:,[i for i,n in enumerate(names) if n in a or (n[0] in "hwt" and len(n)==3 and n[1] in "lr" and (n[0]+"*"+n[2:] in a or n[0]+"*" in a))]].sum(1)
def legline(p):
    # Down the leg from hip to foot, 0 to 3, and on to 4 at the ends of the toes
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1); L=[HIP,KNEE,HEEL,FOOT]; best=np.full(len(p),9.); s=np.zeros(len(p))
    for i in range(3): ba=L[i+1]-L[i]; t=np.clip((q-L[i])@ba/(ba@ba),0,1); d=np.linalg.norm(q-L[i]-t[:,None]*ba,axis=1); w=d<best; best=np.where(w,d,best); s=np.where(w,i+t,s)
    toe=np.zeros(len(p)); far=best*0+9.
    for a,b,c,r in TOES:
        a,b,c=FOOT+V(*a),FOOT+V(*b),FOOT+V(*c); l0,l1=np.linalg.norm(b-a),np.linalg.norm(c-b)
        for u,v,o,l in ((a,b,0,l0),(b,c,l0,l1)): ba=v-u; t=np.clip((q-u)@ba/(ba@ba),0,1); d=np.linalg.norm(q-u-t[:,None]*ba,axis=1); w=d<far; far=np.where(w,d,far); toe=np.where(w,o+t*l,toe)
    w=(far<best)&(q[:,1]<FOOT[1]+.01); return np.where(w,3.05+.95*toe/.20,s),np.where(w,toe,0.)
def eyeward(p): q=np.stack([SOFT(p),p[:,1],p[:,2]],1); u,v,w,l=lids(q); return np.linalg.norm(q-EYE[0],axis=1)/EYE[1],l,w,u*FORE/EYE[1],v/EYE[1]
def inmouth(p): z=p[:,2]; return step(-.007,-.015,trunk(p))*step(-.425,-.455,z)*step(.045,.035,np.abs(p[:,1]-lipline(z)))
def folds(p):
    W=belongs(p); x,y,z=SOFT(p),p[:,1],p[:,2]; arm=pick(W,"w*"); leg=pick(W,"h*"); s,toe=legline(p); w=noise(p,.13,11); w2=noise(p,.05,12); far,lid,out,_,ev=eyeward(p)
    ringed=lambda c,wide,per:np.exp(-((s-c)/wide)**2)*(np.abs(np.sin(s*per+2.2*w+.6*w2))-.55); h=leg*(.0045*ringed(1.98,.14,30.)+.0045*ringed(2.95,.14,30.)+.0030*ringed(1.02,.16,22.)); h+=leg*step(3.1,3.25,s)*.0034*(np.abs(np.sin(toe*170+1.2*w))-.5)
    # Cords of muscle and tendon along the arm; slack skin in the armpit and round the throat
    d,run,side=nearest(np.stack([x,z],1),LEAD); h+=arm*step(.16,.30,x)*step(1.9,1.2,x)*.0040*(np.abs(np.sin((d*side)*95+1.6*w+run*3.))-.5)*step(.0,.4,.6+w)
    top,bot,mid,half,_,_=section(z); t=(y-bot)/(top-bot+1e-6); neck=(1-arm)*(1-leg)*step(-.40,-.30,z)*step(.02,-.12,z); h+=neck*.0045*(np.abs(np.sin(z*62-y*22+3.*w))-.55)*step(.95,.55,t); rump=(1-leg)*step(.45,.70,z)*(1-arm); h+=rump*.0022*(np.abs(np.sin(np.arctan2(y-mid,x)*5.+2.6*w+z*2))-.55)
    keel=step(.022,.004,x)*step(.5,.9,t)*step(-.62,-.45,z)*(1-arm); h+=.0028*keel; pit=(1-leg)*np.exp(-((arm-.45)/.22)**2)*step(.09,.15,x); h+=pit*.0060*(np.abs(np.sin(z*70+x*30+2.5*w))-.6)
    h+=.0022*np.cos((far-1.28)*14.)*step(2.0,1.45,far)*step(1.02,1.16,far)*(out>-.02)*(ev<.3); return (h+.0036*cloud(p,.16,14,3))*step(.99,1.12,far)*(1-inmouth(p))

# ---- colour ----
def veiny(p,size,seed,w): return step(w,w*.15,ridge(p,size,seed))
def hide(p,n):
    W=belongs(p); x,y,z=SOFT(p),p[:,1],p[:,2]; top,bot,mid,half,_,_=section(z); t=(y-bot)/(top-bot+1e-6); arm=pick(W,"w*"); leg=pick(W,"h*"); s,toe=legline(p); mouth=inmouth(p); w=noise(p,.13,11); w2=noise(p,.05,12)
    warp=.030*np.stack([noise(p,.11,21),noise(p,.11,22),noise(p,.11,23)],1); lump=cloud(p,.17,24,3); patch=cloud(p,.40,25,3); fine=cloud(p,.020,26,3); grit=cloud(p,.0080,28,2)
    # Grain runs along the body, and out along the wings
    g=np.where((arm>.5)[:,None],(p+warp)*V(.30,1,1),(p+warp)*V(1,1,.34)); streak=cloud(g,.034,27,4)
    # Slate, violet where the light lies, with a tooling of fine creases like old saddle leather
    C=over(rgb('3f3c4a'),rgb('817c92'),np.clip(.46+.20*lump+.30*streak+.16*fine+.08*grit,0,1)); under=np.clip(step(.25,-.70,n[:,1]+.20*lump+.10*streak),0,1); C=over(C,over(rgb('55474f'),rgb('9a8389'),np.clip(.46+.3*streak+.2*lump+.2*fine,0,1)),under*.62)
    crease=np.maximum(veiny(g*V(1,1,1.6),.026,31,.060),.8*veiny(p+warp*.6,.034,32,.045))*step(-.35,.35,cloud(p,.08,33,2)); C=over(C,rgb('26232d'),crease*.50); pale=veiny(g+warp*.6,.040,34,.055)*step(.0,.45,cloud(p,.10,35,2)); C=over(C,rgb('aaa3b8'),pale*.30)
    ridge_=step(.030,.004,x)*step(.6,1.,t)*(1-arm)*step(-.60,-.46,z); C=over(C,rgb('a39db0'),ridge_*.22); C=over(C,rgb('2c2934'),step(.055,.020,x)*step(.6,1.,t)*(1-arm)*(1-ridge_)*step(-.60,-.46,z)*.18)
    # Worn bright along the leading edge, dark on the wrist and out toward the hook
    d,run,side=nearest(np.stack([x,z],1),LEAD); front=arm*step(.1,.8,-n[:,2]+.35*n[:,1]+.25*streak)*step(.2,.4,x); C=over(C,rgb('a7a1b6'),front*.34); C=over(C,rgb('2b2833'),arm*step(1.35,1.95,x+.10*lump)*.72); kn=np.exp(-((x-.60)/.045)**2-((z+.205)/.045)**2)*step(.08,.12,y); C=over(C,over(rgb('6d5a58'),rgb('b9a49a'),np.clip(.5+.5*fine,0,1)),kn*.60)
    # Shanks and feet: near black, scaled, worn brown on the knuckles
    low=leg*step(1.60,2.05,s+.10*lump); q=(p+.004*np.stack([noise(p,.012,71),noise(p,.012,72),noise(p,.012,73)],1)); ce=cells(q*V(1,1,.72),.0125,65); dark=over(rgb('231e22'),rgb('5d4d4c'),np.clip(.40+.55*(ce[2]-.5)+.25*fine+.25*lump,0,1)); C=over(C,dark,low); crack=step(.20,.03,ce[1])*low; C=over(C,rgb('100d10'),crack*.72); toes=leg*step(3.1,3.25,s); scute=step(.35,.05,np.abs(np.sin(toe*170+1.2*w)))*toes; C=over(C,rgb('0d0a0c'),scute*.70); knuck=toes*np.exp(-((np.abs(np.sin(toe*170*.5+.6))-1)/.35)**2)*step(-.1,.6,n[:,1]); C=over(C,rgb('83675a'),knuck*.30)
    fold=lambda c,wide,per:np.exp(-((s-c)/wide)**2)*step(.30,.04,np.abs(np.sin(s*per+2.2*w+.6*w2))); deep=leg*(fold(1.98,.16,30.)+.9*fold(2.95,.14,30.)+.7*fold(1.02,.18,22.)); C=over(C,rgb('17141a'),np.clip(deep*.55,0,.8)); groin=np.exp(-((leg-.5)/.17)**2)*(s<1.2); C=over(C,rgb('2b252e'),groin*.45)
    # Face: dark round the eye, a black line where the lips meet
    far,lid,out,eu,ev=eyeward(p); sock=step(2.3,1.10,far)*(out>-.04); C=over(C,rgb('211c24'),sock*.62); rim=step(1.24,1.04,lid)*step(-.008,.010,out); C=over(C,rgb('0c090b'),rim*.90); shut=step(1.18,1.0,lid)*step(-.008,.010,out)*step(1.06,.98,far); C=over(C,over(rgb('4c4754'),rgb('86808f'),np.clip(.5+.4*fine,0,1)),shut); C=over(C,rgb('0f0c0f'),shut*step(.10,.03,np.abs(ev+.12)))
    gap=np.abs(y-lipline(z)); face=(1-arm)*step(-.42,-.50,z); C=over(C,rgb('16100f'),step(.0125,.0070,gap)*face*(1-mouth)*.92); C=over(C,rgb('8e7f86'),np.exp(-((gap-.019)/.0055)**2)*face*(1-mouth)*.30); snout=step(-.590,-.640,z+.012*lump)*face; C=over(C,over(rgb('4a3d3c'),rgb('8d7a6d'),np.clip(.5+.4*fine+.2*lump,0,1)),snout*.70); C=over(C,rgb('0d090a'),np.exp(-((x-.034)/.007)**2-((y+.034)/.0055)**2)*step(-.60,-.62,z)*.0)
    wet=over(rgb('48191d'),rgb('9a4a4c'),np.clip(.45+.4*lump+.3*fine,0,1)); wet=over(wet,rgb('140708'),step(-.52,-.45,z)*.9); C=over(C,wet,mouth)
    ce2=cells(p+.004*np.stack([noise(p,.02,81),noise(p,.02,82),noise(p,.02,83)],1),.0105,74); pore=step(.20,.02,ce2[1])*(1-low)*(1-mouth); C=C*(1-.16*pore)[:,None]*(1+.14*(ce2[2]-.5))[:,None]
    skin_=(1-low)*(1-mouth); h=(-.0007*pore-.0012*crease+.0006*pale)*skin_+.0011*fine*(1-mouth)+.0013*streak*skin_+.0004*grit-.0016*crack-.0016*scute; h+=(.0020*np.exp(-((lid-1.30)/.13)**2)-.0014*np.exp(-((lid+.2*w-1.62)/.12)**2))*(out>-.02)
    rough=np.clip(.60-.05*lump+.05*under-.07*front+.10*crease-.14*low+.12*crack-.30*mouth-.30*rim*(1-shut),.18,.95); shade_=np.clip(.96+.10*fine+.07*streak,.7,1.2); return C*shade_[:,None],h*step(.98,1.10,lid+(out<-.01)),rough,np.zeros(len(p)),np.zeros(len(p))
def bone(p,n):
    # Bone, ringed where it has grown, darker at the point and along the cutting edge
    x,y,z=SOFT(p),p[:,1],p[:,2]; fine=cloud(p*V(1,1,.4),.008,91,3); lump=cloud(p,.05,92,3); r=np.hypot(y+.05,z+.585); rings=np.sin(r*330+2.2*noise(p,.03,93)); C=over(rgb('6f6456'),rgb('c4b596'),np.clip(.56+.05*rings+.25*lump+.22*fine,0,1)); tip=step(-.095,-.160,y+.010*lump); C=over(C,rgb('2b2522'),tip*.85); root=step(-.632,-.600,z+.012*lump); C=over(C,rgb('5d4c40'),root*.75); edge=step(.009,.003,np.abs(y-lipline(z)))*(z>-.70); C=over(C,rgb('4b3b30'),edge*.70)
    nos=np.exp(-(((z+.640)/.0085)**2+((y+.046)/.0050)**2))*step(.012,.020,x); C=over(C,rgb('120c0a'),np.clip(nos*1.6,0,1)); return C,.0002*rings+.0005*fine-.003*nos,np.clip(.34+.10*fine+.10*root,.2,.7),np.zeros(len(p)),np.zeros(len(p))

# ---- cut up to lay flat ----
def cut(p,n):
    W=belongs(p); right=(p[:,0]>0).astype(int); z,y=p[:,2],p[:,1]; x=SOFT(p); out=np.where(y>section(z)[2],0,2)+right; head=z<-.36; out[head]+=4; m=inmouth(p)>.5; out[m]=8+(y[m]>lipline(z[m]))
    arm=pick(W,"w*")>.5; far=arm&(x>.60); up=n[:,1]>-.1; out[arm]=(10+right+2*up)[arm]; out[far]=(14+right+2*up)[far]; L=np.stack([pick(W,"h*1"),pick(W,"h*2"),pick(W,"h*3"),pick(W,"h*4","h*5","h*6")],1); A=L.sum(1)>.5; k=L.argmax(1); s=np.where(p[:,0]>0,1.,-1.); q=p*np.stack([s,s*0+1,s*0+1],1); J=[HIP,KNEE,HEEL,FOOT]
    for i in range(3): w=A&(k==i); d=unit(J[i+1]-J[i]); f=(q[w]-J[i])@np.cross(np.cross(d,V(0,0,1)),d); out[w]=20+i*2+right[w]*10+(f>0)
    w=A&(k==3); out[w]=26+right[w]*10+(n[w][:,1]>-.1); return out

# ---- the skin of the wing, painted flat from above and from below ----
BOX=(.040,-.250,2.070,.985); N0=int(os.environ.get("SHEET","3072")); TALL=.290; TH=(1-TALL-.012)/2; TW=TH*BOX[2]/BOX[3]; TY=(TALL+.004,TALL+.008+TH); EXTRA=[]
def panel(q):
    # Where the mirrors are: inside the first finger, back from the arm, short of the edge
    lead,run,_=nearest(q,LEAD); a=nearest(q,RIBA); x,z=q[:,0],q[:,1]; b=nearest(q,TRAIL)[0]; inner=np.where((a[2]>0)&(z<.46)|(x<1.0)&(z>-.05)|(x<.62),1.,-1.)*np.where(x<.60,9.,a[0]); inner=np.where(x>1.368,-np.abs(inner),inner); back=b-np.interp(x,[.20,.50,.80,.90,1.37],[.150,.110,.075,.014,.014]); arm=lead-np.interp(x,[.10,.40,.60,1.0],[.115,.090,.070,.050]); return lead,run,a[0],b,np.minimum(np.minimum(inner-.012,back),np.minimum(arm,(x-.215)))
# Scales and veins fan out from far behind the wing, so their rows never kink at the wrist
CORE,FAR=V(.72,1.75),2.0
def fan(q): e=q-CORE; return FAR-np.linalg.norm(e,axis=1),np.arctan2(e[:,0],-e[:,1])*FAR*.86
_nudge=np.random.default_rng(17).uniform(.08,.92,(32,32,4))
def shingles(b,s):
    # Overlapping scales in rows, the front rows lying over the ones behind. Returns how far down its scale each spot is,
    # how near the scale's edge, a number for each scale, and where across it
    r=9.6*np.maximum(b,0)**.86; got=np.full(len(b),-1.); edge=np.zeros(len(b)); who=np.zeros(len(b)); across=np.zeros(len(b)); done=np.zeros(len(b),bool); LONG=2.15
    for back in (2,1,0,-1)[:3]:
        j=np.floor(r)-back; t=(r-j)/LONG; c=s/.0640+.5*(j%2)
        for side in (0,1):
            i=np.floor(c)+side; k=_nudge[i.astype(int)&31,j.astype(int)&31]; u=c-i+(k[:,0]-.5)*.22; tt=t*(1+.14*(k[:,1]-.5)); w=.64*(1-np.clip((tt-.30)/.70,0,1)**2.0)**.62; e=np.minimum(w-np.abs(u),(1-tt)*1.5); hit=(e>0)&(tt>=0)&~done; got=np.where(hit,tt,got); edge=np.where(hit,e,edge); who=np.where(hit,k[:,2],who); across=np.where(hit,u,across); done|=hit
    return got,edge,who,across
def wing(under):
    def f(u,v):
        q=np.stack([BOX[0]+u*BOX[2],BOX[1]+v*BOX[3]],1); p=np.stack([q[:,0],q[:,0]*0+(3.3 if under else 7.1),q[:,1]],1); lead,run,ribd,b,m=panel(q); fb,fs=fan(q); ribb=nearest(q,RIBB)[0]; warp=.05*np.stack([noise(p,.17,201),0*u,noise(p,.17,202)],1); inside=nearest(q,RIBA)[2]
        lump=cloud(p,.20,205,3); fine=cloud(p,.018,206,3); pull=np.stack([lead*1.0,0*u+(1.7 if under else 2.9),run*.22],1); fibre=cloud(pull+warp*.2,.030,203,4); grit=cloud(p,.008,207,2)
        # Leather on top, thin pink skin outside the finger and along the back
        thick=np.exp(-lead/.085); thin=step(.02,.10,lead)*np.where((ribd<.02),.3,1.); outer=step(-.010,.030,-m)
        if under: C=over(rgb('6b5c65'),rgb('b3a0a4'),np.clip(.46+.26*lump+.30*fibre+.14*fine,0,1))
        else: C=over(rgb('413c4b'),rgb('857b90'),np.clip(.44+.24*lump+.34*fibre+.14*fine,0,1)); C=over(C,over(rgb('5d4550'),rgb('9b7e88'),np.clip(.5+.3*fibre+.2*lump,0,1)),step(.03,.20,-m)*.55*step(.10,.22,lead))
        C=over(C,rgb('4b4656'),thick*.80)
        # Blood vessels branch back from the arm
        w1=fs+.050*noise(p,.21,211)+.016*noise(p,.07,212)-.35*lead; w2=fs+.040*noise(p,.15,213)+.014*noise(p,.05,214)+.25*lead; line=lambda c,gap,wide:step(1.,.15,np.abs((c/gap)%1-.5)*gap/wide); net=cells(p+warp*.5,.050,215); net2=cells(p+warp*.3,.021,216); big=line(w1,.135,np.clip(.0052-.0085*lead,.0012,1))*step(.01,.05,lead); mid=line(w2,.074,.0019)*step(.05,.16,lead); small=step(.075,.01,net[1])*.55+step(.10,.02,net2[1])*.22; vein=np.clip(big*.95+mid*.60+small*.60,0,1); C=over(C,rgb('56353e') if under else rgb('342c38'),vein*(.66 if under else .42))
        h=.0010*fibre+.0008*fine+.0014*vein+.0003*grit; rough=.62+.06*lump-.05*vein; mirror=np.zeros(len(u)); see=(.78-.40*vein)*thin*step(.0,.06,lead)
        if under:
            got,edge,who,ac=shingles(fb+.010*noise(p,.14,221),fs+.012*noise(p,.14,222)); on=step(-.004,.006,m+.010*noise(p,.05,223))*(got>=0)
            tone=over(rgb('8f969f'),rgb('eef2f5'),np.clip(.52+.55*(who-.5)+.10*fibre+.10*lump,0,1)); tone=over(tone,over(rgb('b0703f'),rgb('f1b98a'),who),np.clip(step(.16,.02,b+.03*(who-.5))*.62+step(.80,.95,who)*.18,0,.8)); tone=over(tone,rgb('6f7685'),step(.26,.02,got)*.50); rimc=step(.085,.020,edge); tone=over(tone,rgb('8a6350'),rimc*.72); tone=over(tone,rgb('2a2227'),step(.016,.0,edge)*.8)
            # Each one lies at its own small angle, so they never all flash together
            tilt=(ac*(who-.5)*2.+(got-.5)*(np.modf(who*7.31)[0]-.5)*1.6)*.0060; hs=.0056*got-.0030*step(.10,.0,edge)+tilt+.0003*cloud(p*V(1,1,.25),.010,224,2); C=over(C,tone,on); h=h*(1-on)+hs*on; rough=rough*(1-on)+np.clip(.17+.10*(1-who)+.40*rimc+.05*fine,.10,.8)*on; mirror=on*(1-.85*rimc)*step(.0,.05,edge); see=see*(1-on)
        else: see=see*(.55+.45*step(.0,.05,-m)); scar=veiny(p+warp,.13,231,.018)*step(.1,.5,cloud(p,.2,232,2)); C=over(C,rgb('aba2b2'),scar*.35)
        # Fingers show dark through it, the back edge is worn pale
        for d,wide in ((ribd,.0150),(ribb,.0110)): k=step(wide*1.5,wide*.6,d); C=over(C,over(rgb('2b2731'),rgb('6a6272'),np.clip(.45+.4*fibre+.3*fine,0,1)),k*.92); mirror*=1-k; see=see*(1-k); rough=rough*(1-k)+.55*k; h=h*(1-k)+.0008*fine*k
        rim_=step(.011,.003,b); C=over(C,over(rgb('6a4a46'),rgb('c49a84'),np.clip(.5+.6*fine,0,1)),rim_*.70); mirror*=1-rim_; EXTRA_.append((mirror,np.clip(see,0,1))); return C,h,np.clip(rough,.08,.95),mirror,np.clip(see,0,1)
    def g(u,v): C,h,r,a,b=spread(f,np.asarray(u),np.asarray(v),n=60000); EXTRA.append((a,b)); return C,h,r
    return g
EXTRA_=[]

# ---- build ----
Part.wide=1.4; body=Part(B,CELL,int(36000/quick),folds,hide,cut,1.); body.prune([],few=120); body.denser={4:1.8,5:1.8,6:1.6,7:1.6,26:1.3,27:1.3,36:1.3,37:1.3,8:.9,9:.9}
half=lambda p,n:(p[:,0]>0).astype(int); up_=Part(U_,.0034,1500,None,bone,half,1.6,1); lo_=Part(L_,.0034,700,None,bone,half,1.6,1)
LAID=lay([body,up_,lo_],TALL); sheet=Skin(N0); M=Animal(names)
Y=[]
def give(P,N,U,F,w,off,T=None,tint=(1,0,1),loose=0.): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(loose,float),(len(P),)))
for part,(P,N,U,F,_) in zip((body,up_,lo_),LAID):
    N=part.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(part,P,N,U,F,T)
    if part is body: w=belongs(P); firm=pick(w,"head","jaw","h*3","h*4","h*5","h*6"); give(P,N,U,F,w,1-step(.35,.65,firm),T)
    else: give(P,N,U,F,np.broadcast_to(M.one("head" if part is up_ else "jaw"),(len(P),len(names))),0.,T)
say("skin painted")
px=lambda *a:[int(round(c*N0)) for c in a]
for k in (0,1): x0,y0,w_,h_=px(0,TY[k],TW,TH); sheet.tile(x0,y0,w_,h_,BOX[2],BOX[3],wing(k==1)); a=np.s_[y0:y0+h_,x0:x0+w_]; sheet.H[a[0],a[1],3]=EXTRA[k][0].reshape(h_,w_); sheet.X[a]=EXTRA[k][1].reshape(h_,w_)
say("wings painted")
# The sheet itself: one flat net of triangles, used for top and underside of both wings
from mathutils.geometry import delaunay_2d_cdt
OUT_=np.concatenate([EDGE,INNER[1:2]]); STEP=.050; g=np.stack(np.meshgrid(np.arange(BOX[0],BOX[0]+BOX[2],STEP),np.arange(BOX[1],BOX[1]+BOX[3],STEP*.866)),-1); g[1::2,:,0]+=STEP/2; g=g.reshape(-1,2); g=g[within(g,OUT_)]
rails=[]
for R,wide in ((RIBA,.0160),(RIBB,.0115)):
    t=unit(np.gradient(R,axis=0)); n_=np.stack([-t[:,1],t[:,0]],1); f=(1-.62*np.linspace(0,1,len(R)))[:,None]*wide; rails+=[R]+[R+n_*f*k for k in (-1,-.55,.55,1)]
rail=np.concatenate(rails); clear=lambda q,*L:np.min([nearest(q,l)[0] for l in L],0); inn=[]
for a,b in zip(TRAIL,TRAIL[1:]): t=unit(b-a); inn.append((a+b)/2+V(-t[1],t[0])*-.016); inn.append((a+b)/2+V(-t[1],t[0])*.016)
inn=np.array(inn); inn=inn[within(inn,OUT_)]; inn=inn[(clear(inn,TRAIL)>.012)&(clear(inn,RIBA,RIBB)>.020)]; rail=rail[within(rail,OUT_)&(clear(rail,TRAIL,LEAD)>.004)]; g=g[clear(g,LEAD,TRAIL,RIBA,RIBB)>.027]
pts=np.concatenate([OUT_,rail,inn,g]); n_=len(OUT_); got=delaunay_2d_cdt([tuple(map(float,q)) for q in pts],[(i,(i+1)%n_) for i in range(n_)],[],1,1e-6); q=np.array([v[:] for v in got[0]]); f3=np.array([f for f in got[2]]); say("wing",len(f3),"triangles a side")
def fat(q):
    # Half its thickness: skin, thicker near the arm, with the two fingers in it
    a=nearest(q,LEAD)[0]; b=nearest(q,TRAIL)[0]; t=.0022+.012*np.exp(-a/.045); 
    for R,r0,r1 in ((RIBA,.0165,.0050),(RIBB,.0118,.0042)): d,s,_=nearest(q,R); r=r0+(r1-r0)*(s/length(R))**.8; t=np.maximum(t,np.sqrt(np.maximum(r*r-d*d,0))*.95)
    return t*np.clip(b/.010,0,1)**.5
def wingweights(P):
    W=np.zeros((len(P),len(names))); r=step(.22,.62,P[:,2]); k=step(.10+.08*r,.27+.36*r,np.abs(P[:,0])) # the back corner stays with the body however far the wing rolls
    A=alongwing(P[:,0],.110); back=spine(P[:,2])
    for s,w in (("l",P[:,0]<0),("r",P[:,0]>=0)):
        for i in range(7): W[w,names.index("w%s%d"%(s,i+1))]=(A[:,i]*k)[w]
    return W+back*(1-k)[:,None]
# How freely each spot can ripple: most along the back edge between the fingers
loose_=step(.06,.45,nearest(q,LEAD)[0])*step(.0,.12,clear(q,RIBA,RIBB))*step(.16,.40,q[:,0])*step(.16,.02,nearest(q,TRAIL)[0]-.02)
y=sheet_y(q[:,0],q[:,1]); t=fat(q); e=3e-3; edge_=nearest(q,TRAIL)[0]<1e-4
for k,sgn in ((0,1),(1,-1)):
    hh=lambda c:sgn*sheet_y(c[:,0],c[:,1])+fat(c); gx=(hh(q+V(e,0))-hh(q-V(e,0)))/(2*e); gz=(hh(q+V(0,e))-hh(q-V(0,e)))/(2*e); c=np.minimum(1,1.2/np.maximum(np.hypot(gx,gz),1e-6)); gx,gz=gx*c,gz*c; N1=unit(np.stack([-gx,np.ones(len(q)),-gz],1))*V(1,sgn,1); P1=np.stack([q[:,0],y+sgn*np.where(edge_,0,t),q[:,1]],1)
    for m in (1,-1):
        P=P1*V(m,1,1); N=N1*V(m,1,1); G=f3.copy(); c=np.cross(P[G[:,1]]-P[G[:,0]],P[G[:,2]]-P[G[:,0]]); bad=np.einsum('ij,ij->i',c,N[G].sum(1))<0; G[bad]=G[bad][:,::-1]; give(P,N,np.stack([(q[:,0]-BOX[0])/BOX[2]*TW,TY[k]+(q[:,1]-BOX[1])/BOX[3]*TH],1),G,wingweights(P),1.,tint=(0,1,1),loose=loose_)
# ---- hooks, whips and claws ----
CX=TW+.008
def tube(L,R,W,tile,sides=8,flat=1.):
    # A round thing of changing thickness along a line, closed at its end, wrapped once in a strip of the sheet
    L=np.array(L,float); D=unit(np.gradient(L,axis=0)); run=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(L,axis=0),axis=1))]); run/=run[-1]; u0,v0,uw,vh=tile; P=[];N=[];U=[];F=[];X=[]; m=sides+1
    for i in range(len(L)):
        a=unit(np.cross(D[i],V(0,1,0))); b=np.cross(a,D[i])
        for j in range(m): g=2*np.pi*j/sides; P.append(L[i]+(a*np.cos(g)+b*np.sin(g)*flat)*R[i]); N.append(unit(a*np.cos(g)+b*np.sin(g)/flat)); U.append((u0+uw*(.03+.94*j/sides),v0+vh*(.01+.97*run[i]))); X.append(W[i])
    F=[[i*m+j,i*m+j+1,i*m+m+j] for i in range(len(L)-1) for j in range(sides)]+[[i*m+j+1,i*m+m+j+1,i*m+m+j] for i in range(len(L)-1) for j in range(sides)]; at=len(P); P.append(L[-1]+D[-1]*R[-1]*1.5); N.append(D[-1]); U.append((u0+uw*.5,v0+vh*.99)); X.append(W[-1]); F+=[[(len(L)-1)*m+j,(len(L)-1)*m+j+1,at] for j in range(sides)]
    P,N,U,F,X=map(np.array,(P,N,U,F,X)); q=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',q,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]; give(P,N,U,F,X,1.)
def leather(seed,around,long,lo,hi,end):
    def f(u,v): p=np.stack([np.cos(u*6.283)*around,v*long,np.sin(u*6.283)*around],1); s=cloud(p*V(1,.12,1),.016,seed,4); fi=cloud(p,.010,seed+5,3); ringed=np.abs(np.sin(v*long*150+1.5*noise(p,.04,seed+7))); C=over(rgb(lo),rgb(hi),np.clip(.46+.40*s+.24*fi+.12*np.cos((u-.25)*6.283),0,1)); C=over(C,rgb('1f1c25'),step(.22,.03,ringed)*.40); C=over(C,rgb(end),step(.35,1.,v)*.75); return C,.0008*s+.0005*fi-.0006*step(.22,.03,ringed),np.clip(.56+.08*fi,.3,.8)
    return f
WHIP=(CX,TY[0],.034,.69); HOOK=(CX+.040,TY[0],.036,.20); sheet.tile(*px(*WHIP),.17,1.9,leather(301,.026,1.9,'3b3745','847d94','5b4048')); sheet.tile(*px(*HOOK),.10,.55,leather(321,.015,.55,'2b2833','6e687c','15131a'))
zz=np.linspace(1.06,TAILE,44); tr=np.interp(zz,[1.06,1.16,1.40,1.80,2.30,2.70,2.92],[.020,.0290,.0265,.0195,.0125,.0075,.0030])
for m,s in ((1,"r"),(-1,"l")):
    W=np.zeros((len(zz),len(names))); e=TAILZ+[9.]
    for i in range(6): W[:,names.index("t%s%d"%(s,i+1))]=(step(e[i]-.07,e[i]+.07,zz) if i else 1.)*(1-step(e[i+1]-.07,e[i+1]+.07,zz))
    k=step(1.00,1.12,zz); W*=k[:,None]; W[:,names.index("rump")]+=1-k; tube(np.stack([m*tailx(zz),np.full(len(zz),.030),zz],1),tr,W,WHIP,9)
    far=LEAD[LEAD[:,0]>1.80]; L=np.stack([m*far[:,0],np.full(len(far),.070),far[:,1]],1); L=np.concatenate([L,[L[-1]+V(-.002*m,-.002,.055),L[-1]+V(-.012*m,-.004,.110),L[-1]+V(-.030*m,-.006,.162)]]); r=np.interp(np.linspace(0,1,len(L)),[0,.12,.35,.7,1],[.010,.0190,.0185,.0140,.0022]); tube(L,r,wingweights(L),HOOK,9,.80)
CLAW=[(CX+.082+i*.052,TY[0],.048,.110) for i in range(3)]
for i in range(3):
    def claw(u,v,i=i): p=np.stack([np.cos(u*6.283)*.02+i,v*.12,np.sin(u*6.283)*.02],1); f=cloud(p*V(1,.12,1),.007,340+i,3); C=over(rgb('2a2120'),rgb('7a6250'),np.clip(.45+.6*f+.2*v,0,1)); C=over(C,rgb('151010'),step(.25,.0,v)*.6); return over(C,rgb('ab9376'),step(.55,1.,v)*.45),.0006*f,.30+.12*f
    sheet.tile(*px(*CLAW[i]),.11,.12,claw)
for m,s in ((1,"r"),(-1,"l")):
    f=V(m,1,1)
    for i,(a,b,c,r) in enumerate(TOES):
        b,c=FOOT+V(*b),FOOT+V(*c); d=unit(c-b); fw=unit(V(c[0]-b[0],0,c[2]-b[2])); a0=c+d*.004; M.horn("h%s%d"%(s,5 if i<3 else 6),a0*f,(a0+d*.052+fw*.030)*f,(a0+V(0,-.112,0)-fw*.006)*f,r*.90,CLAW[i%3],0,sides=9,rings=7,tint=(0,0,1),flat=.80,blunt=.07); Y.append(np.zeros(len(M.b[-1]['P'])))
sheet.save("glarewing"); M.finish("glarewing",bones,rays=int(40/quick),near=.08,reach=.50,flags=lambda P,N,off:np.concatenate(Y))
c,e,g=EYE; print("EYE",[round(float(x),4) for x in c],round(e,4),[round(float(x),2) for x in g]); print("BONES",len(bones))
