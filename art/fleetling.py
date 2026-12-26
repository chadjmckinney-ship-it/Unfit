import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
# A grazer nobody would call a deer: no ears, antlers or nose. A swept-back crest, eyes on bulging
# sockets that see behind it, a comb of a mouth, a ribbed sail down the back, and stilts for legs.
HIDE,RUST,PALE,SOCK,TOE,SAIL,EDGE,MAW='c79c6e','8f4538','e3cfa9','4a333c','241a20','d9652f','ffa85c','6d2f38'
bones=[["body",-1,[0,1.04,.2]],["chest",0,[0,1.08,-.18]],["neck",1,[0,1.14,-.36]],["neck2",2,[0,1.42,-.53]],["head",3,[0,1.66,-.62]],["jaw",4,[0,1.63,-.68]],
 ["tail1",0,[0,1.1,.46]],["tail2",6,[0,1.07,.76]],["tail3",7,[0,1.14,1.04]]]
for s,m in (("l",-1),("r",1)):
    n=len(bones); bones+=[["f%s1"%s,1,[m*.115,1.03,-.27]],["f%s2"%s,n,[m*.14,.73,-.11]],["f%s3"%s,n+1,[m*.13,.36,-.285]]]
    bones+=[["h%s1"%s,0,[m*.105,1.06,.28]],["h%s2"%s,n+3,[m*.15,.76,.12]],["h%s3"%s,n+4,[m*.14,.45,.47]],["f%s4"%s,n+2,[m*.13,.145,-.286]],["h%s4"%s,n+5,[m*.14,.145,.439]]]
names=[b[0] for b in bones]
B=Body()
# Deep keel of a chest, a waist you could close your hands around, then all haunch
B.ball("chest",(0,1.06,-.2),(.16,.2,.28),HIDE)
B.cone("chest",(0,1.02,-.4),(0,.92,-.12),.07,.08,PALE,.14)
B.cone("body",(0,1.09,-.1),(0,1.11,.28),.165,.115,HIDE,.1)
B.ball("body",(0,1.1,.33),(.145,.15,.19),HIDE,.08)
B.cone("body",(0,.97,-.08),(0,1.03,.24),.105,.075,PALE,.08)
# Front legs: shoulder blade, a short upper arm held against the ribs, forearm muscle down to a flat knee
B.ball("chest",(.105,1.1,-.25),(.065,.13,.1),HIDE,.07,True)
B.ball("f*1",(.115,.98,-.25),(.075,.15,.115),HIDE,.07,True)
B.cone("f*1",(.12,.95,-.24),(.14,.74,-.13),.085,.058,HIDE,.07,True)
B.cone("f*2",(.14,.735,-.12),(.135,.56,-.19),.058,.042,HIDE,.05,True)
B.cone("f*2",(.135,.56,-.19),(.13,.37,-.275),.042,.028,HIDE,.04,True)
B.ball("f*2",(.142,.66,-.165),(.046,.1,.052),HIDE,.05,True)
B.ball("f*3",(.13,.36,-.285),(.034,.046,.036),HIDE,.03,True)
# Back legs: a big haunch wrapping the thigh, a calf drawn out into a tendon, and a sharp hock
B.ball("body",(.085,1.1,.32),(.085,.13,.17),HIDE,.08,True)
B.ball("h*1",(.105,.99,.27),(.092,.19,.17),HIDE,.08,True)
B.cone("h*1",(.11,.98,.22),(.15,.78,.12),.12,.074,HIDE,.08,True)
B.cone("h*1",(.105,.98,.38),(.145,.75,.24),.09,.05,HIDE,.09,True)
B.cone("h*2",(.15,.765,.13),(.147,.61,.285),.074,.05,HIDE,.07,True)
B.cone("h*2",(.147,.61,.285),(.14,.46,.445),.046,.03,HIDE,.05,True)
B.ball("h*2",(.152,.685,.24),(.05,.105,.07),HIDE,.06,True,rot=.75)
B.cone("h*2",(.147,.63,.34),(.14,.485,.495),.026,.016,HIDE,.035,True)
B.ball("h*3",(.14,.45,.475),(.034,.05,.042),HIDE,.03,True)
# Shins, a knuckle, a short sloping pastern, and a split hoof: narrow at the top, flared and flat below
FEET=(("f",.13,.36,-.285,-.3),("h",.14,.45,.47,.425))
for leg,x,y,z,tz in FEET:
    b=leg+"*3"
    B.cone(b,(x,y,z),(x,.16,tz+.014),.03,.024,HIDE,.03,True)
    B.cone(b,(x,y-.05,z+.022),(x,.18,tz+.036),.014,.012,HIDE,.02,True)
    B.ball(b,(x,.145,tz+.014),(.03,.034,.034),HIDE,.025,True)
    b=leg+"*4"
    B.cone(b,(x,.14,tz+.008),(x,.085,tz-.03),.026,.028,HIDE,.02,True)
    B.cone(b,(x,.072,tz-.036),(x,.022,tz-.052),.033,.045,TOE,.006,True)
    B.ball(b,(x,.02,tz-.072),(.036,.034,.05),TOE,.012,True)
    B.block(b,(x,-.05,tz-.04),(.09,.054,.14),TOE,.002,.004,True,cut=True)
    B.block(b,(x,.018,tz-.115),(.0035,.06,.05),TOE,.001,.006,True,cut=True)
B.cone("neck",(0,1.12,-.31),(0,1.42,-.53),.125,.066,HIDE,.1)
B.cone("neck2",(0,1.42,-.53),(0,1.66,-.62),.066,.052,HIDE,.05)
# Head: narrow, tapering to a downturned scoop, with an eye turret either side
B.ball("head",(0,1.685,-.66),(.066,.066,.1),HIDE,.05)
B.cone("head",(0,1.68,-.7),(0,1.625,-.9),.055,.036,HIDE,.05)
B.cone("head",(0,1.625,-.9),(0,1.585,-.955),.036,.026,SOCK,.03)
B.ball("head",(.062,1.705,-.685),(.042,.044,.05),RUST,.03,True)
B.cone("head",(.05,1.75,-.735),(.075,1.755,-.62),.022,.02,RUST,.03,True)
B.cone("head",(0,1.725,-.67),(0,1.83,-.52),.045,.036,RUST,.05)
B.cone("head",(0,1.83,-.52),(0,1.86,-.32),.036,.026,RUST,.03)
B.cone("head",(0,1.86,-.32),(0,1.83,-.2),.028,.034,EDGE,.02)
B.cone("tail1",(0,1.13,.44),(0,1.07,.76),.07,.034,HIDE,.07)
B.cone("tail2",(0,1.07,.76),(0,1.14,1.04),.034,.02,RUST,.03)
B.cone("tail3",(0,1.14,1.04),(0,1.27,1.24),.02,.012,SOCK,.02)
J=Body()
J.cone("jaw",(0,1.635,-.7),(0,1.585,-.88),.036,.024,PALE,.04)
J.cone("jaw",(0,1.585,-.88),(0,1.563,-.93),.024,.018,SOCK,.02)
M=Model(names); al=[B,J]
for body,cell,faces in ((B,.007,17000),(J,.006,500)):
    P,N,F=skin(body,cell,faces); C=tones(body,P)
    if body is B:
        x,y,z=np.abs(P[:,0]),P[:,1],P[:,2]
        trunk=(y>.7)&(z>-.5)&(z<.75)
        # A rust saddle that breaks into bars down the flanks, and dapples below it
        up=np.clip((N[:,1]+.1)*1.5,0,1)
        bars=np.clip(np.sin(z*44+np.sin(y*19)*.9)*2.2-.3,0,1)*np.clip((y-np.where(z>.05,.72,.95))*7,0,1)
        neck=(y>1.2)&(z<-.36)&(y<1.64); ring=np.clip(np.sin(y*62)*2-.9,0,1)*.75
        spots=np.clip((np.sin(P[:,0]*83+z*31)*np.sin(z*67-y*23)*np.sin(y*71+z*13)-.32)*6,0,1)*.7
        mixin=np.where(trunk,np.maximum(np.maximum(up**2*.9,bars*.8),0),np.where(neck,ring,0))
        C=C*(1-mixin[:,None])+col(RUST)*mixin[:,None]
        pale=np.where(trunk&(y<1.08)&(y>.82),spots,0); C=C*(1-pale[:,None])+col(PALE)*pale[:,None]
        C*=(1+.07*np.sin(z*91+y*37)*np.sin(y*83))[:,None]
        # Dark socks that fade in down the leg with a ragged top
        low=np.clip((.66+.05*np.sin(z*58+y*22)-y)/.24,0,1); low=np.where((y<.8)&(y>.082),low*low*(3-2*low),0)
        C=C*(1-low[:,None])+col(SOCK)*low[:,None]
        # Horn: ringed, and paler toward the ground
        hoof=(y<.076)&(y>.004); C[hoof]=(col(TOE)+(col('8a7360')-col(TOE))*(np.clip(.055-y,0,1)*9)[:,None]*.55)[hoof]*(.88+.16*np.sin(y*420))[hoof,None]
        C[(z<-.74)&(y<1.63)&(N[:,1]<-.6)]=col(MAW)
    else: C[(N[:,1]>.55)&(P[:,2]<-.72)]=col(MAW)
    A=shade(al,P,N); M.add(P,N,C*A[:,None],weights(body,P,names,.03 if body is B else .02),F,A)
# The sail: long ribs with skin stretched between them, scalloped along the top
def back(z):
    y=np.linspace(1.4,.9,1001); return y[np.argmax(B.dist(np.stack([y*0,y,y*0+z],-1))<0)]
line=[]
for i in range(12):
    u=i/11; q=V(0,1.52,-.5)*(1-u)+V(0,1.2,.46)*u
    z=q[2]; y=back(z) if z>-.3 else None
    if y is None:                          # up the back of the neck
        t=(z+.31)/(-.53+.31); y=1.12+t*.3+.16*(1-t)+.075*t
    h=(.09,.155,.215,.255,.285,.3,.29,.26,.22,.17,.12,.07)[i]
    a=V(0,y-.012,z); line.append((a,a+V(0,h*.86,h*.55),"neck2" if i==0 else "neck" if z<-.34 else "chest" if z<.02 else "body"))
P=[];N=[];C=[];W=[];F=[]
def sheet(rows,s):
    for a,b in zip(rows,rows[1:]):
        for j in range(len(a)-1):
            f=[[a[j],a[j+1],b[j]],[b[j],a[j+1],b[j+1]]]; F.extend(f if s>0 else [t[::-1] for t in f])
for s in (1,-1):
    rows=[]
    for i,(a,b,at) in enumerate(line):
        for half in ((0,) if i==len(line)-1 else (0,.5)):
            a2,b2,at2=line[min(i+1,len(line)-1)]; p,q=a*(1-half)+a2*half,b*(1-half)+b2*half
            if half: q=p+(q-p)*.8
            w=M.one(at)*(1-half)+M.one(at2)*half; row=[]
            for j in range(5):
                v=j/4; row.append(len(P)); P.append(p+(q-p)*v+V(s*(.006*(1-v)+.0015),0,0)); N.append(V(s,.25*0,0)); W.append(w)
                c=col(RUST)*(1-v)**2+col(SAIL)*(1-(1-v)**2); c=c*(1-v**3)+col(EDGE)*v**3; C.append(c*(.72 if half==0 else 1))
            rows.append(row)
    sheet(rows,s)
P,N,F=np.array(P),np.array(N,float),np.array(F)
q=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',q,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]
M.add(P,N,np.array(C),np.array(W),F,None,1)
for a,b,at in line: M.spike(at,a,b+(b-a)*.1,.011,RUST,EDGE,5)
# A little flag of the same skin at the end of the tail
for t in range(5):
    a=V(0,1.15+.03*t,1.06+.045*t); M.spike("tail3",a,a+V(0,.06+.02*t,.13+.02*t),.02,SAIL,EDGE,4)
# Feeding comb round the lip, and two pairs of feelers
for m in (1,-1):
    for i in range(10):
        u=i/9; a=V(m*(.006+.03*u),1.578+.032*u,-.965+.1*u); M.spike("head",a,a+V(m*.002,-.021,-.004),.006,SOCK,PALE,4)
    M.spike("head",(m*.03,1.6,-.9),(m*.07,1.535,-1.0),.0055,SOCK,EDGE,4)
    M.spike("head",(m*.036,1.615,-.84),(m*.095,1.55,-.93),.0055,SOCK,EDGE,4)
M.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),"fleetling.json"),bones)
