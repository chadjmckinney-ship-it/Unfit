# Seamless surfaces for the Outpost walls and roofs, in the same manner as the kitchen's.
# Plaster, timber and hull steel are grown from patches of the 2026-12-26 concept paintings.
# The relief picture's blue channel is a wear map: where it is above 1 - wear, the shader shows
# what lies underneath (clay behind plaster, rust on steel, steel under paint).
# Run: python art/outpost_textures.py <concept folder> <output folder>, then art/outpost_bake.gd packs them.
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kitchen_textures import *
NEW=["plaster","daub","hull","paint","hewn"]

def rank(a): # even spread from 0 to 1, so a wear of .1 bares a tenth of the surface
    o=np.empty(a.size,np.float32); o[np.argsort(a.ravel())]=np.linspace(0,1,a.size,dtype=np.float32); return o.reshape(a.shape)
def noise(r,s): return unit(smooth(r.standard_normal((N,N)).astype(np.float32),s))
def bend(a,dx,dy):
    yy,xx=np.mgrid[0:N,0:N].astype(np.float32)
    return cv2.remap(a,(xx+dx)%N,(yy+dy)%N,cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)
def lines(r,count,long,wide,wander,slant=0.): # tapered cracks running down the picture
    out=np.zeros((N,N),np.float32)
    for i in range(count):
        x=r.random()*N; y=r.random()*N; n=int(r.uniform(*long)); w=r.uniform(*wide); way=r.normal()*slant; v=0
        for k in range(n):
            t=k/n; v=v*.93+r.normal()*wander*.07; way+=v*.02; x+=way+r.normal()*wander*.25
            half=w*np.sin(np.pi*min(1,t*1.0+.02))**.6*(.75+.25*np.sin(k*.09+i))
            for q in range(int(-half-2),int(half+3)):
                px=int(np.floor(x))+q; d=abs(px+.5-x); a=np.clip(half-d+.5,0,1)
                iy=int(y+k)%N; ix=px%N; out[iy,ix]=max(out[iy,ix],a)
    return out

def make_new(name):
    r=np.random.default_rng(NEW.index(name)*91+17)
    one=np.ones((N,N,3),np.float32)
    if name=="plaster":
        a=flat(art("2 -",236,4,420,188),34); ps=[a]
        for q in [(738,70,850,262),(905,84,1002,270),(2,70,84,322)]:
            p=flat(art("2 -",*q),30); ps.append(p*(a.mean((0,1))/p.mean((0,1))))
        t=big(quilt([q for p in ps for q in(p,p[:,::-1])],512,60,22,4)); L=lumin(t); L=L/L.mean(); stain=soft(smooth(1-L,1.5),.03,.24)
        grit=noise(r,1.); coarse=noise(r,3.); trowel=fbm(r,(26,90),4); low=fbm(r,110,3)
        # Long cracks follow the edges of broad warped cells, and fade in and out
        def split(count,far,near): # how many dots away the nearest crack is
            f1,f2,_=cells(r,count); e=bend(smooth(f2-f1,2.),far*fbm(r,95,2),far*fbm(r,95,2)); e=bend(e,near*fbm(r,17,3,.6),near*fbm(r,17,3,.6))
            steep=np.hypot((np.roll(e,-2,1)-np.roll(e,2,1))*.25,(np.roll(e,-2,0)-np.roll(e,2,0))*.25)
            steep=cv2.dilate(np.pad(steep,12,mode="wrap"),np.ones((13,13),np.uint8))[12:-12,12:-12] # the crack itself is a level valley floor
            return e/np.maximum(smooth(steep,4.),.0012)
        d1=split(9,34,6.); d2=split(46,16,5.); show1=soft(fbm(r,90,2),.0,.9); show2=soft(fbm(r,80,2),.75,1.5)
        crack=np.maximum((1-soft(d1,.5+.7*show1,1.7+1.3*show1))*show1**.5,(1-soft(d2,.5,1.9))*show2*.7)
        halo=(1-soft(d1,0,26))*show1
        t=t*(1+.022*grit+.028*coarse+.045*trowel+.05*low)[...,None]
        run=soft(fbm(r,(150,10),4,.6),.7,2.4); t=mix(t,t*rgb("b9a78c")/.80,run*.55)
        t=t*(rgb("b49a74")/t.mean((0,1)))**.85*(1-.10*halo)[...,None]*(1-.62*crack)[...,None]
        f,_,who=cells(r,520); chip=r.standard_normal(520).astype(np.float32)[who]
        wear=rank(unit(fbm(r,74,5,.55))+.42*smooth(chip,1.2)+.5*halo)
        save(name,t,1.5*L*.6+.10*coarse+.05*grit+.55*unit(trowel)*.5-1.3*crack-.5*stain,.93-.02*coarse,0.,wear,bump=.95)
    elif name=="daub":
        # Clay and chopped straw pressed on split laths
        y=np.arange(N,dtype=np.float32)[:,None]+9*fbm(r,(200,90),2); lath=np.abs(((y/64.)%1)-.5)*2; gap=soft(lath,.78,.97)
        mid=fbm(r,15,5,.62); grit=noise(r,1.1); straw=soft(noise(r,(1.,13)),1.9,2.8)+soft(noise(r,(11,1.1)),2.2,3.)*.7
        t=mix(one*rgb("4b392a"),one*rgb("86694c"),ramp(mid+.6*fbm(r,60,2),-2.2,2.2))
        t=mix(t,one*rgb("a88c62"),np.clip(straw,0,1)*.5)*(1-.42*gap)[...,None]*(1+.07*grit)[...,None]
        save(name,t,.55*mid+.10*grit+.35*np.clip(straw,0,1)-1.1*gap,.96,bump=1.3)
    elif name in("hull","paint"):
        a=flat(art("1 -",532,128,664,318),24); L=lumin(big(quilt([a,a[:,::-1]],512,62,22,9))); L=L/L.mean()
        grit=noise(r,1.1); cloud_=fbm(r,120,4,.6); dull=fbm(r,34,5,.6)
        drip=soft(fbm(r,(130,8),4,.62)+.5*fbm(r,(44,16),3),1.0,2.6); wash=soft(fbm(r,(190,30),4,.6),.1,2.1)
        scratch=lines(r,60,(26,190),(.35,.75),.5,.55); scuff=soft(noise(r,(1.2,7)),2.5,3.4)*soft(cloud_,0,1); pit=soft(noise(r,2.1),2.2,3.1)
        f,_,who=cells(r,700); chip=smooth(r.standard_normal(700).astype(np.float32)[who],1.1)
        if name=="hull":
            v=.16*unit(np.clip(L,.5,1.6))+.42*cloud_+.40*dull+.30*fbm(r,9,4,.62)
            t=mix(one*rgb("4e4745"),one*rgb("857b76"),ramp(v,-2.0,2.0))
            t=mix(t,t*rgb("c3a184")/.80,wash*.42); t=mix(t,one*rgb("71523f")*(1+.12*grit)[...,None],drip*.40)
            t=t*(1+.03*grit)[...,None]*(1-.30*pit)[...,None]+(.16*scratch+.12*scuff)[...,None]
            wear=rank(.8*fbm(r,(90,40),4,.6)+.5*fbm(r,13,4,.6))
            save(name,t,.09*L+.12*dull-.3*pit-.32*scratch+.10*drip*grit,.60+.20*drip+.07*ramp(-v,-1,2)-.12*scratch,.55*(1-.8*drip),wear,bump=1.5)
        else:
            v=.7*cloud_+.5*dull+.25*unit(np.clip(L,.5,1.6))
            t=mix(one*rgb("7c3120"),one*rgb("c25a35"),ramp(v,-2.4,2.2))
            t=mix(t,t*rgb("8a6a58")/.72,wash*.6); t=mix(t,one*rgb("52302a"),drip*.42)
            t=t*(1+.035*grit)[...,None]*(1-.18*pit)[...,None]; t=mix(t,one*rgb("d48a68"),(.5*scuff+.45*scratch))
            wear=rank(fbm(r,(52,40),5,.62)+.55*chip+.3*noise(r,3.))
            save(name,t,.10*L+.07*dull-.25*pit-.2*scratch,.66+.10*ramp(-v,-1,2)+.1*drip,.0,wear,bump=1.5)
    elif name=="hewn":
        # The painted walnut post, with long drying checks and grain that flows round its knots
        a=flat(art("5 -",17,285,114,760),26); b=flat(art("3 -",114,218,180,628),22); b*=a.mean((0,1))/b.mean((0,1))
        c=flat(art("4 -",376,492,468,676),20); c*=a.mean((0,1))/c.mean((0,1))
        t=big(quilt([q for p in(a,b,c) for q in(p,p[:,::-1])],512,58,20,23))
        yy,xx=np.mgrid[0:N,0:N].astype(np.float32); push=12*fbm(r,(210,120),3); knot=np.zeros((N,N),np.float32); ringy=knot.copy()
        for k in range(5):
            cx,cy=r.random(2)*N; s=r.uniform(17,30); dx=(xx-cx+N/2)%N-N/2; dy=(yy-cy+N/2)%N-N/2
            q=np.exp(-(dx/(s*2.4))**2-(dy/(s*3.6))**2); push+=-np.sign(dx)*q*s*1.15*np.minimum(np.abs(dx)/(s*.5),1); d=np.hypot(dx,dy*.72)/s
            knot=np.maximum(knot,soft(1.02-d,0,.3)); ringy+=soft(1.15-d,0,.2)*np.sin(d*17.)
        t=bend(t,push,0); L=lumin(t); L=L/L.mean()
        fine=bend(noise(r,(17,.8)),push,0); hair=bend(noise(r,(44,.6)),push,0)
        check=np.maximum(lines(r,22,(150,560),(.8,2.7),.55),.8*lines(r,46,(50,190),(.4,1.),.45)); check=bend(check,push,0)*(1-knot)
        crack=np.maximum(soft(-(L-smooth(L,(9,5))),.10,.34)*soft(fbm(r,60,2),-.4,.7)*.8,check)
        t=t*(1+.10*fine+.06*hair)[...,None]; t=t*(rgb("6a4b38")/t.mean((0,1)))**.85
        t=mix(t,lumin(t)[...,None]*rgb("8a7768")/.47,.30*soft(fbm(r,(140,40),3),-.4,1.8)) # sun-greyed patches
        t=mix(t,one*rgb("38241a")*(1+.22*ringy)[...,None],knot*.72)*(1-.74*crack)[...,None]
        save(name,t,1.35*L+.06*fine+.05*hair-1.9*check-.6*crack+.22*ringy*knot,.84-.12*ramp(L,.8,1.3)+.08*crack,bump=.85)
    return name

if __name__=="__main__":
    os.makedirs(OUT,exist_ok=True)
    with ProcessPoolExecutor(5) as p:
        for n in p.map(make_new,NEW): print("made",n)
    show=[]
    for n in NEW:
        c=cv2.imread(f"{OUT}/{n}_c.png"); w=cv2.imread(f"{OUT}/{n}_r.png")[...,0]
        show.append(np.vstack([cv2.resize(c,(512,512),interpolation=cv2.INTER_AREA),cv2.cvtColor(cv2.resize(w,(512,512),interpolation=cv2.INTER_AREA),cv2.COLOR_GRAY2BGR)[:200]]))
    cv2.imwrite(f"{OUT}/new_sheet.jpg",np.hstack(show))
