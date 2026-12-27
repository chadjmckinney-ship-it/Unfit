import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# The Grimmaw, from the concept of 2026-12-27: a heavy stalker in cracked dark leather, a mantle of
# overlapping scales, a spine of bone with curved spikes all the way down to a clubbed tail, and a
# split bone mask over four pale eyes.
# Run: blender -b --python art/grimmaw.py -- <folder>, then art/bake_painted.gd
HIDE,BONE,MAW='3d3842','a8967c','6b2a30'
F1,F2,F3=(.34,1.0,-.38),(.475,.61,-.15),(.44,.20,-.45); H1,H2,H3=(.21,.93,.58),(.30,.60,.40),(.315,.37,.82)
bones=[["body",-1,[0,.95,.2]],["chest",0,[0,1.0,-.25]],["neck",1,[0,1.08,-.58]],["head",2,[0,1.10,-.86]],["jawl",3,[-.13,.99,-.93]],["jawr",3,[.13,.99,-.93]],
 ["tail1",0,[0,1.02,.72]],["tail2",6,[0,.84,1.08]],["tail3",7,[0,.62,1.44]]]
for s,m in (("l",-1),("r",1)):
    f=lambda q:[m*q[0],q[1],q[2]]; n=len(bones)
    bones+=[["f%s1"%s,1,f(F1)],["f%s2"%s,n,f(F2)],["f%s3"%s,n+1,f(F3)],["h%s1"%s,0,f(H1)],["h%s2"%s,n+3,f(H2)],["h%s3"%s,n+4,f(H3)]]
names=[b[0] for b in bones]
EYES=((.196,1.062,-1.128,.034),(.143,.992,-1.232,.026))

# ---- under the hide ----
B=Body()
B.ball("chest",(0,.99,-.30),(.35,.40,.44),HIDE,.09)
B.ball("chest",(0,1.19,-.18),(.23,.24,.52),HIDE,.12)
B.cone("chest",(0,1.02,-.16),(0,1.01,.12),.36,.32,HIDE,.10)
B.cone("body",(0,1.01,.06),(0,1.0,.48),.325,.25,HIDE,.10)
B.cone("chest",(0,.80,-.34),(0,.81,.02),.23,.215,HIDE,.10)
B.cone("body",(0,.81,0),(0,.89,.40),.215,.16,HIDE,.10)
B.ball("body",(0,1.01,.60),(.24,.25,.29),HIDE,.10)
B.ball("chest",(.14,.75,-.46),(.16,.18,.17),HIDE,.07,True)
lobe(B,"chest",(.27,1.20,-.02),(.23,.80,-.05),.13,.7,HIDE,.07,pair=True)
lobe(B,"body",(.24,1.12,.22),(.17,.84,.20),.12,.7,HIDE,.07,pair=True)
for i in range(6):          # ribs, just showing
    z=-.08+i*.078; lobe(B,"chest" if z<.05 else "body",(.300-.018*i,1.08,z+.03),(.235-.016*i,.78,z-.05),.026,.8,HIDE,.035,pair=True)
# Neck: thick, with cords running into the shoulder and slack folds under the throat
B.cone("chest",(0,1.10,-.42),(0,1.11,-.62),.30,.255,HIDE,.10)
B.cone("neck",(0,1.11,-.58),(0,1.09,-.92),.262,.20,HIDE,.08)
B.cone("neck",(0,.90,-.52),(0,.94,-.86),.20,.135,HIDE,.08)
lobe(B,"neck",(.20,1.16,-.40),(.13,1.08,-.92),.085,.8,HIDE,.05,pair=True)
lobe(B,"neck",(.12,.86,-.46),(.10,.95,-.90),.06,.9,HIDE,.05,pair=True)
# Head: what shows below the mask
B.ball("head",(0,1.10,-1.0),(.19,.17,.19),HIDE,.06)
B.cone("head",(0,1.04,-1.08),(0,.895,-1.225),.150,.068,HIDE,.05)
lobe(B,"head",(.15,1.11,-.92),(.115,.93,-1.05),.085,.8,HIDE,.04,pair=True)
lobe(B,"head",(.155,1.02,-1.0),(.085,.865,-1.27),.050,.9,HIDE,.035,pair=True)
for x,y,z,r in EYES: B.ball("head",(x-.028,y,z+.012),(r*1.75,r*1.7,r*1.7),HIDE,.03,True)
for x,y,z,r in EYES:
    B.ball("head",(x+.022,y+.004,z-.014),(r*1.02,r*.98,r*1.02),'141116',.012,True,cut=True)
B.cone("head",(0,.86,-1.02),(0,.77,-1.26),.082,.050,MAW,.02,cut=True)
# Forelimbs: a round heavy shoulder, a long triceps, forearm like a post, folds at the wrist
B.ball("f*1",(.350,1.00,-.36),(.172,.215,.20),HIDE,.045,True)
B.cone("f*1",(.355,.93,-.36),(.455,.64,-.19),.155,.135,HIDE,.04,True)
lobe(B,"f*1",(.40,.98,-.22),(.475,.60,-.10),.110,.85,HIDE,.026,pair=True)
lobe(B,"f*1",(.40,.86,-.46),(.47,.56,-.26),.100,.85,HIDE,.026,pair=True)
B.cone("f*2",(.472,.62,-.165),(.442,.26,-.42),.134,.108,HIDE,.04,True)
lobe(B,"f*2",(.50,.68,-.20),(.465,.32,-.42),.108,.8,HIDE,.026,pair=True)
lobe(B,"f*2",(.43,.62,-.13),(.42,.27,-.36),.092,.8,HIDE,.026,pair=True)
B.cone("f*3",(.442,.24,-.43),(.435,.11,-.52),.112,.112,HIDE,.045,True)
# Hindlimbs: a slab of thigh, calf, a heel that sticks out, and a thick shank
B.ball("h*1",(.230,.94,.56),(.165,.25,.225),HIDE,.055,True)
lobe(B,"h*1",(.25,1.10,.64),(.32,.58,.40),.148,.80,HIDE,.036,pair=True)
lobe(B,"h*1",(.24,1.04,.44),(.30,.60,.33),.100,.8,HIDE,.028,pair=True)
lobe(B,"h*1",(.25,1.0,.76),(.30,.58,.60),.106,.8,HIDE,.032,pair=True)
B.cone("h*2",(.305,.61,.41),(.315,.40,.79),.128,.086,HIDE,.04,True)
lobe(B,"h*2",(.32,.66,.46),(.32,.42,.74),.098,.85,HIDE,.03,pair=True)
B.ball("h*2",(.315,.385,.825),(.078,.086,.078),HIDE,.03,True)
B.cone("h*3",(.315,.36,.80),(.322,.12,.715),.098,.106,HIDE,.045,True)
# Paws
TOES={"f":[(-.125,-.130,.060),(-.005,-.18,.064),(.115,-.130,.060),(-.175,-.01,.046)],"h":[(-.105,-.120,.056),(.0,-.16,.060),(.105,-.120,.056)]}
FEET=(("f",.435,-.565),("h",.325,.665))
for leg,x,z in FEET:
    b=leg+"*3"; B.ball(b,(x,.078,z+.02),(.142,.095,.140),HIDE,.04,True)
    for dx,dz,r in TOES[leg]:
        B.cone(b,(x+dx*.45,.085,z+dz*.35),(x+dx,.062,z+dz),r*1.05,r*.98,HIDE,.022,True); B.ball(b,(x+dx*1.05,.070,z+dz*1.06),(r*1.0,r*.98,r*1.0),HIDE,.014,True)
# Tail
B.cone("body",(0,1.03,.62),(0,.98,.80),.215,.180,HIDE,.09)
B.cone("tail1",(0,1.00,.74),(0,.84,1.08),.185,.135,HIDE,.06)
B.cone("tail2",(0,.84,1.08),(0,.62,1.44),.135,.088,HIDE,.04)
B.cone("tail3",(0,.62,1.44),(0,.46,1.76),.088,.045,HIDE,.03)
for leg,x,z in FEET: B.shapes.append(Made("chest",lambda p:p[...,1]-.004,(-.8,-.25,-.95),(.8,.03,.95),HIDE,.006,True)); break

SOFT=lambda p:np.abs(p[:,0])
def folds(p):
    # Big creases: rings round the wrists and heels, slack skin down the neck, lids round the eyes
    x,y,z=SOFT(p),p[:,1],p[:,2]; w=noise(p,.11,3)
    leg=step(.42,.33,y)*step(.10,.15,y)*step(.18,.25,x); h=.0062*leg*(np.abs(np.sin(y*52+3.2*w+2.2*z))-.55)
    bend=np.exp(-((y-.62)**2+(z+.04)**2)/.011)*step(.3,.4,x); h+=.005*bend*np.sin(y*78+4*w)
    knee=np.exp(-((y-.50)**2+(z-.50)**2)/.010)*step(.16,.24,x); h+=.005*knee*np.sin(y*74+3*w)
    neck=step(-.50,-.60,z)*step(-.98,-.88,z)*step(1.30,1.16,y); h+=.0075*neck*(np.abs(np.sin(z*34+2.6*w+y*5))-.5)
    belly=step(.82,.70,y)*step(-.5,-.4,z)*step(.55,.4,z)*step(.27,.2,x); h+=.004*belly*np.sin(z*46+3*w+x*9)
    for ex,ey,ez,r in EYES: d=np.sqrt((x-ex)**2+(y-ey)**2+(z-ez)**2); h+=.0042*np.cos((d-r*1.15)*250)*step(r*2.9,r*1.7,d)*step(r*.9,r*1.1,d)
    return h+.004*cloud(p,.09,9,2)
# Splits each side of the trunk and the outside and inside of each leg into their own piece of skin
LINES={"f":[V(*F1)+V(0,.2,0),V(*F1),V(*F2),V(*F3),V(.435,-.05,-.52)],"h":[V(*H1)+V(0,.25,0),V(*H1),V(*H2),V(*H3),V(.325,-.05,.70)]}
def hide_cut(p,n):
    who=weights(B,p,names,.02).argmax(1); out=np.where(p[:,0]>0,1,0); head=np.isin(who,[3]); out[head]+=2
    for k,leg in enumerate("fh"):
        for m,s in ((1,"r"),(-1,"l")):
            ids=[names.index(leg+s+str(j)) for j in (1,2,3)]; w=np.isin(who,ids); q=p[w]*V(m,1,1); L=LINES[leg]; y=q[:,1]; ax=np.interp(y,[a[1] for a in L[::-1]],[a[0] for a in L[::-1]]); sole=(n[w][:,1]<-.8)&(y<.03); inner=(q[:,0]-ax)<0; out[w]=4+k*6+(3 if m>0 else 0)+np.where(sole,2,inner)
    return out

# ---- colour of the hide ----
TRUNK=Body(); TRUNK.shapes=[q for q in B.shapes if q.bone in ('body','chest','neck','tail1')]
def settle(pts,k=14,on=None):
    # Runs a line through the points and drops it onto the hide from outside
    pts=np.array(pts,float); t=np.linspace(0,len(pts)-1,k); i=np.minimum(t.astype(int),len(pts)-2); u=(t-i)[:,None]; w=u*u*(3-2*u)*.5+u*.5; q=pts[i]*(1-w)+pts[i+1]*w; x=np.linspace(.75,.02,600); out=[]
    for a in q: d=(TRUNK if a[0]==0 else B).dist(np.stack([x,x*0+a[1],x*0+a[2]],-1)); out.append(V(x[np.argmax(d<.004)] if (d<.004).any() else a[0],a[1],a[2]))
    return np.array(out)
def strokes(p,lines):
    # Bands of colour along given lines, tapering to the ends, ragged at the edges
    out=np.zeros(len(p)); rag=cloud(p,.03,21,3)*.30+cloud(p,.009,22,2)*.16
    for pts,w in lines:
        near=np.flatnonzero(((p>pts.min(0)-w*2.5)&(p<pts.max(0)+w*2.5)).all(1)); q=p[near]; best=np.full(len(q),9.); total=len(pts)-1
        if not len(q): continue
        for i,(a,b) in enumerate(zip(pts,pts[1:])):
            ba=b-a; t=np.clip(((q-a)@ba)/(ba@ba+1e-9),0,1); s=(i+t)/total; d=np.linalg.norm(q-a-t[:,None]*ba,axis=1)/(w*(np.sin(np.pi*np.clip(s*.9+.05,0,1))**.5+.08)); best=np.minimum(best,d)
        out[near]=np.maximum(out[near],step(1.12,.72,best+rag[near]))
    return out
MARKS=[]
for i in range(8):           # down the ribs
    z=-.17+i*.073; t=[1.0,.98,1.0,1.02,1.03,1.05,1.04,1.02][i]; b=[.70,.66,.64,.66,.68,.72,.76,.82][i]; MARKS.append(([(0,t+.06,z+.06),(0,(t+b)/2+.04,z+.012),(0,b-.06,z-.075)],.013 if i%2 else .0175))
for i in range(5): z=-.62+i*.075; MARKS.append(([(0,.93-.02*i,z+.03),(0,.80-.015*i,z-.01),(0,.67-.006*i,z-.035)],.0125))   # throat and breast
for pts,w in (([(.50,1.02,-.46),(.545,.90,-.42),(.50,.76,-.40)],.018),([(.52,.86,-.36),(.56,.76,-.30),(.53,.66,-.27)],.013),([(.42,1.14,-.48),(.50,1.06,-.50)],.012),
    ([(.40,1.00,.70),(.44,.92,.56),(.40,.88,.46)],.019),([(.42,.92,.66),(.44,.82,.60),(.42,.72,.50)],.017),([(.41,.86,.46),(.43,.78,.45),(.41,.70,.42)],.012),([(.40,1.06,.56),(.42,1.0,.46)],.013),
    ([(.42,.56,.62),(.41,.48,.72)],.011),([(.245,1.0,-.70),(.23,.92,-.68)],.011),([(.55,.52,-.30),(.55,.42,-.36)],.011)): MARKS.append((pts,w))
MARKS=[(settle(a),b) for a,b in MARKS]
def rgb(h): return col(h)
def hide(p,n):
    x,y,z=SOFT(p),p[:,1],p[:,2]; q=np.stack([p[:,0]+noise(p,.05,1)*.007,y+noise(p,.05,2)*.007,z+noise(p,.05,4)*.007],1)
    # Creases run round the legs and the neck, and every way elsewhere
    leg=step(.72,.5,y)*step(.16,.26,x); neck=step(-.5,-.62,z); s1=V(1,1,1)
    def ways(f):
        out=np.zeros(len(p))
        for k,v,i in ((np.maximum(1-leg-neck,0),V(1,1.1,1),0),(leg*(1-neck),V(.62,1.9,.62),1),(neck,V(.7,.7,2.0),2)): w=np.flatnonzero(k>.004); out[w]+=k[w]*f(q[w]*v,i,w)
        return out
    wild=q+.012*np.stack([noise(p,.03,21),noise(p,.03,22),noise(p,.03,23)],1); lump=cloud(p,.03,30,3); grit=noise(p,.0035,7); some=step(-.15,.75,cloud(p,.11,32,3))
    big=step(.0,.17,ways(lambda a,i,w:ridge(a,.062,1+i))); mid=step(.0,.24,ways(lambda a,i,w:ridge(a,.027,11+i))); big=1-(1-big)*some
    pebble=ways(lambda a,i,w:1-np.exp(-(cells(a+(wild-q)[w],.0165,2+i)[1]/.24)**1.3)); fine=ways(lambda a,i,w:step(0,.34,ridge(a,.0095,31+i)))
    h=.0028*big+.0021*mid+.0019*pebble+.0009*fine+.0011*lump+.00015*grit
    # Colour: near black in the creases, bruise grey between, chalkier where it rubs
    deep=(1-big)*.45+(1-mid)*.40+(1-pebble)*.40+(1-fine)*.12; patch=cloud(p,.17,40,4); warm=cloud(p,.24,44,3)
    C=over(rgb('25242e'),rgb('474552'),np.clip(.46+.5*patch+.28*lump,0,1)); C=over(C,rgb('322d33'),np.clip(.30*warm+.05,0,.4))
    under=step(.88,.62,y)*step(.30,.12,x)*step(.6,.4,z); C=over(C,rgb('3b2f32'),under*.5)
    C=over(C,rgb('201e27'),np.clip(step(1.0,1.25,y)*.45+leg*.12,0,1))
    mark=strokes(np.stack([x+.012*noise(p,.12,50),y+.012*noise(p,.12,51),z+.012*noise(p,.12,52)],1),MARKS); C=over(C,over(rgb('5c2f29'),rgb('7e4c41'),np.clip(.5+.6*lump,0,1)),mark*(.95-.25*np.clip(deep,0,1)))
    C=over(C,rgb('130f14'),np.clip(deep*.88,0,.90)); scuff=np.clip(big*mid*pebble*(.5+.7*cloud(p,.05,60,3))-.18,0,1); C=over(C,rgb('7c7880'),scuff*.45*(1-.6*mark))
    # Old scratches
    nick=cells(p*V(1,.25,1)+.7*p[:,[1,2,0]]*V(.12,.12,.12),.05,70); cut=step(.055,.02,nick[1])*step(.70,.80,nick[2])*step(.1,.4,cloud(p,.12,71,2)); C=over(C,rgb('8a7a74'),cut*.40); h-=cut*.0007
    # Wet flesh in the mouth, black lids
    gum=((x<.115)&(z<-.98)&(y<.985-.62*(-z-.93)+.055)&(n[:,1]<-.25)).astype(float); C=over(C,over(rgb('2c1216'),rgb('54282c'),np.clip(.5+lump,0,1)),gum*.9)
    lid=np.zeros(len(p))
    for ex,ey,ez,r in EYES: d=np.sqrt((x-ex)**2+(y-ey)**2+(z-ez)**2); lid=np.maximum(lid,step(r*1.6,r*.8,d))
    C=over(C,rgb('0c0a0d'),lid*.85); mud=step(.13,.01,y); C=over(C,rgb('2c241e'),mud*.5)
    rough=np.clip(.70+.20*deep-.16*scuff-.10*mid*pebble-gum*.32-lid*.25+.06*patch,.25,.97); return C,h,rough,np.zeros(len(p))

# ---- the mask, and the rest of the bone ----
S=Body()
# Seen from the side the mask follows this line from the tip of the beak back over the crown
LINE=np.array([(-1.292,.640),(-1.338,.700),(-1.372,.785),(-1.386,.880),(-1.366,.985),(-1.318,1.095),(-1.240,1.215),(-1.130,1.325),(-1.0,1.405),(-.90,1.45)])
seg=np.linalg.norm(np.diff(LINE,axis=0),axis=1); RUN=np.concatenate([[0],np.cumsum(seg)])
HALF=np.interp
def shell(p):
    # Two flat halves meeting in a ridge, wide at the brow, drawn down to a hooked beak
    x=np.abs(p[...,0]); q=np.stack([p[...,2],p[...,1]],-1); best=np.full(x.shape,9.); run=np.zeros(x.shape); high=np.zeros(x.shape)
    for i,(a,b) in enumerate(zip(LINE,LINE[1:])):
        ba=b-a; t=((q-a)@ba)/(ba@ba); t=np.clip(t,0,1); e=q-a-t[...,None]*ba; d=np.linalg.norm(e,axis=-1); near=d<best; o=np.array([-ba[1],ba[0]])/seg[i]; best=np.where(near,d,best); run=np.where(near,RUN[i]+t*seg[i],run); high=np.where(near,np.sign(e@-o if False else e@o)*d,high)
    u=run/RUN[-1]; wide=HALF(u,[0,.08,.2,.34,.46,.58,.70,.82,.93,1.],[.006,.026,.060,.100,.132,.182,.262,.240,.180,.07]); deep=HALF(u,[0,.1,.25,.4,.55,.7,.85,1.],[.012,.055,.098,.112,.132,.165,.150,.07]); thick=HALF(u,[0,.1,.3,1.],[.020,.040,.036,.040])
    v=x/wide; roof=-deep*(.55*v+.45*v**2.4); return np.maximum(np.maximum(high-roof,roof-thick-high)*.72,(x-wide)*.8)
S.shapes.append(Made("head",shell,(-.32,.60,-1.43),(.32,1.50,-.86),BONE,.02))
horn(S,"head",(0,1.335,-1.06),(0,1.485,-.92),(0,1.585,-.68),.066,.011,BONE,.07)                       # crest
S.ball("head",(0,1.425,-.935),(.075,.055,.085),BONE,.06)
horn(S,"head",(.150,1.27,-1.02),(.30,1.33,-.90),(.355,1.52,-.72),.074,.010,BONE,.045,True)              # crown horns
horn(S,"head",(.212,1.135,-1.045),(.345,1.085,-.93),(.375,1.235,-.76),.047,.008,BONE,.035,True)         # cheek horns
RIM=[]
for u in np.linspace(.36,.86,16):
    a=u*RUN[-1]; i=min(np.searchsorted(RUN,a,'right')-1,len(LINE)-2); ba=LINE[i+1]-LINE[i]; q=LINE[i]+ba*(a-RUN[i])/seg[i]; o=np.array([-ba[1],ba[0]])/seg[i]; q=q-o*(HALF(u,[0,.1,.25,.4,.55,.7,.85,1.],[.012,.055,.098,.112,.132,.165,.150,.07])+.004); RIM.append((HALF(u,[0,.08,.2,.34,.46,.58,.70,.82,.93,1.],[.006,.026,.060,.100,.132,.182,.262,.240,.180,.07])-.012,q[1],q[0],np.interp(u,[.36,.55,.75,.86],[.008,.018,.025,.020])))
for a,b in zip(RIM,RIM[1:]): S.cone("head",a[:3],b[:3],a[3],b[3],BONE,.024,True)          # brow over the eyes
S.ball("head",(.062,.925,-1.356),(.013,.031,.044),'1a1512',.012,True,cut=True)                          # nostrils
def seam(p):
    z=p[...,1]*1.0-p[...,2]*.6; return np.abs(p[...,0]-.0045*np.sin(z*95)-.003*np.sin(z*41+1.))-.0042
S.shapes.append(Made("head",lambda p:np.maximum(np.maximum(seam(p),-(shell(p)+.013)),np.maximum(p[...,2]+.985,.800-p[...,1])),(-.03,.70,-1.45),(.03,1.52,-.90),'1a1512',.004,True))
def worn(p):
    return .0022*cloud(p,.075,80,3)-.0030*step(.34,.16,cells(p,.036,81)[0])*step(.62,.70,cells(p,.036,81)[2])
def bony(p,n,dark=None):
    # Old bone: pores, fine cracks, stain gathered in the low places
    x,y,z=SOFT(p),p[:,1],p[:,2]; lump=cloud(p,.05,82,4); a=cells(p+.006*np.stack([noise(p,.02,84),noise(p,.02,85),noise(p,.02,86)],1),.060,83); crack=step(.050,.008,a[1])*step(-.25,.35,cloud(p,.09,87,2)); b=cells(p,.013,88); pore=step(.30,.12,b[0])*step(.52,.60,b[2]); c=cells(p,.030,89); pit=step(.27,.13,c[0])*step(.74,.80,c[2])
    grain=cloud(p*V(3.2,1,1),.016,90,3); h=.0010*lump+.0005*grain-.0015*crack-.0017*pore-.0036*pit; stain=np.clip(cloud(p,.11,91,4)*.9-.05,0,1)
    C=over(rgb('796e60'),rgb('9f937f'),np.clip(.5+.55*lump+.25*grain,0,1)); C=over(C,rgb('5f4f3f'),stain*.55); C=over(C,rgb('8f8d7c'),np.clip(cloud(p,.08,92,3)-.2,0,1)*.45); C=over(C,rgb('2a2019'),np.clip(crack*.62+pore*.60+pit*.8,0,.92))
    return C,h,np.clip(.66+.16*stain-.08*lump+.2*crack,.4,.95),stain
def mask(p,n):
    C,h,rough,_=bony(p,n); x,y,z=SOFT(p),p[:,1],p[:,2]
    # Rings round the horns, dark at the root
    for a,b,c in (((.150,1.27,-1.02),(.30,1.33,-.90),(.355,1.52,-.72)),((.212,1.135,-1.045),(.345,1.085,-.93),(.375,1.235,-.76)),((0,1.36,-1.04),(0,1.50,-.90),(0,1.575,-.70))):
        a,b,c=V(*a),V(*b),V(*c); t=np.linspace(0,1,25)[:,None]; Q=a*(1-t)**2+b*2*t*(1-t)+c*t*t; q=np.stack([x,y,z],1); d=np.linalg.norm(q[:,None]-Q[None],axis=2); k=d.argmin(1); s=k/24.; j=np.clip(k,1,23); D=unit(Q[j+1]-Q[j-1]); s=s+np.einsum('ij,ij->i',q-Q[k],D)/np.linalg.norm(c-a); on=step(.10,.24,s)*step(.115,.09,d.min(1)); ring=np.sin(s*62+2.5*noise(p,.03,95)); h=h+on*step(.9,.5,s)*.0017*ring; C=over(C,rgb('4a3b2d'),on*np.clip(.50*step(.75,.15,s)+.16*(ring<-.3),0,1)); C=over(C,rgb('b8aa8f'),step(.72,1.,s)*step(.09,.06,d.min(1))*.5)
    g=np.abs(seam(np.stack([p[:,0],y,z],1))+.0042); C=over(C,rgb('0d0a08'),step(.0085,.0035,g)*step(-.80,-.90,z)*step(.75,.79,y)); st=step(.02,.005,np.abs(p[:,0]))*step(.55,.85,np.sin((y-z*.6)*150)); C=over(C,rgb('3a2c21'),st*.6*(z<-.9)); h=h-st*.0012*(z<-.9)
    hole=np.linalg.norm((np.stack([x,y,z],1)-V(.062,.925,-1.356))/V(.013,.031,.044),axis=1); C=over(C,rgb('0b0807'),step(1.35,.8,hole)); C=over(C,rgb('5d4a39'),step(.80,.66,y)*.35); return C,h,rough,np.zeros(len(p))

CURVES=[np.array([V(*a)*(1-t)**2+V(*b)*2*t*(1-t)+V(*c)*t*t for t in np.linspace(.22,1,14)]) for a,b,c in (((.150,1.27,-1.02),(.30,1.33,-.90),(.355,1.52,-.72)),((.212,1.135,-1.045),(.345,1.085,-.93),(.375,1.235,-.76)),((0,1.36,-1.04),(0,1.50,-.90),(0,1.575,-.70)))]
def mask_cut(p,n):
    q=p*V(1,1,1); q[:,0]=np.abs(q[:,0]); right=(p[:,0]>0).astype(int); out=right+0
    inner=n[:,2]*-.75+n[:,1]*.6+np.abs(n[:,0])*.35<-.15; out[inner]=2+right[inner]
    for k,(Q,far) in enumerate(zip(CURVES,(.085,.058,.095))):
        d=np.linalg.norm(q[:,None]-Q[None],axis=2); j=d.argmin(1); on=(d.min(1)<far)&(j>0); up=((q-Q[j])[:,1]>0) if k<2 else p[:,0]>0; out[on]=(4+k*4+2*(right if k<2 else 0*right)+up)[on]
    return out
# Jaws: two halves that swing apart
J=[]
for m,s in ((-1,"l"),(1,"r")):
    j=Body(); at="jaw"+s
    j.cone(at,(m*.120,.955,-.94),(m*.040,.775,-1.225),.066,.046,HIDE,.04); lobe(j,at,(m*.135,.99,-.92),(m*.085,.84,-1.12),.062,.8,HIDE,.04); j.ball(at,(m*.036,.765,-1.225),(.038,.040,.042),HIDE,.025)
    j.cone(at,(m*.060,.950,-1.0),(m*.022,.835,-1.225),.040,.024,MAW,.018,cut=True); j.shapes.append(Made(at,(lambda m:lambda p:.004-p[...,0]*m)(m),(-.12 if m>0 else -.02,.66,-1.32),(.02 if m>0 else .12,1.1,-.84),HIDE,.004,True)); J.append(j)
def jaw(p,n):
    C,h,rough,g=hide(p,n); x=SOFT(p); gum=(step(.0,.3,n[:,1])*step(-1.225,-1.18,p[:,2])+step(.5,.8,-n[:,0]*np.sign(p[:,0])))*step(-.93,-.98,p[:,2]); gum=np.clip(gum,0,1); C=over(C,over(rgb('341519'),rgb('63323a'),np.clip(.5+cloud(p,.02,33,2),0,1)),gum*.85); return C,h,np.clip(rough-gum*.25,.3,1),g

# Backbone: knuckles of bone standing proud of the hide, each with a wing either side
R=Body(); back=[]; z=-.70
def bulk(z): return np.interp(z,[-.72,-.45,-.15,.15,.55,1.0,1.44],[.040,.058,.074,.070,.056,.044,.032])
def bone_cut(p,n):
    right=(p[:,0]>0).astype(int); D=unit(V(0,-.175,.36)); q=p-V(0,.62,1.44); t=q@D; rim=q-t[:,None]*D; a=np.arctan2(rim@np.cross(D,V(1,0,0)),rim[:,0]); spur=np.abs(p[:,0])>.42; return np.where(spur,2+2*right+(n[:,2]>0),np.where(p[:,2]>1.42,6+np.floor((a+np.pi)/(2*np.pi)*5).astype(int)%5,right))
while z<1.44:
    s=bulk(z); y=B.top(z); at="neck" if z<-.55 else "chest" if z<.03 else "body" if z<.70 else "tail1" if z<1.06 else "tail2" if z<1.42 else "tail3"; back.append((at,y,z,s))
    R.ball(at,(0,y+s*.40,z),(s*.80,s*.86,s*.86),BONE,.018); lobe(R,at,(s*.2,y+s*.55,z-s*.25),(s*1.75,y-s*.18,z+s*.80),s*.56,.66,BONE,.016,face=(.5,1,0),pair=True); R.ball(at,(s*1.60,y-s*.12,z+s*.72),(s*.34,s*.36,s*.44),BONE,.014,True); z+=s*1.86
CLUB=[]
for i in range(6):
    t=i/5; c=V(0,.62,1.44)*(1-t)+V(0,.445,1.80)*t; r=.112-.052*t; CLUB.append((c,r)); D=unit(V(0,-.175,.36))
    for k in range(7): a=2*np.pi*(k+.5*(i%2))/7+.2; o=V(np.cos(a),0,0)+np.sin(a)*np.cross(D,V(1,0,0)); lobe(R,"tail3",c+o*r*.35-D*.02,c+o*r*1.06+D*.052,r*.40,.7,BONE,.016,face=o)
R.cone("tail3",(0,.60,1.46),(0,.44,1.82),.085,.040,BONE,.02)
SPUR=V(.545,.665,-.075)
lobe(R,"f*2",(.500,.50,-.18),SPUR+V(.0,.03,.01),.066,.85,BONE,.02,pair=True); lobe(R,"f*2",(.515,.45,-.15),(.540,.565,-.045),.052,.85,BONE,.018,pair=True)
FLANK=((.175,-.40,.17,.026),(.215,-.18,.22,.031),(.205,.06,.16,.026),(.325,-.27,.13,.024))     # spikes standing in the mantle
def height(x,z): y=np.linspace(1.6,.5,1101); d=B.dist(np.stack([y*0+x,y,y*0+z],-1)); return y[np.argmax(d<0)]
for x,z,l,r in FLANK: R.ball("chest",(x,height(x,z)+.012,z),(r*1.35,r*.9,r*1.4),BONE,.02,True)
def knuckle(p,n):
    C,h,rough,stain=bony(p,n); low=np.clip(.5-.8*n[:,1],0,1); return over(C,rgb('4f4133'),low*.55),h,rough,np.zeros(len(p))

if "--look" in sys.argv: B.shapes=B.shapes      # (hook for quick looks)
# ---- build ----
N0=int(os.environ.get("SHEET","2048")); TALL=.75
hidep=Part(B,.0078,28000,folds,hide,hide_cut,1.); maskp=Part(S,.0052,12000,worn,mask,mask_cut,1.4); jawp=[Part(j,.0052,1500,None,jaw,lambda p,n:(n[:,0]*np.sign(p[:,0])<-.1).astype(int),1.2) for j in J]; bonep=Part(R,.0062,15000,lambda p:.0035*cloud(p,.045,96,3)-.004*step(.16,.03,cells(p,.055,97)[1]),knuckle,bone_cut,1.,1)
bonep.prune([hidep]); hidep.prune([maskp,bonep],.022); maskp.prune([hidep],.016)
parts=[hidep,maskp]+jawp+[bonep]; flat=lay(parts,TALL); sheet=Sheet(N0); M=Animal(names); off=[1,0,0,0,2]
for q,(P,N,U,F,_),o in zip(parts,flat,off):
    N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T); w=weights(q.body,P,names,.045 if q is hidep else .012); mine=o
    if q is hidep: head=w[:,[3,names.index("fl3"),names.index("fr3"),names.index("hl3"),names.index("hr3")]].sum(1)/w.sum(1); mine=1-step(.35,.65,head)
    if q is bonep: mine=np.where(w.argmax(1)==names.index("tail3"),0,2)
    M.add(P,N,U,F,w,mine,T=T)
say("skin painted")
# Strips for scales (top row) and horn (bottom row), shared by all of them
WS,HS=N0//10,N0//8; SCALE=[(i/10+.004,TALL+.004,.092,.117) for i in range(10)]; HORN=[(i/8+.004,TALL+.129,.117,.117) for i in range(8)]
for i in range(10):
    def scale(u,v,i=i):
        p=np.stack([u*.12+i,v*.2,u*0+i*3.1],1); e=np.abs(u-.5)*2; wide=np.minimum(1,.62+1.15*v)*np.clip(1-np.clip((v-.36)/.64,0,1)**1.9,0,1)**.72; rim=np.clip(e/np.maximum(wide,.05),0,1.2); rag=cloud(p,.014,110+i,3); edge=np.clip(step(.80,1.0,rim+rag*.12)+step(.90,1.0,v+rag*.05),0,1); rib=np.abs(np.sin((u-.5)*(24-10*v)+2.2*cloud(p*V(1,.4,1),.05,120+i,2)))**.7; a=cells(p*V(1,.55,1),.030,130+i); crack=step(.07,.015,a[1])*step(-.1,.4,cloud(p,.05,140+i,2)); pit=step(.3,.12,cells(p,.008,150+i)[0])
        h=.0019*rib+.0012*rag-.0022*crack-.0007*pit+.0016*edge+.0045*(1-e**2); C=over(rgb('1b191f'),rgb('3b383f'),np.clip(.40+.5*rib*.6+.45*rag,0,1)); C=over(C,rgb('3a322d'),np.clip(cloud(p,.07,160+i,3)*.8,0,1)*.45); C=over(C,over(rgb('5f5343'),rgb('8f7f66'),np.clip(.5+rag,0,1)),edge*.78); C=over(C,rgb('120e10'),np.clip(crack*.8+pit*.25+step(.42,.02,v)*.85,0,.92)); return C,h,np.clip(.66-.12*rib+.15*crack,.35,.9)
    sheet.tile(int(SCALE[i][0]*N0),int(SCALE[i][1]*N0),int(SCALE[i][2]*N0),int(SCALE[i][3]*N0),.12,.2,scale)
for i in range(8):
    def spike(u,v,i=i):
        g=u*2*np.pi; p=np.stack([np.cos(g)*.03+i*2.,v*.28,np.sin(g)*.03],1); fibre=cloud(p*V(1,.09,1),.006,170+i,3); lump=cloud(p,.03,180+i,3); ring=np.sin(v*46+2.6*cloud(p,.05,190+i,2)); near=step(.62,.12,v); a=cells(p*V(1,.35,1),.022,200+i); crack=step(.06,.012,a[1])*step(.0,.5,cloud(p,.04,210+i,2))
        h=.0007*fibre+.0013*near*ring+.0008*lump-.0014*crack; C=over(rgb('6b5f4c'),rgb('94866f'),np.clip(.45+.45*fibre+.35*lump,0,1)); C=over(C,rgb('4b3c2e'),np.clip(near*.70-.12*ring*near,0,1)); C=over(C,rgb('bdaf95'),step(.55,1.,v)*.62); C=over(C,rgb('251b14'),crack*.75); return C,h,np.clip(.60-.14*step(.5,1.,v)+.1*near,.35,.9)
    sheet.tile(int(HORN[i][0]*N0),int(HORN[i][1]*N0),int(HORN[i][2]*N0),int(HORN[i][3]*N0),.16,.26,spike)
sheet.save("grimmaw")

# ---- scales ----
P,N,U,F,_=flat[0]; wb=weights(B,P,names,.03); trunk=[names.index(k) for k in ("body","chest","neck","tail1","tail2","tail3")]; tri=P[F]; area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1); n=60000; pick=rng.choice(len(F),n,p=area/area.sum()); u=rng.random((n,2)); u[u.sum(1)>1]=1-u[u.sum(1)>1]
A=tri[pick,0]+u[:,:1]*(tri[pick,1]-tri[pick,0])+u[:,1:]*(tri[pick,2]-tri[pick,0]); W=weights(B,A,names,.03); W=W/W.sum(1,keepdims=True); x,y,z=np.abs(A[:,0]),A[:,1],A[:,2]
low=np.interp(z,[-.74,-.60,-.45,-.32,-.18,0,.12,.25,.42,.60,.80,1.0,1.2,1.44],[1.20,1.15,1.11,1.12,1.10,1.02,.985,1.02,1.12,1.10,.94,.80,.66,.52])
L=np.interp(z,[-.74,-.50,-.25,.05,.35,.7,1.0,1.44],[.085,.125,.165,.175,.155,.130,.110,.080])*np.interp(np.clip((y-low)/.35,0,1),[0,1],[1.15,.74])
ok=(z>-.73)&(z<1.43)&(y>low)&(x>.035)&(W[:,trunk].sum(1)>.62); got=[]; idx=np.flatnonzero(ok); idx=idx[np.argsort(-L[idx]+rng.random(len(idx))*.05)]
for i in idx:
    if all(np.sum((A[i]-A[k])**2)>(.41*min(L[i],L[k])+.004)**2 for k in got): got.append(i)
NU,NV=7,7; us=np.linspace(-1,1,NU); vs=np.linspace(0,1,NV); count=0
for i in got:
    a=A[i]; nn=hidep.lean(a[None])[0]; d=(1+.9*np.clip(1-(a[1]-low[i])/.16,0,1)*step(.5,.2,abs(a[2]+.05)))*np.interp(a[2],[-.7,-.2,.5,1.4],[-.45,-.62,-.55,-.62]); f=V(np.sign(a[0])*.10,d,1.); f=unit(f-nn*(f@nn)); sd=np.cross(nn,f); tw=rng.normal(0,.10); f,sd=f*np.cos(tw)+sd*np.sin(tw),sd*np.cos(tw)-f*np.sin(tw); l=L[i]*rng.uniform(.88,1.14)*1.12; w0=l*rng.uniform(.33,.40); lift=l*rng.uniform(.19,.30); pts=[]
    wide=np.minimum(1,.62+1.15*vs)*np.clip(1-np.clip((vs-.36)/.64,0,1)**1.9,0,1)**.72; wide[-1]=.10; jag=1+rng.normal(0,.05,(NV,2))
    G=np.zeros((NV,NU,3)); H=np.zeros((NV,NU))
    for r,v in enumerate(vs):
        for k,q in enumerate(us): G[r,k]=a+f*((v-.26)*l-(.03*l*q*q if r else 0))+sd*q*w0*wide[r]*jag[r,int(q>0)]; H[r,k]=-.010+lift*v**1.25+(1-q*q)*w0*.36*np.sin(np.pi*min(1,v*.75+.22))
    g=G.reshape(-1,3); e=hidep.read(g); g=g+nn*((H.ravel()-np.clip(e,-.06,.05))*.45+H.ravel()*.55)[:,None]; G=g.reshape(NV,NU,3)
    du=np.gradient(G,axis=1); dv=np.gradient(G,axis=0); no=unit(np.cross(du,dv)); no*=np.sign((no*nn).sum(-1,keepdims=True)); t=SCALE[rng.integers(10)]; uu=np.stack(np.meshgrid(us,vs),-1); UV=np.stack([t[0]+t[2]*(.5+uu[...,0]*wide[:,None]*.49),t[1]+t[3]*(.02+.96*uu[...,1])],-1)
    ring=[(r,0) for r in range(NV)]+[(NV-1,k) for k in range(1,NU)]+[(r,NU-1) for r in range(NV-2,-1,-1)]; Pp=[*G.reshape(-1,3)]; Nn=[*no.reshape(-1,3)]; Uu=[*UV.reshape(-1,2)]; Ff=[]
    for r in range(NV-1):
        for k in range(NU-1): q=r*NU+k; Ff+=[[q,q+1,q+NU],[q+1,q+NU+1,q+NU]]
    m=len(Pp); mid=G.mean((0,1)); th=.009+.05*l
    for r,k in ring: o=unit(G[r,k]-mid); o=unit(o-nn*(o@nn)); Pp+=[G[r,k],G[r,k]-nn*th-o*th*.5]; Nn+=[unit(o+nn*.35),unit(o-nn*.6)]; e_=t[0]+t[2]*(.5+us[k]*wide[r]*.47); Uu+=[(e_,t[1]+t[3]*(.02+.96*vs[r])),(e_+.004*(1 if us[k]<0 else -1),t[1]+t[3]*(.02+.93*vs[r]))]
    for k in range(len(ring)-1): q=m+2*k; Ff+=[[q,q+1,q+2],[q+1,q+3,q+2]]
    Pp,Nn,Uu,Ff=map(np.array,(Pp,Nn,Uu,Ff)); q=np.cross(Pp[Ff[:,1]]-Pp[Ff[:,0]],Pp[Ff[:,2]]-Pp[Ff[:,0]]); bad=np.einsum('ij,ij->i',q,Nn[Ff].sum(1))<0; Ff[bad]=Ff[bad][:,::-1]; w=W[i].copy(); w[[k for k in range(len(names)) if k not in trunk]]=0; b=rng.uniform(.74,1.20); warm=rng.uniform(-.05,.07); M.add(Pp,Nn,Uu,Ff,w/w.sum(),2,(b*(1+warm),b,b*(1-warm))); count+=1
say("scales",count)

# ---- spikes, claws and teeth ----
j=lambda a,s=.08:a*rng.uniform(1-s,1+s); tile=lambda:HORN[rng.integers(8)]
tall=lambda z:np.interp(z,[-.72,-.50,-.30,-.12,.02,.15,.35,.6,1.,1.44],[.08,.16,.24,.31,.33,.29,.215,.145,.105,.075])
for k,(at,y,z,s) in enumerate(back):
    l=j(tall(z)); r=l*.13+.008; M.horn(at,(0,y+s*.55,z-s*.1),(rng.normal(0,.006),y+s*.55+l*.62,z+l*.02),(rng.normal(0,.01),y+s*.55+l*.86,z+l*.56),r,tile(),2)
for x,z,l,r in FLANK:
    for m in (1,-1): y=height(x,z); l_=j(l); M.horn("chest",(m*x,y,z),(m*(x+l_*.35),y+l_*.62,z+l_*.05),(m*(x+l_*.42),y+l_*.95,z+l_*.42),r,tile(),2)
for i,(c,r) in enumerate(CLUB):
    D=unit(V(0,-.175,.36)); n=7 if i<5 else 5
    for k in range(n): a=2*np.pi*(k+.5*(i%2))/7+.2; o=V(np.cos(a),0,0)+np.sin(a)*np.cross(D,V(1,0,0)); l=j(.115-.008*i,.18); q=c+o*r*.82+D*.03; M.horn("tail3",q,q+o*l*.6+D*l*.15,q+o*l*.75+D*l*.75,.021-.0012*i,tile(),0,8,5)
M.horn("tail3",(0,.455,1.78),(0,.425,1.86),(0,.42,1.93),.034,tile(),0)
for m,s in ((1,"r"),(-1,"l")):
    b="f"+s+"2"; q=SPUR*V(m,1,1)
    for a,mid,c,r in ((q+V(m*-.015,-.05,-.03),q+V(m*.025,.06,.0),q+V(m*.018,.20,.06),.062),(V(m*.535,.545,-.075),V(m*.575,.60,-.03),V(m*.580,.70,.02),.036),(V(m*.53,.485,-.105),V(m*.575,.52,-.06),V(m*.585,.60,-.02),.029)): M.horn(b,a,mid,c,r,tile(),0)
    for leg,x,z in FEET:
        for dx,dz,r in TOES[leg]:
            n=unit(V(dx,0,dz)); a=V(m*(x+dx*1.12),.078,z+dz*1.12); n=n*V(m,1,1); M.horn(leg+s+"3",a,a+n*r*1.55+V(0,.030,0),a+n*r*2.45+V(0,-.074,0),r*.78,tile(),0,9,6,(1.0,.97,.93),.85)
    M.horn("head",(m*.110,.862,-1.258),(m*.222,.765,-1.365),(m*.082,.612,-1.285),.043,tile(),0,11,10,(1.12,1.10,1.06))
    # Teeth
    for i in range(7): u=i/6; a=V(m*(.074+.062*u),.842+.098*u,-1.255+.205*u); M.horn("head",a,a+V(m*.007,-.026,-.004),a+V(m*-.004,-.052-.014*(i%2)+.012*u,.006),.0125-.002*u,tile(),0,6,4,(1.25,1.22,1.12))
    for i in range(8): u=i/7; a=V(m*(.045+.075*u),.800+.128*u,-1.232+.225*u); M.horn("jaw"+s,a,a+V(m*.010,.030,-.008),a+V(m*.002,.056+.014*(i%2)-.012*u,.004),.0125-.002*u,tile(),0,6,4,(1.25,1.22,1.12))
# The one you feed gets a pale stripe down the mask
def flags(P,N,off): return ((np.abs(P[:,0])<.045)&(P[:,2]<-.95)&(P[:,2]>-1.40)&(P[:,1]>.86)&(N[:,2]*-.7+N[:,1]*.7>.2)&(off==0)).astype(float)
M.finish("grimmaw",bones,flags=flags)
print("EYES",[[round(e[0],3),round(e[1]-1.10,3),round(e[2]+.86,3),e[3]] for e in EYES],"POLY",len(parts))
