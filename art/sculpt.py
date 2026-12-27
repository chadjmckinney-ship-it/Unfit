# Shared sculpting tools. A body is a list of soft shapes, each tied to a bone, blended into one
# skin, coloured, shaded and skinned. Coordinates match the game: Y up, -Z forward, metres.
# Run a creature file with:  blender -b --python art/grimmaw.py
import bpy, numpy as np, json, openvdb
rng=np.random.default_rng(7)
def V(*a): return np.array(a,float)
def col(h):
    c=np.array([int(h[i:i+2],16)/255 for i in (0,2,4)])
    return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
class Shape:
    def __init__(s,kind,bone,tone,k,a,b=None,ra=0,rb=0,r=None,rot=0,cut=False):
        s.kind,s.bone,s.tone,s.k,s.cut=kind,bone,col(tone),k,cut
        s.a=np.array(a,float); s.b=None if b is None else np.array(b,float)
        s.ra,s.rb=ra,rb; s.r=None if r is None else np.array(r,float); s.rot=rot
        reach=(max(ra,rb) if kind=='cone' else s.r.max())+k+.03
        pts=[s.a] if s.b is None else [s.a,s.b]
        s.lo=np.min(pts,0)-reach; s.hi=np.max(pts,0)+reach
    def d(s,p):
        if s.kind=='cone':
            ba=s.b-s.a; t=np.clip(((p-s.a)@ba)/(ba@ba),0,1)
            return np.linalg.norm(p-s.a-t[...,None]*ba,axis=-1)-(s.ra+(s.rb-s.ra)*t)
        q=p-s.a
        if s.rot:
            c,n=np.cos(s.rot),np.sin(s.rot); q=np.stack([q[...,0],c*q[...,1]+n*q[...,2],-n*q[...,1]+c*q[...,2]],-1)
        if s.kind=='box':
            e=np.abs(q)-(s.r-s.ra); return np.linalg.norm(np.maximum(e,0),axis=-1)+np.minimum(e.max(-1),0)-s.ra
        k0=np.linalg.norm(q/s.r,axis=-1); k1=np.linalg.norm(q/s.r**2,axis=-1)+1e-9
        return k0*(k0-1)/k1
class Body:
    def __init__(s): s.shapes=[]
    def cone(s,bone,a,b,ra,rb,tone,k=.05,pair=False,cut=False):
        for m in ((1,-1) if pair else (1,)):
            f=V(m,1,1); s.shapes.append(Shape('cone',side(bone,m,pair),tone,k,V(*a)*f,V(*b)*f,ra,rb,cut=cut))
    def ball(s,bone,a,r,tone,k=.05,pair=False,cut=False,rot=0):
        for m in ((1,-1) if pair else (1,)):
            s.shapes.append(Shape('ball',side(bone,m,pair),tone,k,V(*a)*V(m,1,1),r=r,rot=rot,cut=cut))
    def block(s,bone,a,half,tone,edge=.006,k=.004,pair=False,cut=False,rot=0):
        for m in ((1,-1) if pair else (1,)):
            s.shapes.append(Shape('box',side(bone,m,pair),tone,k,V(*a)*V(m,1,1),ra=edge,r=half,rot=rot,cut=cut))
    def dist(s,p):
        d=np.full(p.shape[:-1],1.)
        for q in s.shapes: d=mix(d,q.d(p),q.k,q.cut)
        return d
    def top(s,z,x=0.):
        y=np.linspace(2.,.4,1601); d=s.dist(np.stack([np.full_like(y,x),y,np.full_like(y,z)],-1))
        return y[np.argmax(d<0)]
def side(bone,m,pair): return bone.replace('*','r' if m>0 else 'l') if pair else bone
def mix(d,e,k,cut):
    if cut:
        h=np.maximum(k-np.abs(d+e),0)/k; return np.maximum(d,-e)+h*h*k*.25
    h=np.maximum(k-np.abs(d-e),0)/k; return np.minimum(d,e)-h*h*k*.25
def skin(body,cell,faces,relief=None):
    lo=np.min([q.lo for q in body.shapes],0); hi=np.max([q.hi for q in body.shapes],0)
    n=np.ceil((hi-lo)/cell).astype(int); D=np.full(n,.2,np.float32)
    for q in body.shapes:
        i=np.maximum(((q.lo-lo)/cell).astype(int),0); j=np.minimum(((q.hi-lo)/cell).astype(int)+1,n)
        ax=[lo[c]+np.arange(i[c],j[c])*cell for c in range(3)]
        p=np.stack(np.meshgrid(*ax,indexing='ij'),-1); w=np.s_[i[0]:j[0],i[1]:j[1],i[2]:j[2]]
        if relief is not None and not q.cut: e=q.d(p)-relief(p)
        else: e=q.d(p)
        D[w]=mix(D[w],e,q.k,q.cut)
    g=openvdb.FloatGrid(.2); g.copyFromArray(D); g.transform=openvdb.createLinearTransform(cell)
    pts,tri,quad=g.convertToPolygons(0.,0.)
    me=bpy.data.meshes.new('m'); me.from_pydata((pts+lo).tolist(),[],[list(map(int,f)) for f in list(tri)+list(quad)])
    o=bpy.data.objects.new('m',me); bpy.context.collection.objects.link(o)
    m=o.modifiers.new('s','SMOOTH'); m.factor=.4; m.iterations=2
    total=sum(len(f.vertices)-2 for f in me.polygons)
    m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1.,faces/total)
    m=o.modifiers.new('t','TRIANGULATE')
    ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); e=ev.to_mesh()
    P=np.array([v.co[:] for v in e.vertices]); N=np.array([v.normal[:] for v in e.vertices]); F=np.array([p.vertices[:] for p in e.polygons])
    # Make sure faces wind outward
    f=F[len(F)//3]
    out=[body.dist(P+N*.01).mean()-body.dist(P-N*.01).mean()]
    if out[0]<0: N=-N; F=F[:,::-1]
    return P,N,F
def weights(body,P,names,soft=.05):
    best=np.full((len(P),len(names)),9.)
    for q in body.shapes:
        if not q.cut: i=names.index(q.bone); best[:,i]=np.minimum(best[:,i],q.d(P))
    w=np.exp(-(best-best.min(1,keepdims=True))/soft); return w
def tones(body,P,soft=.018):
    acc=np.zeros((len(P),3)); tot=np.zeros(len(P)); D=[q.d(P) for q in body.shapes if not q.cut]; m=np.min(D,0)
    for q,d in zip([q for q in body.shapes if not q.cut],D):
        w=np.exp(-(d-m)/soft); acc+=w[:,None]*q.tone; tot+=w
    return acc/tot[:,None]
def shade(bodies,P,N):
    s=np.zeros(len(P))
    for h in (.03,.08,.16): s+=np.clip(np.min([b.dist(P+N*h) for b in bodies],0)/h,0,1)
    return .42+.58*(s/3)
class Model:
    def __init__(s,names): s.names=names; s.P=[];s.N=[];s.C=[];s.A=[];s.E=[];s.W=[];s.F=[];s.n=0;s.T=[];s.S=[]
    def add(s,P,N,C,W,F,A=None,coat=0,strand=None):
        # T runs across and along a strand, for its grain. S is which part this is, -1 for strands
        s.T.append(np.zeros((len(P),2)) if strand is None else strand); s.S.append(np.full(len(P),-1 if strand is not None else sum(1 for q in s.S if q[0]>=0)))
        s.E.append(np.full(len(P),coat))
        s.A.append(np.full(len(P),.8) if A is None else A)
        s.P.append(P);s.N.append(N);s.C.append(np.clip(C,0,1));s.W.append(W);s.F.append(F+s.n);s.n+=len(P)
    def spike(s,bone,a,b,r,tone,tip=None,sides=6):
        a,b=V(*a),V(*b); s.tufts([a],[b-a],[r],[tone],[tip or tone],s.one(bone)[None],sides)
    def one(s,bone):
        w=np.zeros(len(s.names)); w[s.names.index(bone)]=1; return w
    def tufts(s,A,D,R,T,T2,W,sides=3,bend=None,up=None):
        P=[];N=[];C=[];X=[];F=[];Q=[]
        for i in range(len(A)):
            shift=np.array([i*.618%1,i*.414%1])*3; long=np.linalg.norm(D[i])
            d=D[i]; u=d/np.linalg.norm(d); x=np.cross(u,up[i] if up is not None else V(0,1,0) if abs(u[1])<.9 else V(1,0,0)); x/=np.linalg.norm(x); y=np.cross(u,x)
            at=len(P); mid=A[i]+d*.5+(0 if bend is None else bend[i])
            for ring,(c,r) in enumerate(((A[i],R[i]),(mid,R[i]*.72))):
                for j in range(sides):
                    t=2*np.pi*j/sides; o=np.cos(t)*x+np.sin(t)*y*(.45 if sides==3 else 1)
                    P.append(c+o*r); N.append(o/np.linalg.norm(o)); C.append(tone(T[i]) if ring==0 else (tone(T[i])+tone(T2[i]))/2); X.append(W[i]); Q.append(shift+(np.cos(t)*r,long*.5*ring))
            Q.append(shift+(0,long)); P.append(A[i]+d); N.append(u); C.append(tone(T2[i])); X.append(W[i])
            for j in range(sides):
                k=(j+1)%sides
                F+= [[at+j,at+sides+j,at+k],[at+k,at+sides+j,at+sides+k],[at+sides+j,at+2*sides,at+sides+k]]
        F=np.array(F); P=np.array(P); N=np.array(N)
        q=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',q,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]
        s.add(P,N,np.array(C),np.array(X),F,None,1,np.array(Q))
    def save(s,path,bones):
        P,N,C,W,F=(np.concatenate(x) for x in (s.P,s.N,s.C,s.W,s.F))
        o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); w/=w.sum(1,keepdims=True)
        json.dump({"bones":bones,"p":P.round(4).ravel().tolist(),"n":N.round(3).ravel().tolist(),"c":C.round(4).ravel().tolist(),"a":np.concatenate(s.A).round(3).tolist(),"e":np.concatenate(s.E).tolist(),"s":np.concatenate(s.S).tolist(),"t":np.concatenate(s.T).round(4).ravel().tolist(),"b":o.ravel().tolist(),"w":w.round(4).ravel().tolist(),"i":F[:,::-1].ravel().tolist()},open(path,'w'))
        print("MODEL",len(P),"verts",len(F),"tris",P.min(0).round(2),P.max(0).round(2))
def tone(t): return col(t) if isinstance(t,str) else t
