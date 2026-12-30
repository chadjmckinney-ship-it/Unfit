# Warps each view of each concept sheet onto his body: canonical canvases 900x1440, 1.4 x the pack camera's pixels
from fit import *
import sys
SC=1.4; CW,CH=900,1440; CX,CY=450,690
D=SHEETS_IN
def canon(P,k): uv,d=project(P,k); return uv*SC+[CX,CY],d
WIN=[(60,430),(540,770),(860,1240)]
def mask(im):
    col=np.median(np.concatenate([im[:12].reshape(-1,3),im[-12:].reshape(-1,3)]),0); lab=cv2.cvtColor((im/255).astype(np.float32),cv2.COLOR_BGR2LAB)
    c=cv2.cvtColor((col/255).astype(np.float32)[None,None],cv2.COLOR_BGR2LAB)[0,0]; m=(np.linalg.norm(lab-c,axis=2)>11).astype(np.uint8)*255
    m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((3,3))); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((7,7)))
    n,l,s,_=cv2.connectedComponentsWithStats(m); keep=np.zeros_like(m)
    for i in range(1,n):
        if s[i,4]>400: keep[l==i]=255
    return keep
def contour(m):
    cs,_=cv2.findContours(m,cv2.RETR_LIST,cv2.CHAIN_APPROX_NONE); return np.concatenate([c[:,0] for c in cs if len(c)>60]).astype(float)
def normals(m,p):
    f=cv2.GaussianBlur(m.astype(np.float32),(0,0),2.5); gx,gy=cv2.Sobel(f,cv2.CV_32F,1,0),cv2.Sobel(f,cv2.CV_32F,0,1); i=np.round(p).astype(int); g=np.stack([gx[i[:,1],i[:,0]],gy[i[:,1],i[:,0]]],1); return g/np.maximum(1e-6,np.linalg.norm(g,axis=1,keepdims=True))
def near(a,b,na,nb,limit):
    out=np.full(len(a),-1); 
    for s in range(0,len(a),400):
        d=((a[s:s+400,None]-b[None])**2).sum(2)+ (1-(na[s:s+400,None]*nb[None]).sum(2))*250; j=d.argmin(1); ok=((a[s:s+400]-b[j])**2).sum(1)<limit**2; ok&=(na[s:s+400]*nb[j]).sum(1)>.75; out[s:s+400]=np.where(ok,j,-1)
    return out
# smooth warp: affine + coarse gaussian bumps, ridge-fitted
def basis(p,c,r): return np.exp(-((p[:,None]-c[None])**2).sum(2)/(2*r*r))
_,_,_,T=raw('titan'); B,_,_,_=raw('titan')
def body(k):
    uv,_=canon(B,k); m=np.zeros((CH,CW),np.uint8)
    for a in np.round(uv[T]*16).astype(np.int32): cv2.fillConvexPoly(m,a,255,shift=4)
    return m
BM=[body(k) for k in range(3)]; BC=[contour(m)[::6] for m in BM]; BN=[normals(m,c) for m,c in zip(BM,BC)]
def register(im,k,skip=None):
    m=mask(im); w=np.zeros_like(m); w[:,WIN[k][0]:WIN[k][1]]=m[:,WIN[k][0]:WIN[k][1]]
    C=contour(w); C=C[(C[:,1]>4)&(C[:,1]<710)]; CNn=normals(w,C); C,CNn=C[::3],CNn[::3]
    if not skip is None:
        # Armoured: trust only bare skin, and start from how the plain sheet sat
        h=cv2.cvtColor(cv2.GaussianBlur(im.astype(np.uint8),(0,0),1.5),cv2.COLOR_BGR2HSV); sk=((h[...,0]<19)&(h[...,1]>70)&(h[...,1]<190)&(h[...,2]>95)).astype(np.uint8); sk=cv2.morphologyEx(sk,cv2.MORPH_OPEN,np.ones((5,5))); sk=cv2.dilate(sk,np.ones((5,5))); i=np.round(C).astype(int); t=sk[i[:,1],i[:,0]]>0; C,CNn=(C,CNn) if k==1 else (C[t],CNn[t])
    a,na=BC[k],BN[k]; keep=a[:,1]<1250; a,na=a[keep],na[keep]
    # start: canonical -> concept
    s=.683/SC; x0=[238,651,1049][k]; A=np.array([[s,0,x0-CX*s],[0,s,352-CY*s]]) if skip is None else skip.copy(); A0=A.copy(); firm=1. if skip is None else 60.
    gx,gy=np.meshgrid(np.arange(150,800,110),np.arange(20,1440,130)); G=np.stack([gx.ravel(),gy.ravel()],1).astype(float); W2=np.zeros((len(G),2)); r=120.
    if k==1 and skip is not None:
        best=None
        for dx in np.arange(-24,25,2.):
            for dy in (-4.,0.,4.):
                q=a@A[:,:2].T+A[:,2]+[dx,dy]; j=near(q,C,na,CNn,5); c=(j>=0).mean()
                if best is None or c>best[0]: best=(c,dx,dy)
        A[:,2]+=best[1:]; A0=A.copy()
    f=lambda p:p@A[:,:2].T+A[:,2]+basis(p,G,r)@W2
    for it in range(18):
        q=f(a); j=near(q,C,na,CNn,[14,14,12,10,9,8,7,6][min(7,it*2//3)]); ok=j>=0; X=a[ok]; Yt=C[j[ok]]
        # only move along the outline's own normal
        n=na[ok]; Yt=q[ok]+n*((Yt-q[ok])*n).sum(1)[:,None]
        res=np.linalg.norm(Yt-q[ok],axis=1); wt=1/(1+(res/2.)**2)
        if it<9:
            H=np.hstack([X,np.ones((len(X),1))]); M=H*wt[:,None]; Q=np.diag([2e3,2e3,1e-3]); L=np.diag([3e6,3e6,1e-3])*(firm>1); S=np.linalg.solve(M.T@H+Q+L,M.T@Yt+Q@A.T+L@A0.T); A=S.T
        else:
            K=basis(X,G,r); R=Yt-(X@A[:,:2].T+A[:,2]); M=K*wt[:,None]; W2=np.linalg.solve(M.T@K+np.eye(len(G))*6.,M.T@R)
    q=f(a); j=near(q,C,na,CNn,6); ok=j>=0; print('  view',k,'matched %.0f%%'%(100*ok.mean()),'off by %.2f px'%np.median(np.abs(((C[j[ok]]-q[ok])*na[ok]).sum(1))),'scale %.4f %.4f'%(A[0,0]*SC,A[1,1]*SC),'bend %.1f'%np.abs(W2).max())
    yy,xx=np.mgrid[0:CH+1:10,0:CW+1:10]; p=np.stack([xx.ravel(),yy.ravel()],1).astype(float); mp=f(p).reshape(CH//10+1,CW//10+1,2).astype(np.float32); gy,gx=np.mgrid[0:CH,0:CW].astype(np.float32); mp=cv2.remap(mp,gx/10,gy/10,cv2.INTER_LINEAR)
    return cv2.remap(im.astype(np.uint8),mp[...,0],mp[...,1],cv2.INTER_LANCZOS4,borderMode=cv2.BORDER_REPLICATE),cv2.remap(w,mp[...,0],mp[...,1],cv2.INTER_LINEAR),A
if __name__=='__main__':
    for n in sys.argv[1:]:
        print(n); im=cv2.imread(D+n+'.png'); row=[]; AA=[]
        for k in range(3):
            c,m,A=register(im,k,None if n=='Basic clothes' else np.load(W+'A.npy')[k]); AA.append(A); o=n.replace(' ','_').lower(); cv2.imwrite(W+f'c_{o}_{k}.png',c); cv2.imwrite(W+f'm_{o}_{k}.png',m)
            v=c.copy(); cs,_=cv2.findContours(BM[k],cv2.RETR_LIST,cv2.CHAIN_APPROX_NONE); cv2.drawContours(v,cs,-1,(0,255,255),1); row.append(v)
        cv2.imwrite(W+f'v_{o}.jpg',np.hstack(row))
        if n=='Basic clothes': np.save(W+'A.npy',np.array(AA))
