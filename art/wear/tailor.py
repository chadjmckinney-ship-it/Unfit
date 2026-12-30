"""Cuts clothes and armour from the player's own body and paints them from the concept sheets.
canon.py has already warped every sheet onto his body: c_<sheet>_<view>.png, 900x1440, views 0 front, 1 his left, 2 back.
Metres, in the pack screen's pose: x to his left, y up, z the way he faces."""
from fit import *
import json,os,re,sys,time
from concurrent.futures import ThreadPoolExecutor
SC=1.4; CW,CH=900,1440; CX,CY=450,690; PXM=SC*F/4
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../painted.py')).read()
pool=ThreadPoolExecutor(8)
cross2=lambda a,b:a[...,0]*b[...,1]-a[...,1]*b[...,0]
def together(jobs):
    # Paints several pieces at once
    with ThreadPoolExecutor(5) as p: list(p.map(lambda j:j(),jobs))
for a,b in [('def spread','unit=lambda'),('# ---- noise ----','class Lobe'),('def groups','def lay')]:
    t=src[src.index(a):src.index(b)]; t=re.sub(r'\n[^\n]*$','\n',t) if b=='class Lobe' and '# ----' in t.split('\n')[-2] else t; t=t.replace('np.abs(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])).sum()/2','np.abs(cross2(t[:,1]-t[:,0],t[:,2]-t[:,0])).sum()/2'); exec(t)
unit=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
V=lambda *p:np.array(p,float)
def canon(P,k):
    if k==3: P=P*[-1,1,1]; k=1
    uv,d=project(P,k); return uv*SC+[CX,CY],d
EYE=[V(0,.925,4),V(4,.925,0),V(0,.925,-4),V(-4,.925,0)]
# ---- his body, welded ----
_P,_N,_U,_T=raw('titan'); _j=json.load(open(W+'bones.json')); _b=np.array(_j['bones']).reshape(-1,4); _w=np.array(_j['weights']).reshape(-1,4)
_,_i,_r=np.unique(np.round(_P*1e5).astype(int),axis=0,return_index=True,return_inverse=True); _r=_r.reshape(-1)
BP=_P[_i]; BT=_r[_T]; BT=BT[(BT[:,0]!=BT[:,1])&(BT[:,1]!=BT[:,2])&(BT[:,0]!=BT[:,2])]
def facing(P,F):
    c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); return unit(np.stack([sum(np.bincount(F[:,k],c[:,a],len(P)) for k in range(3)) for a in range(3)],1))
BN=facing(BP,BT); _nn=np.zeros_like(BP); np.add.at(_nn,_r,_N)
if (BN*unit(_nn)).sum(1).mean()<0: BT=BT[:,::-1]; BN=-BN
WB=np.zeros((len(BP),len(_j['names'])))
for k in range(4): np.add.at(WB,(_r,_b[:,k]),_w[:,k])
WB/=WB.sum(1,keepdims=True); NAMES=_j['names']
def bone(*keys): return sum(WB[:,i] for i,n in enumerate(NAMES) if any(k in n for k in keys))
# ---- mesh helpers ----
def edges(F): e=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); return np.unique(e,axis=0)
class Net:
    def __init__(s,n,F): e=edges(F); s.a=np.r_[e[:,0],e[:,1]]; s.b=np.r_[e[:,1],e[:,0]]; s.n=n; s.d=np.maximum(np.bincount(s.a,minlength=n),1).astype(float)
    def sum(s,x): return np.stack([np.bincount(s.a,c[s.b],s.n) for c in x.reshape(s.n,-1).T],1).reshape(x.shape)
    def mean(s,x): return s.sum(x)/(s.d[:,None] if x.ndim>1 else s.d)
def rim(F):
    # Open edges, in the direction their triangle runs
    e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.sort(e,1); _,i,c=np.unique(k,axis=0,return_inverse=True,return_counts=True); return e[c[i.reshape(-1)]==1]
def compact(P,F,*more): k=np.unique(F); to=np.zeros(len(P),int); to[k]=np.arange(len(k)); return (P[k],to[F])+tuple(m[k] for m in more)
def split4(P,F,*more):
    e=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); u,i=np.unique(e,axis=0,return_inverse=True); i=i.reshape(-1); n=len(P); m=len(F); a,b,c=i[:m]+n,i[m:2*m]+n,i[2*m:]+n; mid=lambda x:np.concatenate([x,(x[u[:,0]]+x[u[:,1]])/2])
    G=np.concatenate([np.stack([F[:,0],a,c],1),np.stack([a,F[:,1],b],1),np.stack([c,b,F[:,2]],1),np.stack([a,b,c],1)]); return (mid(P),G)+tuple(mid(x) for x in more)
def clip(P,F,f,*more):
    # Keeps f>0, cutting triangles exactly along f=0
    f=np.where(np.abs(f)<1e-7,1e-7,f); e=edges(F); x=(f[e[:,0]]>0)!=(f[e[:,1]]>0); e=e[x]; t=(f[e[:,0]]/(f[e[:,0]]-f[e[:,1]])); n=len(P); mix=lambda a:np.concatenate([a,a[e[:,0]]+(a[e[:,1]]-a[e[:,0]])*(t[:,None] if a.ndim>1 else t)])
    key=e[:,0]*n+e[:,1]; o=np.argsort(key); key=key[o]
    def cutp(a,b): lo,hi=np.minimum(a,b),np.maximum(a,b); return n+o[np.searchsorted(key,lo*n+hi)]
    on=f[F]>0; c=on.sum(1); out=[F[c==3]]
    for want in (1,2):
        G=F[c==want]; w=on[c==want]; s=(w if want==1 else ~w).argmax(1); r=np.arange(len(G)); A,B,C=G[r,s],G[r,(s+1)%3],G[r,(s+2)%3]
        if not len(G): continue
        p,q=cutp(A,B),cutp(A,C)
        out+= [np.stack([A,p,q],1)] if want==1 else [np.stack([p,B,C],1),np.stack([p,C,q],1)]
    return compact(mix(P),np.concatenate(out),*[mix(m) for m in more])
class Poly:
    # A drawn outline on one view, in canvas pixels; reads how far inside it a point is
    def __init__(s,k,pts,soft=2):
        p=np.array(pts,float)
        for _ in range(soft): p=np.stack([p*.75+np.roll(p,-1,0)*.25,p*.25+np.roll(p,-1,0)*.75],1).reshape(-1,2)
        m=np.zeros((CH+400,CW+400),np.uint8); cv2.fillPoly(m,[np.round((p+200)*16).astype(np.int32)],255,shift=4); s.k=k; s.m=m; s.d=cv2.distanceTransform(m,cv2.DIST_L2,5)-cv2.distanceTransform(255-m,cv2.DIST_L2,5)
    def __call__(s,P,k=None):
        uv,_=canon(P,s.k if k is None else k); return look(s.d,uv+200)
def look(im,uv): return cv2.remap(im.astype(np.float32),uv[:,0].astype(np.float32).reshape(-1,1)[:,:].copy(),uv[:,1].astype(np.float32).reshape(-1,1).copy(),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE).reshape(len(uv),*im.shape[2:]) if len(uv)<32000 else np.concatenate([look(im,uv[i:i+30000]) for i in range(0,len(uv),30000)])
def seen(P,N,k): return (N*unit(EYE[k]-P)).sum(1)
class Sheet:
    def __init__(s,name,gaps=True):
        s.got={}; s.gaps=gaps
        s.name=name; s.c=[cv2.imread(W+f'c_{name}_{k}.png') for k in range(3)]; s.m=[cv2.imread(W+f'm_{name}_{k}.png',0) for k in range(3)]; s.skin=[]
        for i,c in enumerate(s.c):
            # The drawing's colour speckle goes, its lights and darks stay
            q=cv2.cvtColor(c,cv2.COLOR_BGR2LAB); q[...,1]=cv2.medianBlur(q[...,1],5); q[...,2]=cv2.medianBlur(q[...,2],5); c=s.c[i]=cv2.cvtColor(q,cv2.COLOR_LAB2BGR)
            h=cv2.cvtColor(cv2.GaussianBlur(c,(0,0),2),cv2.COLOR_BGR2HSV); k=((h[...,0]<17)&(h[...,1]>85)&(h[...,1]<185)&(h[...,2]>118)).astype(np.uint8); s.skin.append(cv2.morphologyEx(k,cv2.MORPH_OPEN,np.ones((5,5)))*255)
        # The boots in every view stand where his feet are: rows under the hem are stretched to meet the floor
        for k in range(3):
            y=np.nonzero(s.m[k][1250:]>127)[0].max()+1250; to=[1376,1394,1366][k]; g=np.arange(CH,dtype=np.float32); q=np.where(g<1240,g,1240+(g-1240)*(y-1240)/(to-1240)).astype(np.float32); mx,my=np.meshgrid(np.arange(CW,dtype=np.float32),q)
            for a in (s.c,s.m,s.skin): a[k]=cv2.remap(a[k],mx,my,cv2.INTER_LINEAR)
        s.c.append(s.c[1].copy())   # his right side, which nobody drew: the left one turned round
    def erase(s,k,box,test):
        # Paints something out of one view
        x0,y0,x1,y1=box; m=np.zeros((CH,CW),np.uint8); m[y0:y1,x0:x1]=test(s.c[k][y0:y1,x0:x1].astype(int)); s.c[k]=cv2.inpaint(s.c[k],cv2.dilate(m,np.ones((7,7))),5,cv2.INPAINT_TELEA)
    def cloth(s,k):
        if k in s.got: return s.got[k]
        # Plain background that shows between his legs or fingers is not cloth
        lab=cv2.cvtColor(cv2.GaussianBlur(s.c[k],(0,0),1.2),cv2.COLOR_BGR2LAB).astype(float); bg=np.median(lab[700:1100,20:120].reshape(-1,3),0); gap=(np.linalg.norm(lab-bg,axis=2)<7).astype(np.uint8); gap=cv2.dilate(cv2.morphologyEx(gap,cv2.MORPH_OPEN,np.ones((7,7))),np.ones((17,17))) if s.gaps else gap*0
        s.got[k]=((s.m[k]>127)&(cv2.dilate(s.skin[k],np.ones((3,3)))<127)&(gap==0)).astype(np.uint8); return s.got[k]
class Piece:
    def __init__(s,P,F): s.P,s.F=P,F; s.B=P.copy(); s.back=None
    @property
    def N(s): return facing(s.P,s.F)
    def net(s): return Net(len(s.P),s.F)
    def smooth(s,n=5,k=.5):
        g=s.net(); r=np.unique(rim(s.F))
        for i in range(n):
            for w in (k,-k*1.04): q=s.P+w*(g.mean(s.P)-s.P); q[r]=s.P[r]; s.P=q
        return s
    def fit(s,sheet,views=(0,1,2,3),reach=26,inside=10,least=-1,own=None,where=None,relax=1.,rounds=2,most=.05):
        for _ in range(rounds):
            N=s.N; u=np.zeros(len(s.P)); w=np.zeros(len(s.P))
            for k in views:
                m=(sheet.cloth(min(k,1) if k==3 else k) if own is None else own(1 if k==3 else k)).astype(np.float32); f=seen(s.P,N,k); e=.002; a,d=canon(s.P,k); b,_=canon(s.P+N*e,k); t=b-a; l=np.linalg.norm(t,axis=1); t/=l[:,None]+1e-9; ok=(np.abs(f)<.42)&(l>e*PXM*.6)
                i=np.flatnonzero(ok); steps=np.arange(-inside,reach+1); v=np.stack([look(m,a[i]+t[i]*q) for q in steps],1)>.5; out=np.argmax(~v,1); good=v[:,0]&(out>0); got=steps[np.maximum(out-1,0)]+.5; z=(1-np.abs(f[i])/.42)*good; u[i]+=z*got*d[i]/(SC*F); w[i]+=z
            if where is not None: w=w*where(s.P)
            u=u/np.maximum(w,1e-6); g=s.net(); x=np.where(w>.05,u,0.); lam=np.minimum(w,1.)*3.*relax+.004
            for i in range(160): x=(g.sum(x)+lam*np.where(w>.05,u,0.))/(g.d+lam)
            s.P=s.P+N*np.clip(x,-.02,most)[:,None]
            if least>=0: s.clear(least)
        return s
    def drape(s,on,n=900):
        # Cloth spans hollows instead of following them: it only ever moves out from where it lay
        P0,N0=s.P.copy(),s.N; g=s.net(); w=on(P0).astype(float); k=np.flatnonzero(cv2.dilate(w.reshape(-1,1).astype(np.float32),np.ones((1,1))).ravel()>0); d=np.zeros(len(P0))
        for _ in range(n): q=P0+N0*d[:,None]; d=np.maximum(0,d+.8*((g.mean(q)-q)*N0).sum(1))*w
        s.P=P0+N0*d[:,None]; return s
    def clear(s,least):
        # Never closer to his skin than this
        c=getattr(s,'skin',None)
        if c is not None: d=((s.P-c[0])*c[1]).sum(1); s.P=s.P+c[1]*np.maximum(0,least-d)[:,None]
        return s
    def cut(s,f):
        more=[s.B]+(list(s.skin) if getattr(s,'skin',None) is not None else []); got=clip(s.P,s.F,f(s.P) if callable(f) else f,*more); s.P,s.F,s.B=got[:3]
        if len(got)>3: s.skin=(got[3],unit(got[4]))
        return s
    def tidy(s,few=60):
        e=edges(s.F); g=groups(len(s.P),e[:,0],e[:,1]); q=g[s.F[:,0]]; F_=s.F[np.bincount(q)[q]>few]; more=[s.B]+(list(s.skin) if getattr(s,'skin',None) is not None else []); got=compact(s.P,F_,*more); s.P,s.F,s.B=got[:3]
        if len(got)>3: s.skin=got[3:]
        return s
    def push(s,d,N=None): s.P=s.P+(s.N if N is None else N)*(d(s.P) if callable(d) else np.broadcast_to(d,(len(s.P),)))[:,None]; return s
    def over(s,on,least=.002,times=3,reach=.018):
        # Lifts the cloth wherever some of his skin would show through it
        B=(BP[on] if on.dtype==bool else on).astype(np.float32)
        for _ in range(times):
            N=s.N; Q=s.P.astype(np.float32); need=np.zeros(len(Q))
            for i in range(0,len(B),1500):
                b=B[i:i+1500]; box=((Q>b.min(0)-.02)&(Q<b.max(0)+.02)).all(1); j=np.flatnonzero(box)
                if not len(j): continue
                q=Q[j]; d2=(b**2).sum(1)[:,None]+(q**2).sum(1)[None]-2*b@q.T; k=d2.argmin(1); near=d2[np.arange(len(b)),k]<reach**2; h=((b-q[k])*N[j[k]]).sum(1)+least; h=np.where(near,h,0); hit=np.flatnonzero(h>0)
                if len(hit):
                    lift=np.where(d2[hit]<.011**2,h[hit][:,None],0).max(0); np.maximum.at(need,j,lift)
            if need.max()<=1e-5: break
            s.P=s.P+N*np.maximum(need,s.net().mean(need)*.8)[:,None]
        return s
    def edge(s,n=3):
        # Evens out a cut edge
        for _ in range(n):
            r=rim(s.F); q=np.zeros_like(s.P); c=np.zeros(len(s.P)); 
            for a,b in ((0,1),(1,0)): np.add.at(q,r[:,a],s.P[r[:,b]]); np.add.at(c,r[:,a],1)
            i=np.flatnonzero(c>1); s.P[i]=s.P[i]*.5+q[i]/c[i][:,None]*.5
        return s
    def thick(s,t,full=False,lip=.0):
        # Turns the sheet into a solid with a rounded edge. Without full only a strip of lining is kept behind the edge
        N=s.N; r=rim(s.F); n=len(s.P); inner=s.P-N*t; ids=np.unique(r); out=np.zeros_like(s.P)
        for a,b,c in ((0,1,1),):
            d=s.P[r[:,1]]-s.P[r[:,0]]; o=np.cross(d,(N[r[:,0]]+N[r[:,1]])/2); np.add.at(out,r[:,0],o); np.add.at(out,r[:,1],o)
        o=unit(out[ids]); mid=s.P[ids]-N[ids]*t*.5+o*t*.35; to=np.zeros(n,int); to[ids]=np.arange(len(ids))+2*n
        if lip: s.P=s.P+N*(lip*np.isin(np.arange(n),ids))[:,None]
        P=np.concatenate([s.P,inner,mid]); a,b=r[:,0],r[:,1]; ma,mb=to[a],to[b]
        inside=s.F
        if not full:
            near=np.isin(np.arange(n),ids); g=s.net()
            for _ in range(3): near=near|(np.bincount(g.a,near[g.b],n)>0)
            inside=s.F[near[s.F].all(1)]
        G=[s.F,inside[:,::-1]+n,np.stack([b,a,ma],1),np.stack([b,ma,mb],1),np.stack([mb,ma,a+n],1),np.stack([mb,a+n,b+n],1)]
        s.B=np.concatenate([s.B,s.B,s.B[ids]]); s.skin=None; tag=np.concatenate([np.zeros(n),np.ones(n),np.zeros(len(ids))]); s.P,s.F,s.B,s.lining=compact(P,np.concatenate(G),s.B,tag); return s
def join(*ps):
    n=np.cumsum([0]+[len(p.P) for p in ps]); part=np.repeat(np.arange(len(ps)),[len(p.P) for p in ps]); q=Piece(np.concatenate([p.P for p in ps]),np.concatenate([p.F+a for p,a in zip(ps,n)])); q.lining=np.concatenate([getattr(p,'lining',np.zeros(len(p.P))) if getattr(p,'lining',None) is not None else np.zeros(len(p.P)) for p in ps]); q.part=part; return q
def lay_over(P0,F0,on,off=.004,even=12,fine=0):
    # The same as shell, over another garment instead of his skin
    F=F0[on[F0].all(1)]; P,F=compact(P0,F); 
    for _ in range(fine): P,F=split4(P,F)
    N=facing(P,F); g=Net(len(P),F); n=N.copy()
    for _ in range(10): n=unit(g.mean(n)+n)
    q=P+n*off
    for i in range(even): q=q+.6*(g.mean(q)-q); d=((q-P)*n).sum(1); q=q+n*np.maximum(0,off-d)[:,None]
    s=Piece(q,F); s.skin=(P,n); return s
def shell(on,off=.004,even=12,fine=1):
    # A sheet lying over part of his body. even: how much it bridges the hollows
    F=BT[(on[BT]).all(1)]; e=edges(F); g=groups(len(BP),e[:,0],e[:,1])[F[:,0]]; F=F[np.bincount(g)[g]>400]; P,F,N=compact(BP,F,BN)
    for _ in range(fine): P,F,N=split4(P,F,N)
    N=unit(N); g=Net(len(P),F); r=np.unique(rim(F)); q=P+N*off; n=N.copy()
    for _ in range(6): n=unit(g.mean(n)+n)
    for i in range(even): q=q+.6*(g.mean(q)-q); d=((q-P)*n).sum(1); q=q+n*np.maximum(0,off-d)[:,None]
    s=Piece(q,F); s.skin=(P,n); return s
def ball(points,c,off=0.,m=56,n=96,most=9.):
    # The tightest smooth bag round a cloud of points, seen from c: hoods and helmets
    v=np.linspace(-np.pi/2+.02,np.pi/2-.02,m); a=np.linspace(-np.pi,np.pi,n,endpoint=False); D=np.stack([np.cos(v)[:,None]*np.sin(a),np.sin(v)[:,None]+0*a,np.cos(v)[:,None]*np.cos(a)],-1).reshape(-1,3); q=points-c; h=np.full(len(D),-9.)
    for i in range(0,len(q),4000): h=np.maximum(h,(D@q[i:i+4000].T).max(1))
    r_=np.empty(len(D))
    for i in range(0,len(D),600): x=D[i:i+600]@D.T; r_[i:i+600]=np.where(x>.08,h[None]/np.maximum(x,.08),9).min(1)
    r_=np.minimum(r_+off,most); P=c+D*r_[:,None]; i=np.arange(m-1)[:,None]*n; j=np.arange(n); k=(j+1)%n; a_,b,c_,d=(i+j).ravel(),(i+k).ravel(),(i+n+j).ravel(),(i+n+k).ravel(); F_=np.concatenate([np.stack([a_,b,d],1),np.stack([a_,d,c_],1),np.stack([(m-1)*n+j,(m-1)*n+k,np.full(n,m*n)],1)]); s=Piece(np.concatenate([P,P[-n:].mean(0,keepdims=True)]),F_); s.skin=None; return s
def rings(points,ys,off=0.,n=72,slab=.012,centre=None,axis=None,snug=1.):
    # Hoops round a cloud of points, one per height, each as tight as a string pulled round them
    th=np.linspace(-np.pi,np.pi,n,endpoint=False); D=np.stack([np.sin(th),np.cos(th)],1); c=np.cos(th[:,None]-th[None]); R=[];C=[]
    for y in ys:
        p=points[np.abs(points[:,1]-y)<slab][:,[0,2]]
        if len(p)<6: p=points[np.argsort(np.abs(points[:,1]-y))[:40]][:,[0,2]]
        o=centre(y) if centre is not None else (p.min(0)+p.max(0))/2; h=((p-o)@D.T).max(0); R.append(np.where(c>.02,h[None]/np.maximum(c,.02),9).min(1)+off); C.append(o)
    return np.array(R),np.array(C),D
def hoop(ys,R,C,D,close=''):
    m,n=R.shape; P=np.zeros((m,n,3)); P[...,0]=C[:,None,0]+R*D[None,:,0]; P[...,2]=C[:,None,1]+R*D[None,:,1]; P[...,1]=np.asarray(ys)[:,None]; P=P.reshape(-1,3); i=np.arange(m-1)[:,None]*n; j=np.arange(n); k=(j+1)%n; a,b,c,d=(i+j).ravel(),(i+k).ravel(),(i+n+j).ravel(),(i+n+k).ravel(); up=ys[1]>ys[0]
    F=np.concatenate([np.stack([a,b,d],1),np.stack([a,d,c],1)]); 
    for end,row in (('0',0),('1',m-1)):
        if end in close: q=len(P); P=np.concatenate([P,P[row*n:row*n+n].mean(0,keepdims=True)]); t=np.stack([row*n+j,row*n+k,np.full(n,q)],1); F=np.concatenate([F,t if end=='1' else t[:,::-1]])
    s=Piece(P,F if up else F[:,::-1]); return s
def block(c,h,axes=np.eye(3),soft=.35,n=10):
    # A box with rounded edges: middle, half sizes and its own x,y,z
    t=np.linspace(-1,1,n); P=[];FF=[]
    for a in range(3):
        for g in (-1,1):
            u,v=np.meshgrid(t,t); q=np.zeros((n*n,3)); q[:,a]=g; q[:,(a+1)%3]=u.ravel(); q[:,(a+2)%3]=v.ravel(); i=(np.arange(n-1)[:,None]*n+np.arange(n-1)).ravel(); f=np.concatenate([np.stack([i,i+1,i+n+1],1),np.stack([i,i+n+1,i+n],1)]); FF.append((f if g>0 else f[:,::-1])+len(P)*n*n); P.append(q)
    P=np.concatenate(P); F_=np.concatenate(FF); _,i,r=np.unique(np.round(P*1e4).astype(int),axis=0,return_index=True,return_inverse=True); P=P[i]; F_=r.reshape(-1)[F_]; h=np.asarray(h,float); r=h.min()*soft*1.6; core=np.maximum(h-r,0); q=P*h; near=np.clip(q,-core,core); q=near+unit(q-near+1e-9*P)*r; s=Piece(q@np.asarray(axes)+np.asarray(c),F_); return s
def tube(path,r,n=10,flat=1.,up=None):
    # A strap or cord along a path. flat<1 squashes it against the surface that up points out of
    Q=np.array(path,float); D=unit(np.gradient(Q,axis=0)); u=np.broadcast_to(V(0,0,1) if up is None else up,Q.shape); x=unit(np.cross(D,u)); y=np.cross(x,D); a=np.linspace(0,2*np.pi,n,endpoint=False); r=np.broadcast_to(r,(len(Q),))[:,None,None]; sg=lambda v:np.sign(v)*np.abs(v)**.6
    P=(Q[:,None]+r*(x[:,None]*sg(np.cos(a))[None,:,None]+y[:,None]*(sg(np.sin(a))*flat)[None,:,None])).reshape(-1,3); m=len(Q); i=np.arange(m-1)[:,None]*n; j=np.arange(n); k=(j+1)%n; a_,b,c,d=(i+j).ravel(),(i+k).ravel(),(i+n+j).ravel(),(i+n+k).ravel(); F_=np.concatenate([np.stack([a_,b,d],1),np.stack([a_,d,c],1)]); e=len(P); P=np.concatenate([P,Q[:1],Q[-1:]]); F_=np.concatenate([F_,np.stack([k,j,np.full(n,e)],1),np.stack([(m-1)*n+j,(m-1)*n+k,np.full(n,e+1)],1)])
    s=Piece(P,F_)
    if ((s.N[:m*n]*(P[:m*n]-np.repeat(Q,n,0))).sum(1)).mean()<0: s.F=s.F[:,::-1]
    return s
# ---- lay flat, paint, save ----
AX=np.array([[0,0,1],[1,0,0],[0,0,-1],[-1,0,0],[0,1,0],[0,-1,0]],float)
def flatten(P,F_,N,seed=None):
    n=unit(N[F_].sum(1)); fn=np.cross(P[F_[:,1]]-P[F_[:,0]],P[F_[:,2]]-P[F_[:,0]]); area=np.linalg.norm(fn,axis=1); fn=unit(fn); lab=((n*.6+fn*.4)@AX.T*[1,1,1,1,.86,.86]).argmax(1)
    e=np.sort(np.concatenate([F_[:,[0,1]],F_[:,[1,2]],F_[:,[2,0]]]),1); face=np.tile(np.arange(len(F_)),3); k=np.lexsort((e[:,1],e[:,0])); same=(e[k][1:]==e[k][:-1]).all(1); a,b=face[k][:-1][same],face[k][1:][same]; fit_=fn@AX.T
    for _ in range(8):
        v=fit_*1.5; np.add.at(v,(a,lab[b]),1); np.add.at(v,(b,lab[a]),1); v[fit_<.12]-=9; lab=v.argmax(1)
    for _ in range(14):
        g=groups(len(F_),a,b,lab); size_=np.bincount(g,area)[g]; small=size_<.0022; speck=size_<.0004; v=np.zeros((g.max()+1,6)); np.add.at(v,(g[a],lab[b]),lab[a]!=lab[b]); np.add.at(v,(g[b],lab[a]),lab[a]!=lab[b]); w=v[g]; w=np.where((fit_>.03)|speck[:,None],w,0); lab=np.where(small&(w.sum(1)>0),w.argmax(1),lab)
    g=groups(len(F_),a,b,lab); pieces=[];at=[]
    X=np.array([[1,0,0],[0,0,-1],[-1,0,0],[0,0,1],[1,0,0],[1,0,0]],float); Y=np.array([[0,-1,0]]*4+[[0,0,1],[0,0,-1]],float)
    for c in range(g.max()+1):
        f=np.flatnonzero(g==c); q=P[F_[f]].reshape(-1,3); l=lab[f[0]]; pieces.append((np.stack([q@X[l],q@Y[l]],1),np.arange(len(q)).reshape(-1,3))); at.append(f)
    for p,_ in pieces:
        if np.ptp(p,0).min()<1e-4: p+=np.random.default_rng(1).uniform(-2e-4,2e-4,p.shape)
    for grid_ in ((420,640) if len(pieces)<900 else (300,420,640,900)):
        got,size=pack(pieces,1.,grid=grid_) or (None,0)
        if got is not None: break
    uv=np.zeros((len(F_),3,2))
    for f,u in zip(at,got): uv[f]=u.reshape(-1,3,2)
    lv=F_.ravel(); key=np.concatenate([lv[:,None],np.round(uv.reshape(-1,2)*2**15).astype(int)],1); _,i,r=np.unique(key,axis=0,return_index=True,return_inverse=True); return lv[i],uv.reshape(-1,2)[i],r.reshape(-1,3),size,len(pieces)
def cover(U,F_,n):
    who=np.full((n,n),-1,np.int32); ab=np.zeros((n,n,2),np.float32); far=np.full((n,n),9.,np.float32); X=(U*n-.5)[F_]; p,q,r=X[:,0],X[:,1],X[:,2]; lo=np.maximum(np.floor(X.min(1)).astype(int)-2,0); hi=np.minimum(np.ceil(X.max(1)).astype(int)+3,n); e,f=q-p,r-p; d=e[:,0]*f[:,1]-e[:,1]*f[:,0]; ad=np.abs(d); la,lb,lc=np.hypot(*f.T),np.hypot(*e.T),np.hypot(*(r-q).T); good=ad>1e-7
    span=(hi-lo).max(1); o=np.argsort(span)
    for grp in np.array_split(o,24):
        grp=grp[good[grp]]; s=span[grp].max(); gy,gx=np.mgrid[0:s,0:s]; gx,gy=gx.ravel(),gy.ravel()
        for z in np.array_split(grp,max(1,len(grp)*s*s//6000000)):
            x=lo[z,0][:,None]+gx; y=lo[z,1][:,None]+gy; w=(x<hi[z,0][:,None])&(y<hi[z,1][:,None]); t,c=np.nonzero(w); x,y=x[t,c],y[t,c]; i=z[t]; u=x-p[i,0]; v=y-p[i,1]; a=(u*f[i,1]-v*f[i,0])/d[i]; b=(v*e[i,0]-u*e[i,1])/d[i]; m=np.maximum(np.maximum(-a*ad[i]/la[i],-b*ad[i]/lb[i]),(a+b-1)*ad[i]/lc[i]); ok=m<2.3; x,y,i,a,b,m=x[ok],y[ok],i[ok],a[ok],b[ok],np.maximum(m[ok],0); k=y*n+x; s_=np.lexsort((m,k)); k=k[s_]; first=np.r_[True,k[1:]!=k[:-1]]; s_=s_[first]; k=k[first]; b4=far.ravel()[k]; w=m[s_]<b4; k=k[w]; s_=s_[w]; far.ravel()[k]=m[s_]; who.ravel()[k]=i[s_]; ab.reshape(-1,2)[k]=np.stack([a[s_],b[s_]],1)
    return who,ab
class Depth:
    # What each view can see: nearest depth of everything he is wearing, his arms and hands included
    def __init__(s,things,q=2):
        s.q=q; s.z=[]
        for k in range(3):
            z=np.full((CH//q,CW//q),99.,np.float32)
            for P,F_ in things:
                uv,d=canon(P,k); t=P[F_]; big=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)**.5*PXM/q; order=np.ceil(np.clip(big*1.5,1,40)).astype(int)
                for m in np.unique(order):
                    f=F_[order==m]; i,j=np.array([(i,j) for i in range(m+1) for j in range(m+1-i)]).T/m; a=uv[f]; dd=d[f]; x=a[:,0,None]+(a[:,1]-a[:,0])[:,None]*i[:,None]+(a[:,2]-a[:,0])[:,None]*j[:,None]; dz=dd[:,0,None]+(dd[:,1]-dd[:,0])[:,None]*i+(dd[:,2]-dd[:,0])[:,None]*j; x=np.round(x/q).astype(int).reshape(-1,2); ok=(x[:,0]>=0)&(x[:,1]>=0)&(x[:,0]<CW//q)&(x[:,1]<CH//q); np.minimum.at(z,(x[ok,1],x[ok,0]),dz.reshape(-1)[ok].astype(np.float32))
            s.z.append(z)
    def open(s,P,k,slack=.02):
        uv,d=canon(P,k); z=s.z[1 if k==3 else k]; i=np.clip(np.round(uv/s.q).astype(int),0,[CW//s.q-1,CH//s.q-1]); return d<z[i[:,1],i[:,0]]+slack
def flat_light(im,mask,k=.55,wide=45):
    # Takes most of the painted light and shade out again, leaving the colour of the stuff itself
    x=(im/255.).astype(np.float32)**2.2; l=x@np.array([.0722,.7152,.2126],np.float32); m=mask.astype(np.float32); b=cv2.GaussianBlur(l*m,(0,0),wide)/np.maximum(cv2.GaussianBlur(m,(0,0),wide),1e-3); mean=(l*m).sum()/max(m.sum(),1); return x*(np.clip(mean/np.maximum(b,1e-3),.4,2.6)**k)[...,None]
def step(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def paint(name,piece,sheet,scene,size=1024,own=None,stuff='cloth',deep=.0009,gain=1.,light=.55,rough=.85,views=(0,1,2,3),flip=True,glow=None,sharp=5.,metal=None,tint=None,carry=.85,swatch=None,patches=(),front_first=1.,inner=False,under=.42,kin=(.06,.94),dull=.74,lift=1.12):
    """own(k): what of the sheet belongs to this piece, as a 0/1 canvas. deep: metres of relief the drawing's lights and darks stand for."""
    t0=time.time(); P,F_=piece.P,piece.F; N=piece.N; lin=getattr(piece,'lining',None); idx,U,T,scale,charts=flatten(P,F_,N); who,ab=cover(U,T,size); y,x=np.nonzero(who>=0); t=T[who[y,x]]; a,b=ab[y,x].T[...,None]; c=1-a-b; PP,NN=P[idx],N[idx]; mix=lambda A:A[t[:,0]]*c+A[t[:,1]]*a+A[t[:,2]]*b; p=mix(PP); n=unit(mix(NN)); li=mix(lin[idx][:,None])[:,0] if lin is not None else np.zeros(len(p)); part=getattr(piece,'part',np.zeros(len(P),int))[idx][t[:,0]]
    col=np.zeros((len(p),3),np.float32); hei=np.zeros(len(p),np.float32); glo=np.zeros(len(p),np.float32); ws=np.zeros(len(p),np.float32); keep=[]
    for k in views:
        j=1 if k==3 else k; m=(sheet.cloth(j) if own is None else own(k if getattr(own,'sides',0) else j)).astype(np.uint8); im=flat_light(sheet.c[k],m,light); e=cv2.distanceTransform(m,cv2.DIST_L2,5)
        # colour from the piece only: what lies outside it takes the nearest colour inside
        core=(e>3.2).astype(np.float32); bl=im*core[...,None]; w_=core.copy(); fill=im.copy()
        for s_ in (3,9,30): g=cv2.GaussianBlur(bl,(0,0),s_)/np.maximum(cv2.GaussianBlur(w_,(0,0),s_),1e-4)[...,None]; fill=np.where((core>0)[...,None],im,g) if s_==3 else np.where(((core>0)|(cv2.GaussianBlur(core,(0,0),3)>.01))[...,None],fill,g)
        l=np.log(np.maximum(fill@np.array([.0722,.7152,.2126],np.float32),2e-3)); h=(cv2.GaussianBlur(l,(0,0),.8)-cv2.GaussianBlur(l,(0,0),9)); uv,_=canon(p,k); f=seen(p,n,k); near=look(np.maximum(e-1.2,0).astype(np.float32),uv); w=step(.10,.55,f)**1.*np.maximum(f,0)**sharp*np.minimum(near/3.,1.)*scene.open(p,k)*(li<.5); w=w*(front_first if k in (0,2) else 1.); w=w.astype(np.float32)
        col+=w[:,None]*look(fill[...,::-1],uv); hei+=w*np.clip(look(h,uv),-1.2,.9); ws+=w
        keep.append((k,fill.astype(np.float32),h,e))
        if glow is not None: glo+=w*look(glow(j).astype(np.float32),uv)
    ok=ws>(.012 if inner else 2e-4); col[ok]/=ws[ok][:,None]; hei[ok]/=ws[ok]; glo[ok]/=ws[ok]
    if inner:
        # Sides that face each other were never drawn: they get the outer side's drawing, turned round
        i=np.flatnonzero(~ok); m=(sheet.cloth(1) if own is None else own(1)).astype(np.uint8); im=flat_light(sheet.c[1],m,light); e=cv2.distanceTransform(m,cv2.DIST_L2,5); uv,_=canon(p[i]*[1,1,1],1); f=np.abs(n[i,0]); w=step(.25,.6,f)*np.minimum(look(np.maximum(e-3,0).astype(np.float32),uv)/3,1); g=np.flatnonzero(w>.3); l=np.log(np.maximum(im@np.array([.0722,.7152,.2126],np.float32),2e-3)); h=cv2.GaussianBlur(l,(0,0),.8)-cv2.GaussianBlur(l,(0,0),9); col[i[g]]=look(im[...,::-1].copy(),uv[g]); hei[i[g]]=np.clip(look(h,uv[g]),-1.2,.9); ok[i[g]]=True
    # What a view only grazes still takes its colour from there: it is seen stretched only from the side
    i=np.flatnonzero(~ok&(li<.5)); cs=np.zeros((len(i),3),np.float32); hs=np.zeros(len(i),np.float32); wt=np.zeros(len(i),np.float32)
    for k,im,h,e in keep:
        f=seen(p[i],n[i],k); uv,_=canon(p[i],k); w=(np.clip(f,0,1)*(f>.015)*np.minimum(look(np.maximum(e-1.2,0).astype(np.float32),uv)/3,1)*scene.open(p[i],k,.03)).astype(np.float32); cs+=w[:,None]*look(im[...,::-1].copy(),uv); hs+=w*np.clip(look(h,uv),-1.2,.9); wt+=w
    g=wt>(.012 if swatch is None else .30); col[i[g]]=cs[g]/wt[g][:,None]; hei[i[g]]=.4*hs[g]/wt[g]; ok[i[g]]=True
    def cloth(r,swatch):
        # A clean patch of the drawing, turned over and over: its colours, how bright it is, and its relief
        k0,x0,y0,x1,y1=swatch; im,h=[(q[1],q[2]) for q in keep if q[0]==k0][0]; b=np.stack([cv2.GaussianBlur(im[y0:y1,x0:x1,c],(0,0),16,borderType=cv2.BORDER_REFLECT) for c in range(3)],-1); cut=im[y0:y1,x0:x1]/b*b.mean((0,1)); fold=lambda v,n_:np.clip(n_-1-np.abs(v%(2*n_-2)-(n_-1)),0,n_-1); side=np.abs(n[r,0])>np.abs(n[r,2]); uv=np.where(side[:,None],canon(p[r],1)[0],canon(p[r],0)[0]); up=np.abs(n[r,1])>.75; uv[up,1]=690+p[r][up,2]*PXM; uv=uv+np.stack([cloud(p[r],.16,41,2),cloud(p[r],.16,42,2)],1)*7; uv=np.stack([fold(uv[:,0],x1-x0),fold(uv[:,1],y1-y0)],1); return look(cut[...,::-1].copy(),uv),b.mean((0,1)).sum(),look(h[y0:y1,x0:x1],uv)*.8
    lost=np.flatnonzero(~ok)
    if len(lost):
        rs=np.random.default_rng(3); u_=np.flatnonzero(ok); lu=col[u_].sum(1); a_,b_=np.quantile(lu,[max(kin[0],.15),min(kin[1],.85)]) if stuff in ('cloth','leather') else (-1,99); u_=u_[(lu>=a_)&(lu<=b_)]; s_=rs.choice(u_,min(3000,len(u_)),replace=False); Q=np.concatenate([p[s_],n[s_]*.03],1).astype(np.float32)
        def near_(i):
            q=np.concatenate([p[i],n[i]*.03],1).astype(np.float32); d=((q**2).sum(1)[:,None]+(Q**2).sum(1)[None]-2*q@Q.T); w=1/(np.maximum(d,1e-5)**2); w/=w.sum(1,keepdims=True); return w@col[s_]
        smear=np.concatenate(list(pool.map(near_,np.array_split(lost,max(1,len(lost)//4000))))); col[lost]=smear
        # Outside, the drawing carries on past where it was seen, mirrored at the nearest place that was
        m_=np.flatnonzero(li[lost]<.5); o_=np.flatnonzero(ok&(li<.5)); l0,l1=np.quantile(col[o_].sum(1),list(kin)) if len(o_) else (0,1); o_=o_[(col[o_].sum(1)>=l0)&(col[o_].sum(1)<=l1)]
        if len(m_) and len(o_)>50:
            o_=o_[rs.permutation(len(o_))[:260000]]; tree=cv2.flann_Index(p[o_].astype(np.float32),dict(algorithm=1,trees=2)); q=p[lost[m_]].astype(np.float32); find=lambda v:tree.knnSearch(v.astype(np.float32),1,params=dict(checks=24))[0][:,0]; b_=p[o_[find(q)]].astype(np.float32); g_=o_[find(2*b_-q)]; new=col[g_]; keep_=np.full((len(m_),1),carry); col[lost[m_]]=new*keep_+smear[m_]*(1-keep_); hei[lost[m_]]=hei[g_]*.8*keep_[:,0]
        if swatch is not None and len(m_):
            # Or he is given a length of the same cloth
            r=lost[m_]; new,tone,hh=cloth(r,swatch); col[r]=new*(np.clip(smear[m_].sum(1)/tone,.5,1.4)**.5)[:,None]; hei[r]=hh
    for which,sw in patches:
        much=which(p,n,part,li).astype(np.float32); r=np.flatnonzero(much>.01)
        if len(r): new,_,hh=cloth(r,sw); m1=much[r]; col[r]=col[r]*(1-m1[:,None])+new*m1[:,None]; hei[r]=hei[r]*(1-m1)+hh*m1; li[r]=0
    n0=lambda s,sd,o=3:cloud(p,s,sd,o)
    if stuff=='cloth': d=n0(.0032,2,2); micro=d*.00016+n0(.03,4)*.0004; col*=(1+.05*d+.05*n0(.05,5))[:,None]
    elif stuff=='leather': d=cells(p,.0062,3)[1]; micro=np.minimum(d,.25)*.0005+n0(.02,4)*.0003; col*=(.96+.13*np.minimum(d,.3)+.06*n0(.03,5))[:,None]
    elif stuff=='wool': d=n0(.006,2,3); micro=d*.0008; col*=(1+.22*d)[:,None]
    elif stuff=='shell': d=n0(.005,2,3); micro=d*.0002; col*=(1+.10*d+.08*n0(.04,5))[:,None]
    elif stuff=='tile': d=n0(.004,2,2); micro=d*.00006+n0(.05,8)*.0005; col*=(1+.05*d+.07*n0(.05,5))[:,None]
    else: d=n0(.004,2,3); micro=d*.0002; col*=(1+.10*d)[:,None]
    col*=gain; col=np.where(li[:,None]>.5,col*under,col)
    if tint is not None: col=tint(p,n,col)
    g_=(col@np.array([.2126,.7152,.0722],np.float32))[:,None]; col=(g_+(col-g_)*np.interp(g_,[.05,.35],[dull,dull*1.45]))*lift*np.interp(g_,[.02,.12,.45],[1.24,1.10,.69])
    H=hei*deep*(li<.5)+micro
    # relief to a tilt of the surface, in the figure's own axes
    grid=np.full((size+2,size+2),np.nan,np.float32); grid[y+1,x+1]=H; pos=np.full((size+2,size+2,3),np.nan,np.float32); pos[y+1,x+1]=p; own_=np.full((size+2,size+2),-9); 
    def slope(G,dy,dx,h0):
        u=G[y+1+dy,x+1+dx]-h0; v=h0-G[y+1-dy,x+1-dx]; both=(u+v)/2; return np.nan_to_num(np.where(np.isnan(both),np.where(np.isnan(u),v,u),both))
    hu,hv=slope(grid,0,1,H),slope(grid,1,0,H); du,dv=slope(pos,0,1,p.astype(np.float32)),slope(pos,1,0,p.astype(np.float32)); A=(du*du).sum(1);B=(du*dv).sum(1);D=(dv*dv).sum(1); det=A*D-B*B; k=1/np.maximum(det,1e-3*A*D+1e-18); g=du*((D*hu-B*hv)*k)[:,None]+dv*((A*hv-B*hu)*k)[:,None]; st=np.linalg.norm(g,axis=1,keepdims=True); g*=np.minimum(1,1.1/(st+1e-9)); nn=unit(n-(g-n*(g*n).sum(1)[:,None]))
    r=np.clip((rough(p,n,col) if callable(rough) else rough)+hei*-.05,.05,1.)*np.ones(len(p)); C=np.zeros((size,size,4),np.float32); R=np.zeros((size,size,4),np.float32); on=np.zeros((size,size),np.float32); srgb=lambda q:np.where(q<=.0031308,q*12.92,1.055*np.maximum(q,1e-6)**(1/2.4)-.055); C[y,x]=np.concatenate([srgb(np.clip(col,0,1)),r[:,None]],1); R[y,x]=np.concatenate([nn*.5+.5,glo[:,None]],1); on[y,x]=1
    A_=np.concatenate([C,R],-1); w=on.copy(); stack=[(A_*w[...,None],w)]
    while len(stack[-1][1])%2==0: q,w=stack[-1]; m=len(w)//2; q=q.reshape(m,2,m,2,-1).sum((1,3)); w=w.reshape(m,2,m,2).sum((1,3)); kk=np.maximum(w,1); stack.append((q/kk[...,None],np.minimum(w,1.)))
    q=stack[-1][0]; q=np.where(stack[-1][1][...,None]>0,q,q.reshape(-1,8).mean(0))
    for bb,w in stack[-2::-1]: q=np.repeat(np.repeat(q,2,0),2,1); q=np.where(w[...,None]>0,bb/np.maximum(w,1e-6)[...,None],q)
    q=(np.clip(q,0,1)*255+.5).astype(np.uint8); cv2.imwrite(OUT+name+'_c.png',q[...,[2,1,0,3]]); cv2.imwrite(OUT+name+'_r.png',q[...,[6,5,4,7]])
    fl=lambda v:np.ascontiguousarray(v,'<f4').tobytes(); open(OUT+name+'.wear','wb').write(np.array([len(PP),T.size],'<i4').tobytes()+fl(PP)+fl(NN)+fl(U)+np.ascontiguousarray(T[:,::-1],'<i4').tobytes())
    print('%-14s %6d points %6d triangles %3d charts, %4.1f px/cm, %2.0f%% unseen, %.0f s'%(name,len(PP),len(T),charts,scale*size/100,100*len(lost)/len(p),time.time()-t0),flush=True)
BASE={}
def memo(f):
    # Keeps what a cutting step made until its own code or this file changes
    import hashlib,inspect,pickle
    def g(*a,**k):
        h=hashlib.md5((inspect.getsource(f)+open(__file__).read()+repr([x if isinstance(x,(int,float,str,tuple)) else getattr(x,'name','') for x in a])+repr(k)+repr([float(BASE[x][0].sum()) for x in a if isinstance(x,str) and x in BASE])).encode()).hexdigest()[:16]; p=W+'memo/'+f.__name__+h
        if os.path.exists(p): return pickle.load(open(p,'rb'))
        v=f(*a,**k); os.makedirs(W+'memo',exist_ok=True); pickle.dump(v,open(p,'wb')); return v
    return g
def land(P,N,k,pts,out=0.):
    # The points of a surface that lie under these canvas points in a view, with the way it faces there
    uv,d=canon(P,k); f=seen(P,N,k); a=[];b=[]
    for q in pts: e=np.hypot(*(uv-np.array(q)).T); i=np.argmin(e*.0015+d*.6+(f<.05)*3+(e>14)*e*.02); a.append(P[i]+N[i]*out); b.append(N[i])
    return np.array(a),np.array(b)
def stick(P,N,k,at,half,turn=0.,out=0.,soft=.35,n=10):
    # A block set on a surface, square to it, turned in the picture
    a,b=land(P,N,k,[at]); z=b[0]; r_=[V(1,0,0),V(0,0,-1),V(-1,0,0)][k]; x=unit((r_-z*(r_@z))[None])[0]; y=np.cross(z,x); c,s_=np.cos(turn),np.sin(turn); x,y=x*c+y*s_,y*c-x*s_; return block(a[0]+z*(out+half[2]*.6),half,np.stack([x,y,z]),soft,n)
def emboss(s,k,pts,h,soft=5.):
    f=Poly(k,pts); s.push(lambda p:h*np.clip(f(p)/soft+.5,0,1)*step(.05,.3,seen(p,s.N,k))); return s
OUT=W+'out/'; os.makedirs(OUT,exist_ok=True)
def run(script,build,PAINT):
    # Builds every piece, then paints each in a process of its own. Arguments narrow it to some of them
    import pickle,subprocess
    kit=W+os.path.basename(script)[:-3]+'.pkl'
    if '--paint' in sys.argv:
        n=sys.argv[-1]; pieces,z=pickle.load(open(kit,'rb')); scene=Depth([]); scene.z=z[n] if isinstance(z,dict) else z; q=pieces[n]; a=dict(PAINT[n]); sheet=a.pop('sheet'); paint(n,q,sheet,scene,**a); return
    t=time.time(); pieces,worn=build(); scene={n:Depth([(BP,BT)]+w).z for n,w in worn.items()} if isinstance(worn,dict) else Depth([(BP,BT)]+worn).z; pickle.dump((pieces,scene),open(kit,'wb')); print('cut in %.0f s'%(time.time()-t),{n:len(p.F) for n,p in pieces.items()},flush=True); names=[n for n in sys.argv[1:] if n in PAINT] if len(sys.argv)>1 else list(PAINT)
    jobs=[subprocess.Popen([sys.executable,script,'--paint',n]) for n in names if n in pieces]
    if any([j.wait() for j in jobs]): sys.exit(1)
def rows(a,b):
    m=np.zeros((CH,CW),np.uint8); m[int(max(a,0)):int(b)]=1; return m
def region(*q):
    m=np.zeros((CH,CW),np.uint8)
    for p in q: cv2.fillPoly(m,[np.array(p)],1)
    return m
