import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Ambermaw, from the concept of 2026-12-26: a low bull on four trunks of legs, hide like fluted bark,
# a wide pale scraper of a lip, and a roof of hardened resin that has run, set and run again. Every flake
# of resin is a solid of its own, so the game can break them off.
# Run: blender -b --python art/ambermaw.py -- <folder>, then art/bake_painted.gd
BARK,FLANK,HORN,MAW,RAW='4a3a31','54423a','b39d80','4a2024','b8605a'
F1,F2,F3=(.416,1.015,-.387),(.486,.592,-.209),(.512,.188,-.524); H1,H2,H3=(.353,.912,.583),(.412,.53,.387),(.421,.177,.69)
# Same joints as the first model, so it keeps its walk
bones=[["body",-1,[0,.906,.41]],["chest",0,[0,1.01,-.328]],["neck",1,[0,1.12,-.67]],["head",2,[0,1.032,-.985]],["jaw",3,[0,.892,-1.152]],
 ["tail1",0,[0,1.034,.841]],["tail2",5,[0,.94,1.04]],["tail3",6,[0,.727,1.18]]]
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones)
    bones+=[["f%s1"%s,1,f(F1)],["f%s2"%s,n,f(F2)],["f%s3"%s,n+1,f(F3)],["h%s1"%s,0,f(H1)],["h%s2"%s,n+3,f(H2)],["h%s3"%s,n+4,f(H3)]]
names=[b[0] for b in bones]
EYE=V(.268,1.085,-1.266); BALL=.046; GAZE=unit(V(.80,.10,-.60))
SOFT=lambda p:np.abs(p[:,0])
rgb=col

# ---- under the hide ----
B=Body()
B.ball("chest",(0,1.00,-.28),(.555,.545,.68),BARK,.12)
B.ball("chest",(0,1.33,-.20),(.33,.29,.44),BARK,.16)
B.cone("chest",(0,.86,-.40),(0,.84,.10),.40,.38,FLANK,.12)
B.ball("body",(0,.93,.32),(.515,.49,.62),BARK,.12)
B.cone("body",(0,.84,.05),(0,.86,.52),.385,.33,FLANK,.12)
B.ball("body",(0,.91,.70),(.435,.38,.40),BARK,.10)
B.cone("neck",(0,1.06,-.52),(0,1.03,-1.06),.400,.292,BARK,.12)
B.cone("neck",(0,.90,-.60),(0,.88,-1.02),.270,.190,FLANK,.08)
lobe(B,"neck",(.27,1.18,-.46),(.20,1.10,-1.02),.13,.8,BARK,.07,pair=True)
for i,(z,y,r) in enumerate(((-.70,.69,.115),(-.83,.70,.100),(-.95,.715,.085))): B.ball("neck",(0,y,z),(r*1.25,r*.85,.040),FLANK,.035)
# The head hangs low: a long flat skull with a shelf over each eye
B.ball("head",(0,1.04,-1.13),(.325,.285,.33),BARK,.08)
B.cone("head",(0,1.09,-1.18),(0,.95,-1.55),.235,.140,BARK,.08)
lobe(B,"head",(.255,.985,-.98),(.235,.835,-1.30),.135,.85,BARK,.05,pair=True)
lobe(B,"head",(.125,1.195,-1.42),(.292,1.185,-1.06),.075,.85,BARK,.045,(0,1,0),True)
lobe(B,"head",(.20,1.005,-1.42),(.292,1.000,-1.14),.048,.9,BARK,.035,(0,1,0),True)
B.cone("head",(0,1.10,-1.44),(0,.93,-1.625),.105,.085,BARK,.05)
B.ball("head",(.318,1.12,-1.005),(.045,.062,.050),FLANK,.03,True)                                   # ear
B.ball("head",(.366,1.125,-1.022),(.026,.036,.026),'1c1210',.014,True,cut=True)
B.ball("head",tuple(EYE-GAZE*.012),(.064,.061,.064),BARK,.022,True); B.cone("head",tuple(EYE+V(-.052,.040,-.058)),tuple(EYE+V(.030,.066,.052)),.021,.026,BARK,.022,True)
B.ball("head",(.066,.985,-1.690),(.030,.020,.034),'1c1210',.014,True,cut=True)                      # nostrils
B.ball("head",(0,.745,-1.40),(.255,.060,.255),MAW,.03,cut=True)
def opening(m):
    g=GAZE*V(m,1,1); a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a); c=EYE*V(m,1,1)
    def f(p): q=p-c; u,v,w=q@a*m,q@b,q@g; return np.maximum(np.maximum((np.hypot(u/.0430,(v+.10*u)/np.where(v>0,.0205,.0275))-1)*.022,.006-w),BALL*.80-np.linalg.norm(q,axis=-1))
    return f
for m in (1,-1): B.shapes.append(Made("head",opening(m),EYE*V(m,1,1)-.09,EYE*V(m,1,1)+.09,BARK,.006,True))
# Shoulders like boulders, then trunks. Far heavier than they need to be
B.ball("f*1",(.405,1.06,-.36),(.245,.335,.300),BARK,.08,True)
B.cone("f*1",(.430,.98,-.36),(.500,.60,-.225),.250,.228,BARK,.06,True)
lobe(B,"f*1",(.475,1.12,-.20),(.545,.58,-.12),.150,.85,BARK,.05,pair=True)
lobe(B,"f*1",(.470,.98,-.52),(.535,.55,-.30),.145,.85,BARK,.05,pair=True)
B.cone("f*2",(.498,.60,-.225),(.512,.24,-.490),.228,.205,BARK,.05,True)
B.cone("f*1",(.440,.98,-.52),(.500,.62,-.46),.190,.185,BARK,.06,True)
B.cone("f*2",(.500,.62,-.44),(.512,.22,-.56),.205,.215,BARK,.05,True)
B.cone("f*2",(.505,.56,-.27),(.512,.22,-.43),.215,.205,BARK,.05,True)
lobe(B,"f*2",(.585,.66,-.24),(.575,.24,-.50),.125,.8,BARK,.04,pair=True)
lobe(B,"f*2",(.460,.60,-.14),(.470,.20,-.40),.120,.8,BARK,.04,pair=True)
B.ball("h*1",(.300,.93,.60),(.245,.365,.330),BARK,.08,True)
B.cone("h*1",(.345,.88,.57),(.410,.54,.40),.235,.205,BARK,.06,True)
lobe(B,"h*1",(.370,1.02,.74),(.425,.55,.50),.150,.85,BARK,.05,pair=True)
lobe(B,"h*1",(.360,.98,.44),(.425,.52,.32),.135,.85,BARK,.05,pair=True)
B.cone("h*2",(.412,.54,.40),(.421,.22,.66),.205,.180,BARK,.05,True)
B.cone("h*1",(.360,.92,.76),(.420,.46,.735),.175,.165,BARK,.06,True)
B.cone("h*1",(.370,.88,.66),(.415,.54,.60),.215,.195,BARK,.06,True)
B.cone("h*2",(.415,.56,.60),(.421,.22,.63),.200,.190,BARK,.05,True)
lobe(B,"h*2",(.480,.58,.44),(.475,.20,.66),.110,.8,BARK,.04,pair=True)
# Feet: round pads with a fat toe behind every nail
FEET=(("f",.512,-.560,.222,(-1.5,-.5,.5,1.5),.118),("h",.421,.640,.198,(-1.5,-.5,.5,1.5),.106))
def toe(leg,x,z,j,gap): w=j*gap/(.232 if leg=="f" else .205); return x+j*gap*1.02,z-(.262 if leg=="f" else .240)*np.sqrt(max(.10,1-(w*.86)**2))
for leg,x,z,r,js,gap in FEET:
    B.ball(leg+"*3",(x,.105,z+.03),(r,.150,r*1.08),FLANK,.05,True)
    B.cone(leg+"*3",(x,.24,z+.075),(x,.12,z+.03),r*.92,r*.95,BARK,.05,True)
    for j in js: tx,tz=toe(leg,x,z,j,gap); B.cone(leg+"*3",(x+(tx-x)*.62,.125,z+(tz-z)*.60),(x+(tx-x)*.90,.092,z+(tz-z)*.86),.074,.060,FLANK,.020,True)
B.cone("tail1",(0,1.00,.74),(0,.93,1.04),.285,.205,BARK,.09)
B.cone("tail2",(0,.93,1.04),(0,.727,1.19),.205,.140,BARK,.06)
B.cone("tail3",(0,.727,1.19),(0,.40,1.335),.140,.030,BARK,.05)
B.shapes.append(Made("chest",lambda p:p[...,1]-.004,(-.95,-.25,-1.1),(.95,.03,1.1),BARK,.006,True))

# ---- which way the bark runs ----
LEGS={"f":[V(.40,1.35,-.38),V(*F1),V(.500,.60,-.225),V(.512,.22,-.50),V(.512,-.05,-.575)],"h":[V(.30,1.3,.62),V(*H1),V(.412,.54,.40),V(.421,.20,.67),V(.421,-.05,.64)]}
def onleg(p):
    # How much each spot belongs to a leg, and its place on it: (round the trunk, along it), in metres
    q=p*V(1,1,1); q[:,0]=np.abs(q[:,0]); y=q[:,1]; on=np.zeros(len(p)); around=np.zeros(len(p))
    for leg,far in (("f",.36),("h",.33)):
        L=LEGS[leg][::-1]; ax=np.interp(y,[a[1] for a in L],[a[0] for a in L]); az=np.interp(y,[a[1] for a in L],[a[2] for a in L]); d=np.hypot(q[:,0]-ax,q[:,2]-az); w=step(far,far*.74,d)*step(.98,.72,y); th=np.arctan2(q[:,2]-az,q[:,0]-ax)
        around=np.where(w>on,th*.23+(0 if leg=="f" else 7.),around); on=np.maximum(on,w)
    return on,around
def lengthwise(p):
    # Where the bark runs along the animal, not down it: the head and the tail
    z=p[:,2]+.05*cloud(p,.06,47,2); return np.maximum(step(-.94,-1.10,z),step(.93,1.08,z))
def eitherway(f,p):
    # Works a spot out both ways where one direction gives over to the other, and fades between: bending the bark round squeezes it to a mesh
    t=lengthwise(p); a,b=np.nonzero(t<1)[0],np.nonzero(t>0)[0]; A=f(p[a],0) if len(a) else None; B_=f(p[b],1) if len(b) else None; one=not isinstance(A if A is not None else B_,tuple); out=[]
    for i in range(1 if one else len(A if A is not None else B_)):
        x=None if A is None else (A if one else A[i]); y=None if B_ is None else (B_ if one else B_[i]); o=np.zeros((len(p),)+(x if x is not None else y).shape[1:]); w=t.reshape((-1,)+(1,)*(o.ndim-1))
        if x is not None: o[a]+=x*(1-w[a])
        if y is not None: o[b]+=y*w[b]
        out.append(o)
    return out[0] if one else tuple(out)
def grain(p,along):
    # Bark coordinates: across the ridges, along them, and out. Down the legs with a twist, down the flanks, back along the head and tail
    on,around=onleg(p); y=p[:,1]; w=.05*np.stack([noise(p,.30,41),noise(p,.30,42),noise(p,.30,43)],1); q=p+w
    out=np.stack([y*1.0+q[:,0]*.5,q[:,2],q[:,0]*.8],1) if along else np.stack([q[:,2]+.18*y,y,q[:,0]*.8],1)
    leg=np.stack([around+.42*y+w[:,0],y,on*0+.3],1); return np.where((on>.5)[:,None],leg,out),on
def folds(p): return eitherway(folded,p)
def folded(p,along):
    g,on=grain(p,along); x,y,z=SOFT(p),p[:,1],p[:,2]; some=.55+.45*step(-.3,.5,cloud(p,.30,40,2))
    top=step(1.22,1.06,y+.05*noise(p,.12,44))*step(-1.05,-.92,z)+step(-1.02,-1.10,z)*.35; deep=np.clip(top,.0,1)
    a=step(0,.55,ridge(g*V(1,.11,1),.088,51)); b=step(0,.45,ridge(g*V(1,.15,1),.042,52)); h=(.0330*a+.0130*b)*some*deep*(1-.45*step(.20,.10,y))
    # Deep rings where the trunks bend, and slack folds down the neck
    w=noise(p,.09,45); knee=on*np.exp(-((y-.56)/.10)**2)+on*np.exp(-((y-.27)/.055)**2); h+=.0085*knee*(np.abs(np.sin(y*46+3.*w+g[:,0]*4))-.5)
    neck=step(-.52,-.66,z)*step(-1.06,-.96,z)*step(1.18,1.0,y); h+=.0130*neck*(np.abs(np.sin(z*27+2.4*w+y*3.4))-.5)
    d=np.linalg.norm(np.stack([x,y,z],1)-EYE,axis=1); hole=np.linalg.norm(np.stack([x,y,z],1)-V(.066,.985,-1.690),axis=1); clear_=step(.080,.190,d)*step(.035,.110,hole); h=h*clear_+.0036*np.cos((d-.056)*300)*step(.135,.078,d)*step(.050,.056,d)
    return h+.007*cloud(p,.13,46,2)*deep*clear_
def bark(p,n): return eitherway(barked,p)
def barked(p,along):
    # Long split plates, each broken again into smaller ones, with dust and old resin in the cracks
    g,on=grain(p,along); jog=.010*np.stack([noise(p,.035,61),noise(p,.035,62),noise(p,.035,63)],1); q=(g+jog)*V(1,.30,1); lump=cloud(p,.05,64,3); patch=cloud(p,.22,65,3); fibre=cloud(g*V(1,.12,1),.011,66,3); grit=cloud(p,.006,67,2)
    a=cells(q,.050,68); b=cells(q*V(1,1.3,1),.0205,69); split=step(.0,.13,a[1]); chip=step(0,.16,b[1]); wide=step(0,.17,ridge(g*V(1,.18,1),.060,70)); fine=step(0,.30,ridge(g*V(1,.15,1),.0125,71))
    h=.0042*split*(.6+.7*a[2])+.0021*chip*(.5+.8*b[2])+.0065*wide+.0014*fine+.0007*fibre+.0012*lump+.0003*grit
    deep=np.clip((1-split)*.42+(1-chip)*.24+(1-wide)*.80+(1-fine)*.15,0,1); C=over(rgb('3d2d23'),rgb('80634d'),np.clip(.44+.26*lump+.14*patch+.26*(a[2]-.5)+.16*(b[2]-.5)+.20*fibre,0,1))
    C=over(C,rgb('6d4a35'),np.clip(cloud(p,.13,72,3)*.9,0,1)*.38); C=over(C,rgb('16100d'),np.clip(deep*.95,0,.93)); worn=np.clip(split*chip*wide*fine*(.60+.6*lump)-.12,0,1); C=over(C,rgb('a98a6c'),worn*.58)
    # Flecks of old resin lodged in it
    f=cells(p*V(1,.7,1),.019,73); bead=step(.24,.13,f[0])*step(.76,.82,f[2]); C=over(C,over(rgb('5a2a10'),rgb('c98a3a'),np.clip(1.1-f[0]*3.6,0,1)),bead*.85); h+=bead*.0026*(1-f[0]*2.5)
    return C,h,np.clip(.80+.10*deep-.18*worn-bead*.45-.04*lump,.22,.97),lump,deep

# ---- resin ----
# Everything on its back is laid out by how far back along the spine it is (u) and how far round from the top (v)
def spline(k,t):
    k=np.array(k,float); i=np.clip(t.astype(int),0,len(k)-2); f=(t-i)[:,None]; a=k[np.maximum(i-1,0)]; b=k[i]; c=k[i+1]; d=k[np.minimum(i+2,len(k)-1)]; return .5*(2*b+(c-a)*f+(2*a-5*b+4*c-d)*f*f+(3*b-a-3*c+d)*f**3)
KNOT=[(-1.80,.70),(-1.50,.90),(-1.20,1.00),(-.90,1.03),(-.60,.99),(-.25,.93),(.12,.91),(.48,.90),(.76,.88),(.97,.80),(1.12,.66),(1.22,.48),(1.28,.30)]
SP=spline(KNOT,np.linspace(0,len(KNOT)-1.001,121)); LEN=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(SP,axis=0),axis=1))]); TAN=unit(np.gradient(SP,axis=0)); UP=np.stack([-TAN[:,1],TAN[:,0]],1)
UP*=np.sign(UP[:,1:2]+1e-9)*0+1
RAD=np.interp(LEN,[0,.35,.7,1.05,1.5,1.9,2.4,2.8,3.05,3.4,3.7],[.20,.25,.33,.42,.60,.66,.58,.42,.26,.16,.08])
def where_z(z): return np.interp(z,SP[:,0],LEN)       # u at a given z
ROOF=Body(); ROOF.shapes=[q for q in B.shapes if not q.cut and (q.bone in ("body","chest","neck","tail1","tail2","tail3") or q.bone[2:]=="1" or (q.bone=="head" and not (isinstance(q,Shape) and q.kind=="ball" and q.r.max()<.07)))]
# Where along and which way up only depend on height and depth, so they come out of a table; so does the hide
_n=(280,420); _lo=V(-.15,-2.05); _st=V(2.35/(_n[0]-1),3.75/(_n[1]-1)); _g=np.stack(np.meshgrid(_lo[0]+np.arange(_n[0])*_st[0],_lo[1]+np.arange(_n[1])*_st[1],indexing='ij'),-1).reshape(-1,2)[:,::-1]
def _spine(yz):
    best=np.full(len(yz),9.); u=np.zeros(len(yz)); hi=np.zeros(len(yz)); R=np.zeros(len(yz))
    for i in range(120):
        a,b=SP[i],SP[i+1]; ba=b-a; l=ba@ba; t=np.clip(((yz-a)@ba)/l,0,1); d=np.linalg.norm(yz-a-t[:,None]*ba,axis=1); w=d<best; best=np.where(w,d,best); up=UP[i]*(1-t)[:,None]+UP[i+1]*t[:,None]
        u=np.where(w,LEN[i]+t*(LEN[i+1]-LEN[i]),u); hi=np.where(w,((yz-a-t[:,None]*ba)*up).sum(1),hi); R=np.where(w,RAD[i]*(1-t)+RAD[i+1]*t,R)
    return np.stack([u,hi,R],1)
TAB=_spine(_g).reshape(*_n,3)
_c=.0125; _l3=V(-1.1,-.05,-2.0); _m=np.array([177,161,300]); _ax=[_l3[k]+np.arange(_m[k])*_c for k in range(3)]
SOLID=np.concatenate(list(pool.map(lambda x:ROOF.dist(np.stack(np.meshgrid(_ax[0][x:x+6],_ax[1],_ax[2],indexing='ij'),-1)),range(0,_m[0],6)))).astype(np.float32)
def hide_at(q):
    f=np.clip((q-_l3)/_c,0,_m-1.001); i=f.astype(int); t=f-i; out=0
    for x in (0,1):
        for y in (0,1):
            for z in (0,1): out=out+SOLID[i[:,0]+x,i[:,1]+y,i[:,2]+z]*(t[:,0] if x else 1-t[:,0])*(t[:,1] if y else 1-t[:,1])*(t[:,2] if z else 1-t[:,2])
    return out
def roof(p):
    s=p.shape[:-1]; q=p.reshape(-1,3); f=np.clip((q[:,1:]-_lo)/_st,0,V(*_n)-1.001); i=f.astype(int); t=f-i; k=0
    for x in (0,1):
        for y in (0,1): k=k+TAB[i[:,0]+x,i[:,1]+y]*((t[:,0] if x else 1-t[:,0])*(t[:,1] if y else 1-t[:,1]))[:,None]
    return hide_at(q).reshape(s),k[:,0].reshape(s),(np.arctan2(q[:,0],k[:,1])*k[:,2]).reshape(s)
say("roof mapped")
def place(u,v):
    # The spot on the hide at (u, v)
    c=V(np.interp(u,LEN,SP[:,0]),np.interp(u,LEN,SP[:,1])); up=V(np.interp(u,LEN,UP[:,0]),np.interp(u,LEN,UP[:,1])); a=v/np.interp(u,LEN,RAD); d=V(np.sin(a),up[1]*np.cos(a),up[0]*np.cos(a)); t=np.linspace(1.3,.02,1200); q=V(0,c[1],c[0])+t[:,None]*d; e=ROOF.dist(q); return q[np.argmax(e<0)]
def leaf_mark(a,b,seed):
    # A five pointed leaf about one across, 1 inside: and its veins
    th=np.arctan2(b,a); r=np.hypot(a,b); k=np.abs((th*5/(2*np.pi)+100.5)%1-.5)*2; edge=.20+.32*(1-k)**1.05*(.82+.18*np.cos(th+seed))+.030*np.sin(th*31+seed); vein=np.exp(-((1-(1-k))*r/.030)**2)*(r<.44); return step(.02,-.02,r-edge),vein
class Flake:
    # One sheet of set resin. Its front runs in under the flake ahead, its back edge stands clear and has dripped
    def __init__(s,u0,u1,v,w,lift,fat=.050,round_=2.6,drips=(),seed=1,things=(),tuck=.07,sag=.0):
        s.u0,s.u1,s.v,s.w,s.lift,s.fat,s.round,s.seed,s.things,s.tuck,s.sag=u0,u1,v,w,lift,fat,round_,seed,things,tuck,sag; r=np.random.default_rng(900+seed); s.r=r
        s.drips=[(a,l,b) for a,l,b in drips]; s.bone,s.tone,s.k,s.cut='body',col('b0561a'),.0001,False
        m=V(1,1); far=max([l for _,l,_ in s.drips],default=0)
        pts=np.array([place(np.clip(a,.02,LEN[-1]-.01),b) for a in np.linspace(u0-tuck,u1+.05,7) for b in np.linspace(v-w-(far if v<0 else .02),v+w+(far if v>0 or v==0 else .02),9)]); s.lo=pts.min(0)-.14; s.hi=pts.max(0)+.14
        s.mid=place((u0+u1)/2,v)
    def edge(s,u,v):
        # Distance to its outline, less than 0 inside, all measured over the hide
        a0=s.u0-s.tuck; uc,hl=(a0+s.u1)/2,(s.u1-a0)/2; j=.009*np.sin(v*23+s.seed*2.1)+.005*np.sin(v*47+s.seed)+.007*np.sin(u*27+s.seed*1.3); a=(u-uc+s.sag*np.abs(v-s.v)/s.w*hl)/hl; b=(v-s.v)/s.w; e=((np.abs(a)**s.round+np.abs(b)**s.round)**(1/s.round)-1)*min(hl,s.w)+j
        for at,long,wide in s.drips:
            # Each run starts inside the sheet, narrows, and ends in a bead
            d=1. if s.v>=0 else -1.; x0=s.w*.45; y=(v-s.v)*d; t=np.clip((y-x0)/(s.w+long-x0),0,1); r=wide*(1.35-.85*t**.6)+wide*.42*np.exp(-((t-.95)/.10)**2); c=np.hypot(u-at-.012*np.sin(y*21+at*9),(y-np.clip(y,x0,s.w+long)))-r; h=np.maximum(.045-np.abs(e-c),0)/.045; e=np.minimum(e,c)-h*h*.045*.25
        return e
    def rise(s,u): return s.lift*(.10+.90*np.clip((u-s.u0+s.tuck)/(s.u1-s.u0+s.tuck),0,1)**1.25)-.016
    def pours(s,u,v,i):
        # It set in layers, each poured a little short of the last: how many cover this spot, and how near the lip of one
        w=.020*np.sin(u*19+s.seed)+.016*np.sin(v*23+2*np.sin(u*11)+s.seed*1.7)+.007*np.sin(u*53+v*41); out=0; lip=9.
        for k in range(1,6): a=i-(.036*k+.010*np.sin(k*2.1+s.seed))-w*(.4+.35*k); out=out+np.clip(a/.010,0,1); lip=np.minimum(lip,np.abs(a-.003))
        return out,lip
    def d(s,p):
        bd,u,v=roof(p); e=s.edge(u,v); i=np.maximum(-e,0); rise=s.rise(u); flow=.0050*np.sin(v*30+3*np.sin(u*9+s.seed)+s.seed)*np.clip(i/.05,0,1); n,_=s.pours(u,v,i)
        top=rise+.006+s.fat*.50*(1-np.exp(-i/.020))+s.fat*.17*n+flow; return np.maximum(np.maximum(e,bd-top),rise-.018-bd)*.80
    def look(s,p,n):
        bd,u,v=spread(roof,p); e=s.edge(u,v); i=np.maximum(-e,0); many,lip=s.pours(u,v,i); q=np.stack([v,u,bd*.6+s.seed*.37],1); wob=.022*np.stack([noise(q,.07,210),noise(q,.07,211),noise(q,.07,212)],1); lump=cloud(q,.045,213,4); run=cloud((q+wob)*V(1,.30,1),.015,214,3); cloudy=cloud(q+wob,.10,215,4); fine=cloud(q,.006,216,2); line=np.abs(noise((q+wob)*V(1,.22,1),.021,217)+.4*noise((q+wob)*V(1,.22,1),.0095,218))
        thin=np.exp(-i/.0085); near=np.exp(-i/.034); step_=np.exp(-(lip/.0042)**2)*step(.012,.03,i); vein=step(.13,.01,line)
        ledge=np.exp(-np.maximum(lip,0)/.010)*step(.012,.03,i)*(.35+.65*step(-.1,.5,cloudy)); clear=np.clip(.40+.42*cloudy+.30*run+.26*lump+.34*near-.07*many,0,1); C=over(rgb('3d1b0c'),rgb('a34d14'),clear); C=over(C,rgb('d98324'),np.clip(.95*thin+.42*near*(.6+.6*run)+.20*ledge+.10*vein*clear+.42*step(.30,.95,cloudy+.6*run+.3*fine),0,1)); C=over(C,rgb('f3b04a'),np.clip(thin*thin*.75,0,1))
        glow=np.clip(.06+.62*thin+.26*near+.26*clear*clear+.08*ledge+.05*vein*clear+.16*step(.3,.9,cloudy),0,1)
        # What it caught when it was wet: grit, bubbles, bits of leaf, and the odd bone
        for size,seed,much in ((.0210,220,.50),(.0125,222,.46),(.0075,224,.50)): f=cells(q+wob*.3,size,seed); speck=step(.30,.17,f[0])*step(much,much+.06,f[2])*(1-thin); C=over(C,over(rgb('1f0d07'),rgb('6e2c10'),f[2]),speck*.72); glow*=1-.6*speck
        g=cells(q,.021,221); bub=step(.150,.05,g[0])*step(.80,.86,g[2]); C=over(C,rgb('f0a040'),bub*.35)
        for kind,a,b,size,turn in s.things:
            c,z=np.cos(turn),np.sin(turn); x_=(u-a+wob[:,1]*.18)/size; y_=(np.abs(v)-b+wob[:,0]*.18)/size; x_,y_=x_*c+y_*z,y_*c-x_*z
            if kind=="leaf": on,ve=leaf_mark(x_,y_,s.seed); C=over(C,over(rgb('560d0c'),rgb('94201a'),np.clip(.5+.8*lump+.3*run,0,1)),on*.90); C=over(C,rgb('e07a4a'),on*ve*.55); glow=glow*(1-on*.85)
            if kind=="rib": r_=np.hypot(x_,y_); th=np.arctan2(y_,x_); wide_=.090*np.clip((th+2.1)/1.7,0.08,1)*np.clip((2.0-th)/.5,0.05,1); on=step(.012,-.008,np.abs(r_-.42)-wide_)*step(-2.05,-1.95,th)*step(1.98,1.88,th); rim=np.clip(1-np.abs(r_-.44)/.10,0,1); C=over(C,over(rgb('4e3623'),rgb('d2b283'),np.clip(rim*.86+.10*run,0,1)),on*.96); C=over(C,rgb('24120a'),step(.045,.0,np.abs(np.abs(r_-.42)-wide_))*step(-2.0,-1.9,th)*step(1.95,1.85,th)*.5); glow=glow*(1-on*.75)
        under=step(-.05,-.35,np.einsum('ij,ij->i',n,s.out(p))); C=over(C,rgb('2a120a'),under*.75); glow*=1-.75*under
        h=.0011*run+.0014*lump+.0006*fine+.0009*(1-vein); return C,h,np.clip(.20+.16*np.abs(fine)+.10*np.abs(run)+.25*under,.10,.7),glow,s.shard(p)
    def out(s,p): e=.012; return unit(spread(lambda q:np.stack([hide_at(q+V(*x)*e)-hide_at(q-V(*x)*e) for x in ((1,0,0),(0,1,0),(0,0,1))],-1),p))
    def shard(s,p):
        # How much breaking each bit takes before it goes: 0 along the cracks, then whole pieces by their luck
        q=p+.012*np.stack([noise(p,.05,230),noise(p,.05,231),noise(p,.05,232)],1); c=cells(q+s.seed*.77,.170,233+s.seed%3); c2=cells(q+s.seed*.3,.085,239); luck=np.select([c[2]<.26,c[2]<.52,c[2]<.80],[.19,.40,.64],1.); return np.clip(luck*(1-np.exp(-c[1]/.040))*(1-.12*np.exp(-c2[1]/.02)),0,1)
u_=where_z; Z=lambda a,b:(u_(a),u_(b)); FL=[]
def flake(a,b,v,w,lift,pair=False,**k):
    for m in ((1,-1) if pair else (1,)): FL.append(Flake(u_(a),u_(b),v*m,w,lift,seed=len(FL)*3+1,**k))
D=lambda *q:tuple((u_(z),l,w) for z,l,w in q)
# Front to back: brow, nape, the great lobes over the shoulders, the hump, then shingles to the end of the tail
flake(-1.50,-1.02,0,.235,.040,fat=.036,round_=2.5,tuck=.05)
flake(-1.24,-.90,0,.250,.050,fat=.034,round_=2.5)
flake(-1.04,-.72,.285,.105,.045,True,fat=.032,round_=2.3,drips=D((-.95,.09,.024),(-.85,.04,.018)))
flake(-1.08,-.60,0,.33,.060,fat=.040,round_=2.5)
flake(-.93,-.44,.42,.205,.055,True,fat=.040,round_=2.4,drips=D((-.80,.06,.026),(-.68,.10,.026)))
flake(-.70,-.03,.655,.300,.062,True,fat=.052,round_=2.2,drips=D((-.50,.11,.034),(-.38,.05,.028)),things=(("rib",u_(-.42),.64,.34,.5),("leaf",u_(-.32),.70,.19,.3),("leaf",u_(-.24),.56,.12,1.9)))
flake(-.80,-.16,.20,.260,.075,True,fat=.046,round_=2.3,sag=.05)
flake(-.62,.16,0,.36,.085,fat=.052,round_=2.2,things=(("leaf",u_(-.14),.15,.14,1.1),))
flake(-.18,.34,.62,.225,.062,True,fat=.042,round_=2.3,drips=D((.10,.10,.026),(.22,.15,.022)),things=(("leaf",u_(.16),.60,.13,2.),))
flake(-.22,.36,.33,.215,.074,True,fat=.040,round_=2.1,sag=.10)
flake(-.04,.47,.10,.200,.080,True,fat=.040,round_=2.0,sag=.08)
flake(.12,.60,.58,.200,.060,True,fat=.038,round_=2.2,drips=D((.34,.09,.022),(.48,.06,.020)))
flake(.16,.68,.32,.190,.072,True,fat=.036,round_=2.0,sag=.12)
flake(.26,.74,0,.190,.080,fat=.038,round_=2.0,things=(("leaf",u_(.62),.05,.13,.4),("leaf",u_(.66),.10,.10,1.9)))
flake(.44,.88,.52,.180,.055,True,fat=.034,round_=2.1,drips=D((.70,.05,.018),))
flake(.48,.93,.20,.165,.068,True,fat=.034,round_=2.0,sag=.12)
flake(.62,1.02,.37,.140,.052,True,fat=.030,round_=2.0,sag=.10)
flake(.62,1.05,0,.155,.070,fat=.034,round_=1.9)
flake(.78,1.10,.17,.130,.055,True,fat=.030,round_=1.9,sag=.14)
flake(.93,1.155,0,.130,.058,fat=.030,round_=1.9)
flake(1.00,1.175,.145,.095,.045,True,fat=.026,round_=1.9,sag=.12)
flake(1.08,1.215,0,.105,.050,fat=.026,round_=1.8)
flake(1.13,1.243,.080,.068,.038,True,fat=.022,round_=1.8,sag=.1)
flake(1.17,1.268,0,.070,.040,fat=.022,round_=1.8)
def under(p):
    # Where the hide has never seen daylight, with a ragged border
    bd,u,v=spread(roof,p); e=np.min([f.edge(u,v) for f in FL],0); return step(.004,-.020,e+.010*cloud(p,.035,240,3))*(p[:,1]>.35)

# ---- paint for the hide ----
def coat(p,n):
    C,h,rough,lump,deep=bark(p,n); x,y,z=SOFT(p),p[:,1],p[:,2]; rag=cloud(p,.02,80,2)
    mud=step(.24,.02,y+.05*rag); C=over(C,over(rgb('2c2119'),rgb('5a4634'),np.clip(.5+rag,0,1)),mud*.55); moss=step(.30,.08,y)*step(.1,.6,cloud(p,.09,81,3))*step(-.2,.5,n[:,1]+.4); C=over(C,rgb('4c5a26'),moss*.45)
    gum=((y<.805)&(z<-1.12)&(z>-1.68)&(n[:,1]<-.35)&(x<.30)).astype(float); C=over(C,over(rgb('2a1013'),rgb('6a3035'),np.clip(.5+lump,0,1)),gum*.92); rough=rough-.35*gum
    hole=np.linalg.norm((np.stack([x,y,z],1)-V(.066,.985,-1.690))/V(.034,.024,.038),axis=1); C=over(C,rgb('0a0605'),step(1.25,.80,hole)); ear=np.linalg.norm((np.stack([x,y,z],1)-V(.360,1.125,-1.022))/V(.030,.036,.026),axis=1); C=over(C,rgb('120b09'),step(1.2,.8,ear)*.9)
    q=np.stack([x,y,z],1)-EYE; g=q@GAZE; a_=unit(np.cross(V(0,1,0),GAZE)); b_=np.cross(GAZE,a_); s,t=q@a_,q@b_; d=np.linalg.norm(q,axis=1); al=np.hypot(s/.0430,(t+.003)/.0250); lid=step(1.42,1.10,al)*step(-.006,.012,g)*step(BALL*1.5,BALL*1.25,d); C=over(C,rgb('0e0908'),lid*.94)
    shut=lid*step(BALL*.96,BALL*.88,d); C=over(C,over(rgb('4a382d'),rgb('7a6150'),np.clip(.5+lump,0,1)),shut); C=over(C,rgb('0d0807'),shut*step(.0040,.0016,np.abs(t+.005+.005*np.cos(s*48)))); return C,h,np.clip(rough+lid*.05,.25,.97),np.zeros(len(p)),under(p)
def hide_cut(p,n):
    who=weights(B,p,names,.02).argmax(1); right=(p[:,0]>0).astype(int); out=right+0; h=who==3; out[h]=2+right[h]; tail=np.isin(who,[5,6,7]); out[tail]=20+right[tail]
    for k,leg in enumerate("fh"):
        for m,s in ((1,"r"),(-1,"l")):
            w=np.isin(who,[names.index(leg+s+str(j)) for j in (1,2,3)]); q=p[w]*V(m,1,1); L=LEGS[leg][::-1]; ax=np.interp(q[:,1],[a[1] for a in L],[a[0] for a in L]); sole=(n[w][:,1]<-.8)&(q[:,1]<.03); out[w]=4+k*6+(3 if m>0 else 0)+np.where(sole,2,(q[:,0]-ax)<0)
    maw=h&(n[:,1]<-.35)&(np.abs(p[:,0])<.28)&(p[:,1]<.82); out[maw]=16; return out

# ---- the lip: a fan of horn, worn to a scalloped edge by scraping bark ----
S=Body(); FLUTES=[]; _r=np.random.default_rng(31); _w=_r.uniform(.62,1.42,17); _at=np.cumsum(_w)-_w/2; _at=(_at-_at.mean())/np.ptp(_at)*2*np.radians(108)
for k,(a,w) in enumerate(zip(_at,_w)):
    c,s_=np.cos(a),np.sin(a); fall=.028*_r.uniform(-1,1); low=V(.330*s_,.655+.125*(1-c)+fall,-1.395-.350*c); mid=V(.310*s_,.80+.070*(1-c),-1.385-.325*c); top=V(.225*s_,.955-.005*(1-c),-1.380-.225*c); FLUTES.append((top,mid,low,a))
    r=.0440*w**.8; S.cone("head",top,mid,r*1.05,r*1.06,HORN,.030); S.cone("head",mid,low,r*1.06,r*.80,HORN,.024)
S.ball("head",(0,.74,-1.365),(.268,.150,.265),MAW,.030,cut=True)
def fan(p): x,z=p[:,0],p[:,2]+1.385; return np.arctan2(x,-z*.95)
def lipped(p): a=fan(p); return .0055*step(0,.5,ridge(np.stack([a*.34,p[:,1]*.10,a*0],1),.034,89))+.0022*np.sin(a*71+2.5*noise(p,.06,90))+.0035*cloud(p*V(1,.3,1),.030,91,3)-.0050*step(.12,.03,cells(p*V(1,.35,1),.090,92)[1])*step(.45,.55,cells(p*V(1,.35,1),.090,92)[2])
def lip(p,n):
    a=fan(p); y=p[:,1]; t=step(.95,.65,y); q=np.stack([a*.34,y,noise(p,.2,93)*.02],1); fibre=cloud(q*V(1,.07,1),.0085,94,3); band=np.sin(y*88+3*noise(p,.07,95)); lump=cloud(p,.05,96,3); groove=np.clip(1-np.abs(a[:,None]-_at[None]).min(1)/.115,0,1); groove=step(.45,.0,groove); cr=step(.055,.012,cells(q*V(1,.30,1),.030,97)[1])*step(-.1,.45,lump)
    C=over(rgb('855a38'),rgb('bd8a55'),np.clip(.40+.46*fibre+.34*lump+.10*band+.22*t,0,1)); C=over(C,rgb('4b2f1f'),np.clip(groove*.46+step(.42,.05,t+.18*lump)*.62,0,.80)); C=over(C,rgb('31221a'),cr*.7); C=over(C,rgb('d8c09a'),step(.45,.85,t)*step(.4,.0,groove)*.32)
    # Resin off its last tree, still wet along the edge
    wet=step(.760,.690,y+.030*cloud(p,.05,98,2)-.055*(1-np.cos(a))); C=over(C,over(rgb('7a3a10'),rgb('d98a2a'),np.clip(.5+.5*fibre+.4*lump,0,1)),wet*.80); inside=step(.0,.5,-(n[:,2]*-np.cos(a)+n[:,0]*np.sin(a))); C=over(C,over(rgb('2a1013'),rgb('6a3035'),np.clip(.5+lump,0,1)),inside*(1-wet)*.9)
    h=.0010*fibre+.0009*band*(1-t)+.0009*lump-.0014*cr; return C,h*(1-.6*wet),np.clip(.66-.10*fibre+.15*cr-.34*wet-.15*inside,.12,.9),wet*.30*(.7+.4*fibre),np.zeros(len(p))
J=Body(); J.cone("jaw",(0,.80,-1.09),(0,.700,-1.46),.165,.110,FLANK,.05); J.ball("jaw",(0,.690,-1.44),(.235,.062,.215),FLANK,.04); J.ball("jaw",(0,.775,-1.43),(.205,.055,.200),MAW,.02,cut=True)
for i,(x,z,l) in enumerate(((.17,-1.18,.070),(.10,-1.11,.085),(.205,-1.31,.045))): horn(J,"jaw",(x,.71,z),(x*1.02,.67,z+.004),(x*1.01,.668-l*.72,z+.012),.044,.015,FLANK,.034,True)
def chin(p,n):
    C,h,rough,lump,deep=bark(p,n); gum=step(.2,.6,n[:,1])*step(-1.18,-1.24,p[:,2])*step(.225,.205,SOFT(p)); C=over(C,over(rgb('34151a'),rgb('7a3b40'),np.clip(.5+lump,0,1)),gum*.9); return C,h,np.clip(rough-gum*.4,.25,.95),np.zeros(len(p)),np.zeros(len(p))
# ---- nails ----
K=Body(); CLAWS=[]
for leg,x,z,r,js,gap in FEET:
    for j in js:
        tx,tz=toe(leg,x,z,j,gap); d=unit(V(tx-x,0,(tz-z)*1.25)); big=(.0600 if leg=="f" else .0545)*(1-.05*abs(j)); K.cone(leg+"*3",V(tx,.118,tz)-d*.022,V(tx,.020,tz)+d*.020,big*.80,big,HORN,.004,True); K.cone(leg+"*3",V(tx,.060,tz)+d*.016,V(tx,.010,tz)+d*.052,big*.66,big*.62,HORN,.030,True); CLAWS.append((V(tx,.07,tz),d))
def _gap(p): x=np.abs(p[...,0]); q=np.stack([x,p[...,1]*0,p[...,2]],-1); d=np.sort(np.stack([np.linalg.norm((q-a)*V(1,0,1),axis=-1) for a,_ in CLAWS]),0); return (d[1]-d[0])-.0085
K.shapes.append(Made("fl3",_gap,(-.95,-.05,-1.1),(.95,.35,1.1),HORN,.006,True))
K.shapes.append(Made("fl3",lambda p:p[...,1]-.003,(-.95,-.25,-1.1),(.95,.02,1.1),HORN,.004,True))
def nail(p,n):
    y=p[:,1]; q=p*V(1,.16,1); fibre=cloud(q,.0065,300,3); lump=cloud(p,.03,301,3); ring=np.sin(y*150+3*noise(p,.05,302)); c=cells(p*V(1,.35,1),.034,303); cr=step(.06,.014,c[1])*step(-.1,.4,lump); C=over(rgb('4d3524'),rgb('9a7148'),np.clip(.44+.46*fibre+.35*lump,0,1)); C=over(C,rgb('23170f'),np.clip(step(.115,.150,y)*.75+cr*.75,0,.9)); C=over(C,rgb('c09a68'),step(.075,.015,y)*.42); return C,.0011*fibre+.0011*ring+.0010*lump-.0016*cr,np.clip(.50-.10*fibre+.2*cr,.3,.9),np.zeros(len(p)),np.zeros(len(p))
def nail_cut(p,n): c=np.array([np.minimum(np.linalg.norm(p-a,axis=1),np.linalg.norm(p-a*V(-1,1,1),axis=1)) for a,_ in CLAWS]); k=c.argmin(0); d=np.array([q for _,q in CLAWS])[k]*np.stack([np.sign(p[:,0]),p[:,0]*0+1,p[:,0]*0+1],1); return (k*2+(p[:,0]>0))*2+(np.einsum('ij,ij->i',n,d)<-.05)

# ---- build ----
class Skin(Sheet):
    # Keeps a fifth picture: bare skin under the resin, and on resin, when each bit breaks off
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
N0=int(os.environ.get("SHEET","2048")); TALL=.945; quick=float(os.environ.get("QUICK","1"))
hidep=Part(B,.0100*quick,30000,folds,coat,hide_cut,1.); hidep.denser={2:1.35,3:1.35,16:.6,6:.5,9:.5,12:.5,15:.5}
lipp=Part(S,.0062*quick,6000,lipped,lip,lambda p,n:np.where(n[:,2]*np.cos(fan(p))-n[:,0]*np.sin(fan(p))>.25,2,0)+(p[:,0]>0),1.35)
jawp=Part(J,.0075*quick,1700,None,chin,lambda p,n:(n[:,1]>.25).astype(int),1.); nailp=Part(K,.0058*quick,5200,None,nail,nail_cut,1.); resin=[]
for f in FL:
    b=Body(); b.shapes=[f]; size=(f.u1-f.u0+f.tuck)*2*f.w; q=Part(b,.0088*quick if f.w>.13 else .0068*quick,int(np.clip(size*5200,320,1700)),None,f.look,(lambda f:lambda p,n:(np.einsum('ij,ij->i',n,f.out(p))<-.10).astype(int))(f),1.,2); q.denser={1:.30}; q.even=True; q.flake=f; resin.append(q)
nailp.prune([hidep],.010); lipp.prune([hidep],.030)
for q in resin: q.prune([hidep],.030)
parts=[hidep,lipp,jawp,nailp]+resin; flat=lay(parts,TALL); sheet=Skin(N0); M=Animal(names); Y=[]; trunk=Body(); trunk.shapes=[q for q in B.shapes if q.bone in ("body","chest","neck","head","tail1","tail2","tail3") and not q.cut]
def add(P,N,U,F,w,off,mark,T=None,tint=(1,1,1)): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(mark,float),(len(P),)))
def bound(f):
    # A flake moves as one piece, with whatever the hide under its middle does
    w=weights(trunk,f.mid[None],names,.075)[0]; w=w/w.sum()
    if abs(f.v)>.62 and f.u0<u_(-.4): w=w*.72; w[names.index("fr1" if f.v>0 else "fl1")]+=.28
    return w
for q,(P,N,U,F,_) in zip(parts,flat):
    N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T)
    if q in resin: add(P,N,U,F,bound(q.flake),2,1.,T,np.repeat(np.clip(hide_at(P)*4,0,1)[:,None],3,1)); continue
    if q is hidep: w=weights(B,P,names,.055); w=w/w.sum(1,keepdims=True); head=w[:,[3]+[names.index(a+b+"3") for a in "fh" for b in "lr"]].sum(1); add(P,N,U,F,w,1-step(.35,.65,head),0.,T)
    elif q is nailp: w=weights(K,P,names,.004); add(P,N,U,F,w/w.sum(1,keepdims=True),0,0.,T)
    else: add(P,N,U,F,M.one("jaw" if q is jawp else "head"),0,0.,T)
say("skin painted")
# Strings hanging off the lip and the runs, all cut from one strip of clear resin along the bottom of the sheet
TILE=[(i/8+.004,TALL+.004,.117,.048) for i in range(8)]
for i in range(8):
    def string(u,v,i=i): p=np.stack([np.cos(u*6.283)*.02+i,v*.2,np.sin(u*6.283)*.02],1); f=cloud(p*V(1,.3,1),.02,310+i,2); C=over(rgb('c96a18'),rgb('ffc257'),np.clip(.45+.4*f+.35*v,0,1)); return C,.0004*f,np.full(len(u),.10)
    x0,y0,w_,h_=int(TILE[i][0]*N0),int(TILE[i][1]*N0),int(TILE[i][2]*N0),int(TILE[i][3]*N0); sheet.tile(x0,y0,w_,h_,.08,.2,string); sheet.H[y0:y0+h_,x0:x0+w_,3]=.75
def drop(at,p,l,r,mark,off,i):
    # A thread with a bead on the end
    p=V(*p); n0=len(M.b); M.horn(at,p+V(0,r*1.2,0),p-V(0,l*.5,0),p-V(0,l,0),r*.62,TILE[i%8],off,6,5,blunt=.40); Y.append(np.full(len(M.b[-1]['P']),mark)); c=p-V(0,l+r*.5,0); k=np.linspace(0,1,6); q=np.linspace(0,2*np.pi,8); G=np.array([[c+V(np.sin(a*np.pi)*np.cos(b)*r,np.cos(a*np.pi)*r*(1.55 if a<.5 else 1.),np.sin(a*np.pi)*np.sin(b)*r) for b in q] for a in k]); P=G.reshape(-1,3); N=unit(P-c); t=TILE[(i+3)%8]; U=np.array([(t[0]+t[2]*(.06+.88*b/7),t[1]+t[3]*(.08+.84*a/5)) for a in range(6) for b in range(8)]); F=np.array([f for a in range(5) for b in range(7) for f in ((a*8+b,a*8+b+1,a*8+b+8),(a*8+b+1,a*8+b+9,a*8+b+8))]); X=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',X,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]; add(P,N,U,F,M.one(at) if isinstance(at,str) else at,off,mark)
r=np.random.default_rng(4)
for k in range(2,15):
    _,_,low,a=FLUTES[k]
    if k%2==0 or r.random()<.3: drop("head",low+V(0,-.012,.0),r.uniform(.045,.13),r.uniform(.0065,.0100),3.,0,k)
for i,f in enumerate(FL):
    for at,l,w in f.drips:
        d=1 if f.v>=0 else -1; q=place(at,f.v+d*(f.w+l)); c=V(np.interp(at,LEN,SP[:,0]),0,0); n_=f.out(q[None])[0]; q=q+n_*(float(f.rise(at))+.010); luck=float(f.shard(q[None])[0]); drop(bound(f),q+V(0,w*.30,0),w*.9+r.uniform(.02,.07),w*.30,1.02+.9*np.clip(luck,0,1),2,i)
sheet.save("ambermaw"); flags=np.concatenate(Y); M.finish("ambermaw",bones,near=.07,reach=.55,flags=lambda P,N,off:flags)
print("EYES",[round(float(x),3) for x in EYE],BALL)
