from plates import *
VS=shoes(Sheet('hide_vest')); CS=Sheet('hide_cloak'); PS=Sheet('expedition_pack'); HP=Sheet('hushcap_pack')
for k,q in ((0,[[[318,205],[582,205],[590,560],[480,712],[330,640]]]),(1,[[[350,205],[590,190],[590,300],[420,300],[430,560],[350,700]],[[500,300],[590,300],[590,600],[530,600]]]),(2,[[[300,190],[600,190],[600,600],[300,600]]])): VS.skin[k][region(*q)>0]=0
for k in range(3): CS.skin[k][:]=0; PS.skin[k][:]=0; HP.skin[k][:]=0
# What hangs behind him stands nearer the camera in the back view than he does: the drawings are flat, so they are enlarged to suit
BIG={}
for S_,g in ((PS,1.075),(HP,1.075),(CS,1.055)):
    M=np.float32([[g,0,450*(1-g)],[0,g,690*(1-g)]]); BIG[S_.name]=M
    for a in (S_.c,S_.m,S_.skin): a[2]=cv2.warpAffine(a[2],M,(CW,CH),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
big=lambda S_,q:cv2.warpAffine(q,BIG[S_.name],(CW,CH),flags=cv2.INTER_NEAREST)
hs=lambda S_,k:cv2.cvtColor(cv2.GaussianBlur(S_.c[k],(0,0),1.5),cv2.COLOR_BGR2HSV).astype(int)
A_V=[region([[384,200],[322,240],[314,400],[320,560],[338,642],[482,712],[512,640],[546,520],[582,560],[585,400],[588,244],[520,204],[462,288]]),region([[455,212],[500,190],[560,200],[586,330],[578,480],[566,600],[500,600],[510,470],[570,300],[540,225],[500,215],[455,250],[440,310],[438,420],[405,560],[380,690],[350,700],[348,480],[360,330],[390,250]]),region([[312,226],[400,186],[520,186],[596,226],[586,400],[598,600],[318,600],[312,400]])]
own_v=lambda k:(VS.m[k]>127).astype(np.uint8)*A_V[k]*(1-(region([[280,560],[342,560],[342,680],[280,680]],[[555,560],[620,560],[620,680],[555,680]]) if k!=1 else region([[372,545],[440,545],[440,680],[372,680]])))*(1-cv2.dilate(VS.skin[k]//255,np.ones((7,7))))
@memo
def wrap():
    s=vest(.012,(286,208,190),lambda p:.186+0*p[:,1],30,low=.86,hem=lambda p:np.where(p[:,1]>1.25,1.,p[:,1]-np.where(p[:,2]>.03,Yc(np.interp(canon(p,0)[0][:,0],[290,335,480,505,540,600],[600,636,704,650,575,590])),Yc(597)))); s.over(BASE['shirt'][0],.004,reach=.03); s.over(BASE['trousers'][0][BASE['trousers'][0][:,1]>.90],.006,reach=.03); b=belt_only(); s.over(b.P[b.P[:,1]>1.0],.014,6,reach=.05); s.smooth(4); s.edge(5); return s
def curve(y,T,V_): return np.interp(y,T,V_)
def sweep(cy): # how wide and how deep the cape hangs at each row
    return np.interp(cy,[215,240,260,300,350,450,550,650,750,850,960,1140],[.120,.20,.262,.298,.342,.385,.412,.428,.440,.452,.460,.466]),np.interp(cy,[215,300,380,500,700,900,1140],[-.196,-.224,-.248,-.262,-.284,-.304,-.312])
@memo
def cape(rows_=150,n=220):
    cy=np.r_[np.linspace(196,360,60),np.linspace(368,1150,rows_-60)]; th=np.linspace(-np.pi,np.pi,n,endpoint=False); s_,c_=np.sin(th),np.cos(th); zc=-.045; pts=np.concatenate([BP[(BP[:,1]>1.30)&(bone('Head','Neck')<.5)&(bone('ForeArm','Hand')<.2)]+BN[(BP[:,1]>1.30)&(bone('Head','Neck')<.5)&(bone('ForeArm','Hand')<.2)]*.034,BASE['shirt'][0][BASE['shirt'][0][:,1]>1.30]]); hull,C_,D=rings(pts,[Yc(v) for v in cy[:60]],.0,n=n,slab=.012,centre=lambda y:V(0,zc)); R=np.zeros((rows_,n)); dirs=np.arctan2(D[:,0],D[:,1]); o=np.argsort(dirs%(2*np.pi)); 
    for i,y in enumerate(cy):
        xs,zb=sweep(y); e=1/np.sqrt((np.abs(s_)/xs)**2.3+(np.abs(c_)/np.where(c_>0,.200+.03*step(300,600,y),-(zb-zc)))**2.3)**(2/2.3); h=np.interp(th%(2*np.pi),(dirs%(2*np.pi))[o],hull[min(i,59)][o],period=2*np.pi) if i<60 else 0; R[i]=np.maximum(e if y>262 else e*.0,h) if i<60 else e
    for i in range(1,rows_): R[i]=np.maximum(R[i],np.where(cy[i]>250,R[i-1]*.999,0))
    R=cv2.GaussianBlur(np.concatenate([R[:,-6:],R,R[:,:6]],1),(0,0),1.8)[:,6:-6]
    f=step(380,900,cy)[:,None]; R=R*(1+f*(.050*np.sin(th*9+.4)+.022*np.sin(th*17+1.))*(np.abs(th)>.9)); P=np.stack([R*s_,np.repeat(Yc(cy)[:,None],n,1),zc+R*c_],-1).reshape(-1,3); i,j=np.meshgrid(np.arange(rows_-1),np.arange(n),indexing='ij'); k=(j+1)%n; a,b,c,d=(i*n+j).ravel(),(i*n+k).ravel(),((i+1)*n+j).ravel(),((i+1)*n+k).ravel(); s=Piece(P,np.concatenate([np.stack([a,c,d],1),np.stack([a,d,b],1)])); s.skin=None
    if (s.N[:,2]*(s.P[:,2]-zc)).mean()<0: s.F=s.F[:,::-1]
    def keep(p):
        uv=canon(p,0)[0]; y=(.925-p[:,1])*PXM+690; w=np.abs(p[:,0])*PXM*1.03; open_=np.interp(y,[312,320,334,362,384,400,1200],[0,60,112,158,190,420,460]); ze=np.interp(y,[312,345,390,450,500,700,1200],[.05,.02,-.025,-.090,-.115,-.140,-.150]); a=np.maximum(w-open_,(ze-p[:,2])*PXM); return np.where((y<312)|(p[:,2]<-.16),40,a)
    s.cut(lambda p:keep(p)); 
    def hem_(p): y=(.925-p[:,1])*PXM+690; w=np.abs(p[:,0])*PXM*.95; return np.minimum(1135-np.maximum(w-28,0)*1.09-y,np.where(w<34,905+w*8.2-y,99))
    s.cut(lambda p:hem_(p)); s.cut(lambda p:Yc(np.interp(np.abs(np.arctan2(p[:,0],p[:,2]-zc)),[0,.5,1.5,3.15],[262,236,212,206]))-p[:,1]); s.cut(lambda p:np.where((p[:,2]>0)&(p[:,1]>Yc(312)),np.abs(p[:,0])*PXM-np.interp((.925-p[:,1])*PXM+690,[205,300],[60,4]),50)); s.tidy(300); s.edge(4)
    s.push(lambda p:.005*step(6,-2,(.925-p[:,1])*PXM+690-np.where(p[:,2]<-.05,395-np.minimum(np.abs(p[:,0])*PXM,170)*.30,352)))
    return s
WIDE=lambda t:np.interp(np.abs(t),[0,.5,1.0,1.57,2.4,3.15],[.176,.188,.190,.186,.165,.146])
@memo
def collar():
    # A fleece collar that stands off his neck and rolls over onto the cape. a runs from his throat round to his nape
    n=160; m=26; zc=-.055; a=np.linspace(-np.pi,np.pi,n,endpoint=False); aa=np.abs(a); top=np.interp(aa,[0,.35,.6,1.2,2.,3.15],[296,240,188,172,156,150]); low=np.interp(aa,[0,.30,.55,.95,1.5,2.2,3.15],[326,312,290,280,248,221,216])
    B=BP[(bone('ForeArm','Hand')<.2)&(BP[:,1]>1.3)&(BP[:,1]<1.75)]; C_=np.concatenate([B,cape().P[:,:3]]); ang=lambda q:np.arctan2(q[:,0],q[:,2]-zc)
    def reach(Q,y,wide): t=ang(Q); r=np.hypot(Q[:,0],Q[:,2]-zc); return np.array([r[(np.abs(Q[:,1]-Yc(v))<.018)&(np.abs((t-u+np.pi)%(2*np.pi)-np.pi)<wide)].max(initial=0) for u,v in zip(a,y)])
    ease=lambda r:cv2.GaussianBlur(np.concatenate([r[-20:],r,r[:20]]).reshape(1,-1),(0,0),3).ravel()[20:-20]
    ri=ease(reach(B,top,.10))+.016; ro=np.maximum(np.minimum(ease(reach(C_,low,.10))+.014,WIDE(a)),ri+.03); P=[]
    # Over his shoulders it comes to rest on what is under it
    rest=np.array([C_[(np.abs(C_[:,0]-np.sin(u)*v)<.02)&(np.abs(C_[:,2]-zc-np.cos(u)*v)<.02)&(C_[:,1]<1.62),1].max(initial=0) for u,v in zip(a,ro)]); rest=ease(np.where(aa>.75,rest+.012,Yc(low))); low=np.minimum(low,(.925-rest)*PXM+690)
    for v in np.linspace(0,1,m): y=(1-v)**2*top+2*v*(1-v)*(top-8+.10*(low-top))+v*v*low; r=(1-v)**2*ri+2*v*(1-v)*(ri*.25+ro*.75)+v*v*ro; P.append(np.stack([np.sin(a)*r,Yc(y),zc+np.cos(a)*r],1))
    i,j=np.meshgrid(np.arange(m-1),np.arange(n),indexing='ij'); k=(j+1)%n; q0,q1,q2,q3=(i*n+j).ravel(),(i*n+k).ravel(),((i+1)*n+j).ravel(),((i+1)*n+k).ravel(); s=Piece(np.concatenate(P),np.concatenate([np.stack([q0,q2,q3],1),np.stack([q0,q3,q1],1)])); s.skin=None
    if s.N[:,1].mean()<0: s.F=s.F[:,::-1]
    s.over(cape().P,.010,4,reach=.05); s.cut(lambda p:np.where(p[:,2]>0,np.abs(p[:,0])*PXM-np.interp((.925-p[:,1])*PXM+690,[150,200,300],[46,44,5]),50)); s.edge(6); s.smooth(2); q=cells(s.P,.026,5)[1]; s.push(np.minimum(q/max(q.max(),1e-6)*1.6,1)*.0035); return s
def yoke(p,n):
    # The shoulders of the cape, above its stitched edge: plain hide, whatever the drawing had lying over it
    side=np.abs(n[:,0])>np.abs(n[:,2]); f,q,b=canon(p,0)[0],canon(p*np.where(p[:,:1]<0,-1,1)**np.array([1,0,0]),1)[0],canon(p,2)[0]
    edge=np.where(side,np.interp(q[:,0],[380,420,450,465,500,540,570,600],[308,318,345,356,340,328,338,372])-q[:,1],np.where(n[:,2]>0,np.interp(np.abs(f[:,0]-450),[26,80,120,150,200],[316,328,345,365,395])-f[:,1],np.interp(np.abs(b[:,0]-450),[0,60,140,190,210],[385,352,330,318,322])-b[:,1])); return step(12,30,edge)*step(-.75,-.30,n[:,2])
# 0 the cape, 1 its collar, 2 and 3 the clasp and its strap
CLOAK=[(lambda p,n,part,li:part==1,(2,385,130,525,172)),(lambda p,n,part,li:(part==0)*(li<.5)*yoke(p,n),(2,310,215,430,300))]
def own_c(k):
    m=(CS.m[k]>127).astype(np.uint8); h=hs(CS,k); brown=((h[...,1]>62)&(h[...,0]<22)).astype(np.uint8)
    if k==2: return m*big(CS,region([[555,140],[345,140],[200,300],[170,860],[430,1150],[500,1150],[760,860],[690,300]])*(YY>146).astype(np.uint8))
    if k==1: return m*region([[540,140],[590,150],[600,215],[660,860],[690,1130],[600,1080],[545,880],[536,520],[500,420],[455,345],[370,312],[380,260]])
    return m*region([[414,284],[482,284],[476,414],[414,414]],[[320,170],[392,172],[404,205],[432,286],[470,286],[494,205],[506,172],[580,175],[600,240],[690,340],[770,870],[730,870],[700,600],[640,430],[590,370],[520,318],[380,318],[310,370],[250,440],[205,600],[190,870],[150,870],[230,340],[300,240]])
@memo
def straps():
    s=shell((fore<.3)&(BP[:,1]>1.08)&(BP[:,1]<1.72)&(bone('Head','Neck')<.7),.0165,60); s.drape(chest); y=lambda p:(.925-p[:,1])*PXM+690
    w=lambda p:np.where(p[:,2]>-.05,np.minimum(np.abs(p[:,0])*PXM-np.interp(y(p),[205,250,330,400,520],[66,78,104,112,134]),np.interp(y(p),[205,250,330,400,520],[112,132,143,146,150])-np.abs(p[:,0])*PXM),np.minimum(np.abs(p[:,0])*PXM-66,112-np.abs(p[:,0])*PXM))
    s.cut(lambda p:np.where(armish(p)&(p[:,1]<1.45),-20,np.maximum(w(p),np.where((p[:,2]>0)&(np.abs(p[:,0])<.16),np.minimum(y(p)-313,333-y(p)),-30)))); s.cut(lambda p:np.where(p[:,2]>-.05,p[:,1]-Yc(518),p[:,1]-Yc(330))); s.tidy(60); s.edge(3); return s
def roll(c,r,half,n=40):
    x=np.array([-half,-half+.004,-half+.012]+list(np.linspace(-half+.03,half-.03,18))+[half-.012,half-.004,half]); rr=r*np.array([.90,.97,1.]+[1.]*18+[1.,.97,.90]); a=np.linspace(0,2*np.pi,n,endpoint=False); P=np.concatenate([np.stack([np.full(n,u),v*np.sin(a),v*np.cos(a)],1) for u,v in zip(x,rr)]+[V(-half,0,0)[None],V(half,0,0)[None]])+c; m=len(x); F=[]
    for i in range(m-1): j=np.arange(n); k=(j+1)%n; F+=[np.stack([i*n+j,(i+1)*n+k,(i+1)*n+j],1),np.stack([i*n+j,i*n+k,(i+1)*n+k],1)]
    j=np.arange(n); k=(j+1)%n; F+=[np.stack([np.full(n,m*n),k,j],1),np.stack([np.full(n,m*n+1),(m-1)*n+j,(m-1)*n+k],1)]; s=Piece(P,np.concatenate(F)); s.skin=None
    if ((s.P-c)*s.N).sum(1).mean()<0: s.F=s.F[:,::-1]
    return s
zz=lambda cx:(450-cx)/PXM*1.0
def bag(x0,x1,c0,c1,z0,z1,soft=.35,n=22): return block(V((x0+x1)/2,(Yc(c0)+Yc(c1))/2,(z0+z1)/2),(abs(x1-x0)/2,abs(Yc(c0)-Yc(c1))/2,abs(z1-z0)/2),np.eye(3),soft,n)
def crown(c,rx,rz,high,droop,turn=0.,seed=0,n=84,m=20):
    # One shelf of cap: humped above, gilled beneath, with a waved rim
    a=np.linspace(-np.pi,np.pi,n,endpoint=False); g=np.random.default_rng(seed); wob=1+.045*np.sin(a*5+g.uniform(0,6))+.03*np.sin(a*9+g.uniform(0,6)); lift=.010*np.sin(a*5+g.uniform(0,6)); P=[]
    for t in np.linspace(.04,1,m): P.append(np.stack([np.sin(a)*rx*wob*t,high*(1-t**2.2)-droop*t**3+lift*t**2,np.cos(a)*rz*wob*t],1))
    for t in np.linspace(.985,.25,m-6): P.append(np.stack([np.sin(a)*rx*wob*t,-droop*t**2-.008-(1-t)*high*.75+lift*t**2,np.cos(a)*rz*wob*t],1))
    P=np.concatenate(P); r=len(P)//n; F=[]
    for i in range(r-1): j=np.arange(n); k=(j+1)%n; F+=[np.stack([i*n+j,(i+1)*n+j,(i+1)*n+k],1),np.stack([i*n+j,(i+1)*n+k,i*n+k],1)]
    F=np.concatenate(F+[np.stack([np.zeros(n-2,int),np.arange(1,n-1),np.arange(2,n)],1)]); q=np.cos(turn),np.sin(turn); P=np.stack([P[:,0]*q[0]-P[:,1]*q[1],P[:,0]*q[1]+P[:,1]*q[0],P[:,2]],1)+c; s=Piece(P,F); s.skin=None
    if (s.N[:n*8,1]).mean()<0: s.F=s.F[:,::-1]
    return s
def build():
    ve=wrap(); cl=stick(ve.P,ve.N,0,(462,290),(.026,.024,.008),0,.0,.9,10); rb=[]
    e=lay_over(ve.P,ve.F,(ve.P[:,2]>0)&(ve.P[:,1]>1.3),.006,8,1); f=Poly(0,[(478,292),(492,290),(530,366),(514,370)]); e.cut(lambda p:f(p)); e.tidy(20)
    ca=cape(); co=collar(); ca.cut(lambda p:(lambda t:np.maximum(Yc(np.interp(np.abs(t),[0,.30,.55,.95,1.5,2.2,3.15],[304,290,268,262,240,210,204]))-p[:,1],np.hypot(p[:,0],p[:,2]+.055)-WIDE(t)+.035))(np.arctan2(p[:,0],p[:,2]+.055))); ca.tidy(300); fr=np.array([[448,300]]); a,b=land(co.P,co.N,0,[(410,292),(486,292)]); mid=V(0,Yc(302),max(a[:,2].max(),.10)+.012); front=lambda q,y0,y1,w=.034:q[(np.abs(q[:,0])<w)&(q[:,1]<Yc(y0))&(q[:,1]>Yc(y1)),2].max(initial=0); mid[2]=max(front(BASE['shirt'][0],284,322),front(ca.P,284,322),front(co.P,296,322,.02))+.008; low_=front(BASE['shirt'][0],340,395)+.008; at_=lambda cy,z:.925+(690-cy)/PXM*(4-z)/4; ck=block(V(0,at_(310,mid[2]),mid[2]),(.037,.026,.009),np.eye(3),.8,10); tilt=np.clip((low_-mid[2])/.088,-.5,.5); rib=block(V(-.002,at_(367,(mid[2]+low_)/2),(mid[2]+low_)/2-.002),(.028,.058,.004),np.stack([V(1,0,0),unit(V(0,-1,tilt))*-1,unit(V(0,tilt,1))]),.5,14)
    st=straps(); bod=bag(-.188,.188,252,640,zz(556),zz(700),.42,30); bod.push(lambda p:-.03*step(1.36,1.56,p[:,1])*step(-.25,-.38,p[:,2])); side=[bag(g*.180,g*.262,455,640,zz(570),zz(688),.45,16) for g in (1,-1)]; ro=roll(V(0,Yc(219),zz(613)),.066,.212); web=[bag(g*.128-.017,g*.128+.017,262,512,zz(690),zz(712),.3,14) for g in (1,-1)]; bk=stick(st.P,st.N,0,(448,323),(.030,.019,.007),0,.0,.6,8)
    s2=straps(); b2=stick(s2.P,s2.N,0,(448,341),(.042,.020,.008),0,.0,.6,8); sack=bag(-.278,.278,440,640,zz(560),zz(735),.85,34); sack.push(lambda p:.010*np.sin(p[:,0]*62+np.sin(p[:,1]*30))*step(.0,.5,np.abs(sack.N[:,2])+np.abs(sack.N[:,0]))); r2=roll(V(0,Yc(680),zz(627)),.084,.272); pk=[stick(sack.P,sack.N,1,(632,522),(.080,.094,.022),0,-.004,.4,12)]; pk+=[Piece(pk[0].P*[-1,1,1],pk[0].F[:,::-1])]; core=bag(-.20,.20,200,470,zz(560),zz(640),.7,20); lash=[]
    CR=[((450,214),.115,650,.055,0,1),((478,262),.165,700,.075,.05,2),((300,318),.120,690,.080,.10,3),((602,318),.120,690,.080,-.10,4),((452,330),.165,735,.080,.0,5),((292,440),.118,700,.085,.08,6),((610,440),.118,700,.085,-.08,7),((400,398),.150,748,.075,.10,8),((512,480),.165,742,.120,-.05,9)]
    cs=[]
    for (x,y),rx,zr,hi,tu,sd in CR: zc=zz(600); cs.append(crown(V(-(x-450)/PXM,Yc(y)+.012,zc),rx,abs(zz(zr)-zc),hi,.018,-tu,sd))
    for g in (1,-1): lash+=[bag(g*.123-.024,g*.123+.024,188,610,zz(752),zz(772),.4,16)]
    for q in lash: q.push(lambda p:0*p[:,0]); q.P[:,2]+=np.interp((.925-q.P[:,1])*PXM+690,[180,230,300,400,470,520,620],[.170,.080,.030,.0,.0,.030,.060])
    hv=[ve,cl,e]; hc=[ca,co,ck,rib]; fp=[bod,*side,ro,bk,st]; hp=[sack,r2,*pk,core,*cs,b2,s2]; W=lambda *q:[(p.P,p.F) for p in q]; worn=dict(hide_vest=W(*hv),hide_cloak=W(ca,co),field_pack=W(*fp),hushcap_pack=W(*hp))
    ve.thick(.005,True); e.thick(.003); ca.thick(.004,True); co.thick(.022,True); st.thick(.011); s2.thick(.011)
    return dict(hide_vest=join(*hv),hide_cloak=join(*hc),field_pack=join(*fp),hushcap_pack=join(*hp)),worn
def own_p(k):
    h=hs(PS,k); m=(PS.m[k]>127).astype(np.uint8); tl=((h[...,0]>78)&(h[...,0]<112)&(h[...,1]>75)).astype(np.uint8)
    if k==0: return cv2.morphologyEx(m*tl*region([[290,190],[606,190],[606,530],[290,530]]),cv2.MORPH_CLOSE,np.ones((9,9)))|m*region([[416,306],[476,306],[476,340],[416,340]])
    if k==1: return m*region([[566,160],[740,160],[740,640],[556,640],[556,300]])|cv2.morphologyEx(m*tl,cv2.MORPH_CLOSE,np.ones((7,7)))
    return m*big(PS,region([[325,172],[605,172],[600,440],[640,455],[640,640],[600,680],[330,680],[272,640],[272,455],[325,440]]))
def own_h(k):
    m=(HP.m[k]>127).astype(np.uint8)
    if k==0: return m*region([[310,212],[372,196],[372,240],[352,330],[548,330],[526,240],[526,196],[588,212],[596,430],[606,560],[572,560],[550,360],[348,360],[330,560],[296,560],[302,430]])
    if k==1: return m*region([[555,160],[790,160],[790,560],[690,740],[555,740]])
    return m*big(HP,region([[340,160],[560,160],[660,250],[700,430],[670,560],[650,745],[250,745],[250,560],[200,430],[230,250]]))
def glow_h(k): h=hs(HP,k); return cv2.GaussianBlur(((h[...,0]>12)&(h[...,0]<34)&(h[...,2]>185)&(h[...,1]>70)).astype(np.float32)*own_h(k),(0,0),2)
fur=lambda p,n,c:c
C=dict(size=1536,rough=.92)
PAINT=dict(hide_vest=dict(C,sheet=VS,own=own_v,stuff='cloth',deep=.0016,light=.35),hide_cloak=dict(C,patches=CLOAK,size=2048,sheet=CS,own=own_c,dull=.64,lift=1.0,kin=(.12,.66),under=.30,stuff='cloth',deep=.0020,light=.35),field_pack=dict(C,sheet=PS,own=own_p,dull=.72,stuff='cloth',rough=.82,deep=.0022,light=.4),hushcap_pack=dict(C,size=2048,sheet=HP,own=own_h,dull=.8,stuff='leather',rough=.6,deep=.0022,light=.3,glow=glow_h))
if __name__=='__main__': run(__file__,build,PAINT)
