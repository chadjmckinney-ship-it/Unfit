# For animals that wear a skin of their own instead of a repeating texture. Works on top of sculpt.py:
# sculpts a body on a fine grid, thins it, lays it out flat, then paints colour and relief straight onto
# the layout from rules that know where on the animal each spot is.
# Everything lands in one folder: <name>.bin (the model) and <name>_c.png, <name>_r.png (its skin).
# art/bake_painted.gd turns those into models/<name>.res.
import bpy, sys, os, json, time, zlib, struct
from sculpt import *
from concurrent.futures import ThreadPoolExecutor
from mathutils.bvhtree import BVHTree
OUT=sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "."
clock=time.time()
def say(*a): print("MODEL %5.1fs"%(time.time()-clock),*a,flush=True)
pool=ThreadPoolExecutor(20)
def spread(f,*arrays,n=60000):
    # Runs f over long arrays in pieces, all cores at once
    if len(arrays[0])<=n: return f(*arrays)
    got=list(pool.map(lambda i:f(*[a[i:i+n] for a in arrays]),range(0,len(arrays[0]),n)))
    return tuple(np.concatenate(x) for x in zip(*got)) if isinstance(got[0],tuple) else np.concatenate(got)
def step(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def over(a,b,t): return a+(b-a)*t[:,None]
unit=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)

# ---- noise ----
_box=np.random.default_rng(5).uniform(-1,1,(64,64,64)).astype(np.float32)
def noise(p,size=1.,seed=0):
    def f(q):
        q=q/size+seed*17.31; i=np.floor(q).astype(int); t=q-i; t=t*t*(3-2*t); out=0
        for x in (0,1):
            for y in (0,1):
                for z in (0,1): out=out+_box[(i[:,0]+x)&63,(i[:,1]+y)&63,(i[:,2]+z)&63]*(t[:,0] if x else 1-t[:,0])*(t[:,1] if y else 1-t[:,1])*(t[:,2] if z else 1-t[:,2])
        return out
    return spread(f,np.asarray(p,float))
def cloud(p,size,seed=0,octaves=4,fall=.5):
    out=0;a=1.;s=0
    for k in range(octaves): out=out+a*noise(p,size/2**k,seed+k); s+=a; a*=fall
    return out/s*1.6
_jig=np.random.default_rng(8).uniform(.08,.92,(32,32,32,4)).astype(np.float32)
def cells(p,size,seed=0):
    # Distance to the nearest cell's middle, to the border between cells (0 in the crack), and a number for each cell
    def f(q):
        q=q/size+seed*11.7; i=np.floor(q).astype(int); t=(q-i).astype(np.float32); a=np.full(len(q),9.,np.float32); b=a.copy(); who=a.copy()
        for x in (-1,0,1):
            for y in (-1,0,1):
                for z in (-1,0,1):
                    j=_jig[(i[:,0]+x)&31,(i[:,1]+y)&31,(i[:,2]+z)&31]; d=np.sqrt((j[:,0]+x-t[:,0])**2+(j[:,1]+y-t[:,1])**2+(j[:,2]+z-t[:,2])**2)
                    near=d<a; b=np.where(near,a,np.minimum(b,d)); who=np.where(near,j[:,3],who); a=np.where(near,d,a)
        return a,b-a,who
    return spread(f,np.asarray(p,float))

# ---- more shapes ----
class Lobe:
    # A muscle: an egg lying along a line, flattened if asked. face is the way its flat side looks
    def __init__(s,bone,a,b,r,flat,tone,k,face,cut=False):
        s.bone,s.tone,s.k,s.cut=bone,col(tone),k,cut; a,b=V(*a),V(*b); s.a=(a+b)/2; half=np.linalg.norm(b-a)/2
        y=(b-a)/(2*half); z=V(*face); z=z-y*(z@y); z/=np.linalg.norm(z); s.m=np.stack([np.cross(y,z),y,z]); s.r=V(r,half,r*flat)
        reach=np.abs(s.m.T)@s.r+k+.03; s.lo=s.a-reach; s.hi=s.a+reach
    def d(s,p):
        q=(p-s.a)@s.m.T; k0=np.linalg.norm(q/s.r,axis=-1); return k0*(k0-1)/(np.linalg.norm(q/s.r**2,axis=-1)+1e-9)
class Horn:
    # A tapering curve through a, b, c
    def __init__(s,bone,a,b,c,r0,r1,tone,k,n=9):
        s.bone,s.tone,s.k,s.cut=bone,col(tone),k,False; t=np.linspace(0,1,n+1)[:,None]; a,b,c=V(*a),V(*b),V(*c); s.q=a*(1-t)**2+b*2*t*(1-t)+c*t*t
        s.w=r0+(r1-r0)*t[:,0]**.85; s.lo=s.q.min(0)-r0-k-.03; s.hi=s.q.max(0)+r0+k+.03
    def d(s,p):
        best=np.full(p.shape[:-1],9.)
        for a,b,ra,rb in zip(s.q,s.q[1:],s.w,s.w[1:]):
            ba=b-a; t=np.clip(((p-a)@ba)/(ba@ba),0,1); best=np.minimum(best,np.linalg.norm(p-a-t[...,None]*ba,axis=-1)-(ra+(rb-ra)*t))
        return best
class Made:
    # Any shape given as a function of position, with a box it fits in
    def __init__(s,bone,f,lo,hi,tone,k,cut=False): s.bone,s.d,s.tone,s.k,s.cut,s.lo,s.hi=bone,f,col(tone),k,cut,V(*lo),V(*hi)
def lobe(B,bone,a,b,r,flat,tone,k=.05,face=(1,0,0),pair=False,cut=False):
    for m in ((1,-1) if pair else (1,)): f=V(m,1,1); B.shapes.append(Lobe(side(bone,m,pair),V(*a)*f,V(*b)*f,r,flat,tone,k,V(*face)*f,cut))
def horn(B,bone,a,b,c,r0,r1,tone,k=.03,pair=False):
    for m in ((1,-1) if pair else (1,)): f=V(m,1,1); B.shapes.append(Horn(side(bone,m,pair),V(*a)*f,V(*b)*f,V(*c)*f,r0,r1,tone,k))

# ---- sculpt ----
class Part:
    # One sculpted solid: the fine grid it came from, the thinned mesh, and how to paint it
    wide=.9          # how broadly it feels for slope: more than 1 smooths away the grid on glossy parts
    even=False       # flatten with least stretch however big the part is: slower
    denser={}        # pieces that get more of the sheet than the rest of the part: {number from split: times finer}
    def __init__(s,body,cell,faces,relief=None,paint=None,split=None,dense=1.,smooth=2):
        s.body,s.cell,s.paint,s.split,s.dense=body,cell,paint,split,dense
        lo=np.min([q.lo for q in body.shapes],0); hi=np.max([q.hi for q in body.shapes],0); n=np.ceil((hi-lo)/cell).astype(int); D=np.full(n,.2,np.float32)
        for q in body.shapes:
            i=np.maximum(((q.lo-lo)/cell).astype(int),0); j=np.minimum(((q.hi-lo)/cell).astype(int)+1,n)
            if (j<=i).any(): continue
            ax=[lo[c]+np.arange(i[c],j[c])*cell for c in range(3)]
            def piece(x0):
                x1=min(x0+12,j[0]-i[0]); p=np.stack(np.meshgrid(ax[0][x0:x1],ax[1],ax[2],indexing='ij'),-1); w=np.s_[i[0]+x0:i[0]+x1,i[1]:j[1],i[2]:j[2]]; D[w]=mix(D[w],q.d(p),q.k,q.cut)
            list(pool.map(piece,range(0,j[0]-i[0],12)))
        if relief is not None:
            at=np.argwhere(np.abs(D)<.035); D[tuple(at.T)]-=spread(relief,at*cell+lo).astype(np.float32)
        s.D,s.lo=D,lo
        g=openvdb.FloatGrid(.2); g.copyFromArray(D); g.transform=openvdb.createLinearTransform(cell); pts,tri,quad=g.convertToPolygons(0.,0.)
        me=bpy.data.meshes.new('m'); me.from_pydata((pts+lo).tolist(),[],[list(map(int,f)) for f in list(tri)+list(quad)]); o=bpy.data.objects.new('m',me); bpy.context.collection.objects.link(o)
        if smooth: m=o.modifiers.new('s','SMOOTH'); m.factor=.4; m.iterations=smooth
        total=sum(len(f.vertices)-2 for f in me.polygons); m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1.,faces/total); o.modifiers.new('t','TRIANGULATE')
        e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); s.P=np.array([v.co[:] for v in e.vertices]); s.F=np.array([p.vertices[:] for p in e.polygons]); bpy.data.objects.remove(o)
        s.N=s.lean(s.P); c=np.cross(s.P[s.F[:,1]]-s.P[s.F[:,0]],s.P[s.F[:,2]]-s.P[s.F[:,0]])
        if np.einsum('ij,ij->i',c,s.N[s.F].sum(1)).sum()<0: s.F=s.F[:,::-1]
        say("sculpted",total,"->",len(s.F))
    def prune(s,others,deep=.007,few=40):
        # Leave out what is buried inside another part for good, and scraps of fewer than few faces left over
        hid=np.zeros(len(s.P),bool)
        for q in others: hid|=q.read(s.P)*(np.all((s.P>q.lo)&(s.P<q.lo+q.cell*np.array(q.D.shape)),axis=1))<-deep
        F=s.F[~hid[s.F].all(1)]; e=np.concatenate([F[:,[0,1]],F[:,[1,2]]]); g=groups(len(s.P),e[:,0],e[:,1])[F[:,0]]; F=F[np.bincount(g)[g]>few]; keep=np.unique(F); to=np.zeros(len(s.P),int); to[keep]=np.arange(len(keep)); s.P,s.N,s.F=s.P[keep],s.N[keep],to[F]; return s
    def read(s,p):
        q=(p-s.lo)/s.cell; q=np.clip(q,0,np.array(s.D.shape)-1.001); i=q.astype(int); t=q-i; out=0
        for x in (0,1):
            for y in (0,1):
                for z in (0,1): out=out+s.D[i[:,0]+x,i[:,1]+y,i[:,2]+z]*(t[:,0] if x else 1-t[:,0])*(t[:,1] if y else 1-t[:,1])*(t[:,2] if z else 1-t[:,2])
        return out
    def lean(s,p):
        # Which way the fine sculpt faces here
        h=s.cell*s.wide; return unit(spread(lambda q:np.stack([s.read(q+e)-s.read(q-e) for e in np.eye(3)*h],-1),p))
    def out(s,x,y,z,to=1): return s.read(np.stack([x,y,z],-1))

# ---- lay flat ----
def groups(n,a,b,alike=None):
    # Which connected piece each of n things belongs to, given pairs that touch
    if alike is not None: w=alike[a]==alike[b]; a,b=a[w],b[w]
    g=np.arange(n)
    while True:
        h=g.copy(); np.minimum.at(h,a,g[b]); np.minimum.at(h,b,g[a]); h=h[h]
        if (h==g).all(): return np.unique(g,return_inverse=True)[1]
        g=h
def pack(pieces,tall,grid=340):
    # Fits flattened pieces, as [points, faces], into a sheet 1 wide and tall high: biggest first, each turned
    # whichever way lets it sit highest. Returns their new points, and the scale that made everything fit
    H,W=int(grid*tall),grid; bary=np.array([(i/9,j/9) for i in range(10) for j in range(10-i)]); shapes=[]; total=0
    for p,f in pieces:
        c=np.cov((p-p.mean(0)).T); e=np.linalg.eigh(c)[1]; q=(p-p.mean(0))@e; t=q[f]; total+=np.abs(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])).sum()/2; dots=(t[:,None,0]+(t[:,1]-t[:,0])[:,None]*bary[None,:,:1]+(t[:,2]-t[:,0])[:,None]*bary[None,:,1:]).reshape(-1,2); shapes.append((q,dots))
    order=np.argsort([-np.ptp(d,0).prod() for _,d in shapes]); size=np.sqrt(tall*.80/total)
    def attempt(size):
        full=np.zeros((H,W),bool); out=[None]*len(shapes)
        for i in order:
            q,dots=shapes[i]; F=np.fft.rfft2(full); best=None
            for turn in range(4 if np.ptp(dots,0).max()*size*grid>12 else 1):
                R=np.array([[1,0],[0,1]]) if turn==0 else np.linalg.matrix_power(np.array([[0,-1],[1,0]]),turn); d=dots@R*size*grid; lo=d.min(0); c=(d-lo).astype(np.int32); w,h=c.max(0)+3
                if w>W or h>H: continue
                m=np.zeros((h,w),bool); m[c[:,1]+1,c[:,0]+1]=True; m[:,1:-1]|=m[:,:-2]|m[:,2:]; m[:,0]=m[:,1]; m[:,-1]=m[:,-2]; m[1:-1]|=m[:-2]|m[2:]; m[0]=m[1]; m[-1]=m[-2]
                hit=np.fft.irfft2(F*np.conj(np.fft.rfft2(m,(H,W))),(H,W))[:H-h+1,:W-w+1]>.5; free=np.flatnonzero(~hit)
                if len(free):
                    y,x=divmod(free[0],W-w+1)
                    if best is None or (y+h*.6,x)<best[0]: best=((y+h*.6,x),y,x,m,R,lo)
            if best is None: return None
            _,y,x,m,R,lo=best; full[y:y+m.shape[0],x:x+m.shape[1]]|=m; out[i]=(q@R*size*grid-lo+np.array([x+1,y+1]))/grid
        return out
    tries=[size*.98**k for k in range(64)]
    for k in range(0,64,8):
        got=list(pool.map(attempt,tries[k:k+8]))
        for a,b in zip(got,tries[k:k+8]):
            if a is not None: return a,b
def lay(parts,tall):
    # Cuts each part along its seams, flattens the pieces and packs them all into the top of the sheet.
    # Returns, for each part: positions, normals, layout and faces with doubled points along the cuts
    P=np.concatenate([q.P for q in parts]); first=np.cumsum([0]+[len(q.P) for q in parts]); F=np.concatenate([q.F+a for q,a in zip(parts,first)]); own=np.concatenate([np.full(len(q.F),i) for i,q in enumerate(parts)])
    me=bpy.data.meshes.new('lay'); me.from_pydata(P.tolist(),[],F.tolist()); o=bpy.data.objects.new('lay',me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True); me.uv_layers.new(name='uv')
    label=np.zeros(len(F),int)
    for i,q in enumerate(parts):
        if q.split is not None:
            w=own==i; mid=q.P[q.F].mean(1); c=np.cross(q.P[q.F[:,1]]-q.P[q.F[:,0]],q.P[q.F[:,2]]-q.P[q.F[:,0]]); lab=q.split(mid,unit(c)).astype(int)
            # Even out ragged borders: each face joins the side most of its neighbours are on
            e=np.sort(np.concatenate([q.F[:,[0,1]],q.F[:,[1,2]],q.F[:,[2,0]]]),1); face=np.tile(np.arange(len(q.F)),3); k=np.lexsort((e[:,1],e[:,0])); same=(e[k][1:]==e[k][:-1]).all(1); a,b=face[k][:-1][same],face[k][1:][same]
            for _ in range(6):
                votes=np.zeros((len(q.F),lab.max()+1)); votes[np.arange(len(q.F)),lab]=1.1; np.add.at(votes,(a,lab[b]),1); np.add.at(votes,(b,lab[a]),1); lab=votes.argmax(1)
            for _ in range(3):
                g=groups(len(q.F),a,b,lab); small=np.bincount(g)[g]<90; votes=np.zeros((g.max()+1,lab.max()+1)); np.add.at(votes,(g[a],lab[b]),lab[a]!=lab[b]); np.add.at(votes,(g[b],lab[a]),lab[a]!=lab[b]); lab=np.where(small&(votes[g].sum(1)>0),votes[g].argmax(1),lab)
            label[w]=lab
    e=np.empty(len(me.edges)*2,int); me.edges.foreach_get('vertices',e); e=e.reshape(-1,2); le=np.empty(len(me.loops),int); me.loops.foreach_get('edge_index',le); lf=np.repeat(np.arange(len(F)),3); lo=np.full(len(e),10**6); hi=np.full(len(e),-1); np.minimum.at(lo,le,label[lf]); np.maximum.at(hi,le,label[lf])
    at=me.attributes.get('uv_seam') or me.attributes.new('uv_seam','BOOLEAN','EDGE'); me.edges.foreach_set('use_seam',(lo!=hi)); ops=bpy.ops
    def pick(w):
        ops.object.mode_set(mode='OBJECT'); me.polygons.foreach_set('select',w); me.update(); ops.object.mode_set(mode='EDIT'); ops.mesh.select_mode(type='FACE')
    for i,q in enumerate(parts):
        pick(own==i)
        if q.split is not None and (q.even or len(q.F)<13000):
            ops.uv.unwrap(method='MINIMUM_STRETCH',margin=.0,no_flip=True,iterations=10)   # evener, but slow on big parts
            # One piece it can't solve can spoil the whole lot, so any without room are done again on their own, and failing that the other way
            w=np.flatnonzero(own==i); f=F[w]; s=np.sort(np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),1); face=np.tile(np.arange(len(w)),3); k=np.lexsort((s[:,1],s[:,0])); same=(s[k][1:]==s[k][:-1]).all(1); g=groups(len(w),face[k][:-1][same],face[k][1:][same],label[w]); full=np.bincount(g,np.linalg.norm(np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]]),axis=1))
            def lost():
                ops.object.mode_set(mode='OBJECT'); u=np.empty(len(me.loops)*2); me.uv_layers.active.data.foreach_get('uv',u); u=np.nan_to_num(u,posinf=0,neginf=0).reshape(-1,3,2)[w]; a,b=u[:,1]-u[:,0],u[:,2]-u[:,0]; room=np.bincount(g,np.abs(a[:,0]*b[:,1]-a[:,1]*b[:,0])); lo_,hi_=np.full((len(full),2),9e9),np.full((len(full),2),-9e9); np.minimum.at(lo_,g,u.min(1)); np.maximum.at(hi_,g,u.max(1)); far=(hi_-lo_).max(1); return np.flatnonzero((far<1e-6)|(room<1e-3*far*far))   # squashed to a point or a line
            def only(c): m=np.zeros(len(F),bool); m[w]=np.isin(g,c); pick(m)
            bad=lost()
            if len(bad):
                for c in bad: only([c]); ops.uv.unwrap(method='MINIMUM_STRETCH',margin=.0,no_flip=True,iterations=10)
                still=[]
                for c in lost(): still.append(c); only([c]); ops.uv.unwrap(method='ANGLE_BASED',margin=.0)
                say("laid out again",len(bad),"of",len(full),"pieces,",len(still),"the other way"); left=lost(); assert not len(left),("pieces with no room on the sheet",left,full[left])
            ops.object.mode_set(mode='EDIT')
        elif q.split is not None: ops.uv.unwrap(method='ANGLE_BASED',margin=.0)
        else: ops.uv.smart_project(angle_limit=1.2,island_margin=.0,area_weight=.6)
    say("flattened"); pick(np.ones(len(F),bool)); ops.uv.select_all(action='SELECT'); ops.uv.average_islands_scale(); ops.object.mode_set(mode='OBJECT')
    n=len(me.loops)
    def get(): uv=np.empty(n*2); me.uv_layers.active.data.foreach_get('uv',uv); return uv.reshape(-1,2)
    fine=np.repeat([float(q.dense) for q in parts],np.bincount(own))
    for i,q in enumerate(parts):
        for k,v in q.denser.items(): fine[(own==i)&(label==k)]*=v
    uv=get(); uv*=fine[lf][:,None]; lv=F.ravel()
    # Pieces: faces joined across an edge whose two ends sit at the same place on the layout
    key=np.unique(np.concatenate([lv[:,None],np.round(uv*2**17).astype(int)],1),axis=0,return_inverse=True)[1].reshape(-1); f3=key.reshape(-1,3); e=np.sort(np.concatenate([f3[:,[0,1]],f3[:,[1,2]],f3[:,[2,0]]]),1); face=np.tile(np.arange(len(F)),3); k=np.lexsort((e[:,1],e[:,0])); same=(e[k][1:]==e[k][:-1]).all(1); piece=groups(len(F),face[k][:-1][same],face[k][1:][same]); pieces=[]; at=[]
    # Every piece gets room by its true size on the animal, so a stray sliver can't swallow the sheet
    area=lambda q:np.linalg.norm(np.cross(np.pad(q[:,1]-q[:,0],((0,0),(0,3-q.shape[2]))),np.pad(q[:,2]-q[:,0],((0,0),(0,3-q.shape[2])))),axis=1); true=np.bincount(piece,area(P[F])*fine**2); flat_=np.bincount(piece,area(uv.reshape(-1,3,2))); uv*=np.sqrt(true/(flat_+1e-12))[piece][lf][:,None]
    # nor a sliver drawn out into a needle: nothing lies longer on the sheet than it is on the animal
    k=piece[lf]; far=lambda q:np.max([np.maximum.reduceat(c[order],cut)-np.minimum.reduceat(c[order],cut) for c in q.T],0); order=np.argsort(k,kind='stable'); cut=np.flatnonzero(np.r_[True,np.diff(k[order])>0]); size3=far(P[lv]*fine[lf][:,None]); size2=far(uv); uv*=np.minimum(1,1.5*size3/(size2+1e-12))[k][:,None]
    for i in range(piece.max()+1): w=np.flatnonzero(piece[lf]==i); at.append(w); pieces.append((uv[w],np.arange(len(w)).reshape(-1,3)))
    got,size=pack(pieces,tall)
    for w,g in zip(at,got): uv[w]=g
    say("laid out",len(pieces),"pieces"); lv=F.ravel(); out=[]
    for i,q in enumerate(parts):
        w=np.flatnonzero(own[lf]==i); key=np.concatenate([lv[w][:,None]-first[i],np.round(uv[w]*2**15).astype(int)],1); got,idx,back=np.unique(key,axis=0,return_index=True,return_inverse=True); out.append((q.P[got[:,0]],q.N[got[:,0]],uv[w][idx],back.reshape(-1,3),got[:,0]))
    a=[np.abs(np.cross(u[f[:,1]]-u[f[:,0]],u[f[:,2]]-u[f[:,0]])).sum()/2 for _,_,u,f,_ in out]; say("laid flat, sheet used %.0f%%"%(100*sum(a)/tall)); bpy.data.objects.remove(o); return out
def ridge(p,size,seed=0):
    # Meandering creases: 0 in the line, 1 away from it
    return np.abs(noise(p,size,seed)+.45*noise(p,size*.47,seed+9))
def tangents(P,N,U,F):
    e1,e2=P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]; a,b=U[F[:,1]]-U[F[:,0]],U[F[:,2]]-U[F[:,0]]; r=1/(a[:,0]*b[:,1]-a[:,1]*b[:,0]+1e-14)
    du=(e1*b[:,1:2]-e2*a[:,1:2])*r[:,None]; dv=(e2*a[:,0:1]-e1*b[:,0:1])*r[:,None]; big=np.linalg.norm(np.cross(e1,e2),axis=1)[:,None]; T=np.zeros_like(P); B=np.zeros_like(P)
    for k in range(3): np.add.at(T,F[:,k],unit(du)*big); np.add.at(B,F[:,k],unit(dv)*big)
    T=unit(T-N*np.einsum('ij,ij->i',T,N)[:,None]); return np.concatenate([T,np.where(np.einsum('ij,ij->i',np.cross(N,T),B)<0,-1.,1.)[:,None]],1),du,dv

# ---- paint ----
class Sheet:
    def __init__(s,size): s.n=size; s.C=np.zeros((size,size,3),np.float32); s.H=np.zeros((size,size,4),np.float32); s.on=np.zeros((size,size),bool)
    def cover(s,U,F):
        # Which triangle each spot of the sheet falls on, and where in it, with a two-spot margin round every piece
        n=s.n; who=np.full((n,n),-1,np.int32); ab=np.zeros((n,n,2),np.float32); far=np.full((n,n),9.,np.float32); X=U*n-.5
        for t,(p,q,r) in enumerate(X[F]):
            x0,y0=np.maximum(np.floor(np.minimum(np.minimum(p,q),r)).astype(int)-2,0); x1,y1=np.minimum(np.ceil(np.maximum(np.maximum(p,q),r)).astype(int)+3,n); e,f=q-p,r-p; d=e[0]*f[1]-e[1]*f[0]
            if abs(d)<1e-9 or x1<=x0 or y1<=y0: continue
            gx=np.arange(x0,x1)-p[0]; gy=(np.arange(y0,y1)-p[1])[:,None]; a=(gx*f[1]-gy*f[0])/d; b=(gy*e[0]-gx*e[1])/d
            la,lb,lc=np.hypot(*f),np.hypot(*e),np.hypot(*(r-q)); miss=np.maximum(np.maximum(-a*abs(d)/la,-b*abs(d)/lb),(a+b-1)*abs(d)/lc); w=np.s_[y0:y1,x0:x1]; z=miss<np.minimum(far[w],2.3)
            far[w]=np.where(z,np.maximum(miss,0),far[w]); who[w]=np.where(z,t,who[w]); ab[w]=np.where(z[...,None],np.stack([a+0*b,b+0*a],-1),ab[w])
        return who,ab
    def paint(s,part,P,N,U,F,T):
        who,ab=s.cover(U,F); y,x=np.nonzero(who>=0); t=F[who[y,x]]; a,b=ab[y,x].T[...,None]; c=1-a-b; mix3=lambda A:A[t[:,0]]*c+A[t[:,1]]*a+A[t[:,2]]*b
        p=mix3(P); n=unit(mix3(N)); tg=unit(mix3(T[:,:3])); bi=unit(np.cross(n,tg)*T[t[:,0],3:4]); hi=part.lean(p-n*part.read(p)[:,None]); bad=np.einsum('ij,ij->i',hi,n)<.3; hi[bad]=n[bad]
        C,h,rough,glow=part.paint(p,hi)
        # Slope of the painted relief, measured across the sheet and turned back into a tilt of the surface
        grid=np.full((s.n+2,s.n+2),np.nan,np.float32); grid[y+1,x+1]=h
        def slope(dy,dx):
            u,v=grid[y+1+dy,x+1+dx]-h,h-grid[y+1-dy,x+1-dx]; both=(u+v)/2; return np.nan_to_num(np.where(np.isnan(both),np.where(np.isnan(u),v,u),both))
        _,du,dv=tangents(P,N,U,F); du,dv=du[who[y,x]]/s.n,dv[who[y,x]]/s.n; hu,hv=slope(0,1),slope(1,0); A=(du*du).sum(1); B=(du*dv).sum(1); D=(dv*dv).sum(1); k=1/(A*D-B*B+1e-20)
        g=du*((D*hu-B*hv)*k)[:,None]+dv*((A*hv-B*hu)*k)[:,None]; steep=np.linalg.norm(g,axis=1,keepdims=True); g*=np.minimum(1,1.6/(steep+1e-9)); hi=unit(hi-(g-hi*np.einsum('ij,ij->i',g,hi)[:,None]))
        s.C[y,x]=C; s.H[y,x]=np.stack([(hi*tg).sum(1)*.5+.5,(hi*bi).sum(1)*.5+.5,rough,glow],-1); s.on[y,x]=True
    def tile(s,x0,y0,w,h,wide,long,f):
        # A flat piece of horn or scale, painted by f from (0..1 across, 0..1 along)
        gx,gy=np.meshgrid((np.arange(w)+.5)/w,(np.arange(h)+.5)/h); C,z,rough=f(gx.ravel(),gy.ravel()); z=z.reshape(h,w); hx=np.gradient(z,axis=1)*w/wide; hy=np.gradient(z,axis=0)*h/long; n=unit(np.stack([-hx,-hy,np.ones_like(z)],-1)); q=np.s_[y0:y0+h,x0:x0+w]
        s.C[q]=C.reshape(h,w,3); s.H[q]=np.stack([n[...,0]*.5+.5,n[...,1]*.5+.5,rough.reshape(h,w),z*0],-1); s.on[q]=True
    def save(s,name):
        # Bare sheet between the pieces takes the colour of what is nearest, so distant views don't pick up black edges
        A=np.concatenate([s.C,s.H],-1)*s.on[...,None]; W=s.on.astype(np.float32); stack=[(A,W)]
        while len(stack[-1][1])>1: a,w=stack[-1]; m=len(w)//2; a=a.reshape(m,2,m,2,-1).sum((1,3)); w=w.reshape(m,2,m,2).sum((1,3)); k=np.maximum(w,1); stack.append((a/k[...,None],np.minimum(w,1.)))
        a=stack[-1][0]
        for b,w in stack[-2::-1]: a=np.repeat(np.repeat(a,2,0),2,1); a=np.where(w[...,None]>0,b/np.maximum(w,1e-6)[...,None],a)
        c=np.clip(a[...,:3],0,1); c=np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055); h=a[...,3:]
        png(os.path.join(OUT,name+"_c.png"),c); png(os.path.join(OUT,name+"_r.png"),np.stack([h[...,2],h[...,1],h[...,3],h[...,0]],-1)); say("painted",name)
def png(path,a):
    a=(np.clip(a,0,1)*255+.5).astype(np.uint8); h,w,k=a.shape; raw=np.concatenate([np.zeros((h,1),np.uint8),a.reshape(h,-1)],1).tobytes(); bit=lambda t,d:struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)); open(path,'wb').write(b'\x89PNG\r\n\x1a\n'+bit(b'IHDR',struct.pack('>IIBBBBB',w,h,8,{3:2,4:6}[k],0,0,0))+bit(b'IDAT',zlib.compress(raw,1))+bit(b'IEND',b''))
class Skin(Sheet):
    # Keeps a fifth picture in the paint's alpha, for whatever an animal's own shader needs. Its paint functions return five things
    def __init__(s,size): Sheet.__init__(s,size); s.X=np.zeros((size,size),np.float32)
    def paint(s,part,*a):
        f=part.paint; got=[]
        def g(p,n): *four,extra=f(p,n); got.append(extra); return four
        part.paint=g; who,_=s.cover(a[2],a[3]); Sheet.paint(s,part,*a); part.paint=f; y,x=np.nonzero(who>=0); s.X[y,x]=got[0]
    def save(s,name):
        Sheet.save(s,name); path=os.path.join(OUT,name+"_c.png"); import subprocess
        im=bpy.data.images.load(path); im.colorspace_settings.name='Non-Color'; px=np.empty(len(im.pixels),np.float32); im.pixels.foreach_get(px); px=px.reshape(s.n,s.n,4)[::-1].copy(); X=s.X*s.on; W=s.on.astype(np.float32)
        for _ in range(6): k=W>0; A=sum(np.roll(X*W,d,(0,1)) for d in ((1,0),(-1,0),(0,1),(0,-1))); N_=sum(np.roll(W,d,(0,1)) for d in ((1,0),(-1,0),(0,1),(0,-1))); X=np.where(k,X,A/np.maximum(N_,1)); W=np.maximum(W,(N_>0).astype(np.float32))
        px[...,3]=X; png(path,px); bpy.data.images.remove(im)

# ---- the finished model ----
class Animal:
    # Collects everything as one skinned mesh. off: 0 stays when the hide comes off, 1 hide, 2 goes with it
    def __init__(s,names): s.names=names; s.b=[]
    def one(s,bone): w=np.zeros(len(s.names)); w[s.names.index(bone)]=1; return w
    def add(s,P,N,U,F,W,off,tint=(1,1,1),T=None):
        n=len(P); s.b.append(dict(P=P,N=N,U=U,F=F,W=np.broadcast_to(W,(n,len(s.names))),off=np.broadcast_to(np.asarray(off,float),(n,)),C=np.broadcast_to(np.asarray(tint,float),(n,3)),T=tangents(P,N,U,F)[0] if T is None else T))
    def horn(s,bone,a,b,c,r,tile,off=0,sides=9,rings=6,tint=(1,1,1),flat=1.,blunt=.03):
        # A tapering spike curving from a past b to c, wrapped once in its own strip of the sheet
        W=bone if not isinstance(bone,str) else s.one(bone); a,b,c=V(*a),V(*b),V(*c); t=np.linspace(0,1,rings+1); Q=a*((1-t)**2)[:,None]+b*(2*t*(1-t))[:,None]+c*(t*t)[:,None]; D=unit(np.gradient(Q,axis=0)); x=np.cross(D[0],b-a+V(.31,.17,.53)*1e-3+(c-a)*.5); x=np.cross(D[0],V(1,0,0) if abs(D[0][0])<.8 else V(0,1,0)) if np.linalg.norm(x)<1e-7 else x; x=unit(x)
        P=[];N=[];U=[];F=[]; u0,v0,uw,vh=tile
        for i in range(rings+1):
            x=unit(x-D[i]*(x@D[i])); y=np.cross(D[i],x); w=r*((1-t[i])**.72*(1-blunt)+blunt) if i<rings else r*blunt; slope=r*.8/np.linalg.norm(c-a)
            for j in range(sides+1): g=2*np.pi*j/sides; o=np.cos(g)*x*flat+np.sin(g)*y; P.append(Q[i]+o*w); N.append(unit(np.cos(g)*x/flat+np.sin(g)*y+D[i]*slope)); U.append((u0+uw*(.03+.94*j/sides),v0+vh*(.02+.96*t[i])))
        m=sides+1
        for i in range(rings):
            for j in range(sides): k=i*m+j; F+=[[k,k+1,k+m],[k+1,k+m+1,k+m]]
        at=len(P); P.append(Q[-1]+D[-1]*r*blunt); N.append(D[-1]); U.append((u0+uw*.5,v0+vh*.985)); F+=[[rings*m+j,rings*m+j+1,at] for j in range(sides)]
        P,N,U,F=map(np.array,(P,N,U,F)); q=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',q,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]; s.add(P,N,U,F,W,off,tint)
    def finish(s,name,bones,rays=40,reach=.55,near=.07,flags=None,big=1.):
        # big: how much larger the game's animal is than the sculpt. bones are given at sculpt size too
        n=np.cumsum([0]+[len(b['P']) for b in s.b]); cat=lambda k:np.concatenate([b[k] for b in s.b]); P,N,U,T,W,C,off=(cat(k) for k in ("P","N","U","T","W","C","off")); F=np.concatenate([b['F']+a for b,a in zip(s.b,n)])
        # How open each point is to the light, counting every scale and spike in the way
        tree=BVHTree.FromPolygons(P.tolist(),F.tolist()); k=np.arange(rays)+.5; up=np.sqrt(1-k/rays); g=k*2.39996; ray=np.stack([np.cos(g)*np.sqrt(k/rays),np.sin(g)*np.sqrt(k/rays),up],-1); x=unit(np.cross(N,np.where(np.abs(N[:,1:2])<.9,V(0,1,0),V(1,0,0)))); y=np.cross(N,x)
        from mathutils import Vector
        uniq,back=np.unique(np.round(np.concatenate([P/.0008,N*20],1)).astype(int),axis=0,return_inverse=True); first=np.zeros(len(uniq),int); first[back]=np.arange(len(P)); A=np.ones(len(uniq)); cast=tree.ray_cast
        for q,i in enumerate(first):
            o=Vector(P[i]+N[i]*.004); got=0.
            for d in ray@np.stack([x[i],y[i],N[i]]):
                h=cast(o,Vector(d),reach)[3]; got+=1. if h is None else .5*min(1.,h/reach)**.6+.5*min(1.,h/near)
            A[q]=got/rays
        A=A[back]; say("shaded",len(uniq),"points"); o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); w=w/w.sum(1,keepdims=True); Y=np.zeros(len(P)) if flags is None else flags(P,N,off)
        P=P*big; bones=[[n,p,[round(c*big,3) for c in at]] for n,p,at in bones] if big!=1. else bones
        head=json.dumps({"bones":bones,"points":len(P),"corners":F.size}).encode(); f=lambda a:np.ascontiguousarray(a,'<f4').tobytes()
        open(os.path.join(OUT,name+".bin"),'wb').write(struct.pack('<I',len(head))+head+f(P)+f(N)+f(T)+f(U)+f(np.concatenate([C,A[:,None]],1))+f(np.stack([off,Y],-1))+f(w)+np.ascontiguousarray(o,'<i4').tobytes()+np.ascontiguousarray(F[:,::-1],'<i4').tobytes()); say(name,len(P),"points",len(F),"triangles",P.min(0).round(2),P.max(0).round(2))
