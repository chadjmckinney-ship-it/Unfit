import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Hushcap, from the concept of 2026-12-26: a giant of twisted bark fibre with no face, only a wet black hollow under a
# torn bracket cap, and a seam of resin down its chest. Folded it is a broken stump, so it also grows seven roots.
# Sculpted about 2.2 m tall. The game stands it at five.
# Run: blender -b --python art/hushcap.py -- <folder>, then art/bake_painted.gd
WOOD='604a3c'
HIP,KNEE,ANKLE,TOE=(.150,1.080,.030),(.190,.735,-.050),(.228,.190,.095),(.285,.055,-.060)
SHOULDER,ELBOW,WRIST,PALM=(.300,1.655,.020),(.470,1.255,.085),(.640,.850,.105),(.680,.690,.100)
# Three fingers and a thumb: knuckle, middle joint, tip, thickness at each
DIGITS={"i":((.612,.640,.018),(.590,.465,-.008),(.538,.258,.008),(.043,.040,.030)),"m":((.690,.625,.098),(.694,.430,.104),(.638,.208,.120),(.045,.042,.031)),
 "p":((.762,.640,.172),(.806,.478,.208),(.748,.288,.220),(.041,.038,.029)),"t":((.592,.745,.022),(.512,.632,-.072),(.470,.468,-.080),(.046,.041,.031))}
bones=[["body",-1,[0,1.03,.04]],["chest",0,[0,1.26,.02]],["neck",1,[0,1.66,-.03]],["head",2,[0,1.80,-.08]],["hood",3,[0,1.97,-.04]],["hoodr",4,[.40,1.83,.20]],["hoodl",4,[-.26,1.99,-.16]],["hoodb",4,[.02,1.86,.20]]]
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones)
    bones+=[["s"+s,1,f((.150,1.640,.030))],["f%s1"%s,n,f(SHOULDER)],["f%s2"%s,n+1,f(ELBOW)],["f%s3"%s,n+2,f(WRIST)]]
    for d,(a,b,c,_) in DIGITS.items(): bones+=[["f%s%s1"%(s,d),n+3,f(a)],["f%s%s2"%(s,d),len(bones),f(b)]]
    n=len(bones); bones+=[["h%s1"%s,0,f(HIP)],["h%s2"%s,n,f(KNEE)],["h%s3"%s,n+1,f(ANKLE)],["h%s4"%s,n+2,f(TOE)]]
# The roots it grows to sit as a stump: which way (from dead ahead, round by its right), how high up it, how far out
ROOTS=[(.66,.90,.86),(1.50,1.02,.98),(2.28,1.06,.90),(3.02,1.12,.98),(3.80,1.02,.88),(4.62,.98,1.0),(5.58,.80,.84)]
out_=lambda a,r,y=0.:V(np.sin(a)*r,y,-np.cos(a)*r+.03)
for i,(a,h,l) in enumerate(ROOTS): bones.append(["root%d"%i,-1,out_(a,.55,-.04).tolist()])
names=[b[0] for b in bones]; SOFT=lambda p:np.abs(p[...,0]); rgb=col

# ---- the hollow where a face would be: how wide it is at each height, and how deep ----
GAP=np.array([(1.47,.000),(1.53,.016),(1.62,.040),(1.72,.064),(1.84,.088),(1.98,.100),(2.10,.100)]); gape=lambda y:np.interp(y,GAP[:,0],GAP[:,1])
def hollow(p): w=gape(p[...,1])+1e-4; return (np.hypot(p[...,0]/w,(p[...,2]+.345)/.185)-1)*np.minimum(w,.06)

# ---- the animal itself ----
B=Body()
B.ball("chest",(0,1.500,-.020),(.290,.270,.255),WOOD,.08)
B.ball("chest",(0,1.560,.060),(.300,.240,.190),WOOD,.10)
B.cone("chest",(0,1.420,-.030),(0,1.180,.010),.235,.205,WOOD,.10)
B.cone("body",(0,1.200,.020),(0,1.060,.040),.200,.165,WOOD,.10)
B.cone("body",(0,1.130,-.085),(0,.975,-.030),.095,.034,WOOD,.07)
B.ball("body",(.090,1.060,.140),(.115,.130,.110),WOOD,.07,True)
lobe(B,"chest",(.060,1.640,-.215),(.235,1.560,-.150),.095,.62,WOOD,.05,(0,.1,-1),True)     # breast
lobe(B,"chest",(.235,1.590,.090),(.130,1.180,.120),.105,.75,WOOD,.07,(.6,0,.8),True)       # flank
lobe(B,"chest",(.060,1.700,.190),(.045,1.150,.200),.070,.7,WOOD,.05,(0,0,1),True)         # either side of the spine
lobe(B,"chest",(.150,1.430,-.180),(.040,1.130,-.150),.070,.6,WOOD,.05,(0,.1,-1),True)
# Neck and what passes for a head: one pillar, up under the cap
B.cone("neck",(0,1.620,-.035),(0,1.790,-.085),.235,.205,WOOD,.10)
B.cone("head",(0,1.790,-.095),(0,1.865,-.100),.200,.150,WOOD,.07)
lobe(B,"s*",(.080,1.860,.010),(.335,1.700,.020),.105,.85,WOOD,.07,(0,.5,1),True)
B.shapes.append(Made("head",hollow,(-.12,1.44,-.50),(.12,2.12,-.12),WOOD,.014,True))
# Cords that frame it and run together on the breastbone
for a,b,c,r0,r1 in (((.112,1.925,-.215),(.134,1.770,-.340),(.012,1.455,-.300),.033,.017),((.158,1.890,-.165),(.202,1.740,-.300),(.062,1.420,-.275),.038,.018),((.195,1.850,-.090),(.250,1.730,-.230),(.130,1.440,-.240),.040,.020)): horn(B,"neck",a,b,c,r0,r1,WOOD,.020,True)
# Arms: heavier than looks right, then a bit more
B.ball("f*1",(.312,1.660,.020),(.130,.150,.140),WOOD,.07,True)
B.cone("f*1",(.312,1.640,.020),(.465,1.265,.080),.118,.112,WOOD,.06,True)
lobe(B,"f*1",(.330,1.560,-.050),(.440,1.290,.010),.072,.85,WOOD,.04,(.5,.2,-1),True)
lobe(B,"f*1",(.385,1.620,.075),(.505,1.290,.135),.078,.85,WOOD,.04,(.6,.2,1),True)
B.ball("f*2",(.478,1.250,.095),(.108,.110,.108),WOOD,.05,True)
B.cone("f*2",(.478,1.240,.088),(.632,.870,.105),.116,.082,WOOD,.05,True)
lobe(B,"f*2",(.545,1.260,.070),(.625,.960,.085),.074,.85,WOOD,.04,(1,.4,-.3),True)
lobe(B,"f*2",(.450,1.180,.110),(.590,.930,.120),.070,.85,WOOD,.04,(-1,-.4,.3),True)
B.ball("f*3",(.642,.845,.105),(.086,.080,.084),WOOD,.04,True)
B.cone("f*3",(.645,.830,.103),(.680,.700,.098),.082,.078,WOOD,.05,True)
for d,(a,b,c,r) in DIGITS.items():
    a,b,c=V(*a),V(*b),V(*c); root=V(*WRIST)*.35+a*.65 if d!="t" else V(.632,.810,.060); mid=(b+c)/2+unit(b-(a+c)/2)*.010
    B.cone("f*3",tuple(root),tuple(a),r[0]*1.25,r[0]*1.05,WOOD,.035,True); B.ball("f*%s1"%d,tuple(a),(r[0]*1.12,)*3,WOOD,.022,True); B.cone("f*%s1"%d,tuple(a),tuple(b),r[0]*.92,r[1]*.88,WOOD,.016,True)
    B.ball("f*%s2"%d,tuple(b),(r[1]*1.13,)*3,WOOD,.014,True); B.cone("f*%s2"%d,tuple(b),tuple(mid),r[1]*.92,r[2]*1.08,WOOD,.012,True); B.ball("f*%s2"%d,tuple(mid),(r[2]*1.12,)*3,WOOD,.010,True); B.cone("f*%s2"%d,tuple(mid),tuple(c+unit(mid-c)*r[2]*.6),r[2]*1.0,r[2]*.80,WOOD,.010,True); g_=unit(c-mid); o_=V(.62,.0,-.78); o_=unit(o_-g_*(o_@g_)); lobe(B,"f*%s2"%d,tuple(c-g_*.044+o_*r[2]*.62),tuple(c+g_*.006+o_*r[2]*.40),r[2]*.60,.34,WOOD,.004,tuple(o_),True)
# Legs
B.ball("h*1",(.142,1.045,.015),(.128,.205,.165),WOOD,.10,True)
B.cone("h*1",(.165,1.020,.000),(.188,.790,-.040),.150,.100,WOOD,.05,True)
# Thighs: one great cord down the outside, one inside, one behind, all gone by the knee
lobe(B,"h*1",(.158,1.270,-.020),(.228,.800,-.070),.099,.85,WOOD,.05,(.6,0,-1),True)
lobe(B,"h*1",(.090,1.120,-.050),(.160,.785,-.090),.082,.85,WOOD,.04,(-.3,0,-1),True)
lobe(B,"h*1",(.165,1.180,.120),(.195,.790,.050),.104,.85,WOOD,.05,(0,0,1),True)
# The knee is a knot in the wood
B.ball("h*2",(.194,.735,-.098),(.076,.084,.062),WOOD,.022,True)
B.cone("h*2",(.190,.720,-.035),(.228,.240,.080),.092,.056,WOOD,.05,True)
# Calves, high up and outside, then not much above the ankle
lobe(B,"h*2",(.150,.730,.030),(.205,.400,.105),.088,.9,WOOD,.05,(-.4,0,1),True)
lobe(B,"h*2",(.255,.740,.025),(.252,.430,.105),.094,.9,WOOD,.05,(.5,0,1),True)
lobe(B,"h*2",(.225,.670,-.070),(.235,.330,.030),.046,.85,WOOD,.04,(.4,0,-1),True)
B.cone("h*3",(.230,.290,.080),(.250,.085,.110),.060,.106,WOOD,.05,True)
# Tendons, or roots, running out over the foot
for a,b,c,r0,r1 in (((.200,.300,.045),(.195,.170,.000),(.165,.070,-.120),.030,.024),((.240,.310,.030),(.250,.180,-.020),(.262,.075,-.150),.032,.026),((.278,.300,.060),(.310,.165,.030),(.365,.060,-.080),.030,.024),((.285,.280,.110),(.320,.150,.140),(.345,.045,.170),.030,.028),((.190,.280,.115),(.175,.150,.150),(.180,.045,.185),.028,.026)): horn(B,"h*3",a,b,c,r0,r1,WOOD,.018,True)
B.cone("h*3",(.240,.170,.070),(.285,.075,-.070),.092,.072,WOOD,.06,True)
B.ball("h*3",(.250,.060,.165),(.095,.070,.082),WOOD,.05,True)
TOES=[((.200,.080,-.040),(.142,.044,-.168),.036),((.248,.085,-.060),(.226,.050,-.232),.044),((.294,.080,-.050),(.314,.046,-.214),.040),((.322,.074,-.030),(.388,.041,-.172),.035),((.336,.068,-.005),(.440,.036,-.112),.031)]
for a,b,r in TOES:
    B.cone("h*4",a,b,r*1.10,r*.84,WOOD,.012,True); m_=V(*a)*.45+V(*b)*.55; B.ball("h*4",(m_[0],m_[1]+.010,m_[2]),(r*1.10,r*1.05,r*1.05),WOOD,.009,True); d_=unit(V(*b)-V(*a)); nail_=V(*b)+d_*r*.52+V(0,r*.40,0)
    lobe(B,"h*4",tuple(nail_-d_*r*.75),tuple(nail_+d_*r*.62),r*.66,.34,WOOD,.004,(0,1,-.45),True)
B.block("h*3",(.28,-.10,0),(.35,.10,.40),WOOD,.004,.004,True,cut=True)
quick=float(os.environ.get("QUICK","1")); CELL=.0062*quick

# ---- which way the fibres run: every part of it is a rope with its own twist ----
def rope(p,pts,twist):
    # Along a bent line: how far down it a spot is, and where on the round, turned as the rope turns
    pts=np.array(pts,float); best=np.full(len(p),9.); u=np.zeros(len(p)); o=np.zeros((len(p),3)); far=0
    for a,b in zip(pts,pts[1:]):
        ba=b-a; l=np.linalg.norm(ba); t=np.clip(((p-a)@ba)/l**2,0,1); q=p-a-t[:,None]*ba; d=np.linalg.norm(q,axis=1); w=d<best; best=np.where(w,d,best); u=np.where(w,far+t*l,u); o=np.where(w[:,None],q,o); far+=l
    ax=unit(pts[-1]-pts[0]); e1=unit(np.cross(ax,V(1,0,0))); e2=np.cross(ax,e1); x,y=o@e1,o@e2; c,s=np.cos(twist*u),np.sin(twist*u); return np.stack([c*x-s*y,s*x+c*y,u],1)
def straight(p,d): d=unit(V(*d)); u=p@d; return np.concatenate([(p-u[:,None]*d)@frame(d),u[:,None]],1)
def frame(d): e=unit(np.cross(d,V(.3,.2,1))); return np.stack([e,np.cross(d,e)],1)
EDGE=np.array([(0,.475),(.20,.455),(.45,.415),(1.,.370),(1.25,.330),(1.40,.300),(1.55,.262),(1.70,.235),(1.95,.33)])
def zones(p):
    # Each part of the body as (how much of it a spot is, coordinates with the last one running along the fibre)
    x,y,z=SOFT(p),p[:,1],p[:,2]; q=np.stack([x,y,z],1); side_=np.where(p[:,0]>0,3.7,0.)
    arm=step(-.020,.020,x-np.interp(y,EDGE[:,0],EDGE[:,1])); hand=arm*step(.92,.70,y); arm=arm-hand; leg=(1-arm-hand)*step(.085,-.085,y-.965-1.05*x); foot=leg*step(.24,.10,y); leg=leg-foot; neck=(1-arm-hand-leg-foot)*step(1.66,1.80,y); body_=np.clip(1-arm-hand-leg-foot-neck,0,1)
    fan=np.interp(z,[-.30,.0,.28],[.50,.30,.42]); torso=np.stack([x+fan*(1.75-y)*-.0,z,y],1)
    out=[(body_,straight(q,(-.38,-.92,0))),(neck,straight(q,(-.10,-1,-.05))),(arm,rope(q,(SHOULDER,ELBOW,WRIST),3.2)),(leg,rope(q,((.150,1.25,.02),HIP,KNEE,ANKLE),2.4)),(hand,straight(q,(.10,-1,.0))),(foot,straight(q,(.12,-.55,-.83)))]
    return [(w,c+np.stack([side_*0,side_,side_*.3],1)) for w,c in out]
def grain(Z,size,seed,k=.05):
    out=np.zeros(len(Z[0][0]))
    for w,c in Z:
        on=np.flatnonzero(w>.01)
        if len(on): q=c[on]*V(1,1,k); q=q+.10*size*np.stack([noise(c[on],.09,seed+1),noise(c[on],.09,seed+2),np.zeros(len(on))],1)*6; out[on]+=w[on]*noise(q,size,seed)
    return out
def strands(Z,size,seed,k):
    # Cords lying side by side along the fibre, each running a little way before the next takes over: how far in from the
    # crack a spot is, 0 in it, and a number for each cord. Where two parts meet the stronger wins, so it stays crisp
    edge=np.zeros(len(Z[0][0])); who=edge.copy(); all_=sum(w**4 for w,_ in Z)+1e-9
    for w,c in Z:
        w=w**4/all_; on=np.flatnonzero(w>.01)
        if len(on): q=c[on]*V(1,1,k); q=q+1.6*size*np.stack([noise(c[on],.11,seed+1),noise(c[on],.11,seed+2),np.zeros(len(on))],1); a=cells(q,size,seed); edge[on]+=w[on]*a[1]; who[on]+=w[on]*a[2]
    return edge,who
def knuckles(p):
    # Creases round the finger joints: 1 in a crease. And the nails: 1 on one
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1); crease=np.zeros(len(p)); nail=np.zeros(len(p)); on=np.flatnonzero((q[:,1]<.80)&(q[:,0]>.41)); c_=crease[on]; n_=nail[on]; q=q[on]; best=np.full(len(on),9.)
    for a,b,c,r in DIGITS.values():
        a,b,c=V(*a),V(*b),V(*c)
        for j,rr in ((a,r[0]),(b,r[1]),((b+c)/2+unit(b-(a+c)/2)*.010,r[2])): d=np.abs((q-j)@unit(c-a)); near=step(rr*1.7,rr*1.1,np.linalg.norm(q-j,axis=1)); c_=np.maximum(c_,near*step(.5,.95,np.abs(np.cos(d/rr*4.2)))*step(rr*1.0,rr*.5,d))
        t=(c-q)@unit(c-b); away=unit(V(*b)-V(*PALM)*V(1,0,1)-V(0,b[1],0)); o=q-c; o=o-np.outer(o@unit(c-b),unit(c-b)); outw=unit(V(.55,.15,-.62)); face=(o@outw)/r[2]; w=np.abs(o@np.cross(outw,unit(c-b)))/r[2]; n_=np.maximum(n_,step(.056,.046,t)*step(.20,.36,face)*step(.78,.60,w)*step(.09,.06,np.linalg.norm(q-c,axis=1)))
    crease[on]=c_; nail[on]=n_; return crease,nail
def toenails(p):
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1); out=np.zeros(len(p)); on=np.flatnonzero((q[:,1]<.16)&(q[:,2]<-.05)); q=q[on]; n_=out[on]
    for a,b,r in TOES: b=V(*b); d=unit(b-V(*a)); o=q-b; along=o@d; s=np.abs(o@unit(np.cross(d,V(0,1,0))))/r; n_=np.maximum(n_,step(-.35,-.20,along/r)*step(.66,.54,s)*step(.30,.44,(o[:,1]+along*.30)/r)*step(1.8,1.5,np.linalg.norm(o,axis=1)/r))
    out[on]=n_; return out
def folds(p):
    Z=zones(p); near=np.exp(-np.maximum(hollow(p),0)/.02); a=np.sqrt(step(0,.60,strands(Z,.043,21,.075)[0])); b=np.sqrt(step(0,.60,strands(Z,.0160,26,.060)[0])); calm=1-.55*(Z[4][0]+Z[5][0]); crease,_=knuckles(p)
    return ((.0085*(a-.72)+.0030*(b-.7))*calm-.0022*crease)*(1-.8*near)

# ---- colour ----
def seam(p):
    # The resin: down both lips of the hollow, together on the breastbone, then beads. How much, and how raised
    x,y,z=SOFT(p),p[:,1],p[:,2]; f=step(-.12,-.20,z); s_=np.sign(p[:,0]); wob=.004*noise(np.stack([s_*3,y,y*0],1),.045,90)+.002*noise(np.stack([s_*3,y,y*0+4],1),.017,91)
    lip=np.abs(x-gape(y)*1.02-.004+wob); w=np.interp(y,[1.44,1.50,1.58,1.68,1.80],[.0075,.0068,.0046,.0026,.0]); a=step(1.35,.55,lip/(w+1e-5))*step(1.80,1.74,y)*step(1.445,1.47,y)
    c=np.abs(p[:,0]+wob*.8); blob=np.abs(np.sin((y-1.30)*np.pi/.052+1.3*noise(np.stack([y,y*0,y*0],1),.09,92))); w2=np.interp(y,[1.24,1.30,1.38,1.46,1.50],[.0,.0028,.0056,.0090,.0070]); b=step(1.35,.55,c/(w2*(.45+.55*blob)+1e-5))*step(1.24,1.27,y)*step(1.505,1.48,y); return np.maximum(a*step(-.010,-.002,hollow(p)),b)*f
def bark(p,n,Z=None,skinny=0.):
    Z=zones(p) if Z is None else Z; body_,neck,arm,leg,hand,foot=(w for w,_ in Z); fib=grain(Z,.0062,43,.050); str_=grain(Z,.0150,44,.080); big,whose=strands(Z,.043,21,.075); mid,which=strands(Z,.0160,26,.060); comb=step(.30,.04,np.abs(grain(Z,.0100,71,.055))); lump=cloud(p,.09,40,3); patch=cloud(p,.30,41,3); grit=cloud(p,.010,42,2)
    tips=np.clip(hand+foot*.8+arm*.35*step(1.25,.9,p[:,1]),0,1); tone=np.clip(.46+.10*lump+.10*patch+.12*str_+.16*fib+.34*(whose-.5)+.34*(which-.5)+.16*step(.15,.55,mid),0,1); C=over(rgb('2c211b'),rgb('99826b'),tone); C=over(C,over(rgb('35231a'),rgb('9c7250'),tone),np.clip((hand+arm*.35*step(1.25,.9,p[:,1]))*.80+foot*.40+.25*step(.0,.8,patch),0,1))
    C=over(C,rgb('a48c74'),step(.30,.95,fib+.55*str_)*step(.10,.40,mid)*.40); C=over(C,rgb('5c4450'),step(.1,.9,cloud(p,.16,57,3))*.28*(1-tips))
    # Flakes along the grain: rust, ember, and now and then a green one
    fl=grain(Z,.0130,58,.150); where=cloud(p,.055,59,3); C=over(C,over(rgb('8c3a18'),rgb('d0702c'),np.clip(.5+fib,0,1)),step(.60,.72,fl+.28*where)*step(.03,.12,mid)*.55); C=over(C,over(rgb('4a5420'),rgb('7f8434'),np.clip(.5+fib,0,1)),step(.56,.74,grain(Z,.0170,60,.100)+.30*cloud(p,.12,61,3))*.60*(1-.6*hand))
    ropes=1-step(.02,.20,big); thin=1-step(.01,.17,mid); crease,nail=knuckles(p); toes_=toenails(p); nail=np.maximum(nail,toes_)*.8; gap=np.clip(comb*.24+ropes*.62+thin*.50+crease*.28,0,1)*(1-nail); C=over(C,rgb('0e0908'),gap*.86)
    # Moss where rain sits: along the tops of its shoulders and here and there down the outside
    moss=step(.30,.62,cloud(p,.13,62,4)+.75*np.clip(n[:,1],0,1)-.32)*(1-hand)*(1-foot)*step(.5,.9,p[:,1]); C=over(C,over(rgb('24230f'),rgb('6a6a34'),np.clip(.45+.6*grit+.3*fib,0,1)),moss*.55)
    C=over(C,over(rgb('3c2a1e'),rgb('85664a'),np.clip(.45+.35*fib+.3*str_,0,1)),nail*.85)
    h=.0011*fib+.0018*str_+.0040*np.sqrt(step(0,.5,mid))-.0012*comb-.0016*crease+.0008*moss*grit+.0012*nail; rough=.80-.10*step(.3,.9,fib+.5*str_)-.22*nail+.08*moss
    # Specks of gold caught in the bark, more of them near the chest
    d,_,who=cells(p,.030,63); speck=step(.13,.07,d)*step(.80,.86,who+.10*np.exp(-np.linalg.norm(p-V(0,1.5,-.2),axis=1)/.4)); glow=speck*.35; C=over(C,rgb('ffb640'),speck*.9)
    return C,h,np.clip(rough,.05,.95),glow,Z
def hide(p,n):
    C,h,rough,glow,Z=bark(p,n); inn=step(.010,-.006,hollow(p))*step(1.46,1.50,p[:,1]); y=p[:,1]
    # Inside: black, wet, blue where it catches the light, with resin beads hung in threads down the back of it
    run=noise(p*V(1,.05,1),.012,80); fall=noise(p*V(1,.03,1),.0055,81); wet=np.clip(.30+.5*run+.4*fall,0,1); K=over(rgb('030305'),rgb('1b222c'),wet); K=over(K,rgb('66788c'),step(.55,1.0,run+.5*fall)*.36); d,_,who=cells(p*V(1,.62,1),.026,82); bead=step(.17,.09,d)*step(.60,.68,who); C=over(C,K,inn); C=over(C,rgb('ffae2c'),bead*inn); h=np.where(inn>.5,.0022*run+.0010*fall+.0016*bead,h); rough=rough*(1-inn)+inn*(.13+.07*fall); glow=np.maximum(glow*(1-inn),bead*inn*.55)
    s=seam(p); C=over(C,over(rgb('c25a08'),rgb('ffd257'),np.clip(s*1.2-.2+.25*noise(p,.012,83),0,1)),step(.25,.6,s)); h=h+.0060*s; rough=rough*(1-step(.3,.6,s))+.12*step(.3,.6,s); glow=np.maximum(glow,s*(.78+.22*step(.5,1.,s))); halo=np.exp(-np.abs(SOFT(p)-gape(y))/.020)*step(1.24,1.40,y)*step(1.74,1.55,y)*step(-.14,-.2,p[:,2])*(1-inn); C=over(C,rgb('9a4a12'),halo*.42*(1-s))
    return C,h,np.clip(rough,.05,.95),glow,np.zeros(len(p))

# ---- cut it up to lay it flat ----
def cut(p,n):
    who=weights(B,p,names,.03).argmax(1); right=(p[:,0]>0).astype(int); at=lambda k:names.index(k); back=(p[:,2]>np.interp(p[:,1],[.95,1.2,1.5,1.7,1.95],[.03,.03,.03,.02,-.06])).astype(int); out=back+0; inn=hollow(p)<-.004; out[inn]=2
    for m,s_ in ((1,"r"),(-1,"l")):
        q=p*V(m,1,1); base=10+(m>0)*50; w=who==at("s"+s_); out[w]=back[w]
        for k,b in enumerate(("f%s1","f%s2","f%s3")):
            w=who==at(b%s_); line=np.array([SHOULDER,ELBOW,WRIST,PALM]); mid_=np.stack([np.interp(-q[w][:,1],-line[:,1],line[:,c]) for c in (0,2)],1); d=q[w][:,[0,2]]-mid_; f=(d@unit(V(.62,-.78))>0) if k<2 else (d@unit(V(.70,-.72))>0); out[w]=base+k*2+f
        for k,(d,(a,b,c,r)) in enumerate(DIGITS.items()):
            w=(who==at("f%s%s1"%(s_,d)))|(who==at("f%s%s2"%(s_,d))); a,b,c=map(V,(a,b,c)); a,b,c=(x.ravel() for x in (a,b,c)); y_=q[w][:,1]; mid_=np.stack([np.interp(-y_,-V(a[1],b[1],c[1]),V(a[i],b[i],c[i])) for i in (0,2)],1); out[w]=base+8+k*2+((q[w][:,[0,2]]-mid_)@unit(V(.62,-.78))>0)
        leg=np.array([(.150,1.3,.02),HIP,KNEE,ANKLE,(.25,0,.1)])
        for k,b in enumerate(("h%s1","h%s2")): w=who==at(b%s_); mid_=np.interp(-q[w][:,1],-leg[:,1],leg[:,0]); out[w]=base+18+k*2+(q[w][:,0]>mid_)
        w=(who==at("h%s3"%s_))|(who==at("h%s4"%s_)); up=n[w]; toe_=who[w]==at("h%s4"%s_); sole=(up[:,1]<-.75)&(q[w][:,1]<.02); f=np.where(q[w][:,0]>np.interp(q[w][:,2],[-.2,.2],[.285,.25]),1,0); out[w]=np.where(sole,base+24,np.where(toe_,base+25,base+22+f))
    return out

# ---- the roots ----
RS=[Body() for _ in ROOTS]; PATHS=[]
def root(i):
    R=RS[i]; a,h,l=ROOTS[i]; n="root%d"%i; r_=.425 if i%2 else .395; face=tuple(out_(a,1.)-out_(a,0.))
    # The slab: a middle and two sides, broken off at different heights
    for s,top_,wide_ in ((0.,1.,.135),(.26,.80+.11*np.sin(i*2.3),.115),(-.26,.84+.12*np.sin(i*3.1+1),.115)): lobe(R,n,tuple(out_(a+s,r_,h*top_+.05)),tuple(out_(a+s,r_+.045,-.16)),wide_,.42,WOOD,.045,tuple(out_(a+s,1.)-out_(a+s,0.)))
    ways=[(0,0,1.,1.),(.13,.10,.80,.72),(-.15,.06,.86,.70)]; got=[]
    for k,(da,dr,dl,dh) in enumerate(ways):
        s=a+da; got.append((out_(s,.440+dr*.3,h*dh*.86),out_(s,.50+dr*.4,h*dh*.22),out_(s+da*.9,l*dl,-.075),(.060,.050,.046)[k],(.036,.028,.026)[k]))
    for s,b0,l2 in ((.30,.62,.92),(-.34,.60,.84)): got.append((out_(a+s*.15,b0,.10),out_(a+s*.6,b0+.12,.075),out_(a+s,l*l2+.06,-.07),.040,.016))
    for x in got: R.shapes.append(Horn(n,x[0],x[1],x[2],x[3],x[4],WOOD,.040)); PATHS.append((i,)+x)
for i in range(7): root(i)
TRACK=[]
for i,a,b,c,r0,r1 in PATHS: t=np.linspace(0,1,13)[:,None]; TRACK.append((a*(1-t)**2+b*2*t*(1-t)+c*t*t,i))
def rootrope(p,own):
    best=np.full(len(p),9.); q=np.zeros((len(p),3))
    for j,(line,i) in enumerate(TRACK):
        if i!=own: continue
        near=np.flatnonzero(np.linalg.norm(p-line[6],axis=1)<1.0)
        if not len(near): continue
        c=rope(p[near],line,3.); d=np.hypot(c[:,0],c[:,1]); w=d<best[near]; k=near[w]; best[k]=d[w]; q[k]=c[w]+V(j*.7,j*.31,j*1.3)
    # On the slab itself the grain just runs straight up
    a=ROOTS[own][0]; t=V(np.cos(a),0,np.sin(a)); flat__=np.stack([p@t,p@V(np.sin(a),0,-np.cos(a)),p[:,1]+.06*np.sin(p@t*9)],1)+own*3.1; s=step(.050,.080,best)
    # Two grains laid over each other, never one set of coordinates between the two: that comes out as static
    z=np.zeros(len(p)); return [(1-s,q),(s,flat__),(z,q),(z,q),(z,q),(z,q)]
def rootfolds(p,i): Z=rootrope(p,i); return .0080*(np.sqrt(step(0,.60,strands(Z,.043,21,.075)[0]))-.72)+.0030*(np.sqrt(step(0,.60,strands(Z,.0160,26,.060)[0]))-.7)
def rootpaint(p,n,i):
    C,h,rough,glow,_=bark(p,n,rootrope(p,i)); C=over(C,rgb('9a8168'),step(.0,.10,p[:,1]-ROOTS[i][1]*.84+.10*noise(p*V(1,.2,1),.03,66))*step(-.35,.2,noise(p*V(1,.08,1),.010,67))*.35); low=step(.30,.02,p[:,1]); C=over(C,rgb('1a1310'),low*.45); green=step(.15,.6,cloud(p,.16,64,4)+.5*np.clip(n[:,1],0,1))*step(.7,.2,p[:,1]); C=over(C,over(rgb('2b3010'),rgb('6f7a34'),np.clip(.5+.5*cloud(p,.012,65,2),0,1)),green*.6); return C,h,rough,glow*.4,np.zeros(len(p))
def rootcut(p,n,i): a=ROOTS[i][0]; return ((p@V(np.sin(a),0,-np.cos(a)))>np.interp(p[:,1],[0,.5,1.1],[.47,.43,.40])).astype(int)

# ---- build ----
N0=int(os.environ.get("SHEET","4096")); TALL=.700; Part.wide=1.2
body=Part(B,CELL,int(44000/min(quick,1.6)),folds,hide,cut,1.); body.prune([],few=120); body.denser={2:1.25}
roots=[Part(R,CELL*1.2,int(1900/min(quick,1.6)),lambda p,i=i:rootfolds(p,i),lambda p,n,i=i:rootpaint(p,n,i),lambda p,n,i=i:rootcut(p,n,i),.60) for i,R in enumerate(RS)]
for q in roots: q.prune([],few=60)
parts=[body]+roots; flat=lay(parts,TALL); sheet=Skin(N0); M=Animal(names); Y=[]
def add(P,N,U,F,w,off,mark,T=None,tint=(1,1,1)): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(mark,float),(len(P),)))
for q,(P,N,U,F,_) in zip(parts,flat):
    N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T)
    if q is body: w=weights(B,P,names,.036); w/=w.sum(1,keepdims=True)
    else: w=M.one("root%d"%roots.index(q))
    add(P,N,U,F,w,0. if q is body else 3.,0.,T)
say("skin painted")

# ---- the cap ----
CROWN=V(.015,2.065,-.070)
# Its edge, from the peak at the front round by its right, and the flare on its left
RIM=np.array([(-.200,2.175,-.505),(-.020,2.110,-.415),(.100,1.915,-.345),(.235,1.755,-.235),(.435,1.625,-.115),(.655,1.470,.050),(.835,1.335,.225),(.735,1.300,.500),(.500,1.440,.490),(.235,1.575,.440),(-.005,1.690,.400),(-.245,1.775,.355),(-.450,1.815,.215),(-.590,1.905,.000),(-.585,2.025,-.250),(-.350,2.015,-.290),(-.400,2.135,-.450)])
KEY=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.r_[RIM,RIM[:1]],axis=0),axis=1))]; KEY/=KEY[-1]
def rim(u):
    # Smooth all the way round, except for the tear
    x=(u%1.); i=np.clip(np.searchsorted(KEY,x,side='right')-1,0,len(RIM)-1); t=((x-KEY[i])/(KEY[i+1]-KEY[i]))[:,None]; n=len(RIM); a,b,c,d=RIM[(i-1)%n],RIM[i],RIM[(i+1)%n],RIM[(i+2)%n]; return .5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)
ragged=lambda u,k=0:.020*np.sin(2*np.pi*u*23+1.7*np.sin(2*np.pi*u*5+k))+.016*np.sin(2*np.pi*u*61+2.*np.sin(2*np.pi*u*11+k))+.010*np.sin(2*np.pi*u*127+k+3*np.sin(2*np.pi*u*17))
def cap(u,t,drop=0.):
    # A bracket fungus: domed on its low side, turned up like a torn umbrella on the other. drop hangs it that far below
    e=rim(u); far=e-CROWN; long=np.linalg.norm(far,axis=1); q=t*(1+ragged(u)*t**3/long*1.1); y=np.where(far[:,1]<0,np.abs(q)**1.72,np.abs(q)**1.15); P=CROWN+np.stack([far[:,0]*q,far[:,1]*y,far[:,2]*q],1); wave=.016*np.sin(2*np.pi*u*9+2*t)+.010*np.sin(2*np.pi*u*21+1+3*t); P[:,1]+=wave*t**1.5-drop; return P
def soft_(u,t):
    # Which bones carry each spot of it: the low tip, the flare and the back can each hang and swing
    W=np.zeros((len(u),len(names))); P=cap(u,t); r=step(.22,.80,P[:,0]*.9+P[:,2]*.45); l=step(.18,.55,-P[:,0]-.15*np.maximum(P[:,2],0)); b=step(.06,.42,P[:,2]-.3*np.abs(P[:,0]))*(1-r)*(1-l); W[:,names.index("hoodr")]=r; W[:,names.index("hoodl")]=l; W[:,names.index("hoodb")]=b; W[:,names.index("hood")]=np.clip(1-r-l-b,0,1); return W
LONG=3.1      # about how far round its edge is
def ringed(u,R_,z,size,seed): a=u*2*np.pi; return noise(np.stack([np.cos(a)*R_,np.sin(a)*R_,z],1),size,seed)
def slates(u,v):
    # Bark plates lapped outward from the crown like roof slates: how thick, how near an edge, a number for each
    P=np.stack([u*LONG*(.25+.75*v),v*.62],1); a=u*2*np.pi; jag=.010*ringed(u,.5,v*.6,.05,101)+.004*ringed(u,.5,v*.6,.016,102); row=(v*.62+jag)/.052; i=np.floor(row); f=row-i; n=np.maximum(np.round(LONG*(.25+.75*(i*.052/.62))/.085),6); c=u*n+.5*(i%2)+.22*ringed(u,.5,i*.13,.09,103); j=np.floor(c); g=np.abs(c-j-.5)*2; num=np.abs(np.sin(i*12.99+j*78.2)*43758.5)%1; return f*(1-.35*g**3),np.minimum((1-f)*.052,(1-g)*.040),num
def top(u,v):
    f,edge,num=slates(u,v); fib=ringed(u,.5*(.3+.7*v),v*.030,.0075,104); str_=ringed(u,.5*(.3+.7*v),v*.040,.020,105); lump=ringed(u,.5*v,v*.4,.10,106); p=cap(u,v); C=over(rgb('2b2322'),rgb('85756c'),np.clip(.40+.22*fib+.20*str_+.20*(num-.5)+.12*lump,0,1)); C=over(C,rgb('8a5a5c'),step(.55,.95,num)*.35); C=over(C,rgb('a79384'),step(.35,1.,fib+.5*str_)*.30)
    rust=np.clip(step(.45,.95,num+.35*lump)*step(.55,1.,f)*.8+step(.93,.99,v+.012*fib)*.9,0,1); C=over(C,over(rgb('8c2f14'),rgb('dd6a34'),np.clip(.5+.5*fib,0,1)),rust*.75); gap=1-step(.0,.007,edge); C=over(C,rgb('0c0807'),np.clip(gap*.75+step(.3,.05,np.abs(ringed(u,.5*(.3+.7*v),v*.035,.012,107)))*.30,0,1))
    # Moss in two banks, along the ridge and out on the low side
    m=np.maximum(np.exp(-np.linalg.norm((p-V(.02,2.03,.08))/V(.24,.3,.10),axis=1)**2),np.exp(-np.linalg.norm((p-V(.50,1.76,.26))/V(.17,.3,.12),axis=1)**2)); fuzz=ringed(u,.5*(.2+.8*v),v*.62,.012,108); fine=ringed(u,.5*(.2+.8*v),v*.62,.0055,109); moss=step(.34,.52,m+.18*lump+.16*fuzz); C=over(C,over(rgb('1d1c0d'),rgb('74743a'),np.clip(.42+.35*fuzz+.35*fine,0,1)),moss)
    h=.0105*f*(1-moss)+.0012*fib+.0020*str_+moss*(.010+.0045*fuzz+.0025*fine); return C,h,np.clip(.80-.08*fib+.12*moss,.1,.95),0*u,0*u
def gills(u,v,hem=False):
    turn=u+.0040*ringed(u,.5,v*.5,.10,110); n=np.where(v<.42,1.,2.) if not hem else 2.; fold=np.abs(np.sin(turn*np.pi*190)); half=np.abs(np.sin(turn*np.pi*380)); grow=step(.35,.60,v); ridge_=fold*(1-grow*.6)+half*grow*.5; fine=ringed(u,1.4,v*.03,.0100,111); hair=ringed(u,1.4,v*.02,.0050,112); lump=ringed(u,.5*v,v*.5,.09,113); t=np.clip(v+.10*fine+.08*lump,0,1.1)
    C=over(rgb('4e1f08'),rgb('cc6f16'),step(.10,.50,t)); C=over(C,rgb('f5a030'),step(.40,.72,t)*.42); C=over(C,rgb('c44e16'),step(.78,1.02,t)*.85); groove=step(.62,.08,ridge_); C=over(C,rgb('2a0c04'),np.clip(groove*.85+step(.2,-.7,fine)*.35,0,.95)); C=over(C,rgb('ffd884'),step(.35,1.,hair+.5*fine)*.22*(1-groove)); d=step(.80,.95,ringed(u,1.4,v*1.2,.016,114)); C=over(C,rgb('ffc860'),d*.5)
    glow=np.clip((.20+.35*step(.25,.6,t))*(1-.95*groove)*step(1.1,.75,t)+d*.3,0,1); h=.0065*ridge_*step(.02,.2,v)+.0016*fine+.0006*hair; return C,h,.62-.08*fine,glow,np.full(len(u),.55)
def hemmed(u,v):
    # The torn gill skirt that hangs out below the edge: v 0 at the edge, 1 at its tips. Ends in teeth of every length
    C,h,rough,glow,thin=gills(u,.72+.28*v,True); tooth=ringed(u,2.2,0*v,.060,115)*.5+ringed(u,2.2,0*v,.021,116)*.45+.25*np.sin(u*2*np.pi*95+3*np.sin(u*2*np.pi*13)); end=.62+.36*tooth; gone=v>end; lip=step(.16,.0,end-v); C=over(C,rgb('7a2208'),lip*.6); return C,h,rough,glow*(1-.6*lip),np.where(gone,.02,.55)
strips=[]; TALLS=(.105,.090,.050)
for i,(f_,wide_,long_) in enumerate(((top,LONG*.75,.62),(gills,LONG*.75,.62),(hemmed,LONG,.16))):
    y0=int((TALL+.004+sum(TALLS[:i])+.003*i)*N0); h_=int(TALLS[i]*N0); got=[]
    def f(u,v): C,h,rough,glow,thin=f_(u,v); got.append((glow,thin)); return C,h,rough
    sheet.tile(0,y0,N0,h_,wide_,long_,f); sheet.H[y0:y0+h_,:,3]=got[0][0].reshape(h_,N0); sheet.X[y0:y0+h_,:]=got[0][1].reshape(h_,N0); strips.append((y0/N0,h_/N0))
def spread_(nt,nv,power=.85):
    Ug,Vg=[a.ravel() for a in np.meshgrid(np.linspace(0,1,nt+1),np.linspace(0,1,nv+1)**power,indexing='ij')]; j=np.arange((nt+1)*(nv+1)).reshape(nt+1,nv+1); return Ug,Vg,np.concatenate([np.stack([j[:-1,:-1],j[1:,:-1],j[:-1,1:]],-1).reshape(-1,3),np.stack([j[1:,:-1],j[1:,1:],j[:-1,1:]],-1).reshape(-1,3)])
def lean_(f,u,v,e=2e-3): return unit(np.cross(f(u+e,v)-f(u-e,v),f(u,np.clip(v+e,0,1))-f(u,np.clip(v-e,0,1))))
def sheet_(P,n,Ug,Vg,F,W,strip,off,mark):
    G=F.copy(); c=np.cross(P[G[:,1]]-P[G[:,0]],P[G[:,2]]-P[G[:,0]]); bad=np.einsum('ij,ij->i',c,n[G].sum(1))<0; G[bad]=G[bad][:,::-1]; G=G[np.linalg.norm(c,axis=1)>1e-10]; y0,h_=strip; add(P,n,np.stack([Ug*.999+.0005,y0+h_*(.01+.98*Vg)],1),G,W,off,mark)
Ug,Vg,F=spread_(260,16); P=cap(Ug,Vg); N=lean_(cap,Ug,np.maximum(Vg,.03)); N*=np.sign(N[:,1:2].mean()); W=soft_(Ug,Vg)
f,edge,num=slates(Ug,Vg); thick=.034*(1-Vg**2.2)+.010; sheet_(P+N*(.010*f)[:,None],N,Ug,Vg,F,W,strips[0],2,1.+Vg); sheet_(P-N*thick[:,None],-N,Ug,Vg,F,W,strips[1],2,1.+Vg)
# Closed all the way round its edge, or light would show between the two
e=np.linspace(0,1,261); P0,P1=cap(e,np.ones(261)),cap(e,np.ones(261)); n0=lean_(cap,e,np.ones(261)); n0*=np.sign(n0[:,1:2].mean()); g=slates(e,np.ones(261))[0]; P0=P0+n0*(.010*g)[:,None]; P1=P1-n0*.010; out__=unit(np.cross(n0,np.gradient(cap(e,np.ones(261)),axis=0))); out__*=np.sign(np.einsum('ij,ij->i',out__,cap(e,np.ones(261))-CROWN).mean()); j=np.arange(260)
sheet_(np.r_[P0,P1],np.r_[out__,out__],np.r_[e,e],np.r_[np.full(261,.995),np.full(261,.95)],np.r_[np.stack([j,j+1,j+261],1),np.stack([j+1,j+262,j+261],1)],np.r_[soft_(e,np.ones(261)),soft_(e,np.ones(261))],strips[0],2,2.)
# The torn skirt, all round but shortest at the front
def skirt(u,v): b=cap(u,np.full(len(u),.90),.012); o=unit((rim(u)-CROWN)*V(1,0,1)); l=np.interp(u,[0,KEY[2],KEY[4],KEY[7],KEY[11],KEY[13],1],[.02,.06,.13,.19,.17,.10,.02]); return b+o*(l*.62*v)[:,None]+V(0,-1,0)*(l*(.72*v+.28*v*v))[:,None]*np.where((rim(u)-CROWN)[:,1:2]<0,1,.15)+o*(.012*np.sin(u*2*np.pi*31)*v)[:,None]
Ug,Vg,F=spread_(300,5,1.); P=skirt(Ug,Vg); N=lean_(skirt,Ug,Vg); N*=np.sign(np.einsum('ij,ij->i',N,(P-CROWN)*V(1,.2,1)).mean()); W=soft_(Ug,np.ones(len(Ug)))
sheet_(P,N,Ug,Vg,F,W,strips[2],2,2.+Vg*.5); sheet_(P-N*.004,-N,Ug,Vg,F,W,strips[2],2,2.+Vg*.5)

# ---- flakes of dead bark standing up along the ridge of the cap, along the very bottom of the sheet ----
TILE=[(i/8+.004,.962,.117,.034) for i in range(8)]
for i in range(8):
    def strip(u,v,i=i):
        p=np.stack([np.cos(u*6.283)*.02+i,v*.12,np.sin(u*6.283)*.02],1); f=cloud(p*V(1,.12,1),.009,310+i,3); return over(over(rgb('5a2412') if i<5 else rgb('2e2320'),rgb('c8542a') if i<5 else rgb('7d6a5e'),np.clip(.40+.6*f+.3*v,0,1)),rgb('f0a070'),step(.6,1.05,v+.15*f)*.6),.0008*f,.74+.08*f
    sheet.tile(int(TILE[i][0]*N0),int(TILE[i][1]*N0),int(TILE[i][2]*N0),int(TILE[i][3]*N0),.10,.12,strip)
dice=np.random.default_rng(31); n_=0
for k in range(150):
    # Thickest along the ridge from the peak to the low tip, a few anywhere else
    if k<105: u0=KEY[6]+.10*dice.normal()*.55 if k%3 else KEY[0]+.03*dice.normal(); t0=dice.uniform(.12,.97)
    else: u0=dice.uniform(0,1); t0=dice.uniform(.25,.97)
    u0,t0=V(u0%1),V(t0); a=cap(u0,t0)[0]; nn=lean_(cap,u0,t0)[0]; nn*=np.sign(nn[1]+1e-9); d=unit(cap(u0,np.minimum(t0+.05,1.02))[0]-cap(u0,t0-.05)[0]); s=unit(np.cross(nn,d)); l=dice.uniform(.035,.085); lift=dice.uniform(.35,.8); b=a+d*l*.55+nn*l*lift*.35; c=a+d*l+nn*l*lift+s*dice.normal()*l*.25; W=soft_(u0,t0)[0]
    M.horn(W,a-d*.012-nn*.004,b,c,dice.uniform(.010,.019),TILE[int(dice.integers(0,8))],2,5,3,flat=.30,blunt=.06); Y.append(np.full(len(M.b[-1]['P']),1.+float(t0[0])))
sheet.save("hushcap"); flags=np.concatenate(Y); M.finish("hushcap",bones,near=.09,reach=.60,flags=lambda P,N,off:flags)
