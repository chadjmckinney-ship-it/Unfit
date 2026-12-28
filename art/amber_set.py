import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
# What Old Mother Cap's heart amber is spent on, in the Living Filter's own bark, amber, gills and iron:
#   mothers_thorn     a scythe grown from one of her limb thorns. +Y runs from the lower grip to the blade, which hooks to -X
#   heartbed          a Hushcap crown turned over and filled with earth, a piece of the heart warming it
#   breathing_post    the Living Filter's outdoor cousin, 3 m of it
#   feeding_trough    a Shardback's plates in a Cinderwood cradle, with feed_haunch, feed_emberroot and feed_resin to go in it
# Run: blender -b --python art/amber_set.py -- <folder> [which ones], then art/bake_painted.gd
exec(compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"living_filter.py"),encoding="utf8").read().split("# ---- build ----")[0],"living_filter.py","exec"))
WHICH=sys.argv[sys.argv.index("--")+2:]; want=lambda n:not WHICH or n in WHICH
k_=min(quick,1.8); Part.wide=1.1; Part.even=False; SHEET=int(os.environ.get("SHEET","2048")); zero=lambda P,k:np.zeros(len(P))
def make(name,parts,kinds,size,far=zero):
    M=Animal(["x","-","-","-"]); sheet=Skin(size); Y=[]
    for q,k,(P,N,U,F,_) in zip(parts,kinds,lay(parts,1.)): N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T); M.add(P,N,U,F,M.one("x"),k,T=T); Y.append(far(P,k))
    sheet.save(name); M.finish(name,[["x",-1,[0,0,0]]],flags=lambda P,N,off:np.concatenate(Y),reach=.30,near=.04)
def shape(f,lo,hi,k=.004): b=Body(); b.shapes.append(Made("x",f,lo,hi,'ffffff',k)); return b
def tubes(paths,k): b=Body(); b.shapes+=[Tube(q,k) for q in paths]; return b
faceside=lambda p,n:np.abs(n).argmax(1)*2+(np.take_along_axis(n,np.abs(n).argmax(1)[:,None],1)[:,0]>0)

# ---- skins ----
def ridges(size,high): return lambda p:(lambda q:high*(np.sqrt(step(0,.6,cells(q[1]*V(1,1,.07),size,21)[1]))-.6))(lay_(p))
def wood(lo,hi,pale,size,moss=None,wear=.5):
    # Bark or stripped wood that follows whichever of the lines in OWN a spot belongs to
    def f(p,n):
        d,c,mat=lay_(p); k=c*V(1,1,.06); e,who=cells(c*V(1,1,.07),size,21)[1:]; fib=noise(k,size*.26,43); s_=noise(k,size*.68,44); lump=cloud(p,.07,40,3); gap=1-step(.01,.16,e)
        C=over(rgb(lo),rgb(hi),np.clip(.45+.18*fib+.16*s_+.34*(who-.5)+.12*lump,0,1)); C=over(C,rgb(pale),step(.15,.9,fib+.5*s_)*step(.1,.4,e)*wear); C=over(C,rgb('150c09'),gap*.75)
        if moss is not None: C=over(C,over(rgb('2a2414'),rgb('76843f'),np.clip(.45+.5*cloud(p,.02,46,3),0,1)),step(-.1,.6,cloud(p,.09,47,3)+n[:,1]*.4)*step(moss,moss*.3,p[:,1])*.75)
        return C,size*(.07*fib+.11*s_+.17*np.sqrt(step(0,.5,e))),np.clip(.80-.10*step(.3,.9,fib),.05,.95),0*d,0*d
    return f
def fiber(axis,pitch,a='b89a6c',b='ecdcb4'):
    # Mycelium cord wound round something
    def f(p,n):
        t=p@V(*axis); g=np.abs(np.sin(t/pitch*np.pi)); fz=noise(p,.0022,61); C=over(rgb('5a432c'),over(rgb(a),rgb(b),np.clip(.5+.4*fz+.3*noise(p,.02,62),0,1)),step(.05,.45,g)); return C,.0012*g+.0004*fz,.86+0*g,0*g,.08+0*g
    return f
def tin(p,n):
    lump=cloud(p,.05,51,4); grit=cloud(p,.009,52,2); hit=cells(p,.022,53)[1]; C=over(rgb('3d474b'),rgb('8e9ba0'),np.clip(.45+.30*lump+.18*grit,0,1)); rust=step(.15,.7,lump+.45*grit); C=over(C,over(rgb('4a1f0e'),rgb('b4602a'),np.clip(.45+.5*grit,0,1)),rust*.6); return C,.0008*np.sqrt(step(0,.4,hit)),np.clip(.55+.25*rust+.08*grit,.1,.95),0*lump,0*lump

# ---- Mother's Thorn ----
if want("mothers_thorn"):
    line=Path([(0,.80,0),(.004,.93,0),(-.055,1.050,0),(-.190,1.115,0),(-.350,1.085,0),(-.490,.975,0),(-.585,.815,0)],[1]*7,64); BQ=line.q[:,:2]; BL=line.u[-1]
    def blade(p):
        # Along it, from its spine toward the cutting edge, and past its ends
        best=np.full(p.shape[:-1],99.); u=np.zeros(p.shape[:-1]); s_=np.zeros(p.shape[:-1]); past=np.zeros(p.shape[:-1]); x=p[...,:2]
        for k in range(len(BQ)-1):
            ba=BQ[k+1]-BQ[k]; ln=np.linalg.norm(ba); t=ba/ln; o=x-BQ[k]; a=o@t; c=np.clip(a,0,ln); q=o-c[...,None]*t; d=(q*q).sum(-1); w=d<best; best=np.where(w,d,best); u=np.where(w,line.u[k]+c,u); s_=np.where(w,t[0]*o[...,1]-t[1]*o[...,0],s_); past=np.where(w,np.maximum(np.maximum(a-ln,0)*(k==len(BQ)-2),np.maximum(-a,0)*(k==0)),past)
        return u/BL,s_,np.where(past>0,past,-9.)
    back=lambda U:np.interp(U,[0,.12,.45,.85,1],[.024,.026,.020,.010,.001]); front=lambda U:np.interp(U,[0,.10,.24,.45,.75,.93,1],[.020,.030,.070,.076,.052,.020,.001]); fat=lambda U:np.interp(U,[0,.15,.5,1],[.022,.0185,.0115,.003])
    def slab(p,grow=0.,least=.0016):
        U,s_,past=blade(p); a,b=back(U),front(U)+grow; t=np.where(s_<0,fat(U)*np.sqrt(np.clip(1-(s_/a)**2,0,1)),fat(U)*(1-np.clip(s_/b,0,1)**1.25)+least)+grow*.4; return np.maximum(np.maximum(np.abs(p[...,2])-t,(s_-b)*.8),np.maximum(-(s_+a)*.8,past)),U,s_,b
    # The amber runs in from the edge in tongues
    reach_=lambda U:.50+.17*np.sin(U*41)*np.sin(U*17+1)+.13*np.sin(U*93+2*np.sin(U*23))+.6*step(.16,.05,U)
    def horn_(p): d,U,s_,b=slab(p); return np.maximum(d,(s_-(b-.010))*.8)
    def edge_(p): d,U,s_,b=slab(p,.0022); return np.maximum(d,(reach_(U)*b-s_)*.7)
    grip=Path([(0,-.250,0),(.004,-.12,.002),(0,0,0),(-.004,.18,.003),(.002,.36,0),(0,.47,-.002),(.003,.62,.003),(0,.80,0),(.003,.90,0)],[.020,.0165,.0165,.0175,.0170,.0165,.0180,.0200,.0200],44)
    vine=Path([(.019*np.sin(a),.52+.052*i,.019*np.cos(a)) for i,a in enumerate(np.linspace(.4,9.,8))]+[(-.020,.955,.018),(-.075,1.045,.0165)],[.003]+[.0062]*7+[.006,.002],50); vine2=Path([(-.017*np.sin(a),.60+.045*i,-.019*np.cos(a)) for i,a in enumerate(np.linspace(.2,6.,7))]+[(.018,.935,-.018),(-.030,1.030,-.018),(-.10,1.085,-.013)],[.0025]+[.005]*7+[.0045,.0016],46)
    knot=[Path([(0,-.225,0),(.018,-.262,.010),(-.004,-.292,.016),(-.016,-.270,-.006)],[.015,.014,.010,.004],14),Path([(0,-.228,0),(-.020,-.250,-.010),(-.004,-.285,-.016),(.018,-.276,.0)],[.013,.012,.009,.004],14)]
    OWN=[grip,vine,vine2]+knot; stick=tubes(OWN,.005)
    # Spines like the ones along her limbs
    B_=shape(horn_,(-.66,.74,-.05),(.09,1.20,.05),.010); SP=[(.20,.050,.0085),(.33,.062,.0090),(.47,.050,.0080),(.60,.036,.0062)]
    for U,h_,r_ in SP: k=int(np.searchsorted(line.u/BL,U)); q,t=line.q[k],line.t[k]; o=V(t[1],-t[0],0); horn(B_,"x",q+o*back(U)*.5,q+o*(back(U)+h_*.5)+t*.004,q+o*(back(U)+h_)-t*h_*.45,r_,.0012,'ffffff',.008)
    def grain(p): U,s_,_=blade(p); return U,s_,np.stack([U*BL*.05,s_,p[:,2]],1)
    def hornskin(p,n):
        U,s_,q=grain(p); fib=noise(q,.0026,71); str_=noise(q,.009,72); lump=cloud(p,.06,73,3); t=np.clip(.40+.22*str_+.16*fib+.20*lump+.45*step(.25,.95,U),0,1); C=over(rgb('6b4f38'),rgb('d9c094'),t); C=over(C,rgb('f7ecd0'),step(.55,1.,U+.1*str_)*.55); C=over(C,rgb('3a2618'),step(.15,.9,-fib-.6*str_)*.45)
        # Her bark still on the root of it, and rings where it grew
        ring=np.abs(np.sin(U*BL/.021*np.pi+1.6*lump)); C=over(C,rgb('4a3222'),step(.35,.0,ring)*.30*step(.75,.3,U)); bark=step(.26,.08,U+.07*lump+.04*str_); C=over(C,over(rgb('34231a'),rgb('a07a58'),np.clip(.45+.35*fib+.3*str_,0,1)),bark)
        near=step(.022,.0,reach_(U)*front(U)-s_)*(s_>0); C=over(C,rgb('7a3408'),near*.55); return C,.0005*fib+.0011*str_+.0009*ring*step(.8,.3,U),np.clip(.52+.25*bark-.08*str_,.1,.95),.10*near,.10+.25*step(.3,1.,U)
    def edgeskin(p,n):
        U,s_,q=grain(p); b=front(U); far=np.clip(s_/b,0,1.05); wild=cloud(q*V(6,1,1),.016,133,4); bolt=step(.10,.0,ridge(q*V(9,1,1),.030,138)); C=over(rgb('8a3a0c'),rgb('ffa02c'),np.clip(.15+.75*far+.35*wild,0,1)); C=over(C,rgb('ffe9a4'),np.maximum(step(.80,1.,far),bolt*.7)); return C,.0006*wild,.20+.06*np.abs(wild),np.clip(.10+.55*far**2+.35*bolt+.12*wild,0,1),.55+0*U
    stickskin=wood('35231a','a57c59','e6c597',.0062); cell=.0021*quick
    W1=[(-.052,.056),(.395,.545)]
    def wrap(p):
        r=np.hypot(p[...,0],p[...,2]); y=p[...,1]; out=np.full(y.shape,9.); a=np.arctan2(p[...,0],p[...,2])
        for lo,hi in W1: g=.0204+.0022*np.abs(np.sin((y/.0075+a/TAU)*np.pi)); out=np.minimum(out,np.maximum((r-g)*.7,np.abs(y-(lo+hi)/2)-(hi-lo)/2))
        return out
    def collar(p):
        r=np.hypot(p[...,0]-.002,p[...,2]); y=p[...,1]; tube_=np.maximum(np.abs(r-.0245)-.0032,np.abs(y-.842)-.046); out=tube_
        for c in (.803,.881): out=np.minimum(out,np.hypot(r-.0268,y-c)-.0050)
        return out
    C_=shape(collar,(-.05,.77,-.05),(.05,.91,.05),.002)
    for i in range(6): a=TAU*(i+.5)/6; C_.ball("x",(.002+np.sin(a)*.0278,.842,np.cos(a)*.0278),(.0048,.0048,.0048),'ffffff',.001)
    parts=[Part(stick,cell,int(9000/k_),ridges(.0062,.0011),stickskin,barkcut,1.),Part(B_,cell,int(11000/k_),lambda p:.0006*noise(grain(p)[2],.009,72),hornskin,lambda p,n:(n[:,2]>0)*1,1.5),Part(shape(edge_,(-.66,.74,-.05),(.09,1.20,.05)),cell*.9,int(8000/k_),None,edgeskin,lambda p,n:(n[:,2]>0)*1,1.3),
        Part(shape(wrap,(-.04,-.09,-.04),(.04,.57,.04),.002),cell*.8,int(5000/k_),None,fiber((0,1,0),.0075),lambda p,n:(n[:,2]>0)*1+2*(p[:,1]>.2),1.),Part(C_,cell*.8,int(3500/k_),None,tin,lambda p,n:(n[:,2]>0)*1,1.2)]
    make("mothers_thorn",parts,[WOOD,WOOD,AMBER,WOOD,IRON],SHEET)

# ---- the Heartbed ----
if want("heartbed"):
    rim=lambda a:.500+.012*np.sin(5*a+1)+.010*np.sin(11*a)+.012*np.abs(np.sin(23*a+2*np.sin(3*a)))+.010*np.sin(41*a); R_=lambda y,a:np.interp(y,[.10,.13,.17,.24,.33,.43,.55],[.06,.20,.31,.41,.475,.515,.540])*(1+.018*np.sin(3*a+.6)+.010*np.sin(7*a))
    pol=lambda p:(np.hypot(p[...,0],p[...,2]),np.arctan2(p[...,0],p[...,2]),p[...,1])
    def crown(p): r,a,y=pol(p); o=R_(y,a); solid=np.maximum((r-o)*.62,.105-y); hole=np.maximum((r-(o-.034))*.62,.165-y); return np.maximum(np.maximum(solid,-hole),(y-rim(a))*.8)
    shag=lambda p:cells((lambda r,a,y:np.stack([np.sin(a)*.62,np.cos(a)*.62,(y+.25*np.abs(np.sin(a*9))*.02)*.40],-1))(*pol(p)),.034,81)
    def tuft(p): r,a,y=pol(p); d,e,w=shag(p); return np.where(r>R_(y,a)-.014,.024*(step(0,.38,e)*(.30+.70*w)-.35),0.)
    def crownskin(p,n):
        r,a,y=pol(p); d,e,w=shag(p); fib=noise(np.stack([a*.45,y*.10,r*0],1),.010,82); fine=cloud(p,.018,83,3); inside=step(R_(y,a)-.013,R_(y,a)-.024,r); top=step(.36,.50,y); C=over(rgb('4a3a38'),rgb('ab968c'),np.clip(.42+.55*(w-.5)+.22*fine+.40*fib,0,1)); C=over(C,rgb('d8632a'),np.clip(step(.30,.08,e)*.60*step(.12,.3,y)+top*.50*step(-.1,.7,fib+w-.5)+step(.965,1.0,y/rim(a))*.85,0,1)); C=over(C,rgb('22120f'),step(.13,.0,e)*.75)
        g=np.abs(np.sin(a*62)); G=over(rgb('a33c10'),rgb('ffb14a'),np.clip(g*.85+.2*fib,0,1)); C=over(C,G,inside); return C,.0014*fib+.0012*fine,.78-.12*inside,.05*inside*g,.05+.30*inside
    def earth(p): r,a,y=pol(p); top=.432+.022*np.sin(p[...,0]*13+1)*np.sin(p[...,2]*11)+.035*np.exp(-(r/.15)**2); return np.maximum(np.maximum((r-(R_(y,a)-.026))*.62,y-top),.30-y)
    def earthskin(p,n): f1=cloud(p,.03,84,4); f2=noise(p,.006,85); moss=step(.05,.55,cloud(p,.10,86,3)+.3*f2); C=over(rgb('1c130d'),rgb('5a4230'),np.clip(.42+.4*f1+.2*f2,0,1)); C=over(C,over(rgb('2f3315'),rgb('8a9a48'),np.clip(.4+.6*f2,0,1)),moss*.75); near=np.exp(-(np.hypot(p[:,0],p[:,2])/.15)**2); return C,.004*f1+.0012*f2,.92+0*f1,.16*near*step(.2,.8,f1+.4),0*f1
    HB=[(V(0,.485,0),V(.092,.078,.086)),(V(.055,.468,.030),V(.055,.052,.050)),(V(-.045,.472,-.040),V(.052,.050,.050))]
    def gem_(p):
        d=egg(p,*HB[0])
        for h in HB[1:]: d=mix(d,egg(p,*h),.012,False)
        return d
    turn=lambda g,r,y:V(np.sin(g)*r,y,np.cos(g)*r); legs=[]
    for i in range(3):
        # Three crooked Cinderwood branches hold it up, each with a finer one laid along it
        g=TAU*i/3+.35; legs.append(Path([turn(g,.46,-.01),turn(g+.03,.435,.055),turn(g-.02,.36,.105),turn(g+.02,.375,.165),turn(g-.02,.478,.250),turn(g+.03,.535,.345),turn(g+.01,.552,.425),turn(g+.05,.575,.475)],[.040,.034,.036,.036,.032,.027,.021,.008],30)); legs.append(Path([turn(g+.13,.40,.0),turn(g+.10,.36,.07),turn(g-.09,.33,.12),turn(g+.10,.43,.205),turn(g+.13,.512,.300),turn(g-.05,.560,.385)],[.018,.017,.018,.016,.013,.004],24))
        legs.append(Path([turn(g,.36,.105),turn(g+.35,.27,.090),turn(g+.75,.25,.085),turn(g+1.3,.27,.092),turn(g+TAU/3,.36,.105)],[.028,.026,.024,.026,.028],20))
    OWN=legs; cell=.0044*quick
    ember=[Path([(.105,.440,.03),(.085,.515,.045),(.03,.560,.035),(-.045,.548,.02),(-.095,.480,.0),(-.112,.430,-.01)],[.006,.010,.011,.010,.009,.005],22),Path([(-.02,.440,.105),(-.02,.520,.080),(.0,.566,.02),(.03,.540,-.055),(.05,.440,-.095)],[.005,.009,.010,.009,.005],22)]
    a_=Part(tubes(legs,.014),cell,int(9000/k_),ridges(.0145,.0040),wood('1d1518','6f5859','b79a8c',.0145,moss=.22,wear=.35),barkcut,1.); OWN=legs
    parts=[a_,Part(shape(crown,(-.64,.07,-.64),(.64,.58,.64)),cell,int(20000/k_),tuft,crownskin,lambda p,n:np.where(np.hypot(p[:,0],p[:,2])<R_(p[:,1],0)-.020,0,1+((np.arctan2(p[:,0],p[:,2])+np.pi)/TAU*4).astype(int).clip(0,3)),1.),Part(shape(earth,(-.58,.28,-.58),(.58,.52,.58)),cell*1.2,int(3500/k_),lambda p:.010*cloud(p,.05,84,3),earthskin,lambda p,n:(n[:,1]>.4)*1,.9),Part(shape(gem_,(-.13,.38,-.13),(.13,.60,.13)),cell*.6,int(3000/k_),lambda p:.0018*cloud(p,.04,132,3),amberskin(.09,V(0,.48,0)),lambda p,n:(n[:,2]>0)*1,1.4)]
    parts[2].prune([]) if False else None
    make("heartbed",parts,[WOOD,WOOD,WOOD,AMBER],SHEET)

# ---- the Breathing Post ----
if want("breathing_post"):
    turn=lambda g,r,y:V(np.sin(g)*r,y,np.cos(g)*r); dice=np.random.default_rng(12); L_=[Path([(0,-.02,0),(.012,.35,.006),(-.018,.80,-.010),(.010,1.18,.008),(0,1.46,0)],[.112,.086,.074,.070,.066],24),Path([(0,1.98,0),(.004,2.20,0),(-.006,2.45,.004),(0,2.74,0)],[.062,.052,.048,.060],14)]
    for i in range(5): g=TAU*i/5+.3; far=dice.uniform(.36,.46); L_.append(Path([turn(g,.05,.48),turn(g+.1,.088,.30),turn(g+.05,.135,.165),turn(g-.05,.235,.080),turn(g+.06,far,-.02)],[.026,.036,.042,.034,.014],22))
    for i in range(6): g=TAU*(i+.5)/6; L_.append(Path([turn(g-.25,.035,1.34),turn(g-.12,.078,1.47),turn(g,.152,1.62),turn(g+.08,.172,1.75),turn(g+.16,.140,1.90),turn(g+.32,.062,2.03),turn(g+.5,.030,2.13)],[.020,.024,.023,.022,.023,.022,.012],26))
    for s_,h0 in ((1,.0),(-1,1.9)): L_.append(Path([turn(h0+s_*t*7.2,np.interp(t,[0,.12,.5,1],[.20,.108,.088,.082]),.02+1.40*t) for t in np.linspace(0,1,15)],np.interp(np.linspace(0,1,15),[0,.1,.9,1],[.012,.021,.015,.004]),70))
    L_+=[Path([(.03,2.10,.02),(.13,2.12,.05),(.235,2.17,.09),(.262,2.285,.10)],[.026,.024,.021,.020],14),Path([(-.03,1.10,-.02),(-.12,1.105,-.05),(-.195,1.150,-.075),(-.205,1.225,-.08)],[.022,.019,.016,.015],14)]
    CAPS=[(V(0,2.840,0),.640,.330,(.05,-.04),96,.7),(V(.264,2.330,.102),.205,.135,(.08,-.16),46,2.1),(V(-.206,1.262,-.080),.130,.088,(-.12,.20),34,4.4)]; CS=[capshape(c) for c in CAPS]; OWN=L_; HEART=[(V(0,1.735,0),V(.120,.190,.118)),(V(.035,1.86,-.02),V(.075,.095,.072)),(V(-.045,1.63,.035),V(.070,.085,.066))]
    cell=.0062*quick; bark=wood('38241a','ab805e','e8c79a',.0190,moss=.60); body=Part(tubes(L_,.016),cell,int(21000/k_),ridges(.0190,.0058),bark,barkcut,1.)
    gem=Part(shape(heart_,(-.17,1.50,-.17),(.17,2.0,.17)),cell*.7,int(4500/k_),lambda p:.0024*cloud(p,.05,132,3),amberskin(.14,V(0,1.74,0)),lambda p,n:(n[:,2]>0)*1,1.3); caps=[Part(shape(c[1].d,c[1].lo,c[1].hi),cell*(1. if j==0 else .7),int((11000,3000,2000)[j]/k_),None,capskin(j),capcut(j),(1.,1.2,1.2)[j]) for j,c in enumerate(CS)]
    def bands(p):
        out=np.full(p.shape[:-1],9.); y=p[...,1]
        for c,x,z,r0 in ((.56,.0,-.002,.112),(1.40,.002,.002,.098)): r=np.hypot(p[...,0]-x,p[...,2]-z); out=np.minimum(out,np.maximum(np.abs(r-r0)-.007,np.abs(y-c)-.030)); out=np.minimum(out,np.minimum(np.hypot(r-r0-.004,y-c-.026),np.hypot(r-r0-.004,y-c+.026))-.0095)
        return out
    I_=shape(bands,(-.15,.50,-.15),(.15,1.46,.15),.003)
    for c,r0 in ((.56,.121),(1.40,.107)):
        for i in range(8): a=TAU*(i+.5)/8; I_.ball("x",(np.sin(a)*r0,c,np.cos(a)*r0),(.010,.010,.010),'ffffff',.002)
    make("breathing_post",[body,gem]+caps+[Part(I_,cell*.55,int(5000/k_),None,tin,lambda p,n:(n[:,2]>0)*1+2*(p[:,1]>1),1.)],[WOOD,AMBER]+[CAP]*3+[IRON],SHEET,out_ if 'out_' in globals() else lambda P,k:np.zeros(len(P)) if k!=CAP else np.min([np.hypot(P[:,0]-c[0][0],P[:,2]-c[0][2])/c[1]+9*(np.abs(P[:,1]-c[0][1]+c[2]*.6)>c[2]*1.3) for c in CAPS],0).clip(0,1))

# ---- the Feeding Trough ----
if want("feeding_trough"):
    dice=np.random.default_rng(8); PL=[]
    def plate(at,across,up,hx,hy,th=.017):
        x=unit(V(*across)); z=unit(np.cross(x,V(*up))); y=np.cross(z,x); PL.append((V(*at),np.stack([x,y,z],1),hx,hy,th,dice.uniform(0,6,6)))
    for s_ in (1,-1):
        for i in range(4): plate((-.555+.37*i+dice.uniform(-.01,.01),.395+dice.uniform(-.012,.012),s_*(.176+.004*(i%2))),(1,dice.uniform(-.07,.07),s_*.105),(0,.88,s_*.47),.225,.192+dice.uniform(-.012,.012),.0125)
    for i in range(3): plate((-.44+.44*i,.232,0),(1,.07,0),(0,0,1),.255,.105,.0125)
    for s_ in (1,-1): plate((s_*.722,.385,0),(0,0,1),(s_*.10,1,0),.225,.180,.0125)
    def one_(P_,p):
        at,B,hx,hy,th,j=P_; q=(p-at)@B; x,y,z=q[...,0],q[...,1],q[...,2]; z=z+.16*x*x; saw=lambda t:np.abs((t%1.)-.5)*4-1; wx=hx*(1+.045*saw(y*4.1+j[0])+.030*saw(y*11.3+j[1])); wy=hy*(1+.050*saw(x*3.7+j[2])+.040*saw(x*9.1+j[3])-.13*np.clip(np.abs(x)/hx,0,1.2)**4); return np.maximum(np.maximum(np.abs(x)-wx,np.abs(y)-wy)*.85,np.abs(z)-th)
    S=Body()
    for P_ in PL: r=np.abs(P_[1])@V(P_[2]*1.12,P_[3]*1.12,.05)+.01; S.shapes.append(Made("x",(lambda P_:lambda p:one_(P_,p))(P_),P_[0]-r,P_[0]+r,'ffffff',.004))
    crack=lambda p:ridge(p,.11,91)
    def which(p):
        d=np.stack([one_(P_,p) for P_ in PL]); i=d.argmin(0); q=np.stack([(p-P_[0])@P_[1] for P_ in PL])[i,np.arange(len(p))]; h=np.array([[P_[2],P_[3]] for P_ in PL])[i]; return i,q,np.maximum(np.abs(q[:,0])/h[:,0],np.abs(q[:,1])/h[:,1])
    # Split along the grain, in broad flat flakes
    def slate_(p): i,q,far=which(p); c=cells(q*V(1,.6,.2)+i[:,None]*1.7,.075,96); return .0032*(c[2]-.5)*step(0,.06,c[1])+.0012*cloud(p,.03,90,3)-.0026*step(.05,.0,crack(p+i[:,None]*.9))
    def slateskin(p,n):
        l=cloud(p,.07,90,4); f=noise(p*V(1,.35,1),.010,92); g=noise(p,.004,93); i,q,far=which(p); tone=(i*.618)%1.; c=step(.045,.0,crack(p+i[:,None]*.9)); flake=cells(q*V(1,.6,.2)+i[:,None]*1.7,.075,96)[2]; C=over(rgb('30353d'),rgb('8b9097'),np.clip(.36+.24*l+.14*f+.10*g+.34*(tone-.5)+.26*(flake-.5),0,1)); C=over(C,rgb('78656b'),step(.4,.9,tone)*.40); C=over(C,rgb('b9b6ae'),step(.90,1.02,far+.05*l)*.50); C=over(C,over(rgb('6d5418'),rgb('c79f3c'),np.clip(.5+.5*g,0,1)),step(.28,.75,cloud(p,.045,95,3)+.9*c-.25)*.72); C=over(C,rgb('12100f'),c*.6); return C,.0012*f+.0006*g,np.clip(.74-.12*l,.3,.95),0*l,0*l
    X=[]
    for x in (-.50,.50):
        for s_ in (1,-1): e=x+.030*s_; X.append(Path([(e,-.02,s_*.285),(e+.006,.10,s_*.120),(e-.004,.185,0),(e+.005,.36,-s_*.165),(e,.55,-s_*.315),(e+.006,.635,-s_*.375)],[.036,.034,.034,.031,.028,.020],22))
    X.append(Path([(-.66,.160,0),(-.2,.168,.006),(.2,.160,-.006),(.66,.166,0)],[.026,.032,.032,.026],18))
    for s_ in (1,-1): X.append(Path([(-.80,.575,s_*.292),(-.3,.585,s_*.300),(.3,.577,s_*.292),(.80,.585,s_*.300)],[.021,.026,.026,.021],20))
    OWN=X; cell=.0050*quick; log_=Part(tubes(X,.004),cell,int(10000/k_),ridges(.0150,.0042),wood('1d1518','735b5b','bb9d8e',.0150,wear=.35),barkcut,1.)
    TIE=[(V(x,.183,0),V(1,0,0),.058) for x in (-.50,.50)]+[(V(x+.03*s_,.575,-s_*.330),V(0,.86,-s_*.5),.044) for x in (-.50,.50) for s_ in (1,-1)]
    def cords(p):
        out=np.full(p.shape[:-1],9.)
        for c,ax,r0 in TIE: ax=unit(ax); q=p-c; t=q@ax; r=norm(q-t[...,None]*ax); out=np.minimum(out,np.maximum((r-r0-.004*np.abs(np.sin(t/.012*np.pi)))*.7,np.abs(t)-(.045 if r0>.05 else .030)))
        return out
    tie=Part(shape(cords,(-.62,.09,-.42),(.62,.67,.42),.002),cell*.9,int(4500/k_),None,lambda p,n:fiber((1,.5,0),.012)(p,n),lambda p,n:(n[:,2]>0)*1+2*(p[:,1]>.4),.9)
    make("feeding_trough",[log_,Part(S,cell,int(15000/k_),slate_,slateskin,lambda p,n:which(p)[0]*6+faceside(p,n),1.),tie],[WOOD]*3,SHEET)
if want("feed_haunch"):
    H=Body(); H.ball("x",(0,.052,0),(.078,.052,.056),'ffffff',.02); H.ball("x",(.052,.052,.004),(.050,.040,.042),'ffffff',.03); bone=Body(); bone.cone("x",(-.05,.052,0),(-.150,.060,.006),.014,.012,'ffffff',.004); bone.ball("x",(-.158,.069,.010),(.017,.015,.015),'ffffff',.008); bone.ball("x",(-.158,.050,.004),(.016,.014,.014),'ffffff',.008)
    def meat(p,n): l=cloud(p,.05,96,3); f=noise(p*V(.3,1,1),.007,97); fat_=step(.25,.7,cloud(p,.035,98,3)+.5*step(-.02,-.07,p[:,0])); C=over(rgb('5e1a18'),rgb('b8483c'),np.clip(.45+.3*l+.3*f,0,1)); C=over(C,rgb('e9cdae'),fat_*.75); return C,.0010*f+.001*l,.42+.1*l,0*l,.2+0*l
    make("feed_haunch",[Part(H,.0028*quick,2600,None,meat,lambda p,n:(n[:,1]>0)*1,1.),Part(bone,.0024*quick,900,None,lambda p,n:(over(rgb('b9a27e'),rgb('f3e6c8'),np.clip(.6+.4*noise(p,.01,99),0,1)),0*p[:,0],.55+0*p[:,0],0*p[:,0],.1+0*p[:,0]),lambda p,n:(n[:,1]>0)*1,.8)],[WOOD,WOOD],512)
if want("feed_emberroot"):
    dice=np.random.default_rng(3); X=[]
    for i in range(6): g=TAU*i/6+.3; d=V(np.sin(g),0,np.cos(g)); y=.030+.022*(i%3); X.append(Path([d*.02+V(0,y,0),d*.055+V(0,y+.028,0),d*.105+V(.004,y+.022,.01),d*.150+V(0,y+.006,0)],[.020,.026,.018,.004],14))
    OWN=X
    def root(p,n): C,h,r,g,t=wood('4d1512','a8402c','e88a4a',.0080)(p,n); far=step(.075,.145,np.hypot(p[:,0],p[:,2])); C=over(C,rgb('ffa04a'),far*.8); return C,h,r,.40*far,.25*far
    make("feed_emberroot",[Part(tubes(X,.004),.0026*quick,3600,ridges(.0080,.0016),root,barkcut,1.)],[WOOD],512)
if want("feed_resin"):
    G=Body(); dice=np.random.default_rng(5)
    for i in range(7): g=2.4*i; r_=.028*np.sqrt(i)*1.25; s_=dice.uniform(.026,.040); G.ball("x",(np.sin(g)*r_,s_*.75,np.cos(g)*r_),(s_*1.15,s_,s_),'ffffff',.006)
    def gum(p,n): C,h,r,g,t=amberskin(.05,V(0,.03,0))(p,n); return C,h,r,g*.35,t
    make("feed_resin",[Part(G,.0026*quick,3000,None,gum,lambda p,n:(n[:,1]>.3)*1,1.)],[AMBER],512)
