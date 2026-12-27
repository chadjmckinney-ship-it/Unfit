import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from strider_joints import *
# What is left of the Strider when you have taken everything. Same skeleton as the animal, so it lies
# the way the animal fell. Run: blender -b --python art/strider_bones.py, then art/bake.gd -- strider_bones
K=Body(); IVORY,OLD,DARK,HORN='ddd2b6','b7a681','4d4334','6a5f52'
def bone(at,a,b,r,knob=1.5,pair=True):
    a,b=V(*a),V(*b); K.cone(at,a,b,r,r*.92,IVORY,.025,pair)
    for q in (a,b): K.ball(at,q,(r*knob,r*knob*1.05,r*knob),OLD,.026,pair)
def vert(at,p,size,spine,lean,wing=.8):
    p=V(*p); K.ball(at,p,(size,size*.9,size*1.05),IVORY,.012); K.cone(at,p,p+V(0,spine,spine*lean),size*.55,size*.32,IVORY,.014)
    K.cone(at,p+V(size*.4,size*.2,0),p+V(size*(1.2+wing),size*.5,size*.5),size*.42,size*.25,OLD,.012,True)
back=lambda z:np.interp(z,[-.70,-.45,-.05,.40,.62],[1.31,1.335,1.285,1.19,1.09])
for i in range(14):
    u=i/13; z=-.70+u*1.28; vert("chest" if z<-.08 else "body",(0,back(z),z),.041-.007*u,.15*(1-u)**1.2+.05,.6)
def run_of(pts,size,spine,at):
    # Neck and tail: bones close enough to touch, with a worn core holding the line together
    for i,p in enumerate(pts):
        u=i/(len(pts)-1); s=size[0]*(1-u)+size[1]*u; vert(at(p),p,s,spine*(1-.5*u),.8,.6)
        if i: K.cone(at(p),pts[i-1],p,s*.62,s*.6,OLD,.01)
def path(q,n):
    q=np.array(q,float); l=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]); t=np.linspace(0,l[-1],n); return [V(0,np.interp(k,l,q[:,1]),np.interp(k,l,q[:,2])) for k in t]
run_of(path([(0,1.31,-.70),(0,1.265,-.84),(0,1.29,-.98),(0,1.40,-1.085),(0,1.54,-1.145),(0,1.68,-1.19)],13),(.050,.036),.055,lambda p:"chest" if p[2]>-.76 else "neck" if p[1]<1.33 else "neck2")
run_of(path([(0,1.08,.62),(0,.965,.72),(0,.80,.94),(0,.655,1.20),(0,.56,1.37)],17),(.040,.010),.035,lambda p:"body" if p[2]<.64 else "tail1" if p[2]<.94 else "tail2" if p[2]<1.20 else "tail3")
# Ribs: eleven pairs in long hoops, open underneath
for i in range(11):
    u=i/10; z=-.56+u*.84; y=back(z)-.01; w=.315*(1-.75*(u-.38)**2); d=(.47,.53,.57,.585,.585,.57,.54,.48,.41,.33,.25)[i]; at="chest" if z<-.08 else "body"
    q=[V(.02,y,z),V(w*.62,y+.015,z+.012),V(w*.98,y-d*.28,z+.035),V(w*.98,y-d*.58,z+.06),V(w*.72,y-d*.86,z+.075),V(w*(.3 if i<7 else .55),y-d,z+.06)]
    for j,(a,b) in enumerate(zip(q,q[1:])): r=(.0165,.0175,.0170,.0150,.0125)[j]; K.cone(at,a,b,r,r*.95,IVORY,.008,True)
K.cone("chest",(0,.80,-.52),(0,.715,-.08),.032,.022,OLD,.02)
# Blades and basin
K.ball("chest",(.250,1.18,-.50),(.021,.200,.105),IVORY,.02,True,rot=-.18); K.cone("chest",(.262,1.34,-.45),(.285,1.08,-.53),.015,.020,OLD,.015,True)
K.ball("body",(.155,1.17,.50),(.056,.100,.155),IVORY,.03,True,rot=.35); K.cone("body",(.17,1.08,.45),(.070,.94,.58),.034,.027,IVORY,.03,True); K.cone("body",(.070,.94,.58),(0,.925,.52),.024,.024,OLD,.02,True); K.ball("body",(.20,1.06,.46),(.032,.037,.037),DARK,.008,True,cut=True)
bone("f*1",F1,F2,.050); bone("f*2",F2,F3,.041); K.cone("f*2",V(*F2)+V(.004,.055,.055),V(*F3)+V(0,.09,.045),.026,.013,OLD,.02,True); bone("f*3",V(*F3)-V(0,.03,0),F4,.042,1.4)
bone("h*1",H1,H2,.053); bone("h*2",H2,H3,.043); K.cone("h*2",V(*H2)+V(.022,-.02,.035),V(*H3)+V(.014,.06,-.05),.015,.012,OLD,.012,True); K.ball("h*1",(.337,.655,.285),(.034,.042,.024),OLD,.008,True)
bone("h*3",V(*H3)-V(0,.03,.01),H4,.042,1.4); K.cone("h*3",V(*H3),V(*H3)+V(0,.045,.055),.033,.024,OLD,.02,True)
# Feet: four spread toes, each with its blunt nail still on
for leg,x,z in FEET:
    b=leg+"*4"; top=V(.35,.125,z+.02)
    for a,d,r in TOES:
        a=np.radians(a); n=V(np.sin(a),0,-np.cos(a)); q=V(x,.040,z)+n*d; K.cone(b,top+n*.035,(top+q)/2+V(0,.018,0),.026,.021,IVORY,.012,True); K.cone(b,(top+q)/2+V(0,.018,0),q,.021,.024,OLD,.010,True); K.cone(b,q,q+n*r*1.1+V(0,-.012,0),r*.80,r*.52,HORN,.006,True)
# Skull: a tall brain case drawn out into the long beak, three empty windows a side
K.ball("head",(0,1.785,-1.255),(.092,.094,.088),IVORY,.04)
for a,b,ra,rb in (((0,1.79,-1.295),(0,1.70,-1.365),.072,.060),((0,1.70,-1.365),(0,1.59,-1.425),.060,.046),((0,1.59,-1.425),(0,1.445,-1.466),.046,.029),((0,1.445,-1.466),(0,1.285,-1.474),.029,.007)): K.cone("head",a,b,ra,rb,IVORY if ra>.05 else OLD,.03)
for t in np.linspace(0,1,9)[:-1]:
    q=[V(*c) for c in SPINE]; f=lambda t:q[0]*(1-t)**2+q[1]*2*t*(1-t)+q[2]*t*t; K.cone("head",f(t),f(t+.125),.034*(1-t)+.006,.034*(.875-t)+.006,IVORY if t<.5 else OLD,.016,True)
for x,y,z,r in EYES: K.ball("head",(x-.010,y,z),(r*1.5,r*1.45,r*1.45),OLD,.014,True)
for x,y,z,r in EYES: K.ball("head",(x,y,z-.004),(.046,r*1.12,r*1.12),DARK,.005,True,cut=True)
K.ball("head",(.034,1.60,-1.440),(.018,.040,.020),DARK,.006,True,cut=True); K.ball("head",(0,1.74,-1.165),(.030,.030,.040),DARK,.01,cut=True); K.cone("head",(0,1.63,-1.285),(0,1.40,-1.432),.040,.012,DARK,.012,cut=True)
Q=Body()
for a,b,ra,rb in (((.070,1.690,-1.245),(.050,1.585,-1.345),.018,.017),((.050,1.585,-1.345),(.018,1.460,-1.412),.017,.014),((.018,1.460,-1.412),(0,1.360,-1.444),.014,.009)): Q.cone("jaw",a,b,ra,rb,IVORY,.015,True)
Q.cone("jaw",(.070,1.690,-1.245),(.074,1.735,-1.235),.014,.010,IVORY,.012,True)
def worn(p):
    x,y,z=p[...,0],p[...,1],p[...,2]; return .0011*np.sin(x*90+3*np.sin(y*41))*np.sin(y*77+z*63)-.0012*np.clip(np.sin((x+y)*120+4*np.sin(z*30))*4-3,0,1)
M=Model(names); al=[K,Q]
for body,cell,faces in ((K,.0062,26000),(Q,.005,900)):
    P,N,F=skin(body,cell,faces,worn); C=tones(body,P,.008); x,y,z=P.T
    n=np.sin(x*37+2*np.sin(z*19))*np.sin(z*43+y*31)+.5*np.sin(y*97+x*71); g=np.clip(n*.9-.35,0,1)[:,None]*.5; C=C*(1-g)+col('8a7650')*g
    m=np.clip(np.sin(x*23+z*17)*np.sin(y*19-z*29)*2.2-1.1,0,1)[:,None]*.45*(y>.13)[:,None]; C=C*(1-m)+col('5d5a48')*m
    if body is K:
        for ex,ey,ez,r in EYES: C[np.linalg.norm((np.stack([np.abs(x),y,z],1)-V(ex-.014,ey,ez-.004))/V(1.7,1.10,1.10),axis=1)<r*1.02]*=.22
    A=shade(al,P,N); M.add(P,N,C*A[:,None],weights(body,P,names,.006),F,A)
head=M.one("head")
for m in (1,-1):
    for i,L in enumerate((.92,.55,1.,.35,.80)):       # what held the fans up, some of it snapped
        a,b,c=(V(*q)*V(m,1,1) for q in RIBS[i]); e=a*(1-L)**2+b*2*L*(1-L)+c*L*L; h=a*(1-L/2)**2+b*L*(1-L/2)+c*L*L/4; M.tufts([a],[e-a],[.013],[IVORY],[OLD],head[None],6,bend=[h-(a+e)/2])
M.P=[p*BIG for p in M.P]; M.T=[t*BIG for t in M.T]
M.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),"strider_bones.json"),[[n,p,[round(c*BIG,3) for c in at]] for n,p,at in bones])
