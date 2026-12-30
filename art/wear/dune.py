from plates import *
A=shoes(Sheet('dunewalker')); SHEETS['dune']=A
for k,q in ((0,[[[345,205],[575,205],[575,560],[345,560]],[[300,600],[620,600],[700,1170],[180,1170]],[[335,20],[378,20],[372,205],[335,205]],[[512,20],[560,20],[560,205],[520,205]]]),(1,[[[440,10],[590,10],[590,200],[452,200]],[[340,380],[440,440],[430,560],[340,560]]])): A.skin[k][region(*q)>0]=0
A.got={}
# His brow sits higher than the drawn one, so the goggles move up with it
for k,q in ((0,[[376,62],[392,40],[448,30],[504,40],[520,62],[518,88],[502,100],[480,96],[458,74],[438,74],[416,96],[394,100],[378,88]]),(1,[[376,24],[432,24],[440,60],[436,92],[420,104],[380,100]])):
    m=cv2.dilate(region(q),np.ones((7,7)))[...,None]>0; up=lambda a:np.roll(a,-10,0); A.c[k]=np.where(up(m),up(A.c[k]),A.c[k]).astype(A.c[k].dtype); A.m[k]=np.maximum(A.m[k],up(m)[...,0].astype(np.uint8)*255)
HS=[cv2.cvtColor(cv2.GaussianBlur(A.c[k],(0,0),1.5),cv2.COLOR_BGR2HSV).astype(int) for k in range(3)]
teal=lambda k:cv2.morphologyEx(((HS[k][...,0]>85)&(HS[k][...,0]<115)&(HS[k][...,1]>95)).astype(np.uint8)*(A.m[k]>127)*(YY<470)*(YY>150),cv2.MORPH_CLOSE,np.ones((9,9))).astype(np.uint8)
pale=lambda k:cv2.morphologyEx(((HS[k][...,2]>112)&(HS[k][...,1]<95)).astype(np.uint8)*(A.m[k]>127),cv2.MORPH_OPEN,np.ones((5,5))).astype(np.uint8)
TAIL=[region([[425,606],[300,606],[180,1170],[262,1170],[300,850],[330,765]],[[471,606],[596,606],[716,1170],[634,1170],[596,850],[566,765]]),region([[370,592],[552,592],[690,1010],[690,1190],[600,1190],[455,780]]),region([[330,586],[570,586],[735,1170],[640,1170],[480,730],[450,675],[420,730],[195,1175]])]
def TOPD(k): return A.cloth(k)*((YY<[556,548,548][k])&(YY>200)).astype(np.uint8)*(1-cv2.dilate(teal(k),np.ones((7,7))))|TAIL[k]*pale(k)
def LEGD(k): return A.cloth(k)*((YY>600)&(YY<1022)).astype(np.uint8)*(1-cv2.dilate(cv2.dilate(pale(k),np.ones((7,7)))*TAIL[k],np.ones((13,13))))*(1-region([[280,540],[640,540],[640,668],[280,668]]) if k==0 else 1)*(1-cv2.dilate(A.skin[k]//255,np.ones((13,13))))
BAND=region([[300,740],[600,740],[600,905],[300,905]])
def LEGS(k):
    j=1 if k==3 else k; m=LEGD(j)*(1-BAND if k==1 else 1)
    m=m*(1-cv2.dilate(TAIL[0],np.ones((9,9)))*(YY<790).astype(np.uint8) if k==0 else 1-cv2.dilate(pale(1)*(1-BAND),np.ones((9,9))) if j==1 else 1); m=m.astype(np.uint8); _,l,s,_=cv2.connectedComponentsWithStats(cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((7,7)))); return m*(np.r_[0,s[1:,4]>2500][l]).astype(np.uint8)
LEGS.sides=1
def BOOTD(k): return A.cloth(k)*(YY>[1030,1008,1006][k]).astype(np.uint8)*(1-region(*[[[[150,900],[262,900],[262,1200],[150,1200]],[[632,900],[760,900],[760,1200],[632,1200]]],[[[566,900],[720,900],[720,1230],[566,1230]]],[[[150,900],[258,900],[258,1200],[150,1200]],[[640,900],[760,900],[760,1200],[640,1200]]]][k]))
FA=Poly(0,[(445,40),(500,44),(516,82),(518,150),(534,212),(362,212),(378,150),(380,82),(396,44)])
def HOODD(k):
    q=region(*[[[[330,0],[570,0],[570,215],[330,215]],[[300,195],[600,195],[590,460],[480,460],[300,330]]],[[[350,0],[600,0],[600,430],[355,430]]],[[[330,0],[580,0],[590,270],[310,270]]]][k]); m=A.cloth(k)*q*((pale(k)*(YY<205).astype(np.uint8))|teal(k)|(region([[374,16],[522,16],[526,94],[374,94]]) if k==0 else region([[376,10],[442,10],[446,94],[376,94]]) if k==1 else 0*A.cloth(k))); return m.astype(np.uint8)
OWNS['white']=BOOTD
@memo
def slacks():
    le=shell((BP[:,1]<1.14)&(BP[:,1]>.02)&(arm<.3),.005,20); le.drape(seat); le.cut(lambda p:1.074-p[:,1]); le.fit(A,own=LEGD,where=lambda p:step(.93,.87,p[:,1])*step(.40,.46,p[:,1]),least=.004,reach=26,most=.022); le.cut(lambda p:p[:,1]-.075); le.tidy(200); le.edge(3); le.over((BP[:,1]<1.07)&(BP[:,1]>.09)&(arm<.3)); return le
le=slacks(); BASE['slacks']=(le.P.copy(),le.F.copy())
def tail(side,rows_=60,cols=44):
    # One half of the coat's skirt: from its front edge round his hip to the slit behind
    T=np.array([600,650,700,780,880,1000,1100,1160]); q=lambda v:np.array(v)/PXM
    xF,xO,xB=q([20,48,80,128,160,212,243,256]),q([158,172,180,194,218,248,260,264]),q([2,3,12,42,96,176,218,238]); zF,zB=q([100,98,90,36,-40,-106,-150,-172]),q([-116,-134,-146,-156,-174,-210,-216,-192])
    cy=np.linspace(600,1175,rows_); f=lambda a:cv2.GaussianBlur(np.interp(cy,T,a).reshape(-1,1),(1,15),2.5,borderType=cv2.BORDER_REPLICATE).ravel(); xF,xO,xB,zF,zB=map(f,(xF,xO,xB,zF,zB)); t=np.linspace(0,1,cols); P=[]
    for i,y in enumerate(cy):
        w=min(1,(y-600)/250); zO=zF[i]*.45+zB[i]*.55; a=np.array([[xF[i],zF[i]],[xO[i],zO],[xB[i],zB[i]]]); c=2*a[1]-.5*(a[0]+a[2]); b=a[1]+(c-a[1])*(.85-.35*w); u=t[:,None]; k=(1-u)**2*a[0]+2*u*(1-u)*b+u**2*a[2]
        wave=np.sin(t*23+1.)*.0055*w+np.sin(t*11+y*.004)*.006*w; n=unit(np.stack([np.gradient(k[:,1]),-np.gradient(k[:,0])],1)); k=k+n*wave[:,None]*-1; P.append(np.stack([k[:,0]*side,np.full(cols,Yc(y)),k[:,1]],1))
    # Outside his thighs all the way round
    P=np.array(P); c0=V(0,0,-.03); L=BASE['slacks'][0]; L=L[L[:,0]*side>-.02]; lift=np.zeros((rows_,cols))
    for i in range(rows_):
        q=L[np.abs(L[:,1]-P[i,0,1])<.014]
        if not len(q): continue
        an=np.arctan2(q[:,0]*side,q[:,2]+.03); r=np.hypot(q[:,0],q[:,2]+.03); a2=np.arctan2(P[i,:,0]*side,P[i,:,2]+.03); r2=np.hypot(P[i,:,0],P[i,:,2]+.03); far=np.array([r[np.abs(an-v)<.07].max(initial=0) for v in a2]); lift[i]=np.maximum(far+.011-r2,0)*(far>0)
    lift=cv2.GaussianBlur(cv2.dilate(lift,np.ones((5,5))),(0,0),2.2); d=P-c0; d[...,1]=0; P=(P+unit(d.reshape(-1,3)).reshape(P.shape)*lift[...,None]).reshape(-1,3); i,j=np.meshgrid(np.arange(rows_-1),np.arange(cols-1),indexing='ij'); a=(i*cols+j).ravel(); F=np.concatenate([np.stack([a,a+cols,a+cols+1],1),np.stack([a,a+cols+1,a+1],1)]); s=Piece(P,F); s.skin=None
    if (s.N[:,0]*side).mean()<0: s.F=s.F[:,::-1]
    for _ in range(1): p2,f2=split4(s.P,s.F); s=Piece(p2,f2); s.skin=None
    u=np.arctan2(s.P[:,0]*side,s.P[:,2]+.02); hem_=Yc(1118+52*np.sin(u*2.2-1.2))+.012*np.sin(u*31)+.018*np.abs(np.sin(u*13+.6)); s.cut(s.P[:,1]-hem_); s.over(BASE['slacks'][0][(BASE['slacks'][0][:,1]>.62)&(BASE['slacks'][0][:,0]*side>.02)],.007,6,.075); s.smooth(3); s.tidy(300); return s
def build():
    ve=vest(.0085,(262,214,212),lambda p:.196+0*p[:,1],20); body=(ve.P.copy(),ve.N)
    emboss(ve,0,[(322,283),(338,275),(424,375),(408,392)],.004); emboss(ve,0,[(404,388),(420,402),(338,508),(322,490)],.004); emboss(ve,2,[(316,228),(345,222),(577,478),(572,500)],.004)
    po=[stick(*body,0,at,h,t,.004,.45,14) for at,h,t in (((434,428),(.040,.078,.019),-.30),((490,462),(.040,.078,.026),-.30),((545,498),(.036,.066,.024),-.22))]; po+=[stick(q.P,q.N,0,at,h,t,.0,.6,8) for q,(at,h,t) in zip(po,(((440,398),(.041,.040,.005),-.30),((497,430),(.041,.040,.005),-.30),((550,470),(.037,.034,.005),-.22)))]
    ta=[tail(1),tail(-1)]
    emboss(le,0,[(288,762),(440,792),(420,888),(290,898)],.006,8.); knees=[]
    for g in (1,-1):
        d=dome(g,'slacks',.010,(330,978),(37,56),.020,5.,60); knees+=[d]+[stick(*(lambda q:(q.P,q.N))(Piece(*BASE['slacks'])),0,(380 if g<0 else 516,970),(.022,.028,.010),0,.002,.9,10)]
    bo=[]
    for g in (1,-1): bo+=[foot(g,A),greave(g,'slacks','dune',.010,(1300,1298,1296),(1032,1012,1010),'white',30,.035,20)]
    ho=ball(BP[(bone('Head','Neck')>.4)&(BP[:,1]>1.50)|((BP[:,1]>1.5)&(np.abs(BP[:,0])<.12)&(arm<.2))],V(0,1.70,-.045),.022); ho.fit(A,views=(0,1,2,3),reach=40,inside=14,most=.08,own=lambda k:cv2.morphologyEx((A.m[k]>127).astype(np.uint8)*(YY<212).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((9,9))),where=lambda p:step(1.56,1.62,p[:,1]),rounds=3); ho.smooth(8); ho.over((bone('Head')>.5)&(BP[:,1]>1.70),.007,4,.05)
    ho.cut(lambda p:np.where(p[:,2]>-.03,-FA(p),50.)); ho.cut(lambda p:(lambda uv:uv[:,0]-np.interp(uv[:,1],[0,16,34,46,100,160,208],[300,318,344,414,440,446,440]))(canon(p*np.where(p[:,:1]<0,-1,1)**np.array([1,0,0]),1)[0])); ho.cut(lambda p:p[:,1]-Yc(208)); ho.tidy(400); ho.edge(8)
    on=(BP[:,1]>1.34)&(BP[:,1]<1.66)&(np.abs(BP[:,0])<.22)&(bone('Head')<.6)&(arm<.75); sc=shell(on,.026,60); sc.drape(lambda p:p[:,1]>1.30,900); sc.over(ve.P,.013,4,reach=.05); sc.over(ho.P[ho.P[:,1]<1.66],.004,reach=.03) if False else None; an=lambda p:np.arctan2(p[:,0],p[:,2]+.055)
    sc.cut(lambda p:p[:,1]-Yc(np.interp(np.abs(an(p)),[0,.45,.9,1.35,1.9,2.6,3.15],[338,326,285,240,222,240,264]))); sc.cut(lambda p:Yc(np.interp(np.abs(an(p)),[0,.6,1.3,2.2,3.15],[206,196,178,162,154]))-p[:,1]); sc.tidy(300); sc.edge(6)
    # the hanging end, with its fringe
    P0,F0=body[0],ve.F; en=lay_over(P0,F0,(P0[:,2]>0)&(P0[:,0]>.02)&(P0[:,1]>1.22),.013,30,1); fr=Poly(0,[(494,285),(570,270),(566,428),(556,446),(536,446),(510,392),(498,388)]); en.cut(lambda p:np.minimum(fr(p),np.where(canon(p,0)[0][:,1]>392,4.2-np.abs((canon(p,0)[0][:,0]%11)-5.5)*1.5,9.)+0.)); en.tidy(12)
    gp=ball(BP[bone('Head')>.5],V(0,1.74,-.02),.020); GO=[(376,62),(392,40),(448,32),(504,40),(520,62),(518,88),(502,98),(480,94),(458,72),(448,68),(438,72),(416,94),(394,98),(378,88)]; GO=[(x,y-10) for x,y in GO]; go=Poly(0,GO); lens=Poly(0,[(x,y-10) for x,y in [(386,64),(398,48),(448,42),(498,48),(510,64),(508,82),(498,88),(484,84),(462,64),(448,58),(434,64),(412,84),(398,88),(388,82)]]); gp.P,gp.F=split4(gp.P,gp.F); gp.B=gp.P.copy(); gp.push(lambda p:np.where(p[:,2]>.0,.010*np.clip(go(p)/7,0,1)-.007*np.clip(lens(p)/4+.5,0,1),0)); gp.cut(lambda p:np.where(p[:,2]>-.01,go(p),-50.)); gp.tidy(60)
    parts=[ve,*po,*ta,le,*knees,*bo,ho,sc,en,gp]; worn=[(p.P,p.F) for p in parts]
    ve.thick(.004); le.thick(.003); ho.thick(.007,True); sc.thick(.008); en.thick(.004); gp.thick(.012)
    for t in ta: t.thick(.003,True)
    for q in bo[1::2]+knees[::2]: q.thick(.005)
    return dict(dune_vest=join(ve,*po,*ta),dune_legs=join(le,*knees),dune_boots=join(*bo),dune_hood=join(ho,sc,en,gp)),worn
def lens_(p,n,c): return np.where((c.max(1)<.05)&(p[:,1]>Yc(98))&(p[:,2]>.03),.18,.9)
def brow(p,n,c):
    # Above the goggles there is hood, not more goggles
    uv=canon(p,0)[0]; g=Poly(0,[(x,y-10) for x,y in [(370,64),(388,36),(448,27),(508,36),(526,64),(522,104),(374,104)]]); wool=c[(p[:,1]>Yc(110))&(p[:,2]<-.06)&(n[:,2]<-.3)]; wool=wool[wool.sum(1)>np.quantile(wool.sum(1),.4)].mean(0) if len(wool)>50 else np.array([.5,.46,.38]); l=c.sum(1)/wool.sum(); on=((p[:,1]>Yc(36))|((p[:,1]>Yc(98))&(p[:,2]>-.02)&(np.abs(p[:,0])>.095)))*(g(p)<-.5)*step(.75,.5,l); return c*(1-on[:,None])+wool*(.86+.10*cloud(p,.02,7,3)[:,None])*on[:,None]
C=dict(sheet=A,size=1536,stuff='cloth',rough=.9,deep=.0014)
soles=lambda p,n,c:np.where(p[:,1:2]<.016,np.array([.050,.036,.024])*(.8+.4*np.abs(np.sin(p[:,2:3]*150))),c)
PAINT=dict(dune_vest=dict(C,under=.7,size=2048,own=TOPD),dune_legs=dict(C,kin=(.28,.62),carry=.5,swatch=(0,492,752,580,896),own=LEGS,inner=True,rough=.86),dune_boots=dict(C,tint=soles,own=BOOTD,inner=True,rough=.84),dune_hood=dict(C,under=.34,own=HOODD,deep=.0022,rough=lens_,tint=brow))
if __name__=='__main__': run(__file__,build,PAINT)
