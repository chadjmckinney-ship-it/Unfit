import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Lanternback, from the concept of 2026-12-26: a wading grazer on four stilts, damp ivory skin going to
# violet over the back, and out of its spine a stand of gilled fungus with amber hanging off the rims.
# Every lobe of the fan has a bone of its own, so the game can fold it up and let it move.
# Run: blender -b --python art/lanternback.py -- <folder>, then art/bake_painted.gd
IVORY,VIOLET,GILL='cdbba3','6b4a7c','a88fa6'
F1,F2,F3,F4=(.27,1.55,-.66),(.335,1.185,-.44),(.36,.72,-.60),(.37,.25,-.62); H1,H2,H3,H4=(.24,1.56,.48),(.325,1.14,.30),(.355,.765,.66),(.37,.25,.63)
bones=[["body",-1,[0,1.60,.25]],["chest",0,[0,1.55,-.45]],["neck",1,[0,1.42,-.80]],["neck2",2,[0,1.245,-1.50]],["head",3,[0,1.225,-2.14]],["jaw",4,[0,.985,-2.38]],
 ["tail1",0,[0,1.66,.66]],["tail2",6,[0,1.55,.88]],["tail3",7,[0,1.43,1.07]],["fan",1,[0,1.80,-.36]]]
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones)
    bones+=[["f%s1"%s,1,f(F1)],["f%s2"%s,n,f(F2)],["f%s3"%s,n+1,f(F3)],["h%s1"%s,0,f(H1)],["h%s2"%s,n+3,f(H2)],["h%s3"%s,n+4,f(H3)],["f%s4"%s,n+2,f(F4)],["h%s4"%s,n+5,f(H4)]]
FAN=[b[0] for b in bones].index("fan")
bones+=[["crown",FAN,[0,2.18,-.26]],["frontl",FAN,[-.07,2.02,-.84]],["frontr",FAN,[.07,2.02,-.84]],["sidel",FAN,[-.10,2.04,-.46]],["sider",FAN,[.10,2.04,-.46]],["back",FAN,[0,1.98,.16]]]
names=[b[0] for b in bones]
EYE=V(.110,1.060,-2.485); BALL=.046; GAZE=unit(V(.88,.06,-.47))
SOFT=lambda p:np.abs(p[...,0])
rgb=col

# ---- the animal itself ----
B=Body()
B.ball("chest",(0,1.535,-.50),(.300,.310,.50),IVORY,.10)
B.ball("body",(0,1.60,.20),(.262,.240,.56),IVORY,.16)
B.ball("body",(0,1.590,.50),(.275,.245,.31),IVORY,.10)
B.cone("chest",(0,1.42,-.62),(0,1.45,-.10),.195,.185,IVORY,.12)
B.cone("body",(0,1.46,-.12),(0,1.55,.36),.180,.130,IVORY,.12)
lobe(B,"body",(.075,1.795,-.02),(.070,1.790,.52),.062,.75,VIOLET,.09,(0,1,0),True)
# Neck: deep where it leaves the chest, dipping, then level out to the head
B.cone("neck",(0,1.475,-.72),(0,1.330,-1.14),.262,.196,IVORY,.12)
B.cone("neck",(0,1.330,-1.14),(0,1.240,-1.55),.196,.152,IVORY,.07)
B.cone("neck2",(0,1.240,-1.55),(0,1.250,-1.92),.152,.120,IVORY,.06)
B.cone("neck2",(0,1.250,-1.92),(0,1.205,-2.22),.122,.122,IVORY,.09)
lobe(B,"neck",(.150,1.42,-.70),(.082,1.225,-1.52),.070,.7,IVORY,.06,pair=True)
lobe(B,"neck",(.070,1.21,-.86),(.050,1.105,-1.56),.062,.8,IVORY,.05,pair=True)
lobe(B,"neck2",(.070,1.27,-1.40),(.060,1.290,-2.10),.050,.8,VIOLET,.05,pair=True)
# Head: a long wedge, wide at the eyes, narrow over a soft hanging lip
B.ball("head",(0,1.150,-2.330),(.116,.112,.190),IVORY,.06,rot=-.45)
B.cone("head",(0,1.145,-2.350),(0,1.040,-2.530),.106,.100,IVORY,.06)
B.cone("head",(0,1.040,-2.530),(0,.935,-2.680),.096,.058,IVORY,.05)
B.cone("head",(0,.935,-2.680),(0,.888,-2.738),.056,.034,IVORY,.03)
B.cone("head",(0,1.020,-2.330),(0,.950,-2.530),.078,.066,IVORY,.05); B.cone("head",(0,1.150,-2.060),(0,1.030,-2.300),.086,.078,IVORY,.10); B.cone("head",(0,1.030,-2.300),(0,.925,-2.500),.078,.054,IVORY,.06); B.cone("head",(.040,.950,-2.400),(.062,.912,-2.520),.040,.032,IVORY,.03,True)
lobe(B,"head",(.058,1.070,-2.605),(.100,1.140,-2.360),.026,.8,IVORY,.035,(0,1,0),True)      # brow
lobe(B,"head",(.090,.975,-2.560),(.104,1.015,-2.340),.028,.8,IVORY,.034,(1,0,0),True)       # cheek
B.ball("head",tuple(EYE-GAZE*.010),(.060,.056,.062),IVORY,.022,True)
for t0,t1 in zip(np.linspace(-1,1,13)[:-1],np.linspace(-1,1,13)[1:]):       # the lip, a horseshoe
    lip=lambda t:(.078*np.sign(t)*np.abs(t)**.62,.876+.020*t*t+.040*t**6,-2.742+.250*t*t); B.cone("head",lip(t0),lip(t1),.022,.022,IVORY,.022)
def LIP(t): return V(.078*np.sign(t)*np.abs(t)**.62,.862+.020*t*t+.030*t**6,-2.742+.250*t*t)
def opening(m):
    # An almond between two lids. Behind the eyeball lies a shut lid, seen when the game hides the eye
    g=GAZE*V(m,1,1); a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a); c=EYE*V(m,1,1)
    def f(p):
        q=p-c; u,v,w=q@a*m,q@b,q@g; v=v+.16*u; wide=np.hypot(u/.0440,v/np.where(v>0,.0300,.0270)); return np.maximum(np.maximum((wide-1)*.024,.010-w),BALL*.86-np.linalg.norm(q,axis=-1))
    return f
for m in (1,-1): c=EYE*V(m,1,1); B.shapes.append(Made("head",opening(m),c-.085,c+.085,IVORY,.006,True))
B.ball("head",(.030,.944,-2.716),(.0070,.0100,.0170),IVORY,.008,True,cut=True,rot=-.6)
B.cone("head",(0,.872,-2.470),(0,.846,-2.700),.052,.046,IVORY,.014,cut=True)
# Front legs
lobe(B,"f*1",(.225,1.700,-.70),(.335,1.150,-.445),.165,.72,IVORY,.07,pair=True)
B.cone("f*1",(.255,1.49,-.66),(.330,1.20,-.47),.160,.104,IVORY,.08,True)
lobe(B,"f*1",(.300,1.56,-.52),(.350,1.13,-.390),.070,.8,IVORY,.035,pair=True)
B.ball("f*2",(.340,1.175,-.420),(.088,.092,.088),IVORY,.05,True)
B.cone("f*2",(.335,1.170,-.45),(.357,.80,-.585),.098,.068,IVORY,.05,True)
lobe(B,"f*2",(.378,1.17,-.49),(.378,.80,-.610),.046,.85,IVORY,.024,pair=True)
lobe(B,"f*2",(.318,1.10,-.40),(.345,.78,-.548),.040,.85,IVORY,.024,pair=True)
# Hind legs
B.ball("h*1",(.205,1.505,.505),(.190,.300,.265),IVORY,.10,True)
B.cone("h*1",(.235,1.47,.47),(.322,1.165,.330),.200,.120,IVORY,.08,True)
lobe(B,"h*1",(.300,1.60,.42),(.352,1.14,.270),.092,.62,IVORY,.036,pair=True)
lobe(B,"h*1",(.290,1.56,.62),(.345,1.10,.420),.084,.62,IVORY,.034,pair=True)
B.ball("h*2",(.330,1.135,.268),(.080,.092,.072),IVORY,.04,True)
B.cone("h*2",(.328,1.120,.335),(.350,.850,.575),.112,.074,IVORY,.06,True)
lobe(B,"h*2",(.360,1.10,.40),(.368,.86,.600),.056,.8,IVORY,.026,pair=True)
B.cone("h*2",(.335,1.02,.475),(.353,.800,.700),.036,.028,IVORY,.030,True)
# Knees, shins and broad splayed feet
FEET=(("f",F3,F4,-.645),("h",H3,H4,.605)); TOES=(-1.36,-.68,0.,.68,1.36)
def toe(leg,cx,cz,a,m=1): k=1. if abs(a)<1.2 else .90; return V(np.sin(a)*k*m,0,-np.cos(a)*k*(1.06 if a==0 else 1.))
for leg,k,a,cz in FEET:
    b=leg+"*3"; x=a[0]; bk=1 if leg=="f" else -1
    B.ball(b,k,(.078,.084,.082),IVORY,.030,True); B.ball(b,(k[0]+.028,k[1]+.012,k[2]-.042*bk),(.040,.046,.034),IVORY,.016,True); B.ball(b,(k[0]-.034,k[1]-.020,k[2]-.036*bk),(.032,.036,.030),IVORY,.014,True)
    B.cone(b,(k[0],k[1]-.03,k[2]),(x,.30,a[2]),.066,.060,IVORY,.04,True)
    lobe(B,b,(k[0]+.034,k[1]-.05,k[2]-.010),(x+.030,.27,a[2]-.018),.026,.9,IVORY,.018,pair=True); lobe(B,b,(k[0]-.020,k[1]-.05,k[2]+.044),(x-.012,.27,a[2]+.046),.022,.9,IVORY,.016,pair=True)
    b=leg+"*4"
    B.cone(b,(x,.30,a[2]),(x,.20,cz),.062,.086,IVORY,.03,True); B.cone(b,(x,.20,cz),(x,.075,cz),.086,.125,IVORY,.035,True)
    for t in TOES:
        d=toe(leg,x,cz,t); w=.042 if t==0 else .038; j=V(x,0,cz)
        B.cone(b,j+d*.050+V(0,.225,0),j+d*.150+V(0,.118,0),.044,.046,IVORY,.030,True); B.cone(b,j+d*.150+V(0,.118,0),j+d*.222+V(0,.050,0),.046,w,IVORY,.020,True); B.ball(b,j+d*.150+V(0,.128,0),(.044,.040,.044),IVORY,.016,True); B.ball(b,j+d*.236+V(0,.040,0),(w*1.08,w*1.0,w*1.10),IVORY,.012,True)
    B.cone(b,(x,.150,cz+.06),(x,.045,cz+.150),.045,.043,IVORY,.03,True)
# The fin over its rump: a pleated leaf, roofed along the middle, thin at the rim
R0,RD=V(0,1.735,.600),unit(V(0,-.50,.80)); RU=V(0,RD[2],-RD[1]); RL=.80
def rump(p):
    # Along it 0..1, across it -1..1 of its half width, and metres above its middle sheet
    q=p-R0; s=(q@RD)/RL; t=np.clip(s,0,1.1); half=.075+.300*step(-.10,.60,t)-.32*step(.52,1.10,t)**1.15; x=q[...,0]; edge=x/np.maximum(half,.02); h=(q@RU)-(.075*np.sin(np.clip(s,0,1)*3.0)*1.-.62*x*x/np.maximum(half,.06)*np.clip(t*1.2,0,1))
    return s,edge,h,half
def fin(p):
    s,e,h,half=rump(p); jag=1+.035*np.sin(e*19)+.02*np.sin(s*41); long=1.02-.10*np.abs(e)**1.5+.030*np.cos(e*14); thick=.013+.055*np.clip(1-s*1.7,0,1)**2; k=.012
    a=(np.abs(e)-jag)*half; b=(s-long)*RL; c=np.abs(h+thick*.4)-thick; d=np.maximum(np.maximum(a,b),c); return np.maximum(d,(-s-.02)*RL)*.72
B.shapes.append(Made("tail2",fin,(-.40,1.10,.50),(.40,1.90,1.42),VIOLET,.030))
FLOOR=Made("fl4",lambda p:p[...,1]-.004,(-.75,-.25,-1.2),(.75,.02,1.2),IVORY,.006,True); B.shapes.append(FLOOR)

# ---- the fan ----
class Cap:
    # One bracket of fungus: a drooping cap, gills running down under it onto a stalk that leans back to the spine.
    # top: middle of the cap. out: the way it grows. tip: how far the cap is tipped, up at the outer rim if more than 0
    # corner: how much lower the rim hangs between those, which lifts its sides so you look up into the gills
    # wide, long, short: from the middle to the rim sideways, outward and back. drop: how far the rim hangs there
    def __init__(s,bone,top,out,tip,wide,long,short,drop,foot,stalk,q,seed,corner=0.):
        s.bone,s.tone,s.k,s.cut=bone,col(GILL),.070,False; s.c=V(*top); o=unit(V(*out)*V(1,0,1)); up=V(0,1,0); s.o=unit(o*np.cos(tip)+up*np.sin(tip)); s.n=unit(up*np.cos(tip)-o*np.sin(tip)); s.t=np.cross(s.n,s.o)
        s.wide,s.long,s.short,s.drop,s.q,s.seed,s.corner=wide,long,short,drop,q,seed,corner; f=V(*foot)-s.c; s.lean=V(f@s.t,f@s.o); s.h=-(f@s.n); s.r=stalk
        pts=[s.c+s.t*a*wide*1.1+s.o*(b*long*1.1 if b>0 else b*short*1.1)+s.n*c for a in (-1,0,1) for b in (-1,0,1) for c in (.08,-max(drop)-corner-.10)]+[V(*foot)+V(a*stalk*1.5,b,c*stalk*1.5) for a in (-1,1) for b in (-.06,.1) for c in (-1,1)]
        s.lo=np.min(pts,0)-.03; s.hi=np.max(pts,0)+.03
    def lay(s,p):
        q=p-s.c; u,v,h=q@s.t,q@s.o,q@s.n
        def polar(u,v,extra=0.):
            e=np.where(v>0,s.long,s.short); x,y=u/s.wide,v/e; r=np.hypot(x,y)+1e-6; c,z=x/r,y/r; th=np.arctan2(x,y); w=1+.060*np.sin(3*th+s.seed*1.7)+.040*np.sin(5*th+s.seed*2.9)+.012*np.sin(13*th+s.seed)+.007*np.sin(29*th+s.seed*3.); return r/w,th,c,z
        r0,th0,c,z=polar(u,v); fall=s.drop[0]*c*c+np.where(z>0,s.drop[1],s.drop[2])*z*z+s.corner*(2*c*z)**2
        ruffle=np.clip(r0,0,1.1)**3*(.030*np.sin(4*th0+s.seed)+.018*np.sin(9*th0+s.seed*2.3)); top=-fall*np.clip(r0,0,1.25)**2.3+ruffle-.075*step(.80,1.06,r0)
        d=np.clip((top-h)/(s.h-0.),0,1.15); a=d**1.25; ru,th,_,_=polar(u-s.lean[0]*a,v-s.lean[1]*a); w=step(.10,.45,d); return h,top,r0*(1-w)+np.minimum(ru,r0)*w,ru,th,d
    def f(s,p):
        h,top,r0,ru,th,d=s.lay(p); mean=(s.wide+.5*(s.long+s.short))/2; k=s.r/mean; thick=.017+(s.h+.06)*np.clip((1-ru)/(1-k),0,1.0)**s.q+.012*np.exp(-((1-r0)/.05)**2)
        a=h-top; b=top-thick-h; c=(r0-1)*mean*.8; e=np.maximum(.030-np.abs(a-c),0)/.030; m=np.maximum(a,c)+e*e*.030*.25; return np.maximum(m,b)
    def d(s,p):
        e=.004; f=s.f(p); g=np.sqrt(sum(((s.f(p+x*e)-f)/e)**2 for x in np.eye(3))); return np.clip(f/np.maximum(g,.35),-.3,.3)
    def look(s,p):
        # How far off this cap's skin a spot is, whether it is on the gills, and where among them
        h,top,r0,ru,th,d=s.lay(p); f=s.f(p); return np.abs(f),(top-h)>.020+.012*np.exp(-((1-r0)/.05)**2),r0,ru,th,d
CAPS=[Cap("crown",(0,2.840,-.25),(0,0,-1),.10,.86,.94,1.0,(.17,.16,.44),(0,1.76,-.30),.235,1.02,1,.16)]
for m,s_ in ((1,"r"),(-1,"l")):
    CAPS.append(Cap("front"+s_,(m*.36,2.430,-1.12),(m*.50,0,-.86),.07,.52,.84,.50,(.08,.32,.05),(m*.05,1.66,-.92),.130,1.15,2 if m>0 else 7))
    CAPS.append(Cap("side"+s_,(m*.42,2.400,-.50),(m*1.,0,.06),.32,.62,.46,.36,(.30,.05,.04),(m*.07,1.74,-.44),.150,1.12,3 if m>0 else 9))
CAPS.append(Cap("back",(0,2.330,.38),(0,0,1),-.02,.62,.64,.44,(.14,.30,.04),(0,1.72,.10),.130,1.15,5))
STEM=Body()
horn(STEM,"fan",(0,1.50,-1.10),(0,1.70,-.94),(0,2.12,-.80),.105,.090,GILL,.14)
horn(STEM,"fan",(.035,1.60,-.86),(.050,1.86,-.72),(.105,2.20,-.76),.105,.085,GILL,.08,True)
horn(STEM,"fan",(.050,1.72,-.44),(.065,1.92,-.44),(.130,2.22,-.47),.110,.090,GILL,.08,True)
horn(STEM,"fan",(0,1.70,-.34),(0,2.00,-.28),(0,2.40,-.28),.165,.160,GILL,.10)
horn(STEM,"fan",(0,1.74,.22),(0,1.90,.12),(0,2.14,.18),.085,.080,GILL,.08)
WHOLE=Body(); WHOLE.shapes=[q for q in B.shapes if q is not FLOOR]+STEM.shapes+CAPS+[FLOOR]
quick=float(os.environ.get("QUICK","1")); CELL=.0070*quick
trunk=Part(B,CELL*1.5,30000)      # the animal with no fan on it: says where the fan starts, and is what is left when it is cut away
def fanned(p): return step(.004,.050,spread(trunk.read,p))*(p[:,1]>1.40)*(p[:,2]<.99)*(p[:,2]>-2.1)*(1-step(.66,.72,p[:,2])*(p[:,1]<1.9))
def streaked(p): return step(.006,.115,spread(trunk.read,p)+.055*grain(p,.030,15,.05)+.02*noise(p,.05,16))*(fanned(p)>0)
def which(p):
    # The cap each spot belongs to, and where on it
    def f(p):
        best=np.full(len(p),9.); out=np.zeros((len(p),6))
        for i,c in enumerate(CAPS):
            on=np.flatnonzero(((p>c.lo-.05)&(p<c.hi+.05)).all(1))
            if not len(on): continue
            d,under,r0,ru,th,dep=c.look(p[on]); w=d<best[on]; k=on[w]; best[k]=d[w]; out[k]=np.stack([d*0+i,under,r0,ru,th,dep],1)[w]
        return out
    return spread(f,p)
MEAN=np.array([(c.wide+.5*(c.long+c.short))/2 for c in CAPS]); SEED=np.array([c.seed for c in CAPS],float)
def gills(p,k):
    # Blades about 2 cm apart wherever they are: every other one stops short as they crowd together down the stalk
    i=k[:,0].astype(int); ru=np.clip(k[:,3],.02,1.2); th=k[:,4]+.55*k[:,5]**1.5+.030*noise(p,.16,11)+.014*noise(p,.06,12); L=np.log2(np.clip(ru*MEAN[i]*6.283/.021,12,400)/12); lo=np.floor(L); t=step(.25,.75,L-lo); out=0
    for e,w in ((0,1-t),(1,t)): n=12*2**(lo+e); out=out+w*np.abs(np.sin(th*n*.5+SEED[i]))
    return out            # 0 in the groove, 1 on the blade
def pleats(p,k): th=k[:,4]+.05*noise(p,.12,13); return .5+.5*np.sin(th*34+2.*noise(p,.20,14)+SEED[k[:,0].astype(int)])

# ---- which way the skin runs ----
WAY=[unit(V(0,-.42,-.86)),unit(V(0,.02,1)),V(0,1,0),unit(V(0,-.55,.84)),unit(V(0,1,.22))]
def zones(p):
    x,y,z=SOFT(p),p[:,1],p[:,2]; head=step(-2.05,-2.25,z); neck=step(-.70,-1.02,z)*(1-head); tail=step(.60,.80,z)*step(1.12,1.26,y); leg=np.clip(step(1.42,1.16,y)*(1-tail)+step(.20,.30,x)*step(1.70,1.35,y),0,1)*(1-head)*(1-neck); return head,neck,leg,tail,np.clip(1-head-neck-leg-tail,0,1)
def grain(p,size,seed,k=.10,z=None):
    # Noise drawn out along the way the skin runs on each part of it
    q=p+.012*np.stack([noise(p,.09,seed+1),noise(p,.09,seed+2),noise(p,.09,seed+3)],1); out=np.zeros(len(p))
    for w,d in zip(zones(p) if z is None else z,WAY):
        on=np.flatnonzero(w>.01)
        if len(on): a=q[on]; out[on]+=w[on]*noise(a-np.outer(a@d,d)*(1-k),size,seed)
    return out
def eyeward(p):
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1)-EYE; return q,np.linalg.norm(q,axis=1)
def folds(p):
    z=zones(p); x,y,zz=SOFT(p),p[:,1],p[:,2]; head,neck,leg,tail,trunk_=z; f=fanned(p); _,d=eyeward(p); clear_=step(.060,.150,d)
    crease=lambda size,seed:step(0,.42,np.abs(grain(p,size,seed,.06,z)+.35*grain(p,size*.5,seed+4,.08,z)))
    skin=.0085*(neck*.95+trunk_*.80+leg*.42+head*.30*step(-2.62,-2.40,zz)+tail*.3)*(crease(.085,21)-.6)+.0045*cloud(p,.09,22,2)*(1-head*.7)
    # Loose rings at the knees and over the ankles, and a pad on every joint of every toe
    w=noise(p,.06,23)
    for ky,kz,r in ((F3[1],F3[2],.075),(H3[1],H3[2],.075)): skin=skin+.0040*np.exp(-((y-ky)**2+(zz-kz)**2)/r**2)*np.sin((y-ky)*150+3*w)
    skin=skin+.0034*np.exp(-((y-.285)/.045)**2)*leg*np.sin(y*165+3*w)*step(.5,.45,y)
    for leg_,_,a,cz in FEET: r=np.hypot(x-a[0],zz-cz); skin=skin+.0030*step(.10,.13,r)*step(.27,.25,r)*np.sin(r*150+1.5*w)*step(.24,.18,y)
    skin=skin*clear_+.0022*np.cos((d-.060)*330)*step(.110,.072,d)*step(.050,.056,d)
    on=np.flatnonzero(f>.01); h=skin*(1-f)
    if len(on):
        q=p[on]; k=which(q); g=gills(q,k); under=k[:,1]>.5; rim=step(.99,.90,k[:,2]); deep=step(1.0,.45,k[:,5]); h[on]+=f[on]*np.where(under,.0085*(g-.5)*(.35+.65*rim)*(.45+.55*deep),.0070*(pleats(q,k)-.5)*step(.10,.45,k[:,2]))
    s,e,hh,half=rump(p); t=np.flatnonzero((tail>.05)&(s>.08)&(p[:,2]>.70)); h[t]+=.0050*np.sin(e[t]*np.pi*(9 if True else 1))*np.clip(s[t]*1.5,0,1)*(1-leg[t]); return h

# ---- colour ----
def pearl(p,size,much,seed):
    c=cells(p,size,seed); r=.10+.16*np.clip((c[2]-much)/(1-much),0,1); return step(r,r*.45,c[0])*step(much-.01,much+.01,c[2])
def coat(p,n):
    zs=zones(p); head,neck,leg,tail,trunk_=zs; x,y,z=SOFT(p),p[:,1],p[:,2]; lump=cloud(p,.07,30,3); rag=cloud(p,.022,31,3); fine=grain(p,.0045,32,.12,zs); strand=grain(p,.012,36,.10,zs); line=np.abs(grain(p,.034,40,.055,zs)+.38*grain(p,.015,44,.07,zs)); cr=step(.15,.01,line)
    pore=cells(p,.0052,48); peb=1-np.exp(-(pore[1]/.24)**1.3)
    # Ivory, warmer and pinker down the legs, bruised with lilac where it is thin
    C=over(rgb('b49d80'),rgb('e6d7ba'),np.clip(.58+.20*strand+.12*fine+.26*lump,0,1)); C=over(C,rgb('b58f86'),np.clip(leg*step(1.25,.55,y)*.62+.20*step(.1,.6,cloud(p,.13,49,3)),0,.75)); C=over(C,rgb('8f7596'),step(.15,.65,cloud(p,.11,50,3))*(.30*leg+.24*neck+.22*trunk_))
    # Violet over the top, breaking up into scales and streaks as it comes down
    spine=neck*step(-.22,.55,n[:,1]+.16*rag+.26*strand)+trunk_*step(1.45,1.69,y+.060*lump+.045*rag+.060*strand+.030*n[:,1])+leg*step(1.30,1.62,y+.07*lump+.05*rag+.06*strand)*.95+head*step(.10,.70,n[:,1]+.20*rag+.14*strand)*step(-2.70,-2.44,z)*.72; spine=np.clip(spine,0,1)
    v=over(rgb('4d3160'),rgb('a386b8'),np.clip(.44+.34*strand+.18*fine+.28*lump,0,1)); v=over(v,rgb('83305c'),np.clip(neck*step(.45,.95,n[:,1])*.75+trunk_*step(.35,.85,cloud(p,.10,51,3)+.25*step(.10,.0,x))*.45,0,.8)); plate=cells(p*V(1,1,.8),.026,52); v=over(v,v*.55,step(.10,.02,plate[1])*.55*(1-neck*.6)); C=over(C,v,spine*.95)
    # Fin: crimson above with violet pleats, gilled underneath, turquoise at the rim
    s,e,hh,half=rump(p); fin_=tail*step(.06,.20,s)*step(-.03,.0,hh+.03)*(1-step(1.02,1.10,np.abs(e))*0); up=step(-.15,.25,n@RU); ray=.5+.5*np.sin(e*np.pi*9); T=over(over(rgb('351136'),rgb('8a2348'),np.clip(.35+.45*ray+.3*lump+.2*strand,0,1)),rgb('6d4a86'),step(.45,.0,s)*.7); D=over(rgb('7b6677'),rgb('d2c0b4'),np.clip(.35+.6*ray+.3*strand,0,1)); rim=np.maximum(step(.74,.98,s+.05*np.cos(e*14)),step(.80,.97,np.abs(e))*step(.35,.6,s)); F=over(D,T,up); F=over(F,over(rgb('145f80'),rgb('5cc4d4'),np.clip(.35+.5*ray+.3*fine,0,1)),rim*(.95-.35*up)); C=over(C,F,fin_)
    dew=np.clip(pearl(p,.030,.62,53)+pearl(p,.017,.80,54)*.8,0,1)*np.clip(spine+fin_*up,0,1)*(1-head*.6); C=over(C,rgb('e9dcf2'),dew*.88)
    C=over(C,C*rgb('c2a0a0'),np.clip(cr*(.50-.15*head),0,.8)); C=over(C,rgb('f1e6d2'),step(.50,.90,line)*(1-spine)*(1-fin_)*.30)
    # Feet: knuckled and pale, with worn nails and wet mud in the creases
    foot=step(.27,.16,y)*leg; C=over(C,rgb('97776a'),foot*.40); tipd=np.full(len(p),9.); nail=np.zeros(len(p))
    for leg_,_,a,cz in FEET:
        for t in TOES: d_=toe(leg_,a[0],cz,t); q=np.stack([x-a[0],y,z-cz],1)-d_*.268-V(0,.052,0); side_=np.cross(d_,V(0,1,0)); r=np.sqrt((q@side_/.026)**2+(q[:,1]/.030)**2+(q@d_/.050)**2); tipd=np.minimum(tipd,r)
    nail=step(1.12,.88,tipd); C=over(C,over(rgb('8d7264'),rgb('dcc8ac'),np.clip(.55+.3*rag+.4*fine,0,1)),nail*.9); C=over(C,rgb('33231f'),step(1.42,1.12,tipd)*(1-nail)*.55); mud=step(.055,.0,y+.03*rag); C=over(C,rgb('4b3c34'),mud*.45)
    # Face
    q,d=eyeward(p); g=q@GAZE; a_=unit(np.cross(V(0,1,0),GAZE)); b_=np.cross(GAZE,a_); u_,v_=q@a_,q@b_; w_=v_+.16*u_; al=np.hypot(u_/.0440,w_/np.where(w_>0,.0300,.0270)); lid=step(1.34,1.06,al)*step(-.006,.012,g)*step(BALL*1.8,BALL*1.45,d); ring=step(2.5,1.5,al+.12*rag)*step(1.2,1.4,al)*step(-.02,.01,g)*step(.115,.085,d)*head
    C=over(C,rgb('7a5e66'),ring*.50); C=over(C,rgb('1a1013'),lid*.92); shut=lid*step(BALL*.99,BALL*.92,d); C=over(C,over(rgb('8d7566'),rgb('c9b59c'),np.clip(.5+.5*rag+.4*lump,0,1)),shut); C=over(C,rgb('1a1013'),shut*step(.0042,.0016,np.abs(w_+.006+.006*np.cos(u_*48))))
    hole=np.linalg.norm((np.stack([x,y,z],1)-V(.031,.944,-2.722))/V(.009,.012,.020),axis=1); C=over(C,rgb('170c0d'),step(1.35,.75,hole)); mouth=(y<.872)*(z<-2.40)*(n[:,1]<-.25)*head; C=over(C,over(rgb('4a2029'),rgb('8d5058'),np.clip(.5+lump,0,1)),mouth*.9); lip_=head*step(.898,.876,y)*step(-2.46,-2.50,z)*(1-mouth); C=over(C,rgb('ddc3ae'),lip_*.45)
    # A whorl behind the eye, all the ear it has
    e2=np.stack([x*0,y-1.245,z+2.175],1); r=np.hypot(e2[:,1],e2[:,2]); wh=np.sin(np.arctan2(e2[:,1],e2[:,2])*1.-r*165)*step(.058,.040,r)*step(.045,.075,x); C=over(C,rgb('5a3560'),step(.2,.9,wh)*.65)
    h=.0010*strand+.0005*fine-.0022*cr+.0012*lump+.0007*peb*(1-spine*.5)+.0014*step(.02,.12,plate[1])*spine+.0016*dew-.0018*step(.2,.9,wh)+.0016*nail
    rough=.40-.08*peb+.12*cr+.10*foot-.16*dew+.05*lump-.12*spine*0-.18*nail+lid*.05-.18*mouth; thin=fin_*(.35+.65*rim); glow=.42*rim*fin_*(1-up*.6)+dew*.10; return C,h,np.clip(rough,.18,.9),glow,thin
def cap(p,n):
    k=which(p); i=k[:,0].astype(int); under=k[:,1]>.5; r0,ru,dep=k[:,2],k[:,3],k[:,5]; g=gills(p,k); pl=pleats(p,k); lump=cloud(p,.08,60,3); rag=cloud(p,.022,61,3); th=k[:,4]; a=np.stack([th*MEAN[i],ru*MEAN[i]*.10,SEED[i]*.7],1); fine=noise(a,.0050,62); strand=noise(a,.014,63)
    # Under it: ivory on the stalk, lavender on the blades, and wine up in the vault before the rim
    t=np.clip(np.minimum(ru,1.12-1.05*dep)+.05*lump+.03*strand,0,1.1); blade=np.clip(.10+.80*g+.22*strand+.16*fine,0,1); crown=(i==0)*1.; wine=step(.45,.82,t)*np.where(i==0,.92,.50); low=over(rgb('8a7683'),rgb('efe3d3'),blade); mid=over(rgb('7d6190'),rgb('d9c6d8'),blade); top_=over(rgb('4a0f2a'),rgb('9c2c4a'),blade); U=over(low,mid,step(.16,.52,t+.10*(1-dep)-.05)); U=over(U,top_,wine); U=over(U,rgb('ead8cf'),step(.12,.55,strand+.25*(g-.5))*step(1.02,.55,t)*step(.10,.30,t)*.50); rim=step(.925,.980,r0+.030*(g-.5)+.012*rag)*step(.42,.22,dep); teal=over(rgb('125f80'),rgb('5cc6d6'),np.clip(.30+.62*g+.25*fine,0,1)); U=over(U,rgb('8c78b8'),step(.76,.90,r0)*.60); U=over(U,teal,rim)
    U=over(U,U*.45,step(.32,.02,g)*.60)
    # On top: wet crimson in soft pleats, dusted with pearl, paler to the edge
    Tt=over(rgb('2e0716'),rgb('861a36'),np.clip(.44+.20*pl+.30*lump+.26*strand+.14*fine,0,1)); Tt=over(Tt,rgb('6d3a72'),np.clip(step(.80,.98,r0+.04*rag)*.72+step(.25,.75,cloud(p,.17,64,3))*.30,0,.85)); Tt=over(Tt,Tt*.6,step(.14,.0,pl)*.5); dew=np.clip(pearl(p,.026,.70,65)+pearl(p,.013,.80,66)*.8,0,1)*(1-under)*(.45+.55*step(.35,.9,r0)); Tt=over(Tt,rgb('f3dce6'),dew*.88); lipt=step(.965,1.0,r0); Tt=over(Tt,rgb('4fa5bd'),lipt*.40)
    C=np.where(under[:,None],U,Tt); h=np.where(under,.0026*(g-.5)+.0006*fine+.0006*strand,.0012*strand+.0010*lump+.0018*dew+.0022*(pl-.5)); rough=np.where(under,.56-.12*g,.47+.10*(1-pl)-.14*dew); thin=np.clip(step(.30,.95,r0),0,1)*np.where(under,1.,.8); glow=np.where(under,.42*rim*(.45+.55*g)+.07*step(.45,.8,ru)*g*(1-rim),dew*.10+.10*lipt); return C,h,np.clip(rough,.16,.9),glow,thin
def paint(p,n):
    f=streaked(p); a=np.flatnonzero(f<.999); b=np.flatnonzero(f>.001); out=[np.zeros((len(p),3))]+[np.zeros(len(p)) for _ in range(4)]
    for on,fn,w in ((a,coat,1-f),(b,cap,f)):
        if len(on):
            for o,g in zip(out,fn(p[on],n[on])): o[on]+=g*(w[on][:,None] if g.ndim>1 else w[on])
    return tuple(out)

# ---- cut it up to lay it flat ----
LEGS={"f":[V(.24,1.75,-.68),V(*F1),V(*F2),V(*F3),V(*F4),V(.37,-.05,-.645)],"h":[V(.20,1.75,.50),V(*H1),V(*H2),V(*H3),V(*H4),V(.37,-.05,.605)]}
def cut(p,n):
    who=weights(B,p,names,.03).argmax(1); right=(p[:,0]>0).astype(int); out=right+0; w=np.isin(who,[2,3]); out[w]=2+right[w]; w=who==4; out[w]=4+right[w]; w=who==5; out[w]=4+right[w]
    s,e,hh,half=rump(p); w=np.isin(who,[6,7,8])&(s>.05); out[w]=np.where((n@RU)[w]>.05,6,7)
    for k,leg in enumerate("fh"):
        for m,s_ in ((1,"r"),(-1,"l")):
            w=np.isin(who,[names.index(leg+s_+str(j)) for j in (1,2,3)]); q=p[w]*V(m,1,1); L=LEGS[leg][::-1]; ax=np.interp(q[:,1],[a[1] for a in L],[a[0] for a in L]); base=10+(k*2+(m>0))*20; out[w]=base+((q[:,0]-ax)<0)
            w=who==names.index(leg+s_+"4"); q=p[w]*V(m,1,1); a,cz=FEET[k][2],FEET[k][3]; v=np.stack([q[:,0]-a[0],q[:,2]-cz],1); D=np.array([unit(toe(leg,0,0,t))[[0,2]] for t in TOES]+[[0,1.]]); on=(v@D.T).argmax(1); far=np.linalg.norm(v,axis=1); lie=v[:,0]*D[on][:,1]-v[:,1]*D[on][:,0]; out[w]=np.where((far>.105)&(q[:,1]<.175),base+4+on*2+(lie>0),base+2+(v[:,0]>0)); sole=(n[w][:,1]<-.80)&(q[:,1]<.02); out[w]=np.where(sole,base+17,out[w])
    f=fanned(p)>.5
    if f.any(): k=which(p[f]); sector=np.clip(((k[:,4]+np.pi)/(2*np.pi)*4).astype(int),0,3); out[f]=100+k[:,0].astype(int)*8+np.where(k[:,1]>.5,2+sector,(k[:,4]>0)*0)
    return out

# ---- build ----
N0=int(os.environ.get("SHEET","2048")); TALL=.955
body=Part(WHOLE,CELL,62000,folds,paint,cut,1.); body.denser={4:1.9,5:1.9}
JAW=Body(); JAW.cone("jaw",(0,.985,-2.36),(0,.880,-2.62),.050,.034,IVORY,.03); JAW.ball("jaw",(0,.866,-2.650),(.040,.018,.050),IVORY,.02)
jaw=Part(JAW,.0055*quick,900,None,lambda p,n:tuple(coat(p,n)),lambda p,n:(n[:,1]>.2).astype(int),1.)
# What is under the fan when it has been cut off: the same back, seen only then
def scar(p,n):
    lump=cloud(p,.05,70,3); fib=grain(p,.010,71,.12); C=over(rgb('5a1d2a'),rgb('c98f86'),np.clip(.45+.4*fib+.35*lump,0,1)); return C,.0012*fib+.0010*lump,np.full(len(p),.4),np.zeros(len(p)),np.zeros(len(p))
stump=Part(B,CELL*1.5,16000,None,scar,lambda p,n:np.zeros(len(p),int),.45); deep=body.read(stump.P)<-.004; F_=stump.F[deep[stump.F].all(1)]; keep=np.unique(F_); to=np.zeros(len(stump.P),int); to[keep]=np.arange(len(keep)); stump.P,stump.N,stump.F=stump.P[keep],stump.N[keep],to[F_]
parts=[body,jaw,stump]; flat=lay(parts,TALL); sheet=Skin(N0); M=Animal(names); Y=[]
def bound(p):
    # The animal's own bones low down, the fan's from there up, each cap's own past the top of its stalk
    low=weights(B,p,names,.050); low/=low.sum(1,keepdims=True); f=fanned(p)*step(1.74,1.98,p[:,1]+.10*step(-.80,-1.05,p[:,2])*0); on=np.flatnonzero(f>.001); w=low*(1-f)[:,None]
    if len(on):
        q=p[on]; d=np.stack([c.look(q)[0] for c in CAPS],1); k=np.exp(-(d-d.min(1,keepdims=True))/.030); k/=k.sum(1,keepdims=True); dep=np.stack([c.lay(q)[5] for c in CAPS],1); up=step(.80,.42,(dep*k).sum(1)); g=np.zeros((len(q),len(names))); g[:,FAN]=1-up
        for i,c in enumerate(CAPS): g[:,names.index(c.bone)]+=up*k[:,i]
        w[on]+=g*f[on][:,None]
    return w/w.sum(1,keepdims=True)
def add(P,N,U,F,w,off,mark,T=None,tint=(1,1,1)): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(mark,float),(len(P),)))
for q,(P,N,U,F,_) in zip(parts,flat):
    N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T)
    if q is body: w=bound(P); firm=w[:,[names.index("head"),names.index("jaw")]+[names.index(a+b+"4") for a in "fh" for b in "lr"]].sum(1); off=np.where(fanned(P)>.12,2.,1-step(.35,.65,firm)); fin_=(rump(P)[0]>.16)&(w[:,[6,7,8]].sum(1)>.5); off=np.where(fin_,2.,off); add(P,N,U,F,w,off,0.,T)
    elif q is jaw: add(P,N,U,F,M.one("jaw"),0,0.,T)
    else: w=weights(B,P,names,.050); add(P,N,U,F,w/w.sum(1,keepdims=True),0,0.,T)
say("skin painted")
# Along the bottom of the sheet: amber, thread, and the bristles of its mouth
TILE=[(i/8+.004,TALL+.003,.117,.038) for i in range(8)]
for i in range(8):
    def strip(u,v,i=i):
        p=np.stack([np.cos(u*6.283)*.02+i,v*.2,np.sin(u*6.283)*.02],1); f=cloud(p*V(1,.3,1),.02,310+i,2); z=u*0
        if i<5: C=over(rgb('b04c08'),rgb('f6a030'),np.clip(.40+.4*f+.45*v,0,1)); return C,.0004*f,z+.09
        if i==5: return over(rgb('2a1a20'),rgb('5b3f3a'),np.clip(.5+f,0,1)),.0004*f,z+.6
        return over(rgb('a98f72'),rgb('f0e2c6'),np.clip(.25+.4*f+.55*v,0,1)),.0005*f,z+.45
    x0,y0,w_,h_=int(TILE[i][0]*N0),int(TILE[i][1]*N0),int(TILE[i][2]*N0),int(TILE[i][3]*N0); sheet.tile(x0,y0,w_,h_,.08,.2,strip); sheet.H[y0:y0+h_,x0:x0+w_,3]=.95 if i<5 else 0.; sheet.X[y0:y0+h_,x0:x0+w_]=1. if i<5 else .3
def bead(w,c,r,off,mark,i):
    # A drop of amber: round below, drawn up to a point
    k=np.linspace(0,1,6); q=np.linspace(0,2*np.pi,7); G=np.array([[c+V(np.sin(a*np.pi)**(1.35 if a<.5 else 1.)*np.cos(b)*r,np.cos(a*np.pi)*r*(2.1 if a<.5 else 1.),np.sin(a*np.pi)**(1.35 if a<.5 else 1.)*np.sin(b)*r) for b in q] for a in k]); P=G.reshape(-1,3); N=unit(P-c); t=TILE[i%5]; U=np.array([(t[0]+t[2]*(.06+.88*b/6),t[1]+t[3]*(.08+.84*a/5)) for a in range(6) for b in range(7)]); F=np.array([f for a in range(5) for b in range(6) for f in ((a*7+b,a*7+b+1,a*7+b+7),(a*7+b+1,a*7+b+8,a*7+b+7))]); X=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); F=F[np.linalg.norm(X,axis=1)>1e-9]; X=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); bad=np.einsum('ij,ij->i',X,N[F].sum(1))<0; F[bad]=F[bad][:,::-1]; add(P,N,U,F,w,off,1+mark,None)
r=np.random.default_rng(12); hung=0
def string(p,l,w,big=1.):
    # A thread with drops down it. The mark says how far below its rim each bit hangs, so it can swing
    global hung
    n0=len(M.b); M.horn(w,p+V(0,.012,0),p-V(0,l*.5,0),p-V(0,l,0),.0030,TILE[5],2,3,3,blunt=.8); Y.append(1+np.clip(p[1]-M.b[-1]['P'][:,1],0,1)); at=l
    while at>.022: s=r.uniform(.0115,.0190)*big*(1 if at==l else .82); bead(w,p-V(r.uniform(-.004,.004),at+s*.4,r.uniform(-.004,.004)),s,2,at,hung); hung+=1; at-=r.uniform(.034,.070)
rims=[]
for c,lots in zip(CAPS,(0,24,16,24,16,22)):
    if not lots: continue
    th=np.linspace(-np.pi,np.pi,361)[:-1]; best=[]
    for t in th:
        # Where the rim's underside is, at this angle
        e=c.long if np.cos(t)>0 else c.short; line=np.linspace(.86,1.06,41); q=c.c+np.outer(line*np.sin(t)*c.wide,c.t)+np.outer(line*np.cos(t)*e,c.o); h,top,r0,*_=c.lay(q); j=np.argmin(np.abs(r0-.945)); x=q[j]+c.n*(top[j]-.030); best.append(x)
    best=np.array(best); ds=np.linspace(0,.20,41); at=np.array([body.read(best-V(0,d,0)) for d in ds]); k=(at>.003).argmax(0); best=best-np.stack([k*0.,ds[k]-.004,k*0.],1); free=np.min([body.read(best-V(0,d,0)) for d in (.03,.07,.12,.18)],0)>.010; low=best[:,1]<np.quantile(best[:,1],.80); ok=np.flatnonzero(free&low&(at.max(0)>.003))
    if len(ok):
        for j in ok[np.linspace(0,len(ok)-1,min(lots,len(ok))).astype(int)]: rims.append((best[(j+r.integers(-2,3))%360] if free[(j+2)%360] and free[j-2] else best[j],1.))
for t in np.linspace(-1,1,17):
    s_=.975-.36*abs(t)**1.8+r.uniform(-.02,.02); half=.075+.300*step(-.10,.60,V(s_))[0]-.32*(step(.52,1.10,V(s_))**1.15)[0]; x=t*.93*half; h=.075*np.sin(min(s_,1)*3.)-.62*x*x/max(half,.06); rims.append((R0+RD*s_*RL+RU*(h-.012)+V(x,0,0),.85))
for p,big in rims: w=bound(p[None])[0]; string(p,r.choice([.05,.09,.14,.20,.27],p=[.22,.28,.25,.17,.08])*r.uniform(.8,1.2)*big,w,big)
say("strings",len(rims),"drops",hung)
# Bristles round the lip to strain the water with, in two ranks
for rank,cnt in ((0,46),(1,34)):
    for i in range(cnt): t=(i+.5)/cnt*2-1+r.uniform(-.012,.012); a=LIP(np.clip(t,-1,1))*V(1-.16*rank,1,1)+V(0,.012,.012*rank); l=r.uniform(.105,.165)*(1-.25*abs(t)**3); M.horn("head",a,a+V(r.normal(0,.004),-l*.5,r.normal(0,.005)+.004),a+V(r.normal(0,.008),-l,r.normal(.010,.010)),r.uniform(.0036,.0052),TILE[6+i%2],0,4,5,blunt=.35); Y.append(1+.25*np.clip(a[1]-M.b[-1]['P'][:,1],0,1))
for b_,y_ in zip(M.b,Y):
    if y_.max()>.5: b_['T']=np.tile([0.,1.,0.,1.],(len(b_['P']),1))
sheet.save("lanternback"); flags=np.concatenate(Y); M.finish("lanternback",bones,near=.06,reach=.55,flags=lambda P,N,off:flags)
print("EYES",[round(float(x),3) for x in EYE],BALL)
