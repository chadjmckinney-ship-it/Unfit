from plates import *
A=shoes(Sheet('amberguard'))
# The cream gills and the amber are close to the colour of skin, and are not
for k,q in ((0,[[[313,330],[585,330],[585,560],[490,625],[410,625],[313,560]],[[340,60],[402,60],[402,197],[340,197]],[[499,60],[560,60],[560,197],[499,197]]]),(1,[[[330,325],[425,325],[425,625],[330,625]],[[432,50],[570,50],[570,150],[470,150],[430,190],[425,160]]])): A.skin[k][region(*q)>0]=0
A.got={}
SHEETS['amber']=A
LAB=[cv2.cvtColor(cv2.GaussianBlur(A.c[k],(0,0),1.5),cv2.COLOR_BGR2LAB).astype(int) for k in range(3)]
def red(k): q=((LAB[k][...,1]>136)&(LAB[k][...,2]<146)).astype(np.uint8)*A.cloth(k); return cv2.morphologyEx(cv2.morphologyEx(q,cv2.MORPH_CLOSE,np.ones((15,15))),cv2.MORPH_OPEN,np.ones((5,5)))*A.cloth(k)
HEM=[region([[300,190],[600,190],[600,552],[572,558],[540,566],[512,584],[478,618],[425,618],[392,584],[362,566],[332,556],[300,552]]),region([[330,180],[580,180],[580,552],[372,552],[368,610],[340,610]]),region([[300,180],[600,180],[600,548],[300,548]])]
def TOPA(k): return A.cloth(k)*HEM[k]|(cv2.dilate(HEM[k],np.ones((1,1)))*0)|A.cloth(k)*region([[205,195],[690,195],[690,395],[205,395]])
def LEGA(k): return red(k)*((YY>632)&(YY<[1032,1035,985][k])).astype(np.uint8)|A.cloth(k)*(region([[338,600],[378,600],[378,664],[338,664]],[[520,600],[560,600],[560,664],[520,664]]) if k==0 else 0*A.cloth(k))
def SHIN(k): return A.cloth(k)*(YY>[1012,1010,1000][k]).astype(np.uint8)
def HAT(k): return A.cloth(k)*(YY<[200,190,190][k]).astype(np.uint8)
OWNS['shin']=lambda k:SHIN(k)*(YY<1262).astype(np.uint8)
def cuirass():
    s=vest(.0125,(262,206,196),lambda p:.186+0*p[:,1],60,low=1.02,hem=lambda p:np.where(p[:,1]>1.25,1.,p[:,1]-np.where(p[:,2]>.02,Yc(np.interp(np.abs(p[:,0]),[0,.035,.09,.13,.17,.25],[620,614,580,564,554,550])),Yc(549))))
    b=belt_only(); s.over(b.P[(b.P[:,2]>.05)],0.013,reach=.04); fan=cv2.GaussianBlur(((LAB[0][...,2]>146)&(HEM[0]>0)&(YY>335)&(YY<612)).astype(np.float32),(0,0),2.5); s.push(lambda p:-.007*look(fan,canon(p,0)[0])*(s.N[:,2]>.15)); return s
U=[(425,268),(440,285),(470,308),(505,318),(545,312),(575,292)]; D=[(420,335),(445,350),(480,362),(510,366),(545,358),(578,335)]
def hat():
    n,m=120,40; a=np.linspace(-np.pi,np.pi,n,endpoint=False); s_,c_=np.sin(a),np.cos(a); bz=np.where(c_>0,.150*np.abs(c_),-.158*np.abs(c_)); bx=.138*s_; by=np.where(c_>0,1.800+.0*c_,1.0)*1.; by=np.where(c_>0,1.797+(1.803-1.797)*c_**2,1.797+(1.722-1.797)*c_**2); apex=V(0,1.905,-.035); P=[]; pw=1.55+c_**2*np.where(c_>0,1.0,.6)
    H=BP[(bone('Head')>.6)&(BP[:,1]>1.80)]; an=np.arctan2(H[:,0],H[:,2]-apex[2])
    # Full enough, all round alike, to clear his hair
    for _ in range(40):
        at_=lambda v:np.interp(an,a,v,period=2*np.pi); r_=np.hypot(H[:,0],H[:,2]-apex[2]); R_=np.hypot(at_(bx),at_(bz)-apex[2]); t_=np.clip(r_/R_,0,1); lack=(H[:,1]+.007-(at_(by)+(apex[1]-at_(by))*(1-t_**at_(pw)))).max()
        if lack<=0: break
        pw=pw+.05; apex=apex+V(0,.0035,0)
    for t in np.linspace(.03,1,m): f=t; h=1-t**pw; P.append(np.stack([bx*f,by+(apex[1]-by)*h,apex[2]*(1-f)+bz*f],1))
    P=np.concatenate(P+[apex[None]]); F=[]
    for i in range(m-1):
        j=np.arange(n); k=(j+1)%n; F+=[np.stack([i*n+j,(i+1)*n+j,(i+1)*n+k],1),np.stack([i*n+j,(i+1)*n+k,i*n+k],1)]
    j=np.arange(n); F.append(np.stack([np.full(n,m*n),j,(j+1)%n],1)); s=Piece(P,np.concatenate(F)); s.skin=None
    if (s.N[:,1]).mean()<0: s.F=s.F[:,::-1]
    print('cap',round(float(lack),4),pw.min().round(2),apex.round(3)); s.smooth(2); s.push(lambda p:.010*np.exp(-(p[:,0]/.009)**2)*(p[:,1]>1.80)); return s
def coif():
    s=ball(BP[bone('Head')>.5],V(0,1.74,-.02),.010); s.push(lambda p:.030*step(Yc(125),Yc(70),p[:,1])*np.clip(1-np.abs(p[:,2]+.02)/.12,0,1)); s.cut(lambda p:1.835-p[:,1])
    f=Poly(0,[(402,60),(498,60),(499,120),(494,165),(484,197),(416,197),(406,165),(401,120)]); s.cut(lambda p:np.where(p[:,2]>-.01,-f(p),50.)); s.cut(lambda p:(lambda uv:np.where(uv[:,1]>172,50.,uv[:,0]-np.interp(uv[:,1],[60,90,130,172],[404,412,416,396])))(canon(p*np.where(p[:,:1]<0,-1,1)**np.array([1,0,0]),1)[0])); g=lambda p:canon(p*np.array([np.where(p[:,0]<0,-1,1),np.ones(len(p)),np.ones(len(p))]).T,1)[0]; s.cut(lambda p:np.interp(g(p)[:,0],[395,410,440,475,530,560],[196,194,176,152,140,138])-g(p)[:,1]); s.tidy(200); s.edge(5); return s
def build():
    cu=cuirass(); pads=[]
    for g in (1,-1): pads+=[scale(g,D,.017,.014,.09,.160,60),scale(g,U,.027,.008,.10,.112,60)]
    IN=[(640,300),(655,322),(670,335),(720,358),(790,363),(850,368),(880,384),(906,398)]; RE=[(640,440),(665,455),(700,490),(760,512),(850,505),(905,475)]
    legs=[]
    for g in (1,-1):
        legs+=[panel(g,'trousers',.010,642,904,IN,RE,40,.006),dome(g,'trousers',.014,(324,966),(50,76),.012),panel(g,'trousers',.007,604,662,[(600,374),(662,374)],[(600,400),(662,400)])]
        legs[-1].cut(lambda p,g=g:at_view(p,g,0)[:,0]-344)
    boots=[]
    for g in (1,-1): boots+=[foot(g,A),greave(g,'trousers','amber',.008,(1236,1246,1254),(1022,1000,1003),'shin')]
    ha,co=hat(),coif(); parts=[cu,*pads,*legs,*boots,ha,co]; worn=[(p.P,p.F) for p in parts]+[BASE['trousers']]
    for q in pads+legs: q.thick(.005,True)
    for q in [cu]+boots[1::2]: q.thick(.005)
    ha.thick(.005,True); co.thick(.005,True)
    return dict(amber_plate=join(cu,*pads),amber_legs=join(*legs),amber_boots=join(*boots),amber_helm=join(ha,co)),worn
def glow(k): h=cv2.cvtColor(A.c[k],cv2.COLOR_BGR2HSV); return cv2.GaussianBlur(((h[...,1]>175)&(h[...,2]>120)&(h[...,0]>9)&(h[...,0]<24)&(YY>340)&(YY<612)&(A.skin[k]==0)).astype(np.float32),(0,0),1.3)*(k<2)
shine=lambda p,n,c:np.where(c[:,1]>c[:,0]*.62,.72,.34)
C=dict(sheet=A,size=1536,stuff='shell',rough=shine,deep=.0016)
PAINT=dict(amber_plate=dict(C,own=TOPA,glow=glow),amber_legs=dict(C,own=LEGA),amber_boots=dict(C,own=SHIN,inner=True),amber_helm=dict(C,size=1024,own=HAT))
if __name__=='__main__': run(__file__,build,PAINT)
