# First-person hands and tools. Run:  blender -b --python art/arms.py   then  art/bake_arms.gd
# Every surface is one of six materials; see gear.gdshader.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
WOOD,STONE,PAINT,CLOTH,CORD,GLOW=range(6)
OUT={}
AX={'z':(2,0,1),'y':(1,0,2),'x':(0,1,2)}
def put(part,kind,P,N,F,C,along='z',uv=None):
    l,a,b=AX[along]
    if uv is None:
        w=N[:,b]**2/(N[:,a]**2+N[:,b]**2+1e-6); uv=np.stack([P[:,l],P[:,a],P[:,b],w],1)
    if kind in (STONE,PAINT):
        # Ends get their own projection, or the texture smears
        if len(uv) and along: e=N[:,l]**2>.5; uv[e]=np.stack([P[e,a],P[e,b],P[e,b],np.zeros(e.sum())],1)
    OUT.setdefault(part,{}).setdefault(kind,[]).append((P,N,np.clip(C,0,1),uv,F))
def solid(part,kind,body,cell,faces,along='z',relief=None,flat=False,near=None,paint=None):
    P,N,F=skin(body,cell,faces,relief); C=tones(body,P,.003)
    if paint: C=paint(P,N,C)
    s=np.zeros(len(P))
    for h in (.006,.015,.03): s+=np.clip(np.min([b.dist(P+N*h) for b in [body]+(near or [])],0)/h,0,1)
    C=C*(.35+.65*s/3)[:,None]
    if flat:
        P2=P[F].reshape(-1,3); n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); n/=np.linalg.norm(n,axis=1)[:,None]+1e-12
        n*=np.sign((n*N[F].sum(1)).sum(1))[:,None]; P,N,C,F=P2,np.repeat(n,3,0),C[F].reshape(-1,3),np.arange(len(P2)).reshape(-1,3)
    put(part,kind,P,N,F,C,along)
def tube(part,kind,pts,r,tone,sides=8,wide=None,ref=None,end=.6):
    pts=np.array(pts,float); t=np.gradient(pts,axis=0); t/=np.linalg.norm(t,axis=1)[:,None]
    P=[];N=[];U=[];F=[]; L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))])
    x=np.cross(t[0],V(0,1,0) if abs(t[0][1])<.9 else V(1,0,0))
    for i in range(len(pts)):
        # ref: a function giving the outward direction, for flat straps
        x=ref(pts[i]) if ref else x; x=x-t[i]*(x@t[i]); x/=np.linalg.norm(x); y=np.cross(t[i],x)
        k=end if i in (0,len(pts)-1) else 1.
        for j in range(sides+1):
            a=2*np.pi*j/sides; c,s=np.cos(a),np.sin(a); w=wide or r
            P.append(pts[i]+k*(c*r*x+s*w*y)); n=c/r*x+s/w*y; N.append(n/np.linalg.norm(n)); U.append((L[i],j/sides,r,0))
    for i in range(len(pts)-1):
        for j in range(sides): a=i*(sides+1)+j; b=a+sides+1; F+=[[a,b,a+1],[a+1,b,b+1]]
    P,N,F=np.array(P),np.array(N),np.array(F)
    q=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=(q*N[F].sum(1)).sum(1)<0; F[bad]=F[bad][:,::-1]
    put(part,kind,P,N,F,np.tile(col(tone),(len(P),1)),uv=None if kind==PAINT else np.array(U))
def helix(z0,z1,r,turns,at=lambda z:(0,0),n=14,axis='z',wob=.0):
    a=np.linspace(0,2*np.pi*turns,int(n*turns)+1); z=np.linspace(z0,z1,len(a)); rr=r+wob*np.sin(a*3.1)
    c=np.array([at(q) for q in z]); p=np.stack([c[:,0]+rr*np.cos(a),c[:,1]+rr*np.sin(a),z],1)
    return p if axis=='z' else p[:,[0,2,1]]*V(1,1,-1)
def ring(part,kind,z,r,thick,tone,wide=None,at=(0,0)):
    a=np.linspace(0,2*np.pi,25); p=np.stack([at[0]+r*np.cos(a),at[1]+r*np.sin(a),np.full(25,z)],1)
    tube(part,kind,p,thick,tone,8,wide,lambda q:V(q[0]-at[0],q[1]-at[1],0),1.)
# ---- hand: closed round a bar that runs along Z, thumb side forward ----
GLOVE,PAD,PLATE='6a645c','33343a','d0682f'
def ang(d,r,z): return (r*np.cos(np.radians(d)),r*np.sin(np.radians(d)),z)
# Two grips share the same closed fingers. "along": the forearm trails back beside the bar, as in a thrust.
# "across": the forearm meets the bar square on, as in a block. The shader bends the wrist from there.
def folds(p):
    back=np.clip((p[...,0]-.045)*60,0,1)*np.clip((p[...,2]+.03)*40,0,1)
    seam=np.exp(-(((p[...,1]+.004)%.0145-.00725)/.0011)**2)
    crease=np.sin(p[...,2]*330+p[...,1]*140+2*np.sin(p[...,1]*90))*np.clip((p[...,2]-.062)*40,0,1)
    knuckle=np.sin(np.arctan2(p[...,1],p[...,0])*34)*(np.hypot(p[...,0],p[...,1])<.060)*np.clip((-.008-p[...,1])*80,0,1)
    # Creases that keep the thick fingers apart
    apart=sum(np.exp(-((p[...,2]-z)/.0030)**2) for z in (-.0495,-.0105,.0278))*np.clip((.084-np.hypot(p[...,0],p[...,1]))*90,0,1)*np.clip((.016-p[...,1])*60,0,1)
    return -.0052*apart-.0020*seam*back+.0014*crease+.0005*knuckle+fine(p)
fine=lambda p:.0004*np.sin(p[...,0]*900)*np.sin(p[...,1]*900)*np.sin(p[...,2]*900)
def mirror(src,dst):
    for k,l in OUT[src].items():
        for P,N,C,u,F in l:
            u=u.copy(); OUT.setdefault(dst,{}).setdefault(k,[]).append((P*V(-1,1,1),N*V(-1,1,1),C,u,F[:,::-1]))
def hand(name,wr,pads,thumb,plate):
    H=Body(); G=Body(); wr=V(*wr)
    for z,s,k in ((-.0690,1.,0),(-.0300,1.05,-6),(.0090,1.,-14),(.0465,.93,-24)):
        a=ang(0+k,.0555,z+.004); b=ang(-68+k*.6,.0505,z-.003); c=ang(-150+k*.3,.0395,z-.001); d=ang(-214,.0345,z+.001)
        H.cone("x",a,b,.0226*s,.0212*s,GLOVE,.005); H.cone("x",b,c,.0212*s,.0196*s,GLOVE,.004); H.cone("x",c,d,.0196*s,.0168*s,PAD,.004)
        # Flesh swells between the joints
        for p,q,w in ((a,b,.0245*s),(b,c,.0228*s)): H.cone("x",tuple(V(*p)*.68+V(*q)*.32),tuple(V(*p)*.36+V(*q)*.64),w,w,GLOVE,.006)
        H.ball("x",ang(k+4,.0575,z+.006),(.0230,.0215,.0212),GLOVE,.006)
        H.cone("x",a,tuple(wr*.62+V(*a)*.38),.0252,.0335,GLOVE,.012)
        for p,q,rr in ((a,b,.0245*s),(b,c,.0228*s)):
            # Rubber pads sit in the skin of each finger segment, on its outer side
            m=(V(*p)+V(*q))/2; o=V(m[0],m[1],0)/np.hypot(m[0],m[1]); t=(V(*q)-V(*p))/np.linalg.norm(V(*q)-V(*p)); m=m+o*(rr-.0002)
            G.cone("x",tuple(m-t*.0075),tuple(m+t*.0075),.0048,.0048,'45474c',.002)
    mid=V(.053,-.010,-.006); h=(wr-mid)/np.linalg.norm(wr-mid)
    H.cone("x",tuple(mid+h*.03),tuple(wr),.0450,.0520,GLOVE,.016)
    # Heel of the thumb, and the meat along the little-finger side
    H.ball("x",pads,(.036,.039,.039),GLOVE,.014)
    # Fills the hollow between the thumb and the wrist
    p=(V(*pads)+wr)/2; H.ball("x",tuple(p),(.0415,.0415,.0415),GLOVE,.018)
    heel=mid+h*.045+V(0,-.012,.020) if h[2]>.5 else mid+h*.045+V(0,-.006,.026)
    H.ball("x",tuple(heel),(.034,.036,.035),GLOVE,.016)
    r=(.0308,.0260,.0230,.0191)
    for a,b,p,q in zip(thumb[:-1],thumb[1:],r[:-1],r[1:]): H.cone("x",a,b,p,q,GLOVE,.007)
    H.ball("x",thumb[-1],(.0204,.0170,.0204),PAD,.004)
    # Gauntlet: carries on past the wrist and up inside the cuff
    H.cone("x",tuple(wr),tuple(wr+h*.075),.0520,.0575,PAD,.010)
    G.block("x",plate,(.0055,.019,.019),PLATE,.005,.004); G.block("x",(plate[0]+.0055,plate[1],plate[2]),(.003,.011,.011),PAD,.002,.003)
    solid(name,CLOTH,H,.0019,7000,relief=folds); solid(name,PAINT,G,.0015,1800,near=[H])
    mirror(name,name.replace("_r","_l")); print("WRIST",name,wr.round(4),h.round(4))
hand("hand_r",(.076,.036,.098),(.056,.028,.036),((.058,.034,.040),(.045,.044,-.004),(.016,.0420,-.036),(-.009,.034,-.052)),(.1045,.010,.036))
hand("hand_r_x",(.070,.100,.004),(.057,.044,-.018),((.060,.062,-.012),(.044,.052,-.040),(.016,.0420,-.058),(-.009,.033,-.056)),(.1065,.042,-.002))
# ---- forearm: from the wrist at the origin back along +Z, past the edge of the screen ----
# Preserve reach and hand sockets. Build up behind the gauntlet, then
# taper from the mass of the outer forearm into the elbow.
A=Body()
A.cone("x",(0,0,.022),(0,0,.13),.064,.073,'6f7a80',.004)
A.cone("x",(0,0,.13),(0,0,.29),.073,.092,'6f7a80',.024)
A.cone("x",(0,0,.29),(0,0,.405),.092,.083,'6f7a80',.022)
A.cone("x",(0,0,.405),(0,0,.85),.083,.091,'6f7a80',.019)
A.ball("x",(.009,.004,.265),(.089,.086,.150),'6f7a80',.021)
A.block("x",(0,0,-.07),(.12,.12,.106),'6f7a80',.001,.001,cut=True)
def sleeve(p):
    z=p[...,2]; t=np.arctan2(p[...,1],p[...,0]); return (.0019*np.sin(z*95+1.7*np.sin(t*2)+.8*np.sin(z*23))+.0019*(1-2*np.abs(np.sin(z*88+2.2*np.sin(t+1.)+.7*np.sin(t*3)))))*np.clip((z-.07)*12,0,1)
solid("arm",CLOTH,A,.0036,8000,relief=sleeve)
a=np.linspace(0,2*np.pi,49); g=np.linspace(.04,.12,400); band=[]
for q in a:
    # The band sits on the sleeve wherever the muscle puts it
    d=A.dist(np.stack([g*np.cos(q),g*np.sin(q),np.full(400,.215)],1)); w=g[np.argmax(d>0)]+.0012; band.append((w*np.cos(q),w*np.sin(q),.215))
tube("arm",CLOTH,band,.0036,'b9581f',8,.015,lambda q:V(q[0],q[1],0),1.)
ring("arm",PAINT,.036,.0660,.0060,'3b3e42',.006); ring("arm",PAINT,.053,.0693,.0061,'9aa3a8',.011); ring("arm",PAINT,.074,.0713,.0051,PLATE,.006)
D=Body(); D.block("x",(0,.0830,.128),(.026,.010,.040),'34383d',.006); D.block("x",(0,.0920,.122),(.0205,.006,.028),'0c1418',.002,cut=True)
D.block("x",(0,.0760,.128),(.031,.006,.022),'34383d',.004); solid("pad",PAINT,D,.0016,1400)
E=Body(); E.block("x",(0,.0865,.122),(.0190,.001,.0265),'1f8f9c',.0008); solid("pad",GLOW,E,.0012,200)
for i in range(4):
    q=.014-.0*i; E2=Body(); E2.block("x",(-.004+.003*(i%2),.0878,.104+.011*i),(.012-.003*(i%2),.0006,.0018),'8ffcf0',.0004); solid("pad",GLOW,E2,.0009,60)
# ---- spear ----
bend=lambda z:(.0045*np.sin(z*5.1+.6)+.002*np.sin(z*13),.004*np.sin(z*4.3+2.)-.003)
base=V(*bend(0.)); at=lambda z:tuple(V(*bend(z))-base)
S=Body(); zs=np.linspace(.66,-1.04,30); rad=lambda z:.0185-.0022*(.66-z)/1.7
for a,b in zip(zs[:-1],zs[1:]): S.cone("x",(*at(a),a),(*at(b),b),rad(a),rad(b),'c79a72',.004)
for z,t in ((.37,1.2),(-.27,3.9),(-.52,.4),(-.76,2.4)):
    c=at(z); S.ball("x",(c[0]+.012*np.cos(t),c[1]+.012*np.sin(t),z),(.010,.010,.013),'8b6248',.012)
S.ball("x",(*at(.655),.655),(.0215,.0215,.022),'7a5340',.01)
def bark(P,N,C):
    # Peeled where hands and lashings go, bark left on in ragged patches
    t=np.arctan2(P[:,1],P[:,0]); e=np.sin(P[:,2]*17)+.7*np.sin(P[:,2]*41+t*2)+.5*np.sin(t*3+P[:,2]*9); m=np.clip((e-.2)*2.5,0,1)*(P[:,2]>-.86)
    return C*(1-m[:,None])+col('74503f')*m[:,None]
solid("spear",WOOD,S,.0028,5200,paint=bark,relief=lambda p:.0008*np.sin(np.arctan2(p[...,1],p[...,0])*7+p[...,2]*20))
tip=at(-1.02)
B=Body(); B.ball("x",(tip[0],tip[1],-1.19),(.056,.0145,.225),'76838b',.004); B.ball("x",(tip[0],tip[1],-1.02),(.021,.0135,.07),'66727a',.012)
r2=np.random.default_rng(3)
for m in (1,-1):
    for i in range(9):
        z=-1.055-.036*i; w=.056*np.sqrt(max(0,1-((z+1.19)/.225)**2))
        for f in (1,-1): B.ball("x",(tip[0]+m*(w+.004+r2.uniform(-.002,.003)),tip[1]+f*.0195,z+r2.uniform(-.006,.006)),(.025,.0142,.0225),'76838b',.0015,cut=True)
        B.ball("x",(tip[0]+m*(w+.0095),tip[1],z+r2.uniform(-.008,.008)),(.011,.02,.010),'76838b',.001,cut=True)
for i in range(7): B.ball("x",(tip[0]+r2.uniform(-.012,.012),tip[1]+(1 if i%2 else -1)*.0262,-1.08-.042*i),(.026,.0155,.027),'76838b',.001,cut=True)
solid("spear",STONE,B,.0023,1700,flat=True,paint=lambda P,N,C:C*(1.+1.1*np.clip((np.abs(P[:,0]-tip[0])/(.056*np.sqrt(np.clip(1-((P[:,2]+1.19)/.225)**2,.02,1)))-.62)*2.6,0,1))[:,None])
tube("spear",CORD,helix(-.925,-1.045,.0205,15,at),.0044,'c9b98a')
for a0 in (0.,np.pi): tube("spear",CORD,[(tip[0]+.0225*np.cos(a0+u*2.6),tip[1]+.0235*np.sin(a0+u*2.6),-.95-.12*u) for u in np.linspace(0,1,14)],.0042,'d8c897')
for s in (1,-1): tube("spear",CORD,[(tip[0]+.02*s,tip[1]-.012-.055*u**1.4,-.93+.02*np.sin(u*3)*s+.02*u) for u in np.linspace(0,1,9)],.0034,'c9b98a')
# Two hides follow the shaft's bend. Local +Z runs toward the butt.
for center in (.20,-.50):
    tube("spear",CLOTH,helix(center+.12,center-.12,.0205,10,at,18),.0030,'6a3a24',8,.0145,lambda q:V(q[0]-at(q[2])[0],q[1]-at(q[2])[1],0))
    for edge in (-1,1):
        tube("spear",CORD,helix(center+edge*.118,center+edge*.14,.0216,4,at),.0032,'c9b98a')
tube("spear",CLOTH,[(tip[0]-.019-.012*u,tip[1]-.006-.085*u,-.90+.035*np.sin(u*2.4)) for u in np.linspace(0,1,9)],.0016,'c65a22',6,.010,lambda q:V(1,0,.3))
# ---- sling: a forked branch, grip at the origin, fork up ----
Q=Body(); Q.cone("x",(.004,-.105,.004),(0,-.02,0),.0175,.0165,'b98a66',.004); Q.cone("x",(0,-.02,0),(0,.068,-.002),.0165,.0205,'b98a66',.01)
TIPS={}
for m,x1,y1,x2,y2 in ((1,.050,.118,.066,.196),(-1,.044,.124,.063,.190)):
    Q.cone("x",(0,.062,0),(m*x1,y1,0),.0175,.0145,'b98a66',.016); Q.cone("x",(m*x1,y1,0),(m*x2,y2,.002),.0145,.0118,'b98a66',.01); TIPS[m]=(m*x2*.985,y2-.016,.002)
Q.ball("x",(-.016,.042,.006),(.009,.013,.009),'8b6248',.01); Q.ball("x",(.004,-.105,.004),(.020,.013,.020),'7a5340',.008)
def bark2(P,N,C):
    e=np.sin(P[:,1]*38+P[:,0]*50)+.8*np.sin(P[:,1]*90+P[:,0]*70+P[:,2]*120); m=np.clip((e-.1)*2.5,0,1)*(P[:,1]>.05); return C*(1-m[:,None])+col('74503f')*m[:,None]
solid("sling",WOOD,Q,.0022,3600,'y',paint=bark2)
hy=lambda y0,y1,r,n,c=(0,0):np.stack([c[0]+r*np.cos(np.linspace(0,2*np.pi*n,14*n+1)),np.linspace(y0,y1,14*n+1),c[1]+r*np.sin(np.linspace(0,2*np.pi*n,14*n+1))],1)
tube("sling",CLOTH,hy(-.085,.035,.0190,7),.0028,'6a3a24',8,.011,lambda q:V(q[0],0,q[2]))
tube("sling",CORD,hy(.036,.056,.0208,4),.0032,'c9b98a')
for m in (1,-1): tube("sling",CORD,hy(TIPS[m][1]-.010,TIPS[m][1]+.010,.0148,4,(TIPS[m][0],TIPS[m][2])),.0030,'c9b98a')
PCH=Body(); PCH.ball("x",(0,0,.006),(.030,.021,.013),'7a4630',.003); PCH.ball("x",(0,0,-.012),(.025,.017,.018),'5a3020',.003,cut=True); solid("pouch",CLOTH,PCH,.0016,900)
PB=Body(); PB.ball("x",(0,0,-.006),(.0185,.0165,.0175),'76838b',.003)
for i in range(9):
    d=r2.normal(size=3); d/=np.linalg.norm(d); PB.ball("x",tuple(V(0,0,-.006)+d*.036),(.020,.020,.020),'76838b',.002,cut=True)
solid("pebble",STONE,PB,.0018,420,flat=True)
tube("strand",CORD,[(0,0,z) for z in np.linspace(0,-1,9)],.0042,'d8c897',8,end=1.)
# ---- grader: powered earth blade on a pole ----
T=Body(); zs=np.linspace(.62,-.62,16)
for a,b in zip(zs[:-1],zs[1:]): T.cone("x",(.003*np.sin(a*6),0,a),(.003*np.sin(b*6),0,b),.0195,.0195,'c79a72',.004)
solid("grader",WOOD,T,.003,3000,paint=lambda P,N,C:C*np.where(np.sin(P[:,2]*23+P[:,0]*60)>.55,.62,1.)[:,None])
for z in (.10,-.36): tube("grader",CLOTH,helix(z+.09,z-.09,.0215,8,n=18),.0028,'6a3a24',8,.0135,lambda q:V(q[0],q[1],0))
J=Body(); J.cone("x",(0,0,-.55),(0,0,-.70),.0285,.0285,'5b646b',.003); J.block("x",(0,.040,-.60),(.030,.020,.055),'c8612a',.006,.004); J.block("x",(0,-.010,-.715),(.055,.030,.022),'4a5258',.006,.004)
for i in range(4): J.block("x",(0,.061,-.565-.02*i),(.024,.004,.004),'c8612a',.001,cut=True)
solid("grader",PAINT,J,.0024,3200)
BL=Body(); BL.block("x",(0,-.065,-.752),(.172,.088,.0075),'97a4ab',.004,.003,rot=.30)
for x in (-.12,-.04,.04,.12): BL.block("x",(x,-.055,-.742),(.006,.07,.011),'6b767d',.003,.004,rot=.30)
BL.block("x",(0,.020,-.727),(.176,.010,.013),'c8612a',.004,.003,rot=.30); solid("grader",PAINT,BL,.0030,3400)
ED=Body(); ED.block("x",(0,-.151,-.7785),(.173,.006,.0060),'63f0e0',.003,rot=.30); ED.block("x",(0,.0605,-.660),(.020,.0025,.004),'63f0e0',.001); solid("grader",GLOW,ED,.0026,700)
for s in (1,-1): tube("grader",CLOTH,[(s*(.022+.03*np.sin(u*np.pi)+.05*u),.03-.03*u,-.64-.09*u) for u in np.linspace(0,1,12)],.0052,'222428')
for z in (-.55,-.68): ring("grader",PAINT,z,.030,.004,'8f9aa1',.006)
# ---- cutter: ship's plasma torch; the beam leaves along -Z from the origin ----
C1=Body(); C1.block("x",(0,-.004,-.095),(.030,.036,.092),'a7b1b5',.011,.004); C1.block("x",(0,-.030,-.020),(.022,.022,.03),'a7b1b5',.01,.01)
C1.block("x",(0,.034,-.10),(.020,.010,.06),'33383d',.004,.003)
for i in range(6): C1.block("x",(.031,.006,-.058-.017*i),(.006,.019,.0042),'222428',.001,.0015,pair=True,cut=True)
C1.cone("x",(0,0,-.17),(0,0,-.225),.031,.027,'4a5258',.003); C1.cone("x",(0,0,-.225),(0,0,-.275),.022,.026,'33383d',.003); C1.cone("x",(0,0,-.262),(0,0,-.30),.016,.018,'111315',.001,cut=True)
solid("cutter",PAINT,C1,.0020,6500)
O=Body(); O.block("x",(0,.018,-.045),(.0335,.021,.040),'d0682f',.009,.004); O.block("x",(0,-.030,-.142),(.0330,.012,.032),'d0682f',.006,.004); solid("cutter",PAINT,O,.0022,1800,near=[C1])
GR=Body(); GR.cone("x",(0,-.045,-.040),(0,-.152,-.008),.0205,.0195,'3a3c40',.004); GR.block("x",(0,-.158,-.006),(.022,.009,.026),'33383d',.005,.004)
solid("cutter",CLOTH,GR,.0024,1600,'y',relief=lambda p:.0012*np.sin(p[...,1]*420))
TG=Body(); TG.cone("x",(0,-.040,-.078),(0,-.070,-.082),.0055,.005,'d0682f',.003); solid("cutter",PAINT,TG,.0018,200)
tube("cutter",CLOTH,[(0,-.052-.048*u,-.092-.018*np.sin(u*np.pi)+.056*u**2) for u in np.linspace(0,1,14)],.0042,'33383d')
tube("cutter",CLOTH,[(-.020-.022*np.sin(u*np.pi),-.02-.12*u,.004+.028*np.sin(u*np.pi)-.004*u) for u in np.linspace(0,1,16)],.0055,'222428')
L=Body(); L.block("x",(.0315,-.028,-.082),(.0022,.004,.024),'63f0e0',.001,pair=True); L.cone("x",(0,0,-.263),(0,0,-.268),.0135,.0135,'63f0e0',.001); solid("cutter",GLOW,L,.0014,700)
ring("cutter",PAINT,-.276,.0225,.0042,'8f9aa1',.005); ring("cutter",PAINT,-.176,.0325,.003,'8f9aa1',.004)
# Mk II bolts on: focusing coils, two prongs and a fatter power cell
for z in (-.236,-.249,-.262): ring("cutter_mk2",PAINT,z,.0275,.0042,'d99a3c')
M2=Body(); M2.cone("x",(.030,.0,-.215),(.021,0,-.335),.0065,.0042,'8f9aa1',.003,True); M2.block("x",(0,.056,-.085),(.017,.012,.045),'33383d',.005,.003); solid("cutter_mk2",PAINT,M2,.0018,1500)
M3=Body(); M3.block("x",(0,.069,-.085),(.010,.0025,.036),'ffb347',.001); M3.ball("x",(.021,0,-.334),(.005,.005,.008),'63f0e0',.001,True); solid("cutter_mk2",GLOW,M3,.0014,500)
J={}
tri=0
for part,ks in OUT.items():
    J[part]={}
    for k,l in ks.items():
        n=0; F=[]
        for P,N,C,u,f in l: F.append(f+n); n+=len(P)
        P,N,C,u=(np.concatenate([q[i] for q in l]) for i in range(4)); F=np.concatenate(F); tri+=len(F)
        J[part][k]={"p":P.round(5).ravel().tolist(),"n":N.round(3).ravel().tolist(),"c":C.round(4).ravel().tolist(),"u":u.round(5).ravel().tolist(),"i":F[:,::-1].ravel().tolist()}
json.dump(J,open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"arms.json"),'w')); print("MODEL",len(J),"parts",tri,"tris",{p:sum(len(q[4]) for l in k.values() for q in l) for p,k in OUT.items()},"TIPS",TIPS)
