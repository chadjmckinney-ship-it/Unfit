import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# Old Mother Cap, Keeper of the Capwood, from the concept of 2026-12-27 (E - Unveiled): three rose and ivory caps, each a low
# cone with a thick torn lip over teal gills, on
# one bole, eight buttress roots she can walk on, two thorned limbs, and an amber heart low in front behind lids that turn.
# Nothing hangs from her. Sculpted 2.6 m tall. The game stands her at thirteen, as tall as the trees.
# Run: blender -b --python art/mothercap.py -- <folder>, then art/bake_painted.gd
rgb=col; norm=lambda v:np.linalg.norm(v,axis=-1)
quick=float(os.environ.get("QUICK","1")); CELL=.0056*quick

# ---- lines everything grows along ----
class Path:
    # A smooth line through points, with a thickness and a frame carried along it. out: which way counts as up from it
    def __init__(s,pts,radii,out=None,n=22):
        pts=np.array(pts,float); m=len(pts); q=np.vstack([2*pts[0]-pts[1],pts,2*pts[-1]-pts[-2]]); t=np.linspace(0,m-1,n+1); i=np.minimum(t.astype(int),m-2); f=(t-i)[:,None]; a,b,c,d=q[i],q[i+1],q[i+2],q[i+3]
        s.q=.5*(2*b+(c-a)*f+(2*a-5*b+4*c-d)*f*f+(3*b-a-3*c+d)*f**3); s.r=np.interp(t,np.arange(m),radii); s.frame(out)
    def frame(s,out=None):
        s.t=unit(np.gradient(s.q,axis=0)); s.u=np.r_[0,np.cumsum(norm(np.diff(s.q,axis=0)))]; e=[]; last=None
        for k in range(len(s.q)):
            v=out(s.q[k],s.t[k]) if out is not None else (V(0,1,.13) if last is None else last); v=unit(v-s.t[k]*(v@s.t[k])); e.append(v); last=v
        s.e=np.array(e); s.f=np.cross(s.t,s.e); s.lo=s.q.min(0)-s.r.max(); s.hi=s.q.max(0)+s.r.max(); return s
    def near(s,p):
        # Nearest spot on the line: how far off, which piece of it, and how far along that piece
        best=np.full(p.shape[:-1],99.); seg=np.zeros(p.shape[:-1],int); at=np.zeros(p.shape[:-1])
        for k in range(len(s.q)-1):
            ba=s.q[k+1]-s.q[k]; o=p-s.q[k]; t=np.clip((o@ba)/(ba@ba),0,1); d=o-t[...,None]*ba; d=(d*d).sum(-1); w=d<best; best=np.where(w,d,best); seg=np.where(w,k,seg); at=np.where(w,t,at)
        return np.sqrt(best),seg,at
    def on(s,A,seg,at): return A[seg]*(1-at)+A[seg+1]*at if A.ndim==1 else A[seg]*(1-at)[...,None]+A[seg+1]*at[...,None]
    def where(s,p):
        # Distance to its skin, how far along it, and across its frame
        d,k,t=s.near(p); o=p-s.on(s.q,k,t); return d-s.on(s.r,k,t),s.on(s.u,k,t),(o*s.on(s.e,k,t)).sum(-1),(o*s.on(s.f,k,t)).sum(-1)
    def beside(s,phase,off,twist,r,a=0.,b=1.,n=20):
        # A cord wound round this line: off and r in terms of its own thickness
        x=np.linspace(a,b,n+1)*(len(s.q)-1); i=np.minimum(x.astype(int),len(s.q)-2); f=x-i; g=phase+twist*s.on(s.u,i,f); R=s.on(s.r,i,f); c=Path.__new__(Path); c.q=s.on(s.q,i,f)+(np.cos(g)[:,None]*s.on(s.e,i,f)+np.sin(g)[:,None]*s.on(s.f,i,f))*(R*off)[:,None]; ends=np.minimum(1,np.minimum(np.linspace(0,1,n+1),np.linspace(1,0,n+1))/.12+.35); c.r=R*r*ends; return c.frame()
def close_(f,p,reach):
    # Measures only the part of a block of the grid that could matter: one look per clump of 6 by 6 by 6 first, and the far ones keep that
    if p.ndim<4 or min(p.shape[1:3])<12: return f(p)
    j=[np.minimum(np.arange(n)//6*6+3,n-1) for n in p.shape[:3]]; few=[np.unique(x) for x in j]; mid_=p[np.ix_(*few)]; rough=f(mid_); at=[np.searchsorted(a,b) for a,b in zip(few,j)]; out=rough[np.ix_(*at)]-norm(p[-1,-1,-1]-p[0,0,0])/norm(np.array(p.shape[:3])-1.)*6.2; w=out<reach; out[w]=f(p[w]); return out
class Tube:
    def __init__(s,path,k): s.path,s.k,s.cut=path,k,False; s.lo=path.lo-k-.03; s.hi=path.hi+k+.03
    def d(s,p): return close_(s.exact,p,s.k+.045)
    def exact(s,p): d,k,t=s.path.near(p); return d-s.path.on(s.path.r,k,t)
class Ribbon:
    # A broad fold lying over a root: wide across, thin, bending round what it lies on, coming to a point at its end
    def __init__(s,path,wide,thick,bend,k): s.path,s.k,s.cut=path,k,False; s.wide=np.interp(np.linspace(0,1,len(path.q)),np.linspace(0,1,len(wide)),wide); s.wide*=1+.09*np.sin(path.u*19+path.q[0,0]*90)+.05*np.sin(path.u*41+path.q[0,2]*70); s.thick,s.bend=thick,bend; m=s.wide.max()+k+.04; s.lo=path.q.min(0)-m; s.hi=path.q.max(0)+m
    def flat(s,p):
        _,k,t=s.path.near(p); o=p-s.path.on(s.path.q,k,t); x=(o*s.path.on(s.path.f,k,t)).sum(-1); y=(o*s.path.on(s.path.e,k,t)).sum(-1); z=(o*s.path.on(s.path.t,k,t)).sum(-1); w=s.path.on(s.wide,k,t); r=np.minimum(np.abs(x)/w,1.15); return x,y+x*x*s.bend-s.thick*(.70*r**5+.75*np.exp(-(r/.26)**2))*np.minimum(1,w/.05),z,w,s.path.on(s.path.u,k,t)
    def d(s,p): return close_(s.exact,p,s.k+.045)
    def exact(s,p): x,y,z,w,_=s.flat(p); h=s.thick*np.minimum(1,w/.05); q=np.stack([x/w,y/h,z/w],-1); r=np.stack([x/w/w,y/h/h,z/w/w],-1); a=norm(q); return a*(a-1)/(norm(r)+1e-9)

# ---- where everything goes. Right side; the left is the same with small differences ----
def flare(q,h):
    # Four more points, up and outward into the underside of the great cap
    r=np.hypot(q[0],q[2]); return np.array([V(0,y,0)+h*max(r_,r if y<1.70 else 0) for r_,y in ((.352,1.866),(.298,1.776),(.266,1.698)) if y>q[1]+.03])
def outer(q,t):
    # Away from the middle of her, square to the line: out on the bole, up and out along a root
    v=unit(V(q[0],0,q[2])+1e-9); return v if abs(t@v)<.999 else V(0,1,0)
def upper(q,t): v=unit(V(q[0],0,q[2])+1e-9); g=v-t*(v@t); return g+V(0,.02,0)
SHAPE={"a":(((.060,1.80,-.185),(.068,1.44,-.228),(.120,1.12,-.326),(.278,.82,-.505),(.398,.48,-.615),(.468,.180,-.700),(.590,.040,-.835)),(.060,.080,.114,.150,.140,.116,.080)),
 "b":(((.185,1.80,-.065),(.214,1.44,-.078),(.312,1.12,-.105),(.560,.83,-.165),(.745,.49,-.215),(.860,.185,-.255),(1.020,.040,-.310)),(.060,.082,.118,.152,.142,.116,.080)),
 "c":(((.160,1.80,.110),(.188,1.44,.135),(.268,1.12,.212),(.458,.83,.376),(.606,.49,.506),(.700,.185,.592),(.830,.040,.716)),(.060,.082,.118,.150,.140,.114,.078)),
 "d":(((.045,1.80,.195),(.058,1.44,.232),(.096,1.12,.334),(.182,.83,.526),(.244,.49,.698),(.284,.185,.812),(.338,.040,.950)),(.060,.080,.114,.146,.136,.112,.078))}
STEM=(((.400,.64,-.170),(.455,.86,-.225),(.560,1.05,-.268),(.636,1.20,-.288),(.652,1.40,-.290)),(.132,.120,.106,.100,.112))
INNER=(((.165,.82,-.375),(.268,.57,-.505),(.268,.29,-.605),(.280,.045,-.735)),(.060,.064,.054,.042))
WHIP=(((.280,.84,.040),(.520,.89,.040),(.810,.96,-.010),(1.060,1.10,-.090),(1.225,1.32,-.170),(1.245,1.56,-.240),(1.130,1.725,-.290),(.955,1.790,-.330),(.800,1.755,-.350)),(.155,.140,.112,.092,.078,.066,.051,.034,.010))
def under_(p):
    # What the folds lie on: her bole and roots without their cords
    d=np.full(len(p),9.)
    for P_,k in bed: a,seg,t=P_.near(p); d=mix(d,a-P_.on(P_.r,seg,t)*k,.05,False)
    return d
def hug(P_,start,lift=.007,sink=6):
    # Lays a line down on what is under it from its start'th point on, smooth, facing straight out of the surface there. Its end goes in
    q=P_.q.copy(); n=len(q); e=np.eye(3)*.012; g=lambda x:unit(np.stack([under_(x+a)-under_(x-a) for a in e],-1))
    for _ in range(5):
        low=q[start:]; q[start:]=low-g(low)*(under_(low)-lift)[:,None]*.9; s=q.copy(); s[1:-1]=.25*q[:-2]+.5*q[1:-1]+.25*q[2:]; q[start:-1]=s[start:-1]
    q[-sink:]-=g(q[-sink:])*(np.linspace(0,1,sink)**1.6*.030)[:,None]; face=g(q); face[:start]=[upper(a,b) for a,b in zip(q[:start],unit(np.gradient(q,axis=0))[:start])]; look=dict((tuple(a),b) for a,b in zip(q,face)); P_.q=q; P_.r=np.full(n,.01); P_.frame(lambda a,t:look[tuple(a)]); return P_
bed=[]; dice=np.random.default_rng(12); lines={}; shapes_=[]; folds_=[]; later=[]
def mirror(pts,m,j=.012): return [V(x*m,y,z)+(dice.normal(0,j,3)*V(1,.6,1) if m<0 and 0<i<len(pts)-1 else 0) for i,(x,y,z) in enumerate(pts)]
B=Body()
def core(bone,*a): B.cone(bone,*a)
bed+=[(Path([(0,1.92,0),(0,1.55,0),(0,1.2,0),(0,.8,0)],(.19,.20,.24,.31)),1.)]; core("x",(0,1.92,0),(0,1.20,0),.182,.243,'5a3f32',.06); core("x",(0,1.22,0),(0,.82,0),.235,.290,'5a3f32',.08); B.ball("x",(0,.80,.015),(.375,.225,.350),'5a3f32',.09)
# The bud the heart sits in: how wide it is at each height
ZC=-.405; BUD=np.array([(.055,.0),(.11,.055),(.19,.128),(.29,.194),(.41,.234),(.52,.238),(.62,.212),(.72,.160),(.82,.095),(.90,.045),(.975,.0)])
_y=np.linspace(0,1.1,441); _b=np.interp(_y,BUD[:,0],BUD[:,1],0,0); _g=np.exp(-.5*(np.arange(-20,21)/8.)**2); _b=np.convolve(np.pad(_b,20,mode='edge'),_g/_g.sum(),'valid'); bud=lambda y:np.interp(y,_y,_b)
_jy=np.linspace(0,1.1,29); _jr=np.random.default_rng(31).uniform(-1,1,(2,29))
def jag(p): return 1.02+.055*np.where(p[...,0]>0,np.interp(p[...,1],_jy,_jr[0]),np.interp(p[...,1],_jy,_jr[1]))
def hollow(p): return (np.hypot(p[...,0],np.maximum(p[...,2]-ZC,0))-bud(p[...,1])*1.13*jag(p)-.004)*.8
def backwall(p):
    # The back of the hollow: dark cords running up it, as on a root
    a=np.arctan2(p[:,0],p[:,2]-ZC); q=np.stack([np.cos(a)*.24,np.sin(a)*.24,p[:,1]*.10],1); return cells(q+.004*noise(q,.04,85)[:,None],.022,84)
B.shapes.append(Made("x",lambda p:(np.hypot(p[...,0],p[...,2]-ZC)-bud(p[...,1])*1.30-.030)*.8,(-.43,.0,-.86),(.43,1.05,.03),'5a3f32',.07))
for s,m in (("r",1),("l",-1)):
    for n,(pts,r) in SHAPE.items():
        P_=lines[n+s]=Path(mirror(pts,m),r,upper,26); P_.r=P_.r*(1+.055*np.sin(P_.u*13+dice.uniform(0,6))+.035*np.sin(P_.u*29+dice.uniform(0,6))); thin_=Path.__new__(Path); thin_.q=P_.q; thin_.r=P_.r*.80; thin_.frame(upper); shapes_.append(Tube(thin_,.045)); bed.append((P_,1.12))
        # Cords wound round it
        for j in range(6): shapes_.append(Tube(P_.beside(j*1.047+dice.uniform(-.25,.25)+.8,.74,m*(1.9+.7*dice.uniform(-1,1)),.36+.09*dice.uniform(-1,1),.06,.97,26),.011))
        # Toes
        a=P_.q[-5]; d0=unit(V(P_.q[-1][0]-P_.q[-7][0],0,P_.q[-1][2]-P_.q[-7][2])); x0=np.cross(V(0,1,0),d0)
        for j,(g,l,w) in enumerate(((-1.45,.25,.048),(-.82,.33,.058),(-.27,.39,.064),(.29,.38,.062),(.84,.32,.056),(1.48,.24,.046))):
            g+=dice.uniform(-.12,.12); l*=dice.uniform(.9,1.1); d=d0*np.cos(g)+x0*np.sin(g); start=a*.9+P_.q[-3]*.1; shapes_.append(Tube(Path([start-d*.03+V(0,.02,0),start+d*l*.40+V(0,.055-start[1]*.80,0),start+d*l*.75+V(0,.026-start[1],0),start+d*l*1.05+V(0,-.020-start[1],0)],(w*1.30,w*1.15,w*.92,w*.62),None,12),.030))
        # The pale fold over the top of it, from the neck to a point part way down
        cut_=17+int(dice.integers(0,3))+4; sway=np.linspace(0,1,cut_-3); q=P_.q[3:cut_]+P_.e[3:cut_]*(P_.r[3:cut_]*1.0)[:,None]+P_.f[3:cut_]*(np.sin(sway*5.)*.030*m)[:,None]; h=unit(V(q[0][0],0,q[0][2])); q=np.vstack([flare(q[0],h),q]); top_=Path.__new__(Path); top_.q=q; later.append((top_,(.034,.036,.044,.060,.092,.126,.134,.120,.098,.072,.046,.024,.006),.021,3.4))
    P_=lines["s"+s]=Path(mirror(STEM[0],m),STEM[1],None,16); shapes_.append(Tube(P_,.05)); bed.append((P_,1.10))
    for j in range(4): shapes_.append(Tube(P_.beside(j*1.57+.4,.62,-m*2.6,.52,.06,.97,14),.012))
    for g,w in ((-.55,.066),(1.75*m,.058)):
        # Two folds up each lesser stem, one in front and one round the side
        f_=lambda q,t,g=g:V(m*np.sin(g)*1.0,0,-np.cos(g)); q=Path(mirror(STEM[0],m,0),STEM[1],f_,16); q.q=q.q+q.e*(q.r*1.02)[:,None]; q.r=q.r*0+.01; q.frame(f_); folds_.append(Ribbon(q,(.006,w*1.0,w*1.35,w*1.05,w*.8,w*.8),.017,5.5,.020))
    P_=lines["i"+s]=Path(mirror(INNER[0],m,.006),INNER[1],None,14); shapes_.append(Tube(P_,.035)); [shapes_.append(Tube(P_.beside(j*2.1,.6,m*3.,.5,.05,.95,12),.010)) for j in range(3)]
    a=P_.q[-3]
    for g,l in ((-.7,.12),(.0,.16),(.7,.12)): d=V(np.sin(g)+m*.25,0,-np.cos(g)); shapes_.append(Tube(Path([a,a+d*l*.55+V(0,.03-a[1],0),a+d*l+V(0,-.02-a[1],0)],(.040,.032,.014),None,8),.016))
    P_=lines["w"+s]=Path(mirror(WHIP[0],m,.010),WHIP[1],None,34); shapes_.append(Tube(P_,.06))
    for j in range(4): shapes_.append(Tube(P_.beside(j*1.57,.60,m*2.3,.56,.02,.93,30),.012))
# Folds between the roots: one down the very front, and one in each gap round the bole that sweeps out over what is below
def loose(pts,wide,m=1,thick=.019,bend=3.4):
    q=np.array([V(x*m,y,z) for x,y,z in pts]); h=unit(V(q[0][0],0,q[0][2])); q=np.vstack([flare(q[0],h),q]); P_=Path(q,np.full(len(q),.01),upper,20); later.append((P_,wide,thick,bend))
loose([(0,1.62,-.262),(.004,1.42,-.300),(-.004,1.22,-.362),(0,1.06,-.425),(0,.985,-.462)],(.024,.026,.030,.034,.038,.046,.036,.005),1,.022,5.)
for m in (1,-1):
    loose([(.158,1.62,-.196),(.186,1.42,-.222),(.262,1.22,-.292),(.352,1.05,-.362),(.415,.93,-.405)],(.030,.032,.038,.050,.066,.074,.058,.034,.005),m)
    loose([(.240,1.62,.030),(.262,1.42,.036),(.350,1.18,.050),(.470,1.00,.066),(.580,.84,.080)],(.030,.032,.038,.048,.072,.080,.046,.006),m)
    loose([(.135,1.62,.205),(.150,1.42,.236),(.200,1.18,.312),(.272,.98,.420),(.330,.82,.520)],(.030,.032,.038,.048,.072,.082,.048,.006),m)
loose([(0,1.62,.256),(0,1.42,.292),(0,1.18,.372),(0,.96,.480)],(.026,.028,.032,.044,.060,.050,.006))
for P_,wide,thick,bend in later: hug(P_,int((P_.q[:,1]>1.66).sum())); folds_.append(Ribbon(P_,wide,thick,bend,.020))
for g,l in ((-1.0,.20),(-.25,.24),(.45,.22),(1.2,.19),(2.6,.22),(-2.4,.2)): d=V(np.sin(g),0,-np.cos(g)); o=V(0,0,ZC); shapes_.append(Tube(Path([o+V(0,.20,0)+d*.02,o+V(0,.095,0)+d*l*.30,o+V(0,.035,0)+d*l*.65,o+V(0,-.02,0)+d*l],(.052,.044,.032,.014),None,8),.022))
B.shapes+=shapes_; B.shapes+=folds_
# Swollen where the roots gather under the front folds, then the arch cut clean through it all
B.shapes.append(Made("x",hollow,(-.31,.03,-1.05),(.31,1.0,-.09),'5a3f32',.012,True)); B.block("x",(0,-.20,0),(1.6,.145,1.6),'5a3f32',.004,.004,cut=True)
say("planned",len(B.shapes),"shapes")

# ---- bones ----
bones=[["body",-1,[0,.86,0]],["trunk",0,[0,1.20,0]],["neck",1,[0,1.55,0]],["crown",2,[0,1.86,0]],["heart",0,[0,.42,ZC]],["lido",0,[0,.50,ZC]],["lidp",0,[0,.50,ZC]],["lidq",0,[0,.50,ZC]],["lidr",0,[0,.50,ZC]]]
def at_y(P_,y): k=np.interp(-y,-P_.q[:,1],np.arange(len(P_.q))); i=min(int(k),len(P_.q)-2); return P_.q[i]*(1-k+i)+P_.q[i+1]*(k-i)
WH=[.16,.28,.40,.51,.62,.72,.82,.91]
for s in "rl":
    for n in "abcd": k=len(bones); bones+=[["%s%s1"%(n,s),0,at_y(lines[n+s],.86).tolist()],["%s%s2"%(n,s),k,at_y(lines[n+s],.46).tolist()],["%s%s3"%(n,s),k+1,at_y(lines[n+s],.13).tolist()]]
    k=len(bones); bones+=[["s%s1"%s,0,at_y(lines["s"+s],.84).tolist()],["s%s2"%s,k,at_y(lines["s"+s],1.18).tolist()],["cap"+s,k+1,[(1 if s=="r" else -1)*.64,1.42,-.288]],["i%s1"%s,0,at_y(lines["i"+s],.72).tolist()],["i%s2"%s,k+3,at_y(lines["i"+s],.30).tolist()]]
    k=len(bones); w=lines["w"+s]
    for j,x in enumerate(WH): bones.append(["w%s%d"%(s,j),0 if j==0 else k+j-1,w.on(w.q,np.array(int(x*34)),np.array(x*34-int(x*34))).tolist()])
names=[b[0] for b in bones]; ix=names.index
def climb(v,stops):
    # Which bones carry a spot, by how far up or along it is: stops are (value, half width of the change), one fewer than the bones
    out=[]; rest=np.ones(len(v))
    for c,h in stops: t=step(c-h,c+h,v); out.append(rest*(1-t)); rest=rest*t
    return out+[rest]
def carry(p):
    # Every line pulls on what is near it
    W=np.zeros((len(p),len(names))); D=[]; K=list(lines)
    for n in K: D.append(lines[n].where(p))
    pod=np.hypot(p[:,0],p[:,2]-ZC)-bud(p[:,1])*1.30-.03; mid_=np.hypot(p[:,0],p[:,2])-.22; d=np.stack([a[0] for a in D]+[pod,mid_],1); d=d-d.min(1,keepdims=True); w=np.exp(-d/.022); w/=w.sum(1,keepdims=True); y=p[:,1]; up=climb(y,[(1.36,.16),(1.66,.12)])
    for j,n in enumerate(K):
        s=n[1]; a=w[:,j]
        if n[0] in "abcd": g=climb(y,[(.14,.07),(.47,.12),(.90,.14)]); [np.add.at(W.T,ix(b),a*q) for b,q in zip((n+"3",n+"2",n+"1"),g)]; [np.add.at(W.T,ix(b),a*g[3]*q) for b,q in zip(("body","trunk","neck"),up)]
        elif n[0]=="s": g=climb(y,[(.86,.14),(1.18,.12),(1.40,.05)]); [np.add.at(W.T,ix(b),a*q) for b,q in zip(("body","s%s1"%s,"s%s2"%s,"cap"+s),g)]
        elif n[0]=="i": g=climb(y,[(.30,.08),(.72,.10)]); [np.add.at(W.T,ix(b),a*q) for b,q in zip(("i%s2"%s,"i%s1"%s,"body"),g)]
        else: long=lines[n].u[-1]; g=climb(D[j][1]/long,[(x,.045) for x in WH]); [np.add.at(W.T,ix(b),a*q) for b,q in zip(["body"]+["w%s%d"%(s,i) for i in range(8)],g)]
    W[:,ix("body")]+=w[:,-2]
    for b,q in zip(("body","trunk","neck"),up): W[:,ix(b)]+=w[:,-1]*q
    return W/W.sum(1,keepdims=True)

# ---- which way the fibres run ----
TWIST={"a":1.2,"b":1.2,"c":1.2,"d":1.2,"s":-2.4,"i":3.,"w":2.3}
def zones(p):
    # For each line: which spots it owns, how strongly, and its own coordinates there with the last running along it
    got=[]; best=np.full(len(p),9.)
    for j,(n,P_) in enumerate(lines.items()):
        on=np.flatnonzero(((p>P_.lo-.07)&(p<P_.hi+.07)).all(1))
        if not len(on): continue
        d,u,x,y=spread(P_.where,p[on]); g=TWIST[n[0]]*(1 if n[1]=="r" else -1)*u; c,s=np.cos(g),np.sin(g); got.append([on,d,np.stack([c*x+s*y+j*1.7,c*y-s*x+j*.9,u+j*2.3],1)]); best[on]=np.minimum(best[on],d)
    pod=np.hypot(p[:,0],p[:,2]-ZC)-bud(p[:,1])*1.30-.03; pod=np.where(hollow(p)<.012,-.08,pod+.01); a=np.arctan2(p[:,0],ZC-p[:,2]); got.append([np.arange(len(p)),pod,np.stack([np.cos(a)*.2+7,np.sin(a)*.2,p[:,1]],1)]); best=np.minimum(best,pod); tot=np.zeros(len(p)); out=[]
    for on,d,c in got: w=np.exp(-(d-best[on])/.010); k=w>.01; on,w,c=on[k],w[k],c[k]; tot[on]+=w; out.append((on,w,c))
    for j,(n,P_) in enumerate(lines.items()):
        if n[0] not in "abcdi" or j>=len(out): continue
        on,w,c=out[j]; q=p[on]-P_.q[-4]; f=step(.13,.07,p[on][:,1]); k=np.flatnonzero(f>.01)
        if len(k): r=np.hypot(q[k,0],q[k,2]); a=np.arctan2(q[k,0],q[k,2]); out.append((on[k],w[k]*f[k],np.stack([np.cos(a)*.16+j,np.sin(a)*.16,r+p[on[k]][:,1]*.3],1))); out[j]=(on,w*(1-f),c)
    return [(on,w/tot[on],c) for on,w,c in out]
def grain(Z,n,size,seed,k=.05):
    out=np.zeros(n)
    for on,w,c in Z: q=c*V(1,1,k)+.6*size*np.stack([noise(c,.09,seed+1),noise(c,.09,seed+2),np.zeros(len(on))],1); out[on]+=w*noise(q,size,seed)
    return out
def strands(Z,n,size,seed,k):
    edge=np.zeros(n); who=np.zeros(n); tot=np.zeros(n)+1e-9
    for on,w,_ in Z: tot[on]+=w**4
    for on,w,c in Z: w=w**4/tot[on]; q=c*V(1,1,k)+1.6*size*np.stack([noise(c,.13,seed+1),noise(c,.13,seed+2),np.zeros(len(on))],1); a=cells(q,size,seed); edge[on]+=w*a[1]; who[on]+=w*a[2]
    return edge,who
def cream(p):
    # The pale folds: how far inside one a spot is, how near its edge, and how far down it
    d=np.full(len(p),.2); e=np.zeros(len(p)); u=np.zeros(len(p)); x_=np.zeros(len(p))
    for j,f in enumerate(folds_):
        on=np.flatnonzero(((p>f.lo)&(p<f.hi)).all(1))
        if not len(on): continue
        def g(q): x,y,z,w,u_=f.flat(q); return f.d(q),np.abs(x)/w,u_/f.path.u[-1],x
        a,b,c,x=spread(g,p[on]); w=a<d[on]; k=on[w]; d[k]=a[w]; e[k]=b[w]; u[k]=c[w]; x_[k]=x[w]+j*3.1
    return d,e,u,x_
def folded(p):
    n=len(p); Z=zones(p); cr=cream(p); pale=step(.022,.008,cr[0])*step(.60,.36,cr[2]); a=np.sqrt(step(0,.60,strands(Z,n,.050,21,.070)[0])); b=np.sqrt(step(0,.60,strands(Z,n,.0190,26,.055)[0])); inn=step(.012,-.004,hollow(p)); out=(.0100*(a-.72)+.0036*(b-.7))*(1-.86*pale)*(1-inn)
    # Curtains gathered at the back of the bud
    g=np.arctan2(p[:,0],p[:,2]-ZC); wall=step(-.03,-.10,p[:,2]-ZC); out=out+inn*wall*.011*(np.sqrt(step(0,.6,cells(np.stack([p[:,0]*.2,p[:,2],p[:,1]*.13],1)+.006*noise(p,.05,82)[:,None],.024,83)[1]))-.6); return out+inn*(1-wall)*.009*(np.sqrt(step(0,.5,backwall(p)[1]))-.6)*step(.12,.25,p[:,1])

# ---- colour ----
def hide(p,n):
    N_=len(p); Z=zones(p); y=p[:,1]; fib=grain(Z,N_,.0068,43,.045); str_=grain(Z,N_,.0170,44,.070); big,whose=strands(Z,N_,.050,21,.070); mid,which=strands(Z,N_,.0190,26,.055); comb=step(.30,.04,np.abs(grain(Z,N_,.0110,71,.050))); lump=cloud(p,.10,40,3); patch=cloud(p,.34,41,3); grit=cloud(p,.010,42,2); d,e,u,x=cream(p); inn=step(.010,-.004,hollow(p))
    # Bark: umber cords, each rounded, dark only down in the furrow between two and worn paler along its top. Greyer in places
    ropes=1-step(.0,.11,big); thin=1-step(.0,.10,mid); gap=np.clip(comb*.14+ropes*.76+thin*.30,0,1); round_=.55*step(.0,.55,big)+.45*step(.0,.55,mid)
    tone=np.clip(.20+.09*lump+.10*patch+.11*str_+.13*fib+.10*(whose-.5)+.09*(which-.5)+.46*round_,0,1); C=over(rgb('30190d'),rgb('b07a4e'),tone); C=over(C,over(rgb('33211a'),rgb('a08068'),tone),step(-.1,.8,patch)*.28); C=over(C,rgb('dcab72'),step(.20,.90,fib+.55*str_)*step(.25,.60,round_)*.45); C=over(C,rgb('4a2e30'),step(.1,.9,cloud(p,.17,57,3))*.20)
    C=over(C,rgb('120a07'),gap*.78); crown_=step(.05,.75,n[:,1]+.20*str_+.12*lump)*step(.10,.42,y)*(1-ropes*.8)*(1-thin*.6); C=over(C,over(rgb('7a573e'),rgb('cba377'),np.clip(.50+.28*fib+.32*str_,0,1)),crown_*.36)
    # Pearl flesh: the folds, the stems of the lesser caps, and all of the neck where the gills run down into it. A fold gives way to bark part way down
    silk2_=noise(np.stack([x,u*.10,x*0],1),.021,77); fade=step(.30,.58,u+.16*silk2_+.10*str_+.06*lump); fold=step(.017,.008,d)*(1-fade); high=(.72*step(.74,1.18,y+.16*(whose-.5)+.24*str_+.10*lump+.06*fib)+.28*step(1.30,1.60,y+.05*fib))*step(.56,.40,np.hypot(p[:,0],p[:,2]))
    sd=np.minimum(spread(lines["sr"].where,p)[0],spread(lines["sl"].where,p)[0]); skin_=np.maximum(high*.92,step(.035,.004,sd)*step(.60,1.04,y+.16*(whose-.5)+.24*str_+.10*lump+.06*fib)*.94); pale=np.maximum(fold,skin_)
    silk=noise(np.stack([x,u*.045,x*0],1),.0070,76); silk2=noise(np.stack([x,u*.10,x*0],1),.021,77)
    silk=np.where(d<.03,silk,fib); silk2=np.where(d<.03,silk2,str_); t=np.clip(.58+.22*silk+.26*silk2+.16*lump+.10*patch,0,1); K=over(rgb('7a5232'),rgb('f6d6a0'),np.clip(t*1.15-.08,0,1)); K=over(K,rgb('c4a090'),step(.05,.9,cloud(p,.13,78,3))*.18); K=over(K,rgb('74502f'),step(.25,-.75,silk+.6*silk2)*.36); K=over(K,rgb('fbe6bc'),step(.72,.98,e)*step(.03,.0,d)*.28); K=over(K,rgb('b98a58'),step(.55,1.,cloud(p,.028,79,3)+.3*silk)*.28)
    # Where it is skin and not a fold the cords still show through it, as soft brown hollows
    K=over(K,rgb('6a4428'),gap*(1-fold)*.52); C=over(C,K,pale)
    # Down in the dirt
    low=step(.16,.0,y+.05*lump); C=over(C,rgb('1b120d'),low*.50)
    h=(.0013*fib+.0022*str_+.0046*np.sqrt(step(0,.5,mid))-.0014*comb)*(1-.86*pale)+pale*(.0007*silk+.0014*silk2+.0010*lump); rough=np.clip(.82-.10*step(.3,.9,fib+.5*str_)-.18*pale,.05,.95)
    # Inside the bud: dark cords up the back of it, only a little warm where the heart shines on them, so the heart is what you see
    a=np.arctan2(p[:,0],p[:,2]-ZC); bw=backwall(p); rope=1-step(.0,.30,bw[1]); hair=noise(np.stack([np.cos(a)*.2,np.sin(a)*.2,y*.05],1),.006,80); lit=np.exp(-((y-.42)/.26)**2); strand=noise(np.stack([np.cos(a)*.2,np.sin(a)*.2,y*.09],1),.019,81); I=over(rgb('120806'),rgb('4f2f1e'),np.clip(.16+.30*hair+.40*strand+.30*(bw[2]-.5)+.30*step(0,.6,bw[1]),0,1)); I=over(I,rgb('070302'),rope*.75); I=over(I,rgb('8a4a22'),lit*(1-rope)*.20); deep_=step(-.20,-.02,p[:,2]-ZC); ws=cells(np.stack([p[:,0]*.2,p[:,2],y*.13],1)+.006*noise(p,.05,82)[:,None],.024,83); W_=over(rgb('2a180f'),rgb('8a5c3c'),np.clip(.42+.36*(ws[2]-.5)+.22*hair+.30*strand,0,1)); W_=over(W_,rgb('120a07'),(1-step(.02,.25,ws[1]))*.8); C=over(C,over(W_,I,deep_),inn); glow=inn*deep_*lit*(.010+.045*(1-rope)*np.clip(.7+.5*hair+.3*strand,0,1.2)); h=h*(1-inn)+inn*(.0016*hair+.0035*strand); rim_=np.exp(-np.abs(hollow(p)-.004)/.012)*step(.95,.80,y)*(1-inn); C=over(C,rgb('8a6240'),rim_*.18*step(-.2,.6,lump+.5*fib))
    return C,h,rough,glow,np.zeros(N_)
def cut(p,n):
    d=[];half=[]
    for k,P_ in lines.items(): a,u,x,_=P_.where(p); d.append(a); half.append((x>0)*1+2*(np.clip(u/P_.u[-1]*4,0,3).astype(int) if k[0]=="w" else (p[:,1]<.86)*1+(p[:,1]<.30)*1 if k[0] in "abcd" else 0))
    pod=np.hypot(p[:,0],p[:,2]-ZC)-bud(p[:,1])*1.30-.03; own=np.stack(d+[pod+.01],1).argmin(1); half=np.stack(half+[(p[:,0]>0)*1],1); out=own*8+half[np.arange(len(p)),own]; out[hollow(p)<.001]=170; under=(p[:,1]>.45)&(p[:,1]<.75)&(n[:,1]<-.75)&(np.hypot(p[:,0],p[:,2])<.30); out[under]=171
    for j,f in enumerate(folds_):
        on=np.flatnonzero(((p>f.lo)&(p<f.hi)).all(1)); d=f.d(p[on]); _,k,t=f.path.near(p[on]); up=(n[on]*f.path.on(f.path.e,k,t)).sum(1); w=on[(d<.011)&(up>.15)]; out[w]=200+j
    return out

# ---- the heart, traced off the left half of the concept (Heart - Exposed and Sealed, 2026-12-27) ----
# A spot in that picture, in its own dots, to across and up on her. She faces us, so her right is on our left
HX=lambda px:(484-np.asarray(px,float))*.00077
HY=lambda py:.178+(872-np.asarray(py,float))*.00081
VEIN=.00078
def egg(p,c,r): q=p-c; k0=norm(q/r); return k0*(k0-1)/(norm(q/r**2)+1e-9)
def rod_(p,a,b,ra,rb): ba=b-a; t=np.clip(((p-a)@ba)/(ba@ba),0,1); return norm(p-a-t[...,None]*ba)-(ra+(rb-ra)*t)
Z0=ZC-.025
def dot(px,py,z=0.): return V(float(HX(px)),float(HY(py)),Z0+z)
def lump_(p):
    # The chambers: a big one low on our left, one beside it, a small lobe high on our right, and the tip
    a=egg(p,dot(402,585,.004),V(.134,.132,.126)); a=mix(a,egg(p,dot(425,690,.004),V(.108,.116,.110)),.045,False); a=mix(a,rod_(p,dot(410,735),dot(384,858),.086,.012),.05,False); a=mix(a,rod_(p,dot(478,440,.004),dot(478,300,.0),.078,.030),.045,False)
    b=egg(p,dot(592,607,-.014),V(.085,.097,.104)); c=egg(p,dot(650,398,-.004),V(.080,.089,.092)); c=mix(c,egg(p,dot(705,520,.040),V(.034,.092,.060)),.022,False); return mix(mix(a,b,.013,False),c,.011,False)
def front(x,y):
    # Its face at a place in the picture; off the edge of it, level with its middle
    z=np.full(len(x),Z0-.20)
    for _ in range(70): z=z+np.maximum(lump_(np.stack([x,y,z],-1)),0)*.85
    return np.where(z<Z0+.0,z,Z0+.0)
F_=None
def vein(pts,sink=.45,n=34):
    # Points as (across, up, thickness, how far before or behind her middle). No depth given: it lies on the face of the heart
    x,y=HX([q[0] for q in pts]),HY([q[1] for q in pts]); on=np.array([1. if len(q)<4 else 0. for q in pts]); z=np.array([0. if len(q)<4 else q[3] for q in pts]); r=np.array([q[2]*(1.45-.45*min(1,max(0,(q[2]-6)/14))) for q in pts])*VEIN
    P_=Path(np.stack([x,y,z],1),r,None,n); k=np.linspace(0,len(pts)-1,n+1); w=np.interp(k,np.arange(len(pts)),on); zi=np.interp(k,np.arange(len(pts)),np.where(on>0,np.nan_to_num(z),z)); s_=front(P_.q[:,0],P_.q[:,1])+P_.r*(sink-1)*.0-P_.r*(1-2*sink)
    g=Z0+zi; Z_=g*(1-w)+s_*w
    for _ in range(3): Z_[1:-1]=.25*Z_[:-2]+.5*Z_[1:-1]+.25*Z_[2:]
    P_.q[:,2]=Z_; wob=np.sin(P_.u*150+pts[0][0])*.10+np.sin(P_.u*67+pts[0][1])*.08; P_.r=P_.r*(1+wob); return P_.frame()
VEINS=[vein(q) for q in (
 # Three roots come down from inside her and wind together over the top
 [(500,-90,31,-.000),(503,10,31,-.020),(486,100,30,-.040),(452,190,31,-.062),(466,268,30,-.082),(518,335,27),(538,392,22),(482,432,16),(400,482,13),(342,555,10),(312,640,8),(332,728,3)],
 [(566,-90,28,.010),(563,30,28,-.010),(528,130,27,-.026),(488,215,25,-.040),(500,292,21,-.066),(534,362,12)],
 [(622,-90,26,.012),(606,30,26,-.004),(582,130,25,-.016),(560,205,23,-.028),(576,275,21,-.050),(606,328,14),(655,366,8),(712,382,3)],
 [(446,-40,24,.045),(430,110,26,.036),(404,215,27,.026),(376,300,25,.020),(366,390,17,.010),(330,470,8,.0)],
 [(610,150,22,.050),(590,240,23,.046),(560,330,20,.040),(560,420,12,.04)],
 # and branch over the chambers
 [(538,392,13),(590,452,10),(640,497,9),(700,513,6),(742,488,2)],
 [(584,318,13),(640,338,10),(700,361,7),(741,412,2)],[(622,332,7),(650,388,5),(640,446,2)],[(680,352,5),(702,410,4),(690,460,2)],
 [(538,396,14),(520,450,11),(492,505,9),(468,556,7),(462,622,5),(440,700,2)],[(481,533,7),(430,575,6),(396,642,4),(380,724,2)],[(470,553,6),(500,592,4.5),(520,655,2)],
 [(540,400,10),(562,470,8),(573,530,6),(611,575,4.5),(655,602,2)],[(566,502,6),(541,562,4.5),(549,618,2)],[(573,530,5),(585,600,4),(570,665,2)],
 [(402,481,8),(346,495,6),(296,532,4.5),(262,590,2)],[(342,555,6),(292,612,4.5),(272,676,2)],[(312,640,5),(352,704,4),(366,776,2)],[(432,574,4),(452,650,3),(430,730,1.8)],[(482,432,6),(430,430,4.5),(380,452,2)],
 # and one great root holds it up from below
 [(255,1130,58,-.060),(306,1035,52,-.045),(362,955,45,-.026),(424,880,38,-.008),(490,804,30,.004),(548,735,21,.002),(596,700,9),(640,662,3)],[(384,850,12,-.004),(400,892,15,-.020),(430,935,13,-.040)],
)]
H=Body(); H.shapes.append(Made("heart",lump_,(-.26,.13,Z0-.21),(.26,.74,Z0+.21),'ff9a1a',.01))
for P_ in VEINS: H.shapes.append(Tube(P_,.0025+.16*float(np.median(P_.r))))
def owner(p):
    # The vein nearest a spot: how far off its skin, how far along it, across its frame, and which
    n=len(p); d=np.full(n,.2); u=np.zeros(n); x=np.zeros(n); y=np.zeros(n); who=np.zeros(n); wide=np.full(n,.01)
    for j,P_ in enumerate(VEINS):
        on=np.flatnonzero(((p>P_.lo-.03)&(p<P_.hi+.03)).all(1))
        if not len(on): continue
        def g(q): d0,k,t=P_.near(q); o=q-P_.on(P_.q,k,t); r=P_.on(P_.r,k,t); return d0-r,P_.on(P_.u,k,t),(o*P_.on(P_.e,k,t)).sum(-1),(o*P_.on(P_.f,k,t)).sum(-1),r
        a,b,c,e,r=spread(g,p[on]); w=a<d[on]; k=on[w]; d[k],u[k],x[k],y[k],who[k],wide[k]=a[w],b[w],c[w],e[w],j,r[w]
    return d,u,x,y,who,wide
def cords(o,size,seed,k=.05,tw=9.): d,u,x,y,who,wide=o; g=tw*u; c,s=np.cos(g),np.sin(g); return np.stack([c*x+s*y+who*.7,c*y-s*x+who*.31,u*k],1)
def isvein(o,p): return step(.0035,-.0005,o[0]-np.minimum(.002,.2*o[5]))
def taut(p):
    o=owner(p); v=isvein(o,p); a=np.sqrt(step(0,.6,cells(cords(o,1,0,.045),.0085,131)[1])); return v*.0036*(a-.6)*step(.004,.014,o[5])+(1-v)*.0022*cloud(p,.055,132,3)
BLAZE=((642,428,62,46,1.),(522,536,34,58,1.),(352,668,48,92,1.),(276,600,34,60,.75),(452,402,46,26,.6),(420,770,60,40,.55),(610,380,34,26,.6),(470,470,50,30,.45),(640,655,36,24,.35))
SHADY=((604,572,92,38,.9),(320,486,84,34,.8),(520,690,50,46,.6),(715,470,40,60,.5),(566,455,26,60,.5))
def heartskin(p,n):
    o=owner(p); v=isvein(o,p); px,py=484-p[:,0]/.00077,872-(p[:,1]-.178)/.00081; blob=lambda L:sum(w*np.exp(-((px-a)/c)**2-((py-b)/d)**2) for a,b,c,d,w in L); wild=cloud(p,.07,133,4); hot=np.clip(blob(BLAZE)*(1+.55*wild)+.10*wild,0,1.2); shade=np.clip(blob(SHADY)*(1+.5*wild),0,1)*(1-hot*.6)
    ax,ay=px-538,py-330; ang=np.arctan2(ax,ay+60); far=np.hypot(ax,ay+60)/1000; flow=np.stack([ang*.16+.012*wild,far*.10,p[:,2]*.25],1); hair=noise(flow,.0042,146); band=noise(flow,.0125,147); hot=hot*np.clip(.78+.40*band+.25*hair,.25,1.4)
    f=noise(p,.0085,134); q=p+.010*np.stack([noise(p,.03,135),noise(p,.03,136),noise(p,.03,137)],1); bolt=np.maximum(step(.055,.0,ridge(q,.070,138))*step(-.60,.10,noise(p,.045,143)),np.maximum(.88*step(.055,.0,ridge(q,.031,139))*step(-.50,.15,noise(p,.030,144)),.62*step(.065,.0,ridge(q,.0145,140))*step(-.25,.35,noise(p,.028,145))))*np.clip(.14+1.10*hot,0,1); haze=np.exp(-np.maximum(o[0],0)/.0075)*np.clip(o[5]/.006,.25,1)
    # Amber you can see into: dark brown at its thickest, and lit from inside in places
    C=over(rgb('4a200e'),rgb('c8721f'),np.clip(.30+.62*hot-.42*shade+.14*wild+.05*f+.16*band+.14*hair,0,1)); C=over(C,rgb('2f0f08'),step(.25,.9,-band-.5*hair)*.30); C=over(C,rgb('ff9d2e'),step(.45,1.1,hot)*.75); C=over(C,rgb('ffe08a'),np.clip(bolt,0,1)*.80); C=over(C,rgb('3a1009'),haze*.60); g=np.clip(.075+.46*hot**1.35-.10*shade+.92*bolt+.03*wild,0,1)*(1-.62*haze)
    # The roots on it: rust and plum, fibrous, with fire showing down the seams of the big ones
    c=cells(cords(o,1,0,.045),.0085,131); seam=1-step(.02,.28,c[1]); fib=noise(cords(o,1,0,.03),.0030,141); big=step(.006,.016,o[5]); R=over(rgb('2a110b'),rgb('8c4a30'),np.clip(.42+.26*fib+.42*(c[2]-.5)+.2*wild,0,1)); R=over(R,rgb('1e0a07'),seam*.6*big); R=over(R,rgb('c47d50'),step(.55,1.,fib+.5*(c[2]-.5))*.45); lick=step(.15,.85,noise(cords(o,1,0,.16),.013,142)+.35*fib)*big*np.clip(step(.92,.45,p[:,1])+.35,0,1)*step(.14,.24,p[:,1]); R=over(R,rgb('ff9a30'),lick*.55); rg=np.clip(.03+.52*lick*(.45+.55*seam),0,1)
    R=over(R,over(rgb('38241a'),rgb('9a6c4c'),np.clip(.45+.3*fib+.4*(c[2]-.5),0,1)),step(.27,.12,p[:,1])*.85)
    return over(C,R,v),v*.0011*fib*big+(1-v)*(.0006*f+.0010*hair+.0012*band),(.40+.10*np.abs(f)-.06*hair)*(1-v)+v*(.52-.10*fib),g*(1-v)+rg*v,.55*(1-v)+.10*v
def heartcut(p,n): o=owner(p); big=(o[0]<.001)&(o[5]>.0085); return np.where(big,10+o[4].astype(int),0)*4+(n[:,2]>.12)*2+(p[:,0]>0)*0
def heartpull(p):
    # It beats, but the roots at both ends are held by her
    k=step(.84,.64,p[:,1])*step(.10,.20,p[:,1]); return M.one("heart")*k[:,None]+M.one("body")*(1-k)[:,None]
# ---- pale lace behind the heart: a sheet of bone-like struts from wall to wall, hung a little behind the heart's middle so
# its face stays clear. It runs into the walls at its edges and into the heart where the heart passes through it ----
_lj=np.random.default_rng(41).uniform(.12,.88,(64,64,2))
def lace(u,v,size):
    # How far a spot is from the nearest wall between the cells of a honeycomb gone wrong, in the units of u and v
    q=np.stack([u,v],-1)/size; i=np.floor(q).astype(int); t=q-i; a=np.full(u.shape,9.); b=a.copy()
    for x in (-1,0,1):
        for y in (-1,0,1):
            j=_lj[(i[...,0]+x)&63,(i[...,1]+y)&63]; d=np.hypot(j[...,0]+x-t[...,0],j[...,1]+y-t[...,1]); near=d<a; b=np.where(near,a,np.minimum(b,d)); a=np.where(near,d,a)
    return (b-a)*.5*size,a*size
def lattice(p):
    x,y,z=p[...,0],p[...,1],p[...,2]; sheet=ZC+.012+.085*(x/.27)**2+.012*np.sin(y*17+x*9); far=np.clip(np.abs(x)/.27,0,1)
    u,v=x+.020*np.sin(y*19+1.)+.008*np.sin(y*47),y*.70+.018*np.sin(x*23)+.007*np.sin(x*53+2.); e,c=lace(u,v,.062); e2,c2=lace(u+3.,v+1.,.027)
    # A hole round the middle of every cell, so what is left is thin between two holes and webbed where three meet. Finer lace
    # fills in toward the walls, where it holds on
    hole=.0275+.004*np.sin(x*61+y*37); flat=np.minimum(e-.0030-.0028*far,hole-c); fine=np.minimum(e2-.0017,.0122-c2); flat=np.minimum(flat,np.maximum(fine,.72-far))
    thick=.0034+.0030*far; d=np.maximum(np.abs(z-sheet)-thick,flat); d=np.maximum(d,hollow(p)/.8-.012); d=np.maximum(d,-(lump_(p)+.006)); return np.maximum(d,np.maximum(.17-y,y-.90))*.8
def web_(): W=Body(); W.shapes.append(Made("body",lattice,(-.32,.15,ZC-.03),(.32,.92,ZC+.17),'d9b78c',.003)); return W,[]
WEB,STRANDS=web_()
def webskin(p,n): f=noise(p*V(1,.35,1),.0060,151); s=cloud(p,.030,152,3); C=over(rgb('5e3d27'),rgb('d9b78c'),np.clip(.52+.26*f+.36*s,0,1)); near_=np.exp(-((p[:,1]-.47)/.20)**2); C=over(C,rgb('ffb45c'),near_*.22); return C,.0008*f,.60+.05*f,np.clip(.055*near_*(1+.6*s),0,1),np.full(len(p),.60)

# ---- the bark plates over it, traced off the right half: four torn slabs, each on a hinge down its outer edge, lying over one another like shingles ----
PX=lambda px:(1240-np.asarray(px,float))*.00104*1.15
PY=lambda py:.112+(900-np.asarray(py,float))*.00101
SPAN=.212
def dome(y): return np.maximum(bud(y)*1.105,.055)
def lies(U,y,off=0.): a=U/SPAN; R_=dome(y)+off; return np.stack([np.sin(a)*R_,y,ZC-np.cos(a)*R_],-1)
# bone, outline in the picture, how far out it lies, hinge from and to in the picture, which way its grain runs, how far it turns
PLATES=[("lidq",((1000,520),(1006,640),(1062,755),(1144,858),(1222,912),(1240,812),(1236,700),(1232,590),(1262,470),(1246,352),(1120,384)),-.014,(1006,540),(1212,890),(1010,530,1215,890),.80),
 ("lidr",((1484,420),(1482,560),(1436,694),(1340,818),(1222,912),(1184,800),(1180,705),(1226,600),(1290,520),(1360,450)),.004,(1478,470),(1238,890),(1470,440,1212,880),-.90),
 ("lidp",((1318,72),(1392,205),(1462,360),(1484,430),(1446,535),(1338,592),(1236,640),(1168,700),(1170,560),(1206,430),(1246,325),(1262,200),(1268,100)),.026,(1330,110),(1474,430),(1330,110,1175,690),-1.05),
 ("lido",((1262,66),(1130,175),(1052,290),(1004,420),(1010,572),(1062,530),(1132,442),(1236,366),(1300,262),(1322,160),(1306,70)),.048,(1235,90),(1008,440),(1310,90,1010,560),1.25)]
class Plate:
    G=(-.40,.02,.0016,500,620)    # a fine flat map of how far inside its outline each spot is
    def __init__(s,bone,pts,off,h0,h1,run,turn):
        s.bone,s.off,s.turn=bone,off,turn; d=np.random.default_rng(sum(map(ord,bone))); q=np.stack([PX([a for a,b in pts]),PY([b for a,b in pts])],1); m=len(q); t=np.linspace(0,m,m*22,endpoint=False); i=t.astype(int); f=(t-i)[:,None]; a,b,c,e=q[i-1],q[i],q[(i+1)%m],q[(i+2)%m]; o=.5*(2*b+(c-a)*f+(2*a-5*b+4*c-e)*f*f+(3*b-a-3*c+e)*f**3)
        # Torn, not cut: long wanders with short splinters on them
        tan=unit(np.roll(o,-1,0)-np.roll(o,1,0)); nor=np.stack([tan[:,1],-tan[:,0]],1); L=np.r_[0,np.cumsum(norm(np.diff(o,axis=0)))]; w=lambda size,k:np.interp(L/size,np.arange(400),d.uniform(-1,1,400)); o=o+nor*(.0120*w(.085,0)+.0030*w(.035,1)+.0005*w(.0075,2))[:,None]; s.o=o
        x0,y0_,c_,nx,ny=s.G; X,Y_=np.meshgrid(x0+np.arange(nx)*c_,y0_+np.arange(ny)*c_,indexing='ij'); P=np.stack([X,Y_],-1); best=np.full(X.shape,9.); inside=np.zeros(X.shape,bool)
        for A,B_ in zip(o,np.roll(o,-1,0)):
            ba=B_-A; k=np.clip(((P-A)@ba)/(ba@ba+1e-12),0,1); best=np.minimum(best,((P-A-k[...,None]*ba)**2).sum(-1)); cross=(A[1]>Y_)!=(B_[1]>Y_); inside^=cross&(X<(B_[0]-A[0])*(Y_-A[1])/(B_[1]-A[1]+1e-12)+A[0])
        s.map=np.where(inside,-1,1)*np.sqrt(best); g0,g1=V(PX(run[0]),PY(run[1]),0)[:2],V(PX(run[2]),PY(run[3]),0)[:2]; s.g0=g0; s.g=unit(g1-g0); s.long=norm(g1-g0)
        a_,b_=[lies(np.array([PX(h[0])]),np.array([PY(h[1])]),off)[0] for h in (h0,h1)]; s.pivot=(a_+b_)/2; s.axis=unit(b_-a_)
    def flat(s,p): a=np.arctan2(p[...,0],ZC-p[...,2]); return a*SPAN,p[...,1],np.hypot(p[...,0],p[...,2]-ZC)
    def inside(s,U,y):
        x0,y0_,c_,nx,ny=s.G; u=np.clip((U-x0)/c_,0,nx-1.01); v=np.clip((y-y0_)/c_,0,ny-1.01); i,j=u.astype(int),v.astype(int); f,g=u-i,v-j; m=s.map; return (m[i,j]*(1-f)+m[i+1,j]*f)*(1-g)+(m[i,j+1]*(1-f)+m[i+1,j+1]*f)*g
    def lay(s,p):
        # Through it, and in from its edge
        U,y,R_=s.flat(p); d=s.inside(U,y); lift=.003*np.exp(np.minimum(d,0)/.022)*step(.45,.80,1-np.abs(U)/.30); out=dome(y)+s.off+lift-.006; slope=(dome(y+.004)-dome(y-.004))/.008; return (R_-out)/np.sqrt(1+slope**2),d*np.clip(R_/SPAN,.30,1.),U,y
    def d(s,p):
        w,d,U,y=s.lay(p); h=.0150+.0060*step(0,.050,-d); r=.0022; a=np.abs(w)-h+r; b=d+r; return (np.hypot(np.maximum(a,0),np.maximum(b,0))+np.minimum(np.maximum(a,b),0)-r)*.85
    def grain(s,U,y,w): q=np.stack([U,y],1)-s.g0; t=q@s.g; x=q[:,0]*s.g[1]-q[:,1]*s.g[0]; return x+.35*x*t/s.long+.05*np.sin(t*9),t,w
PLATES=[Plate(*q) for q in PLATES]
def fibres(s,U,y,w,k): x,t,z=s.grain(U,y,w); q=np.stack([x+s.off*9,z*.6,t*k],1); return q+np.stack([.010*noise(q,.05,161)+.016*noise(np.stack([x,t*.5,0*x],1),.045,175),0*x,0*x],1)
def flakes(s,U,y,w):
    # Ledges where one layer of bark ends on the next: how high up its step a spot is, and how close to the drop
    q=fibres(s,U,y,w,.34); v=q[:,0]*7.5+1.5*cloud(q,.095,171,3)+.40*noise(fibres(s,U,y,w,.22),.026,172); t=v-np.floor(v); return t,step(.90,.985,t)
def rough_(s):
    def f(p):
        w,d,U,y=s.lay(p); a=np.sqrt(step(0,.5,cells(fibres(s,U,y,w,.17),.036,162)[1])); b=np.sqrt(step(0,.5,cells(fibres(s,U,y,w,.12),.0150,163)[1])); t,drop=flakes(s,U,y,w); out=step(-.004,.004,w); return out*(.0075*(a-.70)+.0032*(b-.70)+.0025*(t*(1-drop)-.40))+(1-out)*.0030*(b-.6)+.0006*noise(np.stack([U,y,w],1),.012,164)*step(-.02,0,d)
    return f
SLIVERS={('lidq','lidp'):((.590,.125,.0115),(.415,.040,.0060)),('lidq','lidr'):((.305,.085,.0110),),('lidq','lido'):((.560,.045,.0080),),('lidr','lidp'):((.455,.040,.0065),),('lidp','lido'):((.800,.085,.0085),)}
def plateskin(s,k):
    over_=PLATES[k+1:]
    def f(p,n):
        w,d,U,y=s.lay(p); fib=noise(fibres(s,U,y,w,.045),.0062,165); str_=noise(fibres(s,U,y,w,.10),.0160,166); big,whose=cells(fibres(s,U,y,w,.17),.036,162)[1:]; mid,which=cells(fibres(s,U,y,w,.12),.0150,163)[1:]; t_,drop=flakes(s,U,y,w); lump=cloud(p,.09,167,3); out=step(-.0045,.0035,w)
        round_=.55*step(.0,.55,big)+.45*step(.0,.55,mid); tone=np.clip(.26+.14*lump+.12*str_+.13*fib+.14*(whose-.5)+.10*(which-.5)+.34*round_,0,1); C=over(rgb('30190d'),rgb('b07a4e'),tone); C=over(C,rgb('dcab72'),step(.20,.90,fib+.55*str_)*step(.25,.60,round_)*.34); C=over(C,rgb('bd9670'),step(.45,.80,t_)*(1-drop)*.12); cr=np.clip((1-step(.0,.11,big))*.74+(1-step(.0,.10,mid))*.30+.15*drop,0,1); C=over(C,rgb('120a07'),cr*.78)
        # The upper pair run up into the pale flesh of her neck
        pale=step(.86,1.02,y+.05*fib+.05*str_)*(1-cr*.8); C=over(C,over(rgb('7a5232'),rgb('f6d6a0'),np.clip(.55+.3*fib+.3*str_,0,1)),pale*.45)
        # Inside: smoother, dark
        I=over(rgb('160b07'),rgb('5e3a26'),np.clip(.36+.28*fib+.34*str_+.2*(which-.5),0,1)); I=over(I,rgb('1c0d08'),(1-step(.01,.17,mid))*.5); C=over(I,C,out)
        # Where it broke the wood shows: across the thickness of its edge, and hardly at all on its face
        chip=noise(np.stack([U,y,w],1),.0060,168); slow=noise(np.stack([U,y,0*y],1),.040,173)+.5*noise(np.stack([U,y,0*y],1),.013,174); side_=step(.0175,.0100,np.abs(w)); torn=np.maximum(side_*step(-.016,-.006,d),(.40-.20*out)*step(-.004-.012*np.clip(slow+.25,0,1),-.0015,d+.0020*chip)*step(-.35,.25,slow))*(1-.5*pale)*(.35+.65*step(-.45,.25,slow)); C=over(C,over(rgb('5e4530'),rgb('a88c68'),np.clip(.55+.35*chip+.25*fib,0,1)),torn*.75)
        # Light leaking out from under whatever lies on top of it
        leak=np.zeros(len(p)); shade=np.zeros(len(p))
        for t in over_:
            # A clean sliver that opens and closes along the seam: (how high, how long, how wide)
            e=t.inside(U,y); shade=np.maximum(shade,step(.016,.002,e)*step(-.003,.0,e))
            for a_,b_,c_ in SLIVERS.get((s.bone,t.bone),()): wide_=.88*c_*np.clip(1-((y-a_)/b_)**2,0,1)*(1+.35*noise(np.stack([y,0*y,0*y],1),.016,169))+1e-5; leak=np.maximum(leak,step(1.,.35,np.maximum(e,0)/wide_)*step(-.0095,-.0045,e)*(wide_>.0008))
        leak*=out; C=over(C,rgb('0a0503'),shade*out*(1-leak)*.60); C=over(C,rgb('8a4a1c'),leak*.45); glow=np.where(out>.5,leak,(.016+.055*step(.0,.9,str_+.4*fib))*np.exp(-((y-.45)/.26)**2)*(1-.4*torn)); h=(.0012*fib+.0022*str_+.0035*np.sqrt(step(0,.5,mid)))*out+(1-out)*.0012*fib+torn*.0016*chip; return C,h,np.clip(.84-.10*step(.3,.9,fib)-.08*torn,.05,.95),np.clip(glow,0,1),np.full(len(p),.10)
    return f
for s in PLATES: bones[ix(s.bone)][2]=s.pivot.tolist(); bones[ix(s.bone)].append([*s.axis.tolist(),s.turn])
say("heart planned",len(VEINS),"veins")

# ---- build ----
N0=int(os.environ.get("SHEET","4096")); TALL=.745; Part.wide=1.2
Part.even=True; body=Part(B,CELL,int(56000/min(quick,1.7)),folded,hide,cut,1.); body.prune([],few=200); body.denser={170:.8,171:.35}
heart=Part(H,CELL*.42,int(17000/min(quick,1.7)),taut,heartskin,heartcut,1.7).prune([body],few=60)
web=Part(WEB,.0017,int(14000/min(quick,1.7)),None,webskin,lambda p,n:(n[:,2]>0).astype(int),.8).prune([body],few=30)
slabs=[]
for k,s_ in enumerate(PLATES): b_=Body(); b_.shapes.append(Made(s_.bone,s_.d,(-.36,.05,-.80),(.36,1.0,-.24),'5a3f32',.004)); slabs.append(Part(b_,CELL*.46,int(4600/min(quick,1.7)),rough_(s_),plateskin(s_,k),lambda p,n,s_=s_:(s_.lay(p)[0]>-.001).astype(int),1.25,1).prune([],few=60))
parts=[body,heart,web]+slabs; flat=lay(parts,TALL); sheet=Skin(N0); M=Animal(names); Y=[]
def add(P,N,U,F,w,off,mark,T=None,tint=(1,1,1)): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(mark,float),(len(P),)))
def reach_(P):
    # How far out along a limb a spot is, 0 at her side to 1 at the tip: above nothing on her right, below on her left
    W=carry(P); out=np.zeros(len(P))
    for s,m in (("r",1),("l",-1)): L_=lines["w"+s]; k=[ix("w%s%d"%(s,i)) for i in range(8)]; out+=m*np.clip(L_.where(P)[1]/L_.u[-1],0,1)*np.minimum(1,W[:,k].sum(1))
    return out
for q,(P,N,U,F,_) in zip(parts,flat): N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T); w_,off_,mark_=(carry(P),0.,reach_(P)) if q is body else ((heartpull(P),1.,np.clip(np.abs(P[:,1]-.40)/.52,0,1)) if q is heart else ((M.one("body"),0.,0.) if q is web else (M.one(PLATES[slabs.index(q)].bone),3.,(PLATES[slabs.index(q)].lay(P)[0]<0)*1.))); add(P,N,U,F,w_,off_,mark_,T)
say("skin painted")

# ---- the caps ----
def smooth_(xs,ys,n=400,w=26): x=np.linspace(0,1,n+1); y=np.interp(x,xs,ys); g=np.exp(-.5*(np.arange(-w,w+1)/(w*.42))**2); a=np.r_[2*y[0]-y[w:0:-1],y,2*y[-1]-y[-2:-w-2:-1]]; y=np.convolve(a,g/g.sum(),'valid'); return lambda t:np.interp(t,x,y)
# From the middle of a cap's top out to the torn edge of its lip: how far out and how far down, as parts of its width and
# depth. Measured off the painting: a low cone with a small crown, steepening to turn over at RIM into a thick hanging lip
RIM=.88; _T=[0,.10,.28,.50,.66,.80,RIM,.94,1.]
OUT_=smooth_(_T,[0,.085,.28,.54,.705,.87,.96,1.,.975],400,10); DOWN=smooth_(_T,[0,-.012,-.155,-.31,-.46,-.62,-.80,-.90,-1.],400,10)
_t=np.linspace(0,.94,400); T_OF=lambda r:np.interp(r,OUT_(_t),_t)
# bone, middle of the top, how wide, how deep, which way it leans, the underside as (distance out, height) from the neck to
# where it meets the top behind the lip, a turn, and how many teeth its torn edge has
CAPS=[("crown",V(0,2.600,0),1.020,.580,(0,0),([.205,.258,.360,.500,.670,.840,.930,.949],[1.56,1.715,1.850,1.900,1.950,2.010,2.060,2.080]),0.,(11,29)),
 ("capr",V(.650,1.680,-.290),.440,.300,(-.10,-.05),([.060,.092,.150,.212,.285,.350,.395,.409],[1.170,1.262,1.318,1.345,1.368,1.390,1.406,1.416]),2.1,(7,19)),
 ("capl",V(-.650,1.680,-.290),.440,.300,(.10,-.05),([.060,.092,.150,.212,.285,.350,.395,.409],[1.170,1.262,1.318,1.345,1.368,1.390,1.406,1.416]),4.4,(7,19))]
FOLDS=84
def edge_(u,c,only=False):
    a=(u if only else u*2*np.pi)+c[6]; far,dip= 1+.030*np.sin(3*a+1)+.024*np.sin(5*a+2.2)+.012*np.sin(11*a+.6)+.007*np.sin(29*a+2*np.sin(5*a)),.055*np.sin(4*a+.4)+.035*np.sin(7*a+2)+.030*np.sin(13*a+1.5*np.sin(3*a))+.020*np.sin(31*a+2*np.sin(7*a)); return dip if only else (far,dip)
def bites(u,c):
    # Old chips out of the edge
    out=0*u; d=np.random.default_rng(int(c[6]*10)+3)
    for k in range(9): x=np.abs((u-d.uniform(0,1)+.5)%1-.5)/d.uniform(.006,.016); out=out+d.uniform(.018,.048)*np.clip(1.15-x**1.5,0,1)
    return out
def tri(x): return 4*np.abs(x/(2*np.pi)%1-.5)-1
def torn(a,c):
    # How long the lip hangs at each place round it, against its usual length: long tongues, short teeth, and the old chips
    n,m=c[7]; g=a+c[6]; return np.clip(1+.20*np.sin(3*g+1.3)*np.sin(5*g+.4)+.32*tri(n*g+1.6*np.sin(4*g))*(.6+.4*np.sin(2*g+c[6]))+.12*tri(m*g+2.1*np.sin(7*g+1.))*(.5+.5*np.sin(3*g+2*c[6]))+.03*tri((2*m+1)*g+1.)-7*bites(a/(2*np.pi)%1,c),.50,1.50)
def lean3(P,c):
    # Tilts the lesser caps outward about the top of their stems
    x,z=c[4]; o=V(c[1][0],1.40,c[1][2]) if c[0]!="crown" else V(0,1.86,0); q=P-o; cx,sx=np.cos(x),np.sin(x); q=np.stack([q[:,0]*cx-q[:,1]*sx,q[:,0]*sx+q[:,1]*cx,q[:,2]],1); cz,sz=np.cos(z),np.sin(z); return o+np.stack([q[:,0],q[:,1]*cz-q[:,2]*sz,q[:,1]*sz+q[:,2]*cz],1)
def crest(a,t,c):
    # How far below its middle the top lies: the cone, the lip hanging as long as it has torn, the brim riding up in front and
    # behind and drooping at her sides, the lumps in its hide and the way it drapes toward the edge
    s=np.minimum(t,RIM); hang=DOWN(s)+(DOWN(t)-DOWN(s))*torn(a,c); wave=(.5*edge_(a,c,True)+.10*np.cos(2*a))*t**3
    q=np.stack([np.sin(a)*t,np.cos(a)*t,c[6]+0*t],1); lumps=(.080*cloud(q,.40,201,3)+.026*cloud(q,.13,202,2))*np.sin(np.clip(t/RIM,0,1)*np.pi)**.5
    drape=(.010*np.sin(15*a+1.6*np.sin(4*a)+c[6])*step(.30,.75,t)+.006*np.sin(37*a+2*np.sin(6*a))*step(.55,.90,t))*step(1.,.93,t); return c[3]*(hang+wave+lumps+drape)
def flat_(u,t,c,inset=0.,up=0.): a=u*2*np.pi; far=edge_(u,c)[0]; r=c[2]*(OUT_(t)*(1+(far-1)*t**2)-inset); return c[1]+np.stack([np.sin(a)*r,crest(a,t,c)+up*c[2],-np.cos(a)*r],1)
def cap(u,t,c): return lean3(flat_(u,t,c),c)
def under(u,v,c):
    a=u*2*np.pi; far=edge_(u,c)[0]; R_,Y_=c[5]; k=np.linspace(0,1,len(R_)); rp,yp=smooth_(k,R_,400,20),smooth_(k,Y_,400,20); one=np.ones_like(v)
    # It meets the top up behind the lip, which hangs on down in front of it
    r=rp(v)*(1+(far-1)*v**3); g=np.abs(np.sin(a*FOLDS/2)); deep=(.026 if c[0]=="crown" else .011)*step(.10,.40,v)*step(1.,.90,v); y=yp(v)+(c[1][1]+crest(a,RIM*one,c)-.055*c[2]-yp(one))*v**4+deep*(1-g**.8)
    t=T_OF(np.clip(r/(c[2]*far),0,.99)); y=np.minimum(y,c[1][1]+crest(a,np.minimum(t,RIM),c)-(.030 if c[0]=="crown" else .016)); return lean3(np.stack([c[1][0]+np.sin(a)*r,y,c[1][2]-np.cos(a)*r],1),c)
def ringed(u,R_,z,size,seed): a=u*2*np.pi; return noise(np.stack([np.cos(a)*R_,np.sin(a)*R_,z],1),size,seed)
def top(u,v):
    R_=.15+.85*v; q=np.stack([np.cos(u*6.28318)*v,np.sin(u*6.28318)*v,v*0],1); fib=ringed(u,.9*R_,v*.10,.012,104); str_=ringed(u,.9*R_,v*.16,.034,105); lump=cloud(q,.24,106,4); fine=cloud(q,.045,107,3); run=ringed(u,1.6,v*.06,.016,121); run2=ringed(u,1.6,v*.10,.046,122); lip=step(RIM-.05,RIM+.03,v)
    # Rose and plum hide over the crown of it, marbled pale
    C=over(rgb('7a3f48'),rgb('cf9088'),np.clip(.52+.34*lump+.20*fine+.10*fib,0,1)); marble=step(.16,.02,np.minimum(ridge(q,.105,108),1.4*ridge(q,.060,109))+.03*fib); C=over(C,rgb('dcc6c0'),marble*.15*step(.03,.15,v)); C=over(C,rgb('5a3038'),step(.35,.95,-lump-.4*fine)*.28)
    # worn to old ivory toward the edge, in streaks that run down the slope
    e=step(.68,.93,v+.14*run2+.14*lump+.08*fine+.05*run); I=over(rgb('94683c'),rgb('e8ca92'),np.clip(.56+.30*run2+.25*run+.15*fine,0,1)); I=over(I,rgb('7c5a3c'),step(.30,.95,-run2-.5*run)*.30); I=over(I,rgb('b89a96'),step(.2,.9,lump)*.20); C=over(C,I,e*.93)
    # and the lip: paler still, streaked down its face, and raw where it has torn
    C=over(C,over(rgb('a8804e'),rgb('f2d8a2'),np.clip(.5+.16*run+.30*run2+.2*fine,0,1)),lip*.55); raw=step(.945,.995,v+.02*run); C=over(C,over(rgb('5e3d24'),rgb('a67c50'),np.clip(.5+.4*fine+.3*run,0,1)),raw*.85)
    pit=step(.80,.97,cloud(q,.030,110,2))*(1-lip); C=over(C,rgb('6e4a3c'),pit*.4)
    return C,.0026*run2*step(.5,.8,v)+.0008*run*step(.5,.8,v)+.0014*fib+.0055*fine*(1-.6*e)+.0030*lump-.004*pit-.0025*marble*(1-e),.66-.06*fib+.06*fine-.08*e,0*u,np.full(len(u),.10)
def gills(u,v):
    g=np.abs(np.sin(u*np.pi*FOLDS)); half=np.abs(np.sin(u*np.pi*FOLDS*2)); fine=ringed(u,2.2,v*.05,.0130,111); hair=ringed(u,2.2,v*.03,.0060,112); slow=ringed(u,.6,v*.7,.17,113); streak=ringed(u,2.2,v*.10,.050,114); t=v+.05*streak+.03*fine; teal=step(.20,.44,t); hot=np.exp(-((t-.60)/.24)**2); ridge_=g*(1-.35*step(.5,.7,v))+half*.35*step(.5,.7,v)
    # Pale flutes where they run down into the neck, then deep green, and the light caught along the edge of each gill
    K=over(rgb('80592f'),rgb('f6dcae'),np.clip(.50+.46*g+.14*fine+.1*streak,0,1)); G=over(rgb('03191a'),rgb('17705f'),np.clip(.02+.60*ridge_**2.2+.12*fine+.22*streak,0,1)); G=over(G,rgb('7ff5e4'),np.clip(hot*step(.62,1.,ridge_)*(.55+.5*streak+.3*hair),0,1)*.85); C=over(K,G,teal)
    # Dark up behind the lip
    back=step(.84,1.,v+.02*fine); C=over(C,rgb('0c1f18'),back*.70)
    glow=np.clip(teal*(.012+.82*ridge_**5*(.14+1.15*hot)*(.75+.5*streak)+.10*slow*ridge_**3)*(1-.75*back),0,1); return C,.0085*ridge_*step(.02,.2,v)+.0014*fine+.0005*hair,.58-.10*teal,glow,.12+.43*teal
strips=[]; y0=TALL+.004
for f_,wide_,long_,hh in ((top,4.4,1.1,.085),(gills,4.4,1.1,.090)):
    a0,h_=int(y0*N0),int(hh*N0); got=[]
    def f(u,v): C,h,rough,glow,thin=f_(u,v); got.append((glow,thin)); return C,h,rough
    sheet.tile(0,a0,N0,h_,wide_,long_,f); sheet.H[a0:a0+h_,:,3]=got[0][0].reshape(h_,N0); sheet.X[a0:a0+h_,:]=got[0][1].reshape(h_,N0); strips.append((0.,a0/N0,1.,h_/N0)); y0+=hh+.004
def weave(nt,nv,power=1.):
    Ug,Vg=[a.ravel() for a in np.meshgrid(np.linspace(0,1,nt+1),np.linspace(0,1,nv+1)**power,indexing='ij')]; j=np.arange((nt+1)*(nv+1)).reshape(nt+1,nv+1); return Ug,Vg,np.concatenate([np.stack([j[:-1,:-1],j[1:,:-1],j[:-1,1:]],-1).reshape(-1,3),np.stack([j[1:,:-1],j[1:,1:],j[:-1,1:]],-1).reshape(-1,3)])
def lean_(f,u,v,e=2e-3): return unit(np.cross(f(u+e,v)-f(u-e,v),f(u,np.clip(v+e,0,1))-f(u,np.clip(v-e,0,1))))
def cloth(P,n,Ug,Vg,F,W,strip,off,mark):
    G=F.copy(); c=np.cross(P[G[:,1]]-P[G[:,0]],P[G[:,2]]-P[G[:,0]]); bad=np.einsum('ij,ij->i',c,n[G].sum(1))<0; G[bad]=G[bad][:,::-1]; G=G[np.linalg.norm(c,axis=1)>1e-10]; x0,y0_,w_,h_=strip; add(P,n,np.stack([x0+w_*(Ug*.998+.001),y0_+h_*(.01+.98*Vg)],1),G,W,off,mark)
for i,c in enumerate(CAPS):
    big=c[0]=="crown"; W=M.one(c[0]); nt=FOLDS*4 if big else FOLDS*3
    Ug,Vg,F=weave(nt,28 if big else 20,.85); f=lambda u,v:cap(u,v,c); P=f(Ug,Vg); N=lean_(f,Ug,np.clip(Vg,.03,.985)); N*=np.sign(N[:,1:2].mean()); cloth(P,N,Ug,Vg,F,W,strips[0],2.,1+i+.9*Vg)
    Ug,Vg,F=weave(nt,12 if big else 9); f=lambda u,v:under(u,v,c); P=f(Ug,Vg); N=lean_(f,Ug,np.clip(Vg,.02,.98),6e-4); N*=np.sign(np.einsum('ij,ij->i',N,V(0,-1,0)+0*N).mean()); wn=np.clip(1-Vg/.22,0,1)[:,None]; stem=M.one("neck") if big else M.one("s%s2"%c[0][-1]); cloth(P,N,Ug,Vg,F,W*(1-wn)+stem*wn,strips[1],2.,1+i+.9*Vg)
    # The lip is as thick as a hand: across the bottom of it where it tore, and up its back to where the gills begin
    e=np.linspace(0,1,nt+1); o=np.ones(nt+1); thick=.030; A_,mid_,B_,C_=cap(e,o,c),lean3(flat_(e,o,c,thick*.5,-.008),c),lean3(flat_(e,o,c,thick,.002),c),under(e,o,c); away=unit((A_-lean3(c[1][None]+0*A_,c))*V(1,0,1)); down=V(0,-1,0)+0*away; j=np.arange(nt); m=nt+1; quad=lambda a,b:np.r_[np.stack([a+j,a+j+1,b+j],1),np.stack([a+j+1,b+j+1,b+j],1)]
    cloth(np.r_[A_,mid_,B_],np.r_[unit(away+down*.6),down,unit(down*.6-away)],np.r_[e,e,e],np.r_[o*.995,o*.985,o*.975],np.r_[quad(0,m),quad(m,2*m)],W,strips[0],2.,1+i+.9)
    cloth(np.r_[B_,C_],np.r_[-away,-away],np.r_[e,e],np.r_[o*.93,o*.89],quad(0,m),W,strips[0],2.,1+i+.9)
say("capped")

# ---- thorns ----
TILE=[(.375+i*.078,y0,.070,.992-y0) for i in range(8)]
for i in range(8):
    def strip(u,v,i=i): p=np.stack([np.cos(u*6.283)*.02+i,v*.14,np.sin(u*6.283)*.02],1); f=cloud(p*V(1,.10,1),.008,310+i,3); C=over(rgb('3e2619'),rgb('a8825a'),step(-.05,.50,v+.12*f)); C=over(C,rgb('dcc296'),step(.50,1.,v+.10*f)*.75); return over(C,rgb('4a2c1c'),step(.35,.9,f)*.35),.0009*f,.50+.10*f-.12*v
    sheet.tile(int(TILE[i][0]*N0),int(TILE[i][1]*N0),int(TILE[i][2]*N0),int(TILE[i][3]*N0),.10,.14,strip)
for s,m in (("r",1),("l",-1)):
    P_=lines["w"+s]; long=P_.u[-1]; at=.20; side_=0; mids=P_.q[12:].mean(0)
    while at<.955:
        x=at*(len(P_.q)-1); k=np.array(int(x)); f=np.array(x-int(x)); a=P_.on(P_.q,k,f); t=unit(P_.on(P_.t,k,f)); r=float(P_.on(P_.r,k,f)); o=a-mids; o=unit(o-t*(o@t)); b=np.cross(t,o); g=(0.,np.pi,.9,-2.2,.25,np.pi-.3,-.9,2.3)[side_%8]+dice.uniform(-.18,.18); d=o*np.cos(g)+b*np.sin(g); l=(.046+.48*r+.022*np.sin(at*np.pi))*dice.uniform(.85,1.15)*(1. if abs(np.cos(g))>.8 else .78); w=l*.40; base=a+d*r*.80
        M.horn(carry(base[None])[0],base,base+d*l*.62+t*l*.02,base+d*l*.98+t*l*.34,w,TILE[int(dice.integers(0,8))],0,8,5,blunt=.03); Y.append(np.full(len(M.b[-1]['P']),m*at)); at+=.034+.010*dice.uniform(-1,1); side_+=1
sheet.save("mothercap"); flags=np.concatenate(Y); M.finish("mothercap",bones,rays=int(32/min(quick,2)),near=.10,reach=.85,flags=lambda P,N,off:flags)
