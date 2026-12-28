# Builds the escape pod: 12, standing on its three legs with the hatch shut, and 07, the one that came down
# hard. Paint comes from escape_pod_skin.py. Both share escape_pod_shape.py.
# Run: blender -b --python art/escape_pod.py -- <folder>, then art/bake_escape_pod.gd.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,json,struct,time; from mathutils.bvhtree import BVHTree; from mathutils import Vector; from escape_pod_shape import *
OUT=sys.argv[sys.argv.index('--')+1]; V=lambda *a: np.array(a,float); clock=time.time()
def unit(a): return a/(np.linalg.norm(a,axis=-1,keepdims=True)+1e-12)
PAINT,GLASS,LAMP,BEACON,GLOW=0,1,2,3,4
class Kit:
    def __init__(s): s.P=[];s.U=[];s.C=[];s.K=[];s.F=[];s.n=0; s.rng=np.random.default_rng(12); s.lo=False; s.solid=True; s.S=[]
    def add(s,P,U,F,tint=1.,kind=PAINT):
        P=np.asarray(P,float).reshape(-1,3); n=len(P); F=np.asarray(F,int).reshape(-1,3); t=np.broadcast_to(np.asarray(tint,float).reshape(-1,1) if np.ndim(tint)==1 and len(np.atleast_1d(tint))==n else np.asarray(tint,float).reshape(1,-1),(n,3)) if np.ndim(tint)<2 else tint
        s.P.append(P); s.U.append(np.asarray(U,float).reshape(-1,2)); s.C.append(np.array(t)); s.K.append(np.full(n,float(kind))); s.F.append(F+s.n); s.n+=n
        if s.solid: s.S.append(P[F].reshape(-1,3))
    def patch(s,name,a,b):
        # Metres on a plain patch, dropped at a random spot where the whole piece fits
        x0,y0,w,h=PATCH[name]; a,b=a-a.min(),b-b.min(); k=min(DENSE,(w-8)/max(a.max(),1e-6),(h-8)/max(b.max(),1e-6)); A,B=a*k,b*k; ox,oy=x0+4+s.rng.random()*(w-8-A.max()),y0+4+s.rng.random()*(h-8-B.max()); return np.stack([(A+ox)/W,(B+oy)/H],-1)
    def loft(s,rings,mat='steel',cap0=False,cap1=True,tint=1.,rub=None,kind=PAINT,uv=None,closed=True):
        # Skin over rings of the same length. Each ring is Nx3 and runs anticlockwise seen from the side it faces
        R=[np.asarray(r,float) for r in rings]; m=len(R[0]); mm=m+1 if closed else m; Q=[np.concatenate([r,r[:1]]) if closed else r for r in R]
        across=max(Q,key=lambda q:np.linalg.norm(np.diff(q,axis=0),axis=1).sum()); a=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(across,axis=0),axis=1))]); up=np.concatenate([[0],np.cumsum([np.linalg.norm(q1-q0,axis=1).mean() for q0,q1 in zip(Q,Q[1:])])])
        F=[]
        for i in range(len(Q)-1):
            for j in range(mm-1): p=i*mm+j; F+=[(p,p+1,p+mm+1),(p,p+mm+1,p+mm)]
        base=np.asarray(tint,float); T=[np.broadcast_to(base*(1. if rub is None else rub[i]),(mm,3)) for i in range(len(Q))]
        if uv is None: U=s.patch(mat,np.tile(a,len(Q)),np.repeat(up,mm))
        else: U=np.concatenate([uv(i,np.concatenate([np.arange(m),[0]]) if closed else np.arange(m)) for i in range(len(Q))])
        s.add(np.concatenate(Q),U,F,np.concatenate(T),kind)
        for on,i in ((cap0,0),(cap1,-1)):
            if not on: continue
            r=R[i]; c=r.mean(0); X=unit(r[0]-c); N=unit(np.cross(r-c,np.roll(r,-1,0)-c).sum(0)); Y=np.cross(N,X); u2=s.patch(mat,np.append((r-c)@X,0),np.append((r-c)@Y,0)) if uv is None else np.concatenate([uv(i,np.arange(m)),uv(i,np.arange(m)).mean(0)[None]])
            f=[(m,j,(j+1)%m) for j in range(m)] if on and i==-1 else [(m,(j+1)%m,j) for j in range(m)]
            s.add(np.vstack([r,c]),u2,f,base*(1. if rub is None else rub[i]),kind)
def frame(o,x,y): x=unit(V(*x)); z=unit(np.cross(x,V(*y))); y=np.cross(z,x); return np.array([x,y,z]),V(*o)
def box(k,o,x,y,size,b=.008,mat='steel',tint=1.,taper=1.,rub=1.22):
    # Middle, sideways, up, and size across, up and out. Chamfered, with the chamfers rubbed bright
    B,o=frame(o,x,y); w,h,d=np.array(size)/2; b=min(b,w*.45,h*.45,d*.45)
    def ring(z,i,q=1.): a,c=w*q-i,h*q-i; return np.array([(a,-c+b,z),(a,c-b,z),(a-b,c,z),(-a+b,c,z),(-a,c-b,z),(-a,-c+b,z),(-a+b,-c,z),(a-b,-c,z)])@B+o
    k.loft([ring(-d,b),ring(-d+b,0),ring(d-b,0,taper),ring(d,b,taper)],mat,True,True,tint,[rub,1,1,rub])
def turn(k,line,o,axis,n=20,mat='steel',tint=1.,cap0=True,cap1=True,kind=PAINT,spin=0.,rub=None):
    z=unit(V(*axis)); x=unit(np.cross(z,V(.31,.2,.93))); y=np.cross(z,x); a=np.arange(n)*2*np.pi/n+spin; dirs=np.cos(a)[:,None]*x+np.sin(a)[:,None]*y; k.loft([V(*o)+z*h+dirs*max(r,.0006) for r,h in line],mat,cap0,cap1,tint,rub,kind)
def tube(k,pts,r,n=9,mat='steel',tint=1.,soft=5):
    p=np.asarray(pts,float)
    if soft and len(p)>2:
        q=np.concatenate([[2*p[0]-p[1]],p,[2*p[-1]-p[-2]]]); out=[]
        for i in range(1,len(q)-2):
            for t in np.arange(soft)/soft: a,b,c,d=q[i-1:i+3]; out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
        p=np.array(out+[p[-1]])
    t=unit(np.gradient(p,axis=0)); u=unit(np.cross(t[0],V(.3,.9,.2))); rings=[]
    for i in range(len(p)): u=unit(u-t[i]*(u@t[i])); v=np.cross(t[i],u); a=np.arange(n)*2*np.pi/n; rings.append(p[i]+r*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*v))
    k.loft(rings,mat,True,True,tint)
def bolt(k,o,out,r=.017,h=.011,n=6): turn(k,[(r,-.01),(r,h*.6),(r*.72,h)],o,out,n,'steel',.95)
# ---- places on the hull ----
def at(th,s,lift=0.):
    r=r_s(s); nr,ny=lean(s); return np.stack([(r+nr*lift)*np.sin(th),y_s(s)+ny*lift,(r+nr*lift)*np.cos(th)],-1)
def spot(deg,y):
    # A flat bench laid against the hull: its middle, and its sideways, up and outward directions
    th=np.radians(deg); s=s_y(y); nr,ny=lean(s); out=V(nr*np.sin(th),ny,nr*np.cos(th)); side=V(np.cos(th),0,-np.sin(th)); return at(th,s),side,np.cross(out,side),out
def around(deg,y):
    th0=np.radians(deg); s0=s_y(y); r0=r_s(s0); return lambda q,lift: at(th0+q[:,0]/r0,s0+q[:,1],np.asarray(lift,float))
def ahead(q,lift):
    # Hatch space: straight ahead onto the hull, then out from it
    x,y=q[:,0],q[:,1]; s=s_y(y); r=r_s(s); th=np.arcsin(np.clip(x/r,-.98,.98)); return at(th,s,lift)
def rounded(b,seg=7,grow=0.):
    cx,cy,hw,hh,q=b; hw+=grow; hh+=grow; q=max(q+grow,.004); out=[]
    for sx,sy,a0 in ((1,-1,-90),(1,1,0),(-1,1,90),(-1,-1,180)): out+=[(cx+sx*(hw-q)+q*np.cos(np.radians(a)),cy+sy*(hh-q)+q*np.sin(np.radians(a))) for a in np.linspace(a0,a0+90,seg)]
    return np.array(out)
def long_sides(p,gap=.13):
    # Extra points along the straights, so a long plate can follow the hull
    out=[]
    for a,b in zip(p,np.roll(p,-1,0)): n=max(1,int(np.ceil(np.linalg.norm(b-a)/gap))); out+=[a+(b-a)*i/n for i in range(n)]
    return np.array(out)
def sides(p,n): return np.concatenate([a+(b-a)*np.arange(n)[:,None]/n for a,b in zip(p,np.roll(p,-1,0))])
def hatch_uv(polys): return lambda i,j: uv_door(polys[i][j,0],polys[i][j,1])
def plate(k,put,polys,lifts,mat=None,cap=True,tint=1.,rub=None,kind=PAINT):
    # Rings on the hull. Without a mat they take their paint from the hatch picture
    k.loft([put(p,l) for p,l in zip(polys,lifts)],mat or 'cream',False,cap,tint,rub,kind,None if mat else hatch_uv(polys))
def fill(k,put,poly,lift,steps=(.8,.55,.28,.02),mat=None,tint=1.,kind=PAINT,mid=None):
    c=poly.mean(0) if mid is None else np.array(mid); polys=[poly]+[c+(poly-c)*t for t in steps]; plate(k,put,polys,[lift]*len(polys) if np.isscalar(lift) else lift,mat,True,tint,None,kind)

def hull(k,hole):
    n,ys=160,np.concatenate([np.linspace(0,s_y(SKIRT-.012),16),np.linspace(s_y(SKIRT+.006),LONG,46)]); th=np.linspace(-np.pi,np.pi,n+1); T,S=np.meshgrid(th,ys); y=y_s(S); lift=np.where(y<SKIRT-.004,.026,0.)*step(0,.3,y); P=at(T.ravel(),S.ravel(),lift.ravel()); U=uv_hull(T.ravel(),S.ravel()); U[:,1]=np.clip(U[:,1],.5/H,(HULL-.5)/H); w=n+1; F=[]
    q=P.reshape(-1,w,3); inside=(np.abs(q[...,0])<.56)&(np.abs(q[...,1]-1.685)<1.02)&(q[...,2]>0)
    for i in range(len(ys)-1):
        for j in range(n):
            if inside[i,j] and inside[i+1,j+1] and inside[i,j+1] and inside[i+1,j]: continue
            p=i*w+j; F+=[(p,p+1,p+w+1),(p,p+w+1,p+w)]
    k.add(P,U,F)
def step(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)

def door_frame(k):
    # Same number of points on every ring, matched corner to corner
    ring=lambda b,g=0.: _match(b,g)
    rows=[(ring(FRAME,0),-.03),(ring(FRAME,0),.034),(ring(FRAME,-.012),.048),(ring(FRAME,-.05),.054),(ring(MOUTH,.05),.060),(ring(MOUTH,.040),.048),(ring(MOUTH,.022),.048),(ring(MOUTH,.012),.056),(ring(MOUTH,.002),.046),(ring(MOUTH,0),-.062),(ring(MOUTH,-.075),-.064),(ring(MOUTH,-.076),-.11)]
    plate(k,ahead,[r[0] for r in rows],[r[1] for r in rows],None,False,1.,[.62,.70,.80,.84,.86,.62,.62,.86,.8,.34,.24,.18])
def _match(b,g):
    cx,cy,hw,hh,q=b; hw+=g; hh+=g; q=max(q+g,.004); out=[]
    for (sx,sy,a0),(nx,ny) in zip(((1,-1,-90),(1,1,0),(-1,1,90),(-1,-1,180)),((0,1),(-1,0),(0,-1),(1,0))):
        c=[(cx+sx*(hw-q)+q*np.cos(np.radians(a)),cy+sy*(hh-q)+q*np.sin(np.radians(a))) for a in np.linspace(a0,a0+90,9)]; out+=c; e=np.array(c[-1]); L=2*((hh if ny else hw)-q); m=12 if ny else 5; out+=[tuple(e+np.array((nx,ny))*L*i/m) for i in range(1,m)]
    return np.array(out)
def hatch(k,put):
    ring=_match; rows=[(ring(HATCH,-.004),-.05),(ring(HATCH,0),.028),(ring(HATCH,-.010),.040),(ring(HATCH,-.044),.040),(ring(HATCH,-.052),.046),(ring(HATCH,-.075),.050)]; hole=ring(SLOT,.052)
    # Panel from the raised lip in to the window's surround
    inner=rows[-1][0]; m=[inner+(hole-inner)*t for t in (.09,.28,.52,.76,1.)]
    plate(k,put,[r[0] for r in rows]+m,[r[1] for r in rows]+[.050]*5,None,False,1.,[.5,1.,1.14,1.,1.08,1.]+[1.]*5)
    glass=ring(SLOT,0); plate(k,put,[hole,ring(SLOT,.050),ring(SLOT,.040),ring(SLOT,.012),ring(SLOT,.004),glass],[.046,.066,.072,.072,.062,.044],'steel',False,1.05,[1,1.2,1.1,1.1,1,.6]); fill(k,put,glass,.047,(.6,.2,.02),'dark',1.,GLASS)
    back=ring(HATCH,-.004); fill(k,lambda q,l: put(q,l),back[::-1],-.05,(.7,.4,.02),'dark',.6)
def clamp(k,put,x,y,w,h,turned=0.):
    b=rounded((0,0,w/2,h/2,.012),3); r=np.array([[np.cos(turned),np.sin(turned)],[-np.sin(turned),np.cos(turned)]]); f=lambda q,l: put(q@r+[x,y],l); plate(k,f,[b,b,rounded((0,0,w/2-.008,h/2-.008,.01),3)],[.03,.072,.080],'steel',True,1.05,[1,1,1.25]); c=rounded((0,.004,w*.30,h*.22,.008),3); plate(k,f,[c,c],[.079,.088],'steel',True,.8)
def hinge(k,put,y,torn=False):
    for x,w in ((-.555,.10),(-.425,.10)):
        if torn and x>-.5: continue
        b=rounded((x,y,w/2,.085,.012),3); plate(k,ahead if x<-.5 else put,[b,b,rounded((x,y,w/2-.007,.078,.01),3)],[.03,.074,.080],'steel',True,1.05,[1,1,1.25])
        for dy in (-.05,.05): p=ahead(V(x-.012 if x<-.5 else x+.012,y+dy)[None],.080)[0] if x<-.5 else put(V(x+.012,y+dy)[None],.080)[0]; bolt(k,p,unit(ahead(V(x,y)[None],1.)[0]-ahead(V(x,y)[None],0.)[0]),.012,.009)
    a,b=ahead(V(-.492,y-.088)[None],.078)[0],ahead(V(-.492,y+.088)[None],.078)[0]; turn(k,[(.024,0),(.027,.006),(.027,.056),(.022,.060),(.022,.064),(.027,.068),(.027,.112),(.022,.116),(.022,.120),(.027,.124),(.027,.170),(.024,.176)],a,b-a,12)
def latch(k,put):
    x,y=.40,1.66; b=rounded((x,y,.052,.17,.012),3); plate(k,put,[b,b,rounded((x,y,.045,.163,.01),3)],[.03,.062,.069],'steel',True,.92,[1,1,1.2])
    b=rounded((x+.02,y,.155,.078,.022),4); plate(k,put,[b,b,rounded((x+.02,y,.146,.069,.018),4),rounded((x+.02,y,.128,.052,.012),4)],[.05,.098,.108,.108],'steel',True,1.08,[1,1,1.25,1.05])
    c=rounded((x-.045,y,.050,.030,.012),3); plate(k,put,[c,c],[.1085,.110],'dark',True,.4); c=rounded((x-.035,y,.022,.016,.006),3); plate(k,put,[c,c],[.10,.121],'steel',True,1.25)
    c=rounded((x+.115,y,.022,.082,.008),3); plate(k,put,[c,c,rounded((x+.115,y,.016,.076,.006),3)],[.09,.120,.126],'steel',True,1.1,[1,1,1.2])
    for dy in (-.135,.135): p=put(V(x,y+dy)[None],.068)[0]; bolt(k,p,unit(put(V(x,y+dy)[None],1.)[0]-put(V(x,y+dy)[None],0.)[0]),.013,.01)
def handle(k,name,torn=0.):
    deg,y,hw,hh=FIT[name]; big=hh>.25; o,x,u,out=spot(deg,y); put=around(deg,y); b=rounded((0,0,hw,hh,.03),4); plate(k,put,[b,b,rounded((0,0,hw-.012,hh-.012,.02),4)],[-.01,.010,.012],'cream',False,.92,[1,1,1.1]); b2=rounded((0,0,hw-.012,hh-.012,.02),4); fill(k,put,b2,.003,(.5,.04),'dark',.75)
    L=hh-(.052 if big else .045); d=.085 if big else .06; r=.0205 if big else .015
    e=[put(V(0,s*L)[None],.0)[0] for s in (-1,1)]; f=[put(V(0,s*L)[None],d)[0] for s in (-1,1)]; g=[put(V(0,s*(L-.05))[None],d+.006)[0] for s in (-1,1)]; m=put(V(torn,0)[None],d+.008)[0]
    tube(k,[e[0],f[0]*.75+e[0]*.25,g[0],m,g[1],f[1]*.75+e[1]*.25,e[1]],r,10,'steel',1.12); 
    for q in e: turn(k,[(r*2.,-.01),(r*2.,.012),(r*1.5,.019)],q,out,12)
def lights(k):
    n=6; outer=np.array(HOOD[::-1] if 0 else HOOD); c=outer.mean(0); poly=long_sides(outer,.09); near=lambda t,dy=0.: c+(poly-c)*t+[0,dy]
    top=lambda q: .034+.068*step(3.05,2.86,q[:,1])
    P=[near(1.09),near(1.08),near(1.04),near(.98),near(.90),near(.87)]; plate(k,ahead,P,[-.02,.02,top(P[2])+.008,top(P[3])+.016,top(P[4])+.012,top(P[5])-.006],'steel',False,.95,[.8,1,1.2,1.25,1.1,.8]); q=near(.87); fill(k,ahead,q,[top(q)-.006]+[top(c+(q-c)*t)-.006 for t in (.75,.5,.25,.02)],(.75,.5,.25,.02),None,.9)
    for x in (-.215,0.,.215):
        q=V(x,2.865)[None]; o=ahead(q,float(top(q)[0])-.010)[0]; a=unit(ahead(q,1.)[0]-ahead(q,0.)[0]); a=unit(a-V(0,.42,0)*0); turn(k,[(.072,-.012),(.072,.012),(.064,.022),(.053,.022),(.050,.008)],o,a,20,'steel',1.02,False,False); turn(k,[(.050,.008),(.047,.016),(.036,.024),(.018,.029),(.001,.030)],o,a,18,'steel',1.,False,True,LAMP)
def straps(k):
    for side in STRAPS:
        n=22; rings=[]; T=np.linspace(0,1,n); path=[strap(side,t) for t in T]; arch=lambda t: .028+.105*step(.0,.10,t)*step(.30,.17,t)
        c=np.array([at(a,s,arch(t)) for t,(a,s) in zip(T,path)]); base=np.array([at(a,s,0.) for a,s in path]); up=unit(np.gradient(c,axis=0)); out=unit(np.array([at(a,s,1.) for a,s in path])-base); lat=unit(np.cross(up,out)); w=np.where(T>.93,.066,.050)+.012*step(.24,.12,T); d=np.full(n,.034)
        for i in range(n):
            x,z=lat[i],unit(np.cross(lat[i],up[i])); z=z*np.sign(z@out[i]); a,b,e=w[i],d[i],.012; rings.append(np.array([(a,-b),(a,b-e),(a-e,b),(-a+e,b),(-a,b-e),(-a,-b)])@np.array([x,z])+c[i])
        turned=np.linalg.det(np.array([lat[0],unit(np.cross(lat[0],up[0]))*np.sign(np.cross(lat[0],up[0])@out[0]),up[0]]))<0; k.loft([r[::-1] for r in rings] if turned else rings,'steel',True,True,.93)
        for t in (.955,.86,.40): a,s=strap(side,t); o=at(a,s,arch(t)+.033); bolt(k,o,unit(at(a,s,1.)-at(a,s,0.)),.016 if t>.9 else .012)
        a,s=strap(side,.15); o=at(a,s,.045); nout=unit(at(a,s,1.)-at(a,s,0.)); box(k,o,lat[3],up[3],(.17,.26,.08),.014,'dark',.85); a0,s0=strap(side,.02); o=at(a0,s0,.055); turn(k,[(.040,-.085),(.046,-.078),(.046,.078),(.040,.085)],o,lat[1],14,'steel',1.); turn(k,[(.026,-.098),(.030,-.092),(.030,.092),(.026,.098)],o,lat[1],10,'steel',.8)
def crown(k):
    y=3.285; turn(k,[(.47,-.01),(.485,.02),(.475,.046),(.43,.062),(.405,.066),(.395,.060),(.385,.060),(.375,.072),(.30,.103),(.20,.124),(.10,.134),(.001,.137)],(0,y,0),(0,1,0),40,'steel',.98,False,True); 
    for i in range(12): a=i*np.pi/6+.2; bolt(k,V(.445*np.sin(a),y+.055,.445*np.cos(a)),(0.25*np.sin(a),1,.25*np.cos(a)),.014)
    for a in np.radians([0,120,240]): o=V(.62*np.sin(a),r_and(.62),.62*np.cos(a)); th=a; box(k,at(th,s_y(3.215),.016),(np.cos(a),0,-np.sin(a)),at(th,s_y(3.25))-at(th,s_y(3.18)),(.055,.10,.04),.008,'steel',.9)
def r_and(r): return 3.2
def antenna(k):
    o=at(np.radians(78),s_y(3.13)); f=o-V(0,.03,0); turn(k,[(.085,0),(.085,.055),(.070,.070),(.070,.10),(.062,.115),(.062,.19),(.070,.20),(.070,.225),(.045,.24),(.040,.36),(.048,.368),(.048,.40),(.030,.412),(.028,.54),(.036,.548),(.036,.575),(.024,.585),(.023,.68),(.044,.70),(.044,.735),(.037,.74)],f,(0,1,0),16,'steel',.95)
    t=f+V(0,.74,0); turn(k,[(.036,0),(.036,.092),(.030,.112),(.016,.124),(.001,.128)],t,(0,1,0),14,'steel',1.,False,True,BEACON); return t+V(0,.06,0)
def port(k,name):
    deg,y,hw,hh=FIT[name]; put=around(deg,y); q=np.array([(-hw*1.05,-hh),(hw*1.05,-hh),(hw*.72,hh),(-hw*.72,hh)]); b=lambda g: sides(q*(1+g/np.array([hw,hh])),5); plate(k,put,[b(.05),b(.05),b(.04),b(.008),b(0)],[-.02,.030,.040,.040,-.02+.026],'steel',False,.95,[1,1,1.2,1.1,.6]); fill(k,put,b(0),.004,(.6,.25,.02),'dark',.8,GLASS); m=np.array([(-hw*.95,-.017),(hw*.95,-.017),(hw*.95,.017),(-hw*.95,.017)]); m=long_sides(m,.12); plate(k,put,[m,m],[0.,.034],'steel',True,.9)
def vent(k):
    deg,y,hw,hh=FIT['vent']; put=around(deg,y); r=lambda g: rounded((0,0,hw+g,hh+g,max(.03+g,.008)),4); plate(k,put,[r(.03),r(.03),r(.02),r(.0),r(-.004)],[-.01,.024,.034,.034,-.004],'cream',False,.9,[1,1,1.15,1.05,.6]); fill(k,put,r(-.004),.002,(.5,.03),'dark',.3)
    for i in range(6): o=put(V(0,-hh+.022+i*(2*hh-.044)/5)[None],.012)[0]; _,x,u,out=spot(deg,y); tilt_=unit(u*.75+out*.66); box(k,o,x,tilt_,(hw*2-.012,.036,.008),.003,'steel',.85)
def bottles(k):
    deg=49; y0=1.10; put=around(deg,1.33); _,x,u,out=spot(deg,1.33); tops=[]
    for a in (-.085,.085):
        o=put(V(a,-.235)[None],.105)[0]; turn(k,[(.040,-.02),(.066,.0),(.072,.018),(.072,.052),(.066,.056)],o,u,20,'steel',.62,True,False); turn(k,[(.066,.056),(.066,.345)],o,u,20,'cream',V(1.02,.86,.56),False,False); turn(k,[(.066,.345),(.073,.349),(.073,.385),(.062,.40),(.040,.425),(.034,.430),(.034,.455),(.040,.458),(.040,.480),(.028,.490)],o,u,20,'steel',.66,False,True); tops.append(o)
        for h in (.09,.31): turn(k,[(.0675,h),(.078,h+.004),(.078,h+.026),(.0675,h+.03)],o,u,20,'steel',.75,False,False)
    c=put(V(0,.0)[None],.05)[0]
    for h in (-.13,.09): box(k,put(V(0,h)[None],.055)[0],x,u,(.30,.045,.05),.008,'steel',.6)
    l=tops[0]; tube(k,[l+u*.40-x*.05,l+u*.395-x*.10+out*.0,l+u*.36-x*.135,l+u*.20-x*.14,l+u*.0-x*.14-out*.02,l-u*.14-x*.14-out*.04],.021,10,'steel',.62); b=l-u*.17-x*.14-out*.055; box(k,b,x,u,(.07,.13,.09),.012,'steel',.65); box(k,l+u*.04-x*.14-out*.045,x,u,(.062,.05,.09),.01,'steel',.7)
def placard(k):
    deg,y,hw,hh=FIT['plate_l']; put=around(deg,y); b=rounded((0,0,hw,hh,.01),3); plate(k,put,[b,b,rounded((0,0,hw-.006,hh-.006,.008),3)],[-.01,.007,.010],'cream',True,.86,[1,1,1.2]); c=rounded((0,.02,hw*.55,hh*.5,.006),3); plate(k,put,[c,c],[.0105,.013],'steel',True,.7)

def leg(k,deg,hip,knee,ankle,foot=None,ground=V(0,1,0),side=None):
    a=np.radians(deg); T=V(np.cos(a),0,-np.sin(a)) if side is None else unit(side); O=V(np.sin(a),0,np.cos(a)); s0=s_y(.60); b=at(a,s0)
    # Bracket: a shoe on the hull and two cheeks round the roller
    box(k,at(a,s_y(.57),.02),T,at(a,s_y(.70))-at(a,s_y(.45)),(.40,.36,.10),.02,'dark',1.)
    for s in (-1,1):
        q=np.array([b-V(0,.16,0)-O*.03,hip-V(0,.075,0)+O*.0,hip+O*.082,hip+V(0,.085,0),b+V(0,.12,0)-O*.02]); c=q+T*(.125*s-.02); d=q+T*(.125*s+.02); k.loft([c,d],'steel',True,True,.92) if np.cross(q[1]-q[0],q[2]-q[1])@T>0 else k.loft([c[::-1],d[::-1]],'steel',True,True,.92)
    turn(k,[(.074,-.185),(.088,-.178),(.088,-.15),(.080,-.146),(.080,.146),(.088,.15),(.088,.178),(.074,.185)],hip,T,18,'steel',.98); turn(k,[(.034,-.200),(.040,-.194),(.040,.194),(.034,.200)],hip,T,10,'steel',1.15)
    d=unit(knee-hip); L=np.linalg.norm(knee-hip); n=unit(np.cross(T,d)); n=n*np.sign(n@O) if abs(n@O)>.05 else n
    # Painted thigh over a dark sleeve, then the ram, ankle and foot
    box(k,hip+d*(L*.54),T,d,(.215,L*.86,.135),.026,'cream',V(.80,.79,.79)); box(k,hip+d*(L*.50)-n*.085,T,d,(.15,L*.80,.08),.012,'dark',1.1); box(k,hip+d*(L*.56)+n*.062,T,d,(.10,L*.50,.03),.010,'steel',.95); box(k,hip+d*(L*.90)+n*.004,T,d,(.235,.095,.155),.016,'steel',1.); 
    for s in (-1,1): bolt(k,hip+d*(L*.90)+T*.117*s,T*s,.022,.012,10)
    if ankle is None: 
        for q,e in ((V(0,0,0),.10),(T*.04+n*.02,.17),(-T*.045,.13)): tube(k,[knee-d*.06+q,knee+d*e+q+n*.02*e/.1],.022,7,'steel',.9,0)
        return
    d2=unit(ankle-knee); L2=np.linalg.norm(ankle-knee); n2=unit(np.cross(T,d2)); n2=n2*np.sign(n2@O) if abs(n2@O)>.05 else n2
    box(k,knee+d2*(L2*.36),T,d2,(.155,L2*.92,.10),.016,'steel',.95); box(k,knee+d2*(L2*.18),T,d2,(.19,.11,.13),.016,'cream',V(.80,.79,.79)); tube(k,[knee-d*L*.35-n*.125,ankle-d2*.05-n2*.055],.017,8,'steel',1.2,0); box(k,ankle-d2*.075,T,d2,(.175,.08,.135),.012,'steel',.9)
    turn(k,[(.060,-.135),(.070,-.128),(.070,.128),(.060,.135)],ankle,T,16,'steel',.95); turn(k,[(.028,-.148),(.033,-.142),(.033,.142),(.028,.148)],ankle,T,10,'steel',1.15); G=unit(ground); f=foot; X=unit(np.cross(T,G))
    for s in (-1,1): box(k,ankle*.6+f*.4+T*.085*s+G*.03,T,G,(.03,.13,.13),.008,'steel',.9)
    turn(k,[(.36,-.10),(.40,-.025),(.40,.018),(.375,.036),(.17,.082),(.14,.096),(.14,.108),(.10,.114)],f,G,8,'steel',1.02,True,True,PAINT,np.pi/8,[.9,1,1.1,1.18,1.05,1.12,1.1,1])
def inside(k):
    # What shows through the gap: a dark liner, ribs, a floor, racks and lit canisters
    n=28; th=np.linspace(0,2*np.pi,n+1); ys=np.linspace(.62,3.1,9); rows=[np.stack([(r_y(y)-.16)*np.sin(th),np.full(n+1,y),(r_y(y)-.16)*np.cos(th)],1) for y in ys]; q=np.stack(rows); w=n+1; F=[]
    for i in range(8):
        for j in range(n):
            if np.cos(th[j])>.80: continue
            p=i*w+j; F+=[(p,p+w+1,p+1),(p,p+w,p+w+1)]
    k.add(q.reshape(-1,3),k.patch('dark',np.tile(th*.5,9),np.repeat(ys*.4,w)),F,.55); turn(k,[(1.24,0),(1.24,.05),(1.2,.06)],(0,.64,0),(0,1,0),24,'dark',.8,False,True)
    for x,z,h in ((-.62,-.45,1.5),(.62,-.45,1.5),(0,-.85,1.7),(.70,.35,1.1),(-.2,-.55,.8)): box(k,V(x,.70+h/2,z),(1,0,0),(0,1,0),(.42,h,.36),.03,'steel',.62)
    for x,y,z in ((.50,1.02,.52),(.62,1.02,.52),(.34,1.30,-.22),(.50,1.62,-.22),(.05,1.15,-.62),(.28,.84,.30),(.10,.80,.42),(.52,1.95,-.22)): turn(k,[(.05,0),(.05,.02),(.042,.024)],(x,y,z),(0,1,0),12,'steel',.8,True,False); turn(k,[(.040,.024),(.040,.15),(.03,.165)],(x,y,z),(0,1,0),12,'steel',1.,False,True,GLOW); turn(k,[(.046,.16),(.046,.19),(.03,.2)],(x,y,z),(0,1,0),12,'steel',.8)
    for p in ([(.75,.7,.62),(.70,1.3,.66),(.60,1.9,.50),(.3,2.4,.3)],[(.42,.7,.60),(.44,1.1,.62),(.60,1.5,.55),(.62,2.2,.3)],[(-.1,.72,.5),(.2,.76,.62),(.45,.74,.55)]): tube(k,[V(*q) for q in p],.026,8,'steel',.75)

def shared(k,torn=False):
    hull(k,torn); door_frame(k); lights(k); straps(k); crown(k); top=antenna(k); port(k,'port_l'); port(k,'port_r'); vent(k); placard(k)
    for h in ('handle_l','handle_r','low_l','low_r'): handle(k,h)
    return top
def whole():
    k=Kit(); top=shared(k); hatch(k,ahead); clamp(k,ahead,0.,2.60,.115,.10); clamp(k,ahead,0.,.785,.125,.11); hinge(k,ahead,2.16); hinge(k,ahead,1.17); latch(k,ahead); bottles(k); floor=-.32
    for deg in LEGS:
        a=np.radians(deg); O=V(np.sin(a),0,np.cos(a)); leg(k,deg,O*1.50+V(0,.50,0),O*1.70+V(0,.10,0),O*1.90+V(0,floor+.145,0),O*1.93+V(0,floor+.02,0))
    return k,top,V(0,-floor,0),np.eye(3)
def bent(q,l):
    # The hatch twisted on its top corner, its foot kicked out and crumpled
    x,y=q[:,0],q[:,1]; low=step(2.35,.75,y); a=-.195; dx,dy=x-.36,y-2.46; X=dx*np.cos(a)-dy*np.sin(a)+.36+.03*low; Y=dx*np.sin(a)+dy*np.cos(a)+2.46
    fold=lambda px,py,ang,wide,h: h*np.exp(-((((x-px)*np.sin(ang)-(y-py)*np.cos(ang))/wide)**2))*np.exp(-(((x-px)*np.cos(ang)+(y-py)*np.sin(ang))/.34)**2)
    kick=.055+.13*low*step(-.7,.45,-x+.0)+.05*low+fold(-.18,1.16,.72,.030,.040)+fold(-.26,1.0,.60,.028,-.034)+fold(-.10,.90,.35,.026,.034)+fold(-.34,.86,.9,.03,.038)+fold(.18,.84,.25,.024,.026); return ahead(np.stack([X,np.maximum(Y,.52)],1),l+kick)
def wrecked():
    k=Kit(); shared(k,True); k.solid=False; inside(k); k.solid=True; hatch(k,bent); clamp(k,bent,0.,2.60,.115,.10,.2); hinge(k,bent,2.16,True); hinge(k,bent,1.17,True); latch(k,bent); q=lambda p,l: bent(p,l); b=rounded((.49,2.18,.075,.085,.012),3); plate(k,q,[b,b,rounded((.49,2.18,.068,.078,.01),3)],[.03,.074,.080],'steel',True,1.05,[1,1,1.25]); clamp(k,ahead,.565,2.20,.10,.15)
    # Leaning, sunk in the ground
    a,b=-.27,.045; Rz=np.array([(np.cos(a),-np.sin(a),0),(np.sin(a),np.cos(a),0),(0,0,1)]); Rx=np.array([(1,0,0),(0,np.cos(b),-np.sin(b)),(0,np.sin(b),np.cos(b))]); M=Rz@Rx; sink=V(0,.0,0); back=lambda p: (V(*p)-sink)@M; up=V(0,1,0)@M
    for deg,out,far in ((-62,1.98,1),(128,1.92,1)):
        t=np.radians(deg); O=V(np.sin(t),0,np.cos(t)); hip=O*1.50+V(0,.50,0); g=M@hip+sink; w=unit(V(g[0],0,g[2])); f=w*(np.linalg.norm(V(g[0],0,g[2]))+.62)+V(0,.03,0); T=unit(np.cross(V(0,1,0),w)); an=f+V(0,.125,0)-w*.03; kn=(g*.52+an*.48)+w*.03+V(0,.05,0); leg(k,deg,hip,back(kn),back(an),back(f),up,T@M)
    t=np.radians(44); O=V(np.sin(t),0,np.cos(t)); hip=O*1.50+V(0,.50,0); g=M@hip+sink; w=unit(V(g[0]*.25,0,g[2])); kn=V(g[0]-.36,.10,g[2]+.62); leg(k,44,hip,back(kn),None,side=unit(np.cross(V(0,1,0),kn-g))@M)
    top=at(np.radians(78),s_y(3.13))+V(0,.77,0); return k,top,sink,M
def mound(seed=5):
    # Earth thrown up round the hull, higher in front where it stopped, with clods in it
    r=np.random.default_rng(seed); n,m=150,36; th=np.linspace(0,2*np.pi,n+1); P=[]; box_=r.uniform(-1,1,(9,64))
    wob=lambda a,f,p: np.sin(a*f+p)
    for i in range(m):
        t=i/(m-1); rad=.55+1.95*t; ridge=1.12+.10*wob(th,4,.3)+.07*wob(th,9,1.4); h=.23*np.exp(-((rad-ridge)/.34)**2)*np.clip(1+.26*wob(th,3,1.+rad)+.20*wob(th,7,2.+rad*5)+.17*wob(th,13,rad*9)+.12*wob(th,23,rad*17),.25,1.6)*(.35+.65*np.clip(np.cos(th-.25)+.55,0,1.3)); j=(.022*wob(th*1.,19,rad*9)*wob(rad*14,1,0)+r.standard_normal(n+1)*.013)*np.exp(-((rad-1.35)/.55)**2); j[-1]=j[0]; rr=rad*(1+.05*wob(th,2,.7)+.05*wob(th,5,2.2)*t); y=h+j-.02-.22*step(.62,1.,t); P.append(np.stack([rr*np.sin(th)+.12,y,rr*np.cos(th)+.12],1))
    P=np.concatenate(P); w=n+1; F=[]
    for i in range(m-1):
        for q in range(n): p=i*w+q; F+=[(p,p+w,p+w+1),(p,p+w+1,p+1)]
    P=[P]; F=[np.array(F)]; c=len(P[0]); ico=np.array([(np.cos(a)*np.cos(b),np.sin(b),np.sin(a)*np.cos(b)) for i,b in enumerate(np.linspace(-np.pi/2,np.pi/2,5)) for a in np.arange(7)*2*np.pi/7+.45*(i%2)])
    for _ in range(120):
        a=r.normal(.25,1.15); q=1.2+abs(r.normal(0,.42)); s=r.uniform(.025,.105)*(1.2 if q<1.6 else .7); w_=r.uniform(.78,1.2,(35,1)); w_[:7]=w_[0]; w_[28:]=w_[28]; v=ico*s*w_*[1,.75,1]; base=.23*np.exp(-((q-1.12)/.30)**2)*(.35+.65*np.clip(np.cos(a-.25)+.55,0,1.3))-.22*step(.62,1.,(q-.55)/1.95); v=v+[q*np.sin(a)+.12,max(base,-.03)+s*.1-.02,q*np.cos(a)+.12]; f=[]
        for i in range(4):
            for j in range(7): x=i*7+j; y=i*7+(j+1)%7; f+=[(x,x+7,y+7),(x,y+7,y)]
        P.append(v); F.append(np.array(f)+c); c+=35
    return np.concatenate(P),np.concatenate(F),len(F[0])

# ---- finishing ----
def normals(P,F,limit):
    # Smooth across shallow edges, crisp across sharp ones
    fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); area=np.linalg.norm(fn,axis=1); ok=area>1e-9; F=F[ok]; fn=fn[ok]; flat=unit(fn); _,pid=np.unique(np.round(P*20000).astype(np.int64),axis=0,return_inverse=True); c=pid.reshape(-1)[F].ravel(); own=np.repeat(np.arange(len(F)),3); order=np.argsort(c,kind='stable'); cs=c[order]; start=np.flatnonzero(np.r_[True,cs[1:]!=cs[:-1]]); size=np.diff(np.r_[start,len(cs)]); N=np.zeros((len(c),3))
    for m in np.unique(size):
        g=start[size==m]; idx=order[g[:,None]+np.arange(m)]; f=own[idx]; nn=flat[f]; near=np.einsum('gik,gjk->gij',nn,nn)>limit; N[idx]=unit(np.einsum('gij,gjk->gik',near.astype(float),fn[f]))
    return F,N
def tangents(P,N,U,F):
    e1,e2=P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]; a,b=U[F[:,1]]-U[F[:,0]],U[F[:,2]]-U[F[:,0]]; r=1/(a[:,0]*b[:,1]-a[:,1]*b[:,0]+1e-14); du=(e1*b[:,1:2]-e2*a[:,1:2])*r[:,None]; dv=(e2*a[:,0:1]-e1*b[:,0:1])*r[:,None]; big=np.linalg.norm(np.cross(e1,e2),axis=1)[:,None]; T=np.zeros_like(P); B=np.zeros_like(P)
    for k in range(3): np.add.at(T,F[:,k],unit(du)*big); np.add.at(B,F[:,k],unit(dv)*big)
    T=unit(T-N*np.einsum('ij,ij->i',T,N)[:,None]); return np.concatenate([T,np.where(np.einsum('ij,ij->i',np.cross(N,T),B)<0,-1.,1.)[:,None]],1)
def openness(P,N,tree,rays=44,far=1.1):
    r=np.random.default_rng(2); z=np.sqrt((np.arange(rays)+.5)/rays); a=np.arange(rays)*2.39996; D=np.stack([np.sqrt(1-z*z)*np.cos(a),np.sqrt(1-z*z)*np.sin(a),z],1); X=unit(np.cross(N,np.where(np.abs(N[:,:1])<.7,[[1.,0,0]],[[0,1.,0]]))); Y=np.cross(N,X); out=np.empty(len(P))
    for i in range(len(P)):
        W_=D[:,:1]*X[i]+D[:,1:2]*Y[i]+D[:,2:]*N[i]; o=Vector(P[i]+N[i]*.006); s=0.
        for d in W_:
            h=tree.ray_cast(o,Vector(d),far)
            if h[0] is not None: s+=1-(h[3]/far)**.8
        out[i]=1-s/rays
    return out
def finish(name,k,top,move,M,ground):
    P,U,C,K=np.concatenate(k.P),np.concatenate(k.U),np.concatenate(k.C),np.concatenate(k.K); F=np.concatenate(k.F); F,N=normals(P,F,np.cos(np.radians(40))); c=F.ravel(); key=np.concatenate([np.round(P[c]*20000),np.round(U[c]*2**15),np.round(N*60),np.round(C[c]*50),K[c][:,None]],1).astype(np.int64); _,i,back=np.unique(key,axis=0,return_index=True,return_inverse=True); F=back.reshape(-1,3); P,U,C,K,N=P[c][i],U[c][i],C[c][i],K[c][i],N[i]
    P=P@M.T+move; N=N@M.T; T=tangents(P,N,U,F); gp,gf=ground[:2]; V_=[Vector(p) for p in np.concatenate([P,gp])]; tree=BVHTree.FromPolygons(V_,[tuple(map(int,f)) for f in np.concatenate([F,gf+len(P)])]); A=openness(P,N,tree); print('MODEL %5.1fs'%(time.time()-clock),name,'triangles',len(F),'points',len(P),'openness',np.round(np.percentile(A,[5,50,95]),2),flush=True)
    solid=np.concatenate(k.S)@M.T+move
    if name=='07': solid=np.concatenate([solid,gp[gf[:ground[2]]].reshape(-1,3)])    # The heap holds you up; its loose clods do not
    f32=lambda a: np.ascontiguousarray(a,np.float32).tobytes(); head=dict(points=len(P),corners=F.size,solid=len(solid),beacon=list(map(float,top@M.T+move)),number=number_rect(),extra=0)
    F=F[:,::-1]; solid=solid.reshape(-1,3,3)[:,::-1].reshape(-1,3)    # Godot wants its faces the other way round
    parts=[f32(P),f32(N),f32(T),f32(U),f32(np.concatenate([C,A[:,None]],1)),f32(K),np.ascontiguousarray(F,np.int32).tobytes(),f32(solid)]
    if name=='07':
        gf2,gn=normals(gp,gf,np.cos(np.radians(62))); c=gf2.ravel(); q=gp[c]; a=openness_fast(q,gn,tree); q,gn,a=[x.reshape(-1,3,*x.shape[1:])[:,::-1].reshape(x.shape) for x in (q,gn,a)]; head['extra']=len(q); parts+=[f32(q),f32(gn),f32(a)]
    h=json.dumps(head).encode(); open(os.path.join(OUT,'escape_pod_%s.bin'%name),'wb').write(struct.pack('<I',len(h))+h+b''.join(parts))
def openness_fast(P,N,tree):
    key=np.round(np.concatenate([P*2000,N*8],1)).astype(np.int64); _,i,b=np.unique(key,axis=0,return_index=True,return_inverse=True); return openness(P[i],N[i],tree,26,.8)[b.reshape(-1)]
plane=(np.array([(-6,0,-6),(6,0,-6),(6,0,6),(-6,0,6)],float),np.array([(0,2,1),(0,3,2)])); which=sys.argv[-1]
if which!='07': finish('12',*whole(),plane)
if which!='12': finish('07',*wrecked(),mound())
