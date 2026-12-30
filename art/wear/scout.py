from basic import *
A=shoes(Sheet('scout'))
def legs_(k): return A.cloth(k)*(YY>[612,600,600][k]).astype(np.uint8)*(YY<[1190,1190,1195][k]).astype(np.uint8)*(1-cv2.dilate(A.skin[k]//255,np.ones((13,13))))*(1-region(*[[[[530,540],[630,540],[630,672],[530,672]]],[[[340,540],[440,540],[440,672],[340,672]]],[[[280,540],[325,540],[325,672],[280,672]]]][k]))
@memo
def vest(off,at,wide,even=10,low=1.055,hem=None):
    s=shell((bone('ForeArm','Hand')<.1)&(bone('Arm')<.93)&(BP[:,1]>.93)&(BP[:,1]<1.72)&(bone('Head')<.7),off,even); s.cut(lambda p:np.where(p[:,1]>1.30,wide(p)-np.abs(p[:,0]),np.where(armish(p)&(np.abs(p[:,0])>.17),-1.,1.))); chesty(s); s.drape(chest); s.cut(lambda p:neck(p,at)); s.cut(hem or (lambda p:p[:,1]-low)); s.tidy(300); s.edge(6); s.over((BP[:,1]>low)&(neck(BP,at)>.004)&(np.abs(BP[:,0])<.20)&(arm<.6),.003); return s
def wide_scout(p): return .190+.0*p[:,1]
def tall_boot(side,sheet,top,own,room=.013,notch=0.,snug=.010):
    s=foot(side,sheet,shaft=top+.03,off=.016); y=s.P[:,1]; return s
@memo
def shaft(side,lo,top,off,own,views,even=8,reach=20,most=.02):
    # The leg of a tall boot or a shin guard
    s=shell((bone('LeftLeg','RightLeg','LeftUpLeg','RightUpLeg','Foot')>.5)&((BP[:,0]>0)==(side>0))&(BP[:,1]>lo-.04)&(BP[:,1]<top+.06),off,even); 
    if own is not None: s.fit(A_[own[0]],own=OWN[own[1]],views=views,reach=reach,least=off*.7,most=most,relax=.7)
    s.cut(lambda p:p[:,1]-lo); s.cut(lambda p:top-p[:,1]); s.tidy(200); s.edge(4); return s
A_={'scout':A}; OWN={'boot':lambda k:A.cloth(k)*(YY>1150).astype(np.uint8)}
def rimline(p,side,line): x=canon(p*np.array([side,1,1]),1)[0][:,0]; q=np.array(line,float); return Yc(np.interp(x,q[:,0],q[:,1]))
@memo
def scale(side,line,off,tilt=.010,drop=.075,inner=.168,even=20,top=9.):
    # One scale of a shoulder guard: hangs over the round of the shoulder down to a drawn edge (canvas points of the side view)
    s=shell((bone('Arm','Shoulder')>.2)&(bone('ForeArm','Hand')<.3)&((BP[:,0]>0)==(side>0))&(np.abs(BP[:,0])>inner-.05)&(BP[:,1]>1.30),off,even); s.cut(lambda p:np.abs(p[:,0])-inner); s.cut(lambda p:np.where(s.N[:,0]*side<-.35,-1.,1.)); s.push(lambda p:-off*.6*(1-step(inner,inner+.055,np.abs(p[:,0])))); lo=lambda p:rimline(p,side,line); s.push(lambda p:tilt*np.clip(1-(p[:,1]-lo(p))/drop,0,1)**1.5); s.cut(lambda p:p[:,1]-lo(p)); s.cut(lambda p:top-p[:,1]); s.tidy(80); s.edge(3); return s
S1=[(425,262),(431,262),(453,250),(468,258),(483,264),(500,260),(518,250),(548,256),(570,270)]; S2=[(420,300),(431,300),(450,306),(468,300),(483,282),(500,290),(526,298),(550,294),(570,284)]; S3=[(420,308),(445,312),(470,322),(495,336),(518,348),(533,334),(556,326),(575,318)]
def hood(c=V(0,1.70,-.045),off=.017,least=None):
    q=(bone('Head','Neck')>.4)|((BP[:,1]>1.52)&(np.abs(BP[:,0])<.10)&(arm<.2)); return ball(BP[q],c,off)
def build():
    ve=vest(.0075,(262,226,206),wide_scout,12)
    p1,p2,p3=scale(1,S1,.018),scale(1,S2,.013),scale(1,S3,.008)
    np.save(W+'scout_pads.npy',np.concatenate([q.P for q in (p1,p2,p3)]))
    for q in (p1,p2,p3): q.thick(.004,True)
    gem=block(V(-.010,1.549,.104),(.017,.014,.013),np.eye(3),.9,12); stick=tube([V(-.010,1.540,.106),V(-.010,1.510,.120),V(-.009,1.470,.134)],.0042); 
    le=shell((BP[:,1]<1.14)&(BP[:,1]>.10)&(arm<.3),.0045,12); le.drape(seat); le.cut(lambda p:1.074-p[:,1]); le.fit(A,own=legs_,where=lambda p:step(.93,.87,p[:,1])*step(.27,.33,p[:,1]),least=.004,reach=18,most=.012); le.cut(lambda p:p[:,1]-.17); le.tidy(200); le.edge(3); le.over((BP[:,1]<1.07)&(BP[:,1]>.18)&(arm<.3))
    bo=[]
    for g in (1,-1):
        f=foot(g,A,shaft=.13); sh_=shaft(g,.10,.262,.012,('scout','boot'),(0,1,2) if g>0 else (0,2,3)); sh_.over(le.P,.003); sh_.smooth(2); sh_.cut(lambda p:p[:,1]-.105); m=np.abs(np.arctan2(sh_.P[:,0]-sh_.P[:,0].mean(),sh_.P[:,2]-sh_.P[:,2].mean())); sh_.cut(.262-.030*(np.abs(np.sin(m))<.5)*(1-np.abs(np.sin(m))/.5)-sh_.P[:,1]); sh_.edge(3); sh_.thick(.004); bo+=[f,sh_]
    ho=hood(); ho.fit(A,views=(0,1,2,3),reach=34,inside=12,most=.07,own=lambda k:HOOD(k),rounds=3); 
    ho.over((BP[:,1]>1.45)&(np.abs(BP[:,0])<.17)&(BP[:,2]<.02),.006,reach=.03); ho.over(ve.P,.006,reach=.03); ho.smooth(8); ho.cut(lambda p:p[:,1]-(neckline(p,(282,232,236)))); face=FACE[0]; ho.cut(lambda p:np.where(p[:,2]>-.055,-face(p),50.)); ho.cut(lambda p:(lambda uv:np.where(uv[:,1]>225,50.,uv[:,0]-np.interp(uv[:,1],[0,30,62,95,157,196,212,225],[360,378,412,430,438,428,400,340])))(canon(p*np.where(p[:,:1]<0,-1,1)**np.array([1,0,0]),1)[0])); ho.tidy(400); ho.edge(10)
    worn=[(p.P,p.F) for p in (ve,p1,p2,p3,le,ho,*bo)]; ve.thick(.004); le.thick(.003); ho.thick(.006,True)
    return dict(scout_vest=join(ve,p1,p2,p3,gem,stick),scout_legs=le,scout_boots=join(*bo),scout_hood=ho),worn
def neckline(p,at,zc=-.055): a=np.arctan2(p[:,0],p[:,2]-zc); c=np.cos(a); f,m,b=[Yc(v) for v in at]; return m+np.where(c>0,(f-m)*c**2,(b-m)*c**2)
H0=[region([[340,0],[560,0],[560,215],[530,245],[450,290],[380,262],[340,215]]),region([[360,0],[570,0],[570,232],[480,232],[440,250],[395,275],[380,255],[400,205],[430,170],[400,60],[365,50]]),region([[360,0],[560,0],[560,212],[500,236],[400,236],[355,212]])]
FACE=[Poly(0,[(448,28),(478,38),(497,70),(501,120),(497,165),(482,184),(465,196),(432,196),(415,184),(398,165),(393,120),(398,70),(418,38)]),None,None]
def HOOD(k):
    m=((A.m[k]>127)*H0[k]).astype(np.uint8)
    if k==1: m=m*(1-cv2.dilate(A.skin[1]//255,np.ones((9,9))))*(cv2.cvtColor(A.c[1],cv2.COLOR_BGR2HSV)[...,0]>100).astype(np.uint8); m=cv2.morphologyEx(cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((11,11))),cv2.MORPH_OPEN,np.ones((7,7)))
    return m
def HOODP(k): m=cv2.erode(HOOD(k),np.ones((9,9)))*(1-GEM[k]); return m*(FACE[0].d[200:200+CH,200:200+CW]<-6).astype(np.uint8) if k==0 else m
GEM=[region([[424,238],[466,238],[466,322],[424,322]]),region([[376,238],[408,238],[408,322],[376,322]]),region([[0,0],[1,0],[1,1]])]
def TOP(k): return (GEM[k]*(A.m[k]>127)).astype(np.uint8)| A.cloth(k)*(YY<[570,566,552][k]).astype(np.uint8)*(1-H0[k]*(YY<[262,250,228][k]).astype(np.uint8))
amber=lambda k:cv2.GaussianBlur(((cv2.cvtColor(A.c[k],cv2.COLOR_BGR2HSV)[...,1]>190)&(A.c[k][...,2]>140)&(np.abs(YY-256)<22)&(XX<470)).astype(np.float32),(0,0),1.5)
def cream(p,n,c):
    # Its scales: deep red with pale spots, and a pale lip along every edge
    i=np.flatnonzero((p[:,0]>.14)&(p[:,1]>1.34)); d=cv2.flann_Index(np.load(W+'scout_pads.npy').astype(np.float32),dict(algorithm=1,trees=2)).knnSearch(p[i].astype(np.float32),1,params=dict(checks=32))[1][:,0]; i=i[d<.0062**2]; g=np.random.default_rng(5); q=p[g.choice(i,min(230,len(i)),replace=False)]; rad=g.uniform(.0014,.0034,len(q)); dot=np.concatenate([((np.linalg.norm(p[j][:,None].astype(np.float32)-q[None].astype(np.float32),axis=2)-rad)).min(1) for j in np.array_split(i,max(1,len(i)//4000))]); c=c.copy(); lum=c[i].mean(1,keepdims=True); c[i]=.55*c[i]*np.array([1.,.62,.62])+.45*np.array([.105,.013,.012])*(.55+1.1*np.clip(lum/.08,.2,1.4)*.6); w=(1-step(-.0003,.0008,dot))[:,None]*.8; c[i]=c[i]*(1-w)+np.array([.40,.24,.19])*w
    d=np.min([np.abs(p[:,1]-rimline(p,1,l)-.002) for l in (S1,S2,S3)],0); w=np.zeros((len(p),1)); w[i,0]=(1-step(.0025,.0045,d[i]))*.55; return c*(1-w)+np.array([.34,.25,.17])*w
C=dict(sheet=A,size=1024)
PAINT=dict(scout_vest=dict(C,tint=cream,size=1536,own=TOP,stuff='cloth',rough=lambda p,n,c:np.where((p[:,0]>.2)|(c[:,0]>c[:,2]*3),.45,.88),glow=amber),scout_legs=dict(C,inner=True,size=1536,own=legs_,stuff='cloth',rough=.84),scout_boots=dict(C,inner=True,own=lambda k:A.cloth(k)*(YY>1140).astype(np.uint8),stuff='leather',rough=.72,deep=.0013),scout_hood=dict(C,own=HOODP,stuff='cloth',rough=.9,deep=.0016))
if __name__=='__main__': run(__file__,build,PAINT)
