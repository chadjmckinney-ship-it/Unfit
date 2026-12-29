# The Capwood Sling. Run:  blender -b --python art/capwood_sling.py -- <scratch.json>
# then  godot --headless --path . -s art/bake_arms.gd -- --sling <scratch.json>
# It is held like the first sling, so the grip and the two places the cords tie to stay where arms.gd has them.
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
# The same materials and helpers as the first tools, without sculpting those again
src=open(os.path.join(HERE,"arms.py"),encoding="utf8").read(); exec(src[:src.index("# ---- hand: closed")])
HEART,GRAIN,RESIN,HOT,VIOLET,DARKV,FIBER='7d4a3c','3c211f','d9791c','ffb23e','543a4b','352531','c9bda6'
TIES={1:(.06501,.180,.002),-1:(-.062055,.174,.002)}
hy=lambda y0,y1,r,n,c=(0,0):np.stack([c[0]+r*np.cos(np.linspace(0,2*np.pi*n,14*n+1)),np.linspace(y0,y1,14*n+1),c[1]+r*np.sin(np.linspace(0,2*np.pi*n,14*n+1))],1)
# Fork: hewn heartwood, thicker in the throat, horns that swing out and then stand up
Q=Body()
Q.cone("x",(.003,-.118,.004),(0,-.02,0),.0185,.0165,HEART,.004); Q.cone("x",(0,-.02,0),(0,.060,-.002),.0165,.0230,HEART,.01)
Q.ball("x",(0,.070,-.001),(.034,.024,.0200),HEART,.014)
for m in (1,-1):
    x,y,z=TIES[m]
    Q.cone("x",(m*.012,.066,0),(m*.058,.108,-.004),.0215,.0180,HEART,.014)
    Q.cone("x",(m*.058,.108,-.004),(x*1.06,.146,-.002),.0180,.0142,HEART,.012)
    Q.cone("x",(x*1.06,.146,-.002),(x*.985,y+.026,.004),.0142,.0098,HEART,.010)
    Q.ball("x",(x*.965,y+.031,.006),(.0125,.0105,.0125),HEART,.005)
    # A hewn flat down the face of each horn
    Q.block("x",(m*.066,.120,.0235),(.040,.050,.0085),HEART,.004,.003,cut=True)
Q.ball("x",(-.024,.050,.010),(.010,.014,.010),HEART,.01); Q.ball("x",(.003,-.121,.004),(.0235,.012,.0235),HEART,.007)
# The resin sits in a hollow in the throat
Q.ball("x",(0,.071,.0215),(.0165,.0165,.0100),HEART,.002,cut=True); Q.ball("x",(0,.071,-.0235),(.0165,.0165,.0100),HEART,.002,cut=True)
def grain(p): return .0011*np.sin(p[...,0]*330+p[...,2]*260+2.2*np.sin(p[...,1]*46))*np.clip((p[...,1]-.03)*40,0,1)
def heart(P,N,C):
    e=np.sin(P[:,0]*250+P[:,2]*190+2.4*np.sin(P[:,1]*46)); m=np.clip(e*.8-.05,0,1); return C*(1-m[:,None])+col(GRAIN)*m[:,None]
solid("sling",WOOD,Q,.0020,5200,'y',relief=grain,paint=heart)
# Amber: a cast lens on both faces, a bead under each tie, drips down the throat
R=Body()
for s in (1,-1): R.ball("x",(0,.071,s*.0165),(.0150,.0150,.0095),RESIN,.002)
R.ball("x",(.009,.054,.0195),(.0040,.0095,.0035),RESIN,.003); R.ball("x",(-.007,.051,.0190),(.0034,.0075,.0032),RESIN,.003)
def amber(P,N,C):
    # Brighter toward the middle of the lens, where the light comes through
    d=np.exp(-((P[:,0]**2+(P[:,1]-.071)**2)/.009**2)); return col(RESIN)*(1-d[:,None])*.42+col(HOT)*d[:,None]*.62
solid("sling",GLOW,R,.0015,1100,'y',paint=amber)
for m in (1,-1):
    x,y,z=TIES[m]
    B=Body(); B.ball("x",(m*.0655,.1290,.0150),(.0062,.0062,.0048),RESIN,.001); solid("sling",GLOW,B,.0012,160,'y',paint=lambda P,N,C:np.tile(col(RESIN)*.55,(len(P),1)))
# Violet spore leather round the grip, a fiber lashing at each end of it and at each tie
tube("sling",CLOTH,hy(-.104,.036,.0192,8),.0030,VIOLET,8,.0118,lambda q:V(q[0],0,q[2]))
tube("sling",CLOTH,hy(-.100,.040,.0212,8),.0009,DARKV,5,.0016,lambda q:V(q[0],0,q[2]))
tube("sling",CORD,hy(.034,.050,.0228,4),.0030,FIBER); tube("sling",CORD,hy(-.110,-.100,.0212,3),.0028,FIBER)
for m in (1,-1):
    x,y,z=TIES[m]
    tube("sling",CORD,hy(y-.013,y+.013,.0136,6,(x,z+.002)),.0027,FIBER)
# Tail of the grip leather, knotted off
tube("sling",CLOTH,[(.015+.010*u,-.112-.052*u,.012+.012*np.sin(u*2.6)) for u in np.linspace(0,1,11)],.0016,VIOLET,6,.0055,lambda q:V(.2,0,1))
# Pouch: two layers of spore leather with a stitched rim, dished for the stone
PCH=Body(); PCH.ball("x",(0,0,.006),(.0335,.0230,.0140),VIOLET,.003); PCH.ball("x",(0,0,-.013),(.0270,.0180,.0185),DARKV,.003,cut=True); solid("pouch",CLOTH,PCH,.0015,1300)
t=np.linspace(0,2*np.pi,33); tube("pouch",CORD,np.stack([.0300*np.cos(t),.0200*np.sin(t),np.full(33,.0010)],1),.0018,RESIN,6,end=1.)
PB=Body(); PB.ball("x",(0,0,-.006),(.0185,.0165,.0175),'76838b',.003)
r2=np.random.default_rng(5)
for i in range(9):
    d=r2.normal(size=3); d/=np.linalg.norm(d); PB.ball("x",tuple(V(0,0,-.006)+d*.036),(.020,.020,.020),'76838b',.002,cut=True)
solid("pebble",STONE,PB,.0018,420,flat=True)
# Two fiber cords twisted together. arms.gd stretches one metre of it to length
for k in (0,np.pi):
    z=np.linspace(0,-1,61); tube("strand",CORD,np.stack([.0030*np.cos(-z*30+k),.0030*np.sin(-z*30+k),z],1),.0031,FIBER,6,end=1.)
J={}
for part,ks in OUT.items():
    J[part]={}
    for k,l in ks.items():
        n=0; F=[]
        for P,N,C,u,f in l: F.append(f+n); n+=len(P)
        P,N,C,u=(np.concatenate([q[i] for q in l]) for i in range(4)); F=np.concatenate(F)
        J[part][k]={"p":P.round(5).ravel().tolist(),"n":N.round(3).ravel().tolist(),"c":C.round(4).ravel().tolist(),"u":u.round(5).ravel().tolist(),"i":F[:,::-1].ravel().tolist()}
json.dump(J,open(sys.argv[-1],'w')); print("MODEL",{p:sum(len(q[4]) for l in k.values() for q in l) for p,k in OUT.items()})
