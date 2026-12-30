from tailor import *
Yc=lambda c:.925-(c-690)/PXM
S=Sheet('basic_clothes')

YY,XX=np.mgrid[0:CH,0:CW]
BELT=[region([[280,556],[620,556],[620,680],[280,680]]),region([[415,556],[610,556],[610,605],[415,605]]),region([[290,548],[620,548],[620,672],[290,672]])]
hsv=lambda k:cv2.cvtColor(cv2.GaussianBlur(S.c[k],(0,0),1.8),cv2.COLOR_BGR2HSV)
BAND=[(340,520,574,611),(415,600,566,602),(330,580,558,592)]
def leather(k): h=hsv(k); x0,x1,y0,y1=BAND[k]; band=S.cloth(k)*region([[x0,y0],[x1,y0],[x1,y1],[x0,y1]]); return band|cv2.morphologyEx(((h[...,1]>72)&(h[...,0]<24)).astype(np.uint8)*S.cloth(k)*BELT[k],cv2.MORPH_CLOSE,np.ones((9,9)))
def low(k): return S.cloth(k)*(YY>1246).astype(np.uint8)
def leg_(k): h=hsv(k); shoe=((h[...,1]>78)&(YY>1240)).astype(np.uint8); return S.cloth(k)*(YY>596).astype(np.uint8)*(1-cv2.dilate(leather(k),np.ones((5,5))))*(1-cv2.dilate(shoe,np.ones((5,5))))*(1-cv2.dilate(S.skin[k]//255,np.ones((15,15))))
# The orange stripe on his sleeve is only on his left, and only right from the side
orange=lambda c:(c[...,2]-c[...,0]>90)
S.erase(0,(600,320,680,390),orange); S.erase(2,(220,320,300,390),orange); S.erase(3,(520,300,680,360),orange)
arm=bone('Arm','Hand'); fore=bone('ForeArm','Hand'); leg=bone('Leg','Foot','Toe'); left=BP[:,0]>0
L=np.r_[0:len(BP)]
@memo
def shirt(off=.0035,even=10):
    s=shell((fore<.6)&(BP[:,1]>1.0)&(bone('Head')<.7)&(BP[:,1]<1.72),off,even)
    a=np.maximum.reduce([np.zeros(len(s.P))]); d=np.abs(s.P[:,0]); isarm=(s.P[:,1]<1.45)&(d>.185+.10*np.maximum(0,1.30-s.P[:,1])*0) & armish(s.P)
    s.cut(np.where(isarm,s.P[:,1]-(1.352+.21*(d-.2)),s.P[:,1]-1.055)); s.cut(lambda p:neck(p,(250,206,184))); s.tidy(); s.edge(4); s.clear(.0035); chesty(s); s.drape(chest); s.over((BP[:,1]>1.3)&(neck(BP,(250,206,184))>.004)&(fore<.5)); return s
def chesty(s):
    # Cloth lies straighter down his front than his chest does
    s.push(lambda p:(.012*np.exp(-(p[:,0]/.024)**2)*step(1.36,1.40,p[:,1])*step(1.54,1.47,p[:,1])+.016*np.exp(-((p[:,1]-1.35)/.040)**2)*step(.19,.13,np.abs(p[:,0])))*step(.0,.05,p[:,2]),V(0,0,1)[None]); return s
def shoes(sheet):
    # Every drawing stands a little differently: its boots are slid row by row onto his own feet
    boots=[foot(1,S),foot(-1,S)]
    for k in (0,2):
        X=np.tile(np.arange(CW,dtype=np.float32),(CH,1)); Y=np.tile(np.arange(CH,dtype=np.float32)[:,None],(1,CW)); mid=450
        for q in boots:
            uv,_=canon(q.P,k); m=np.zeros((CH,CW),np.uint8)
            for t in np.round(uv[q.F]).astype(np.int32): cv2.fillConvexPoly(m,t,1)
            h=slice(0,mid) if uv[:,0].mean()<mid else slice(mid,CW); art=(sheet.m[k]>127).astype(np.uint8)*0; art[:,h]=(sheet.m[k][:,h]>127); rows_=np.arange(1236,1384); A_=[];B_=[]
            for y in rows_:
                u=np.flatnonzero(art[y]); v=np.flatnonzero(m[y]); A_.append((u[0],u[-1]) if len(u)>20 else (np.nan,)*2); B_.append((v[0],v[-1]) if len(v)>20 else (np.nan,)*2)
            def full(q): q=np.array(q,float); return np.stack([cv2.GaussianBlur(np.interp(rows_,rows_[~np.isnan(c)],c[~np.isnan(c)]).reshape(-1,1),(1,31),5,borderType=cv2.BORDER_REPLICATE).ravel() for c in q.T],1)
            a,b=full(A_),full(B_); w=step(1240,1290,rows_.astype(float))[:,None]; x=np.arange(CW)[h][None]; src=a[:,:1]+(x-b[:,:1])*(a[:,1:]-a[:,:1])/(b[:,1:]-b[:,:1]); X[rows_[0]:rows_[-1]+1,h]=x*(1-w)+src*w; X[rows_[-1]+1:,h]=X[rows_[-1],h]
        for a in (sheet.c,sheet.m,sheet.skin): a[k]=cv2.remap(a[k],X.astype(np.float32),Y,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
    sheet.got={}; return sheet
def chest(p): return (p[:,1]>1.06)&(p[:,1]<1.50)&(np.abs(p[:,0])<.19)
def seat(p): return (p[:,1]>.74)&(p[:,1]<1.04)&(p[:,2]<.02)&~((np.abs(p[:,0])<.03)&(p[:,1]<.88))
def neck(p,at,zc=-.055):
    # How far under a collar line that sits at these canvas rows in front, at the sides and behind
    a=np.arctan2(p[:,0],p[:,2]-zc); c=np.cos(a); f,m,b=[Yc(v) for v in at]; y=m+np.where(c>0,(f-m)*c**2,(b-m)*c**2); return np.where((np.abs(p[:,0])<.17)&(p[:,1]>1.42),y-p[:,1],1.)
# is a point near his arm rather than his side: from the nearest body point
def armish(p):
    out=np.zeros(len(p),bool)
    for i in range(0,len(p),2000):
        q=p[i:i+2000]; out[i:i+2000]=arm[((q[:,None].astype(np.float32)-BP[None].astype(np.float32))**2).sum(2).argmin(1)]>.5
    return out
@memo
def trousers():
    s=shell((BP[:,1]<1.14)&(BP[:,1]>.03)&(arm<.3),.005,44); s.drape(seat); s.cut(lambda p:1.074-p[:,1]); s.fit(S,own=leg_,where=lambda p:step(.93,.87,p[:,1]),least=.004,reach=34,most=.035); s.cut(lambda p:p[:,1]-(.112+.02*step(-.02,.06,p[:,2]))); s.tidy(200); s.smooth(3); s.edge(4); s.over((BP[:,1]<1.08)&(BP[:,1]>.12)&(arm<.3)); return s
@memo
def foot(side,sheet,shaft=.17,off=.016,own=None,toe=.014):
    # A boot: his foot with room round it, on a flat sole
    w=(bone('Foot','Toe','LeftLeg','RightLeg')>.5)&(BP[:,1]<shaft+.05)&((BP[:,0]>0)==(side>0)); p=BP[w]+BN[w]*off; f=p[:,1]<.09; p=np.concatenate([p,p[f]+[0,toe,0],p[f]+[0,.012,0]]); low=p[:,1]<.045; q=p[low].copy(); q[:,1]=np.random.default_rng(0).uniform(-.03,.03,len(q)); p=np.concatenate([p,q])
    ys=np.r_[-.022,-.020,np.linspace(-.016,.006,7),np.linspace(.008,.10,32),np.arange(.106,shaft+.001,.007)]; R,C,D=rings(p,ys,0,n=96,slab=.007)
    for _ in range(3): R[2:]=np.vstack([R[2:3],(R[2:-2]+R[3:-1]+R[4:])/3,R[-1:]]); C[2:]=np.vstack([C[2:3],(C[2:-2]+C[3:-1]+C[4:])/3,C[-1:]])
    # welt and sole
    k=np.asarray(ys)<.007; R[k]+=.004; R[0]-=.012; R[1]-=.002; s=hoop(ys,R,C,D,'0'); s.skin=None; return s
shoes(S)
def belt(y0=1.036,y1=1.090,off=.0135,t=.004):
    # Skin that lies over trousers and shirt alike
    w=(arm<.3)&(BP[:,1]>.98)&(BP[:,1]<1.16); ys=np.array([y0-.001,y0,y0+.002,(y0+y1)/2,y1-.002,y1,y1+.001]); R,C,D=rings(BP[w],ys,off,n=140,slab=.03,centre=lambda y:V(0,-.03)); R[:]=R[3]*.5+R*.5; R[1:-1]+=t; R[0]-=t;R[-1]-=t
    s=hoop(ys,R,C,D); s.P[:,1]+=.024*(1-(s.P[:,2]+.03)/np.hypot(s.P[:,0],s.P[:,2]+.03))/2; th=lambda a:(R[3][int(round((a+np.pi)/(2*np.pi)*140))%140])
    def at(a,y,out): r=th(a)+out; return V(r*np.sin(a),y,-.03+r*np.cos(a)),np.array([[np.cos(a),0,-np.sin(a)],[0,1,0],[np.sin(a),0,np.cos(a)]])
    return s,at
def watch():
    # Round his left wrist
    w=bone('LeftForeArm','LeftHand')>.5; a=BP[(bone('LeftForeArm')>.9)].mean(0); h=BP[(bone('LeftHand')>.9)&(bone('LeftHandM','LeftHandI','LeftHandR','LeftHandP','LeftHandT')<.05)].mean(0); d=unit((h-a)[None])[0]
    x=unit(np.cross(d,V(0,0,1))[None])[0]; z=np.cross(x,d); Q=(BP[w]-h)@np.stack([x,d,z],1); return d,h,x,z,Q
def build():
    sh=shirt(); tr=trousers(); boots=[foot(1,S),foot(-1,S)]
    b,at=belt(); parts=[b]
    c,ax=at(0,1.063,.004)
    for q in ([V(-.045,0,0),(.0035,.034,.004)],[V(.026,0,0),(.0035,.034,.004)],[V(-.0095,.031,0),(.036,.0035,.004)],[V(-.0095,-.031,0),(.036,.0035,.004)],[V(.0,.003,.002),(.028,.0025,.0025)]): parts.append(block(c+q[0]@ax,q[1],ax,n=5))
    for g in (1,-1):
        c,_=at(g*.90,1.026,.022); ax=at(g*.74,1,0)[1]; parts.append(block(c,(.048,.076,.024),ax,.5,16)); c2=c+V(0,.038,0)+ax[2]*.0235; parts.append(block(c2,(.050,.040,.0045),ax,.8,10))
    be=join(*parts)
    d,h,x,z,Q=watch(); o=h-d*.052; l=Q[np.abs(Q[:,1]+.052)<.012]; ys=np.array([-.0125,-.012,-.010,0,.010,.012,.0125]); R,C,D=rings(np.stack([l[:,0],l[:,1]*0,l[:,2]],1),[0],.004,n=48,slab=1); R=np.repeat(R,7,0)+np.array([-.003,0,.0012,.0016,.0012,0,-.003])[:,None]; C=np.repeat(C,7,0); wa=hoop(ys,R,C,D); M=np.stack([x,d,z]); wa.P=wa.P@M+o; 
    # its face, on the outside of the wrist
    dirs=(D@np.array([x,z])); i=((dirs@unit(V(1,.05,.42)[None])[0])).argmax(); r=R[3][i]; ctr=o+C[3][0]*x+C[3][1]*z+dirs[i]*(r+.0035); zz=dirs[i]; ax=np.stack([np.cross(d,zz),d,zz]); wa=join(wa,block(ctr,(.0235,.0245,.0065),ax,.6,10))
    bo=join(*boots); out=dict(base_shirt=sh,base_trousers=tr,base_belt=be,base_boots=bo,base_watch=wa); worn=[(p.P,p.F) for p in out.values()]
    sh.thick(.0025); tr.thick(.004); return out,worn
C=dict(sheet=S,size=1024)
PAINT=dict(base_shirt=dict(C,size=1536,own=lambda k:S.cloth(k)*rows(0,[562,560,548][k]),stuff='cloth',rough=.88),base_trousers=dict(C,inner=True,size=1536,own=leg_,stuff='cloth',rough=.9,deep=.0016),
 base_belt=dict(C,own=leather,stuff='leather',rough=.68),base_boots=dict(C,inner=True,own=low,stuff='leather',rough=.72,deep=.0014),base_watch=dict(C,size=256,own=lambda k:S.cloth(k)*rows(624,680),stuff='none',rough=.4,tint=lambda p,n,c:c*.45))
if __name__=='__main__': run(__file__,build,PAINT)
