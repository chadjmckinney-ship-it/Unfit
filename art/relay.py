import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The ship's long-range relay, as it rides on the Strider: a three-metre pod of white and orange hull
# plate with a burnt drive end, a sensor dome, a mast, a dish, and landing legs dug into slate.
# Full size, lying along Z with its nose at -Z. In its skin, blue is bare metal instead of light.
# Run: blender -b --python art/relay.py -- <folder>, then art/bake_painted.gd
rgb=col; N0=int(os.environ.get("SHEET","2048")); M=Animal(["body","a","b","c"]); sheet=Sheet(N0); body=M.one("body")
WHITE,ORANGE,DARK,STEEL='bdbdb7','b8552c','24272b','6d7073'
HULL=.64                      # share of the sheet given to the hull, nose at the top
PROFILE=np.array([(-1.50,.05),(-1.50,.20),(-1.46,.225),(-1.30,.305),(-1.08,.375),(-.92,.398),(-.63,.402),(-.62,.414),(-.215,.414),(-.205,.400),(.02,.400),(.025,.418),(.075,.418),(.08,.400),(.60,.400),(.61,.414),(.86,.412),(.87,.380),(.93,.372),(.935,.392),(1.00,.392),(1.005,.350),(1.09,.350),(1.095,.376),(1.16,.376),(1.165,.334),(1.25,.334),(1.255,.360),(1.32,.360),(1.325,.320),(1.42,.310),(1.425,.340),(1.50,.335),(1.50,.262),(1.36,.225),(1.36,.02)])
def hull(u,v):
    a=u*2*np.pi; z=-1.5+3.0*v; r=np.interp(z,PROFILE[:-3,0]+np.arange(len(PROFILE)-3)*1e-7,PROFILE[:-3,1]); p=np.stack([np.cos(a)*r,np.sin(a)*r,z],1); deg=(np.degrees(a)-90+180)%360-180      # 0 on top
    big=cloud(p,.45,1,4); small=cloud(p,.06,2,3); grit=cloud(p,.012,3,2); worn=np.clip(.5+.8*cloud(p,.16,4,4),0,1); C=over(rgb('a9a9a3'),rgb('cbcbc6'),np.clip(.55+.5*big+.2*small,0,1)); h=.0006*small; rough=.52+.1*small; metal=np.zeros(len(p)); line=np.zeros(len(p))
    def paint(on,a_,b_): 
        nonlocal C; C=over(C,over(rgb(a_),rgb(b_),np.clip(.5+.5*big+.25*small,0,1)),on)
    paint(((z>-.62)&(z<-.21)).astype(float),'9e4422','c2602f'); paint(((z>.605)&(z<.865)).astype(float),'9e4422','c2602f')
    side_=np.abs(np.abs(deg)-62); paint(((z>.24)&(z<.58)&(side_<34)).astype(float),'22252a','33373d')
    drive=(z>.866).astype(float); paint(drive,'1d1f22','3a3c40'); metal+=drive*.75; nose=(z<-1.455).astype(float); paint(nose,'1c1e21','2c2f33')
    # Panel joints, rivets along them, small hatches
    for zz in (-1.30,-.92,-.62,-.21,.24,.60,.865): line=np.maximum(line,step(.0050,.0022,np.abs(z-zz)))
    for lo,hi,ds in ((-1.30,-.92,(-150,-95,-28,28,95,150)),(-.92,-.62,(-120,-45,45,120,180)),(-.62,-.21,(-90,0,90,180)),(-.21,.02,(-130,-60,20,75,140)),(.08,.24,(-100,-20,60,150)),(.24,.60,(-100,-24,24,100,180)),(.605,.865,(-140,-70,0,70,140))):
        for d in ds: w=(z>lo)&(z<hi); line=np.maximum(line,w*step(.0050,.0022,np.abs((deg-d+180)%360-180)*np.pi/180*r))
    for zz in (-1.28,-.94,-.60,-.23,-.19,.10,.22,.26,.58,.63,.845): k=((deg/9.)%1-.5)*9*np.pi/180*r; d=np.hypot(k,z-zz); dot=step(.0075,.0055,d); h+=dot*.0012; C=over(C,rgb('5a5a58'),dot*.35)
    def patch(z0,d0,hz,hd,edge=.03):
        q=np.stack([np.abs(z-z0)-(hz-edge),np.abs((deg-d0+180)%360-180)*np.pi/180*r-(hd-edge)],1); return np.hypot(np.maximum(q[:,0],0),np.maximum(q[:,1],0))+np.minimum(q.max(1),0)-edge
    for m in (1,-1):
        d=patch(-1.375,m*58,.055,.085,.02); C=over(C,rgb('14171b'),step(.003,-.003,d)); h-=.004*step(.003,-.003,d); rough=np.where(d<0,.18,rough); line=np.maximum(line,step(.006,.002,np.abs(d-.010))*.8)
        d=patch(-.775,m*52,.115,.100,.035); C=over(C,rgb('1b1e22'),step(.003,-.003,d)); d2=patch(-.775,m*52,.082,.028,.012); C=over(C,rgb('d3d2cc'),step(.003,-.003,d2)); line=np.maximum(line,step(.006,.002,np.abs(d-.012))*.7)
        for zz in (.33,.49): d=patch(zz,m*62,.020,.014,.006); C=over(C,rgb('c9c9c4'),step(.002,-.002,d))
        d=patch(-.42,m*104,.085,.070,.02); line=np.maximum(line,step(.0050,.002,np.abs(d))); d=patch(.13,m*100,.060,.110,.02); line=np.maximum(line,step(.0050,.002,np.abs(d)))
    # Heat streaks from the drive, soot off the nose, rust weeping from the joints, scrapes down to metal
    soot=np.clip(step(.35,.95,z+.25*big)*.55+step(-1.15,-1.5,z+.15*big)*.55,0,1)*(1-drive); C=over(C,rgb('2b2724'),soot*np.clip(.55+.7*small,0,1))
    run=np.zeros(len(p))
    for zz in (-1.30,-.92,-.62,-.21,.24,.60,.865): t=(z-zz); run=np.maximum(run,step(.16,.0,t)*(t>0)*step(.1,.6,cloud(np.stack([p[:,0],p[:,1],z*.08+zz],1),.045,20,3)))
    C=over(C,rgb('5b3820'),run*.55); C=over(C,rgb('4d463c'),step(.45,.95,np.abs(deg)/180.)*np.clip(.45+.8*big,0,1)*.65)
    q=p*V(1,1,.3); gouge=step(.07,.02,cells(p*V(1,1,.22),.09,30)[1])*step(.35,.7,cloud(p,.22,31,3)); chip=step(.42,.52,cloud(p,.035,32,3)*.75+.25*grit+.35*step(.03,.0,np.min([np.abs(z-zz) for zz in (-1.30,-.92,-.62,-.21,.02,.08,.24,.60,.865)],0))); bare=np.clip(chip+gouge*.8,0,1)*(1-drive); C=over(C,over(rgb('4a4b4c'),rgb('85878a'),np.clip(.5+grit,0,1)),bare); metal=np.maximum(metal,bare*.85); h-=bare*.0010; rough=np.clip(rough-.12*bare+.22*soot+.15*run,.2,.95)
    C=over(C,rgb('15130f'),line*.85); h-=line*.0035; metal*=1-line; return C,h,rough,metal
class Skin: pass
def tile(t,wide,long,f):
    # Like Sheet.tile, with bare metal in the blue
    x0,y0,w,h=(int(k*N0) for k in t); keep={}
    def g(u,v): C,z,r,m=f(u,v); keep['m']=m; return C,z,r
    sheet.tile(x0,y0,w,h,wide,long,g); sheet.H[y0:y0+h,x0:x0+w,3]=keep['m'].reshape(h,w)
tile((0,0,1,HULL),2.5,3.0,hull)
# Shared swatches: burnt metal, bright steel, white paint, orange paint, dish
def metalled(a,b,m,rust,i):
    def f(u,v):
        p=np.stack([u*.5,v*.5,u*0+i*3.],1); s=cloud(p,.05,40+i,4); g=cloud(p*V(1,.1,1),.008,45+i,2); stain=np.clip(cloud(p,.09,50+i,4)*1.2-.1,0,1)*rust; C=over(rgb(a),rgb(b),np.clip(.5+.5*s+.15*g,0,1)); C=over(C,rgb('4e2f1b'),stain); return C,.0008*s+.0002*g,np.clip(.45+.15*s+.4*stain,.2,.95),np.full(len(p),m)*(1-stain)
    return f
def dish(u,v):
    p=np.stack([(u-.5)*.70,(v-.5)*.70,u*0],1); r=np.hypot(p[:,0],p[:,1]); a=np.arctan2(p[:,1],p[:,0]); s=cloud(p,.08,60,4); rib=step(.004,.0015,np.abs((a/(np.pi/6)%1-.5)*(np.pi/6)*r))*(r>.05); ring=step(.004,.0015,np.abs(r-.17)); C=over(rgb('a7a7a2'),rgb('cfcfca'),np.clip(.5+.6*s,0,1)); C=over(C,rgb('4a4640'),np.clip(rib+ring,0,1)*.6); C=over(C,rgb('6b4a30'),np.clip(cloud(p,.12,61,4)-.15,0,1)*.6+step(.30,.35,r)*.35); return C,-.001*(rib+ring),np.clip(.5+.15*s,.3,.8),r*0
S=[(i*.2+.004,HULL+.006,.192,.192) for i in range(5)]
for t,f in zip(S,(metalled('1c1e20','3b3d40',.75,.35,0),metalled('5c5e60','8a8c8e',.9,.30,1),metalled('a3a39d','c8c8c3',0.,.30,2),metalled('97401f','bd5c2d',0.,.25,3),dish)): tile(t,.5,.5,f)
DK,ST,WH,OR,DS=S
sheet.save("relay")
def put(P,N,U,F): P,N,U,F=(np.array(a) for a in (P,N,U,F)); c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',c,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]; M.add(P,N,U,F,body,0)
def turn(o,d,prof,sides,uv,close=False):
    # A shape turned about the line from o along d. prof: (distance, radius). Corners stay crisp
    d=unit(V(*d)); x=unit(np.cross(d,V(0,0,1) if abs(d[2])<.8 else V(1,0,0))); y=np.cross(d,x); o=V(*o); P=[];N=[];U=[];F=[]; ln=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(np.array(prof),axis=0).T))])
    for i,((z0,r0),(z1,r1)) in enumerate(zip(prof,prof[1:])):
        s=np.hypot(z1-z0,r1-r0); nz,nr=-(r1-r0)/s,(z1-z0)/s; k=len(P)
        for (z,r,l) in ((z0,r0,ln[i]),(z1,r1,ln[i+1])):
            for j in range(sides+1): a=2*np.pi*j/sides; q=np.cos(a)*x+np.sin(a)*y; P.append(o+d*z+q*r); N.append(q*nr+d*nz); U.append(uv(j/sides,z,r,l))
        for j in range(sides): F+=[[k+j,k+j+1,k+j+sides+1],[k+j+1,k+j+sides+2,k+j+sides+1]]
    put(P,N,U,F)
def sw(t,shift=0.): return lambda u,z,r,l:(t[0]+t[2]*(.04+.92*abs(((u*r*9.+shift)%2)-1)),t[1]+t[3]*(.04+.92*abs(((l*1.7+shift)%2)-1)))
def tube(a,b,r0,t=DK,r1=None,sides=8): a,b=V(*a),V(*b); r1=r0 if r1 is None else r1; n=np.linalg.norm(b-a); turn(a,b-a,[(0,.0005),(0,r0),(n,r1),(n,.0005)],sides,sw(t,rng.random()*2))
def pipe(pts,r,t=DK,n=10,sides=6):
    pts=np.array(pts,float); k=np.linspace(0,1,n)[:,None]; q=pts[0]*(1-k)**2+2*pts[1]*k*(1-k)+pts[2]*k*k
    for a,b in zip(q,q[1:]): tube(a,b+(b-a)*.08,r,t,sides=sides)
def box(c,h,t=DK,ax=((1,0,0),(0,1,0),(0,0,1)),bevel=.12):
    c,h=V(*c),V(*h); ax=[unit(V(*a)) for a in ax]; P=[];N=[];U=[];F=[]; b=min(h)*bevel; o=rng.random(2)*.4
    for i in range(3):
        for s in (1,-1):
            j,k=(i+1)%3,(i+2)%3; at=len(P)
            for u,v in ((-1,-1),(1,-1),(1,1),(-1,1)): q=np.zeros(3); q[i]=s*h[i]; q[j]=u*(h[j]-b); q[k]=v*(h[k]-b); P.append(c+sum(q[m]*ax[m] for m in range(3))); n=ax[i]*s; N.append(n); U.append((t[0]+t[2]*(.05+min(.55,(u*.5+.5)*h[j]*2)+o[0]*.8),t[1]+t[3]*(.05+min(.55,(v*.5+.5)*h[k]*2)+o[1]*.8)))
            F+=[[at,at+1,at+2],[at,at+2,at+3]]
    # Bevels along the twelve edges
    for i in range(3):
        j,k=(i+1)%3,(i+2)%3
        for sj in (1,-1):
            for sk in (1,-1):
                at=len(P); n=unit(ax[j]*sj+ax[k]*sk)
                for e,(dj,dk) in ((-1,(0,b)),(1,(0,b)),(1,(b,0)),(-1,(b,0))): q=np.zeros(3); q[i]=e*(h[i]-b); q[j]=sj*(h[j]-dj); q[k]=sk*(h[k]-dk); P.append(c+sum(q[m]*ax[m] for m in range(3))); N.append(n); U.append((t[0]+t[2]*(.1+.3*(e>0)),t[1]+t[3]*(.1+.02*(dj>0))))
                F+=[[at,at+1,at+2],[at,at+2,at+3]]
    put(P,N,U,F)
turn((0,0,0),(0,0,1),[tuple(q) for q in PROFILE],36,lambda u,z,r,l:((u+.0)%1.0001,HULL*np.clip((z+1.5)/3.,.002,.998)))
# The turned hull's angle must run the way its picture does: nose window and markings on the upper sides
# Drive bell inside the open end
turn((0,0,1.36),(0,0,1),[(0,.02),(0,.10),(.10,.15),(.20,.215),(.205,.20),(.02,.09)],20,sw(DK))
for i in range(6): a=np.pi*2*i/6+.3; q=V(np.cos(a),np.sin(a),0); box(q*.385+V(0,0,1.36),(.028,.040,.135),DK,(q,(-q[1],q[0],0),(0,0,1)))
# Spine of boxes and pipes along the top
box((0,.425,.42),(.055,.030,.30),DK); box((.09,.412,.33),(.030,.026,.11),ST); box((-.10,.408,.52),(.040,.024,.08),WH); box((0,.430,-.12),(.10,.030,.075),DK); box((.07,.425,-.32),(.035,.022,.09),ST)
for m in (1,-1):
    pipe([(m*.06,.44,.70),(m*.16,.46,.98),(m*.20,.30,1.30)],.016); pipe([(m*.12,.41,-.55),(m*.17,.44,-.2),(m*.10,.43,.10)],.012,ST)
    # Rails under each side, and the legs hanging from them
    tube((m*.30,-.315,-.95),(m*.30,-.315,.95),.030); tube((m*.375,-.215,-.80),(m*.375,-.215,.80),.017,ST)
    for z in (-.85,-.42,.0,.42,.85): box((m*.315,-.265,z),(.034,.055,.022),DK)
    for z in (-.52,.58):
        a=V(m*.36,-.20,z); b=V(m*.60,-.66,z+.05); d=unit(b-a); sd=V(0,0,1.); n=np.cross(d,sd); mid=(a+b)/2; l=np.linalg.norm(b-a)/2
        for s in (1,-1): box(mid+sd*s*.070,(.024,l,.018),DK,(n,d,sd))
        for t in (-.7,-.25,.2,.65): box(mid+d*l*t,(.018,.022,.070),ST,(n,d,sd))
        box(b+d*.02,(.040,.030,.115),DK,(n,d,sd)); tube(a+V(0,-.02,-.16),mid+sd*-.07,.016,ST); tube(a+V(0,-.02,.16),mid+sd*.07,.016,ST); tube(a+V(-m*.03,.0,-.10),a+V(-m*.03,0,.10),.034,ST)
# Sensor dome
turn((0,.385,-.76),(0,1,0),[(0,.215),(.040,.215),(.055,.195),(.055,.180),(.095,.180),(.105,.200),(.130,.198),(.175,.150),(.200,.080),(.206,.001)],24,sw(ST))
for i in range(8): a=np.pi*2*i/8+.2; q=V(np.cos(a),0,np.sin(a)); box(V(0,.462,-.76)+q*.182,(.014,.018,.034),DK,(q,(0,1,0),(-q[2],0,q[0])))
# Mast: a cage of pipes round a stepped pole
box((0,.445,.16),(.115,.045,.115),DK); turn((0,.48,.16),(0,1,0),[(0,.095),(.05,.095),(.06,.07),(.10,.07)],16,sw(ST))
turn((0,.50,.16),(0,1,0),[(0,.042),(.62,.038),(.62,.052),(.66,.052),(.66,.030),(1.02,.027),(1.02,.038),(1.05,.038),(1.05,.019),(1.44,.016),(1.44,.024),(1.46,.024),(1.46,.010),(1.80,.006),(1.80,.0005)],12,sw(ST))
for i,(a,h) in enumerate(((.4,.52),(2.1,.70),(3.3,.42),(4.7,.96),(5.6,.58))):
    q=V(np.cos(a),0,np.sin(a))*.088+V(0,0,.16); tube(q+V(0,.48,0),q+V(0,.48+h,0),.014,ST if i%2 else DK); tube(q+V(0,.48+h*.97,0),V(0,.48+h*.97,.16),.009,ST)
for y in (.62,.80,.98): turn((0,y,.16),(0,1,0),[(0,.080),(0,.104),(.018,.104),(.018,.080)],14,sw(DK))
for y in (1.22,1.40): box((.030,y,.16),(.035,.012,.010),DK)
# Dish on its yoke, looking back over the tail
c=V(.03,.82,.80); look=unit(V(.35,.75,.62)); box((.02,.440,.80),(.085,.040,.085),DK); tube((.02,.46,.80),(.03,.62,.79),.034,ST)
for s in (1,-1): tube((.02+s*.075,.60,.79),c-look*.055+unit(np.cross(look,V(0,1,0)))*s*.08,.014,DK)
tube((-.07,.60,.79),(.11,.60,.79),.018,DK)
R=[(r*r*1.05,r) for r in np.linspace(.001,.33,8)]; flat=lambda u,z,r,l:(DS[0]+DS[2]*(.5+np.cos(u*2*np.pi)*r/.70),DS[1]+DS[3]*(.5+np.sin(u*2*np.pi)*r/.70)); base=c-look*.03
turn(base,look,R[::-1],26,flat); turn(base-look*.008,look,R+[(R[-1][0]+.008,.330)],26,sw(WH))
for i in range(3): a=np.pi*2*i/3; x=unit(np.cross(look,V(0,1,0))); y=np.cross(look,x); tube(base+look*.085+(x*np.cos(a)+y*np.sin(a))*.27,base+look*.30,.0065,DK,sides=5)
tube(base+look*.27,base+look*.35,.024,OR)
M.finish("relay",[["body",-1,[0,0,0]]]+[[n,0,[0,0,0]] for n in "abc"])
