import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Hushcap Pack: one Hushcap crown curled into a tub, a second one for a lid, with leather, a bedroll and two pouches.
# Metres, on the figure in the pack screen: x to its left, y up, -z behind it. Its shoulder straps are pulled tight over
# whatever is worn underneath, so there are four sets of them and the game shows one.
# Run: python art/cinder_armor.py <folder>, blender -b --python art/hushcap_pack.py -- <folder>, then art/bake_painted.gd
N0=int(os.environ.get("SHEET","2048")); QUICK=float(os.environ.get("QUICK","1")); rgb=col; TAU=2*np.pi
sheet=Skin(N0); M=Animal(["body","idle0","idle1","idle2"]); Y=[]
PLAIN,GILL,METAL,AMBER=0.,1.,2.,3.
sg=lambda a,k:np.sign(a)*np.abs(a)**k
def ringed(u,R,z,size,seed): a=u*TAU; return noise(np.stack([np.cos(a)*R,np.sin(a)*R,z],1),size,seed)

# ---- geometry ----
def put(P,N,U,F,kind,fit=0.):
    F=F.copy(); c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',c,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]; F=F[np.linalg.norm(c,axis=1)>1e-11]
    M.add(P,N,U,F,M.one("body"),kind); Y.append(np.full(len(P),float(fit)))
def net(a,b): j=np.arange((a+1)*(b+1)).reshape(a+1,b+1); return np.concatenate([np.stack([j[:-1,:-1],j[1:,:-1],j[:-1,1:]],-1).reshape(-1,3),np.stack([j[1:,:-1],j[1:,1:],j[:-1,1:]],-1).reshape(-1,3)])
def surf(f,a,b,tile,out,kind=PLAIN,fit=0.,flip=1.,push=0.,power=1.):
    # f(u,v) gives points. out: a point inside it, so its normals look away from there
    a,b=int(a/QUICK),int(b/QUICK); u,v=[q.ravel() for q in np.meshgrid(np.linspace(0,1,a+1),np.linspace(0,1,b+1)**power,indexing='ij')]; P=f(u,v); e=3e-3; c=np.clip
    N=unit(np.cross(f(u+e,v)-f(u-e,v),f(u,c(v+e,0,1))-f(u,c(v-e,0,1)))); dead=np.linalg.norm(N,axis=1)<.5; N[dead]=unit(P[dead]-V(*out)); N*=np.sign(np.einsum('ij,ij->i',N,P-V(*out)).sum())*flip
    x,y,w,h=tile; put(P+N*push,N,np.stack([x+w*(.002+.996*u),y+h*(.012+.976*v)],1),net(a,b),kind,fit)
def smooth(Q,n):
    for _ in range(n): Q[1:-1]=Q[1:-1]*.5+(Q[:-2]+Q[2:])*.25
    return Q
def even(Q,n):
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(Q,axis=0),axis=1))]; t=np.linspace(0,d[-1],n); return np.stack([np.interp(t,d,Q[:,k]) for k in range(Q.shape[1])],1),d[-1]
def ribbon(Q,N,wide,thick,tile,fit=0.,long=1.2,start=0.,tip=False):
    # A leather strap along Q whose face looks along N
    D=unit(np.gradient(Q,axis=0)); N=unit(N-D*np.einsum('ij,ij->i',N,D)[:,None]); S=np.cross(D,N); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(Q,axis=0),axis=1))]; w=np.broadcast_to(wide,(len(Q),)).copy()
    if tip: w*=np.sqrt(np.clip((d[-1]-d)/.016,.02,1))
    X=[(-1,0,.02),(-1,.62,.07),(-.86,1,.14),(-.3,1.12,.36),(.3,1.12,.64),(.86,1,.86),(1,.62,.93),(1,0,.98),(-1,0,.02)]; x,y,W,H=tile; P=[];No=[];U=[]
    for a,b,c in X: P.append(Q+S*(a*w/2)[:,None]+N*(b*thick)); No.append(unit(S*(np.sign(a)*max(0,abs(a)-.55)*1.7)+N*(1 if b>0 else -1))); U.append(np.stack([x+W*((start+d/long)%1.*.98+.01),np.full(len(Q),y+H*c)],1))
    n=len(Q); P,No,U=map(np.concatenate,(P,No,U)); F=net(len(X)-1,n-1); seam=np.ptp(U[F][...,0],axis=1)<W*.5; put(P,No,U,F[seam],PLAIN,fit)
def tube(Q,r,tile,kind=PLAIN,fit=0.,sides=8,closed=False):
    Q=np.asarray(Q,float); D=unit(np.gradient(Q,axis=0)) if not closed else unit(np.roll(Q[:-1],-1,0)-np.roll(Q[:-1],1,0))[np.r_[0:len(Q)-1,0]]; x=unit(np.cross(D[0],V(.31,.17,.93))); P=[];N=[];U=[]; r=np.broadcast_to(r,(len(Q),))
    for i in range(len(Q)):
        x=unit(x-D[i]*(x@D[i])); y=np.cross(D[i],x)
        for j in range(sides+1): g=TAU*j/sides; o=np.cos(g)*x+np.sin(g)*y; P.append(Q[i]+o*r[i]); N.append(o); U.append((tile[0]+tile[2]*(.05+.9*i/(len(Q)-1)),tile[1]+tile[3]*(.05+.9*j/sides)))
    put(np.array(P),np.array(N),np.array(U),net(len(Q)-1,sides),kind,fit)
def blob(at,r,tile,kind=PLAIN,fit=0.,a=14,b=9,k=1.):
    surf(lambda u,v:V(*at)+np.stack([r[0]*sg(np.sin(v*np.pi),k)*sg(np.cos(u*TAU),k),r[1]*sg(np.cos(v*np.pi),k),r[2]*sg(np.sin(v*np.pi),k)*sg(np.sin(u*TAU),k)],1),a*QUICK,b*QUICK,tile,at,kind,fit)

# ---- where everything sits on the sheet, as (left, top, wide, high) ----
T_TUB=(0,.000,1,.300); T_LID=(0,.304,1,.200); T_GILL=(0,.508,1,.110); T_HEM=(0,.622,1,.055); T_STRAP=(0,.681,1,.050); T_HIDE=(0,.735,.62,.255); T_END=(.625,.735,.16,.16); T_BRASS=(.80,.735,.09,.05); T_AMBER=(.90,.735,.09,.05); T_CORD=(.80,.79,.19,.02); T_HORN=[(.80+i*.024,.815,.022,.080) for i in range(8)]; T_FLAP=(.625,.90,.37,.09)
def tile(t,wide,long,f):
    x,y,w,h=[int(q*N0) for q in t]; got=[]
    def g(u,v): r=list(f(u,v))+[0*u]*5; got.append((r[3],r[4])); return r[0],r[1],r[2]
    sheet.tile(x,y,w,h,wide,long,g); sheet.H[y:y+h,x:x+w,3]=got[0][0].reshape(h,w); sheet.X[y:y+h,x:x+w]=got[0][1].reshape(h,w)

# ---- the shapes of the two crowns ----
MID=-.302
_a=np.linspace(0,TAU,4001); _q=np.stack([.192*sg(np.cos(_a),.72),.100*sg(np.sin(_a),.72)],1); _s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(_q,axis=0),axis=1))]; _s/=_s[-1]
def side_(u,k=.72):
    # Even steps round the outline, or the paint smears across the middle of the flat sides
    a=np.interp(np.asarray(u,float)%1.,_s,_a); return sg(np.cos(a),k),sg(np.sin(a),k)
PROFILE=np.array([(1.520,.90),(1.470,.955),(1.380,.995),(1.260,1.02),(1.165,1.0),(1.120,.93),(1.100,.78),(1.095,.0)]); RUN=np.r_[0,np.cumsum(np.hypot(np.diff(PROFILE[:,0]),np.diff(PROFILE[:,1])*.15))]; TALL=RUN[-1]
def tub(u,v):
    c,s=side_(u); d=v*TALL; y=np.interp(d,RUN,PROFILE[:,0]); r=sum(np.interp(np.clip(d+o,0,TALL),RUN,PROFILE[:,1]) for o in (-.012,0,.012))/3; k=1+.030*ringed(u,.16,v*.5,.13,20)+.012*ringed(u,.16,v*.5,.05,21); return np.stack([.192*c*r*k,y+.004*ringed(u,.16,v*.5,.09,22)*(1-v),MID+.100*s*r*k],1)
TOP=V(0,1.596,-.292)
def ragged(u): return .010*np.sin(TAU*u*13+1.7*np.sin(TAU*u*3))+.008*np.sin(TAU*u*29+2*np.sin(TAU*u*7))+.006*np.sin(TAU*u*61+3*np.sin(TAU*u*11))
bump=lambda u,at,w:np.exp(-(((u-at+.5)%1.-.5)/w)**2)
def rim(u):
    # Down like a flap behind, shorter against the back, and torn upward at one corner as his is
    c,s=side_(u,.80); back=np.clip(-s,0,1); flare=bump(u,.575,.050); low=bump(u,.90,.09); return np.stack([c*(.226+.030*flare+.012*low),1.500-.090*back+.082*flare-.030*low,TOP[2]+s*np.where(s<0,.138+.022*flare,.088)],1)
def lid(u,t,drop=0.):
    e=rim(u)-TOP; q=np.clip(t,0,1.1); far=1+ragged(u)*q**4*3.2; bow=np.where(q<1,q,1); y=bow**(2.5-1.0*bump(u,.575,.06)); P=TOP+np.stack([e[:,0]*q**.92*far,e[:,1]*y,e[:,2]*q**.92*far],1); P[:,1]+=(.006*np.sin(TAU*u*5+2*q)+.004*np.sin(TAU*u*11+1))*q**1.6-drop; return P

# ---- bark plates ----
def plates(u,s,R,seed,row=.040,plate=.058):
    # Lapped like slates, thicker edge down: how thick, how near an edge, a number for each
    jag=.011*ringed(u,.16,s*.6,.040,seed)+.0085*ringed(u,.16,s*.35,.013,seed+1)+.0035*ringed(u,.16,s*.3,.0050,seed+8); k=(s+jag)/row; i=np.floor(k); f=k-i; n=np.maximum(np.round(TAU*R(i*row)/plate),5); c=u*n+.5*(i%2)+.24*ringed(u,.16,i*.13,.08,seed+2); j=np.floor(c); g=np.abs(c-j-.5)*2; return f*(1-.35*g**3),np.minimum((1-f)*row,(1-g)*plate/2),np.abs(np.sin(i*12.99+(j%n)*78.2+seed)*43758.5)%1
def bark(u,s,R,seed,moss,rusty=0.,wide=.16):
    f,edge,num=plates(u,s,R,seed); fib=ringed(u,wide,s*.13,.0034,seed+3)*.7+ringed(u,wide,s*.30,.0021,seed+9)*.5; str_=ringed(u,wide,s*.20,.010,seed+4); lump=ringed(u,wide,s,.07,seed+5); fine=ringed(u,wide,s,.0036,seed+6); grit=ringed(u,wide,s,.0019,seed+10); C=over(rgb('2a1f19'),rgb('94796188'[:6]),np.clip(.44+.30*fib+.18*str_+.30*(num-.5)+.12*lump+.12*grit,0,1)); C=over(C,rgb('8a5a5c'),step(.60,.95,num)*.30); C=over(C,rgb('b09a88'),step(.35,1.,fib+.5*str_)*.35)
    rust=np.clip(step(.50,.95,num+.35*lump)*step(.55,1.,f)*.85+rusty,0,1); C=over(C,over(rgb('8c2f14'),rgb('dd6a34'),np.clip(.5+.5*fib,0,1)),rust*.80); split=step(.22,.03,np.abs(ringed(u,wide,s*.11,.0075,seed+7)+.25*fib)); C=over(C,rgb('c0a58c'),step(.80,.97,f)*step(.2,.9,fib)*.45); gap=1-step(.0,.0042,edge); C=over(C,rgb('0c0807'),np.clip(gap*.80+split*.55,0,1))
    m=step(.34,.55,moss+.22*lump+.16*fine) if moss is not None else 0*u; C=over(C,over(rgb('1d1c0d'),rgb('7a7a3c'),np.clip(.42+.35*fine+.3*fib,0,1)),m); return C,.0062*f*(1-m)+(.0013*fib+.0009*str_-.0016*split+.00045*grit)*(1-m)+m*(.0045+.0022*fine),np.clip(.90-.06*fib+.06*m,.1,1.),0*u,0*u
BIG=lambda s:np.full(np.shape(s),.150); GROW=lambda s:.035+.62*np.clip(s,0,.27)
tile(T_TUB,.95,TALL,lambda u,v:bark(u,v*TALL,BIG,40,np.exp(-(((u-.06+.5)%1-.5)/.07)**2-((v-.72)/.16)**2)*.8))
def lidpaint(u,v):
    p=lid(u,v); m=np.maximum(np.exp(-np.linalg.norm((p-V(.075,1.585,-.30))/V(.085,.2,.055),axis=1)**2),.8*np.exp(-np.linalg.norm((p-V(-.10,1.54,-.35))/V(.05,.2,.04),axis=1)**2)); return bark(u,v*.27,GROW,60,m,step(.90,.985,v+.02*ringed(u,.2,v,.03,75))*.95)
tile(T_LID,1.10,.27,lidpaint)
def gills(u,v):
    turn=u+.0030*ringed(u,.2,v*.3,.05,110); fold=np.abs(np.sin(turn*np.pi*96)); half=np.abs(np.sin(turn*np.pi*192)); grow=step(.35,.60,v); r=fold*(1-grow*.6)+half*grow*.5; fine=ringed(u,.5,v*.02,.0050,111); hair=ringed(u,.5,v*.012,.0026,112); lump=ringed(u,.2*v,v*.2,.05,113); t=np.clip(v+.10*fine+.08*lump,0,1.1)
    C=over(rgb('4e1f08'),rgb('d2741a'),step(.10,.50,t)); C=over(C,rgb('f5a030'),step(.40,.72,t)*.45); C=over(C,rgb('c44e16'),step(.80,1.02,t)*.80); groove=step(.62,.08,r); C=over(C,rgb('2a0c04'),np.clip(groove*.85+step(.2,-.7,fine)*.35,0,.95)); C=over(C,rgb('ffd884'),step(.35,1.,hair+.5*fine)*.24*(1-groove)); return C,.0030*r*step(.02,.2,v)+.0008*fine+.0003*hair,.62-.08*fine,np.clip((.16+.25*step(.25,.6,t))*(1-.95*groove),0,1),np.full(len(u),.55)
tile(T_GILL,1.10,.25,gills)
def hemmed(u,v):
    C,h,rough,glow,thin=gills(u,.70+.30*v); tooth=ringed(u,.6,0*v,.028,115)*.5+ringed(u,.6,0*v,.011,116)*.45+.25*np.sin(u*TAU*43+3*np.sin(u*TAU*9)); end=.62+.36*tooth; lip=step(.16,.0,end-v); return over(C,rgb('7a2208'),lip*.6),h,rough,glow*(1-.6*lip),np.where(v>end,.02,.55)
tile(T_HEM,1.10,.045,hemmed)

# ---- leather, hide and metal ----
def leather(u,v):
    p=np.stack([u*1.2,v*.045,0*u],1); g=cloud(p,.0040,130,3); w=cloud(p*V(1,2,1),.05,131,3); C=over(rgb('241510'),rgb('6e4630'),np.clip(.45+.13*g+.34*w,0,1)); e=np.abs(v-.5); C=over(C,rgb('a57a52'),step(.33,.40,e+.02*w)*step(.47,.40,e)*np.clip(.35+.5*w,0,1)*.6); C=over(C,rgb('150b08'),step(.40,.49,e)*.6); run=(u*1.2/.0085)%1.; st=step(.0019,.0007,np.abs(e-.345)*.045)*step(.18,.28,run)*step(.78,.68,run); C=over(C,rgb('97703f'),st*.85); return C,.0003*g+.0011*st-.0008*step(.0030,.0018,np.abs(e-.345)*.045)*(1-st),.66-.12*step(.2,.8,w)
tile(T_STRAP,1.2,.045,leather)
def hidepaint(u,v,a=.45,b=.40):
    p=np.stack([np.cos(u*TAU)*a/TAU,v*b,np.sin(u*TAU)*a/TAU],1); w=cloud(p,.075,140,4); g=cloud(p,.0060,141,3); fur=noise(p,.0024,142); pore=cells(p,.0052,143)[1]; fold=cloud(p*V(1,.55,1),.030,144,3); C=over(rgb('452a1c'),rgb('8c5f3e'),np.clip(.46+.34*w+.14*g+.22*fold,0,1)); C=over(C,rgb('b98d64'),step(.30,1.,fold+.3*g)*.30); C=over(C,rgb('24130c'),step(.14,.02,pore)*.22+step(-.35,-1.,fold)*.45); return C,.0010*w+.0003*fur+.0022*fold+.0003*step(.02,.2,pore),.84-.06*w
tile(T_HIDE,.45,.40,hidepaint); tile(T_FLAP,.30,.075,lambda u,v:(lambda r,e:(over(over(r[0],rgb('150b08'),step(.0065,.0,e)*.7),rgb('97703f'),step(.0018,.0007,np.abs(e-.010))*step(.18,.28,(u*.30/.0085)%1.)*.7),r[1],r[2]))(hidepaint(u,v,.30,.075),(1-v)*.075))
def rolled(u,v):
    x,y=u*2-1,v*2-1; r=np.hypot(x,y); a=np.arctan2(y,x)/TAU; q=np.stack([x,y,0*x],1); wob=.16*noise(q,.45,150)+.07*noise(q,.15,151); k=(r*3.6-a+wob)%1.; fleece=cloud(q,.045,152,3); edge=np.abs(k-.46)*2+.18*fleece; C=over(rgb('b99c79'),rgb('7d6147'),np.clip(.5+.6*fleece,0,1)); C=over(C,over(rgb('4c2f20'),rgb('8c5f3e'),np.clip(.5+.4*fleece,0,1)),step(.52,.66,edge)); C=over(C,rgb('120906'),step(.80,.98,edge)); return C,.0050*(1-np.clip(edge,0,1))+.0012*fleece,.92+0*u
tile(T_END,.125,.125,rolled)
metal=lambda u,v:(over(rgb('6d4524'),rgb('d6a462'),np.clip(.55+.5*cloud(np.stack([u*.05,v*.03,0*u],1),.008,160,3),0,1)),.0002*cloud(np.stack([u*.05,v*.03,0*u],1),.004,161,2),.36+.12*cloud(np.stack([u*.05,v*.03,0*u],1),.006,162,2)); tile(T_BRASS,.05,.03,metal)
tile(T_AMBER,.05,.03,lambda u,v:(over(rgb('7a2c04'),rgb('f09a1e'),np.clip(.5+.6*cloud(np.stack([u,v,0*u],1),.3,170,3),0,1)),0*u,.12+0*u,.42+0*u,0*u)); tile(T_CORD,.2,.012,lambda u,v:(over(rgb('3c2417'),rgb('a57a52'),np.clip(.5+.5*np.sin((u*42+v*2)*TAU),0,1)),.0008*np.abs(np.sin((u*21+v)*TAU)),.8+0*u))
for i,t in enumerate(T_HORN): tile(t,.05,.06,lambda u,v,i=i:(over(over(rgb('5a2412') if i<5 else rgb('2e2320'),rgb('c8542a') if i<5 else rgb('7d6a5e'),np.clip(.40+.6*cloud(np.stack([np.cos(u*6.283)*.02+i,v*.012,np.sin(u*6.283)*.02],1),.009,180+i,3)+.3*v,0,1)),rgb('f0a070'),step(.7,1.05,v)*.6),0*u,.76+0*u))
say("painted")

# ---- the tub and the lid ----
IN=(0,1.3,MID); push=lambda g,seed,R,s:(lambda u,v:g(u,v))
def thick(g,seed,R,long):
    def f(u,v): P=g(u,v); e=4e-3; n=unit(np.cross(g(u+e,v)-g(u-e,v),g(u,np.clip(v+e,0,1))-g(u,np.clip(v-e,0,1)))); n*=np.sign(np.einsum('ij,ij->i',n,P-V(0,1.35,MID)).sum()); return P+n*(.0075*plates(u%1.,v*long,R,seed)[0]*step(1.02,.93,v)*step(.0,.06,v))[:,None]
    return f
def bumpy(g,seed,R,long,a,b,t,**k):
    # Plates pushed out for real, but lit from the smooth shape: the paint already carries their slopes
    n0=len(M.b); surf(g,a,b,t,IN,**k); B=M.b[-1]; u=(B['U'][:,0]-t[0])/t[2]; v=(B['U'][:,1]-t[1])/t[3]; u=(u-.002)/.996; v=(v-.012)/.976; B['P']=B['P']+B['N']*(.0060*plates(u%1.,v*long,R,seed)[0]*step(1.02,.94,v))[:,None]
bumpy(tub,40,BIG,TALL,300,84,T_TUB); bumpy(lid,60,GROW,.27,300,54,T_LID,power=.8); surf(lambda u,t:lid(u,t,.0),300,16,T_GILL,(0,1.9,MID),GILL,push=.006,flip=1.)
# Its edge is closed, and the torn gill skirt hangs out from under it
def hem(u,v): b=lid(u,np.full(len(u),.955),.004); o=unit((rim(u)-TOP)*V(1,.0,1)); fl=bump(u,.575,.06)[:,None]; l=(.034+.014*np.sin(u*TAU*3+1)+.010*np.sin(u*TAU*7))[:,None]; return b+o*l*v[:,None]*(.40+.45*fl)-V(0,1,0)*l*(.95*v**1.2)[:,None]*(1-.9*fl)+o*(.004*np.sin(u*TAU*17)*v)[:,None]
surf(hem,300,5,T_HEM,(0,1.6,MID),GILL); surf(hem,300,5,T_HEM,(0,1.6,MID),GILL,flip=-1.,push=.0015)
def edge(u,v): return lid(u,np.full(len(u),1.),0.)-V(0,1,0)*(.007*v)[:,None]+unit((rim(u)-TOP)*V(1,0,1))*(.004*np.sin(v*np.pi))[:,None]
surf(edge,300,3,(T_LID[0],T_LID[1]+T_LID[3]*.965,1,T_LID[3]*.03),(0,1.5,MID))
dice=np.random.default_rng(12)
for k in range(46):
    u0=np.array([(.575+.07*dice.normal() if k%2 else dice.uniform(0,1))%1.]); t0=np.array([dice.uniform(.35,.96)]); a=lid(u0,t0)[0]; d=unit(lid(u0,t0+.04)[0]-lid(u0,t0-.04)[0]); s=unit(np.cross(d,V(0,1,0))); n=np.cross(s,d); n*=np.sign(n[1]+1e-9); l=dice.uniform(.014,.032); lift=dice.uniform(.3,.7); M.horn("body",a-d*.006,a+d*l*.55+n*l*lift*.4,a+d*l+n*l*lift,dice.uniform(.004,.008),T_HORN[int(dice.integers(0,8))],PLAIN,5,3,flat=.3,blunt=.06); Y.append(np.zeros(len(M.b[-1]['P'])))

# ---- the bedroll, held by the same two straps, and a pouch each side ----
ROLL=V(0,1.036,-.325); RR=.060
def roll(u,v): x=(v*2-1)*.222; r=RR*(1+.05*noise(np.stack([x*1.,np.cos(u*TAU)*.06,np.sin(u*TAU)*.06],1),.05,190)-.20*np.exp(-((np.abs(x)-.092)/.020)**2)*.55+.012*np.sin(x*60))+.004*(u%1.); return ROLL+np.stack([x,np.sin(u*TAU)*r*.94,np.cos(u*TAU)*r],1)
surf(lambda u,v:roll(u,v),48,64,T_HIDE,tuple(ROLL))
for s in (-1,1):
    def cap_(u,v,s=s): e=roll(u,np.full(len(u),float(s>0))); c=ROLL+V(s*.222,0,0); return c+(e-c)*v[:,None]+V(s,0,0)*(.012*np.sqrt(np.clip(1-v**2,0,1))+.004*np.sin(v*30))[:,None]
    a,b=np.meshgrid(np.linspace(0,1,33),np.linspace(0,1,9),indexing='ij'); a,b=a.ravel(),b.ravel(); P=cap_(a,b); x,y,w,h=T_END; put(P,np.broadcast_to(V(s,0,0),P.shape).copy()*.8+unit(P-ROLL)*.2,np.stack([x+w*(.5+.48*b*np.cos(a*TAU)),y+h*(.5+.48*b*np.sin(a*TAU))],1),net(32,8),PLAIN)
def pouch(s):
    at=V(s*.222,1.232,MID-.004); r=(.046,.086,.072); f=lambda u,v,k=1.,t=1.:at+np.stack([k*r[0]*sg(np.sin(v*np.pi),.42)*sg(np.cos(u*TAU),.50),k*r[1]*sg(np.cos(v*np.pi),.72)*(1+.03*np.sin(u*TAU*3)),k*r[2]*sg(np.sin(v*np.pi),.42)*sg(np.sin(u*TAU),.50)*(1+.10*(v-.5))],1); surf(f,40,30,T_HIDE,tuple(at))
    # Its flap: the top third again, a little bigger, with a scalloped edge
    surf(lambda u,v:f(u,.02+v*(.44+.035*np.abs(np.sin(u*TAU))+.05*bump(u,0. if s>0 else .5,.10)),1.07)+V(0,.003,0),48,14,T_FLAP,tuple(at))
    z=np.linspace(0,1,14); q=np.stack([at[0]+s*np.interp(z,[0,.25,.6,1],[.034,.0510,.0530,.0515]),at[1]+np.interp(z,[0,.25,.6,1],[.090,.066,.010,-.050]),np.full(14,at[2])],1); ribbon(smooth(q,2),np.broadcast_to(V(s,.12,0),q.shape),.020,.0035,T_STRAP,tip=True); buckle(at+V(s*.0580,-.008,0),V(s,.05,0),V(0,1,0),.015,.012,.0022)
def buckle(at,n,up,w,h,r):
    n=unit(V(*n)); up=unit(up-n*(up@n)); s=np.cross(up,n); c=[]
    for a,b in ((-1,-1),(-1,1),(1,1),(1,-1)):
        for k in range(4): g=np.arctan2(b,a)+(k-1.5)*.42*(-1); c.append(at+s*(a*w*.82+np.cos(g)*w*.24)+up*(b*h*.78+np.sin(g)*h*.30)+n*r*.6)
    c=np.array(c); a_=np.arctan2((c-at)@up/h,(c-at)@s/w); c=c[np.argsort(a_)]; tube(np.r_[c,c[:1]],r,T_BRASS,METAL,closed=True); tube([at-s*w*.95+n*r*1.2,at+n*r*2.0,at+s*w*1.05+n*r*1.6],r*.75,T_BRASS,METAL)
for s in (-1,1): pouch(s)

# ---- pulled tight: the outline of what is under a strap, seen from the side ----
def hull(Q):
    # Upper hull of points already in order round a middle: what a tight strap touches
    out=[]
    for q in Q:
        while len(out)>1 and (out[-1][0]-out[-2][0])*(q[1]-out[-2][1])-(out[-1][1]-out[-2][1])*(q[0]-out[-2][0])>=0: out.pop()
        out.append(q)
    return np.array(out)
def around(tree,mid,ways,far=.6):
    from mathutils import Vector
    out=[]
    for d in ways:
        h=tree.ray_cast(Vector(mid+d*far),Vector(-d),far)[0]
        if h is not None: out.append(np.array(h))
    return np.array(out)
own=BVHTree.FromPolygons(np.concatenate([b['P'] for b in M.b]).tolist(),np.concatenate([b['F']+a for b,a in zip(M.b,np.cumsum([0]+[len(b['P']) for b in M.b]))]).tolist())
for s in (-1,1):
    x=s*.092; mid=V(x,1.30,MID); g=np.linspace(np.radians(66),np.radians(290),120); ways=np.stack([0*g,np.sin(g),np.cos(g)],1)[::1]; hit=around(own,mid,ways); q=hull([(z,y) for _,y,z in hit][::-1])[::-1]; q=np.array([(x,y,z) for z,y in q]); Q,long=even(q,90); Q=smooth(Q,5); o=unit(Q-V(x,1.30,MID)); D=unit(np.gradient(Q,axis=0)); N=unit(o-D*np.einsum('ij,ij->i',o,D)[:,None]); Q=Q+N*.0015; ribbon(Q,N,.034,.0045,T_STRAP,long=1.2,start=.13*(s>0))
    # Buckled low on the tub, the loose end hanging past it
    i=int(np.argmin(np.abs(Q[:,1]-1.300)+(Q[:,2]>MID)*9)); up=D[i]*np.sign(D[i][1]); buckle(Q[i]+N[i]*.0055,N[i],up,.024,.017,.0034); j=np.flatnonzero((Q[:,1]<1.335)&(Q[:,1]>1.205)&(Q[:,2]<MID)); j=j[np.argsort(-Q[j][:,1])]; t=np.linspace(0,1,len(j)); ribbon(Q[j]+N[j]*(.0055+.007*t**2)[:,None],N[j],.028,.004,T_STRAP,start=.5,tip=True); k=int(np.argmin(np.abs(Q[:,1]-1.262)+(Q[:,2]>MID)*9)); c=Q[k]+N[k]*.004; S=np.cross(N[k],up); ribbon(np.array([c+S*a+N[k]*b for a,b in ((-.021,-.003),(-.020,.005),(-.012,.0085),(0,.0095),(.012,.0085),(.020,.005),(.021,-.003))]),np.array([-S*1.+N[k]*.2,-S*.6+N[k],N[k]-S*.1,N[k],N[k]+S*.1,S*.6+N[k],S+N[k]*.2]),.011,.0025,T_STRAP,start=.3)
# A grab loop, and the toggle that keeps the lid down: a bead of his own resin
g=np.linspace(0,np.pi,15); top_=lid(np.array([.25]),np.array([.45]))[0]; tube(np.stack([np.cos(g)*.046,top_[1]-.006+np.sin(g)*.036,np.full(15,top_[2])],1),.0062,T_CORD); [blob((x,top_[1]+.001,top_[2]),(.013,.008,.013),T_HORN[6]) for x in (-.046,.046)]
r=rim(np.array([.75]))[0]; face=tub(np.array([.75]),np.array([.36]))[0]; at=V(0,min(r[1]-.040,1.365),min(r[2],face[2])-.010)
for x in (-.012,.012): Q=np.array([[x*.8,r[1]+.035,r[2]+.004],[x,r[1]+.008,r[2]-.013],[x*.9,at[1]+.018,at[2]-.002],[x*.4,at[1]-.004,at[2]-.012]]); tube(smooth(even(Q,14)[0],2),.0030,T_CORD)
blob(tuple(at+V(0,-.002,-.004)),(.030,.0125,.0125),T_AMBER,AMBER,a=20,b=14); [blob(tuple(at+V(x,-.002,-.004)),(.0050,.0145,.0145),T_BRASS,METAL) for x in (-.0125,.0125)]; tube([at+V(0,-.004,-.004),at+V(0,-.012,.006),at+V(0,-.020,.018)],.0036,T_CORD)

# ---- shoulder straps, over each thing it can be worn on ----
def worn(*ids):
    P=[];F=[];n=0
    for i in ids:
        d=open(os.path.join(OUT,i+".bin"),'rb').read(); c=struct.unpack('<I',d[:4])[0]; P.append(np.frombuffer(d,'<f4',c*10,4).reshape(-1,10)[:,:3]); F.append(np.frombuffer(d,'<i4',offset=4+c*40).reshape(-1,3)+n); n+=c
    return BVHTree.FromPolygons(np.concatenate(P).tolist(),np.concatenate(F).tolist())
for fit,ids in enumerate((("base",),("base","hide_vest"),("base","scout_vest"),("base","amber_plate")),1):
    tree=worn(*ids)
    for s in (-1,1):
        # Over the shoulder, from the pack to the chest
        q=[]
        for g in np.linspace(np.radians(148),np.radians(-8),70):
            t=(np.radians(148)-g)/np.radians(156); top_x=(.160,.164,.212,.172)[fit-1]; x=s*np.interp(t,[0,.30,.62,1],[.122,top_x,top_x+.002,max(.186,top_x-.010)]); h=around(tree,V(x,1.395,-.030),[V(0,np.sin(g),np.cos(g))]); q+=[(h[0][2],h[0][1],x)] if len(h) else []
        q=np.array(q)[::-1]; k=hull([tuple(a[:2]) for a in q[::-1]]); keep=[int(np.argmin(np.abs(q[:,0]-a)+np.abs(q[:,1]-b))) for a,b in k]; A=np.array([(q[i][2],q[i][1],q[i][0]) for i in keep]); A=np.r_[[[s*.112,1.500,-.232]],A]
        # Then under the arm and back to the foot of the tub
        q=[]; end=A[-1]; g0=np.arctan2(end[2]+.02,abs(end[0]))
        for t in np.linspace(.06,1,44): g=g0+(np.radians(-58)-g0)*t; y=np.interp(t,[0,.35,.7,1],[end[1],1.235,1.175,1.150]); h=around(tree,V(0,y,-.020),[V(s*np.cos(g),0,np.sin(g))],.45); q+=[(abs(h[0][0]),h[0][2],y)] if len(h) else []
        k=hull([(b,a) for a,b,_ in q][::-1]); q=np.array(q); keep=sorted({int(np.argmin(np.abs(q[:,0]-b)+np.abs(q[:,1]-a))) for a,b in k}); B=np.array([(s*q[i][0],q[i][2],q[i][1]) for i in keep]); C=np.r_[A,B,[[s*.118,1.142,-.266]]]
        Q,long=even(C,120); Q=smooth(Q,14); D=unit(np.gradient(Q,axis=0)); o=unit(np.stack([Q[:,0]*np.interp(Q[:,1],[1.25,1.40],[1.,.25]),(Q[:,1]-1.38)*np.interp(Q[:,1],[1.38,1.48],[0.,1.]),Q[:,2]+.030],1)); N=unit(o-D*np.einsum('ij,ij->i',o,D)[:,None]); N=unit(smooth(N,20)); w=.030+.018*step(.05,.14,np.linspace(0,1,120))*step(.58,.46,np.linspace(0,1,120)); ribbon(Q+N*.0035,N,w,.0075,T_STRAP,fit); i=int(np.argmin(np.abs(np.linspace(0,1,120)-.60))); n0=len(M.b); buckle(Q[i]+N[i]*.0125,N[i],D[i]*np.sign(D[i][1]),.022,.016,.0032)
        for z in range(n0,len(M.b)): Y[z]=np.full(len(M.b[z]['P']),float(fit))
sheet.save("hushcap_pack"); flags=np.concatenate(Y); M.finish("hushcap_pack",[["body",-1,[0,0,0]]]+[["idle%d"%i,0,[0,0,0]] for i in range(3)],near=.03,reach=.25,flags=lambda P,N,off:flags)
