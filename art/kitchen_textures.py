# Seamless surfaces for the Outpost kitchen. Walnut, hood steel and cast iron are grown from
# patches of the 2026-12-26 concept paintings; the rest is generated to their colours.
# Run: python art/kitchen_textures.py <concept folder> <output folder>, then art/kitchen.gd bakes them.
import cv2,numpy as np,sys,os
from concurrent.futures import ProcessPoolExecutor
ART,OUT=sys.argv[1],sys.argv[2]
N=1024
NAMES=["walnut","honey","hood","iron","copper","stone","brick","plain","brass","coal","cut","gloss"]

def art(name,x0,y0,x1,y1):
    f=[f for f in os.listdir(ART) if f.startswith(name)][0]
    return cv2.imread(os.path.join(ART,f))[y0:y1,x0:x1].astype(np.float32)/255.

def smooth(a,s): # periodic blur; s is a radius or (down, across)
    sy,sx=(s,s) if np.isscalar(s) else s
    fy=np.fft.fftfreq(a.shape[0])[:,None]; fx=np.fft.rfftfreq(a.shape[1])[None]
    g=np.exp(-2*np.pi**2*((fy*sy)**2+(fx*sx)**2))
    if a.ndim==3: return np.dstack([smooth(a[...,i],s) for i in range(a.shape[2])])
    return np.fft.irfft2(np.fft.rfft2(a)*g,a.shape).astype(np.float32)

def unit(a): return (a-a.mean())/(a.std()+1e-9)
def ramp(a,lo,hi): return np.clip((a-lo)/(hi-lo),0,1)
def soft(a,lo,hi):
    t=ramp(a,lo,hi); return t*t*(3-2*t)
def cloud(r,s): return unit(smooth(r.standard_normal((N,N)).astype(np.float32),s))
def fbm(r,s,octaves=5,gain=.55):
    sy,sx=(s,s) if np.isscalar(s) else s
    t=0
    for i in range(octaves): t=t+cloud(r,(sy/2**i,sx/2**i))*gain**i
    return unit(t)

def flat(p,s): # take the painted light out of a patch
    lum=cv2.cvtColor(p,cv2.COLOR_BGR2GRAY)
    low=cv2.GaussianBlur(lum,(0,0),s,borderType=cv2.BORDER_REFLECT)
    return np.clip(p*(lum.mean()/np.maximum(low,.02))[...,None],0,1)

def cut(err): # cheapest path down an overlap
    c=err.copy()
    for y in range(1,len(c)):
        q=np.pad(c[y-1],1,constant_values=1e9); c[y]+=np.minimum(np.minimum(q[:-2],q[1:-1]),q[2:])
    x=int(c[-1].argmin()); path=[x]
    for y in range(len(c)-2,-1,-1):
        a=max(0,x-1); x=a+int(c[y][a:x+2].argmin()); path.append(x)
    return np.array(path[::-1])

def quilt(patches,n,b,o,seed):
    r=np.random.default_rng(seed); out=np.zeros((n,n,3),np.float32); known=np.zeros((n,n),np.float32)
    step=b-o; m=int(np.ceil(n/step)); at=[round(i*n/m) for i in range(m)]
    ramp_=np.arange(b)
    for gy,y in enumerate(at):
        for gx,x in enumerate(at):
            iy=(y+ramp_)%n; ix=(x+ramp_)%n
            want=out[np.ix_(iy,ix)]; k=known[np.ix_(iy,ix)]
            best=[]
            for i,p in enumerate(patches):
                if k.any(): e=cv2.matchTemplate(p,want,cv2.TM_SQDIFF,mask=np.dstack([k]*3))
                else: e=r.random((p.shape[0]-b+1,p.shape[1]-b+1)).astype(np.float32)
                e=np.nan_to_num(e,nan=1e9,posinf=1e9)
                for j in np.argpartition(e.ravel(),min(6,e.size-1))[:7]: best.append((float(e.ravel()[j]),i,*np.unravel_index(j,e.shape)))
            best.sort(); lim=best[0][0]*1.12+1e-4
            pick=[q for q in best if q[0]<=lim]; _,i,py,px=pick[r.integers(len(pick))]
            new=patches[i][py:py+b,px:px+b]; err=((new-want)**2).sum(2); a=np.ones((b,b),np.float32)
            def side(e): 
                c=cut(e); return np.clip((np.arange(o)[None]-c[:,None])/1.6+.5,0,1)
            if k[b//2,:o].all(): a[:,:o]=np.minimum(a[:,:o],side(err[:,:o]))
            if k[b//2,-o:].all(): a[:,-o:]=np.minimum(a[:,-o:],side(err[:,::-1][:,:o])[:,::-1])
            if k[:o,b//2].all(): a[:o]=np.minimum(a[:o],side(err[:o].T).T)
            if k[-o:,b//2].all(): a[-o:]=np.minimum(a[-o:],side(err[::-1][:o].T).T[::-1])
            a=np.where(k>0,a,1.)[...,None]
            out[np.ix_(iy,ix)]=want*(1-a)+new*a; known[np.ix_(iy,ix)]=1
    return out

def big(a):
    p=np.pad(a,((8,8),(8,8),(0,0)),mode="wrap")
    f=N//a.shape[0]
    return cv2.resize(p,None,fx=f,fy=f,interpolation=cv2.INTER_CUBIC)[8*f:-8*f,8*f:-8*f]

def lumin(a): return a@np.array([.114,.587,.299],np.float32)
def mix(a,b,t): return a*(1-t[...,None])+b*t[...,None]
def rgb(h): return np.array([int(h[i:i+2],16)/255. for i in (4,2,0)],np.float32)

def cells(r,count,power=1.): # distance to the nearest and second nearest scattered points, wrapped
    q=r.random((count,2))*N; pts=np.concatenate([q+[i*N,j*N] for i in (-1,0,1) for j in (-1,0,1)]).astype(np.float32)
    ids=np.tile(np.arange(count),9)
    keep=((pts>-N*.3)&(pts<N*1.3)).all(1); pts=pts[keep]; ids=ids[keep]
    s=N//2; yy,xx=np.mgrid[0:s,0:s].astype(np.float32)*2+1
    f1=np.empty((s,s),np.float32); f2=f1.copy(); who=np.empty((s,s),np.int32)
    for y in range(s):
        near=pts[np.abs(pts[:,1]-yy[y,0])<N*2.6/np.sqrt(count)]; ni=ids[np.abs(pts[:,1]-yy[y,0])<N*2.6/np.sqrt(count)]
        d=np.hypot(xx[y][:,None]-near[:,0],yy[y][:,None]-near[:,1]); o=np.argpartition(d,1,axis=1)[:,:2]
        v=np.take_along_axis(d,o,1); f1[y]=v[:,0]; f2[y]=v[:,1]; who[y]=ni[o[:,0]]
        sw=f1[y]>f2[y]; f1[y][sw],f2[y][sw]=f2[y][sw],f1[y][sw].copy(); who[y][sw]=ni[o[:,1]][sw]
    size=N/np.sqrt(count)
    up=lambda a: cv2.resize(np.pad(a,1,mode="wrap"),None,fx=2,fy=2,interpolation=cv2.INTER_LINEAR)[2:-2,2:-2]
    return up(f1)/size,up(f2)/size,cv2.resize(who,(N,N),interpolation=cv2.INTER_NEAREST)

def save(name,col,h,rough,metal=0.,heat=0.,bump=1.):
    # colour + roughness, then relief: metal, slope down, heat, slope across
    f=lambda v: np.full((N,N),v,np.float32) if np.isscalar(v) else v
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*bump; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*bump
    l=np.sqrt(dx*dx+dy*dy+1); nx=-dx/l*.5+.5; ny=dy/l*.5+.5
    q=lambda *a: (np.clip(np.dstack(a),0,1)*255+.5).astype(np.uint8)
    cv2.imwrite(f"{OUT}/{name}_c.png",q(col[...,0],col[...,1],col[...,2],f(rough)))
    cv2.imwrite(f"{OUT}/{name}_r.png",q(f(heat),ny,f(metal),nx))

def make(name):
    r=np.random.default_rng(NAMES.index(name)*77+5)
    if name in("walnut","honey"):
        a=flat(art("5 -",17,285,114,760),26); b=flat(art("3 -",114,218,180,628),22); b*=a.mean((0,1))/b.mean((0,1))
        c=flat(art("4 -",376,492,468,676),20); c*=a.mean((0,1))/c.mean((0,1))
        ps=[q for p in(a,b,c) for q in(p,p[:,::-1])]
        t=big(quilt(ps,512,58,20,11)); L=lumin(t); L=L/L.mean()
        fine=unit(smooth(r.standard_normal((N,N)).astype(np.float32),(15,.75))); hair=unit(smooth(r.standard_normal((N,N)).astype(np.float32),(34,.55)))
        crack=soft(-(L-smooth(L,(9,5))),.10,.34)*soft(fbm(r,60,2),-.4,.7)
        h=1.35*L+.05*fine+.04*hair-.8*crack
        if name=="walnut":
            t=t*(1+.10*fine+.05*hair)[...,None]*(1-.55*crack[...,None]); t=t*(rgb("6d4a36")/t.mean((0,1)))**.8
            save(name,t,h,.80-.16*ramp(L,.8,1.3)+.1*crack,bump=1.05)
        else:
            v=.45*unit(smooth(L,(5,1.3)))+.35*fine+.25*hair+.5*fbm(r,(120,16),3)
            t=mix(np.ones((N,N,3),np.float32)*rgb("a9743f"),np.ones((N,N,3),np.float32)*rgb("dba867"),ramp(v,-2.,1.7))
            t*=(1-.38*soft(-hair-fine*.6,1.35,2.7))[...,None]*(1+.05*fbm(r,90,2))[...,None]
            save(name,t,.35*L+.05*fine,.52+.10*ramp(-v,-1,2),bump=1.3)
    elif name=="hood":
        a=flat(art("1 -",532,128,664,318),30)
        t=big(quilt([a,a[:,::-1]],512,62,22,5)); L=lumin(t); sat=t[...,2]-t[...,0]
        run=soft(fbm(r,(95,7),4,.62)+.55*fbm(r,(30,14),3),1.3,2.7); grain=unit(smooth(r.standard_normal((N,N)).astype(np.float32),1.3))
        t=mix(t,np.ones_like(t)*rgb('9a5a33')*(1+.16*grain)[...,None],run*np.clip(.72+.22*grain,0,1))
        rust=np.maximum(soft(smooth(sat,1.2),.055,.17),run*.8); brush=unit(smooth(r.standard_normal((N,N)).astype(np.float32),(26,.7)))
        nick=soft(unit(smooth(r.standard_normal((N,N)).astype(np.float32),(1.1,6))),2.6,3.6)*soft(fbm(r,80,2),0,1)
        t=t*(1+.06*brush*(1-rust))[...,None]*(1+.10*unit(smooth(r.standard_normal((N,N)).astype(np.float32),1.))*rust)[...,None]+.16*nick[...,None]
        t*=.41/L.mean()
        save(name,t,.55*L/L.mean()+.10*rust*unit(smooth(r.standard_normal((N,N)).astype(np.float32),1.6))+.02*brush-.1*nick,.47+.38*rust+.05*brush*(1-rust),.45*(1-rust),bump=1.7)
    elif name=="iron":
        ps=[flat(art("5 -",662,632,742,730),18),flat(art("5 -",1040,762,1088,838),16),flat(art("2 -",300,455,385,560),16)]
        m=ps[0].mean((0,1)); ps=[p*(m/p.mean((0,1))) for p in ps]
        t=big(quilt([q for p in ps for q in(p,p[:,::-1],p[::-1])],512,38,13,3)); L=lumin(t)/lumin(t).mean()
        pit=soft(unit(smooth(r.standard_normal((N,N)).astype(np.float32),2.)),1.7,2.7); lump=fbm(r,14,4); worn=soft(fbm(r,70,5),.3,2.6); fleck=soft(unit(smooth(r.standard_normal((N,N)).astype(np.float32),1.5)),1.9,3.2)
        rust=soft(fbm(r,24,5,.7)+.7*fbm(r,(50,9),3),1.9,3.1)
        t=mix(np.ones_like(t)*t.mean((0,1)),t,np.full((N,N),.5,np.float32))*(1+.045*lump)[...,None]*(1-.35*pit)[...,None]*(1+.10*worn)[...,None]+.13*fleck[...,None]; t*=.25/lumin(t).mean(); t=t*.55+lumin(t)[...,None]*np.array([.42,.45,.48],np.float32)
        t=mix(t,np.ones_like(t)*rgb("6b3f27")*(1+.2*lump)[...,None],rust*.6)
        save(name,t,.35*L+.15*lump-.25*pit+.12*rust*lump+.12*fleck,.55-.10*worn+.28*rust,.40*(1-rust),bump=.95)
    elif name=="copper":
        # Beaten long ago and worn soft: shallow dents, tarnish running down it, dark freckles
        f1,f2,who=cells(r,1500); dent=smooth(np.minimum(f1,1.)**2,5.); old=soft(.8*fbm(r,(120,34),5)+.6*fbm(r,26,4),.2,1.9)
        v=.62*fbm(r,(150,26),5)+.42*fbm(r,22,5,.62)+.16*unit(dent)
        t=mix(np.ones((N,N,3),np.float32)*rgb("7d4931"),np.ones((N,N,3),np.float32)*rgb("c78e68"),ramp(v,-2.,1.6))
        t=mix(t,np.ones_like(t)*rgb("45291f"),old*.7); spot=soft(unit(smooth(r.standard_normal((N,N)).astype(np.float32),2.2)),1.9,2.8)
        freck=soft(fbm(r,(9,6),3),1.25,2.4); t=mix(t,np.ones_like(t)*rgb("3a2119"),freck*.62); t*=(1-.45*spot)[...,None]
        save(name,t,1.1*dent+.05*fbm(r,14,3)-.05*freck,.30+.24*old+.16*freck+.2*spot,.88-.3*old-.2*freck,bump=1.5)
    elif name=="stone":
        f1,f2,who=cells(r,260); slope=r.standard_normal((260,2)).astype(np.float32)
        yy,xx=np.mgrid[0:N,0:N].astype(np.float32)/N
        g1,g2,w2=cells(r,2300); chip=r.standard_normal(2300).astype(np.float32)[w2]
        low=fbm(r,70,3); mid=fbm(r,18,5,.62); grit=unit(smooth(r.standard_normal((N,N)).astype(np.float32),.9)); pit=soft(fbm(r,3.2,3),1.7,3.)
        rough=1-np.abs(fbm(r,30,5,.6)); crack=soft(rough,.9,1.)*soft(fbm(r,60,3),.5,1.6)*.35
        h=.35*low+.42*mid+.30*smooth(chip,2.2)*soft(g2-g1,0,.2)+.26*unit(rough)+.30*r.standard_normal(260).astype(np.float32)[who]*soft(f2-f1,0,.12)+.05*grit-.45*pit-.5*crack
        v=.55*unit(h)+.35*mid+.25*fbm(r,130,2)
        t=mix(np.ones((N,N,3),np.float32)*rgb("6a5b4a"),np.ones((N,N,3),np.float32)*rgb("b09a7e"),ramp(v,-2.2,2.2))
        t=mix(t,np.ones_like(t)*rgb("8b8983"),.40*soft(fbm(r,60,4),.2,1.7)); t=mix(t,np.ones_like(t)*rgb("a07a50"),.32*soft(fbm(r,48,4),.7,2.))
        t*=(1+.055*grit)[...,None]*(1-.25*pit)[...,None]*(1-.5*crack)[...,None]
        save(name,t,h,.90-.06*ramp(v,-1,2),bump=1.25)
    elif name=="brick":
        mid=fbm(r,12,5,.65); grit=unit(smooth(r.standard_normal((N,N)).astype(np.float32),1.)); pit=soft(fbm(r,6,3),1.2,2.2); soot=soft(fbm(r,75,4),.0,1.7)
        t=mix(np.ones((N,N,3),np.float32)*rgb("7f4a2f"),np.ones((N,N,3),np.float32)*rgb("b77950"),ramp(mid+.4*fbm(r,60,2),-2,2))
        t=mix(t,np.ones_like(t)*rgb("3a2822"),soot*.5)*(1+.06*grit)[...,None]*(1-.4*pit)[...,None]
        save(name,t,.35*mid+.05*grit-.6*pit,.92,bump=1.25)
    elif name in("plain","gloss","brass"):
        mid=fbm(r,16,5); grit=unit(smooth(r.standard_normal((N,N)).astype(np.float32),1.4)); ring=unit(smooth(r.standard_normal((N,N)).astype(np.float32),(2.2,60)))
        blot=soft(fbm(r,34,4),.5,2.)
        t=np.ones((N,N,3),np.float32)*.72
        if name=="plain":
            t*=(1+.045*mid+.04*grit+.07*ring)[...,None]*(1-.09*blot)[...,None]; save(name,t,.10*mid+.05*grit+.12*ring,.74+.06*blot,bump=.7)
        elif name=="gloss":
            t=t*(1+.09*mid)[...,None]; t=mix(t,t*np.array([.30,.52,.78],np.float32),soft(fbm(r,9,3),.9,2.2)*.8); save(name,t,.20*fbm(r,26,3)+.03*grit,.30+.10*blot,bump=1.5)
        else:
            t*=(1+.06*mid)[...,None]; t=mix(t,t*np.array([.34,.46,.58],np.float32),blot*.6); save(name,t,.08*mid,.27+.25*blot,.95-.25*blot,bump=1.)
    elif name=="coal":
        f1,f2,who=cells(r,420); edge=f2-f1; mid=fbm(r,16,5); tone=r.random(420).astype(np.float32)[who]
        hot=np.clip(soft(-edge,-.20,0)*(.65+.35*mid)+soft(mid+1.6*tone,1.5,2.7)*.75,0,1); ash=soft(fbm(r,22,4),.5,1.7)*(1-hot)
        t=mix(np.ones((N,N,3),np.float32)*rgb("1b1614"),np.ones((N,N,3),np.float32)*rgb("8d837a"),ash*.55)
        save(name,t,.5*np.minimum(edge*2,1)+.2*mid,.95,0.,hot,bump=1.6)
    elif name=="cut":
        yy,xx=(np.mgrid[0:N,0:N].astype(np.float32)-N/2)/N; a=np.arctan2(yy,xx); d=np.hypot(xx,yy)
        wob=.012*np.sin(a*3+.7)+.008*np.sin(a*5+2.)+.004*fbm(r,40,3); ring=np.sin((d+wob)*N*.155+1.2*fbm(r,60,2)); mid=fbm(r,7,4)
        ray=0
        for k in range(4): 
            q=r.random()*2*np.pi; w=np.abs(np.angle(np.exp(1j*(a-q-.10*np.sin(d*30+k))))); ray=np.maximum(ray,soft(.030-w*np.maximum(d,.03)*2,0,.030)*soft(d,.03,.10)*soft(.30+.2*r.random()-d,0,.12))
        t=mix(np.ones((N,N,3),np.float32)*rgb("94653f"),np.ones((N,N,3),np.float32)*rgb("d3a473"),ramp(ring*.8+mid*.55,-2,2))
        rim=soft(d,.425,.47); t=mix(t,np.ones_like(t)*rgb("3e2a20"),rim)*(1-.6*ray)[...,None]*(1+.05*mid)[...,None]
        save(name,t,.12*ring+.10*mid-.8*ray,.86,bump=1.6)
    return name

if __name__=="__main__":
    os.makedirs(OUT,exist_ok=True)
    with ProcessPoolExecutor(12) as p:
        for n in p.map(make,NAMES): print("made",n)
    rows=[]
    for i in range(0,12,6):
        rows.append(np.hstack([cv2.resize(cv2.imread(f"{OUT}/{n}_c.png"),(330,330),interpolation=cv2.INTER_AREA) for n in NAMES[i:i+6]]))
    cv2.imwrite(f"{OUT}/sheet.png",np.vstack(rows))
