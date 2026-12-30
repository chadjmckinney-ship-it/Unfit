import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Sicklefin, from the concept of 2026-12-27: a hunter that lies under loose sand with nothing showing but a sail of
# turquoise glass, crusted at the sand line like the real fins that grow out of the ironstone.
# Measured off the three-view sheet: 4.5 m from snout to tail, 1.7 m to the tip of its sail. z is 0 at the shoulder.
# Run: blender -b --python art/sicklefin.py -- <folder>, then art/bake_painted.gd
BIG=float(os.environ.get("BIG","1")); HIDE='7e3f33'; rgb=col; SOFT=lambda p:np.abs(p[...,0]); quick=float(os.environ.get("QUICK","1")); CELL=.0085*quick

# ---- the long body: its outline from the side, how wide it is and how square ----
#      z      top   bottom widest half  upper lower
KEYS=[(-1.462,.692,.676,.684,.030,2.0,2.0),(-1.440,.716,.650,.682,.090,2.0,2.0),(-1.400,.744,.628,.676,.150,2.1,2.0),(-1.340,.780,.602,.670,.208,2.2,2.1),(-1.250,.818,.570,.663,.262,2.3,2.2),(-1.140,.855,.537,.656,.306,2.3,2.3),(-1.040,.888,.507,.652,.336,2.3,2.4),(-.940,.914,.477,.648,.357,2.3,2.4),
 (-.830,.932,.447,.642,.374,2.2,2.4),(-.730,.946,.414,.632,.384,2.2,2.3),(-.630,.954,.376,.615,.386,2.1,2.2),(-.520,.958,.335,.590,.380,2.1,2.1),(-.400,.956,.285,.560,.374,2.0,2.1),(-.200,.930,.188,.510,.374,2.0,2.0),(.0,.888,.112,.462,.380,2.0,2.0),(.200,.850,.082,.425,.382,2.0,2.1),
 (.400,.812,.056,.392,.376,2.0,2.2),(.600,.732,.044,.355,.364,2.0,2.3),(.820,.627,.043,.306,.344,2.0,2.4),(1.020,.530,.043,.260,.318,2.0,2.4),(1.230,.443,.043,.215,.284,2.0,2.4),(1.430,.376,.043,.190,.246,2.0,2.4),(1.640,.352,.043,.186,.208,2.0,2.3),(1.850,.364,.052,.200,.172,2.0,2.2),
 (2.050,.386,.090,.235,.142,2.0,2.1),(2.260,.408,.156,.280,.114,2.0,2.0),(2.460,.404,.214,.308,.090,2.0,2.0),(2.670,.374,.238,.306,.066,2.0,2.0),(2.880,.309,.231,.270,.040,2.0,2.0),(2.980,.258,.212,.235,.024,2.0,2.0),(3.045,.206,.190,.198,.009,2.0,2.0)]
_k=np.array(KEYS); Z=np.linspace(-1.475,3.06,1815); _raw=np.stack([np.interp(Z,_k[:,0],_k[:,i]) for i in range(1,7)],1); _ker=np.exp(-(np.arange(-40,41)/15.)**2); _ker/=_ker.sum(); _sm=np.stack([np.convolve(np.pad(c,40,mode='edge'),_ker,'valid') for c in _raw.T],1); _w=step(-1.42,-1.26,Z)[:,None]; TABLE=_raw*(1-_w)+_sm*_w
def section(z): return [np.interp(z,Z,TABLE[:,i]) for i in range(6)]
def flatz(p): return p[0,0,:,2] if p.ndim==4 else p[...,2]
def ring(x,y,z):
    top,bot,mid,half,nu,nd=section(z); up=y>mid; hy=np.where(up,top-mid,mid-bot)+1e-4; n=np.where(up,nu,nd); u,v=np.abs(x)/half+1e-6,np.abs(y-mid)/hy+1e-6; return (u**n+v**n)**(1/n),u,v,n,half,hy
def trunk(p):
    z=flatz(p); f,u,v,n,hx,hy=ring(p[...,0],p[...,1],z); g=ring(p[...,0],p[...,1],z+.012)[0]-ring(p[...,0],p[...,1],z-.012)[0]; k=f**(1-n); s=np.sqrt((u**(n-1)*k/hx)**2+(v**(n-1)*k/hy)**2+(g/.024)**2); return np.maximum((f-1)/s,np.maximum(-1.466-z,z-3.05))
# The line its lips meet along, and how far it runs back
def lipline(z): return np.interp(z,[-1.46,-1.40,-1.30,-1.20,-1.04,-.92,-.86,-.78,-.68,-.58],[.683,.677,.668,.660,.650,.648,.640,.606,.550,.470])
CORNER=-.875

# ---- joints ----
HEAD,JAW=V(0,.70,-.64),V(0,.605,-.700); SH,EL,WR,KN=(.315,.560,-.015),(.558,.325,.125),(.522,.128,-.175),(.480,.070,-.425)
CHAIN=[("body",.95,.50),("chest",.50,-.36),("neck",-.36,-.64),("head",-.64,-1.5),("tail1",.95,1.35),("tail2",1.35,1.75),("tail3",1.75,2.15),("tail4",2.15,2.55),("tail5",2.55,3.1)]
mid=lambda z:float(np.interp(z,Z,(TABLE[:,0]+TABLE[:,1])/2))
bones=[["body",-1,[0,mid(.72),.72]],["chest",0,[0,mid(.50),.50]],["neck",1,[0,.62,-.36]],["head",2,HEAD.tolist()],["jaw",3,JAW.tolist()],["tail1",0,[0,mid(.95),.95]],["tail2",5,[0,mid(1.35),1.35]],["tail3",6,[0,mid(1.75),1.75]],["tail4",7,[0,mid(2.15),2.15]],["tail5",8,[0,mid(2.55),2.55]],["fin",1,[0,.92,.02]],["fint",10,[0,1.36,.22]]]
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones); bones+=[["f%s1"%s,1,f(SH)],["f%s2"%s,n,f(EL)],["f%s3"%s,n+1,f(WR)],["f%s4"%s,n+2,f(KN)]]
names=[b[0] for b in bones]
EYE=(V(.262,.822,-.880),.0560,unit(V(.70,.10,-.70)))

# ---- the animal ----
B=Body(); LO,HI=V(-.46,-.02,-1.50),V(.46,1.02,3.10); B.shapes.append(Made("body",trunk,LO,HI,HIDE,.05))
# A low ridge of flesh the sail grows out of
B.cone("chest",(0,.880,-.40),(0,.822,.05),.050,.066,HIDE,.08); B.cone("chest",(0,.822,.05),(0,.722,.42),.066,.030,HIDE,.08)
lobe(B,"head",(.165,.822,-1.040),(.205,.862,-.660),.110,.42,HIDE,.05,(.50,1,0),True)
# Heavy brows hooding the eyes, a cheek under each, and the jaw's great muscles behind
def brow(m,a,b,c,r0,r1,k): horn(B,"head",tuple(V(*a)*V(m,1,1)),tuple(V(*b)*V(m,1,1)),tuple(V(*c)*V(m,1,1)),r0,r1,HIDE,k)
for m in (1,-1):
    brow(m,(.206,.788,-1.085),(.338,.950,-.915),(.316,.830,-.610),.044,.022,.032)
    brow(m,(.262,.772,-.960),(.330,.752,-.860),(.322,.790,-.760),.022,.020,.030)
    c,e,g=EYE; B.shapes.append(Shape('ball',"head",HIDE,.040,(c-g*.012)*V(m,1,1),r=V(e,e,e)*1.14))
lobe(B,"head",(.318,.700,-.840),(.352,.640,-.560),.070,.75,HIDE,.07,(1,0,0),True)
lobe(B,"jaw",(.262,.560,-1.060),(.322,.520,-.720),.062,.75,HIDE,.06,(1,-.4,0),True)
# A hollow running forward from each eye under the brow, so it can see where it is going
for m in (1,-1): B.shapes.append(Shape('cone',"head",HIDE,.045,V(.318*m,.806,-.955),V(.268*m,.786,-1.120),.034,.016,cut=True))
# Rims of the lips, a little proud
def lip(p):
    z=p[...,2]; top,bot,mid_,half,nu,nd=section(z); y=lipline(z); t=trunk(p); return np.hypot(t+.004,np.maximum(np.abs(np.abs(p[...,1]-y)-.021)-.004,0))-.0115+.03*step(-.93,-.84,z)
B.shapes.append(Made("head",lip,V(-.40,.58,-1.50),V(.40,.74,-.84),HIDE,.016))
# Mouth: a slot right through, opening into a hollow behind the gums
def slot(p):
    z=p[...,2]; y=p[...,1]-lipline(z); a=np.maximum(np.abs(y)-(.0125+.0050*np.exp(-((z+1.16)/.13)**2))*step(CORNER+.01,CORNER-.07,z)-.0005,z-CORNER); t=trunk(p); deep=np.maximum(np.maximum(t+.052,np.abs(y)-.062*step(.045,.115,-t)*step(-.60,-.74,z)-.010),z+.62); return np.minimum(a,deep)
B.shapes.append(Made("jaw",slot,V(-.42,.44,-1.50),V(.42,.80,-.58),'5a2320',.006,True))
def tongue(p): q=(p-V(0,0,0)); z=p[...,2]; y=lipline(z)-.042+np.interp(z,[-1.40,-1.16,-1.02],[-.004,-.002,.026])+.012*(np.cos(p[...,0]*16)-1); w=np.interp(z,[-1.39,-1.33,-1.12,-.80,-.66],[.020,.085,.115,.115,.09]); return (np.sqrt((p[...,0]/w)**2+((p[...,1]-y)/.042)**2+np.maximum((-1.355-z)/.025,0)**2)-1)*.036
B.shapes.append(Made("jaw",tongue,V(-.15,.48,-1.41),V(.15,.74,-.66),'b0605a',.010))
# A long groove from the corner of the mouth down the throat
def groove(p): z=p[...,2]; y=lipline(z); return np.maximum(np.maximum(np.abs(p[...,1]-y)-.004,np.abs(trunk(p))-.012*step(-.56,-.70,z)*step(-.93,-.85,z)-.0005),0)-.0012
B.shapes.append(Made("head",groove,V(-.46,.42,-.94),V(.46,.68,-.54),HIDE,.020,True))
# Nostrils: slanted slits
for m in (1,-1):
    a,b=V(.088*m,.768,-1.300),V(.112*m,.806,-1.212); B.shapes.append(Shape('cone',"head",HIDE,.026,a+V(.014*m,.008,.006),b+V(.014*m,.006,-.006),.016,.015)); B.shapes.append(Shape('cone',"head",HIDE,.010,a+V(.003*m,.022,.004),b+V(0,.020,-.012),.0072,.0060,cut=True))
FORE=np.sign(-unit(np.cross(V(0,1,0),EYE[2]))[2])
def opening(m):
    # The slot between its lids, with a shut lid behind for when the game hides the ball
    c,ball,g=EYE; c=c*V(m,1,1); g=g*V(m,1,1); a=unit(np.cross(V(0,1,0),g))*m; b=np.cross(g,unit(np.cross(V(0,1,0),g)))
    def f(p): q=p-c; u,v,w=q@a,q@b,q@g; v=v+.16*u; return np.maximum(np.maximum((np.hypot(u/(ball*np.where(u*FORE>0,.70,.92)),v/(ball*np.where(v>0,.40,.62)))-1)*ball*.6,ball*.10-w),ball*.90-np.linalg.norm(q,axis=-1))
    return f
for m in (1,-1): c=EYE[0]*V(m,1,1); B.shapes.append(Made("head",opening(m),c-.09,c+.09,HIDE,.006,True))
# Arms: a shoulder like a ham, a bent elbow behind it, and a forearm as thick as the upper arm. Big meat mitts
B.ball("f*1",(.330,.545,-.012),(.182,.190,.222),HIDE,.036,True)
B.cone("f*1",(.360,.550,.000),(.545,.350,.105),.164,.146,HIDE,.05,True)
lobe(B,"f*1",(.400,.660,.000),(.600,.430,.120),.092,.8,HIDE,.05,(1,.6,0),True)
lobe(B,"f*1",(.380,.520,.120),(.545,.330,.170),.092,.85,HIDE,.05,(0,0,1),True)
B.ball("f*2",(.562,.330,.112),(.134,.132,.126),HIDE,.04,True)
B.cone("f*2",(.560,.320,.095),(.530,.158,-.140),.146,.128,HIDE,.04,True)
lobe(B,"f*2",(.612,.345,.060),(.572,.170,-.150),.084,.85,HIDE,.05,(1,.4,0),True)
lobe(B,"f*2",(.500,.330,.040),(.490,.170,-.120),.080,.85,HIDE,.05,(-1,.2,0),True)
B.shapes.append(Shape("cone","f*1".replace("*","r"),HIDE,.030,V(.40,.425,-.115),V(.60,.450,-.035),.016,.016,cut=True)); B.shapes.append(Shape("cone","fl1",HIDE,.030,V(-.40,.425,-.115),V(-.60,.450,-.035),.016,.016,cut=True))
B.ball("f*3",(.520,.105,-.165),(.140,.108,.110),HIDE,.05,True)
B.cone("f*3",(.518,.110,-.190),(.486,.082,-.370),.120,.090,HIDE,.05,True)
B.ball("f*3",(.492,.078,-.335),(.150,.082,.120),HIDE,.05,True)
#      knuckle x z, tip x z, thickness
TOES=[(.395,-.425,.366,-.530,.054),(.484,-.460,.468,-.580,.060),(.570,-.425,.572,-.532,.055)]
for x0,z0,x1,z1,r in TOES:
    a,b=V(x0,.082,z0),V(x1,.062,z1); B.cone("f*3",(x0*.6+.2,.095,z0+.13),tuple(a),r*1.02,r*1.02,HIDE,.020,True); B.ball("f*4",tuple(a+V(0,.012,0)),(r*1.08,r*1.05,r*1.10),HIDE,.018,True); B.cone("f*4",tuple(a),tuple(b),r,r*.92,HIDE,.014,True)
    B.ball("f*4",tuple(b+V(0,.022,-.022)),(r*.74,r*.66,r*.62),HIDE,.016,True)          # skin rolled up round the claw
B.shapes.append(Made("f*3".replace("*","r"),lambda p:p[...,1]-.004,V(.18,-.12,-.75),V(.80,.02,.16),HIDE,.006,True)); B.shapes.append(Made("fl3",lambda p:p[...,1]-.004,V(-.80,-.12,-.75),V(-.18,.02,.16),HIDE,.006,True))
ARMS={n:[q for q in B.shapes if q.bone==n and not q.cut] for n in names if n[0]=="f" and n[1] in "lr"}

# ---- what belongs to what ----
def belongs(p):
    # How much of each spot goes with each bone: trunk shared out along the spine, the jaw below the lip line, arms by how near they are
    def f(p):
        W=np.zeros((len(p),len(names))); z=p[:,2]; by=(np.abs(p[:,0])>.10)&(z>-.82)&(z<.48); near={n:np.full(len(p),9.) for n in ARMS}; pb=p[by]
        for n,s in ARMS.items():
            if len(pb): near[n][by]=np.min([q.d(pb) for q in s],0)
        t=trunk(p)-.010; d=np.stack([t]+list(near.values()),1); w=np.exp(-(d-d.min(1,keepdims=True))/.030); w/=w.sum(1,keepdims=True)
        for i,n in enumerate(near): W[:,names.index(n)]=w[:,i+1]
        soft=.13; ends={"body":(.50,.95),"chest":(-.36,.50),"neck":(-.64,-.36),"head":(-9,-.64),"tail1":(.95,1.35),"tail2":(1.35,1.75),"tail3":(1.75,2.15),"tail4":(2.15,2.55),"tail5":(2.55,9)}
        for n,(a,b) in ends.items(): W[:,names.index(n)]=w[:,0]*step(a-soft,a+soft,z)*(1-step(b-soft,b+soft,z))
        y=p[:,1]-lipline(z); wide=.010+.085*step(-.93,-.74,z); j=step(wide,-wide,y)*step(-.60,-.80,z); h=W[:,names.index("head")]+W[:,names.index("neck")]; k=np.minimum(1,j)*h; W[:,names.index("jaw")]=k; W[:,names.index("head")]*=1-j; W[:,names.index("neck")]*=1-j; tg=step(.014,.004,tongue(p))*step(-.62,-.74,z); W*=(1-tg)[:,None]; W[:,names.index("jaw")]+=tg; return W
    return spread(f,p)
def pick(W,*a): return W[:,[i for i,n in enumerate(names) if n in a or (n[0]=="f" and n[1] in "lr" and n[0]+"*"+n[2:] in a)]].sum(1)
def eyeward(p):
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1)-EYE[0]; g=EYE[2]; a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a); u,v=q@a,q@b; v=v+.16*u; return np.linalg.norm(q,axis=1)/EYE[1],np.hypot(u/(EYE[1]*np.where(u*FORE>0,.70,.92)),v/(EYE[1]*np.where(v>0,.40,.62))),q@g,u/EYE[1],v/EYE[1]
def inmouth(p): z=p[:,2]; t=trunk(p); return step(-.014,-.026,t)*step(-.56,-.62,z)*step(.105,.085,np.abs(p[:,1]-lipline(z)))
def armline(p):
    # Along the arm from shoulder to toe, 0 to 4
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1); L=[V(*a) for a in (SH,EL,WR,KN,(.468,.04,-.60))]; best=np.full(len(p),9.); s=np.zeros(len(p))
    for i in range(4): ba=L[i+1]-L[i]; t=np.clip((q-L[i])@ba/(ba@ba),0,1); d=np.linalg.norm(q-L[i]-t[:,None]*ba,axis=1); w=d<best; best=np.where(w,d,best); s=np.where(w,i+t,s)
    return s
def folds(p):
    # Loose hide: rings where the arms bend, slack under the throat, a crease where each shoulder leaves the body. Smooth everywhere else
    W=belongs(p); arm=pick(W,"f*1","f*2","f*3","f*4"); hand=pick(W,"f*3","f*4"); s=armline(p); w=noise(p,.13,11); w2=noise(p,.05,12); x,y,z=SOFT(p),p[:,1],p[:,2]; top,bot,mid_,half,_,_=section(z); t=(y-bot)/(top-bot)
    rings=lambda c,wide,per:np.exp(-((s-c)/wide)**2)*(np.abs(np.sin(s*per+2.2*w+.6*w2))-.55); h=arm*(.0105*rings(.98,.20,19.)+.0080*rings(1.92,.17,21.)+.0060*rings(2.95,.14,24.))
    skirt=np.exp(-((arm-.5)/.22)**2)*step(.50,.62,y+.4*np.abs(z))*0; h-=.0150*(1-arm)*np.exp(-((z+.585+.05*w+.10*(t-.2))/.030)**2)*step(.40,.22,t); h-=.0100*np.exp(-((arm-.5)/.18)**2)*step(.14,.22,x); h+=.0050*np.exp(-((arm-.16)/.12)**2)*step(.14,.22,x)*step(.35,.5,y)*np.sin(18*np.hypot(z+.01,y-.55)*6.+2.*w)
    top,bot,mid_,half,_,_=section(z); t=(y-bot)/(top-bot); under=(1-arm)*step(.42,.15,t)
    h+=under*.0055*step(-.98,-.80,z)*step(.30,-.10,z)*(np.abs(np.sin(z*34+2.6*w+2.*x+y*5))-.55)
    side=(1-arm)*step(-.60,-.45,z)*step(.55,.25,z)*np.exp(-((t-.42)/.22)**2); h+=.0040*side*(np.abs(np.sin(z*30-y*16+3.*w))-.55)
    back=(1-arm)*step(.55,.85,t)*step(.35,.6,z); h+=.0016*back*(np.abs(np.sin(z*62+5.*w+1.5*w2-x*9))-.6)
    far,lid,out,_,ev=eyeward(p); h+=.0040*np.cos((far-1.33)*13.)*step(2.1,1.45,far)*step(1.02,1.18,far)*(out>-.03)*(ev<.3)
    return (h+.0050*cloud(p,.26,14,2)*(1-hand*.5))*step(.99,1.12,far)*(1-inmouth(p))+.0022*inmouth(p)*(np.abs(np.sin(z*60+3*w))-.5)*(y>lipline(z))

# ---- colour ----
def polyline(q,K):
    best=np.full(len(q),9.); s=np.zeros(len(q)); K=np.array(K,float); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(K,axis=0),axis=1))])
    for i in range(len(K)-1): a,b=K[i],K[i+1]; ba=b-a; t=np.clip(((q-a)@ba)/(ba@ba),0,1); d=np.linalg.norm(q-a-t[:,None]*ba,axis=1); w=d<best; best=np.where(w,d,best); s=np.where(w,L[i]+t*(L[i+1]-L[i]),s)
    return best,s,L[-1]
def smooth(q,k):
    q=np.array(q,float); q=np.concatenate([[2*q[0]-q[1]],q,[2*q[-1]-q[-2]]]); out=[]
    for i in range(1,len(q)-2):
        for t in np.arange(k)/k: a,b,c,d=q[i-1:i+3]; out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(out+[q[-2]])
_h=lambda x,y:((360+x/3-710)*.004294,(637-380-y/3)*.004294); _t=lambda x,y:((680+x/2.5-710)*.004294,(637-430-y/2.5)*.004294)
LINES=[(smooth([_h(490,258),_h(545,243),_h(600,235),_h(680,262),_h(740,310),_h(800,340),_h(860,330),_h(920,290),_h(1000,256),_h(1080,248),_h(1160,262),_h(1240,292),_h(1340,345),_h(1440,430),_t(430,250),_t(500,295),_t(580,315),_t(700,318),_t(790,340),_t(870,375),_t(960,408),_t(1060,412),_t(1150,395),_t(1240,365)],5),.0056),
 (smooth([_h(740,290),_h(790,316),_h(830,319),_h(878,306)],4),.0036),(smooth([_h(1205,285),_h(1290,308),_h(1370,352),_h(1445,418),_t(425,240)],4),.0040),(smooth([_t(262,150),_t(300,156),_t(350,182),_t(400,222)],4),.0042),(smooth([_t(1035,351),_t(1100,349),_t(1160,340),_t(1225,320)],4),.0036)]
def hide(p,n):
    W=belongs(p); x,y,z=SOFT(p),p[:,1],p[:,2]; top,bot,mid_,half,_,_=section(z); t=(y-bot)/(top-bot+1e-6); arm=pick(W,"f*1","f*2","f*3","f*4"); hand=pick(W,"f*3","f*4"); s=armline(p); mouth=inmouth(p); jaw=pick(W,"jaw")
    # Grain drawn out along the body, and round the arms
    warp=.030*np.stack([noise(p,.11,21),noise(p,.11,22),noise(p,.11,23)],1); g=(p+warp)*V(1,1,.34); lump=cloud(p,.17,24,3); patch=cloud(p,.42,25,3); fine=cloud(g,.022,26,3); streak=cloud(g,.050,27,3); grit=cloud(p,.0085,28,2)
    # Rust red, dark along the spine, broken by paler scrawls like cracked varnish
    speck=cloud(p*V(1,1,.7),.045,29,3); C=over(rgb('64362b'),rgb('a4604c'),np.clip(.47+.18*lump+.20*streak+.24*fine+.12*speck+.10*grit,0,1)); dark=np.clip(step(.60,1.02,t+.08*lump)*(1-arm),0,1); C=over(C,over(rgb('4e2d2a'),rgb('80514a'),np.clip(.5+.3*streak+.4*fine+.1*speck,0,1)),dark*.70)
    scr=ridge(g*V(1,1,1.4),.030,31); scrawl=step(.085,.012,scr)*step(.02,.34,cloud(p,.036,32,3)); C=over(C,rgb('cb8055'),scrawl*.46); scr2=ridge(p+warp*.5,.047,34); C=over(C,rgb('4a251d'),step(.09,.015,scr2)*step(.0,.5,cloud(p,.09,39,3))*.20); fl=cells(p*V(1,1,.7),.022,33); fleck=step(.24,.10,fl[0]+.07*grit)*step(.62,.68,fl[2]); C=over(C,rgb('dc9763'),fleck*.45*(1-.4*dark))
    # Pale below, with a band of orange where they meet
    edge=np.interp(z,[-1.45,-1.05,-.86,-.72,-.52,-.25,.10,.30,.60,.90,1.20,1.50,1.80,2.10,2.45,3.0],[.52,.42,.40,.36,.30,.33,.37,.42,.36,.33,.32,.33,.33,.34,.30,.24]); rag=.050*lump+.030*streak+.030*patch
    under=np.where(z<-.90,step(.004,-.012,y-lipline(z)+.030*np.clip(rag*3-.05,-1,1)*step(-1.2,-1.0,z)*0),step(edge+.085,edge-.085,t+rag)); under=np.where((z>=-.90)&(z<-.74),np.maximum(under,step(.004,-.02,y-lipline(z))*step(-.74,-.84,z)),under); ember=np.exp(-((t+rag-edge-.075)/.070)**2)*step(-.90,-.70,z)
    # The arms are pale on the side that faces the body, and paler toward the toes
    inner=arm*step(.10,-.55,n[:,0]*np.sign(p[:,0])+.25*lump)*step(2.6,1.4,s)+arm*step(-.45,-.85,n[:,1]+.2*lump)*.8; under=np.clip(under*(1-arm)+np.clip(inner,0,1)*.85,0,1); ember=np.clip(ember*(1-arm)+arm*np.exp(-((inner-.5)/.3)**2)*.6,0,1)
    C=over(C,over(rgb('9c5a36'),rgb('d08a5a'),np.clip(.5+.35*streak+.3*fine,0,1)),ember*.85); cream=over(rgb('a47c56'),rgb('e8c9a0'),np.clip(.74+.08*lump+.06*streak+.12*fine+.05*patch,0,1)); C=over(C,cream,under*.96)
    C=over(C,over(rgb('ab7259'),rgb('dbac90'),np.clip(.5+.4*lump+.2*fine,0,1)),np.clip(hand*step(2.0,3.4,s)*.62,0,1)*(1-under*.5))
    spots=cells(p,.021,35); sp=step(.17,.08,spots[0]+.05*grit)*step(.80,.84,spots[2])*under; C=over(C,rgb('a8653f'),sp*.65); stain=under*step(.25,.8,cloud(p*V(1,1,.6),.10,36,3)); C=over(C,rgb('c08a60'),stain*.16)
    # Fine cracks in the pale skin, dirt in every fold
    dry=ridge(p*V(1,1.5,.8)+warp,.062,37); crack=step(.030,.006,dry)*step(-.25,.35,cloud(p,.20,38,2)); C=over(C,rgb('6e4a33'),crack*under*.55); w=noise(p,.13,11); w2=noise(p,.05,12)
    fold=lambda c,wide,per:np.exp(-((s-c)/wide)**2)*step(.30,.04,np.abs(np.sin(s*per+2.2*w+.6*w2))); deep=arm*(fold(.98,.24,19.)+.8*fold(1.92,.18,21.)+.7*fold(2.95,.14,24.)); pit=np.exp(-((arm-.5)/.17)**2)*step(.14,.22,x); C=over(C,rgb('3f1d18'),np.clip(deep*.50+pit*.58,0,.8))
    slack=(1-arm)*step(.42,.15,t)*step(-.98,-.80,z)*step(.30,-.10,z)*step(.22,.03,np.abs(np.sin(z*34+2.6*w+2.*x+y*5))); C=over(C,rgb('7a5239'),slack*.34)
    # Ivory lines down its flanks
    q=np.stack([z+.006*noise(p,.05,41),y+.006*noise(p,.05,42)],1); line=np.zeros(len(p)); side=step(.10,.20,x)*(1-step(.25,.6,arm))
    for K,wide in LINES: d,u,L=polyline(q,K); wide=np.maximum(wide*np.clip(np.minimum(u,L-u)/.10,0,1)**.5*(1+.25*w2),2e-4); line=np.maximum(line,step(wide*1.25,wide*.55,d)*side)
    C=over(C,over(rgb('c99a63'),rgb('f1d3a0'),np.clip(.6+.5*fine,0,1)),line*.92)
    # Lips: dusty, speckled with cream
    lipd=np.abs(y-lipline(z)); lp=step(.050,.018,lipd+.012*lump)*step(-.84,-.92,z)*(1-mouth); C=over(C,over(rgb('a4633f'),rgb('dba57c'),np.clip(.5+.5*fine+.3*grit,0,1)),lp*.55); gapd=step(.0165,.0110,lipd)*step(-.86,-.90,z); C=over(C,rgb('3a1512'),gapd*.8*(1-mouth)); crease=step(.012,.002,lipd)*step(-.92,-.86,z)*step(-.55,-.66,z)*(1-arm); C=over(C,rgb('4a221a'),crease*.7)
    # Inside the mouth
    roof=y>lipline(z); wet=over(rgb('4a1a1c'),rgb('9c4a48'),np.clip(.45+.4*lump+.3*fine,0,1)); wet=np.where((roof)[:,None],wet*.85,wet); tng=step(.13,.10,x)*step(.036,.026,y-lipline(z))*step(-.05,-.03,y-lipline(z))*step(-1.42,-1.40,z); wet=over(wet,over(rgb('5e262a'),rgb('96504e'),np.clip(.5+.5*fine,0,1)),tng*.8); throat=step(-.86,-.66,z); wet=over(wet,rgb('1a0708'),throat*.92); C=over(C,wet,mouth)
    # Eyes and nostrils
    far,lid,out,eu,ev=eyeward(p); sock=step(1.95,1.15,far)*(out>-.05); C=over(C,rgb('4c231c'),sock*.22); rim=step(1.20,1.02,lid)*step(-.01,.015,out); C=over(C,rgb('33160f'),rim*.80); shut=step(1.18,1.0,lid)*step(-.01,.015,out)*step(1.06,.98,far); C=over(C,over(rgb('7a4033'),rgb('b0705a'),np.clip(.5+.4*fine,0,1)),shut); C=over(C,rgb('1a0c0a'),shut*step(.09,.03,np.abs(ev+.12)))
    a,b=V(.091,.790,-1.296),V(.112,.826,-1.224); q3=np.stack([x,y,z],1); ba=b-a; tt=np.clip((q3-a)@ba/(ba@ba),0,1); nd=np.linalg.norm(q3-a-tt[:,None]*ba,axis=1); C=over(C,rgb('2a110e'),step(.0170,.0095,nd))
    # Glass spreading into the hide under the sail: teal, crackled, thinning into red
    root=np.interp(z,[-.62,-.40,-.18,.0,.12,.28,.50,.62],[0,.10,.18,.26,.25,.16,.06,0]); down=np.clip((top+.02-y),0,1)+.55*np.maximum(x-.10,0); gl=(1-arm)*step(root,root*.35,down+.070*lump+.045*streak)*step(.004,.03,root); crk=ridge(p*V(1,1,.6)+warp*.7,.036,45); web=step(.080,.012,crk)*step(-.3,.4,cloud(p,.08,46,2)); tl=over(rgb('0b4f4c'),rgb('2fa592'),np.clip(.42+.45*lump+.30*streak+.2*fine,0,1)); tl=over(tl,rgb('8fd6c2'),web*.45); C=over(C,tl,gl*.90); rimg=np.exp(-((gl-.42)/.26)**2)*step(.02,.06,root); C=over(C,rgb('6e9080'),rimg*.22)
    glass=gl
    gr=cells(p+.004*np.stack([noise(p,.02,71),noise(p,.02,72),noise(p,.02,73)],1),.0125,74); pore=step(.20,.02,gr[1]); C=C*(1-.10*pore*(1-mouth))[:,None]*(1+.10*(gr[2]-.5))[:,None]
    rib=step(.35,.05,np.abs(np.sin(z*62+5.*w+1.5*w2-x*9)))*(1-arm)*step(.55,.85,t)*step(.3,.6,z); C=over(C,rgb('4a2a26'),rib*.22)
    h=-.0007*pore*(1-mouth)+.0013*fine+.0010*streak+.0009*speck+.00045*grit-.0009*crack*under-.0016*scrawl*.4+.0010*fleck+.0018*line-.0016*web*glass-.0012*crease+(.0036*np.exp(-((lid-1.30)/.14)**2)-.0024*np.exp(-((lid+.22*w-1.58-.10*np.maximum(-ev,0))/.12)**2)+.0014*np.exp(-((lid+.35*w-1.92)/.16)**2)*step(.6,-.6,ev))*(out>-.045)
    h=h*(1-.7*mouth)*(1-rim)*(1-.45*under); rough=np.clip(.80-.06*lump+.06*under-.03*dark+.10*deep-.10*line-.22*glass-.42*mouth-.40*rim*(1-shut),.14,.95); shade_=np.clip(.92+.16*fine+.10*streak,.6,1.2); shade_=shade_+(1.02-shade_)*.75*under
    return C*shade_[:,None],h,rough,web*glass,glass*(1-.75*rimg)

# ---- cut up to lay flat ----
def cut(p,n):
    W=belongs(p); right=(p[:,0]>0).astype(int); z=p[:,2]; out=np.zeros(len(p),int)+right; out[z<-.62]=2+right[z<-.62]; low=(z<-.62)&(p[:,1]<lipline(z)); out[low]=4+right[low]; back=z>1.0; out[back]=6+right[back]
    m=inmouth(p)>.5; out[m]=8+(p[m][:,1]>lipline(z[m])); arm=np.stack([pick(W,"f*1"),pick(W,"f*2"),pick(W,"f*3","f*4")],1); A=arm.sum(1)>.5; k=arm.argmax(1); s=np.where(p[:,0]>0,1.,-1.); q=p*np.stack([s,s*0+1,s*0+1],1)
    for i in range(3):
        w=A&(k==i); a,b=[(SH,EL),(EL,WR),(WR,KN)][i]; a,b=V(*a),V(*b); d=unit(b-a); side_=np.cross(d,V(1,0,0) if i<2 else V(0,1,0)); f=(q[w]-a)@(np.cross(side_,d) if i<2 else V(0,1,0)); out[w]=10+i*2+right[w]*10+((f>0) if i<2 else (n[w][:,1]>-.72))
    return out

# ---- the sail ----
_f=lambda x,y:((590+x/4-710)*.004294,(637-230-y/4)*.004294)
LEAD=[_f(-10,800),_f(75,700),_f(190,590),_f(300,455),_f(420,350),_f(560,250),_f(700,170),_f(850,110),_f(1000,70),_f(1150,48),_f(1300,45),_f(1400,62),_f(1480,100),_f(1512,140)]
TRAIL=[_f(1490,150),_f(1440,122),_f(1350,107),_f(1250,120),_f(1150,160),_f(1050,225),_f(970,310),_f(900,400),_f(860,480),_f(838,560),_f(828,660),_f(845,745),_f(880,820),_f(935,905),_f(990,985)]
RIDGE=[_f(290,850),_f(330,660),_f(370,555),_f(470,430),_f(600,320),_f(720,225),_f(850,150),_f(980,100),_f(1120,68),_f(1250,56)]
lead,trail,spine=smooth(LEAD,5),smooth(TRAIL,6),smooth(RIDGE,5)
def scallop(q):
    # Its back edge is chipped into little bites, each with a bead of gold set in the notch
    r=np.random.default_rng(3); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]); at=[.02]
    while at[-1]<L[-1]-.03: at.append(at[-1]+r.uniform(.026,.050))
    at=np.array(at); pts=[]; beads=[]
    for a,b in zip(at,at[1:]):
        for t,d in ((0.,0.),(.22,.0052),(.5,.0076),(.78,.0052)): s=a+(b-a)*t; c=V(np.interp(s,L,q[:,0]),np.interp(s,L,q[:,1])); e=V(np.interp(s+.01,L,q[:,0]),np.interp(s+.01,L,q[:,1])); g=unit(e-c); pts.append(c+V(-g[1],g[0])*-d*(b-a)/.038); beads.append(c) if t==0 else None
    return np.array([q[0]]+pts+[q[-1]]),np.array(beads)
trail2,BEADS=scallop(trail); EDGE=np.concatenate([lead,trail2]); 
def inside(q):
    x,y=q[:,0],q[:,1]; c=np.zeros(len(q),bool)
    for (x0,y0),(x1,y1) in zip(EDGE,np.roll(EDGE,-1,0)): c^=((y0>y)!=(y1>y))&(x<(x1-x0)*(y-y0)/(y1-y0+1e-12)+x0)
    return c
def fat(q,known=None):
    # Half its thickness: a sharp leading edge, thickest along the ridge, hollow behind it and thin at the back; flared where it roots
    a,b,r,ahead=known if known else (polyline(q,lead)[0],polyline(q,trail)[0],polyline(q,spine)[0],side_of(q)>0); y=q[:,1]; T=np.interp(y,[.80,.92,.98,1.06,1.18,1.40,1.60,1.72],[.110,.082,.056,.040,.034,.026,.016,.010]); at=a/(a+r+1e-9); front=np.clip(at,0,1)**.62; br=b/(b+r+1e-9); behind=.30*np.clip(br,0,1)**.55+.70*np.clip(br,0,1)**2.6; infront=(a<b)&ahead; t=T*np.where(infront,front,behind); return t*np.clip(np.minimum(a,b)/.006,0,1)**.5
def side_of(q):
    # Above and ahead of the ridge, or behind it
    d=np.full(len(q),9.); s=np.zeros(len(q))
    for a,b in zip(spine,spine[1:]): ba=b-a; t=np.clip(((q-a)@ba)/(ba@ba),0,1); e=q-a-t[:,None]*ba; k=np.linalg.norm(e,axis=1); w=k<d; d=np.where(w,k,d); s=np.where(w,ba[0]*e[:,1]-ba[1]*e[:,0],s)
    return s
TALL=.560; N0=int(os.environ.get("SHEET","3072")); BOX=(-.560,.700,1.640,1.030); TW=.640; TH=TW*BOX[3]/BOX[2]; TY=TALL+.006; EXTRA=[]
def glass(u,v):
    C,h,rough,flaw,thin=spread(glass_,np.asarray(u),np.asarray(v),n=30000); EXTRA.append((flaw,thin)); return C,h,rough
def glass_(u,v):
    q=np.stack([BOX[0]+u*BOX[2],BOX[1]+v*BOX[3]],1); p=np.stack([q[:,0]*0+3.3,q[:,1],q[:,0]],1); a,b=polyline(q,lead)[0],polyline(q,trail)[0]; r,along,whole=polyline(q,spine); fr=side_of(q)>0
    # Long pulls in the glass follow the curve of the sail
    warp=.05*np.stack([0*u,noise(p,.17,201),noise(p,.17,202)],1); pull=np.stack([0*u+1.7,r*np.where(fr,1.,-1.),along*.20],1); fibre=cloud(pull+warp*.3,.038,203,4); fibre2=cloud(pull+warp*.2,.014,204,3); swirl=cloud(p+warp,.20,205,4); vein=ridge(p*V(1,1,.62)+warp*.7,.074,206); vein2=ridge(pull*V(1,1,2.2)+warp*.7,.036,207); vein3=ridge(p+warp*.6,.034,211); web=np.clip(.80*step(.042,.005,vein)*step(-.25,.3,cloud(p,.15,208,2))+.70*step(.046,.005,vein2)*step(-.2,.35,cloud(p,.12,209,2))+.45*step(.050,.006,vein3)*step(-.1,.5,cloud(p,.10,212,2)),0,1)
    deep=np.exp(-((r-.10)/.13)**2)*(~fr); C=over(rgb('086058'),rgb('1f9686'),np.clip(.42+.38*fibre+.30*swirl+.18*fibre2,0,1)); C=over(C,rgb('05443f'),np.clip(deep*(.55-.35*fibre),0,.75)); C=over(C,rgb('5fb9a5'),np.clip(step(.15,.02,b)*.60+.26*step(.2,.8,fibre)+.2*step(.3,.8,fibre2),0,.8)*(~fr))
    pale=over(rgb('2f7a76'),rgb('a9d6c9'),np.clip(.40+.55*fibre+.42*fibre2+.2*swirl,0,1)); C=over(C,pale,fr*.92*step(1.00,1.13,q[:,1]+.04*fibre)); up=np.clip((q[:,1]-1.36)/.33,0,1); tip=step(.35,.95,up+.15*swirl)*step(.42,.72,q[:,0]+.05*swirl); C=over(C,over(rgb('7f7a62'),rgb('cdb795'),np.clip(.5+.5*fibre2+.3*fibre,0,1)),tip*.62)
    C=over(C,rgb('cfcf9c'),web*.55); bub=cells(p,.020,210); bubble=step(.13,.07,bub[0])*step(.86,.90,bub[2]); C=over(C,rgb('dff2d8'),bubble*.8)
    # The ridge and the leading edge are worn white; gold sits in the bites along the back
    keen=step(.0060,.0015,r)*step(.0,.06,along)*step(whole,whole-.08,along); C=over(C,rgb('e4f6ee'),keen*.80); lit=step(.012,.004,a); C=over(C,rgb('f0fbf6'),lit*.88); lipb=step(.0085,.0030,b); C=over(C,over(rgb('8a5d34'),rgb('e6c484'),np.clip(.5+.7*fibre2,0,1)),lipb*.85)
    d=np.min([np.linalg.norm(q-c,axis=1) for c in BEADS],0); bead=step(.0078,.0052,d); C=over(C,rgb('f3d79a'),bead*.95)
    low=step(1.10,.93,q[:,1]); C=over(C,rgb('0e6a62'),low*.35*(~fr)); foot=step(.90,.80,q[:,1]+.03*swirl); C=over(C,rgb('4b2a24'),foot*.6)
    h=.0026*fibre+.0012*fibre2+.0016*web+.0016*bubble+.0030*bead+.0022*keen; thin=np.clip(.92-.55*np.clip(fat(q,(a,b,r,fr))/.040,0,1)-.5*bead-.7*foot-.3*lipb,.10,1); flaw=np.clip(web*.8+bubble+.35*step(.35,.9,fibre),0,1); return C,h,np.clip(.13+.08*web+.12*lipb+.35*foot+.06*fibre,.07,.7),flaw,thin

# ---- salt crusted round it where the sand comes to ----
CREST=np.array([(-.500,1.015),(-.456,1.034),(-.333,1.088),(-.161,1.112),(.0,1.118),(.150,1.092),(.300,1.040),(.385,.998),(.425,.975)])
def crust(p):
    z=p[...,2]; y=np.interp(z,CREST[:,0],CREST[:,1]); T=np.interp(z,[-.47,-.38,-.20,.0,.2,.33,.41],[.004,.020,.036,.040,.024,.010,.003]); out=np.maximum(-.425-z,z-.375); return np.sqrt(np.maximum(np.abs(p[...,0])-T,0)**2+((p[...,1]-y)/.86)**2+np.maximum(out,0)**2)-.040
def lumps(p): a=cells(p,.052,60); b=cells(p,.024,61); c=cells(p,.0125,66); return .012*np.clip(1-a[0]*1.45,0,1)**.7+.0115*np.clip(1-b[0]*1.5,0,1)**.6+.0050*np.clip(1-c[0]*1.5,0,1)**.6+.019*cloud(p,.060,62,4)-.006
def salt(p,n):
    a=cells(p,.052,60); b=cells(p,.024,61); c=cells(p,.0105,63); f=cloud(p,.03,64,3); deep=np.clip(step(.45,.85,a[0])*.5+step(.45,.85,b[0])*.5,0,1); C=over(rgb('cda06f'),rgb('fbe6c8'),np.clip(.66+.35*f-.40*deep,0,1)); C=over(C,rgb('a9764a'),np.clip(deep*.45+step(.3,.9,cloud(p,.09,65,3))*.25,0,.8)); return C,.0016*np.clip(1-c[0]*1.4,0,1)+.0009*f,np.clip(.88-.1*f,.6,1),np.zeros(len(p)),np.zeros(len(p))
D=Body(); D.shapes.append(Made("fin",crust,V(-.13,.90,-.53),V(.13,1.20,.48),'efd8b5',.01))

# ---- build ----
Part.wide=1.5; body=Part(B,CELL,int(30000/quick),folds,hide,cut,1.); body.prune([],few=200); body.denser={2:1.5,3:1.5,4:1.3,5:1.3,14:1.25,15:1.25,24:1.25,25:1.25,8:.8,9:.8}
rock=Part(D,.0056,4800,lumps,salt,lambda p,n:(p[:,0]>0).astype(int),1.1,1)
LAID=lay([body,rock],TALL); sheet=Skin(N0); M=Animal(names); Y=[]
def add(P,N,U,F,w,off,mark,T=None,tint=(1,1,1)): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(mark,float),(len(P),)))
def finweights(P):
    k=step(1.12,1.62,P[:,1])*step(.0,.55,P[:,2])*.95; W=np.zeros((len(P),len(names))); W[:,names.index("fint")]=k; W[:,names.index("fin")]=1-k; g=step(1.0,.90,P[:,1]); W*=(1-g)[:,None]; W[:,names.index("chest")]+=g; return W
for part,(P,N,U,F,_) in zip((body,rock),LAID):
    N=part.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(part,P,N,U,F,T); w=belongs(P) if part is body else finweights(P); firm=pick(w,"head","jaw","f*3","f*4") if part is body else np.ones(len(P)); add(P,N,U,F,w,1-step(.35,.65,firm),0. if part is body else 1.,T,(1,0,1) if part is body else (0,0,1))
say("skin painted")
q0=[int(TY*N0),int(TW*N0),int(TH*N0)]; sheet.tile(0,q0[0],q0[1],q0[2],BOX[2],BOX[3],glass); a=np.s_[q0[0]:q0[0]+q0[2],0:q0[1]]; sheet.H[a[0],a[1],3]=EXTRA[0][0].reshape(q0[2],q0[1]); sheet.X[a]=EXTRA[0][1].reshape(q0[2],q0[1]); say("glass painted")
from mathutils.geometry import delaunay_2d_cdt
STEP=.036; g=np.stack(np.meshgrid(np.arange(BOX[0],BOX[0]+BOX[2],STEP),np.arange(BOX[1],BOX[1]+BOX[3],STEP*.866)),-1); g[1::2,:,0]+=STEP/2; g=g.reshape(-1,2); g=g[inside(g)]; near=np.minimum(np.minimum(polyline(g,lead)[0],polyline(g,trail)[0]),polyline(g,spine)[0]); g=g[near>STEP*.45]
rail=spine[inside(spine)]; rail=rail[np.minimum(polyline(rail,lead)[0],polyline(rail,trail)[0])>.010]; ring2=[]
for K,d in ((lead,.012),(trail,.012)):
    for a,b in zip(K,K[1:]): t=unit(b-a); ring2+=[(a+b)/2+V(t[1],-t[0])*d,(a+b)/2-V(t[1],-t[0])*d]
ring2=np.array(ring2); ring2=ring2[inside(ring2)]; ring2=ring2[(np.minimum(polyline(ring2,lead)[0],polyline(ring2,trail)[0])>.008)&(polyline(ring2,spine)[0]>.012)]
pts=np.concatenate([EDGE,rail,ring2,g]); n_=len(EDGE); k=len(rail); got=delaunay_2d_cdt([tuple(map(float,q)) for q in pts],[(i,(i+1)%n_) for i in range(n_)]+[(n_+i,n_+i+1) for i in range(k-1)],[],1,1e-6); q=np.array([v[:] for v in got[0]]); f3=np.array([f for f in got[2]]); say("sail",len(f3),"triangles a side")
rimd=np.minimum(polyline(q,lead)[0],polyline(q,trail2)[0]); t=np.where(rimd<1e-4,0.,np.maximum(fat(q),.0012)); e=2e-3; gz=(fat(q+V(e,0))-fat(q-V(e,0)))/(2*e); gy=(fat(q+V(0,e))-fat(q-V(0,e)))/(2*e); k=np.minimum(1,1.1/np.maximum(np.hypot(gz,gy),1e-6)); gz*=k; gy*=k
for m in (1,-1):
    P=np.stack([t*m,q[:,1],q[:,0]],1); N=unit(np.stack([np.full(len(q),float(m)),-gy,-gz],1)); G=f3.copy(); c=np.cross(P[G[:,1]]-P[G[:,0]],P[G[:,2]]-P[G[:,0]]); bad=np.einsum('ij,ij->i',c,N[G].sum(1))<0; G[bad]=G[bad][:,::-1]; add(P,N,np.stack([(q[:,0]-BOX[0])/BOX[2]*TW,TY+(q[:,1]-BOX[1])/BOX[3]*TH],1),G,finweights(P),0,2.,tint=(0,1,1))
# ---- teeth and claws ----
TX=TW+.010; CLAW=[(TX+i*.112,TY,.104,.170) for i in range(3)]; FANG=[(TX+i*.056,TY+.180,.050,.085) for i in range(6)]
for i in range(3):
    def claw(u,v,i=i): p=np.stack([np.cos(u*6.283)*.03+i,v*.20,np.sin(u*6.283)*.03],1); f=cloud(p*V(1,.12,1),.010,310+i,3); pit=cells(p*V(1,.5,1),.016,320+i); C=over(rgb('9c744c'),rgb('ead2ab'),np.clip(.55+.55*f+.15*v,0,1)); C=over(C,rgb('8a5534'),step(.22,.10,pit[0])*step(.55,.65,pit[2])*.7); C=over(C,rgb('5a3322'),step(.24,.0,v)*.75); return over(C,rgb('f3e4c6'),step(.6,1.,v)*.4),.0010*f-.0008*step(.22,.10,pit[0]),.42+.10*f
    sheet.tile(*[int(a*N0) for a in CLAW[i]],.17,.20,claw)
for i in range(6):
    def fang(u,v,i=i): p=np.stack([np.cos(u*6.283)*.012+i,v*.06,np.sin(u*6.283)*.012],1); f=cloud(p*V(1,.15,1),.006,340+i,3); return over(over(rgb('5e3a26'),rgb('b9986f'),step(.10,.62,v+.15*f)),rgb('ead9b6'),step(.6,1.,v)*.55),.0004*f,.34+.1*f
    sheet.tile(*[int(a*N0) for a in FANG[i]],.07,.06,fang)
def spike(bone,a,b,c,r,tile,**k): M.horn(bone,a,b,c,r,tile,0,tint=(0,0,1),**k); Y.append(np.zeros(len(M.b[-1]['P'])))
for m,s_ in ((1,"r"),(-1,"l")):
    f=V(m,1,1)
    for i,(x0,z0,x1,z1,r) in enumerate(TOES): d=unit(V(x1-x0,0,z1-z0)); a=V(x1,.088,z1)+d*.004; spike("f"+s_+"4",a*f,(a+d*.085+V(0,.012,0))*f,(a+d*.128+V(0,-.085,0))*f,r*.90,CLAW[i],sides=11,rings=8,flat=.90,blunt=.10)
r=np.random.default_rng(6); zz=np.linspace(-1.449,-.90,400); inset=.030; xx=np.interp(zz,Z,TABLE[:,3]); K=np.stack([xx,zz],1); g=unit(np.gradient(K,axis=0)); K=K+np.stack([-g[:,1],g[:,0]],1)*inset; K=K[K[:,0]>0]; K=np.concatenate([[[0,K[0,1]]],K]); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(K,axis=0),axis=1))]); at=lambda s:V(np.interp(s,L,K[:,0]),np.interp(s,L,K[:,1])); count=0
for upper in (True,False):
    # An uneven row along the lips, with a longer one now and then
    s=.018 if upper else .034
    while s<L[-1]-.012:
        k=count%6==1; fade=1. if s<L[-1]*.75 else .75; long=(r.uniform(.017,.027)+.018*k)*fade; wide=(r.uniform(.0075,.0125)+.0030*k)*fade; x,z=at(s); o=at(min(s+.01,L[-1]))-at(max(s-.01,0)); o=unit(V(o[1],-o[0])); o=o*np.sign(o[0]+1e-9) if abs(o[0])>.05 else V(0,-1); y=lipline(z); d=1 if upper else -1; lean=r.normal(0,.005); edge_=.0125+.0050*np.exp(-((z+1.16)/.13)**2)
        for m in (1,-1): f=V(m,1,1); a=V(x,y+d*(edge_+.006),z); spike("head" if upper else "jaw",a*f,(a+V(o[0]*.004+lean,-d*long*.6,o[1]*.004))*f,(a+V(lean*1.5,-d*(.006+long),.005))*f,wide,FANG[count%6],sides=6,rings=4,blunt=.08)
        s+=wide*2+r.uniform(.004,.026); count+=1
# Behind them, where they only show when it gapes, the ones that hold on: long and hooked back
for upper in (True,False):
    for k,s in enumerate(np.linspace(.10,L[-1]-.10,7)+(0 if upper else .035)):
        x,z=at(s); x,z=x*.80,z+.040; y=lipline(z); d=1 if upper else -1; long=(.070,.058,.074,.060,.066,.052,.044)[k]
        for m in (1,-1): f=V(m,1,1); a=V(x,y+d*.052,z); spike("head" if upper else "jaw",a*f,(a+V(.006,-d*long*.7,-.006))*f,(a+V(-.004,-d*(.006+long),.026))*f,.0125,FANG[k%6],sides=7,rings=5,blunt=.06)
        count+=1
say("teeth",count*2)
sheet.save("sicklefin"); flags=np.concatenate(Y); M.finish("sicklefin",bones,rays=int(40/quick),near=.12,reach=.80,flags=lambda P,N,off:flags,big=BIG)
c,e,g=EYE; print("EYE",[round(float(x)*BIG,4) for x in c],round(e*BIG,4),[round(float(x),2) for x in g]); print("SAIL",round(TW/BOX[2]/BIG,4)); print("BONES",[(b[0],[round(c*BIG,3) for c in b[2]]) for b in bones])
