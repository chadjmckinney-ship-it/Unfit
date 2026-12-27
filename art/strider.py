import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
from strider_joints import *
# The Basin's Keeper, from the concept of 2026-12-27: a hill of blue-grey hide on four pillars, tan
# underneath, slate swept back over it like feathers, four cells of amber light down each side, a
# long drooping beak, and two torn fans standing off its skull.
# Run: blender -b --python art/strider.py -- <folder>, then art/bake_painted.gd
HIDE='50535c'; rgb=col
def curve(a,n):
    # A smooth line through the given values
    t=np.linspace(0,len(a)-1.0001,n); i=t.astype(int); u=t-i; g=lambda k:a[np.clip(i+k,0,len(a)-1)]; return .5*(2*g(0)+(g(1)-g(-1))*u+(2*g(-1)-5*g(0)+4*g(1)-g(2))*u*u+(3*g(0)-g(-1)-3*g(1)+g(2))*u**3)
B=Body()
# ---- the trunk ----
B.ball("chest",(0,1.10,-.50),(.31,.355,.36),HIDE,.10)
B.cone("chest",(0,1.07,-.45),(0,1.02,-.05),.335,.360,HIDE,.10)
B.cone("body",(0,1.02,-.05),(0,1.0,.40),.360,.290,HIDE,.10)
B.ball("body",(0,1.02,.52),(.265,.27,.27),HIDE,.10)
lobe(B,"chest",(.24,1.28,-.16),(.27,.90,-.20),.16,.62,HIDE,.07,pair=True)
lobe(B,"body",(.23,1.22,.12),(.25,.88,.11),.13,.62,HIDE,.07,pair=True)
# Neck: up out of the chest and back over itself
def deep(bone,a,b,ra,rb,thin,k):
    # A length of neck deeper than it is wide
    c=Shape('cone',bone,HIDE,k,V(*a),V(*b),ra,rb); B.shapes.append(Made(bone,lambda p:c.d(p/V(thin,1,1))*(thin*.5+.5),c.lo,c.hi,HIDE,k))
deep("chest",(0,1.105,-.62),(0,1.12,-.84),.315,.250,.84,.10)
deep("neck",(0,1.12,-.84),(0,1.245,-1.03),.250,.194,.74,.08)
deep("neck",(0,1.245,-1.03),(0,1.36,-1.095),.194,.166,.68,.06)
deep("neck2",(0,1.36,-1.095),(0,1.55,-1.155),.166,.130,.70,.05)
deep("neck2",(0,1.55,-1.155),(0,1.69,-1.195),.130,.112,.84,.05)
lobe(B,"neck2",(.082,1.68,-1.185),(.098,1.32,-1.035),.040,.8,HIDE,.035,pair=True)
lobe(B,"neck",(.085,1.46,-1.09),(.215,1.13,-.76),.070,.8,HIDE,.05,pair=True)
lobe(B,"neck",(.06,1.44,-1.00),(.20,1.24,-.74),.070,.8,HIDE,.05,pair=True)
# ---- skull, beak and the two spines that carry the fans ----
B.ball("head",(0,1.775,-1.255),(.112,.112,.098),HIDE,.05)
B.ball("head",(.098,1.770,-1.228),(.040,.050,.036),HIDE,.035,True)
# The beak is one smooth curve from the brow to the point, with a faint keel down the front
by,bz,br=(curve(np.array(a),57) for a in ((1.800,1.705,1.590,1.445,1.268),(-1.272,-1.350,-1.418,-1.463,-1.474),(.090,.0715,.0560,.0365,.0055)))
def bill(p):
    q=np.stack([p[...,0],p[...,1],p[...,2]],-1); best=np.full(p.shape[:-1],9.)
    for i in range(56):
        a,b=V(0,by[i],bz[i]),V(0,by[i+1],bz[i+1]); ba=b-a; t=np.clip(((q-a)@ba)/(ba@ba),0,1); e=q-a-t[...,None]*ba; r=br[i]+(br[i+1]-br[i])*t; n=unit(V(0,ba[2],-ba[1])); up=e@(n*np.sign(-n[2]))
        best=np.minimum(best,np.linalg.norm(e,axis=-1)-r*(1+.06*np.exp(-(e[...,0]/(r*.5))**2)*np.clip(up/r,0,1)))
    return best
B.shapes.append(Made("head",bill,(-.13,1.22,-1.52),(.13,1.93,-1.14),HIDE,.035))
horn(B,"head",(.052,1.80,-1.262),(.074,2.015,-1.232),(.222,2.146,-1.026),.047,.007,HIDE,.035,True)
lobe(B,"head",(.095,1.86,-1.27),(.10,1.70,-1.285),.030,.7,HIDE,.03,face=(1,0,-.4),pair=True)
for x,y,z,r in EYES: B.ball("head",(x-.006,y,z+.004),(r*1.62,r*1.72,r*1.62),HIDE,.018,True)
for x,y,z,r in EYES: B.ball("head",(x+.010,y,z-.010),(r*1.04,r*1.08,r*1.04),HIDE,.008,True,cut=True)
# ---- legs ----
B.ball("f*1",(.290,1.07,-.515),(.142,.250,.185),HIDE,.055,True)
B.cone("f*1",(.305,1.0,-.52),(.335,.72,-.50),.150,.138,HIDE,.05,True)
lobe(B,"f*1",(.345,1.12,-.42),(.350,.68,-.42),.096,.75,HIDE,.03,pair=True)
lobe(B,"f*1",(.32,1.02,-.63),(.345,.66,-.60),.095,.8,HIDE,.03,pair=True)
B.cone("f*2",(.338,.72,-.50),(.345,.42,-.535),.136,.112,HIDE,.05,True)
lobe(B,"f*2",(.335,.70,-.41),(.345,.34,-.49),.080,.8,HIDE,.03,pair=True)
B.ball("f*2",(.405,.692,-.425),(.062,.074,.070),HIDE,.020,True)           # elbow
B.cone("f*3",(.345,.42,-.54),(.350,.22,-.568),.113,.108,HIDE,.05,True)
B.ball("f*3",(.352,.292,-.652),(.058,.026,.030),HIDE,.016,True)
B.ball("h*1",(.268,1.02,.48),(.158,.265,.215),HIDE,.06,True)
B.cone("h*1",(.290,.96,.46),(.330,.68,.41),.168,.132,HIDE,.05,True)
lobe(B,"h*1",(.30,1.12,.36),(.345,.64,.34),.110,.8,HIDE,.032,pair=True)
lobe(B,"h*1",(.29,1.04,.58),(.335,.62,.50),.115,.8,HIDE,.035,pair=True)
B.ball("h*2",(.340,.618,.365),(.092,.082,.082),HIDE,.028,True)            # knee
B.cone("h*2",(.338,.62,.40),(.345,.42,.565),.118,.098,HIDE,.05,True)
B.ball("h*2",(.346,.445,.640),(.064,.080,.066),HIDE,.035,True)            # hock
B.cone("h*3",(.345,.42,.580),(.350,.22,.562),.104,.108,HIDE,.05,True)
for leg,x,z in FEET:
    b=leg+"*4"; B.cone(b,(.350,.225,z+.030),(x,.105,z+.012),.108,.122,HIDE,.05,True); B.ball(b,(x,.070,z+.010),(.138,.100,.142),HIDE,.04,True)
    for a,d,r in TOES:
        a=np.radians(a); dx,dz=np.sin(a)*d,-np.cos(a)*d; B.cone(b,(x+dx*.35,.105,z+dz*.35),(x+dx,.052,z+dz),r*1.12,r,HIDE,.020,True)
# ---- tail ----
B.cone("body",(0,1.0,.52),(0,.94,.68),.245,.185,HIDE,.09)
B.cone("tail1",(0,.95,.64),(0,.785,.94),.190,.118,HIDE,.06)
B.cone("tail2",(0,.785,.94),(0,.638,1.20),.118,.062,HIDE,.04)
B.cone("tail3",(0,.638,1.20),(0,.540,1.40),.062,.012,HIDE,.03)
B.cone("head",(0,1.645,-1.300),(0,1.40,-1.436),.044,.011,HIDE,.010,cut=True)      # room for the lower jaw
# Below the eyes the beak is cut again on a finer grid: the same shape in the same paint, so the join can't be seen
JOIN=lambda p:np.maximum((p[...,1]-1.640)*.80-(p[...,2]+1.392)*.60,p[...,2]+1.318)
K=Body(); K.shapes.append(Made("head",None,(-.11,1.24,-1.51),(.11,1.72,-1.27),HIDE,.006))
def face_x(y,z,far=.62):
    x=np.linspace(far,.02,1200); d=B.dist(np.stack([x,x*0+y,x*0+z],-1)); return x[np.argmax(d<0)]
# ---- the cells of light: a swollen lip round an almond-shaped hollow ----
PITS=[["f*1",1.070,-.548,.034,.086],["chest",1.004,-.190,.040,.098],["body",.968,.112,.034,.080],["h*1",.985,.415,.032,.076]]
for q in PITS: q.append(face_x(q[1],q[2]))
for b,y,z,w,h,x in PITS: lobe(B,b,(x-.018,y+h*1.30,z),(x-.018,y-h*1.30,z),w*1.75,.75,HIDE,.030,pair=True)
for b,y,z,w,h,x in PITS: lobe(B,b,(x+.022,y+h,z),(x+.022,y-h,z),w,1.10,HIDE,.010,pair=True,cut=True)
ELBOW=(face_x(.692,-.425),.692,-.425)
B.ball("f*2",(ELBOW[0]+.030,.692,-.425),(.042,.044,.040),HIDE,.006,True,cut=True); B.ball("f*2",(ELBOW[0]-.026,.692,-.425),(.040,.036,.033),HIDE,.004,True)
_whole=Body(); _whole.shapes=[q for q in B.shapes if (q.lo<V(.12,1.75,-1.25)).all() and (q.hi>V(-.12,1.23,-1.52)).all()]
K.shapes[0].d=lambda p:np.maximum(_whole.dist(p),JOIN(p)); B.shapes.append(Made("head",lambda p:JOIN(p)+.012,(-.13,1.10,-1.60),(.13,1.72,-1.24),HIDE,.004,True))
B.shapes.append(Made("chest",lambda p:p[...,1]-.004,(-.8,-.25,-1.0),(.8,.03,.95),HIDE,.006,True))

# ---- where on the animal a point is: how far along the spine, and which way out from it ----
_z=np.array([-1.205,-1.165,-1.115,-1.03,-.90,-.72,-.45,-.05,.40,.65,.94,1.20,1.39]); _y=np.array([1.70,1.56,1.42,1.27,1.16,1.11,1.07,1.02,.99,.93,.785,.638,.545]); _r=np.array([.112,.128,.150,.190,.240,.310,.345,.362,.290,.190,.118,.062,.02])
SZ,SY,SR=(curve(a,97) for a in (_z,_y,_r)); ST=unit(np.stack([np.gradient(SZ),np.gradient(SY)],-1)); SL=np.concatenate([[0],np.cumsum(np.hypot(np.diff(SZ),np.diff(SY)))])
def spine(p):
    # Along, across, out towards the back, and how thick it is there
    def f(q):
        d=(q[:,2:3]-SZ)**2+(q[:,1:2]-SY)**2; k=np.clip(d.argmin(1),1,95); dz,dy=q[:,2]-SZ[k],q[:,1]-SY[k]; t=dz*ST[k,0]+dy*ST[k,1]
        return SL[k]+t,q[:,0],-dz*ST[k,1]+dy*ST[k,0],SR[k]
    return spread(f,p)
LINES={"f":np.array([(.29,1.4,-.52),F1,(.335,.70,-.49),(.345,.42,-.54),(.35,.20,-.57),(.355,-.05,-.585)]),"h":np.array([(.25,1.4,.46),H1,(.335,.66,.42),(.345,.42,.575),(.35,.20,.565),(.355,-.05,.57)])}
def limb(p):
    # Which leg, how much this spot belongs to it, and which way it faces from the middle of the leg
    x,y,z=np.abs(p[:,0]),p[:,1],p[:,2]; hind=z>-.05; on=np.zeros(len(p)); ox=np.zeros(len(p)); oz=np.zeros(len(p))
    for k,w in (("f",~hind),("h",hind)):
        L=LINES[k][::-1]; ax=np.interp(y,L[:,1],L[:,0]); az=np.interp(y,L[:,1],L[:,2]); r=np.hypot(x-ax,z-az)+1e-6; ox=np.where(w,(x-ax)/r,ox); oz=np.where(w,(z-az)/r,oz); wide=.215 if k=="h" else .185
        on=np.where(w,np.maximum(step(.68,.60,y),step(.22,.30,x)*step(wide+.03,wide-.03,np.abs(z-az))*step(1.32,1.2,y)),on)
    return on*step(.1,.2,x),ox,oz,hind
SOFT=lambda p:np.abs(p[:,0])
def folds(p):
    # Rings across the throat, slack round the ankles and knees, lids round the eyes, long cords down the neck
    x,y,z=SOFT(p),p[:,1],p[:,2]; w=noise(p,.13,3); s,_,b,r=spine(p); v=b/r; on,ox,oz,hind=limb(p); body=1-on
    throat=step(-.30,-.55,v)*body*step(-.15,-.45,z)*step(1.70,1.62,y)*step(-1.335,-1.300,z);          # never on the beak
    h=.0060*throat*(np.abs(np.sin(s*74+1.3*w))-.55)
    belly=step(-.40,-.65,v)*body*step(-.45,-.2,z)*step(.62,.45,z); h+=.0030*belly*np.sin(s*52+3*w+x*14)
    ankle=on*step(.33,.25,y)*step(.10,.16,y); h+=.0060*ankle*(np.abs(np.sin(y*62+2.4*w+3*oz))-.5)
    knee=np.exp(-((y-.55)**2/.006+(z-.36)**2/.02))*on*hind; h+=.0050*knee*np.sin(y*88+2*w)
    cuff=np.exp(-((y-.585)/.045)**2)*on*(~hind); h+=.0050*cuff*np.sin(y*96+3*w)
    cord=step(-.45,-.15,v)*body*step(-.42,-.75,z)*step(1.72,1.6,y); h+=.0100*cord*(np.abs(noise(np.stack([p[:,0],b,s*.16],1),.062,5))*2-.55)
    tail=step(.60,.75,z)*step(-.5,-.2,v); h+=.0045*tail*(np.abs(noise(np.stack([p[:,0],b,s*.22],1),.045,6))*2-.55)
    for ex,ey,ez,rr in EYES: d=np.sqrt((x-ex)**2+(y-ey)**2+(z-ez)**2); h+=.0026*np.cos((d-rr*1.2)*300)*step(rr*2.7,rr*1.7,d)*step(rr,rr*1.2,d)
    h-=.0012*step(.002,-.006,JOIN(p))*(z<-1.24)*(y>1.2)          # tuck in under the finer beak
    return h+.0045*cloud(p,.10,9,2)*(1-step(1.64,1.72,np.where(z<-1.30,9,y)))
def hide_cut(p,n):
    who=weights(B,p,names,.02).argmax(1); right=(p[:,0]>0).astype(int); out=right+0; name=np.array(names)[who]; q=np.abs(p[:,0])
    neck=np.isin(name,["neck","neck2"])|((name=="chest")&(p[:,2]<-.86)); out[neck]+=2; out[p[:,2]>.70]+=4; head=name=="head"; out[head]+=6
    # The fan spines come off the skull, front from back
    on=head&(p[:,1]>1.925); out[on]=8+right[on]+2*(n[on][:,2]>0)
    for k,leg in enumerate("fh"):
        for m,s in ((1,"r"),(-1,"l")):
            w=np.isin(name,[leg+s+j for j in "1234"]); c=p[w]*V(m,1,1); L=LINES[leg][::-1]; ax=np.interp(c[:,1],L[:,1],L[:,0]); out[w]=12+k*6+(3 if m>0 else 0)+np.where((n[w][:,1]<-.8)&(c[:,1]<.03),2,(c[:,0]<ax).astype(int))
    return out

# ---- colour ----
def almond(p,i,grow=1.):
    b,y,z,w,h,x=PITS[i]; return (p[:,2]-z)/(w*grow),(p[:,1]-y)/(h*grow)
def underside(p,rag):
    # 1 where the hide turns tan: throat, belly, and the insides and backs of the legs
    x,y,z=SOFT(p),p[:,1],p[:,2]; s,_,b,r=spine(p); on,ox,oz,hind=limb(p); v=b/r
    edge=np.interp(z,[-1.3,-.9,-.6,-.3,-.12,.0,.14,.22,.5,.75,1.0,1.4],[-.50,-.47,-.42,-.50,-.52,-.30,-.42,-.20,-.25,-.38,-.40,-.45]); trunk=step(.07,-.07,v-edge+rag*.16)
    up=step(.52,.60,y); f=np.where(hind,ox*.60-oz*.80+.02,np.where(y>.585,ox*.92+oz*.40-.30,ox*.62-oz*.78+.12)); f=np.where(y<.20,f+.55*step(.20,.10,y),f); leg=step(.12,-.12,f+rag*.30)*np.where(y>1.02,step(1.12,1.02,y),1.)
    return np.clip(trunk*(1-on)+leg*on,0,1)*np.where(z<-1.0,step(1.69,1.63,y)*step(-1.335,-1.305,z),1.),on,hind
def horned(p):
    # Smooth old horn: long faint grain, a few hairlines, darker and glossier to the point
    y=p[:,1]; grain=cloud(p*V(1,.09,1),.022,300,2); soft=cloud(p*V(1,.35,1),.09,303,3); grow=np.sin(y*95+1.6*noise(p,.09,305)); hair=step(.022,.004,cells(p*V(1,.22,1),.075,306)[1])*step(.45,.9,cloud(p,.13,307,2))*step(1.60,1.50,y)
    C=over(rgb('3c4553'),rgb('5b6576'),np.clip(.50+.40*soft+.16*grain,0,1)); C=over(C,rgb('20242b'),step(1.52,1.29,y)*.80); C=over(C,rgb('7c8696'),np.clip(soft*grain*1.5,0,1)*.20); C=over(C,rgb('1a1d22'),hair*.45)
    return C,.00030*grain+.00012*grow-.0004*hair,np.clip(.50-.10*step(1.52,1.3,y)+.05*soft,.3,.7)
def hide(p,n):
    x,y,z=SOFT(p),p[:,1],p[:,2]; rag=cloud(p,.11,21,4); tan,on,hind=underside(p,rag); s,_,b,r=spine(p); skull=np.maximum(step(1.655,1.70,y)*step(-1.05,-1.12,z),step(-1.305,-1.335,z)*(y>1.1)); neck=(1-on)*np.maximum(step(-.62,-.80,z),step(.60,.75,z))*(1-skull)
    j=np.stack([noise(p,.055,1),noise(p,.055,2),noise(p,.055,4)],1)*.008; q=p+j; fine_j=np.stack([noise(p,.022,14),noise(p,.022,15),noise(p,.022,16)],1)*.0035
    along=np.stack([p[:,0],b,s],1)+j
    # Creases follow the body: long on the neck, tail and legs, across the throat and belly, every way on the flank
    kinds=((np.clip(1-on-neck-skull,0,1)*(1-tan),q,V(1,.72,1)),(on*(1-tan),q,V(1.05,.34,1.05)),(neck*(1-tan),along,V(1,1,.17)),((1-on)*(1-skull)*tan,along,V(.36,.36,1.15)),(on*tan,q,V(1,.62,1)),(skull,q,V(1,.55,1)))
    def ways(f):
        out=np.zeros(len(p))
        for i,(k,a,v) in enumerate(kinds):
            w=np.flatnonzero(k>.004)
            if len(w): out[w]+=k[w]*f(a[w]*v,i,w)
        return out
    lump=cloud(p,.035,30,3); grit=noise(p,.0032,7); some=step(-.35,.45,cloud(p,.12,32,3))
    big=step(.0,.105,ways(lambda a,i,w:ridge(a,.050,1+i))); mid=step(.0,.15,ways(lambda a,i,w:ridge(a,.023,11+i))); big=1-(1-big)*some
    net=ways(lambda a,i,w:1-np.exp(-(cells(a+fine_j[w],.020 if i in (3,4) else .026,2+i)[1]/.10)**1.2)); fine=ways(lambda a,i,w:step(0,.30,ridge(a,.0085,31+i)))
    plump=ways(lambda a,i,w:np.minimum(1,np.abs(noise(a,.036,41+i))*2.2))
    h=.0030*big+.0020*mid+.0011*net+.0007*fine+.0012*lump+.0018*plump+.00015*grit
    deep=np.clip((1-big)*.62+(1-mid)*.46+(1-net)*.28+(1-fine)*.10,0,1); patch=cloud(p,.19,40,4); warm=cloud(p,.26,44,3)
    blue=over(rgb('373d48'),rgb('596170'),np.clip(.46+.42*patch+.30*lump,0,1)); blue=over(blue,rgb('403f40'),np.clip(.35*warm,0,.4)); blue=over(blue,rgb('3f4c64'),np.clip(on*.35+skull*.45+.2*rag,0,.6)*step(.2,.35,y+skull))
    sand=over(rgb('5b442b'),rgb('7f6242'),np.clip(.46+.40*patch+.34*lump,0,1)); sand=over(sand,rgb('493a2b'),np.clip(.5*warm+on*.20,0,.55))
    C=over(blue,sand,tan); C=over(C,rgb('3a3734'),step(.12,.02,y)*.45)
    back=on*hind*step(.36,.24,y)*tan; C=over(C,rgb('46433f'),back*.7)
    C=over(C,rgb('16171b'),np.clip(deep*.95,0,.92)*(1-.25*tan)); C=over(C,rgb('231a12'),np.clip(deep*.8,0,.85)*tan*.6)
    worn=np.clip(big*mid*net*(.5+.7*cloud(p,.05,60,3))-.2,0,1); C=over(C,over(rgb('757c8a'),rgb('927554'),tan),worn*.42)
    # The face smooths out as it runs down into the beak
    calm=skull*step(1.79,1.655,y+.012*rag)*step(-1.27,-1.345,z); hc,hh,hr=horned(p); C=over(C,hc,calm); h=h*(1-calm)+hh*calm; C=over(C,rgb('1d1416'),step(.35,.75,n[:,2])*step(1.30,1.40,y)*step(1.68,1.62,y)*skull*.7); rough=np.clip(.74+.18*deep-.14*worn+.05*patch,.3,.97)*(1-calm)+hr*calm; glow=np.zeros(len(p))
    lid=np.zeros(len(p))
    for ex,ey,ez,rr in EYES: d=np.sqrt((x-ex)**2+(y-ey)**2+(z-ez)**2); lid=np.maximum(lid,step(rr*1.45,rr*.85,d))
    C=over(C,rgb('0d0e11'),lid*.9)
    # Amber: dark resin with light caught in it, brightest near the top, held in a tan lip
    for i in range(4):
        near=np.flatnonzero((x>PITS[i][5]-.11)&(np.abs(z-PITS[i][2])<PITS[i][3]*2.6)&(np.abs(y-PITS[i][1])<PITS[i][4]*2.2))
        if not len(near): continue
        q=p[near]; a,c=almond(q,i); wob=.10*noise(q,.030,70+i)+.05*noise(q,.012,74+i); d=np.hypot(a,c)+wob; inside=step(1.0,.90,d); lip=step(1.62,1.22,d+.12*noise(q,.02,78))*(1-inside)
        w=C[near]; w=over(w,over(rgb('5b4a35'),rgb('a08050'),np.clip(.5+cloud(q,.018,80,3),0,1)),lip*.72); ring=np.abs(np.sin(d*17+1.5*noise(q,.03,81))); hn=h[near]-lip*.0016*step(.35,.05,ring); w=over(w,rgb('1d140c'),lip*step(.30,.06,ring)*.7)
        core=np.exp(-((a+.06)**2/.16+(c-.30)**2/.13)); low=.55*np.exp(-((a-.10)**2/.10+(c+.38)**2/.10)); k=cells(q*V(1,.9,1),.0170,82+i); bead=step(.36,.10,k[0])*step(.30,.62,k[2]); vein=step(.12,.0,np.abs(noise(q,.020,84+i)))*.45; g=np.clip(core*1.0+low*.7+bead*.75+vein*.55+.10,0,1)*inside*step(1.0,.62,d)
        w=over(w,over(rgb('2b1507'),rgb('c4781f'),np.clip(.15+g,0,1)),inside); C[near]=w; h[near]=np.where(inside>.02,hn*(1-inside)+inside*(.0012*cloud(q,.014,88,2)-.0010*vein),hn); rough[near]=over(rough[near][:,None],np.array([.22]),inside)[:,0]; glow[near]=np.maximum(glow[near],g)
    # A clouded lens set in each elbow
    q=np.stack([x,y,z],1)-V(*ELBOW); d=np.hypot(q[:,1],q[:,2]); eye=(x>ELBOW[0]-.05)&(y>.6)&(z<-.3); lens=step(.034,.029,d)*eye; C=over(C,over(rgb('2f3337'),rgb('7c7f80'),np.clip(.5+.8*cloud(p,.03,90,3),0,1)),lens*.9); spark=lens*step(.24,.08,cells(p,.018,91)[0]); C=over(C,rgb('b57a30'),spark*.6); C=over(C,rgb('121317'),step(.036,.032,d)*step(.027,.031,d)*eye*.8); rough=np.where(lens>.5,.25,rough)
    return C,h,rough,glow
# ---- lower jaw ----
J=Body()
for a,b,ra,rb in (((0,1.672,-1.262),(0,1.575,-1.352),.068,.046),((0,1.575,-1.352),(0,1.455,-1.416),.046,.027),((0,1.455,-1.416),(0,1.350,-1.446),.027,.009)): J.cone("jaw",a,b,ra,rb,HIDE,.03)
J.cone("jaw",(0,1.66,-1.330),(0,1.42,-1.452),.036,.012,HIDE,.012,cut=True)
def jaw(p,n):
    q=p*V(1,.62,1); lump=cloud(p,.03,30,3); up=step(1.52,1.66,p[:,1]); big=1-(1-step(0,.12,ridge(q,.030,1)))*up; mid=1-(1-step(0,.16,ridge(q,.013,2)))*up; C=over(rgb('5b442b'),rgb('7f6242'),np.clip(.5+.5*lump,0,1)); C=over(C,rgb('4c4a4b'),step(1.50,1.38,p[:,1])*.6); C=over(C,rgb('1f1711'),np.clip((1-big)*.6+(1-mid)*.4,0,.85))
    mouth=step(.15,.5,n[:,2]*-.8+n[:,1]*.55); C=over(C,over(rgb('2c1417'),rgb('5a2c30'),np.clip(.5+lump,0,1)),mouth*.85); return C,(.0014*big+.0008*mid+.0006*lump)*up,np.clip(.58+.16*up-.2*mouth,.3,1),np.zeros(len(p))

# ---- build ----
N0=int(os.environ.get("SHEET","4096")); TALL=.70
hidep=Part(B,.0068,46000,folds,hide,hide_cut,1.); jawp=Part(J,.0034,2600,None,jaw,lambda p,n:(n[:,2]*-.8+n[:,1]*.55>.25).astype(int),1.3,6); beakp=Part(K,.0032,4200,None,hide,lambda p,n:(n[:,2]>.45).astype(int),2.0,4); beakp.wide=2.6
# It feels for slope on the whole uncut shape, so its top edge shades like what it carries on from
_g=np.stack(np.meshgrid(*[beakp.lo[c]+np.arange(beakp.D.shape[c])*beakp.cell for c in range(3)],indexing='ij'),-1); beakp.D=np.concatenate(list(pool.map(lambda i:_whole.dist(_g[i:i+6]),range(0,len(_g),6)))).astype(np.float32)
parts=[hidep,jawp,beakp]; flat=lay(parts,TALL); sheet=Sheet(N0); M=Animal(names)
def skull(w,P):
    # Everything from the jaw hinge up moves with the skull alone, so eyes stay in their sockets when the neck bends
    w=w/w.sum(1,keepdims=True); y,z=P[:,1],P[:,2]; k=np.maximum(step(-.025,.045,(y-1.655)+(-1.19-z)*.6),step(-1.300,-1.325,z)*(y>1.1)); h,n=names.index("head"),names.index("neck2"); w[:,n]+=w[:,h]; w[:,h]=0; w*=(1-k)[:,None]; w[:,h]=k; return w
def stays(w): return w[:,[k for k,n in enumerate(names) if n in ("head","jaw") or n[-1] in "4" ]].sum(1)/w.sum(1)
for q,(P,N,U,F,_) in zip(parts,flat):
    N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T); w=skull(weights(B,P,names,.045),P) if q is hidep else weights(q.body,P,names,.012); M.add(P,N,U,F,w,1-step(.35,.65,stays(w)) if q is hidep else 0,T=T)
say("skin painted")
# Shared strips along the bottom of the sheet: slate, fan skin, toenail, rib
PLATE=[(i/8+.004,TALL+.006,.117,.150) for i in range(8)]; WEB=[(i/6+.004,TALL+.164,.158,.128) for i in range(4)]; NAIL=[(.672+i*.082,TALL+.164,.074,.128) for i in range(2)]; RIB=[(.838+i*.080,TALL+.164,.072,.128) for i in range(2)]
def tile(t,wide,long,f): sheet.tile(int(t[0]*N0),int(t[1]*N0),int(t[2]*N0),int(t[3]*N0),wide,long,f)
for i in range(8):
    def slate(u,v,i=i):
        p=np.stack([u*.22+i*1.7,v*.40,u*0+i*3.1],1); bend=.018*noise(p,.16,100+i); q=np.stack([p[:,0]+bend,p[:,1]*.13,p[:,2]],1)
        split=ridge(q,.034,110+i); a=step(0,.060,split); shelf=np.minimum(1,split*1.6); b=step(0,.085,ridge(q,.0140,120+i)); c=step(0,.20,ridge(q,.0060,130+i)); layer=np.clip(noise(q,.045,140+i)*1.4+.5,0,1); chip=cells(p*V(1,.45,1),.035,150+i); crack=step(.05,.01,chip[1])*step(.1,.5,cloud(p,.07,160+i,2)); lump=cloud(p,.06,170+i,3); grit=cloud(p,.008,180+i,2)
        h=.0040*layer+.0050*shelf+.0030*a+.0016*b+.0007*c-.0026*crack+.0012*lump+.0004*grit; C=over(rgb('363940'),rgb('50545e'),np.clip(.36+.34*layer+.30*lump+.10*grit,0,1)); C=over(C,rgb('45413c'),np.clip(cloud(p,.11,190+i,3)*.9,0,1)*.40); C=over(C,rgb('6d717b'),np.clip(a*b*c*(.35+.8*grit)-.12,0,1)*.40)
        C=over(C,rgb('131419'),np.clip((1-a)*.80+(1-b)*.50+(1-c)*.18+crack*.8,0,.94)); C=over(C,rgb('1a1b20'),step(.30,.0,v)*.62); return C,h,np.clip(.80+.12*(1-a)-.10*a*b,.5,.97)
    tile(PLATE[i],.22,.40,slate)
for i in range(4):
    def web(u,v,i=i):
        p=np.stack([u*.16+i*2.3,v*.30,u*0+i],1); warp=.010*noise(p,.05,200+i); q=np.stack([p[:,0]+warp,p[:,1]*.16,p[:,2]],1); vein=step(.16,.02,ridge(q,.030,210+i)); hair=step(.20,.03,ridge(q,.011,220+i)); cross=step(.12,.02,ridge(np.stack([p[:,0]*.35,p[:,1]+warp*2,p[:,2]],1),.026,230+i)); lump=cloud(p,.05,240+i,3)
        C=over(rgb('45353a'),rgb('6f5358'),np.clip(.48+.55*lump,0,1)); C=over(C,rgb('85706f'),np.clip(vein*.55+hair*.25,0,1)*.75); C=over(C,rgb('2c1c22'),np.clip(cross*.5+step(.30,.0,v)*.65,0,.85)); C=over(C,rgb('a08083'),step(.80,1.,v)*.30); return C,.0014*vein+.0007*hair-.0012*cross+.0008*lump,np.clip(.62+.1*lump,.4,.9)
    tile(WEB[i],.16,.30,web)
for i in range(2):
    def nail(u,v,i=i):
        p=np.stack([u*.16+i*2.,v*.12,u*0+i],1); f=cloud(p*V(1,.08,1),.007,250+i,3); ring=np.sin(v*30+2*noise(p,.03,255+i)); lump=cloud(p,.03,260+i,3); C=over(rgb('5b5047'),rgb('8b7f72'),np.clip(.5+.45*f+.35*lump,0,1)); C=over(C,rgb('2e2925'),step(.22,.0,v)*.85); C=over(C,rgb('a0978a'),step(.62,1.,v)*.35); chip=step(.05,.01,cells(p*V(1,.4,1),.030,265+i)[1])*.6; return over(C,rgb('231e1a'),chip),.0007*f+.0008*ring-.0012*chip,np.clip(.50+.1*lump,.3,.8)
    tile(NAIL[i],.16,.12,nail)
    def rib(u,v,i=i):
        g=u*2*np.pi; p=np.stack([np.cos(g)*.012+i*2.,v*.34,np.sin(g)*.012],1); f=cloud(p*V(1,.10,1),.006,270+i,3); lump=cloud(p,.03,275+i,3); knot=step(.35,.0,np.abs(np.sin(v*22+1.5*noise(p,.06,277)))); C=over(rgb('7f7362'),rgb('b9ac95'),np.clip(.48+.4*f+.4*lump,0,1)); C=over(C,rgb('4c5058'),step(.30,.04,v)*.8); C=over(C,rgb('4a3f34'),knot*.30); return C,.0008*f+.0008*lump-.0005*knot,np.clip(.62+.1*lump,.4,.9)
    tile(RIB[i],.075,.34,rib)
sheet.save("strider")

# ---- slate: rows down the spine, each a plate on the ridge and more down either side ----
TRUNK=[names.index(k) for k in ("body","chest","neck","neck2","tail1","tail2","tail3")]
zs=[-1.19,-1.10,-1.0,-.88,-.72,-.55,-.35,-.1,.2,.45,.7,1.0,1.3]; at_z=lambda z,v:np.interp(z,zs,v)
LONG=[.13,.16,.22,.32,.48,.60,.56,.46,.38,.32,.25,.18,.10]; RISE=np.radians([4,5,9,20,42,56,51,41,35,32,26,18,12])
LOW=lambda z:np.interp(z,[-1.2,-1.0,-.86,-.76,-.68,-.62,-.52,-.44,-.36,-.28,-.10,.05,.19,.27,.43,.60,.75,.9,1.1,1.35],[1.60,1.27,1.00,.96,1.12,1.27,1.31,1.30,1.12,1.07,1.15,1.08,1.11,1.20,1.26,1.18,1.0,.86,.70,.545])
NU,NV=8,8; us=np.linspace(-1,1,NU); vs=np.linspace(0,1,NV); count=0
def plate(a,nn,f,l,w0,lift,fold,W,tint,hug):
    global count
    sd=unit(np.cross(nn,f)); face=unit(np.cross(f,sd)); face*=np.sign(face@nn); teeth=np.where(np.arange(NU)%2==rng.integers(2),rng.uniform(.04,.13,NU),rng.uniform(0,.04,NU)); T=1-.40*np.abs(us+rng.uniform(-.15,.15))**1.5-teeth; t=vs[:,None]*T[None]; q=np.broadcast_to(us,(NV,NU))
    wide=np.interp(t,[0,.28,.68,1.],[.84,1.,.80,.30])*(1+rng.normal(0,.025,(NV,NU))); step_=rng.uniform(0,1,NU); H=-.022+lift*t**1.3+(1-q*q)*w0*.30*np.sin(np.pi*np.clip(t*.8+.15,0,1))+fold*(1-np.abs(q))*w0+.020*l*(step_-.5)*np.clip(t*3,0,1)
    G=a+f*((t-.20)*l)[...,None]+sd*(q*w0*wide)[...,None]; e=np.clip(hidep.read(G.reshape(-1,3)).reshape(NV,NU),-.16,.06+.10*(hug-1)); k=np.interp(t,[0,.35,1.],[1.,.85,.25+.60*(hug-1)]); G=G+face*(H-e*k)[...,None]
    no=unit(np.cross(np.gradient(G,axis=1),np.gradient(G,axis=0))); no*=np.sign((no*face).sum(-1,keepdims=True)); s=PLATE[rng.integers(8)]; m=1 if rng.random()<.5 else -1; UV=np.stack([s[0]+s[2]*(.5+m*q*wide*.47),s[1]+s[3]*(.03+.94*t)],-1)
    th=(.010+.050*l*np.interp(t,[0,.5,1.],[1.,.8,.22]))*np.interp(np.abs(q),[0,1],[1.,.55]); under=G-face*th[...,None]; n=NV*NU; Q=[]
    for r in range(NV-1):
        for c in range(NU-1): i=r*NU+c; Q+=[[i,i+1,i+NU],[i+1,i+NU+1,i+NU]]
    Q=np.array(Q); edge=np.clip(np.abs(q)*1.1-.55,0,1)+np.clip((vs[:,None]-.70)*2.2,0,1); lit=1+.42*np.clip(edge,0,1)*np.interp(t,[0,.3,1],[0,.6,1]); tint=np.asarray(tint)
    ring=[(r,0) for r in range(NV)]+[(NV-1,c) for c in range(1,NU)]+[(r,NU-1) for r in range(NV-2,-1,-1)]; mid=G.mean((0,1)); P=[G.reshape(-1,3),under.reshape(-1,3)]; Nn=[no.reshape(-1,3),-no.reshape(-1,3)]; Uu=[UV.reshape(-1,2)]*2; Tt=[tint*lit.reshape(-1,1),np.broadcast_to(tint*.62,(n,3))]; rp=[];rn=[];ru=[]
    for r,c in ring: o=unit(G[r,c]-mid); o=unit(o-face*(o@face)); rp+=[G[r,c],under[r,c]]; rn+=[unit(o+face*.4),unit(o-face*.4)]; ru+=[UV[r,c],UV[r,c]+V(.004*(-m*np.sign(us[c])),-.006)]
    E=[]
    for i in range(len(ring)-1): i=2*n+2*i; E+=[[i,i+1,i+2],[i+1,i+3,i+2]]
    P=np.concatenate(P+[np.array(rp)]); Nn=np.concatenate(Nn+[np.array(rn)]); Uu=np.concatenate(Uu+[np.array(ru)]); Tt=np.concatenate(Tt+[np.broadcast_to(tint*1.25,(len(rp),3))]); Ff=np.concatenate([Q,Q+n,np.array(E)]); c=np.cross(P[Ff[:,1]]-P[Ff[:,0]],P[Ff[:,2]]-P[Ff[:,0]]); bad=np.einsum('ij,ij->i',c,Nn[Ff].sum(1))<0; Ff[bad]=Ff[bad][:,::-1]; M.add(P,Nn,Uu,Ff,W,2,Tt); count+=1
def slab(k,ang,l_=1.,bed=False):
    # One plate rooted at spine step k, turned ang from straight up
    c=V(0,np.interp(k,range(97),SY),np.interp(k,range(97),SZ)); i=int(round(k)); T=V(0,ST[i,1],ST[i,0]); up=V(0,ST[i,0],-ST[i,1]); out=V(1,0,0)*np.sin(ang)+up*np.cos(ang); r=np.linspace(.62,.0,400); d=hidep.read(c+out*r[:,None]); hit=np.argmax(d<0); a=c+out*r[hit]
    if abs(ang)>.05 and a[1]<LOW(a[2])+rng.uniform(-.02,.02): return False
    if any(abs(a[0])>.2 and np.hypot((a[2]-q[2]-.03)/.13,(a[1]-q[1])/.17)<1 for q in PITS): return False
    nn=hidep.lean(a[None])[0]; nn=out if nn@out<.2 else nn
    # Where the relay sits everything has been pressed flat and worn short
    bed=abs(a[0])<.20 and -.15<a[2]<.66; rise=at_z(a[2],RISE)-abs(ang)*.10; l=at_z(a[2],LONG)*l_*rng.uniform(.88,1.12)*np.interp(abs(ang),[0,1.6],[1.,.80])
    if bed: rise*=.30; l*=.72
    # On the swell of a shoulder or hip they lie down, so they don't stand up like fins when it moves
    W=weights(B,a[None],names,.03)[0]; limb_=1-W[TRUNK].sum()/W.sum(); rise*=1-.5*limb_; l*=1-.25*limb_
    f=T*np.cos(rise)+up*np.sin(rise)+V(np.sign(a[0])*.06,0,0); o=f@nn; cap=np.interp(abs(ang),[0,.5,.9,1.3],[.80,.52,.20,.08])*(.30 if bed else 1.)*(1-.75*limb_); f=unit(f-nn*o+nn*np.clip(o,.0,cap)); turn=rng.normal(0,.07); sd=unit(np.cross(nn,f)); f=unit(f+sd*turn)
    # Plates low on the side end below the ridge instead of standing past it
    if abs(ang)>.55 and f[1]>.05: l=max(.6*l,min(l,(np.interp(a[2]+f[2]*l*.7,SZ,SY+SR)-.03-a[1])/(f[1]*.8)))
    w=np.zeros(len(names)); w[TRUNK]=W[TRUNK]+1e-9; w/=w.sum(); b=rng.uniform(.80,1.16); warm=rng.uniform(-.03,.05); mid=abs(ang)<.05
    plate(a,nn,f,l,l*(.30 if mid else rng.uniform(.25,.33))+.008,l*(.05 if mid else rng.uniform(.10,.20)),.55 if mid else .12,w,(b*(1+warm),b,b*(1-warm*.6)),1+step(.45,.9,abs(ang))); return True
s=SL[2]; row=0
while s<SL[-1]-.05:
    k=np.interp(s,SL,range(97)); z=np.interp(k,range(97),SZ); l=at_z(z,LONG); slab(k,0.); r=np.interp(k,range(97),SR); gap=(l*.29+.008)*1.36/r
    for m in (1,-1):
        ang=gap*(1. if row%2 else .62)
        while ang<2.3 and slab(k+rng.uniform(-.6,.6),m*(ang+rng.uniform(-.05,.05))): ang+=gap*rng.uniform(.92,1.08)
    s+=l*.29; row+=1
say("plates",count,"in",row,"rows")

# ---- fans, claws ----
head=M.one("head")
def bow(q,t): a,b,c=(V(*v) for v in q); t=np.asarray(t)[...,None]; return a*(1-t)**2+b*2*t*(1-t)+c*t*t
for m in (1,-1):
    X=V(m,1,1); lines=[SPINE]+RIBS
    for i,(a,b,c) in enumerate(RIBS): a=V(*a)+(V(*b)-V(*a))*(.10 if i==0 else .03); M.horn("head",a*X,V(*b)*X,V(*c)*X,.0135-.0010*i,RIB[i%2],0,7,12,flat=1.,blunt=.22)
    for i in range(5):
        A,D=lines[i],lines[i+1]; nw,nt=17,9; w=np.linspace(0,1,nw); jag=rng.uniform(-.035,.035,nw)-np.where(rng.random(nw)<.22,rng.uniform(.03,.13,nw),0); jag[[0,-1]]=0; end=.965-(.12 if i==0 else .23)*np.sin(np.pi*w)**.75+jag; u=np.linspace(0,1,nt)[:,None]*end[None]; g=bow(A,.38+.615*u if i==0 else u)*(1-w[None,:,None])+bow(D,u)*w[None,:,None]
        nn=np.cross(g[-1,nw//2]-g[0,nw//2],g[nt//2,-1]-g[nt//2,0]); nn=unit(nn); g=g-nn*np.sign(nn[2])*(.018*np.sin(np.pi*w)[None]*np.sin(np.pi*u*.9))[...,None]+nn*(.0030*np.sin(w*21+i)[None]*u)[...,None]; g=g*X; s=WEB[(i+(0 if m>0 else 2))%4]; uv=np.stack([s[0]+s[2]*(.03+.94*np.broadcast_to(w,u.shape)),s[1]+s[3]*(.02+.96*u)],-1); no=unit(np.cross(np.gradient(g,axis=1),np.gradient(g,axis=0))); Q=[]
        for r in range(nt-1):
            for c in range(nw-1): k=r*nw+c; Q+=[[k,k+1,k+nw],[k+1,k+nw+1,k+nw]]
        for sgn in (1,-1):
            Pp=(g+no*sgn*.0016).reshape(-1,3); Nn=(no*sgn).reshape(-1,3); Ff=np.array(Q); c=np.cross(Pp[Ff[:,1]]-Pp[Ff[:,0]],Pp[Ff[:,2]]-Pp[Ff[:,0]]); bad=np.einsum('ij,ij->i',c,Nn[Ff].sum(1))<0; Ff[bad]=Ff[bad][:,::-1]; M.add(Pp,Nn,uv.reshape(-1,2),Ff,head,0)
    # Rags under the last rib
    for i in range(5): t=.15+.17*i; a=bow(RIBS[-1],t)*X; l=rng.uniform(.05,.13); M.horn("head",a,a+V(m*.004,-l*.5,.004),a+V(m*.010,-l,-.006),.011,WEB[i%4],0,6,4,flat=.22,blunt=.05)
    side_="r" if m>0 else "l"
    for leg,x,z in FEET:
        for i,(a,d,r) in enumerate(TOES):
            a=np.radians(a); n=V(m*np.sin(a),0,-np.cos(a)); q=V(m*x,0,z)+n*(d+r*.10); M.horn(leg+side_+"4",q+V(0,.070,0),q+n*r*1.02+V(0,.066,0),q+n*r*1.42+V(0,.008,0),r*.90,NAIL[i%2],0,12,7,flat=1.06,blunt=.50)
def flags(P,N,off):
    # Which cell of light a spot belongs to, 1 at the shoulder to 4 on the thigh
    out=np.zeros(len(P))
    for i in range(4): a,c=almond(P,i,1.5); out[(np.hypot(a,c)<1.)&(np.abs(P[:,0])>PITS[i][5]-.12)&(off<1.5)]=i+1
    return out
M.finish("strider",bones,flags=flags,big=BIG)
print("EYES",[[round((x+.002)*BIG,3),round(y*BIG,3),round((z-.002)*BIG,3),round(r*BIG,3)] for x,y,z,r in EYES],"PITS",[[round(v*BIG,2) for v in (q[5],q[1],q[2])] for q in PITS])
