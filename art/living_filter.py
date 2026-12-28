import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Living Filter: a cutting of Old Mother Cap, grown over a piece of her heart in a cradle of hull iron. Ivory caps with
# teal gills on one stem, roots caging the amber and spilling over the rim. 1.17 m tall, metres, standing on its own middle.
# With it, a lump of heart amber on its own, for the ground and for its icon.
# Run: blender -b --python art/living_filter.py -- <folder>, then art/bake_painted.gd
rgb=col; norm=lambda v:np.linalg.norm(v,axis=-1); quick=float(os.environ.get("QUICK","1")); CELL=.0034*quick; TAU=2*np.pi
WOOD,AMBER,CAP,IRON=0.,1.,2.,3.
dice=np.random.default_rng(41)
class Path:
    # A smooth line through points, with a thickness and a frame carried along it
    def __init__(s,pts,radii,n=26):
        pts=np.array(pts,float); m=len(pts); q=np.vstack([2*pts[0]-pts[1],pts,2*pts[-1]-pts[-2]]); t=np.linspace(0,m-1,n+1); i=np.minimum(t.astype(int),m-2); f=(t-i)[:,None]; a,b,c,d=q[i],q[i+1],q[i+2],q[i+3]
        s.q=.5*(2*b+(c-a)*f+(2*a-5*b+4*c-d)*f*f+(3*b-a-3*c+d)*f**3); s.r=np.interp(t,np.arange(m),radii); s.u=np.r_[0,np.cumsum(norm(np.diff(s.q,axis=0)))]; s.t=unit(np.gradient(s.q,axis=0)); e=[]; last=V(.13,.2,1)
        for k in range(len(s.q)): v=unit(last-s.t[k]*(last@s.t[k])); e.append(v); last=v
        s.e=np.array(e); s.f=np.cross(s.t,s.e); s.lo=s.q.min(0)-s.r.max(); s.hi=s.q.max(0)+s.r.max()
    def near(s,p):
        best=np.full(p.shape[:-1],99.); seg=np.zeros(p.shape[:-1],int); at=np.zeros(p.shape[:-1])
        for k in range(len(s.q)-1):
            ba=s.q[k+1]-s.q[k]; o=p-s.q[k]; t=np.clip((o@ba)/(ba@ba),0,1); d=o-t[...,None]*ba; d=(d*d).sum(-1); w=d<best; best=np.where(w,d,best); seg=np.where(w,k,seg); at=np.where(w,t,at)
        return np.sqrt(best),seg,at
    def on(s,A,k,t): return A[k]*(1-t)+A[k+1]*t if A.ndim==1 else A[k]*(1-t)[...,None]+A[k+1]*t[...,None]
    def where(s,p):
        d,k,t=s.near(p); o=p-s.on(s.q,k,t); return d-s.on(s.r,k,t),s.on(s.u,k,t),(o*s.on(s.e,k,t)).sum(-1),(o*s.on(s.f,k,t)).sum(-1)
class Tube:
    def __init__(s,path,k): s.path,s.k,s.cut=path,k,False; s.lo=path.lo-k-.03; s.hi=path.hi+k+.03
    def d(s,p): d,k,t=s.path.near(p); return d-s.path.on(s.path.r,k,t)

# ---- where everything goes ----
HEART=[(V(0,.485,0),V(.118,.150,.114)),(V(.038,.625,-.024),V(.074,.082,.070)),(V(-.052,.575,.044),V(.060,.076,.058))]
turn=lambda g,r,y:V(np.sin(g)*r,y,np.cos(g)*r)
LINES=[]
for i in range(7):
    # A wider gap in front, where you look in at the amber
    g=TAU*(i+.5)/7+dice.uniform(-.10,.10); s_=dice.uniform(-.12,.12); j=lambda a:dice.uniform(-a,a); far=dice.uniform(.385,.435)
    LINES.append(Path([turn(g+.62,.030,.835),turn(g+.48,.066,.745),turn(g+.30,.142+j(.006),.640),turn(g+.12,.163+j(.006),.500),turn(g+s_*.3,.148+j(.006),.350),turn(g+s_*.6,.176,.240),turn(g+s_*.8,.262,.212),turn(g+s_,.325,.150),turn(g+s_,.345,.065),turn(g+s_*1.2,far,.010)],[.026,.027,.026,.025,.029,.034,.031,.027,.022,.010],34))
    # and a finer one wound beside it
    k=dice.choice([-1,1])*.30; LINES.append(Path([turn(g+.55+k*.3,.05,.78),turn(g+.36+k*.8,.140,.655),turn(g+.14-k*.5,.170,.500),turn(g+k*.9,.158,.330),turn(g+k*1.3,.215,.226),turn(g+k*1.2,.318,.172),turn(g+k*1.35,.338,.085),turn(g+k*1.6,.372,.012)],[.009,.011,.010,.012,.013,.012,.010,.005],30))
#        middle of the top, how wide, how deep, tilt, folds, its own start
CAPS=[(V(.012,1.168,0),.355,.200,(.07,.05),74,0.),(V(.262,.815,.105),.132,.090,(.10,-.22),40,2.1),(V(-.245,.700,-.085),.104,.074,(-.12,.24),34,4.4),(V(-.120,.660,.232),.062,.048,(.30,.14),24,1.2)]
STEMS=[Path([(.02,.13,0),(-.012,.21,.012),(.010,.29,-.006),(0,.365,0)],[.060,.034,.036,.070],14),Path([(0,.70,0),(0,.80,0),(.006,.90,0),(.012,1.125,0)],[.056,.058,.050,.050],14),Path([(.075,.665,.03),(.170,.650,.072),(.240,.690,.098),(.261,.788,.104)],[.030,.026,.023,.021],14),Path([(-.095,.600,-.03),(-.175,.575,-.062),(-.232,.605,-.082),(-.245,.680,-.085)],[.026,.022,.019,.017],14),Path([(-.070,.590,.125),(-.100,.575,.190),(-.118,.595,.226),(-.120,.645,.232)],[.015,.014,.012,.011],12)]
R=Body()
for P_ in LINES: R.shapes.append(Tube(P_,.016))
for P_ in STEMS: R.shapes.append(Tube(P_,.030))
R.ball("x",(0,.135,0),(.262,.082,.262),'5a3f32',.030)
OWN=LINES+STEMS
def lay_(p):
    # For each spot, the root it is on: how far along, and across
    n=len(p); best=np.full(n,9.); c=np.zeros((n,3)); who=np.zeros(n)
    for j,P_ in enumerate(OWN):
        on=np.flatnonzero(((p>P_.lo-.05)&(p<P_.hi+.05)).all(1))
        if not len(on): continue
        d,u,x,y=P_.where(p[on]); w=d<best[on]; k=on[w]; best[k]=d[w]; g=9*u[w]; cs,sn=np.cos(g),np.sin(g); c[k]=np.stack([cs*x[w]+sn*y[w]+j*.7,cs*y[w]-sn*x[w]+j*.31,u[w]],1); who[k]=j
    mat=best>.012; c[mat]=p[mat]*V(1,.3,1); return best,c,mat
def bark_(p): d,c,mat=lay_(p); a=np.sqrt(step(0,.6,cells(c*V(1,1,.07),.0125,21)[1])); return .0046*(a-.6)*np.where(mat,.5,1.)
def barkskin(p,n):
    d,c,mat=lay_(p); k=c*V(1,1,.06); e,who=cells(c*V(1,1,.07),.0125,21)[1:]; fib=noise(k,.0032,43); str_=noise(k,.0085,44); lump=cloud(p,.07,40,3); y=p[:,1]
    t=np.clip(.45+.18*fib+.16*str_+.34*(who-.5)+.12*lump,0,1); C=over(rgb('38241a'),rgb('b0825f'),t); C=over(C,rgb('ecca9c'),step(.15,.9,fib+.5*str_)*step(.1,.4,e)*.50); gap=1-step(.01,.16,e); C=over(C,rgb('170d09'),gap*.80)
    # Pale flesh where the stems run up into the caps
    pale=np.maximum(step(.76,.92,y+.03*lump)*step(.10,.07,np.hypot(p[:,0],p[:,2])),step(.62,.70,y+.02*lump)*step(.19,.215,np.hypot(p[:,0],p[:,2]))); C=over(C,over(rgb('a07a58'),rgb('f3dcae'),np.clip(.55+.3*fib+.3*str_,0,1)),pale*(1-.7*gap)*.90)
    # A mat of threads and moss in the bowl, damp at the bottom
    m=mat*step(.30,.22,y); moss=cloud(p,.030,46,3); C=over(C,over(rgb('241a12'),rgb('6f7a3e'),np.clip(.42+.55*moss+.2*fib,0,1)),m*.92); C=over(C,rgb('140d09'),step(.09,.0,y)*.45)
    # Lit from inside by what it holds
    glow=.10*np.exp(-((y-.50)/.13)**2)*step(.165,.125,np.hypot(p[:,0],p[:,2]))*(1-gap*.5); h=.0009*fib+.0014*str_+.0022*np.sqrt(step(0,.5,e))+m*.0016*moss; return C,h,np.clip(.83-.10*step(.3,.9,fib)-.16*pale+.08*m,.05,.95),glow,.10*pale
def barkcut(p,n):
    out=np.zeros(len(p),int); best=np.full(len(p),9.)
    for j,P_ in enumerate(OWN):
        on=np.flatnonzero(((p>P_.lo-.05)&(p<P_.hi+.05)).all(1))
        if not len(on): continue
        d,u,x,_=P_.where(p[on]); w=d<best[on]; best[on[w]]=d[w]; out[on[w]]=j*4+(x[w]>0)*1+2*(u[w]>P_.u[-1]*.5)
    out[best>.014]=len(OWN)*4+1; return out

# ---- amber ----
def egg(p,c,r): q=p-c; k0=norm(q/r); return k0*(k0-1)/(norm(q/r**2)+1e-9)
def heart_(p):
    d=egg(p,*HEART[0])
    for h in HEART[1:]: d=mix(d,egg(p,*h),.014,False)
    return d
def amberskin(size,mid):
    def f(p,n):
        q=(p-mid)/size; wild=cloud(q,.55,133,4); fl=noise(q*V(1,.30,1)+.08*noise(q,.4,9)[:,None],.085,146); band=noise(q*V(1,.4,1),.22,147); w=q+.08*np.stack([noise(q,.25,135),noise(q,.25,136),noise(q,.25,137)],1)
        bolt=np.maximum(step(.055,.0,ridge(w,.55,138))*step(-.6,.1,noise(q,.36,143)),.85*step(.055,.0,ridge(w,.25,139))*step(-.5,.15,noise(q,.24,144))); hot=np.clip(.52+.62*wild+.22*band,0,1.15)
        C=over(rgb('54240e'),rgb('d07a20'),np.clip(.02+.74*hot+.14*fl+.12*band,0,1)); C=over(C,rgb('ff9d2e'),step(.5,1.1,hot)*.75); C=over(C,rgb('ffe08a'),bolt*.80*np.clip(hot+.2,0,1)); C=over(C,rgb('35100a'),step(.3,.9,-band-.5*fl)*.30)
        return C,size*(.0035*band+.0025*fl),.30+.08*np.abs(fl),np.clip(.03+.36*hot**1.7+.85*bolt*np.clip(hot+.1,0,1),0,1),np.full(len(p),.55)
    return f

# ---- caps ----
DOME=lambda t:-(.16*t**2+.42*t**3.2+.42*t**9)
def capshape(c):
    at,wide,deep,(tx,tz),folds,ph=c; cx,sx,cz,sz=np.cos(tx),np.sin(tx),np.cos(tz),np.sin(tz)
    def to(p): q=p-at; q=np.stack([q[...,0],q[...,1]*cx-q[...,2]*sx,q[...,1]*sx+q[...,2]*cx],-1); return np.stack([q[...,0]*cz-q[...,1]*sz,q[...,0]*sz+q[...,1]*cz,q[...,2]],-1)
    def parts(p):
        q=to(p); a=np.arctan2(q[...,0],q[...,2]); r=np.hypot(q[...,0],q[...,2]); far=wide*(1+.040*np.sin(3*a+1+ph)+.026*np.sin(5*a+2.2*ph)+.013*np.sin(11*a+ph)+.008*np.sin(23*a+2*np.sin(5*a))); t=r/far
        wave=.060*np.sin(4*a+.4+ph)+.035*np.sin(7*a+2)+.026*np.sin(13*a+1.5*np.sin(3*a)); top=deep*(DOME(np.minimum(t,1.1))+wave*np.minimum(t,1.1)**3+.030*np.sin(15*a+1.6*np.sin(4*a)+ph)*step(.15,.6,t)*t)
        hem=step(.985,.86,t); thick=np.maximum(deep*(.30-.25*step(.25,1.,t)),.0065); g=np.abs(np.sin(a*folds/2)); gill=deep*.18*step(.13,.32,t)*hem*(1-g**.8); return q,a,t,far,top,top-thick-deep*.19*step(.13,.35,t)*hem+gill,g
    def d(p):
        q,a,t,far,top,low,g=parts(p); return np.maximum(np.maximum(q[...,1]-top,low-q[...,1])*.72,(t-1)*far*.8)
    r=wide*1.12+.02; return parts,Made("x",d,at-V(r,deep*1.35+wide*.40,r),at+V(r,.05+wide*.32,r),'e8dccb',.004)
CS=[capshape(c) for c in CAPS]
def capskin(j):
    parts,c=CS[j][0],CAPS[j]
    def f(p,n):
        q,a,t,far,top,low,g=parts(p); below=step(.10,-.12,n[:,1])*step(.985,.955,t); hid=(top-q[:,1]>.012)&(t<.95); below=np.where(hid,1.,below); R_=.12+.85*t; ring=lambda s,k:noise(np.stack([np.cos(a)*R_*.36,np.sin(a)*R_*.36,t*k],1),s,104+j); fib=ring(.006,.05); str_=ring(.016,.08); lump=cloud(q/c[1],.42,106+j,4); fine=cloud(p,.020,107,3)
        C=over(rgb('a48b80'),rgb('f0e6d8'),np.clip(.58+.14*fib+.18*str_+.20*fine,0,1)); C=over(C,over(rgb('8a4c50'),rgb('cd938c'),np.clip(.5+.35*fine+.2*fib,0,1)),step(-.05,.85,lump+.28*str_+.22*np.cos((t-.40)*5))*.55); C=over(C,rgb('fff3dc'),step(.90,.99,t)*.55); C=over(C,rgb('5b3a33'),step(.55,.95,-fib-.4*str_)*.30)
        G=over(rgb('082a2c'),rgb('5fcdb9'),np.clip(.10+.80*g**2.4+.14*str_,0,1)); G=over(G,rgb('e6d6b4'),step(.30,.14,t)*.95); glow=np.clip((.10+.62*g**2.6)*step(.10,.30,t)*step(1.02,.90,t)*(.80+.3*str_),0,1)*below
        C=over(C,G,below); return C,(1-below)*(.0007*fib+.0013*str_+.0008*fine),.60-.10*below-.05*fib,glow,.12+.55*below
    return f

# ---- iron ----
K=Body()
def bowl(p):
    r=np.hypot(p[...,0],p[...,2]); y=p[...,1]; a=np.arctan2(p[...,0],p[...,2]); w=.004*noise_like(a); line=.262+.036*step(.03,.17,y)+w; wall=np.maximum(np.abs(r-line)-.0085,np.maximum(y-.176,.034-y)); lip=np.hypot(np.maximum(np.abs(r-.302-w)-.013,0),np.maximum(np.abs(y-.176)-.0075,0))-.005; low=np.hypot(np.maximum(np.abs(r-.272-w)-.013,0),np.maximum(np.abs(y-.050)-.010,0))-.004; bed=np.maximum(r-.262,np.abs(y-.042)-.008); return np.minimum(np.minimum(wall,lip),np.minimum(low,bed))
noise_like=lambda a:np.sin(3*a+.7)*.5+np.sin(8*a+2)*.3+np.sin(17*a)*.15
K.shapes.append(Made("x",bowl,(-.36,.0,-.36),(.36,.21,.36),'42505a',.003))
for i in range(3):
    g=TAU*i/3+.26; o=V(np.sin(g),0,np.cos(g)); K.cone("x",o*.268+V(0,.060,0),o*.318+V(0,.014,0),.026,.030,'42505a',.010); K.ball("x",o*.322+V(0,.012,0),(.036,.012,.036),'42505a',.006)
RIV=[]
for i in range(18): g=TAU*(i+.5)/18; r=.301+.004*noise_like(g); RIV.append(V(np.sin(g)*r,.118,np.cos(g)*r)); K.ball("x",RIV[-1],(.0085,.0085,.0085),'42505a',.002)
for i in range(3):
    # Three straps up to the lip
    g=TAU*i/3+.26; o=V(np.sin(g),0,np.cos(g)); K.cone("x",o*.283+V(0,.055,0),o*.312+V(0,.172,0),.0125,.0125,'42505a',.004)
def ironskin(p,n):
    a=np.arctan2(p[:,0],p[:,2]); lump=cloud(p,.06,51,4); grit=cloud(p,.010,52,2); hit=cells(p,.026,53)[1]; edge=step(.012,.0,np.abs(p[:,1]-.183))+step(.010,.0,np.abs(p[:,1]-.064))*.6; C=over(rgb('3a4448'),rgb('87949a'),np.clip(.42+.30*lump+.18*grit+.12*step(.1,.5,hit),0,1)); C=over(C,rgb('a9b4b6'),np.clip(edge,0,1)*step(-.3,.5,grit+lump)*.55)
    rust=step(.05,.62,lump+.45*grit+.5*step(.09,.03,p[:,1])); C=over(C,over(rgb('4a1f0e'),rgb('b4602a'),np.clip(.45+.5*grit,0,1)),rust*.72); return C,.0010*np.sqrt(step(0,.4,hit))+.0005*grit*(1+rust),np.clip(.62+.22*rust+.08*grit,.1,.95),0*lump,0*lump
def capcut(j):
    parts=CS[j][0]
    def f(p,n): q,a,t,far,top,low,g=parts(p); return (n[:,1]<0)*1
    return f

# ---- build ----
N0=int(os.environ.get("SHEET","2048")); k_=min(quick,1.8); Part.wide=1.1; Part.even=False
roots=Part(R,CELL,int(15000/k_),bark_,barkskin,barkcut,1.); 
A_=Body(); A_.shapes.append(Made("x",heart_,(-.16,.31,-.16),(.16,.73,.16),'ff9a1a',.004)); core_=Part(A_,CELL,int(5000/k_),lambda p:.0022*cloud(p,.05,132,3),amberskin(.13,V(0,.52,0)),lambda p,n:(n[:,2]>0)*1,1.35)
caps=[]
for j,(c,made) in enumerate(CS): b=Body(); b.shapes.append(made); caps.append(Part(b,CELL if j==0 else CELL*.62,int((9000,2600,2200,1400)[j]/k_),None,capskin(j),capcut(j),(1.,1.25,1.25,1.3)[j]))
iron=Part(K,CELL*.80,int(6000/k_),None,ironskin,lambda p,n:np.where(np.abs(n[:,1])>.7,1+(n[:,1]>0),3+(np.arctan2(p[:,0],p[:,2])>0)*1+2*((n*unit(p*V(1,0,1)+1e-9)).sum(1)>0)),.9)
def make(name,parts,kinds,size,far):
    M=Animal(["x","-","-","-"]); sheet=Skin(size); Y=[]
    for q,k,(P,N,U,F,_) in zip(parts,kinds,lay(parts,1.)): N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T); M.add(P,N,U,F,M.one("x"),k,T=T); Y.append(far(P,k))
    say("skin painted"); sheet.save(name); M.finish(name,[["x",-1,[0,0,0]]],flags=lambda P,N,off:np.concatenate(Y),reach=.30,near=.04)
def out_(P,k):
    # On a cap: how far out from its own middle. Which cap it is doesn't matter
    if k!=CAP: return np.zeros(len(P))
    return np.min([np.hypot(P[:,0]-c[0][0],P[:,2]-c[0][2])/c[1]+9*(np.abs(P[:,1]-c[0][1]+c[2]*.6)>c[2]*1.3) for c in CAPS],0).clip(0,1)
make("living_filter",[roots,core_]+caps+[iron],[WOOD,AMBER]+[CAP]*4+[IRON],N0,out_)

# ---- the lump: a broken chamber with a rag of root still round it ----
L=[(V(0,.060,0),V(.076,.062,.064)),(V(.050,.052,.020),V(.050,.047,.046)),(V(-.022,.100,-.012),V(.044,.040,.042))]
def lump_d(p):
    d=egg(p,*L[0])
    for h in L[1:]: d=mix(d,egg(p,*h),.012,False)
    # Broken faces
    for n_,o in ((unit(V(.5,.75,.6)),.112),(unit(V(-.8,.35,.5)),.070),(unit(V(.2,.4,-.9)),.066)): d=mix(d,-(o-(p@n_)),.004,False) if False else np.maximum(d,p@n_-o)
    return np.maximum(d,.004-p[...,1])
G=Body(); G.shapes.append(Made("x",lump_d,(-.11,-.01,-.09),(.13,.17,.09),'ff9a1a',.004))
W=[Path([(-.082,.020,.040),(-.066,.062,.058),(-.020,.092,.060),(.030,.108,.030),(.052,.098,-.022),(.050,.050,-.055),(.030,.012,-.066)],[.006,.0105,.0115,.0105,.0100,.0110,.0050],26),Path([(-.050,.010,-.058),(-.066,.050,-.040),(-.070,.092,-.010),(-.050,.130,.012),(-.010,.140,.010)],[.005,.0085,.0095,.0080,.0035],20),Path([(-.020,.092,.060),(-.005,.060,.070),(.022,.030,.066),(.060,.010,.062)],[.0085,.0075,.0065,.0035],16)]
OWN=W; T_=Body()
for P_ in W: T_.shapes.append(Tube(P_,.008))
gem=Part(G,.0016*quick,int(5000/k_),lambda p:.0014*cloud(p,.022,132,3),amberskin(.075,V(0,.06,0)),lambda p,n:(n[:,1]>.2)*1+2*(n[:,2]>0),1.); rag=Part(T_,.0016*quick,int(4500/k_),lambda p:.32*bark_(p),barkskin,barkcut,1.)
make("heart_amber",[gem,rag],[AMBER,WOOD],1024,lambda P,k:np.zeros(len(P)))
