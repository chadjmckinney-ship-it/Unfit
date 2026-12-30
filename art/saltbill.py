import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Saltbill, from the concept of 2026-12-27: a herd grazer of the Mirror Fields, 2.3 m to the top of its bent neck, that
# scrapes salt out of the seams between the plates with a comb set round the lip of a great black scoop.
# Measured straight off the three-view sheet. Q() turns a spot on that sheet's side view into a place on the animal.
# Run: blender -b --python art/saltbill.py -- <folder>, then art/bake_painted.gd
HIDE='cdb6a4'; rgb=col; SOFT=lambda p:np.abs(p[...,0]); quick=float(os.environ.get("QUICK","1")); CELL=.0085*quick
K=.00306
def Q(x,y,X=0.): return V(X,(813-y)*K,(x-1010)*K)
def sheet_(p): return p[...,2]/K+1010,813-p[...,1]/K
def curve(q,k):
    q=np.array(q,float); q=np.concatenate([[2*q[0]-q[1]],q,[2*q[-1]-q[-2]]]); out=[]
    for i in range(1,len(q)-2):
        for t in np.arange(k)/k: a,b,c,d=q[i-1:i+3]; out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(out+[q[-2]])
def nearest(q,L):
    # Distance from each spot to a line of points, how far along it that is, and which side of it (left of travel is +)
    best=np.full(q.shape[:-1],1e9); s=np.zeros_like(best); w=np.zeros_like(best); run=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(L,axis=0),axis=1))])
    for i in range(len(L)-1): a,b=L[i],L[i+1]; ba=b-a; e=q-a; t=np.clip((e@ba)/(ba@ba),0,1); d=np.linalg.norm(e-t[...,None]*ba,axis=-1); k=d<best; best=np.where(k,d,best); s=np.where(k,run[i]+t*(run[i+1]-run[i]),s); w=np.where(k,np.sign(ba[0]*e[...,1]-ba[1]*e[...,0]),w)
    return best,s,w
def within(q,E):
    x,y=q[:,0],q[:,1]; c=np.zeros(len(q),bool)
    for (x0,y0),(x1,y1) in zip(E,np.roll(E,-1,0)): c^=((y0>y)!=(y1>y))&(x<(x1-x0)*(y-y0)/(y1-y0+1e-12)+x0)
    return c
def signed(q,E): d=nearest(q,np.concatenate([E,E[:1]]))[0]; return np.where(within(q,E),d,-d)
class Sweep:
    # A limb of changing thickness along a bent line in the middle plane: rows of [sheet x, sheet y, half its depth in sheet px, half its width in metres]
    def __init__(s,bone,rows,tone,k,cut=False):
        s.bone,s.tone,s.k,s.cut=bone,col(tone),k,cut; r=curve(rows,5); s.q=np.stack([(813-r[:,1])*K,(r[:,0]-1010)*K],1); s.r=r[:,2]*K; s.w=r[:,3]; m=max(s.r.max(),s.w.max())+k+.03; s.lo=V(-s.w.max()-k-.03,*(s.q-s.r[:,None]).min(0)-k-.03); s.hi=V(s.w.max()+k+.03,*(s.q+s.r[:,None]).max(0)+k+.03)
    def d(s,p):
        best=np.full(p.shape[:-1],9.); q=p[...,1:]; r=best*0; w=best*0
        for a,b,ra,rb,wa,wb in zip(s.q,s.q[1:],s.r,s.r[1:],s.w,s.w[1:]): ba=b-a; e=q-a; t=np.clip((e@ba)/(ba@ba),0,1); d=np.linalg.norm(e-t[...,None]*ba,axis=-1); k=d-(ra+(rb-ra)*t)<best-r; best=np.where(k,d,best); r=np.where(k,ra+(rb-ra)*t,r); w=np.where(k,wa+(wb-wa)*t,w)
        x=p[...,0]; f=np.hypot(best/r,x/w)+1e-9; return f*(f-1)/(np.hypot(best/r**2,x/w**2)+1e-9)

# ---- the trunk: its outline from the side, how wide it is and how square ----
#      x   top bottom widest half  upper lower
KEYS=[(790,196,272,236,.105,1.9,2.0),(812,162,298,236,.165,1.7,2.0),(832,140,314,233,.205,1.6,2.1),(860,127,320,232,.228,1.55,2.1),(890,113,319,231,.242,1.5,2.1),(920,105,318,230,.250,1.5,2.1),(960,101,316,228,.255,1.5,2.1),(1000,104,315,228,.252,1.5,2.1),(1040,112,315,230,.243,1.5,2.1),(1080,125,314,234,.225,1.55,2.1),
 (1120,142,310,238,.200,1.6,2.0),(1160,161,305,243,.168,1.7,2.0),(1200,186,298,250,.136,1.8,2.0),(1240,212,288,254,.103,1.9,2.0),(1280,229,279,256,.073,2.0,2.0),(1320,239,272,256,.049,2.0,2.0),(1360,245,264,254,.029,2.0,2.0),(1390,249,256,252,.012,2.0,2.0),(1403,250.5,252.5,251.5,.004,2.0,2.0)]
_k=np.array(KEYS); _z=np.linspace(786,1406,1241); _raw=np.stack([np.interp(_z,_k[:,0],_k[:,i]) for i in range(1,7)],1); _g=np.exp(-(np.arange(-40,41)/16.)**2); _g/=_g.sum(); _sm=np.stack([np.convolve(np.pad(c,40,mode='edge'),_g,'valid') for c in _raw.T],1); _w=step(1395,1350,_z)[:,None]; _t=_raw*(1-_w)+_sm*_w
Z=(_z-1010)*K; TABLE=np.stack([(813-_t[:,0])*K,(813-_t[:,1])*K,(813-_t[:,2])*K,_t[:,3],_t[:,4],_t[:,5]],1)
def section(z): return [np.interp(z,Z,TABLE[:,i]) for i in range(6)]
def ring(x,y,z):
    top,bot,mid,half,nu,nd=section(z); up=y>mid; hy=np.where(up,top-mid,mid-bot)+1e-4; n=np.where(up,nu,nd); u,v=np.abs(x)/half+1e-6,np.abs(y-mid)/hy+1e-6; return (u**n+v**n)**(1/n),u,v,n,half,hy
def trunk(p):
    z=p[...,2]; f,u,v,n,hx,hy=ring(p[...,0],p[...,1],z); g=ring(p[...,0],p[...,1],z+.012)[0]-ring(p[...,0],p[...,1],z-.012)[0]; k=f**(1-n); s=np.sqrt((u**(n-1)*k/hx)**2+(v**(n-1)*k/hy)**2+(g/.024)**2); return np.maximum((f-1)/s,np.maximum(Z[0]-z,z-Z[-1]))
NECK=[(826,224,72,.198),(792,233,62.5,.178),(765,240,53,.155),(734,244,45,.136),(705,231,37,.123),(682,205,33.5,.117),(665,173,34.5,.116),(647,138,35,.117),(623,113,35,.119),(594,101,36,.127),(561,103,37,.135),(531,117,39.5,.143),(506,140,43,.151),(481,165,46,.152),(457,189,43.5,.138),(440,207,34,.108)]
# The slack pouch under its throat: its middle, half as deep as it hangs, half its width
POUCH=[(516,190,4,.020),(530,172,9,.045),(549,152,13,.064),(578,141,14,.078),(604,146,16,.086),(622,166,17,.088),(636,200,19,.088),(649,226,24,.090),(668,252,29,.094),(690,275,36,.100),(711,294,42,.106),(734,304,45,.108),(761,303,39,.104),(790,303,28,.092),(822,311,18,.070),(842,310,13,.050)]
AXIS=np.array([(1403,251),(1320,256),(1240,250),(1160,234),(1080,220),(1000,210),(920,211),(860,222)]+[r[:2] for r in NECK]+[(424,227),(406,252)],float)

# ---- joints ----
HIP,KNEE,HOCK,ANK=Q(1030,215,.110),Q(968,328,.135),Q(1030,520,.126),Q(995,768,.150)
SPINE=[("body",-1,(1010,225)),("chest",0,(925,226)),("n1",1,(790,231)),("n2",2,(727,243)),("n3",3,(676,192)),("n4",4,(641,128)),("n5",5,(580,100)),("n6",6,(526,120)),("head",7,(492,152)),("jaw",8,(478,224)),("pouch",3,(735,290)),("tail1",0,(1185,236)),("tail2",11,(1290,254))]
bones=[[n,p,Q(*q).tolist()] for n,p,q in SPINE]
TOEROOT=ANK+V(.012,-.082,-.150)
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones); bones+=[["h%s1"%s,0,f(HIP)],["h%s2"%s,n,f(KNEE)],["h%s3"%s,n+1,f(HOCK)],["h%s4"%s,n+2,f(ANK)],["h%s5"%s,n+3,f(TOEROOT)]]
names=[b[0] for b in bones]
EYE=(Q(463,187,.1140),.0420,unit(V(.88,.03,-.47)))

# ---- the animal ----
B=Body(); B.shapes.append(Made("body",trunk,V(-.30,Q(0,330)[1],Z[0]-.03),V(.30,Q(0,92)[1],Z[-1]+.03),HIDE,.05))
B.shapes.append(Sweep("n1",NECK,HIDE,.07))
# Snout: a smooth knob that sits over the root of the bill
for a,b,ra,rb in ((Q(447,204),Q(415,234),.112,.070),(Q(415,234),Q(405,251),.070,.049)): B.cone("head",a,b,ra,rb,HIDE,.05)
NOSE=B.shapes[-2:]
lobe(B,"head",Q(440,226,.056),Q(484,198,.104),.050,.7,HIDE,.05,(1,.2,0),True)          # cheeks, down to the corner of the mouth
B.shapes.append(Sweep("n3",POUCH,'c9806c',.030))
# Its mouth: the face stops along a line and the bill comes out from under it
MOUTH=np.array([(376,264),(392,266),(402,268),(415,262),(428,252),(441,239),(456,227),(470,220),(485,214.5),(480,232),(476,250),(474,300),(376,300)],float)
def gape(p): x,y=sheet_(p); q=np.stack([x.ravel(),y.ravel()],1); return -signed(q,MOUTH).reshape(x.shape)*K
_gape=len(B.shapes)
B.shapes.append(Made("head",gape,V(-.24,Q(0,300)[1],Q(376,0)[2]),V(.24,Q(0,205)[1],Q(490,0)[2]),HIDE,.007,True))
B.cone("head",Q(479,196),Q(476,232),.080,.018,HIDE,.020)
def brow(m,a,b,c,r0,r1,k): horn(B,"head",a*V(m,1,1),b*V(m,1,1),c*V(m,1,1),r0,r1,HIDE,k)
for m in (1,-1):
    brow(m,Q(444,186,.106),Q(462,164,.150),Q(488,168,.142),.022,.016,.040)
    c,e,g=EYE; B.shapes.append(Shape('ball',"head",HIDE,.030,(c-g*.008)*V(m,1,1),r=V(e,e,e)*1.13))
# The point of its breast hangs between its legs like the flap of a coat, with a second, shorter one behind
B.cone("chest",Q(872,292),Q(907,408),.150,.012,HIDE,.05); B.cone("chest",Q(893,290),Q(911,372),.112,.012,HIDE,.012)
# Legs: a haunch, a drumstick, two rods with a knuckle between, a ball at the heel and three fat toes
lobe(B,"h*1",Q(1062,150,.118),Q(960,372,.150),.232,.66,HIDE,.075,(1,.1,0),True)
B.cone("h*2",KNEE+V(0,.02,0),Q(989,392,.134),.122,.088,HIDE,.07,True); B.cone("h*2",Q(989,392,.134),Q(1006,445,.130),.088,.053,HIDE,.05,True); B.cone("h*2",Q(1006,445,.130),HOCK+V(0,.03,-.004),.053,.046,HIDE,.04,True)
B.ball("h*2",HOCK+V(0,.004,-.022),(.068,.074,.066),HIDE,.030,True); B.ball("h*3",HOCK+V(0,.010,.046),(.046,.066,.036),HIDE,.030,True)
def shank(p,m,back):
    # One clean sweep, fuller at both ends and broader than it is deep, with the tendon standing off the back of it
    a=HOCK*V(m,1,1); ab=ANK*V(m,1,1)-a; s=np.clip((p-a)@ab/(ab@ab),-.02,1.02); q=p-(a+s[...,None]*ab)-V(0,0,.036 if back else -.010); top=np.exp(-(s/.24)**2); low=np.exp(-((1-s)/.26)**2)
    r=np.stack([.026+.008*top+.012*low]*3,-1) if back else np.stack([.041+.014*top+.020*low,.032+.012*top+.020*low,.032+.012*top+.020*low],-1)
    k0=np.linalg.norm(q/r,axis=-1); return k0*(k0-1)/(np.linalg.norm(q/r**2,axis=-1)+1e-9)
for m,s in ((1,"r"),(-1,"l")):
    for back,k in ((False,.030),(True,.008)): B.shapes.append(Made("h%s3"%s,lambda p,m=m,back=back:shank(p,m,back),np.minimum(HOCK,ANK)*V(m,1,1)-V(.10,.10,.12),np.maximum(HOCK,ANK)*V(m,1,1)+V(.10,.10,.12),HIDE,k))
B.ball("h*4",ANK+V(.002,.012,.004),(.064,.070,.066),HIDE,.05,True); B.ball("h*4",ANK+V(0,.034,.094),(.053,.054,.046),HIDE,.016,True)
B.cone("h*4",ANK+V(0,-.03,.0),ANK+V(.004,-.080,.022),.062,.054,HIDE,.04,True); B.cone("h*4",ANK+V(.006,-.088,.030),ANK+V(.008,-.092,-.150),.050,.056,HIDE,.045,True); B.cone("h*4",ANK+V(.002,.040,-.018),ANK+V(.006,-.058,-.165),.058,.052,HIDE,.04,True)
#     root of the toe, its knuckle, the middle of its nail, thickness
TOES=[((.034,-.040,-.045),(.074,-.066,-.140),(.104,-.091,-.215),.0445),((.010,-.034,-.060),(.012,-.054,-.200),(.010,-.090,-.350),.0480),((-.026,-.040,-.050),(-.062,-.060,-.180),(-.092,-.091,-.330),.0450)]
for a,b,c,r in TOES:
    a,b,c=ANK+V(*a),ANK+V(*b),ANK+V(*c); B.cone("h*4",a,b,r*1.05,r*1.04,HIDE,.022,True); B.cone("h*5",b,c,r*1.04,r*1.0,HIDE,.014,True)
def nail(p):
    d=np.full(p.shape[:-1],9.)
    for m in (1,-1):
        for a,b,c,r in TOES: q=(p-(ANK+V(*c))*V(m,1,1)); g=unit(V(c[0]-b[0],0,c[2]-b[2])*V(m,1,1)); u=q@g; v=q@V(g[2],0,-g[0]); k=V(r*1.07,r*1.10,.066); e=np.stack([v,q[...,1],u+.002],-1); k0=np.linalg.norm(e/k,axis=-1); d=np.minimum(d,k0*(k0-1)/(np.linalg.norm(e/k**2,axis=-1)+1e-9))
    return d
for m,s in ((1,"r"),(-1,"l")): B.shapes.append(Made("h%s5"%s,lambda p,m=m:nail(p)+np.where(p[...,0]*m<0,9.,0.),ANK*V(m,1,1)+V(-.19,-.17,-.45),ANK*V(m,1,1)+V(.19,.02,-.12),HIDE,.004))
for m,s in ((1,"r"),(-1,"l")): B.shapes.append(Made("h%s4"%s,lambda p:p[...,1]-.003,ANK*V(m,1,1)+V(-.22,-.22,-.50),ANK*V(m,1,1)+V(.22,-.10,.16),HIDE,.006,True))
# Nostrils, and the slots between its lids with a shut lid behind for when the game hides the ball
def nostril(p): x,y=sheet_(p); u=(x-419.5)*.55-(y-226)*.835; v=(x-419.5)*.835+(y-226)*.55; return np.maximum(np.maximum((np.hypot(u/6.8,v/3.4)-1)*3.4*K,.030-np.abs(p[...,0])),-.014-np.minimum(NOSE[0].d(p),NOSE[1].d(p)))
B.shapes.append(Made("head",nostril,Q(405,240,-.12),Q(434,212,.12),HIDE,.007,True))
FORE=np.sign(-unit(np.cross(V(0,1,0),EYE[2]))[2])
def lids(q):
    c,ball,g=EYE; a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a); u,v,w=(q-c)@a,(q-c)@b,(q-c)@g; v=v+.10*u*FORE; return u,v,w,np.hypot(u/(ball*.90),v/(ball*np.where(v>0,.72,.74)))
def opening(p): q=p*V(1,1,1); q=np.concatenate([np.abs(p[...,:1]),p[...,1:]],-1); u,v,w,l=lids(q); ball=EYE[1]; return np.maximum(np.maximum((l-1)*ball*.7,ball*.12-w),ball*.89-np.linalg.norm(q-EYE[0],axis=-1))
for m in (1,-1): c=EYE[0]*V(m,1,1); B.shapes.append(Made("head",opening,c-.075,c+.075,HIDE,.005,True))
LEGS={n:[q for q in B.shapes if q.bone==n and not q.cut] for n in names if n[0]=="h" and n[1] in "lr"}

# ---- the bill ----
# Along it from the root, forward of it, and across, in sheet px
A0=Q(440,235); AD,AW=V(0,-.9615,-.275),V(0,.275,-.9615)
def bills(p): q=p-A0; return np.abs(p[...,0])/K,(q@AD)/K,(q@AW)/K
_a=[-46,-30,-12,10,42,62,80,104,130,150,176]; HALF=[25,27,29,31,38.5,45,53,62,69.5,72,73]; FRONT=[15,18,21,25,33,38.5,43,49,55,59,62]; REAR=[33,34,35,37,43,47,52,54,53,50,48]
_as=np.linspace(-46,176,223); _bt=[]
for c in (HALF,FRONT,REAR): r=np.interp(_as,_a,c); g=np.exp(-(np.arange(-30,31)/12.)**2); g/=g.sum(); _bt.append(np.convolve(np.pad(r,30,mode='reflect',reflect_type='odd'),g,'valid'))
def bell(x,a,w):
    h,f,r=(np.interp(a,_as,t) for t in _bt); c=-6.; e=np.where(w>c,f-c,r+c); n=np.where(w>c,2.45,2.3); u=x/h+1e-6; v=np.abs(w-c)/e+1e-6; k=(u**n+v**n)**(1/n); g=np.sqrt((u**(n-1)*k**(1-n)/h)**2+(v**(n-1)*k**(1-n)/e)**2); return k,(k-1)/g
def lipend(x,w): return np.interp(w,_lw,_lip)
_lw=np.linspace(-66,80,147); _lip=np.interp(_lw,[-66,-60,-52,-42,-30,-4,14,30,45,58,68,80],[80,92,108,126,142,160,168.5,172,172,168.5,161,150]); _g=np.exp(-(np.arange(-15,16)/5.)**2); _lip=np.convolve(np.pad(_lip,15,mode='edge'),_g/_g.sum(),'valid')
def behind(a,w): return w+.78*np.interp(a,_as,_bt[2])
# Upper: a shell that wraps round from edge to edge, open behind and beneath
def bucket(p):
    # A sheet of horn with a rounded edge all the way round, filled in solid at its root
    x,a,w=bills(p); k,d=bell(x,a,w); e=a-lipend(x,w); b=behind(a,w); T=4.5+2.5*step(80,45,a)*step(-5,25,w); o=np.sqrt(np.maximum(T-b,0)**2+np.maximum(e+T,0)**2+(d+T)**2)-T
    q=np.stack([d+5,5-b,a-28-26*step(0,28,w)+5],-1); s=np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-5; return np.maximum(np.minimum(o,s),-44-a)*K
def rim(p):
    # Where it is on the comb: out from the bill's side, up from its lip, and how far round
    x,a,w=bills(p); k,d=bell(x,a,w); return d,a-lipend(x,w),np.arctan2(p[...,0]/K,w+20)
def combs(p): x,a,w=bills(p); d,e,t=rim(p); r=np.interp(np.abs(t),[0,1.55,1.85,2.02,2.14],[11.,10.6,9.5,8.,6.])*np.clip(behind(a,w)/16,0,1)**.5; return (np.hypot((d+4.6),(e+7.5)*.80)-r)*K
C_=Body(); _lo,_hi=V(-.27,1.17,-2.16),V(.27,1.86,-1.58)
for f,t,k,c in ((bucket,'3a3432',.004,False),(combs,'e0cebe',.004,False)): C_.shapes.append(Made("head",f,_lo,_hi,t,k,c))
# Lower: one curved scoop, narrow at the hinge and widening to a round blade that shuts up inside the comb. No flat, no corner
SCOOP=curve([(-26,-27),(-4,-29.5),(20,-33),(45,-38),(70,-42),(92,-41.5),(113,-34),(131,-19),(145,-1),(155,18),(161,38)],10); _ss=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(SCOOP,axis=0),axis=1))]); _L=_ss[-1]
def scoop(p):
    # Along it from the hinge, how far off its middle sheet towards the inside, half its width there, and out from its surface
    x,a,w=bills(p); q=np.stack([a,w],-1); sh=q.shape[:-1]; f=q.reshape(-1,2); best=np.full(len(f),1e9); s=np.zeros(len(f)); v=np.zeros(len(f))
    for i in range(len(SCOOP)-1):
        A,B_=SCOOP[i],SCOOP[i+1]; g=B_-A; l=np.linalg.norm(g); u=np.clip((f-A)@g/l**2,0,1 if i<len(SCOOP)-2 else 9); o=f-A-u[:,None]*g; m=(o**2).sum(1); n=m<best; best[n]=m[n]; s[n]=_ss[i]+u[n]*l; v[n]=(np.sqrt(m)*np.sign(g[0]*o[:,1]-g[1]*o[:,0]))[n]
    s,v=s.reshape(sh),v.reshape(sh); t=s/_L; W=np.interp(s,_wide[0],_wide[1]); kk=((x/W)**2.4+(np.maximum(s-(_L-44),0)/44)**2.4+1e-9)**(1/2.4); T=np.interp(t,[0,.2,.7,1],[5.,4.6,4.2,3.2])
    m=x/W; bow=np.interp(t,[0,.15,.6,1],[1.,4.,8.,7.])*np.minimum(m,1.15)**2; o=np.hypot(np.maximum((kk-1)*W+T,0),v-bow)-T; return s,v-bow,W*(1-np.clip((s-(_L-44))/44,0,1)**2.4)**(1/2.4),o
_wide=[np.linspace(0,1,60)*_L]; _g=np.exp(-(np.arange(-8,9)/4.)**2); _wide.append(np.convolve(np.pad(np.interp(_wide[0]/_L,[0,.18,.36,.50,.62,.72,.82,1.],[14,17,21.5,25,30,38,45,48]),8,mode='edge'),_g/_g.sum(),'valid'))
J_=Body(); J_.shapes.append(Made("jaw",lambda p:scoop(p)[3]*K,_lo,_hi,'2f2927',.004))

# ---- what belongs to what ----
_ax=np.stack([(813-AXIS[:,1])*K,(AXIS[:,0]-1010)*K],1); _axis=curve(np.concatenate([_ax],1),4)
def along(p): d,s,w=nearest(p[...,1:],_axis); return d,s,w
MARK={n:float(along(Q(*q)[None])[1][0]) for n,_,q in SPINE}; END=float(along(Q(1403,251)[None])[1][0])
ORDER=["tail2","tail1","body","chest","n1","n2","n3","n4","n5","n6","head"]; FROM=[0,MARK["tail2"],MARK["tail1"],MARK["chest"]]+[MARK[n] for n in ("n1","n2","n3","n4","n5","n6","head")]+[99.]
_pq=np.stack([(813-np.array([r[1] for r in POUCH]))*K,(np.array([r[0] for r in POUCH])-1010)*K],1); _pouch=curve(_pq,4); _pr=curve(np.array([[r[2],r[3]/K] for r in POUCH]),4)*K
def pouch(p):
    # How far into the pouch a spot is, along it, and how far down it hangs
    d,s,w=nearest(p[...,1:],_pouch); run=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(_pouch,axis=0),axis=1))]); r=np.interp(s,run,_pr[:,0]); return d/r,s/run[-1],-w*d/r
PALE=np.array([(400,300),(515,300),(521,183),(533,164),(549,150),(566,140),(581,137),(599,139),(614,149),(627,169),(640,199),(655,226),(676,252),(700,276),(716,286),(731,292),(752,295),(780,295),(800,304),(820,315),(840,326),(840,420),(400,420)],float)      # below and behind this line the throat is salmon
def belongs(p):
    def f(p):
        W=np.zeros((len(p),len(names))); z=p[:,2]; d,s,_=along(p); by=(p[:,1]<Q(0,120)[1])&(z>Q(880,0)[2]-.62)&(z<Q(1160,0)[2])&~((p[:,1]>.45)&(z<Q(915,0)[2])); near={n:np.full(len(p),9.) for n in LEGS}; pb=p[by]
        for n,q in LEGS.items():
            if len(pb): near[n][by]=np.min([k.d(pb) for k in q],0)+(0. if n[2]=='1' else np.where(pb[:,0]*(1 if n[1]=='r' else -1)<0,9.,0.))
        t=np.where(p[:,1]>Q(0,420)[1],trunk(p),9.); t=np.where(z<Z[0]+.02,np.minimum(t,d-.2),t); L=np.stack([t-.012]+list(near.values()),1); w=np.exp(-(L-L.min(1,keepdims=True))/.028); w/=w.sum(1,keepdims=True)
        for i,n in enumerate(near): W[:,names.index(n)]=w[:,i+1]
        soft=.075
        for i,n in enumerate(ORDER): so0,so1=(soft if i<4 else .055),(soft if i<3 else .055); W[:,names.index(n)]=w[:,0]*(1. if i==0 else step(FROM[i]-so0,FROM[i]+so0,s))*(1-step(FROM[i+1]-so1,FROM[i+1]+so1,s))
        # The loosest part of the pouch swings by itself
        x,y=sheet_(p); g=step(-.35,.9,pouch(p)[2])*np.exp(-((x-735)/42)**2)*step(286,318,y)*(y<360)*(x<835); W*=(1-.8*g)[:,None]; W[:,names.index("pouch")]+=.8*g; return W
    return spread(f,p)
def pick(W,*a): return W[:,[i for i,n in enumerate(names) if n in a or (n[0]=="h" and n[1] in "lr" and n[0]+"*"+n[2:] in a)]].sum(1)
def legline(p):
    # Down the leg from hip to nails, 0 to 5
    q=np.stack([SOFT(p),p[:,1],p[:,2]],1); L=[HIP,KNEE,HOCK,ANK,TOEROOT,TOEROOT+V(0,-.005,-.24)]; best=np.full(len(p),9.); s=np.zeros(len(p))
    for i in range(5): ba=L[i+1]-L[i]; t=np.clip((q-L[i])@ba/(ba@ba),0,1); d=np.linalg.norm(q-L[i]-t[:,None]*ba,axis=1); w=d<best; best=np.where(w,d,best); s=np.where(w,i+t,s)
    return s
def nailed(p): return step(.0060,.0015,nail(p))*(p[:,1]<.12)
def eyeward(p): q=np.stack([SOFT(p),p[:,1],p[:,2]],1); u,v,w,l=lids(q); return np.linalg.norm(q-EYE[0],axis=1)/EYE[1],l,w,u*FORE/EYE[1],v/EYE[1]
def slack(p):
    # The folds of the pouch run along it, gathering and parting
    k,s,v=pouch(p); w=noise(p*V(1,.6,.6),.10,51); w2=noise(p,.04,52); a=np.arctan2(v,SOFT(p)/.07); return np.abs(np.sin(a*7.5+2.4*w+.8*w2+3.*s)),k,s,v
def salmon(p): x,y=sheet_(p); return np.where((x>500)&(x<850)&(y<370)&(y>130),signed(np.stack([x,y],1),PALE),-9.)
FOLDS=[(curve([(1052,164),(1016,177),(986,200),(966,229),(951,264),(940,302),(936,330)],5),30.),(curve([(893,196),(901,226),(906,258),(909,290),(910,318)],5),26.)]
def tucked(p,W):
    # How dark the hollow in front of each crease is, and how close the crease itself
    x,y=sheet_(p); q=np.stack([x,y],1); out=np.zeros(len(p)); line=np.zeros(len(p)); on=step(.07,.14,SOFT(p))*(y<350)*(y>150)*(x>860)*(x<1080)
    for n,(L,wide) in enumerate(FOLDS): run=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(L,axis=0),axis=1))]); d,s,w=nearest(q,L); e=np.sin(np.pi*np.clip(s/run[-1]*.80+.10,0,1))**.8; side=(w>0) if n==0 else (w<0); out=np.maximum(out,np.exp(-(d/wide)**1.5)*side*e*on); line=np.maximum(line,np.exp(-(d/3.2)**2)*e*on)
    return out,line
def folds(p):
    # Mostly smooth. Creases where the haunch meets the belly, round the hock and foot, and the slack of the throat
    x,y=sheet_(p); s=legline(p); W=belongs(p); leg=pick(W,"h*1","h*2","h*3","h*4","h*5"); w=noise(p,.13,11); w2=noise(p,.05,12); low=leg*step(1.55,1.75,s); far,lid,out,_,ev=eyeward(p)
    ringed=lambda c,wide,per:np.exp(-((s-c)/wide)**2)*(np.abs(np.sin(s*per+2.2*w+.6*w2))-.55); h=low*(.0045*ringed(2.02,.10,46.)+.0050*ringed(2.98,.12,38.)); toe=low*step(3.25,3.7,s)*(1-nailed(p)); h+=toe*.0048*(np.abs(np.sin(p[:,2]*75+1.4*w+np.abs(p[:,0])*8))-.5)
    fold,k,ps,v=slack(p); red=step(-1.,3.,salmon(p))*step(1.6,1.1,k); h+=red*(.0150*(fold-.45)+.012*np.maximum(noise(p*V(.5,1,1),.050,53),0)*step(.2,.9,v))
    hol,lin=tucked(p,W); h-=.0100*hol+.0045*lin; neck=step(800,700,x)*(1-red); h+=.0022*neck*step(1.0,.3,far*.4)*0+.0026*step(620,760,x)*step(900,800,x)*(1-red)*(np.abs(np.sin(x*.16+3*w+y*.03))-.6)*step(225,275,y)
    h+=.0030*np.cos((far-1.30)*14.)*step(2.0,1.45,far)*step(1.02,1.16,far)*(out>-.03); return (h+.0040*cloud(p,.30,14,2)*(1-leg*step(1.5,2.,s)))*step(.99,1.12,far)

# ---- colour ----
SADDLE=np.array([(625,40),(637,84),(645,100),(657,119),(665,138),(672,156),(680,176),(690,198),(702,215),(716,229),(735,238),(755,240),(770,234),(790,232),(800,240),(808,256),(818,272),(830,285),(843,298),(855,312),(863,328),(861,300),(858,270),(860,242),(868,222),(878,205),(890,185),(905,170),(925,157),(950,145),(970,138),(1000,130),(1020,134),(1060,145),(1080,153),(1120,168),(1160,184),(1200,207),(1240,230),(1280,245),(1320,257),(1360,262),(1420,256),(1420,40)],float)
BARE=np.array([(752,199),(768,192),(790,179),(810,164),(835,150),(860,138),(866,143),(850,156),(835,165),(815,175),(795,185),(775,196)],float)
STRIPE=curve([(522,112,1.6),(508,130,4.2),(493,149,6.6),(480,165,8.),(464,186,11.),(453,205,6.8),(444,225,5.4),(434,252,4.4)],5)
def leather(p,n):
    W=belongs(p); x,y=sheet_(p); X=SOFT(p); s=legline(p); leg=pick(W,"h*1","h*2","h*3","h*4","h*5"); low=pick(W,"h*2","h*3","h*4","h*5")
    warp=.030*np.stack([noise(p,.11,21),noise(p,.11,22),noise(p,.11,23)],1); lump=cloud(p,.17,24,3); patch=cloud(p,.42,25,3); fine=cloud(p,.022,26,3); grit=cloud(p,.0085,28,2); comb_=cloud((p+warp*.4)*V(1,.55,.55)@np.array([[1,0,0],[0,.8,.6],[0,-.6,.8]])*V(1,1,.34),.016,27,3)
    # Ivory, creased all over in fine whorls like a fingertip
    whorl=np.minimum(step(.0,.42,ridge(p+warp*.35,.017,41)),.35+.65*step(.0,.35,ridge(p+warp*.5,.029,43))); C=over(rgb('b79c89'),rgb('e8d6c8'),np.clip(.60+.06*lump+.05*patch+.10*fine+.07*comb_+.17*(whorl-.75),0,1)); under=step(.10,-.75,n[:,1]+.10*lump)*(1-low); C=over(C,rgb('c0a08a'),under*.22); hol,lin=tucked(p,W); C=over(C,rgb('8f715b'),np.clip(hol*.62+lin*.45,0,.8))
    # Saddle: maroon laid on in ragged strokes, thinning to flecks at its edge
    q=np.stack([x,y],1); torso=(1-low)*(y<345)*(x>620); m=np.where(torso>.2,signed(q,SADDLE),-99.); b=np.where(torso>.2,signed(q,BARE),-99.); m=np.minimum(m,-b); stroke=cloud(np.stack([p[:,0]*1.,p[:,1]*.45+p[:,2]*.30,p[:,2]*1.-p[:,1]*.75],1),.024,61,4)*7.+comb_*6.+cloud(p*V(1,.8,.5),.011,69,2)*3.; sad=step(-1.6,1.6,m+stroke)*torso; fleck=cells(p*V(1,.7,1),.017,62); sad=np.maximum(sad,step(.30,.18,fleck[0])*step(-11,-2,m)*step(.45,.6,fleck[2])*torso*.85); inner=step(.28,.16,fleck[0])*step(14,2,m)*step(.60,.72,fleck[2]); sad*=1-.75*inner
    red=over(rgb('4d1c1c'),rgb('86403e'),np.clip(.45+.30*comb_+.22*fine+.20*lump+.16*stroke/7.,0,1)); red=over(red,rgb('3f1516'),step(.03,.0,X)*step(790,840,x)*step(1150,1080,x)*.6); C=over(C,red,sad*.97)
    # Throat
    fold,k,ps,v=slack(p); sal=step(-1.4,1.4,salmon(p)+2.*fine)*step(1.9,1.2,k)*(1-low); flesh=over(rgb('8c3f31'),rgb('de9581'),np.clip(.22+.85*fold**.7+.12*fine+.10*lump,0,1)); C=over(C,flesh,sal)
    # Shins: maroon comes up out of the ivory in flecks, darkens past the hock, scaled and dusted with salt
    down=low*step(1.05,1.12,s); at=s-1.; cel=cells(p*V(1,.62,1),.0125,63); rag=.05*cloud(p*V(1,.35,1),.022,64,3)+.07*(cel[2]-.5); mar=step(.40,.53,at+rag)*down+0*at; shin=over(rgb('5f2f28'),rgb('8a514a'),np.clip(.45+.3*fine+.25*lump+.35*(cel[2]-.5),0,1)); dark=over(rgb('55342e'),rgb('8c6860'),np.clip(.42+.3*fine+.25*lump+.45*(cel[2]-.5),0,1)); foot=over(rgb('54403a'),rgb('9a8279'),np.clip(.46+.3*fine+.2*lump+.45*(cel[2]-.5),0,1))
    shin=over(over(shin,dark,step(1.78,2.12,s+.08*lump)),foot,step(2.75,3.25,s+.1*lump)); crackle=step(.16,.02,cel[1]); shin=over(shin,rgb('2c1613'),crackle*.55); sc=cells((p+.004*np.stack([noise(p,.012,71),noise(p,.012,72),noise(p,.012,73)],1))*V(1,.36,1),.0078,65); salt=step(.44+.16*grit,.24+.16*grit,sc[0])*step(.46-.16*step(2.1,2.8,s),.62-.16*step(2.1,2.8,s),sc[2]+.30*cloud(p,.045,66,2)); shin=over(shin,rgb('d9c2b4'),salt*.62*step(1.45,1.7,s)); C=over(C,shin,mar)
    w=noise(p,.13,11); w2=noise(p,.05,12); deepr=lambda c,wide,per:np.exp(-((s-c)/wide)**2)*step(.34,.04,np.abs(np.sin(s*per+2.2*w+.6*w2))); toe=low*step(3.25,3.7,s); deep=mar*(deepr(2.02,.12,46.)+deepr(2.98,.14,38.)+toe*step(.34,.04,np.abs(np.sin(p[:,2]*75+1.4*w+X*8)))); C=over(C,rgb('26120f'),np.clip(deep*.6,0,.8))
    # Nails: cream, ringed like shells
    nl=nailed(p); d1=np.full(len(p),9.); nn=np.zeros(len(p))
    for a_,b_,c_,r_ in TOES: c0=ANK+V(*c_); g=unit(V(c_[0]-b_[0],0,c_[2]-b_[2])); e=np.stack([X,p[:,1],p[:,2]],1)-c0; u=e@g; k_=np.linalg.norm(e,axis=1); nn=np.where(k_<d1,np.linalg.norm(e-g*.075+V(0,.058,0),axis=1),nn); d1=np.minimum(d1,k_)
    ringn=np.sin(nn*560+1.6*noise(p,.03,67)); ivory=over(rgb('a78a72'),rgb('dcc6ae'),np.clip(.55+.30*ringn+.2*fine+.15*lump,0,1)); C=over(C,ivory,nl)
    # Head: a pinkish knob, a crown flecked with turquoise, a grey stripe through the eye
    hd=pick(W,"head","n6"); knob=step(434,408,x+.35*(222-y))*hd; C=over(C,over(rgb('cfa894'),rgb('ecd2c2'),np.clip(.6+.3*lump+.2*fine,0,1)),knob*.75); ax,axs,side=along(p); crown=hd*step(505,470,x-.2*(y-110))*step(-2,8,-(side*ax)/K+6)*step(420,400,1e-9*x+410-0)*0
    line=np.array([(396,226),(440,196),(470,150),(520,95)],float); ab=nearest(q,line); above=np.where(ab[2]>0,-1.,1.); above=(q@V(.62,.78)-V(452,172)@V(.62,.78)); region=hd*step(14,-4,above+7*lump)*step(-2,14,x-400)*step(512,490,x)*step(212,196,y); sp=cells(p*V(1,1,1)@np.array([[1,0,0],[0,.74,.67],[0,-.67,.74]])*V(1,.72,1.15),.0215,68); spot=step(.37,.27,sp[0])*step(.22,.32,sp[2])*region; C=over(C,over(rgb('2f6a80'),rgb('6ea3b0'),sp[2]),spot*.95); near2=hd*np.exp(-((x-492)/14)**2-((y-184)/14)**2); C=over(C,rgb('3f7487'),step(.36,.26,sp[0])*step(.25,.5,near2)*.9)
    dd,ds,_=nearest(q,STRIPE[:,:2]); run=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(STRIPE[:,:2],axis=0),axis=1))]); wide=np.interp(ds,run,STRIPE[:,2]); st=step(1.0,-1.0,dd-wide+1.6*fine+2.4*comb_)*hd*step(.030,.055,X); C=over(C,over(rgb('332d2b'),rgb('625a56'),np.clip(.42+.35*fine+.35*comb_+.1*lump,0,1)),st*.97)
    far,lid,out,eu,ev=eyeward(p); sock=step(1.75,1.10,far)*(out>-.04); C=over(C,over(rgb('453d3b'),rgb('7d7470'),np.clip(.5+.4*fine,0,1)),sock*.80); edge=step(1.22,1.04,lid)*step(-.01,.012,out); C=over(C,rgb('17100f'),edge*.88); shut=step(1.16,1.0,lid)*step(-.01,.012,out)*step(1.06,.98,far); C=over(C,over(rgb('6b5f5b'),rgb('a3958d'),np.clip(.5+.4*fine,0,1)),shut); C=over(C,rgb('191110'),shut*step(.08,.03,np.abs(ev+.10)))
    u=(x-419.5)*.55-(y-226)*.835; v=(x-419.5)*.835+(y-226)*.55; nd=np.hypot(u/6.8,v/3.4); C=over(C,rgb('8a5f50'),step(1.9,1.1,nd)*hd*.5*(X>.02)); C=over(C,rgb('331a15'),step(1.25,.80,nd)*hd*(X>.02)); hood=np.exp(-((nd-1.75)/.22)**2)*step(-.2,.6,-(v/3.4-u/14))*hd; C=over(C,rgb('9d7565'),hood*.45); split=step(1.5,.4,np.abs(x-396.5))*step(247,253,y)*hd; C=over(C,rgb('7e574a'),split*.6)
    lipd=step(6,0,signed(q,np.array([(388,262),(400,266),(426,255),(441,240),(456,228),(484,216),(484,300),(388,300)],float))*-1)*hd*(y<275); C=over(C,rgb('7d6253'),lipd*.35)
    crease=np.exp(-((leg-.5)/.20)**2)*step(.10,.17,X)*(s<1.4); C=over(C,rgb('8c6d57'),crease*.35*(1-sad))
    skin_=(1-mar)*(1-nl)*(1-st); h=.00014*(whorl-.7)*skin_*(1-.6*sad)+.0004*fine*skin_+.0011*comb_*(sad*1.+.45*(1-sad))*(1-mar)*(1-nl)-.0007*crackle*mar+.0010*salt*mar+.0011*ringn*nl+.0010*fine*mar+.0018*(fold-.5)*sal*step(.4,.9,k)+.0007*spot
    h+=(.0026*np.exp(-((lid-1.30)/.13)**2)-.0016*np.exp(-((lid+.2*w-1.60)/.12)**2))*(out>-.03); rough=np.clip(.74+.05*lump+.05*sad+.08*crackle*mar-.24*nl-.10*sal-.30*edge*(1-shut)-.06*st,.2,.95); shade_=np.clip(.96+.10*fine+.07*comb_,.7,1.2)
    return C*shade_[:,None],h,rough,np.zeros(len(p)),np.zeros(len(p))
def horned(p,n):
    # Black horn, polished by grit, scratched along its length; the comb a cream band of close teeth
    x,a,w=bills(p); d,e,t=rim(p); k,_=bell(x,a,w); q=np.stack([p[:,0],p@AD,p@AW],1); fine=cloud(q*V(1,.12,1),.006,81,3); lump=cloud(p,.10,82,3); flat=cloud(p,.02,83,3); C=over(rgb('272120'),rgb('4f4643'),np.clip(.40+.25*lump+.14*fine+.10*flat,0,1)); C=over(C,rgb('7f746d'),step(62,150,a+10*lump)*(.38+.12*fine)*step(.86,.96,k))
    scr=ridge(q*V(1,.16,1)+.004*np.stack([noise(p,.05,84)]*3,1),.012,85); s1=step(.030,.006,scr)*step(.15,.5,cloud(p,.05,86,2)); C=over(C,rgb('a59a92'),s1*.34*step(.86,.96,k)); edge=step(.62,.80,np.abs(t)/2.2)*step(1.05,.9,np.abs(t)/2.2)*step(.86,.96,k)
    arc=t*np.interp(np.abs(t),[0,.8,1.6,2.6],[74,75,66,50])+1.3*noise(p,.045,88); tooth=np.abs(((arc/5.2)%1.)-.5)*2.; top=-27+12*tooth**.8*(1+.45*noise(p,.02,87)); on=step(top-.9,top+.9,e)*step(2.13,2.05,np.abs(t))*step(-12,-7,d)*step(-13.5,-8.5,d+0*e); on=np.maximum(on,step(-2.,1.,d)*step(-17,-15,e)*step(2.13,2.05,np.abs(t))); cutb=step(5.5,2.,behind(a,w)); on=on*(1-cutb)*step(-17,-14.5,d); rib=np.cos(arc/5.2*2*np.pi); cream=over(rgb('86684f'),rgb('f3e6d8'),np.clip(.60+.40*rib+.16*flat-.10*step(-10,-2,e),0,1)); C=over(C,cream,on)
    gum=step(-6.0,-8.5,d)*(1-on)*step(-1,-4,e)*(1-cutb); C=over(C,over(rgb('4a1f1e'),rgb('90524c'),np.clip(.5+.4*lump+.3*flat,0,1)),gum*.9); C=over(C,rgb('4a403c'),cutb*.8);
    h=.0017*rib*on+.00025*fine*(1-on)-.0003*s1*(1-on)+.0010*on*step(top,top+3,e); rough=np.clip(.40+.10*lump+.10*s1-.02*step(62,150,a)+.16*on+.05*gum,.2,.9); return C,h,rough,np.zeros(len(p)),np.zeros(len(p))

def spooned(p,n):
    # The lower jaw: the same horn outside, worn paler at its edge, and dark wet flesh inside with a few long soft ridges
    s,v,W,o=scoop(p); x=np.abs(p[:,0])/K; q=np.stack([p[:,0],p@AD,p@AW],1); fine=cloud(q*V(1,.12,1),.006,81,3); lump=cloud(p,.10,82,3); flat=cloud(p,.02,83,3); C=over(rgb('272120'),rgb('4f4643'),np.clip(.42+.25*lump+.14*fine+.10*flat,0,1)); m=x/np.maximum(W,6.); lip=np.maximum(step(.74,.97,m),step(_L-16,_L-2,s)); C=over(C,rgb('85786f'),lip*(.60+.12*fine)); inn=step(-1.0,1.2,v)*step(.93,.80,m)*step(_L-4,_L-14,s)
    ridge_=.5+.5*np.cos(p[:,0]/K*.62); flesh=over(rgb('4a1f1e'),rgb('90524c'),np.clip(.40+.35*lump+.25*flat+.18*ridge_,0,1)); C=over(C,flesh,inn*.95); return C,.00025*fine*(1-inn)+.0009*ridge_*inn*step(.05,.3,s/_L),np.clip(.42+.10*lump+.06*lip-.06*inn,.2,.9),np.zeros(len(p)),np.zeros(len(p))

# ---- cut up to lay flat ----
def cut(p,n):
    W=belongs(p); right=(p[:,0]>0).astype(int); d,s,_=along(p); hd=pick(W,"head")>.5; nk=pick(W,"n1","n2","n3","n4","n5","n6","pouch")>.5; out=right.copy(); out[nk]=2+right[nk]; out[hd]=4+right[hd]
    leg=np.stack([pick(W,"h*1"),pick(W,"h*2"),pick(W,"h*3"),pick(W,"h*4","h*5")],1); A=leg.sum(1)>.5; k=leg.argmax(1); out[A&(k==0)]=6+right[A&(k==0)]
    for i,(a,b) in ((1,(KNEE,HOCK)),(2,(HOCK,ANK))): w=A&(k==i); g=unit(b-a); f=(p[w]*V(0,1,1)-a*V(0,1,1))@np.cross(g,V(1,0,0)); out[w]=8+i*4+right[w]*2+(n[w][:,2]>0)
    w=A&(k==3); out[w]=20+right[w]*2+(n[w][:,1]>-.62); return out
def cutbill(p,n):
    x,a,w=bills(p); k,d=bell(x,a,w); right=p[:,0]>0; inside=d<-6.; return np.where(inside,4,right)
def cutscoop(p,n): return (scoop(p)[1]>0).astype(int)

# ---- build ----
Part.wide=1.5; body=Part(B,CELL,int(27000/quick),folds,leather,cut,1.); body.prune([],few=200); body.denser={4:1.75,5:1.75,2:1.15,3:1.15,20:.9,21:1.35,22:.9,23:1.35}
bill=Part(C_,.0054,int(7000/quick),None,horned,cutbill,1.5,2); bill.prune([body],few=60); bill.denser={4:.55}; low=Part(J_,.0050,int(3000/quick),None,spooned,cutscoop,1.2,2); low.denser={1:.8}
TALL=.945; N0=int(os.environ.get("SHEET","3072")); LAID=lay([body,bill,low],TALL); sheet=Skin(N0); M=Animal(names); Y=[]
def add(P,N,U,F,w,off,mark,T=None,tint=(1,1,1)): M.add(P,N,U,F,w,off,tint,T=T); Y.append(np.broadcast_to(np.asarray(mark,float),(len(P),)))
for part,(P,N,U,F,_) in zip((body,bill,low),LAID):
    N=part.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(part,P,N,U,F,T)
    if part is body: w=belongs(P); firm=pick(w,"head","h*3","h*4","h*5"); add(P,N,U,F,w,1-step(.35,.65,firm),0.,T,(1,0,1))
    else: w=np.zeros((len(P),len(names))); w[:,names.index("jaw" if part is low else "head")]=1; add(P,N,U,F,w,0.,0.,T,(0,0,1))
say("skin painted")
# ---- the crest: a mane of quills down its back, raised by the shader ----
TY=TALL+.006; QUILL=[(.004+i*.034,TY,.030,.046) for i in range(8)]
for i in range(8):
    def quill(u,v,i=i): p=np.stack([np.cos(u*6.283)*.008+i,v*.14,np.sin(u*6.283)*.008],1); f=cloud(p*V(1,.10,1),.006,310+i,3); return over(over(rgb('4c1b1b'),rgb('7f3433'),step(.0,.40,v+.12*f)),rgb('a85d58'),step(.55,1.,v+.1*f)*.7),.0004*f,.60+.1*f
    sheet.tile(*[int(a*N0) for a in QUILL[i]],.05,.14,quill)
r=np.random.default_rng(9); count=0; ribs=[]
xs=np.concatenate([np.linspace(786,1146,96),np.linspace(794,1132,62),np.linspace(794,1132,62),np.linspace(806,1100,34),np.linspace(806,1100,34)]); row=np.concatenate([np.zeros(96),np.full(62,1.),np.full(62,-1.),np.full(34,2.),np.full(34,-2.)])
for x0,m in zip(xs,row):
    x0=x0+r.normal(0,1.6); z=(x0-1010)*K; long=np.interp(x0,[782,800,830,870,910,960,1010,1060,1100,1130,1150],[13,23,31,37,43,46,42,33,25,18,10])*K*r.uniform(.70,1.16)*(1-.12*abs(m)); X=m*.017+r.normal(0,.004); t,_,mid,half,nu,_=[float(q) for q in section(z)]; yy=mid+(t-mid)*max(0,1-(abs(X)/half)**nu)**(1/nu)
    e=.02; t2=float(section(z+e)[0])-float(section(z-e)[0]); g=unit(V(0,t2,2*e)); up=unit(V(X*3.2+r.normal(0,.10),g[2],-g[1])); back=np.interp(x0,[790,860,960,1060,1140],[.55,.62,.85,1.25,1.7])+r.normal(0,.20); d=unit(up+g*back); a=V(X,yy-.010,z); c=a+d*long; b=a+unit(up*1.25+g*back*.72)*long*.52; w=np.zeros(len(names)); s0=step(Q(925,0)[2]-.075,Q(925,0)[2]+.075,z); s1=step(Q(790,0)[2]+.055,Q(790,0)[2]-.055,z); w[names.index("body")]=s0; w[names.index("chest")]=(1-s0)*(1-s1); w[names.index("n1")]=s1
    n0=len(M.b); M.horn(w,a,b,c,.0102*r.uniform(.8,1.2),QUILL[count%8],2,sides=5,rings=4,tint=(0,1,1),blunt=.10); P=M.b[-1]['P']; tt=np.clip(((P-a)@d)/long,0,1); Y.append(tt**1.25*long); count+=1
say("quills",count)
sheet.save("saltbill"); flags=np.concatenate(Y); M.finish("saltbill",bones,rays=int(40/quick),near=.12,reach=.70,flags=lambda P,N,off:flags)
c,e,g=EYE; print("EYE",[round(float(x),4) for x in c],e,[round(float(x),3) for x in g]); print("BONES",[(b[0],[round(float(c),3) for c in b[2]]) for b in bones])
