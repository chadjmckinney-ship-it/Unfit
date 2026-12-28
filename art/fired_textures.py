# Seamless surfaces for the Glass Flats brick set, in the same manner as the kitchen's and the Outpost's.
# All five are generated to the colours of the 2026-12-27 kit sheet (Glass Flats - Building pieces.png).
# Each brick, paver and tile is its own piece of geometry, so these are the surface of one unit, not a wall of them.
# Run: python art/fired_textures.py <any folder> <output folder>, then art/kitchen_bake.gd packs them as the "fired" set.
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kitchen_textures import *
NEW=["kiln","buff","tile","ironstone","mortar"]

def noise(r,s): return unit(smooth(r.standard_normal((N,N)).astype(np.float32),s))

def fired_clay(r,dark,mid,light,scorch,drag,pits):
    # Clay pressed in a mould and fired: sandy, a little open, darker where the fire sat on it
    one=np.ones((N,N,3),np.float32)
    low=fbm(r,150,3); body=fbm(r,34,5,.6); fine=fbm(r,7,4,.62); grit=noise(r,.9); sand=soft(noise(r,1.7),1.5,2.6)
    wire=noise(r,(1.3,55))*soft(fbm(r,90,2),-.6,1.2) # the drag of the wire that cut it
    void=soft(fbm(r,4.2,3,.6),1.55,2.5)*pits; crumb=soft(noise(r,2.6),2.0,2.9)*pits
    v=.55*body+.40*low+.22*fine
    t=mix(one*rgb(dark),one*rgb(mid),ramp(v,-2.3,.2)); t=mix(t,one*rgb(light),ramp(v,.1,2.4))
    burn=soft(fbm(r,60,4,.6)+.35*body,.9,2.5)*scorch; t=mix(t,one*rgb("4a2a26"),burn*.62)
    bloom=soft(fbm(r,85,3)-.4*body,1.0,2.4); t=mix(t,t*.55+one*rgb("d8c3ae")*.45,bloom*.40) # salts drying out of it
    t=t*(1+.055*grit+.03*fine)[...,None]*(1-.42*void)[...,None]*(1-.22*crumb)[...,None]+(.07*sand)[...,None]
    h=.30*body+.16*fine+.07*grit+drag*.16*wire-.75*void-.35*crumb+.10*sand
    return t,h,.90-.05*ramp(v,-1,2)+.05*void

def make_new(name):
    r=np.random.default_rng(NEW.index(name)*113+29)
    one=np.ones((N,N,3),np.float32)
    if name=="kiln":
        t,h,rough=fired_clay(r,"7c3f2a","a45637","c97c58",1.,1.,1.)
        save(name,t,h,rough,bump=1.35)
    elif name=="buff":
        # Pavers: the same clay fired paler, and walked smooth
        t,h,rough=fired_clay(r,"8e6450","b9896f","d8b294",.45,.5,.7)
        tread=soft(fbm(r,120,3),-.2,1.6); t=t*(1+.06*tread)[...,None]
        save(name,t,h*.8,rough-.10*tread,bump=1.1)
    elif name=="tile":
        # Roof tile and insulators: bone-coloured clay under a thin salt glaze, crazed by the heat
        body=fbm(r,60,4,.55); fine=fbm(r,9,4,.6); grit=noise(r,.9)
        f1,f2,who=cells(r,900); craze=1-soft(f2-f1,.0,.035); craze*=soft(fbm(r,70,2),-.2,1.3)
        speck=soft(noise(r,1.5),2.2,3.1); run=soft(fbm(r,(170,12),4,.6),.9,2.6)
        t=mix(one*rgb("c9a688"),one*rgb("ead2b8"),ramp(.7*body+.35*fine,-2.2,2.0))
        t=mix(t,one*rgb("a8755a"),run*.30); t=mix(t,one*rgb("6f4a38"),speck*.55)
        t=t*(1+.03*grit)[...,None]*(1-.30*craze)[...,None]
        save(name,t,.22*body+.10*fine+.03*grit-.55*craze-.3*speck,.58+.12*ramp(-body,-1,2)+.16*craze+.10*run,bump=1.0)
    elif name=="ironstone":
        # Banded blue-black rock with rust in its seams, split and dressed with a chisel
        f1,f2,who=cells(r,300); g1,g2,w2=cells(r,2600); chip=r.standard_normal(2600).astype(np.float32)[w2]
        yy=np.arange(N,dtype=np.float32)[:,None]+22*fbm(r,(240,110),3)+7*fbm(r,40,3)
        band=np.sin(yy*2*np.pi/N*13.)*.6+np.sin(yy*2*np.pi/N*31.+fbm(r,120,2))*.4
        low=fbm(r,80,3); mid=fbm(r,16,5,.62); grit=noise(r,.9); pit=soft(fbm(r,3.4,3),1.7,2.9)
        seam=soft(band+.35*mid,.95,1.25)*soft(fbm(r,70,3),-.3,1.2)
        h=.30*low+.36*mid+.34*smooth(chip,2.2)*soft(g2-g1,0,.2)+.26*r.standard_normal(300).astype(np.float32)[who]*soft(f2-f1,0,.12)+.10*band+.05*grit-.45*pit
        v=.50*unit(h)+.30*mid+.30*band
        t=mix(one*rgb("23262e"),one*rgb("4b4f5b"),ramp(v,-2.2,2.2))
        t=mix(t,one*rgb("5f6470"),.30*soft(fbm(r,55,4),.5,1.9))
        t=mix(t,one*rgb("7a3e22")*(1+.25*mid)[...,None],seam*.78)
        t=t*(1+.06*grit)[...,None]*(1-.30*pit)[...,None]
        save(name,t,h,.80-.07*ramp(v,-1,2)+.12*seam,.10*(1-seam),bump=1.3)
    elif name=="mortar":
        # Lime and pan sand, struck off a little shy of the brick
        body=fbm(r,40,4,.6); grit=noise(r,1.0); coarse=noise(r,2.4); stone=soft(noise(r,3.3),1.7,2.6); pit=soft(noise(r,1.8),1.9,2.9)
        t=mix(one*rgb("7d7167"),one*rgb("ab9d8d"),ramp(.6*body+.35*coarse,-2.2,2.2))
        t=mix(t,one*rgb("c1b6a6"),stone*.5)
        t=t*(1+.07*grit)[...,None]*(1-.35*pit)[...,None]
        save(name,t,.25*body+.22*coarse+.10*grit+.30*stone-.55*pit,.95,bump=1.5)
    return name

if __name__=="__main__":
    os.makedirs(OUT,exist_ok=True)
    with ProcessPoolExecutor(5) as p:
        for n in p.map(make_new,NEW): print("made",n)
    show=[cv2.resize(cv2.imread(f"{OUT}/{n}_c.png"),(512,512),interpolation=cv2.INTER_AREA) for n in NEW]
    cv2.imwrite(f"{OUT}/fired_sheet.jpg",np.hstack(show))
