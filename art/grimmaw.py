import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
# No ears, no nose, no fur, no dog's muzzle: a bone-faced wedge of a head slung low between huge
# shoulders, a lower jaw split into two that opens sideways, shingled armour and a club of a tail.
HIDE,DARK,PALE,FOOT,STONE,BONE,MAW='54485c','383040','8d6660','2a232c','6b665f','e6dabd','8a3244'
MASK='a89b86'
bones=[["body",-1,[0,.95,.2]],["chest",0,[0,1.0,-.25]],["neck",1,[0,1.06,-.58]],["head",2,[0,1.08,-.86]],["jawl",3,[-.17,1.02,-.95]],["jawr",3,[.17,1.02,-.95]],
 ["tail1",0,[0,.9,.7]],["tail2",6,[0,.8,1.08]],["tail3",7,[0,.7,1.42]]]
for s,m in (("l",-1),("r",1)):
    n=len(bones); bones+=[["f%s1"%s,1,[m*.34,.96,-.4]],["f%s2"%s,n,[m*.43,.55,-.25]],["f%s3"%s,n+1,[m*.4,.19,-.42]]]
    bones+=[["h%s1"%s,0,[m*.2,.84,.5]],["h%s2"%s,n+3,[m*.29,.52,.36]],["h%s3"%s,n+4,[m*.27,.26,.68]]]
names=[b[0] for b in bones]
B=Body()
# Barrel chest and a hump over the shoulders, falling away to narrow hips
B.ball("chest",(0,.94,-.28),(.38,.38,.46),HIDE)
B.ball("chest",(0,1.2,-.24),(.27,.23,.36),HIDE,.14)
B.cone("body",(0,.95,-.1),(0,.88,.48),.33,.2,HIDE,.14)
B.ball("body",(0,.86,.54),(.22,.21,.27),HIDE,.1)
B.cone("chest",(0,.7,-.45),(0,.74,.0),.2,.2,PALE,.1)
B.cone("body",(0,.76,-.05),(0,.79,.45),.2,.12,PALE,.1)
B.ball("f*1",(.31,1.03,-.38),(.19,.27,.23),HIDE,.08,True)
B.cone("f*1",(.36,.88,-.4),(.43,.56,-.26),.165,.115,HIDE,.06,True)
B.cone("f*2",(.43,.55,-.25),(.4,.2,-.42),.115,.1,DARK,.05,True)
B.ball("f*2",(.43,.38,-.34),(.12,.18,.125),DARK,.05,True)
B.cone("f*2",(.44,.57,-.24),(.47,.63,-.08),.07,.03,DARK,.04,True)
B.cone("h*1",(.17,.85,.5),(.28,.56,.39),.18,.12,HIDE,.08,True)
B.cone("h*2",(.29,.53,.37),(.27,.27,.67),.1,.06,DARK,.05,True)
B.cone("h*3",(.27,.26,.68),(.27,.09,.57),.06,.07,DARK,.04,True)
# Splayed feet: two blunt toes ahead, one behind, each with a hook
FEET=(("f",.4,-.5,1.25),("h",.27,.5,.95)); TOES=((-.6,-1.),(.6,-1.),(.15,.95))
for leg,x,z,w in FEET:
    b=leg+"*3"
    if leg=="f": B.cone(b,(x,.2,-.42),(x,.08,-.48),.1,.09,DARK,.04,True)
    B.ball(b,(x,.06,z),(.09*w,.062,.09*w),FOOT,.05,True)
    for tx,tz in TOES: B.cone(b,(x+tx*.05*w,.055,z+tz*.05*w),(x+tx*.12*w,.042,z+tz*.15*w),.05*w,.037*w,FOOT,.025,True)
B.cone("neck",(0,1.08,-.45),(0,1.1,-.92),.3,.21,HIDE,.12)
B.cone("neck",(0,.88,-.55),(0,.98,-.88),.18,.15,PALE,.09)
# Head: a broad flat wedge, wider than it is tall, hooked at the tip
B.ball("head",(0,1.12,-1.0),(.27,.14,.24),HIDE,.08)
B.cone("head",(.1,1.11,-1.08),(.045,1.09,-1.42),.14,.085,DARK,.07,True)
B.ball("head",(.205,1.08,-.98),(.09,.1,.13),HIDE,.05,True)
B.ball("head",(0,1.0,-1.24),(.13,.07,.27),MAW,.03,cut=True)
B.ball("head",(.2,1.135,-1.245),(.06,.045,.07),'0f0c14',.03,True,cut=True)
B.cone("tail1",(0,.92,.68),(0,.8,1.08),.15,.105,HIDE,.1)
B.cone("tail2",(0,.8,1.08),(0,.7,1.42),.105,.075,HIDE,.04)
B.cone("tail3",(0,.7,1.42),(0,.66,1.66),.075,.05,DARK,.04)
B.ball("tail3",(0,.665,1.63),(.095,.08,.13),DARK,.05)
# Each half of the lower jaw
J=[]
for m,s in ((-1,"l"),(1,"r")):
    j=Body(); at="jaw"+s
    j.cone(at,(m*.19,1.02,-.95),(m*.155,.965,-1.22),.075,.068,DARK,.05)
    j.cone(at,(m*.155,.965,-1.22),(m*.045,.985,-1.47),.068,.036,DARK,.05)
    j.ball(at,(m*.07,1.02,-1.2),(.075,.055,.2),MAW,.025,cut=True)
    J.append(j)
T=Body()
T.cone("head",(0,1.0,-.98),(0,.975,-1.28),.06,.03,'a4485a',.02)
relief=lambda p:.006*np.sin(p[...,1]*47+p[...,2]*33+3*np.sin(p[...,0]*21+p[...,2]*9))*np.sin(p[...,2]*41-p[...,1]*17+2*np.sin(p[...,1]*13))*np.clip((p[...,1]-.2)*3,0,1)*np.clip((p[...,2]+1.0)*4,.15,1)
# The face is a mask of old bone, split down the middle, running back into two horns
S=Body()
S.ball("head",(.095,1.225,-1.06),(.125,.045,.2),MASK,.03,True,rot=.12)
S.cone("head",(.07,1.19,-1.2),(.028,1.14,-1.47),.068,.05,MASK,.05,True)
S.cone("head",(.028,1.14,-1.47),(.012,1.03,-1.56),.05,.014,MASK,.03,True)
S.cone("head",(.12,1.215,-1.27),(.265,1.225,-1.06),.03,.045,MASK,.05,True)
S.cone("head",(.2,1.23,-1.0),(.31,1.33,-.76),.062,.042,MASK,.05,True)
S.cone("head",(.31,1.33,-.76),(.35,1.36,-.5),.042,.01,MASK,.03,True)
S.cone("head",(.25,1.15,-.96),(.38,1.13,-.76),.05,.012,MASK,.05,True)
for y,z in ((1.215,-1.37),(1.232,-1.31)): S.ball("head",(.045,y,z),(.012,.03,.022),'0f0c14',.012,True,cut=True)
M=Model(names); al=[B]+J
for body,cell,faces,rel in ((B,.0105,14000,relief),(J[0],.0075,700,None),(J[1],.0075,700,None),(T,.008,160,None),(S,.007,3400,None)):
    P,N,F=skin(body,cell,faces,rel); C=tones(body,P)
    if body is B:
        C*=1+.13*np.sin(P[:,1:2]*61+P[:,2:3]*37)*np.sin(P[:,2:3]*53)
        inside=(np.abs(P[:,0])<.12)&(P[:,2]<-1.0)&(P[:,1]<1.06)&(N[:,1]<-.55); C[inside]=col(MAW)
        keep=(P,N,F)
    if body in J: C[(N[:,0]*np.sign(P[:,0])<-.35)&(P[:,2]<-1.0)]=col(MAW)
    if body is S:
        crack=np.sin(P[:,2]*70+4*np.sin(P[:,0]*30))*np.sin(P[:,0]*55+P[:,2]*20); C*=(.86+.2*crack)[:,None]; C*=np.clip(np.abs(P[:,0])/.012,.35,1)[:,None]
    A=shade(al+([S] if body is S else []),P,N); M.add(P,N,C*A[:,None],weights(body,P,names,.045 if body is B else .02),F,A)
# Armour: overlapping shingles, laid evenly, big over the shoulders and shrinking towards the tail
P,N,F=keep; tri=P[F]; area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1); n=16000
pick=rng.choice(len(F),n,p=area/area.sum()); u=rng.random((n,2)); u[u.sum(1)>1]=1-u[u.sum(1)>1]
A=tri[pick,0]+u[:,:1]*(tri[pick,1]-tri[pick,0])+u[:,1:]*(tri[pick,2]-tri[pick,0]); NN=N[F[pick,0]]
x,y,z=np.abs(A[:,0]),A[:,1],A[:,2]
edge=.80+.05*np.sin(z*9)-.10*np.clip((z-.5)*2,0,1)                 # how far down the sides it reaches
on=(z>-.9)&(y>edge-.12*np.exp(-((z+.4)**2)/.04))&(z<1.62)&~((z<-.72)&(y>1.27))
size=.115*np.clip(1.1-.42*np.abs(z+.25),.42,1.1)
got=[]
for i in np.flatnonzero(on):
    if all(np.sum((A[i]-A[k])**2)>(.56*min(size[i],size[k]))**2 for k in got): got.append(i)
A,NN,size=A[got],NN[got],size[got]
flow=np.stack([np.zeros(len(A)),np.full(len(A),-.3),np.ones(len(A))],-1); flow-=np.einsum('ij,ij->i',flow,NN)[:,None]*NN; flow/=np.linalg.norm(flow,axis=1)[:,None]+1e-6
base=np.array([col('3d3947') if rng.random()<.8 else col('4d4650') for _ in A]); tip=np.array([col('8d8478')*rng.uniform(.75,1.15) for _ in A])
M.tufts(A-NN*.012-flow*size[:,None]*.35,(flow+NN*.24)*size[:,None]*1.35,size*.52,base,tip,weights(B,A,names),3,NN*size[:,None]*.2,NN)
print("shingles",len(A))
# Two rows of long quills raked back from the shoulders
for i,z in enumerate((-.62,-.46,-.29,-.11,.08,.27,.45,.62)):
    big=(.62,.95,1.2,1.15,.95,.75,.58,.42)[i]; at="neck" if z<-.55 else "chest" if z<.05 else "body"
    for m in (1,-1):
        x0=.095*big+.02; q=B.top(z,x0)-.02; j=rng.uniform(.88,1.12)
        M.spike(at,(m*x0,q,z),(m*(x0+.13*big),q+.27*big*j,z+.24*big*j),.036*big,'3b3538','cdb893',5)
for m,s in ((1,"r"),(-1,"l")):
    for a,b,r in (((.05,.7,1.56),(.2,.79,1.72),.03),((.05,.67,1.66),(.17,.68,1.87),.028),((.06,.68,1.46),(.18,.76,1.55),.022)):
        M.spike("tail3",(m*a[0],*a[1:]),(m*b[0],*b[1:]),r,'3b3538','cdb893',5)
    # Teeth: a ragged row under the mask, and inward hooks along each half of the jaw
    for i in range(6): M.spike("head",(m*(.075+.02*i),1.05,-1.43+.06*i),(m*(.078+.021*i),.985-.02*(i%2),-1.42+.06*i),.0145,BONE,sides=4)
    for i in range(6):
        u=i/5; q=V(m*(.055+.12*u),1.005+.02*u,-1.455+.36*u); M.spike("jaw"+s,q,q+V(-m*.022,.06+.022*(i%2),-.012),.0145,BONE,sides=4)
    M.spike("jaw"+s,(m*.04,.985,-1.46),(m*.018,1.1,-1.53),.024,BONE,'fff6e0')
    for leg,x,z,w in FEET:
        for tx,tz in TOES:
            a=(m*(x+tx*.12*w),.05,z+tz*.16*w); M.spike(leg+s+"3",a,(m*(x+tx*.16*w),.008,z+tz*.245*w),.026*w,'3b3538','c9bca4',5)
# Where the eyes sit: out along a ray from inside the skull
for d,o in (((.75,.16,-.65),(.06,1.125,-1.12)),((.8,.2,-.6),(.04,1.1,-1.29)),((1.,.0,-.2),(.06,1.12,-1.08))):
    d=V(*d)/np.linalg.norm(d); t=np.linspace(0,.4,400); p=V(*o)+t[:,None]*d; k=np.argmax(np.minimum(B.dist(p),S.dist(p))>0); q=p[k]; e=np.eye(3)*.004; g=np.array([B.dist(q+i)-B.dist(q-i) for i in e]); print("EYE",(q-V(0,1.08,-.86)).round(3),(g/np.linalg.norm(g)).round(2))
M.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),"grimmaw.json"),bones)
