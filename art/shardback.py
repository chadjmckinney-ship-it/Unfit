import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
# A stubborn little digger under a roof of slate: barrel body, stub legs with shovel claws, a blunt
# wedge of a face. Writes three models: it standing, it rolled into a ball, and the guard made of its shell.
HIDE,PALE,DUSK,NOSE,CLAW,TUSK,MAW='b98a5e','d9bd94','8a6243','4a3530','3a302a','dcccaa','7a3436'
SLATE,FRESH,LICHEN=col('7b6e61'),col('a89a8a'),col('b08a3c')
here=os.path.dirname(os.path.abspath(__file__))

# ---- slate ----
# bd is how far a point is from the skin, u runs back along the animal and v out from its spine, in metres.
# Each plate starts under the one before it and lifts toward its broken back edge.
TUCK=.05     # how far each plate runs in under the one ahead of it
def noise(a,b,s): return np.sin(a*61+s*3.1)*np.sin(b*53-s*1.7)+.5*np.sin(a*131+b*97+s*5.3)
class Slate(Shape):
    def __init__(s,coords,edges,rows,lo,hi,lift=(.085,.062,.045,.03),seed=3,off=lambda k,j:False,tame=lambda k:1.):
        s.kind,s.bone,s.k,s.cut='slate','body',.0001,False
        s.coords,s.lo,s.hi=coords,V(*lo),V(*hi); s.plates=[]
        r=np.random.default_rng(seed)
        for k,(a,b) in enumerate(zip(edges,edges[1:])):
            row=[w*r.uniform(.86,1.14) for w in rows]
            for j,(v0,v1) in enumerate([(-row[0],row[0])]+[(x,y) for x,y in zip(row,row[1:])]):
                for m in ((1,) if j==0 else (1,-1)):
                    q=r.uniform(-1,1,8)
                    if off(k,j): continue
                    mid=(v0+v1)/2; cut=[]
                    # Two broken corners each, at their own angles
                    for c in range(2):
                        t=(c*np.pi+.55*np.pi/2+q[c]*.45) if q[2]>0 else (c*np.pi+1.2*np.pi/2+q[c]*.45)
                        cut.append((np.cos(t),np.sin(t),.5*(v1-v0)*abs(np.cos(t))+.5*(b-a)*abs(np.sin(t))-.011-.009*abs(q[3+c])))
                    s.plates.append((k,j,m,v0,v1,a+.006*q[5],b+.02*q[6]+.012,lift[j]*(1+.22*q[7])*tame(k),mid,cut,q))
    def each(s,p):
        bd,u,v=s.coords(p); best=np.full(u.shape,1.); who=np.full(u.shape,-1); edge=np.zeros(u.shape)
        for i,(k,j,m,v0,v1,a,b,rise,mid,cut,q) in enumerate(s.plates):
            on=np.flatnonzero(((u>a-.06)&(u<b+.05)&(v*m>v0-.05)&(v*m<v1+.05)).ravel())
            if not len(on): continue
            U,W,H=u.ravel()[on],v.ravel()[on]*m,bd.ravel()[on]
            jag=.0022*noise(U*.55,W*.55,i)
            e=np.maximum.reduce([v0-(.014 if j else -.0)-W,W-v1,a-TUCK-U,U-b])+jag
            for c,n,o in cut: e=np.maximum(e,(W-mid)*c+(U-(a+b)/2)*n-o-.012+jag)
            t=np.clip((U-a+TUCK)/(b-a+TUCK),0,1)
            # Split into leaves: each sits further in from the edge than the one under it
            leaf=.0065*(np.clip((-e-.005)*260,0,1)+np.clip((-e-.017-.006*q[3])*260,0,1)+np.clip((-e-.031-.008*q[4])*260,0,1)*(j<2))
            tilt=rise*t**1.25+.10*q[2]*(W-mid)*t-.012
            top=tilt+leaf+.001*noise(U*1.7,W*1.4,i+9)
            d=np.maximum.reduce([e,H-top,tilt-.02-H])*.85
            f=best.ravel(); less=d<f[on]; f[on[less]]=d[less]; best=f.reshape(u.shape)
            w=who.ravel(); w[on[less]]=i; who=w.reshape(u.shape)
            g=edge.ravel(); g[on[less]]=e[less]; edge=g.reshape(u.shape)
        return best,who,edge
    def d(s,p): return s.each(p)[0]
    def paint(s,P,N):
        d,who,edge=s.each(P); bd,u,v=s.coords(P); r=np.random.default_rng(5)
        light=r.uniform(.7,1.22,len(s.plates)); warm=r.uniform(-.06,.06,len(s.plates))
        C=SLATE*light[who][:,None]*(1+warm[who][:,None]*V(1,0,-1))
        C*=(1+.12*noise(u*1.3,v*1.3,4))[:,None]
        # Leaves of rock show along the broken edges
        C*=(1+.28*np.clip(1+(edge+.004)/.006,0,1)*np.sign(np.sin(bd*820+who)))[:,None]
        # Freshly broken along the edges, and lichen where plates meet and in a few patches on top
        chip=np.clip(1+(edge+.002)/.007,0,1)*.6; C=C*(1-chip[:,None])+FRESH*chip[:,None]
        a=np.array([q[5] for q in s.plates])[who]
        damp=np.clip(1-(u-a)/.035,0,1)*.9+np.clip(1+(edge+.004)/.014,0,1)*np.clip(1-bd/.022,0,1)
        patch=np.clip((noise(u*.42+.3,v*.45,2)-.62)*4,0,1)
        grow=np.clip(damp*(.45+.6*noise(u*.9,v*.8,8))+patch*.7,0,1)*np.clip(.6+.7*noise(u*4.1,v*3.7,6),0,1)
        C=C*(1-grow[:,None])+LICHEN*(.8+.35*np.sin(u*300+v*170))[:,None]*grow[:,None]
        return C,who

# ---- standing ----
bones=[["body",-1,[0,.34,.2]],["chest",0,[0,.35,-.06]],["neck",1,[0,.35,-.3]],["head",2,[0,.325,-.43]],["jaw",3,[0,.265,-.47]],
 ["tail1",0,[0,.35,.37]],["tail2",5,[0,.3,.44]],["tail3",6,[0,.25,.49]]]
for s,m in (("l",-1),("r",1)):
    n=len(bones); bones+=[["f%s1"%s,1,[m*.165,.345,-.2]],["f%s2"%s,n,[m*.2,.205,-.135]],["f%s3"%s,n+1,[m*.195,.085,-.2]]]
    bones+=[["h%s1"%s,0,[m*.13,.32,.22]],["h%s2"%s,n+3,[m*.185,.2,.125]],["h%s3"%s,n+4,[m*.175,.1,.265]]]
names=[b[0] for b in bones]
B=Body()
B.ball("chest",(0,.355,-.14),(.205,.185,.23),HIDE,.07)
B.ball("body",(0,.375,.05),(.21,.2,.26),HIDE,.07)
B.ball("body",(0,.345,.23),(.19,.18,.175),HIDE,.06)
B.cone("chest",(0,.265,-.2),(0,.25,.02),.125,.135,PALE,.05)
B.cone("body",(0,.25,-.02),(0,.265,.24),.135,.12,PALE,.05)
# Front legs do the digging: heavy shoulders, forearms like posts, wide hands
B.ball("f*1",(.155,.31,-.2),(.085,.12,.105),HIDE,.05,True)
B.cone("f*1",(.165,.3,-.19),(.2,.205,-.14),.092,.084,HIDE,.04,True)
B.cone("f*2",(.2,.2,-.14),(.195,.09,-.2),.086,.072,DUSK,.035,True)
B.ball("f*2",(.22,.155,-.165),(.055,.066,.066),DUSK,.03,True)
B.ball("f*3",(.197,.052,-.235),(.07,.048,.08),DUSK,.03,True)
for i in (-1,0,1): B.ball("f*3",(.197+i*.04,.045,-.295+.012*abs(i)),(.026,.03,.034),DUSK,.016,True)
B.ball("h*1",(.118,.285,.215),(.085,.125,.125),HIDE,.05,True)
B.cone("h*1",(.14,.28,.2),(.182,.2,.14),.098,.082,HIDE,.04,True)
B.cone("h*2",(.182,.195,.14),(.175,.1,.25),.078,.058,DUSK,.035,True)
B.ball("h*3",(.176,.044,.2),(.056,.042,.088),DUSK,.028,True)
B.cone("h*3",(.175,.1,.26),(.176,.045,.235),.045,.045,DUSK,.03,True)
for i in (-1,0,1): B.ball("h*3",(.176+i*.033,.036,.125+.01*abs(i)),(.021,.024,.028),DUSK,.014,True)
# A neck like a bag, with folds, then a wedge of a head carried low
B.cone("neck",(0,.34,-.28),(0,.325,-.44),.15,.118,HIDE,.06)
for i,(y,z,r) in enumerate(((.315,-.325,.142),(.305,-.365,.133),(.3,-.405,.122))): B.ball("neck",(0,y,z),(r,r*.97,.02),HIDE,.02)
B.ball("head",(0,.332,-.48),(.128,.115,.115),HIDE,.04)
B.cone("head",(.036,.32,-.5),(.034,.27,-.64),.09,.062,HIDE,.045,True)
B.ball("head",(.078,.285,-.5),(.055,.055,.075),HIDE,.035,True)
B.cone("head",(.055,.39,-.56),(.112,.378,-.505),.028,.034,HIDE,.022,True)
B.cone("head",(.034,.292,-.655),(.026,.262,-.685),.055,.042,NOSE,.02,True)
B.ball("head",(.03,.272,-.728),(.013,.011,.022),'1c1210',.008,True,cut=True)
B.ball("head",(0,.222,-.56),(.055,.022,.12),MAW,.02,cut=True)
# Eye sockets
B.ball("head",(.108,.347,-.565),(.024,.024,.028),'2a1c16',.012,True,cut=True)
B.cone("tail1",(0,.35,.36),(0,.3,.44),.1,.062,HIDE,.05)
B.cone("tail2",(0,.3,.44),(0,.25,.49),.062,.042,DUSK,.03)
B.cone("tail3",(0,.25,.49),(0,.215,.52),.042,.026,DUSK,.02)
J=Body()
J.cone("jaw",(0,.258,-.46),(0,.21,-.61),.078,.054,PALE,.04)
J.ball("jaw",(0,.207,-.62),(.062,.034,.036),HIDE,.03)
# Creases round the joints and folds along the flank
def relief(p):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]
    fold=.0042*np.sin(y*150+14*np.sin(z*9)+z*30)*np.exp(-((y-.2)/.075)**2)
    return fold+.0022*np.sin(z*120+y*60+3*np.sin(x*40))*np.clip((y-.1)*6,0,1)
class Skinless(Body): pass
def flank(p):
    a=np.arctan2(p[...,0],p[...,1]-.27); return a
def back(p):
    lead=np.abs(p[...,0])*.22           # edges sweep back a little down the sides
    return trunk.dist(p),p[...,2]-lead,flank(p)*.215
trunk=Body(); trunk.shapes=[q for q in B.shapes if q.bone in ("body","chest","neck","tail1") or q.bone[2:]=="1"]
EDGE=[-.365,-.255,-.125,.01,.145,.275,.385,.465]
S=Body(); S.shapes=[Slate(back,EDGE,(.1,.225,.34,.42),(-.36,.1,-.45),(.36,.72,.6),(.09,.068,.05,.035),tame=lambda k:.62 if k==0 else 1.,off=lambda k,j:(k in (0,6) and j>1) or (k in (1,5) and j>2))]
skull=Body(); skull.shapes=[q for q in B.shapes if q.bone=="head" and not q.cut]
def crown(p): return skull.dist(p),p[...,2]+np.abs(p[...,0])*.1,p[...,0]*1.05
K=Body(); K.shapes=[Slate(crown,[-.6,-.51,-.4],(.062,.13),(-.2,.3,-.66),(.2,.55,-.33),(.034,.03),seed=8,off=lambda k,j:k==0 and j==1)]
M=Model(names); al=[B,J,S,K]
def bend(k): return "neck" if k==0 else "chest" if k<4 else "body" if k<6 else "tail1"
for body,cell,faces in ((B,.0065,11000),(J,.006,500),(S,.0042,16000),(K,.0042,1300)):
    P,N,F=skin(body,cell,faces,relief if body is B else None)
    if body in (S,K):
        slate=body.shapes[0]; C,who=slate.paint(P,N)
        W=np.zeros((len(P),len(names)))
        for i,q in enumerate(slate.plates): W[who==i]=M.one("head" if body is K else bend(q[0]))
        W[who<0]=M.one("head" if body is K else "body")
        M.add(P,N,C*shade(al,P,N)[:,None],W,F,None,1); continue
    C=tones(body,P)
    if body is B:
        x,y,z=np.abs(P[:,0]),P[:,1],P[:,2]
        C*=(1+.1*np.sin(z*47+y*31)*np.sin(y*61-z*19+x*40))[:,None]
        # Dark where the sun never reaches, in under the plates
        _,u,v=back(P); hid=np.clip((u+.35)/.03,0,1)*np.clip((.45-u)/.03,0,1)*np.clip((.33-np.abs(v))/.04,0,1)*(y>.2)*.8; C=C*(1-hid[:,None])+col('241a14')*hid[:,None]
        # Dirt up to the elbows
        mud=np.clip((.15-y+.02*np.sin(z*60+x*50))/.1,0,1)*.65; C=C*(1-mud[:,None])+col('54402f')*mud[:,None]
        C[(y<.265)&(z<-.52)&(N[:,1]<-.45)&(x<.05)]=col(MAW)
    else: C[(N[:,1]>.5)&(P[:,2]<-.5)]=col(MAW)
    M.add(P,N,C*shade(al,P,N)[:,None],weights(body,P,names,.028),F)
def horn(at,pts,r,tone,tip,sides=7):
    # A curved spike from three points
    P=[];N=[];C=[];F=[];a,b,c=(V(*q) for q in pts)
    for i in range(6):
        t=i/5; q=a*(1-t)**2+2*b*t*(1-t)+c*t*t; d=2*(b-a)*(1-t)+2*(c-b)*t; d/=np.linalg.norm(d)
        e=np.cross(d,V(0,1,.3)); e/=np.linalg.norm(e); f=np.cross(d,e)
        for j in range(sides):
            o=np.cos(2*np.pi*j/sides)*e+np.sin(2*np.pi*j/sides)*f; P.append(q+o*r*(1-t)**.7*(1 if i<5 else 0)); N.append(o); C.append(col(tone)*(1-t)+col(tip)*t)
        if i:
            for j in range(sides):
                k=(j+1)%sides; A=(i-1)*sides; D=i*sides; F+=[[A+j,D+j,A+k],[A+k,D+j,D+k]]
    P,N,F=np.array(P),np.array(N),np.array(F); q=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',q,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]
    M.add(P,N,np.array(C),np.repeat(M.one(at)[None],len(P),0),F,None,0,np.stack([P[:,0],P[:,2]],-1))
for m,s in ((1,"r"),(-1,"l")):
    for i in (-1,0,1):
        x=.197+i*.04; z=-.315+.012*abs(i); horn("f"+s+"3",((m*x,.05,z),(m*(x+i*.008),.055,z-.06),(m*(x+i*.012),.006,z-.098)),.021,CLAW,'8a7a66')
        x=.176+i*.033; z=.105+.01*abs(i); horn("h"+s+"3",((m*x,.038,z),(m*x,.04,z-.026),(m*(x+i*.004),.006,z-.045)),.014,CLAW,'8a7a66')
    # Tusks out of the lower jaw, worn blunt from digging
    horn("jaw",((m*.056,.215,-.6),(m*.112,.205,-.645),(m*.104,.285,-.7)),.021,TUSK,'f3e8cf')
    d=V(m,.12,-.35); d/=np.linalg.norm(d); t=np.linspace(0,.2,400); q=V(m*.03,.347,-.555)+t[:,None]*d; print("EYE",(q[np.argmax(B.dist(q)>0)]).round(3))
M.save(os.path.join(here,"shardback.json"),bones)

# ---- rolled up ----
R,WIDE=.228,.205
O=Body()
O.ball("body",(0,0,0),(WIDE,R,R),HIDE,.05)
O.ball("body",(0,-.115,-.115),(.15,.08,.08),PALE,.05)
# Snout tucked in against the tail, with the feet folded either side
O.cone("body",(0,-.02,-.235),(0,-.115,-.2),.062,.05,HIDE,.03)
O.ball("body",(0,-.135,-.195),(.045,.03,.035),NOSE,.02)
O.cone("body",(0,-.235,-.02),(0,-.2,-.115),.055,.03,DUSK,.03)
O.ball("body",(.085,-.12,-.18),(.045,.05,.05),DUSK,.025,True)
O.ball("body",(.1,-.185,-.09),(.042,.045,.055),DUSK,.025,True)
O.ball("body",(.185,0,0),(.045,.075,.075),HIDE,.03,True)
shell=Body(); shell.ball("body",(0,0,0),(WIDE,R,R),HIDE,.05)
def curl(p):
    # u runs round the ball from the brow, over the back, to the tail. The seam is down and in front.
    a=(np.arctan2(p[...,1],-p[...,2])+.12)%(2*np.pi); a=np.where(a>6.,a-2*np.pi,a)
    return shell.dist(p),a*R,np.arctan2(p[...,0],np.hypot(p[...,1],p[...,2]))*.215
n=8; L=Body(); L.shapes=[Slate(curl,[R*(5.3*i/n+.05) for i in range(n+1)],(.1,.21,.325),(-.34,-.36,-.36),(.34,.36,.36),(.085,.06,.04),seed=12)]
names=["body"]; M=Model(names); al=[O,L]
for body,cell,faces in ((O,.007,2600),(L,.0045,13000)):
    P,N,F=skin(body,cell,faces); C=tones(body,P) if body is O else body.shapes[0].paint(P,N)[0]
    if body is O:
        _,u,v=curl(P); hid=np.clip(u/.04,0,1)*np.clip((R*5.3-u)/.04,0,1)*np.clip((.3-np.abs(v))/.03,0,1)*.8; C=C*(1-hid[:,None])+col('241a14')*hid[:,None]
    M.add(P,N,C*shade(al,P,N)[:,None],np.ones((len(P),1)),F)
for m in (1,-1):
    horn("body",((m*.045,-.1,-.225),(m*.09,-.075,-.255),(m*.08,-.02,-.275)),.017,TUSK,'f3e8cf')
    for i in (-1,0,1): horn("body",((m*(.085+i*.026),-.145,-.21),(m*(.085+i*.028),-.18,-.225),(m*(.08+i*.026),-.215,-.19)),.015,CLAW,'8a7a66')
# At rest the seam faces the ground
c,s=np.cos(1.08),np.sin(1.08)
for q in M.P+M.N: q[:]=np.stack([q[:,0],c*q[:,1]+s*q[:,2],-s*q[:,1]+c*q[:,2]],-1)
# The game wants four bones a point, so the ball carries three idle ones
M.W=[np.pad(w,((0,0),(0,3))) for w in M.W]
M.save(os.path.join(here,"shardback_ball.json"),[["body",-1,[0,0,0]]]+[["idle%d"%i,0,[0,0,0]] for i in range(3)])

# ---- the guard ----
# Four plates strapped along a forearm that runs from the wrist at 0 toward +z. Up is outward.
class Strap(Shape):
    def __init__(s,z): s.kind,s.bone,s.k,s.cut,s.tone='strap','body',.0001,False,col('4a3020'); s.z=z; s.lo,s.hi=V(-.09,-.09,z-.03),V(.09,.1,z+.03)
    def d(s,p): return np.maximum(np.abs(np.hypot(p[...,0],p[...,1])-.066)-.0045,np.abs(p[...,2]-s.z)-.014)
def bowl(p):
    r=np.hypot(p[...,0],p[...,1]+.075); return r-.152,.315-p[...,2],np.arctan2(p[...,0],p[...,1]+.075)*.152
G=Body(); G.shapes=[Slate(bowl,[-.035,.065,.165,.265,.375],(.128,),(-.2,-.05,-.12),(.2,.2,.42),(.05,),seed=21)]
T=Body(); T.shapes=[Strap(.075),Strap(.225)]
M=Model(["body"]); al=[G]
for body,cell,faces in ((T,.0035,1600),(G,.0036,7000)):
    P,N,F=skin(body,cell,faces); C=tones(body,P) if body is T else body.shapes[0].paint(P,N)[0]
    M.add(P,N,C*shade(al,P,N)[:,None],np.ones((len(P),1)),F)
M.W=[np.pad(w,((0,0),(0,3))) for w in M.W]
M.save(os.path.join(here,"shell_guard.json"),[["body",-1,[0,0,0]]]+[["idle%d"%i,0,[0,0,0]] for i in range(3)])
