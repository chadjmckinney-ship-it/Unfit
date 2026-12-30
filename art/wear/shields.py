# Shields from their sheets: the front and the back of each drawing, laid over a shaped plate
from tailor import *
ART=SHEETS_IN
KIT=dict(amber_shield=('Amberguard Shield',.63,(35,30,325,510),(675,30,945,510)),canopy_buckler=('Canopy Buckler',.42,(996,98,1322,424),(1636,98,1944,424)),mirror_shield=('Mirror Shield',.585,(32,594,330,1032),(686,594,948,1032)),shell_guard=('Shell Guard',.62,(1016,586,1300,1050),(1646,586,1924,1050)))
SCALE=1280/980
def cutout(im,box,wide):
    x0,y0,x1,y1=box; m=np.zeros(im.shape[:2],np.uint8); cv2.grabCut(im,m,(x0,y0,x1-x0,y1-y0),np.zeros((1,65)),np.zeros((1,65)),6,cv2.GC_INIT_WITH_RECT); q=((m==1)|(m==3)).astype(np.uint8)
    # what stands out from the plain ground beside it belongs to it as well: rims and lashings
    lab=cv2.cvtColor(cv2.GaussianBlur(im,(0,0),1),cv2.COLOR_BGR2LAB).astype(np.float32); g=np.concatenate([lab[y0:y1,max(x0-14,0):max(x0-4,1)],lab[y0:y1,x1+4:x1+14]],1).mean(1); d=np.zeros(q.shape,np.uint8); d[y0:y1,x0:x1]=np.linalg.norm(lab[y0:y1,x0:x1]-g[:,None],axis=2)>11
    if wide: q=q|d
    q=cv2.morphologyEx(cv2.morphologyEx(q,cv2.MORPH_CLOSE,np.ones((13,13))),cv2.MORPH_OPEN,np.ones((9,9))); n,l,s,_=cv2.connectedComponentsWithStats(q); q=(l==1+s[1:,4].argmax()).astype(np.uint8); c,_=cv2.findContours(q,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); return cv2.fillPoly(np.zeros_like(q),c,1)
def polar(m,th):
    # Middle of an outline, and how far it reaches each way
    y,x=np.nonzero(m); c=np.array([(x.min()+x.max())/2,(y.min()+y.max())/2]); s=np.arange(0,900,.5); px=c[0]+np.cos(th)[:,None]*s; py=c[1]-np.sin(th)[:,None]*s; v=look(m.astype(np.float32),np.stack([px.ravel(),py.ravel()],1)).reshape(len(th),-1)>.5; r=s[v.shape[1]-1-np.argmax(v[:,::-1],1)]; r=np.concatenate([r[-3:],r,r[:3]]); r=np.convolve(r,np.ones(3)/3,'same')[3:-3]; return c,r-1.5
def make(id):
    title,tall,f_,b_=KIT[id]; im=cv2.imread(ART+title+'.png'); off=(980 if f_[0]>980 else 0,551 if f_[1]>551 else 0); bx=lambda q:tuple(int((v-off[i%2])*SCALE) for i,v in enumerate(q)); fm,bm=cutout(im,bx(f_),id=='shell_guard'),cutout(im,bx(b_),False); cv2.imwrite(W+f'sh_{id}.jpg',im*(fm|bm)[...,None])
    n,rn=220,46; th=np.linspace(0,2*np.pi,n,endpoint=False); cf,rf=polar(fm,th); cb,rb=polar(bm,np.pi-th); H=(rf*np.abs(np.sin(th))).max()*2; m_=tall/H; s=np.r_[0,np.linspace(.03,.90,rn-9),np.linspace(.915,1,8)]; X=(s[:,None]*rf*np.cos(th)*m_); Z=(s[:,None]*rf*np.sin(th)*m_); WW=np.abs(X).max(); R=np.hypot(X,Z); S_=np.repeat(s[:,None],n,1)
    pf=lambda x,z:np.stack([cf[0]+x/m_,cf[1]-z/m_],-1); u01=lambda x,z:((pf(x,z)[...,0]-cf[0])/(rf.max()*0+WW/m_),(pf(x,z)[...,1]-cf[1])/(H/2))
    if id=='amber_shield': Y=.012+.070*(1-(X/WW)**2)*(1-.35*(Z/(tall/2))**2)+.012*np.exp(-(X/.026)**2); t=.012; rough=lambda c:np.where(c[:,1]>c[:,0]*.62,.62,.36); stuff=0
    elif id=='canopy_buckler': Y=.016+.062*(1-S_**2)+.034*np.sqrt(np.maximum(0,1-(R/.062)**2))+.010*np.exp(-((R-.074)/.009)**2); t=.010; rough=lambda c:np.where(c[:,0]>c[:,1]*2,.42,.85)
    elif id=='mirror_shield': 
        a,b=u01(X,Z); pane=lambda a,b:np.clip(np.minimum.reduce([np.minimum.reduce([a+.735,.745-a])*9+.0,np.abs(a)*9-.45,(.735-b)*13,np.minimum(np.abs(b+.265),np.abs(b-.262))*13-.42,(1.02-np.hypot(a/.74,(b+.27)/.56)*1.)*9*(b<-.27)+9*(b>=-.27)]),0,1); Y=.030+.026*(1-(X/WW)**2)-.008*pane(a,b); t=.020; rough=None
    else: Y=.014+.066*(1-(np.abs(X)/WW)**1.15)*(1-.45*(Z/(tall/2))**2)*np.clip((1-S_)/.12,0,1)**.35+.016*np.sqrt(np.maximum(0,1-((S_-.945)/.055)**2)); t=.012; rough=lambda c:np.where(c[:,2]>c[:,0]*1.05,.46,.84)
    P=np.stack([X,Y,Z],-1); Q=P.copy(); Q[...,1]=np.minimum(Y,(Y*.55 if id!='mirror_shield' else Y))-t; i,j=np.meshgrid(np.arange(rn-1),np.arange(n),indexing='ij'); k=(j+1)%n; a,b,c,d=(i*n+j).ravel(),(i*n+k).ravel(),((i+1)*n+j).ravel(),((i+1)*n+k).ravel(); F1=np.concatenate([np.stack([a,c,d],1),np.stack([a,d,b],1)]); N0=rn*n; F2=F1[:,::-1]+N0; j=np.arange(n); k=(j+1)%n; o=(rn-1)*n; lip=2*N0
    p=P.reshape(-1,3); q=Q.reshape(-1,3); e=(p[o:]+q[o:])/2; e=e+unit(np.stack([np.cos(th),0*th,np.sin(th)],1))*.004; V_=np.concatenate([p,q,p[o:],e,e,q[o:]]); F3=np.concatenate([np.stack([lip+j,lip+n+j,lip+n+k],1),np.stack([lip+j,lip+n+k,lip+k],1),np.stack([lip+2*n+j,lip+3*n+j,lip+3*n+k],1),np.stack([lip+2*n+j,lip+3*n+k,lip+2*n+k],1)]); F_=np.concatenate([F1,F2,F3]); N=facing(V_,F_)
    if (N[:N0,1]).mean()<0: F_=F_[:,::-1]; N=-N
    # sheet: front on the left half, back on the right; straps take a patch of the back
    T=1024; half=lambda x,z,g:np.stack([(.25+.235*x/WW)+(.5 if g else 0),.5-.485*z/(tall/2)],-1); uf=half(X,Z,0).reshape(-1,2); ub=half(X,Z,1).reshape(-1,2); U=np.concatenate([uf,ub,uf[o:]*.985+.25*.015,uf[o:]*.975+.25*.025,ub[o:],ub[o:]])
    gx,gz=np.meshgrid((np.arange(T)/T-.25)/.235*WW,-(np.arange(2*T)/(2*T)-.5)/.485*tall/2); gx=gx[:,:T//2]; gz=gz[:,:T//2]; tt=np.arctan2(gz,gx)%(2*np.pi); rr=np.interp(tt,np.r_[th,2*np.pi],np.r_[rf,rf[0]])*m_; fr=np.minimum(np.hypot(gx,gz)/rr,.985); fx,fz=np.cos(tt)*rr*fr,np.sin(tt)*rr*fr; rbk=np.interp(tt,np.r_[th,2*np.pi],np.r_[rb,rb[0]]); tf=np.stack([cf[0]+fx/m_,cf[1]-fz/m_],-1); tb=np.stack([cb[0]-np.cos(tt)*rbk*fr,cb[1]-np.sin(tt)*rbk*fr],-1); big=cv2.bilateralFilter(im,5,14,2); C=np.zeros((2*T,T,4),np.float32); Rn=np.zeros_like(C); hs=[]
    for g,(uv,mk) in enumerate(((tf,fm),(tb,bm))):
        l_=flat_light(big,mk,.30,60); col=cv2.remap(l_[...,::-1].copy(),uv[...,0].astype(np.float32),uv[...,1].astype(np.float32),cv2.INTER_CUBIC); col=np.maximum(col,0); L=np.log(np.maximum(col@np.array([.2126,.7152,.0722],np.float32),3e-3)); h=cv2.GaussianBlur(L,(0,0),1.6)-cv2.GaussianBlur(L,(0,0),22); pt=np.stack([gx,gx*0+g,gz],-1).reshape(-1,3); fine=cloud(pt,.0045,3,3).reshape(gx.shape).astype(np.float32); hei=np.clip(h,-1.2,.9)*.0011+fine*.00010; col*=(1+.07*fine)[...,None]
        rg=(rough(col.reshape(-1,3)).reshape(gx.shape) if g==0 and rough else np.full(gx.shape,.8)); glow=np.zeros_like(rg)
        if id=='mirror_shield' and g==0: pn=pane(gx/WW,-gz/(tall/2)); rg=.72-.62*pn; hei=hei*(1-pn); glow=pn*0
        if id=='amber_shield' and g==0: hv=cv2.cvtColor(np.clip(col**(1/2.2)*255,0,255).astype(np.uint8),cv2.COLOR_RGB2HSV); glow=cv2.GaussianBlur(((hv[...,0]<24)&(hv[...,0]>8)&(hv[...,1]>165)&(hv[...,2]>95)).astype(np.float32),(0,0),2.5)
        px=2*WW/(.47*T); pz=tall/(.97*2*T); dx=np.gradient(hei,axis=1)/px; dz=-np.gradient(hei,axis=0)/pz; sl=slice(g*T//2,(g+1)*T//2); base=(P if g==0 else Q); 
        # the plate's own slope, read off its rings
        yy=base[...,1]; rad=np.clip(fr,0,1); ri=np.interp(rad,s,np.arange(rn)); ti=tt/(2*np.pi)*n; yp=np.concatenate([yy,yy[:,:3]],1).astype(np.float32); ys=cv2.remap(yp,ti.astype(np.float32),ri.astype(np.float32),cv2.INTER_LINEAR); ys=cv2.GaussianBlur(ys,(0,0),2.2); sx=np.gradient(ys,axis=1)/px; sz=-np.gradient(ys,axis=0)/pz; e_=1 if g==0 else -1; nn=np.stack([-(sx*e_+dx),np.ones_like(sx),-(sz*e_+dz)],-1); nn/=np.linalg.norm(nn,axis=-1,keepdims=True); nn[...,1]*=e_; 
        # The backs are always seen in his own shade
        col=col*(1.9 if g else 1.); gg=(col@np.array([.2126,.7152,.0722]))[...,None]; col=(gg+(col-gg)*.86)*1.08; sr=np.where(col<=.0031308,col*12.92,1.055*np.maximum(col,1e-6)**(1/2.4)-.055); C[:,sl,:3]=np.clip(sr,0,1); C[:,sl,3]=np.clip(rg,.06,1); Rn[:,sl,:3]=nn*.5+.5; Rn[:,sl,3]=glow
    # straps round the forearm
    inside=Q[...,1].mean(); parts=[]; at=len(V_); Vs=[V_];Ns=[N];Us=[U];Fs=[F_]
    for z in (-.075,.095):
        a=np.linspace(0,np.pi,15); w_=tube(np.stack([.074*np.cos(a),np.interp(np.abs(np.cos(a)),[0,1],[1,1])*(-.150*np.sin(a)**.8)+inside*(1-np.sin(a))+.004*0,np.full(15,z)],1),.0065,10,2.6,V(0,0,1)); Vs.append(w_.P); n_=w_.N; Ns.append(n_); r=np.stack([.75+(w_.P[:,0]/.074)*.02,np.full(len(n_),.5)+(w_.P[:,1])*.05],1); Us.append(r); Fs.append(w_.F+at); at+=len(w_.P)
    V_,N,U,F_=map(np.concatenate,(Vs,Ns,Us,Fs)); V_=V_+np.array([0,0,.115 if id!='canopy_buckler' else .06]); q8=lambda A:(np.clip(A,0,1)*255+.5).astype(np.uint8); cv2.imwrite(OUT+id+'_c.png',q8(C)[...,[2,1,0,3]]); cv2.imwrite(OUT+id+'_r.png',q8(Rn)[...,[2,1,0,3]])
    fl=lambda v:np.ascontiguousarray(v,'<f4').tobytes(); open(OUT+id+'.wear','wb').write(np.array([len(V_),F_.size],'<i4').tobytes()+fl(V_)+fl(N)+fl(U)+np.ascontiguousarray(F_[:,::-1],'<i4').tobytes()); print(id,len(F_),V_.min(0).round(3),V_.max(0).round(3))
if __name__=='__main__':
    for k in sys.argv[1:] or KIT: make(k)
