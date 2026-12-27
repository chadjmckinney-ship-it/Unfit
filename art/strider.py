import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
# The Basin's Keeper: a walking outcrop. Slate grown up through its back, moss on whatever faces the
# sky, four pillars that end in ringed hooves, and torn fans either side of a long plated skull.
# Sculpted at quarter size so the shared tools behave, then scaled up by BIG on the way out.
BIG=4.
HIDE,DEEP,BELLY,SHIN,HORN,SLATE,PALE,MOSS,MOSS2,BONE,WEB,MAW='6b8f97','456069','b39a7e','3a4c57','232d36','65747c','93a1a5','4f9a7c','2f6b52','cfc3a6','7d4a4e','4a2530'
bones=[["body",-1,[0,1.1,.15]],["chest",0,[0,1.13,-.2]],["neck",1,[0,1.28,-.5]],["neck2",2,[0,1.55,-.68]],["head",3,[0,1.86,-.9]],["jaw",4,[0,1.835,-.93]],
 ["tail1",0,[0,1.16,.62]],["tail2",6,[0,1.02,.8]],["tail3",7,[0,.8,.9]]]
F1,F2,F3=(.2,1.12,-.36),(.25,.82,-.25),(.26,.43,-.375); H1,H2,H3=(.19,1.09,.34),(.25,.82,.2),(.262,.49,.46)
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones)
    bones+=[["f%s1"%s,1,f(F1)],["f%s2"%s,n,f(F2)],["f%s3"%s,n+1,f(F3)],["h%s1"%s,0,f(H1)],["h%s2"%s,n+3,f(H2)],["h%s3"%s,n+4,f(H3)],["f%s4"%s,n+2,[m*.26,.125,-.376]],["h%s4"%s,n+5,[m*.262,.125,.384]]]
names=[b[0] for b in bones]
B=Body()
# Trunk: tall over the shoulders, a long rib cage, sloping away to a narrow rump
B.ball("chest",(0,1.14,-.24),(.25,.29,.34),HIDE)
B.cone("chest",(0,1.3,-.3),(0,1.24,.05),.13,.13,HIDE,.12)
B.cone("body",(0,1.12,-.1),(0,1.09,.4),.25,.215,HIDE,.12)
B.ball("body",(0,1.13,.42),(.185,.2,.22),HIDE,.1)
B.cone("chest",(0,1.0,-.38),(0,.97,-.1),.13,.16,BELLY,.12)
B.cone("body",(0,.97,-.1),(0,.985,.36),.165,.15,BELLY,.1)
for i in range(6):
    z=-.2+i*.095; r=1-abs(i-2)*.05
    for a,b in (((.17*r,1.3),(.245*r,1.12)),((.245*r,1.12),(.19*r,.93))): B.cone("body" if z>-.08 else "chest",(a[0],a[1],z),(b[0],b[1],z+.03),.014,.018,HIDE,.05,True)
# Front pillars: shoulder blade, forearm, wrist, long shin
B.ball("chest",(.17,1.17,-.34),(.1,.2,.15),HIDE,.08,True)
B.cone("f*1",F1,F2,.135,.092,HIDE,.09,True)
B.cone("f*2",F2,(.257,.62,-.3),.092,.075,HIDE,.06,True)
B.cone("f*2",(.257,.62,-.3),F3,.075,.052,HIDE,.05,True)
B.ball("f*2",(.272,.73,-.27),(.06,.13,.075),HIDE,.06,True)
B.ball("f*2",(.25,.83,-.2),(.05,.06,.045),DEEP,.05,True)
# Back pillars: haunch, calf, hock, long shin
B.ball("body",(.13,1.14,.4),(.11,.17,.17),HIDE,.08,True)
B.ball("h*1",(.185,1.03,.31),(.115,.2,.17),HIDE,.09,True)
B.cone("h*1",H1,H2,.14,.095,HIDE,.09,True)
B.cone("h*2",H2,(.257,.66,.33),.095,.07,HIDE,.07,True)
B.cone("h*2",(.257,.66,.33),H3,.068,.047,HIDE,.05,True)
B.cone("h*2",(.257,.7,.37),(.262,.52,.5),.034,.024,HIDE,.04,True)
B.ball("h*1",(.262,.83,.155),(.055,.06,.045),DEEP,.05,True)
for leg,x,y,z,tz in (("f",.26,.43,-.375,-.385),("h",.262,.49,.46,.375)):
    b=leg+"*3"
    B.ball(b,(x,y,z),(.062,.078,.066),HIDE,.04,True)
    B.cone(b,(x,y,z),(x,.13,tz+.012),.05,.043,SHIN,.05,True)
    B.cone(b,(x,y-.08,z+.045),(x,.16,tz+.055),.02,.018,SHIN,.03,True)
    B.ball(b,(x,.135,tz+.01),(.056,.034,.056),SHIN,.03,True)
    # Hoof: a flared bell, ringed, split into three
    b=leg+"*4"
    B.cone(b,(x,.105,tz),(x,.012,tz-.006),.056,.084,HORN,.008,True)
    B.block(b,(x,-.06,tz),(.14,.06,.14),HORN,.002,.004,True,cut=True)
    for dx,dz in ((.03,-.075),(-.03,-.075)): B.block(b,(x+dx,.03,tz+dz),(.004,.055,.035),HORN,.001,.006,True,cut=True)
# Neck and skull
B.cone("chest",(0,1.22,-.36),(0,1.3,-.52),.19,.145,HIDE,.12)
B.cone("neck",(0,1.28,-.48),(0,1.55,-.68),.15,.095,HIDE,.1)
B.cone("neck2",(0,1.55,-.68),(0,1.86,-.9),.095,.07,HIDE,.05)
B.cone("neck",(0,1.2,-.5),(0,1.47,-.72),.075,.05,BELLY,.07)
B.cone("neck2",(0,1.47,-.72),(0,1.78,-.92),.05,.035,BELLY,.05)
B.ball("head",(0,1.875,-.94),(.088,.085,.125),HIDE,.05)
B.cone("head",(0,1.875,-1.0),(0,1.825,-1.2),.07,.045,HIDE,.05)
B.cone("head",(0,1.825,-1.2),(0,1.795,-1.26),.047,.034,SLATE,.03)
B.cone("head",(.062,1.925,-1.08),(.085,1.945,-.86),.024,.028,SLATE,.02,True)
EYES=((.086,1.892,-1.03,.03),(.09,1.902,-.945,.021))
for x,y,z,r in EYES:
    B.ball("head",(x-.012,y,z),(r*1.1,r*1.25,r*1.45),DEEP,.02,True); B.ball("head",(x+.014,y,z),(r*.75,r*.7,r),DEEP,.01,True,cut=True)
B.cone("tail1",(0,1.17,.58),(0,1.02,.8),.085,.05,HIDE,.08)
B.cone("tail2",(0,1.02,.8),(0,.8,.9),.05,.034,HIDE,.03)
B.cone("tail3",(0,.8,.9),(0,.6,.93),.034,.022,DEEP,.03)
# Six lights down each flank sit in shallow pits
def flank(y,z):
    x=np.linspace(.5,.05,2001); return x[np.argmax(B.dist(np.stack([x,x*0+y,x*0+z],-1))<0)]
GLOW=[]
for i in range(6):
    z=-.2+i*.105; y=1.2+.02*np.sin(i*1.3)-.008*i; x=flank(y,z); GLOW.append((x,y,z))
for i,(x,y,z) in enumerate(GLOW): B.ball("chest" if z<-.08 else "body",(x+.004,y,z),(.014,.022,.042),DEEP,.014,True,cut=True)
def folds(p):
    x,y,z=p[...,0],p[...,1],p[...,2]
    neck=np.clip((-z-.42)*8,0,1)*np.clip((y-1.2)*6,0,1); leg=np.clip((.95-y)*5,0,1)*np.clip((y-.2)*8,0,1)
    return .0035*neck*np.sin((y*.8-z*.6)*95+3*np.sin(x*17))+.0022*leg*np.sin(y*88+2.5*np.sin(z*23+x*11))+.0022*np.sin(x*41+3*np.sin(z*13))*np.sin(y*37+z*29)*np.sin(z*47)
J=Body()
J.cone("jaw",(0,1.835,-.96),(0,1.785,-1.16),.05,.034,BELLY,.04)
J.cone("jaw",(0,1.785,-1.16),(0,1.765,-1.225),.034,.026,SLATE,.02)
# Slate: tilted slabs shingled down the spine, broken along their tops, tallest over the shoulder
S=Body(); r2=np.random.default_rng(11)
def slab(bone,x,y,z,w,h,t,lean):
    S.block(bone,(x,y,z),(w,h,t),SLATE,.005,.002,rot=lean)
def broken(bone,x,y,z,w,h,t,lean):
    # A slab with a snapped top: three uprights of different height, flush at the face
    cuts=np.sort(r2.uniform(-.5,.5,2)); edges=[-1,cuts[0],cuts[1],1]; tall=r2.permutation([1.,.82,.62])
    if abs(x)<.03: tall=np.array([.7,1.,.78]) if r2.random()<.5 else np.array([.8,1.,.62])
    for a,b,g in zip(edges,edges[1:],tall):
        hh=h*g*r2.uniform(.94,1.06); slab(bone,x+(a+b)/2*w,y+np.cos(lean)*(hh-h)*.5+h*.0,z+np.sin(lean)*(hh-h)*.5+r2.uniform(-.006,.006),(b-a)/2*w+.004,(h+hh)/2,t*r2.uniform(.85,1.15),lean+r2.uniform(-.04,.04))
for z,w,h,lean in ((-.485,.09,.13,.42),(-.385,.15,.225,.34),(-.265,.195,.29,.32),(-.14,.2,.265,.38),(-.02,.18,.2,.46),(.31,.165,.17,.55),(.42,.14,.14,.62),(.52,.1,.1,.72)):
    b="chest" if z<-.08 else "body"; broken(b,0,B.top(z)+h*.52,z,w,h,.026,lean)
for z,x,h in ((-.36,.19,.12),(-.22,.215,.14),(-.08,.21,.12),(.06,.19,.1),(.2,.185,.11),(.35,.17,.09)):
    for m in (1,-1):
        zz=z+m*.022; y=np.linspace(1.6,.9,1401); y=y[np.argmax(B.dist(np.stack([y*0+m*x,y,y*0+zz],-1))<0)]
        broken("chest" if zz<-.08 else "body",m*x,y+h*.35,zz,.062,h,.02,.62)
# Up the nape, over the brow, and grown over the joints
for t_ in (.12,.34,.56,.78):
    p=V(0,1.28,-.5)*(1-t_)+V(0,1.86,-.9)*t_; r=.15*(1-t_)+.075*t_; p=p+V(0,.6,.8)*r*.95
    slab("neck" if t_<.46 else "neck2",0,p[1]+.01,p[2],.07-.03*t_,.075-.03*t_,.015,.42)
S.block("head",(0,1.957,-.96),(.056,.014,.11),SLATE,.005,.002,rot=-.12)
S.block("head",(0,1.93,-1.1),(.04,.012,.07),SLATE,.004,.002,rot=.25)
for m in (1,-1):
    for b,x,y,z,w,h in (("f",.262,.44,-.425,.045,.075),("h",.262,.51,.515,.032,.065)): S.ball(b+"lr"[m>0]+"3",(m*x,y,z),(w,h,.026),SLATE,.01)
    S.ball("h"+"lr"[m>0]+"1",(m*.262,.835,.125),(.05,.075,.04),SLATE,.01)
def chips(p):
    x,y,z=p[...,0],p[...,1],p[...,2]
    return -.0022*np.clip(np.sin(y*105+4*np.sin(x*9+z*13))*3-2,0,1)+.0016*np.sin(x*73+3*np.sin(y*31))*np.sin(y*57+z*41)-.001
def mossy(C,P,N,reach,lo):
    x,y,z=P.T; n=np.sin(x*31+2*np.sin(z*17))*np.sin(z*37+y*23)+.6*np.sin(x*83+z*61)*np.sin(y*71)
    m=np.clip((N[:,1]-lo)*2.2+n*.45,0,1)*reach; g=np.clip(.5+n*.6,0,1)[:,None]
    return C*(1-m[:,None])+(col(MOSS)*g+col(MOSS2)*(1-g))*m[:,None]
M=Model(names); al=[B,J,S]
for body,cell,faces,rel in ((B,.0075,24000,folds),(J,.0065,500,None),(S,.006,11000,chips)):
    P,N,F=skin(body,cell,faces,rel); C=tones(body,P,.03 if body is B else .018); x,y,z=np.abs(P[:,0]),P[:,1],P[:,2]
    if body is B:
        # Weathered hide: darker down the back, stained streaks running from the slate
        up=np.clip((y-1.12)*3.2,0,1)*(z>-.6); C=C*(1-.45*up[:,None])+col(DEEP)*.45*up[:,None]
        run=np.clip(np.sin(z*63+3*np.sin(z*19))*1.6-.5,0,1)*np.clip((y-.95)*3,0,1)*(z>-.5); C=C*(1-.4*run[:,None])+col(DEEP)*.4*run[:,None]
        low=np.clip((.6-y)/.3,0,1)*(y>.112); low=(low*low*(3-2*low))[:,None]*.85; C=C*(1-low)+col(SHIN)*low
        C*=(1+.1*np.sin(z*91+y*37)*np.sin(y*83+x*50)+.06*np.sin(x*140+z*120))[:,None]
        hoof=y<.105; C[hoof]=(col(HORN)+(col('6f6a60')-col(HORN))*np.clip(.09-y,0,1)[:,None]*6)[hoof]*(.85+.2*np.sin(y*330))[hoof,None]
        C=mossy(C,P,N,np.clip((y-1.12)*6,0,1)*np.clip((z+.75)*5,0,1)*.9,.62)
    elif body is S:
        d=np.clip(np.sin(y*105+4*np.sin(P[:,0]*9+z*13))*3-2,0,1); g=np.sin(P[:,0]*47+y*13)*np.sin(y*29+z*31)
        C=C*((1.05-.35*d+.18*g)[:,None]); e=np.clip((N[:,1]-.1)*.8,0,.45)[:,None]; C=C*(1-e)+col(PALE)*e
        C=mossy(C,P,N,np.where(z<-.62,.5,.95)*np.where(y>.95,1,.2),.3)
    A=shade(al,P,N); M.add(P,N,C*A[:,None],weights(body,P,names,.04 if body is B else .008),F,A,1 if body is S else 0)
# Torn fans: long ribs swept back from the skull with what is left of the skin between them
P=[];N=[];C=[];W=[];F=[]; head=M.one("head")
for m in (1,-1):
    ribs=[]
    for i in range(6):
        a=V(m*(.07+.004*i),1.945-.016*i,-.9+.012*i); L=(.36,.42,.42,.37,.3,.21)[i]; t=1.15-i*.31
        d=V(m*(.42+.1*i),np.sin(t),.62+.05*i); d/=np.linalg.norm(d); ribs.append((a,d*L))
        c=a+d*L*.5+V(0,.025,0); M.tufts([a],[d*L],[.011],[BONE],[SLATE],head[None],5,bend=[V(0,.022,0)])
    for i in range(5):
        (a,d),(a2,d2)=ribs[i],ribs[i+1]
        for s in (1,-1):
            rows=[]
            for j in range(7):
                v=j/6; edge=(.8,.5,.36,.46,.42,.3,.72)[j]*(1,.82,1.1,.7,.95)[i]; p0=a*(1-v)+a2*v; q0=(a+d)*(1-v)+(a2+d2)*v; row=[]
                for k in range(5):
                    u=k/4*edge; p=p0+(q0-p0)*u+V(0,.022*4*u*(1-u),0)-V(0,.018,0)*np.sin(np.pi*v)*u*2; row.append(len(P)); P.append(p)
                    c=col(WEB)*(1-u)+col(DEEP)*u; C.append(c*(.75+.35*np.sin(np.pi*v))); W.append(head)
                rows.append(row)
            nn=np.cross(P[rows[3][3]]-P[rows[3][0]],P[rows[5][1]]-P[rows[1][1]]); nn=nn/np.linalg.norm(nn); nn=nn*s
            for row in rows:
                for k in row: N.append(nn); P[k]=P[k]+nn*.0015
            for a_,b_ in zip(rows,rows[1:]):
                for k in range(4): F+=[[a_[k],a_[k+1],b_[k]],[b_[k],a_[k+1],b_[k+1]]]
P,N,F=np.array(P),np.array(N),np.array(F)
q=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',q,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]
M.add(P,N,np.array(C),np.array(W),F,None,1)
# Moss hanging in ropes: under the neck, along the belly line, off the slate and the tail
A=[];D=[];R=[];T=[];T2=[];X=[]
def hang(bone,p,l,r=.009): A.append(p);D.append(V(r2.uniform(-.015,.015),-l,r2.uniform(-.02,.03)));R.append(r);T.append(MOSS2 if r2.random()<.6 else MOSS);T2.append(MOSS if r2.random()<.5 else '7fb58c');X.append(M.one(bone))
def under(x,z,y0=.7,y1=1.9):
    y=np.linspace(y0,y1,1601); d=B.dist(np.stack([y*0+x,y,y*0+z],-1)); return y[np.argmax(d<0)] if (d<0).any() else None
for i in range(46):
    z=-.5-.4*r2.random(); x=r2.uniform(-.05,.05); y=under(x,z,1.05)
    if y: hang("neck" if z>-.67 else "neck2",V(x,y+.012,z),r2.uniform(.05,.15)*(1.1 if z>-.75 else .7))
for i in range(44):
    z=r2.uniform(-.34,.4); x=r2.uniform(-.13,.13); y=under(x,z)
    if y: hang("chest" if z<-.08 else "body",V(x,y+.012,z),r2.uniform(.03,.1),.008)
for i in range(26):
    t=r2.random(); p=V(0,.98,.82)*(1-t)+V(0,.6,.93)*t; a=r2.uniform(0,6.28); hang("tail2" if p[1]>.8 else "tail3",p+V(np.cos(a)*.03,0,np.sin(a)*.03),r2.uniform(.08,.17),.011)
M.tufts(A,D,R,T,T2,np.array(X),3)
for m in (1,-1):
    for i in range(6): u=i/5; a=V(m*(.012+.028*u),1.79+.02*u,-1.262+.09*u); M.spike("head",a,a+V(0,-.026,.004),.007,HORN,BONE,4)
M.P=[p*BIG for p in M.P]; M.T=[t*BIG for t in M.T]
here=os.path.dirname(os.path.abspath(__file__))
M.save(os.path.join(here,"strider.json"),[[n,p,[round(c*BIG,3) for c in at]] for n,p,at in bones])
print("MODEL glows",[[round(float(c)*BIG,2) for c in g] for g in GLOW],"eyes",[[round(c*BIG,3) for c in e] for e in EYES])
# What is left when you have taken everything. Same skeleton, so it lies the way the animal fell.
K=Body(); IVORY,OLD,DARK='ddd2b6','b7a681','4d4334'
def bone(at,a,b,r,knob=1.55,pair=True):
    a,b=V(*a),V(*b); K.cone(at,a,b,r,r*.92,IVORY,.02,pair)
    for q in (a,b): K.ball(at,q,(r*knob,r*knob*1.05,r*knob),OLD,.022,pair)
def vert(at,p,size,spine,lean,wing=.8):
    p=V(*p); K.ball(at,p,(size,size*.9,size*1.05),IVORY,.012); K.cone(at,p,p+V(0,spine,spine*lean),size*.55,size*.32,IVORY,.014)
    K.cone(at,p+V(size*.4,size*.2,0),p+V(size*(1.2+wing),size*.5,size*.5),size*.42,size*.25,OLD,.012,True)
for i in range(13):
    u=i/12; z=-.44+u*1.02; y=1.285+.03*np.sin(u*2.6)-.075*u; vert("chest" if z<-.08 else "body",(0,y,z),.031-.006*u,.13*(1-u)**1.3+.045,.55)
def run_of(pts,size,spine,at):
    # Neck and tail: bones close enough to touch, with a worn core holding the line together
    for i,p in enumerate(pts):
        u=i/(len(pts)-1); s=size[0]*(1-u)+size[1]*u; vert(at(i),p,s,spine*(1-.5*u),.8,.6)
        if i: K.cone(at(i),pts[i-1],p,s*.62,s*.6,OLD,.01)
neck=[V(0,1.285,-.44)*(1-u)+V(0,1.85,-.875)*u+V(0,-.02,.03)*np.sin(np.pi*u) for u in np.linspace(0,1,12)]
run_of(neck,(.042,.03),.045,lambda i:"chest" if i<1 else "neck" if i<6 else "neck2")
tail=[V(0,1.205,.57)*(1-u)+V(0,1.02,.8)*u for u in np.linspace(0,1,6)]+[V(0,1.02,.8)*(1-u)+V(0,.8,.9)*u for u in (.25,.5,.75,1)]+[V(0,.8-.05*k,.9+.008*k) for k in (1,2,3,4)]
run_of(tail,(.034,.012),.03,lambda i:"tail1" if i<6 else "tail2" if i<10 else "tail3")
# Ribs: ten pairs in long hoops, open underneath
for i in range(10):
    u=i/9; z=-.36+u*.66; y=1.28+.02*np.sin(u*2.6)-.05*u; w=.225*(1-.9*(u-.32)**2); d=(.4,.44,.46,.46,.45,.42,.38,.33,.27,.21)[i]; at="chest" if z<-.08 else "body"
    path=[V(.02,y,z),V(w*.62,y+.015,z+.012),V(w*.98,y-d*.28,z+.035),V(w*.98,y-d*.58,z+.06),V(w*.72,y-d*.86,z+.075),V(w*(.3 if i<6 else .55),y-d,z+.06)]
    for j,(a,b) in enumerate(zip(path,path[1:])): r=(.0135,.0145,.014,.0125,.0105)[j]; K.cone(at,a,b,r,r*.95,IVORY,.008,True)
K.cone("chest",(0,.86,-.33),(0,.83,-.02),.026,.018,OLD,.02)
# Blades and basin
K.ball("chest",(.185,1.18,-.33),(.018,.17,.085),IVORY,.02,True,rot=-.18); K.cone("chest",(.2,1.32,-.3),(.21,1.08,-.355),.012,.016,OLD,.015,True)
K.ball("body",(.115,1.2,.4),(.05,.085,.13),IVORY,.03,True,rot=.35); K.cone("body",(.13,1.12,.36),(.055,1.0,.47),.028,.022,IVORY,.03,True); K.cone("body",(.055,1.0,.47),(0,.985,.42),.02,.02,OLD,.02,True); K.ball("body",(.15,1.1,.36),(.026,.03,.03),DARK,.008,True,cut=True)
bone("f*1",F1,F2,.036); bone("f*2",(.25,.815,-.255),(.26,.445,-.372),.029); K.cone("f*2",(.252,.86,-.2),(.262,.52,-.325),.018,.009,OLD,.02,True)
bone("h*1",H1,H2,.038); bone("h*2",(.25,.81,.205),(.262,.5,.452),.031); K.cone("h*2",(.27,.79,.235),(.275,.56,.42),.011,.009,OLD,.012,True); K.ball("h*1",(.252,.83,.16),(.026,.032,.018),OLD,.008,True)
K.cone("h*3",(.262,.5,.47),(.262,.54,.52),.024,.017,OLD,.02,True)
for leg,x,y,z,tz in (("f",.26,.43,-.375,-.385),("h",.262,.49,.46,.375)):
    b=leg+"*3"; bone(b,(x,y-.02,z),(x,.15,tz+.012),.026,1.5)
    b=leg+"*4"; K.cone(b,(x,.125,tz+.008),(x,.075,tz-.006),.03,.034,OLD,.012,True); K.cone(b,(x,.09,tz),(x,.012,tz-.006),.052,.08,HORN,.006,True)
    K.block(b,(x,-.06,tz),(.14,.06,.14),HORN,.002,.004,True,cut=True)
    for dx in (.03,-.03): K.block(b,(x+dx,.03,tz-.075),(.005,.055,.035),HORN,.001,.006,True,cut=True)
# Skull: a long lantern with four empty windows a side
K.ball("head",(0,1.885,-.925),(.072,.066,.1),IVORY,.04); K.cone("head",(0,1.88,-1.0),(0,1.828,-1.2),.054,.034,IVORY,.05); K.cone("head",(0,1.828,-1.2),(0,1.8,-1.255),.036,.026,OLD,.02)
K.cone("head",(.042,1.922,-1.1),(.07,1.935,-.9),.017,.02,IVORY,.035,True); K.cone("head",(.05,1.85,-1.09),(.07,1.86,-.91),.013,.015,IVORY,.03,True)
for x,y,z,r in EYES: K.ball("head",(x,y,z),(.062,r*1.12,r*1.3),DARK,.006,True,cut=True)
K.ball("head",(.034,1.853,-1.165),(.02,.013,.032),DARK,.006,True,cut=True); K.ball("head",(.052,1.872,-1.095),(.02,.014,.024),DARK,.006,True,cut=True); K.ball("head",(0,1.86,-.79),(.024,.024,.04),DARK,.01,cut=True)
Q=Body(); Q.cone("jaw",(.066,1.85,-.9),(.05,1.812,-1.03),.016,.017,IVORY,.015,True); Q.cone("jaw",(.05,1.812,-1.03),(.014,1.777,-1.2),.017,.014,IVORY,.015,True); Q.cone("jaw",(.014,1.777,-1.2),(0,1.768,-1.225),.014,.014,OLD,.012,True); Q.cone("jaw",(.066,1.85,-.9),(.068,1.888,-.9),.013,.01,IVORY,.012,True)
def worn(p):
    x,y,z=p[...,0],p[...,1],p[...,2]; return .0011*np.sin(x*90+3*np.sin(y*41))*np.sin(y*77+z*63)-.0012*np.clip(np.sin((x+y)*120+4*np.sin(z*30))*4-3,0,1)
M=Model(names); al=[K,Q]
for body,cell,faces in ((K,.0055,21000),(Q,.005,900)):
    P,N,F=skin(body,cell,faces,worn); C=tones(body,P,.008); x,y,z=P.T
    n=np.sin(x*37+2*np.sin(z*19))*np.sin(z*43+y*31)+.5*np.sin(y*97+x*71); g=np.clip(n*.9-.35,0,1)[:,None]*.5; C=C*(1-g)+col('8a7650')*g
    m=np.clip(np.sin(x*23+z*17)*np.sin(y*19-z*29)*2.2-1.1,0,1)[:,None]*.55*(y>.13)[:,None]; C=C*(1-m)+col(MOSS2)*m
    if body is K:
        for ex,ey,ez,r in EYES: C[np.linalg.norm((np.stack([np.abs(x),y,z],1)-V(ex-.012,ey,ez))/V(2.,1.12,1.3),axis=1)<r*1.02]*=.22
    A=shade(al,P,N); M.add(P,N,C*A[:,None],weights(body,P,names,.006),F,A)
for m in (1,-1):
    for i in range(6): u=i/5; a=V(m*(.012+.03*u),1.79+.022*u,-1.25+.1*u); M.spike("head",a,a+V(0,-.03,.004),.0075,OLD,BONE,4)
    for i,L in enumerate((.36,.2,.42,.12,.3,.17)):       # fan spines, some of them snapped
        a=V(m*(.06+.004*i),1.935-.016*i,-.9+.012*i); t_=1.15-i*.31; d=V(m*(.42+.1*i),np.sin(t_),.62+.05*i); d/=np.linalg.norm(d); M.tufts([a],[d*L],[.011],[BONE],[OLD],head[None],5,bend=[V(0,.022*L/.36,0)])
M.P=[p*BIG for p in M.P]; M.T=[t*BIG for t in M.T]
M.save(os.path.join(here,"strider_bones.json"),[[n,p,[round(c*BIG,3) for c in at]] for n,p,at in bones])
# The relay it is carrying, at full size: dented case, orange band, mast, dish and a torn bracket
R_=Body(); W_,O_,K_,G_='d9dee0','db603a','27323c','8a98a0'
R_.block("body",(0,.12,0),(.475,.36,.525),W_,.06,.01); R_.block("body",(0,.17,0),(.49,.1,.54),O_,.03,.004)
for x in (-.3,.3): R_.block("body",(x,.12,0),(.03,.385,.55),G_,.015,.004)
R_.block("body",(0,.02,-.53),(.26,.13,.03),K_,.02,.004)
for i in range(4): R_.block("body",(-.18+i*.12,.02,-.565),(.02,.1,.03),W_,.01,.004,cut=True)
R_.cone("body",(-.17,.62,.25),(.17,.62,.25),.028,.028,K_,.01)
for x in (-.17,.17): R_.cone("body",(x,.45,.25),(x,.62,.25),.028,.028,K_,.01)
R_.cone("body",(0,.45,0),(0,2.5,0),.055,.03,G_,.03); R_.cone("body",(0,.47,0),(0,.62,0),.12,.08,K_,.02)
for x in (-.5,.5): R_.cone("body",(x*.9,-.05,.2),(x*1.4,-.75,.45),.045,.03,K_,.03)
R_.cone("body",(.4,-.1,-.4),(.62,-.5,-.62),.03,.02,K_,.03); R_.cone("body",(.62,-.5,-.62),(.35,-.72,-.8),.02,.016,K_,.03)
R_.ball("body",(0,1.5,-.2),(.6,.6,.2),W_,.02); R_.ball("body",(0,1.5,-.36),(.58,.58,.27),W_,.01,cut=True)
R_.cone("body",(0,1.5,-.1),(0,1.5,-.62),.03,.02,G_,.02); R_.ball("body",(0,1.5,-.64),(.06,.06,.06),O_,.01)
M=Model(["body","a","b","c"]); P,N,F=skin(R_,.017,5200); C=tones(R_,P,.004); n=np.sin(P[:,0]*23+P[:,2]*17)*np.sin(P[:,1]*29+P[:,2]*11)
g=np.clip(n*1.6-.75,0,1)[:,None]*.6; C=C*(1-g)+col('5b5348')*g; A=shade([R_],P,N); M.add(P,N,C*A[:,None],np.tile([1.,0,0,0],(len(P),1)),F,A); M.save(os.path.join(here,"relay.json"),[["body",-1,[0,0,0]]]+[[n,0,[0,0,0]] for n in "abc"])
