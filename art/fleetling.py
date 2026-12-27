import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# A grazer nobody would call a deer: no ears, antlers or nose. A swept-back crest of horn, eyes on
# turrets that see behind it, a comb of a mouth, a ribbed sail down the back, and stilts for legs.
# Run: blender -b --python art/fleetling.py -- <folder>, then art/bake_painted.gd
HIDE,HOOF,MAW='a98258','241a20','6d2f38'
bones=[["body",-1,[0,1.04,.2]],["chest",0,[0,1.08,-.18]],["neck",1,[0,1.14,-.36]],["neck2",2,[0,1.42,-.53]],["head",3,[0,1.66,-.62]],["jaw",4,[0,1.63,-.68]],
 ["tail1",0,[0,1.1,.46]],["tail2",6,[0,1.07,.76]],["tail3",7,[0,1.14,1.04]]]
for s,m in (("l",-1),("r",1)):
    n=len(bones); bones+=[["f%s1"%s,1,[m*.115,1.03,-.27]],["f%s2"%s,n,[m*.14,.73,-.11]],["f%s3"%s,n+1,[m*.13,.36,-.285]]]
    bones+=[["h%s1"%s,0,[m*.105,1.06,.28]],["h%s2"%s,n+3,[m*.15,.76,.12]],["h%s3"%s,n+4,[m*.14,.45,.47]],["f%s4"%s,n+2,[m*.13,.145,-.286]],["h%s4"%s,n+5,[m*.14,.145,.439]]]
names=[b[0] for b in bones]
EYE=(.074,1.706,-.692,.031); GAZE=V(.939,.05,-.344)

# ---- under the hide ----
B=Body()
# Deep keel of a chest, a waist you could close your hands around, then all haunch
B.ball("chest",(0,1.06,-.2),(.150,.195,.27),HIDE)
B.cone("chest",(0,1.03,-.39),(0,.915,-.13),.066,.074,HIDE,.10)
B.cone("body",(0,1.09,-.1),(0,1.11,.28),.158,.110,HIDE,.1)
B.ball("body",(0,1.1,.33),(.138,.145,.185),HIDE,.08)
B.cone("body",(0,.965,-.08),(0,1.035,.24),.098,.070,HIDE,.08)
for i in range(7):          # ribs under thin skin
    z=-.17+i*.052; lobe(B,"chest" if z<-.02 else "body",(.128-.004*i,1.15,z+.020),(.096-.006*i,.955+.012*i,z-.030),.0165,.8,HIDE,.024,pair=True)
lobe(B,"body",(.052,1.215,.20),(.045,1.225,.42),.030,.8,HIDE,.045,(0,1,0),True)
B.ball("body",(.096,1.165,.215),(.030,.036,.050),HIDE,.04,True)          # point of the hip
B.ball("body",(.070,1.13,.485),(.030,.044,.040),HIDE,.04,True)
# Front legs: shoulder blade, a short upper arm held against the ribs, forearm muscle down to a flat knee
lobe(B,"chest",(.080,1.225,-.165),(.125,1.0,-.325),.052,.62,HIDE,.035,pair=True)
lobe(B,"chest",(.100,1.17,-.115),(.130,.98,-.215),.042,.6,HIDE,.028,pair=True)
B.ball("f*1",(.112,.985,-.25),(.066,.140,.105),HIDE,.06,True)
B.cone("f*1",(.12,.95,-.24),(.14,.74,-.13),.074,.054,HIDE,.06,True)
lobe(B,"f*1",(.128,1.02,-.135),(.142,.72,-.082),.043,.75,HIDE,.024,pair=True)
lobe(B,"f*1",(.130,.96,-.315),(.143,.76,-.175),.040,.8,HIDE,.024,pair=True)
B.cone("f*2",(.14,.735,-.12),(.135,.56,-.19),.052,.038,HIDE,.04,True)
B.cone("f*2",(.135,.56,-.19),(.13,.37,-.275),.038,.026,HIDE,.035,True)
lobe(B,"f*2",(.146,.755,-.150),(.138,.50,-.235),.034,.8,HIDE,.018,pair=True)
lobe(B,"f*2",(.140,.745,-.088),(.133,.46,-.215),.028,.8,HIDE,.018,pair=True)
B.ball("f*3",(.13,.362,-.290),(.031,.042,.033),HIDE,.022,True); B.ball("f*3",(.13,.350,-.262),(.020,.026,.016),HIDE,.014,True)
# Back legs: a big haunch wrapping the thigh, a calf drawn out into a tendon, and a sharp hock
B.ball("body",(.080,1.1,.32),(.082,.125,.165),HIDE,.08,True)
B.ball("h*1",(.100,.99,.27),(.086,.185,.165),HIDE,.07,True)
B.cone("h*1",(.11,.98,.22),(.15,.78,.12),.110,.068,HIDE,.07,True)
B.cone("h*1",(.105,.98,.38),(.145,.75,.24),.082,.046,HIDE,.08,True)
lobe(B,"h*1",(.118,1.12,.20),(.160,.80,.105),.060,.62,HIDE,.028,pair=True)
lobe(B,"h*1",(.118,1.12,.34),(.158,.79,.185),.055,.62,HIDE,.024,pair=True)
lobe(B,"h*1",(.095,1.11,.45),(.150,.74,.275),.050,.68,HIDE,.024,pair=True)
B.cone("h*2",(.15,.765,.13),(.147,.61,.285),.068,.046,HIDE,.06,True)
B.cone("h*2",(.147,.61,.285),(.14,.46,.445),.043,.027,HIDE,.045,True)
lobe(B,"h*2",(.158,.755,.165),(.148,.545,.375),.044,.75,HIDE,.022,pair=True)
lobe(B,"h*2",(.152,.720,.250),(.144,.545,.415),.036,.8,HIDE,.020,pair=True)
B.cone("h*2",(.147,.63,.34),(.14,.485,.492),.021,.0125,HIDE,.020,True)
B.ball("h*3",(.14,.452,.470),(.030,.046,.036),HIDE,.024,True); B.ball("h*3",(.14,.474,.500),(.018,.026,.018),HIDE,.016,True)
# Shins, a knuckle, a short sloping pastern, and a split hoof: narrow at the top, flared and flat below
FEET=(("f",.13,.36,-.285,-.3),("h",.14,.45,.47,.425))
for leg,x,y,z,tz in FEET:
    b=leg+"*3"
    B.cone(b,(x,y,z),(x,.16,tz+.012),.0265,.0205,HIDE,.025,True)
    B.cone(b,(x,y-.04,z+.026),(x,.175,tz+.038),.0100,.0095,HIDE,.010,True)          # tendon standing off the bone
    B.ball(b,(x,.148,tz+.012),(.0275,.032,.030),HIDE,.02,True); B.ball(b,(x,.150,tz+.040),(.015,.018,.013),HIDE,.012,True)
    b=leg+"*4"
    B.cone(b,(x,.14,tz+.008),(x,.088,tz-.028),.0235,.0265,HIDE,.018,True)
    B.cone(b,(x,.074,tz-.036),(x,.022,tz-.052),.0315,.0440,HOOF,.006,True)
    B.ball(b,(x,.02,tz-.072),(.0355,.034,.05),HOOF,.012,True)
    B.block(b,(x,-.05,tz-.04),(.09,.054,.14),HOOF,.002,.004,True,cut=True)
    B.block(b,(x,.022,tz-.112),(.0034,.052,.052),HOOF,.001,.006,True,cut=True)
B.cone("neck",(0,1.12,-.31),(0,1.42,-.53),.112,.060,HIDE,.1)
B.cone("neck2",(0,1.42,-.53),(0,1.665,-.615),.060,.046,HIDE,.05)
lobe(B,"neck",(.058,1.15,-.30),(.026,1.50,-.545),.036,.8,HIDE,.024,pair=True)
lobe(B,"neck",(.036,1.06,-.43),(.024,1.46,-.590),.030,.8,HIDE,.020,pair=True)
# Head: narrow, tapering to a downturned scoop, with an eye turret either side
B.ball("head",(0,1.688,-.655),(.058,.058,.092),HIDE,.04)
B.cone("head",(0,1.676,-.71),(0,1.620,-.905),.046,.030,HIDE,.04)
B.cone("head",(0,1.704,-.73),(0,1.644,-.905),.020,.014,HIDE,.018)
B.cone("head",(0,1.712,-.705),(0,1.752,-.678),.036,.029,HIDE,.028)
lobe(B,"head",(.036,1.672,-.665),(.020,1.614,-.875),.024,.8,HIDE,.018,pair=True)
lobe(B,"head",(.038,1.705,-.590),(.034,1.640,-.690),.030,.7,HIDE,.020,pair=True)
B.cone("head",(0,1.622,-.895),(0,1.586,-.955),.0315,.0245,HIDE,.022)
B.ball("head",(EYE[0]-.003,EYE[1],EYE[2]+.001),(.0372,.0365,.0378),HIDE,.016,True)
lobe(B,"head",(.040,1.732,-.752),(.068,1.739,-.640),.0145,.9,HIDE,.024,(0,1,0),True)
def opening(m):
    # An almond between two lids, open toward where the eye looks. Behind the eyeball lies a shut lid, seen when the game hides the eye
    g=unit(GAZE)*V(m,1,1); a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a); c=V(EYE[0]*m,EYE[1],EYE[2])
    def f(p):
        q=p-c; u,v,w=q@a*m,q@b,q@g; v=v-.10*u; wide=np.hypot(u/.0285,v/np.where(v>0,.0165,.0190)); return np.maximum(np.maximum((wide-1)*.016,.008-w),.0258-np.linalg.norm(q,axis=-1))
    return f
for m in (1,-1): B.shapes.append(Made("head",opening(m),np.minimum(V(m*.03,1.66,-.75),V(m*.13,1.66,-.75)),np.maximum(V(m*.03,1.75,-.63),V(m*.13,1.75,-.63)),HIDE,.0045,True))
B.ball("head",(.0165,1.630,-.944),(.0052,.0125,.0085),HIDE,.006,True,cut=True)
B.cone("head",(0,1.590,-.76),(0,1.560,-.955),.020,.017,MAW,.010,cut=True)
B.cone("tail1",(0,1.13,.44),(0,1.07,.76),.064,.030,HIDE,.07)
B.cone("tail2",(0,1.07,.76),(0,1.14,1.04),.030,.018,HIDE,.03)
B.cone("tail3",(0,1.14,1.04),(0,1.27,1.24),.018,.008,HIDE,.02)
SOFT=lambda p:np.abs(p[:,0])
AX=unit(V(0,-.54,.31)); FRONT=V(0,-.498,-.867)
def throat(p): return (p-V(0,1.42,-.545))@FRONT          # metres forward of the middle of the neck
def zones(p):
    x,y,z=SOFT(p),p[:,1],p[:,2]; head=step(1.60,1.67,y+(-.62-z)*.35); neck=step(1.10,1.24,y)*step(-.27,-.38,z)*(1-head); leg=step(.96,.80,y); tail=step(.46,.56,z)*(1-leg)
    return head,neck,leg,tail,np.clip(1-head-neck-leg-tail,0,1)
def folds(p):
    x,y,z=SOFT(p),p[:,1],p[:,2]; w=noise(p,.07,3); head,neck,leg,tail,trunk=zones(p); h=0
    h=.0022*neck*step(-.02,.03,throat(p))*(np.abs(np.sin((p@AX)*88+2.6*w))-.5)
    for ky,kz,r in ((.36,-.285,.050),(.45,.47,.055),(.145,-.29,.035),(.145,.44,.035)): h=h+.0008*np.exp(-((y-ky)**2+(z-kz)**2)/(r*.7)**2)*np.sin((y-ky)*330+4*w)*step(.09,.10,y)
    for ky,kz,r in ((.73,-.10,.07),(.77,.13,.07)): h=h+.0024*np.exp(-((y-ky)**2+(z-kz)**2)/r**2)*np.sin((y-ky)*150-(z-kz)*60+3*w)
    d=np.sqrt((x-EYE[0])**2+(y-EYE[1])**2+(z-EYE[2])**2); h=h+.0011*np.cos((d-.040)*620)*step(.066,.050,d)*step(.036,.039,d)
    # Lines run back from the lips
    lip=head*step(-.76,-.82,z)*step(1.66,1.63,y); h=h+.0009*lip*np.sin((y+z*.36)*520+3*w)
    band=step(.088,.078,y)*step(.066,.072,y); return h+.0020*band+.0020*cloud(p,.06,9,2)*step(.1,.2,y)
LINES={"f":[V(.115,1.25,-.27),V(.115,1.0,-.27),V(.14,.73,-.11),V(.13,.36,-.285),V(.13,-.05,-.3)],"h":[V(.105,1.3,.28),V(.105,1.06,.28),V(.15,.76,.12),V(.14,.45,.47),V(.14,-.05,.44)]}
def hide_cut(p,n):
    who=weights(B,p,names,.02).argmax(1); right=(p[:,0]>0).astype(int); out=right+0; h=(p[:,1]+(-.62-p[:,2])*.35)>1.655; out[h]+=2; out[(who==4)&(p[:,1]>1.6)]=2+right[(who==4)&(p[:,1]>1.6)]
    maw=(p[:,2]<-.75)&(n[:,1]<-.5)&(np.abs(p[:,0])<.024)&(p[:,1]>1.55); out[maw]=16
    for k,leg in enumerate("fh"):
        for m,s in ((1,"r"),(-1,"l")):
            ids=[names.index(leg+s+str(j)) for j in (1,2,3,4)]; w=np.isin(who,ids); q=p[w]*V(m,1,1); L=LINES[leg]; y=q[:,1]; ax=np.interp(y,[a[1] for a in L[::-1]],[a[0] for a in L[::-1]]); sole=(n[w][:,1]<-.75)&(y<.02); inner=(q[:,0]-ax)<0; out[w]=4+k*6+(3 if m>0 else 0)+np.where(sole,2,inner)
    return out

# ---- colour of the coat ----
def rgb(h): return col(h)
def settle(pts,k=14):
    pts=np.array(pts,float); t=np.linspace(0,len(pts)-1,k); i=np.minimum(t.astype(int),len(pts)-2); u=(t-i)[:,None]; w=u*u*(3-2*u)*.5+u*.5; q=pts[i]*(1-w)+pts[i+1]*w; x=np.linspace(.35,.004,500); out=[]
    for a in q: d=B.dist(np.stack([x,x*0+a[1],x*0+a[2]],-1)); out.append(V(x[np.argmax(d<.004)] if (d<.004).any() else .004,a[1],a[2]))
    return np.array(out)
def strokes(p,lines):
    out=np.zeros(len(p)); rag=cloud(p,.030,21,3)*.34+cloud(p*V(1,.5,1),.006,22,2)*.26
    for pts,w in lines:
        near=np.flatnonzero(((p>pts.min(0)-w*2.5)&(p<pts.max(0)+w*2.5)).all(1)); q=p[near]; best=np.full(len(q),9.); total=len(pts)-1
        if not len(q): continue
        for i,(a,b) in enumerate(zip(pts,pts[1:])): ba=b-a; t=np.clip(((q-a)@ba)/(ba@ba+1e-9),0,1); s=(i+t)/total; best=np.minimum(best,np.linalg.norm(q-a-t[:,None]*ba,axis=1)/(w*((1-np.clip(s,0,1))**.75+.05)))
        out[near]=np.maximum(out[near],step(1.15,.65,best+rag[near]))
    return out
MARKS=[]
for i in range(8):          # thin pale stripes over the back and down the flank
    z=-.225+i*.086; b=[1.07,1.00,1.05,1.02,1.09,1.03,.96,1.02][i]; w=[.0085,.0095,.0085,.0100,.0085,.0095,.0085,.0100,.0090,.0080][i]; sl=[-.045,-.050,-.04,-.03,-.045,-.065,-.075,-.05][i]; MARKS.append((settle([(0,1.30,z+.034),(0,(1.24+b)/2+.02,z+.010),(0,b,z+sl)]),w))
WAY=[unit(V(0,.42,.91)),AX,V(0,-1,0),unit(V(0,.12,1)),unit(V(0,-.30,.95))]
def hair(p,size,seed,k=.12):
    # Noise drawn out along the way the coat lies on each part of the body
    q=p+.006*np.stack([noise(p,.045,seed+1),noise(p,.045,seed+2),noise(p,.045,seed+3)],1); out=np.zeros(len(p))
    for w,d in zip(zones(p),WAY):
        on=np.flatnonzero(w>.01)
        if len(on): a=q[on]; out[on]+=w[on]*noise(a-np.outer(a@d,d)*(1-k),size,seed)
    return out
def coat(p,n):
    x,y,z=SOFT(p),p[:,1],p[:,2]; head,neck,leg,tail,trunk=zones(p); lump=cloud(p,.05,30,3); rag=cloud(p,.018,31,3)
    fine=hair(p,.0036,40); lock=hair(p,.0085,50,.16); tuft=hair(p,.020,60,.25); fur=np.clip(.5+.55*fine+.55*lock+.25*tuft,0,1); thin=np.clip(head*step(-.70,-.82,z)+step(.60,.30,y),0,1)
    h=(.00055*fine+.0010*lock+.0008*tuft)*(1-.55*thin)
    # Tan, warmer above and pale underneath, down the throat and inside the legs
    C=over(rgb('75593c'),rgb('b0916b'),np.clip(.20+.75*fur,0,1)); C=over(C,rgb('84583a'),np.clip(cloud(p,.16,44,3)*.6+step(1.0,1.2,y)*.35,0,.6))
    under=trunk*step(1.02,.93,y+.02*lump+.012*rag)+neck*step(.012,.045,throat(p)+.012*rag); inner=leg*step(.105,.075,x)*step(.45,.6,y); C=over(C,over(rgb('a48b67'),rgb('dccaa5'),np.clip(.15+.85*fur,0,1)),np.clip(under+inner*.8,0,1)*.88)
    # Chestnut along the back, breaking into bars, with fawn's spots between them
    red=over(rgb('2f170f'),rgb('74432d'),np.clip(.1+.9*fur,0,1)); q3=np.stack([x,y,z],1); back=trunk*step(1.03,1.19,y+.050*rag+.035*lump+.020*tuft+np.where(z>.12,.02,0))+leg*0+tail*step(-.1,.25,n[:,1]+.4*rag)+neck*step(-.022,-.052,throat(p)+.012*rag); red_=np.clip(back,0,1)*(1-.8*under); C=over(C,red,red_)
    ridge_=trunk*step(.040,.012,x+.010*rag)*step(1.1,1.2,y); C=over(C,rgb('24120c'),ridge_*.6)
    s=cells(p,.047,70); size=.17+.15*np.clip((s[2]-.50)*2,0,1); spot=step(size+.06,size-.03,s[0]+.06*rag)*step(.50,.55,s[2])*np.clip(trunk*step(.98,1.04,y)*step(1.17,1.12,y)+leg*step(.84,.92,y)*step(.12,.16,z)*step(.10,.13,x),0,1); pale=np.clip(np.maximum(strokes(q3,MARKS)*trunk*step(-.75,.05,cloud(p*V(.5,1,1),.045,75,2))*.85,spot*.8),0,1)*(1-under); C=over(C,over(rgb('ab8f68'),rgb('e0cda8'),fur),pale*.74)
    # Dark stockings with a ragged top, worn at the joints
    top=np.where(z>.08,.58,.50); low=leg*step(top+.09,top-.07,y+.045*tuft+.030*rag); C=over(C,over(rgb('19120f'),rgb('3d2a26'),np.clip(.1+.8*fur,0,1)),low*.96)
    rub=(np.exp(-((y-.362)**2+(z+.312)**2)/.0011)+np.exp(-((y-.475)**2+(z-.508)**2)/.0010))*low; C=over(C,rgb('6d5a50'),np.clip(rub*(.5+.6*rag),0,.6))
    # Face: chestnut brow, pale cheek, bare dark muzzle, black lids
    brow=head*step(1.690,1.735,y+(-.72-z)*.30+.012*rag); C=over(C,red,brow*.9); cheek=head*step(1.680,1.655,y+(-.72-z)*.30)*step(-.88,-.84,z); C=over(C,over(rgb('a48b67'),rgb('d8c49d'),fur),cheek*.75)
    line=head*step(.0105,.0060,np.abs(y-(1.690+(z+.72)*.34)+.0025*rag))*step(-.90,-.86,z)*step(-.70,-.725,z); C=over(C,rgb('2a1812'),line*.85)
    a=cells(p,.0052,80); peb=1-np.exp(-(a[1]/.26)**1.3); nose=head*step(-.835,-.900,z+.030*rag+.012*lock); C=over(C,over(rgb('17100f'),rgb('4a3533'),np.clip(peb*(.65+.5*lump),0,1)),nose); h=h*(1-nose)+nose*.0008*peb
    maw=((x<.028)&(z<-.74)&(y<1.625)&(n[:,1]<-.35)).astype(float); C=over(C,over(rgb('361319'),rgb('66303a'),np.clip(.5+lump,0,1)),maw*.95)
    d=np.sqrt((x-EYE[0])**2+(y-EYE[1])**2+(z-EYE[2])**2); g=(np.stack([x,y,z],1)-V(*EYE[:3]))@unit(GAZE); q=np.stack([x,y,z],1)-V(*EYE[:3]); a_=unit(np.cross(V(0,1,0),unit(GAZE))); b_=np.cross(unit(GAZE),a_); u_,v_=q@a_,q@b_; al=np.hypot(u_/.0285,(v_-.10*u_)/.0178); lid=step(1.42,1.12,al)*step(-.004,.010,g); C=over(C,rgb('0f0b0c'),lid*.95); shut=lid*step(.0290,.0275,d); C=over(C,over(rgb('4a3020'),rgb('8a6646'),np.clip(.5+.6*lock,0,1)),shut); C=over(C,rgb('120b09'),shut*step(.0030,.0012,np.abs(v_+.004+.004*np.cos(u_*55)))); ring=step(2.05,1.75,al+.10*rag)*step(1.38,1.52,al)*step(-.004,.012,g)*step(.052,.046,d); C=over(C,rgb('d8c6a4'),ring*.45)
    hole=np.linalg.norm((np.stack([x,y,z],1)-V(.0165,1.630,-.944))/V(.0065,.0145,.011),axis=1); C=over(C,rgb('070505'),step(1.4,.8,hole))
    # Hooves: black horn in rings, worn pale at the rim, mud above
    hoof=step(.084,.078,y); grow=np.sin(y*430+3*noise(p,.03,90)); grain=cloud(p*V(1,.12,1),.005,91,3); H=over(rgb('17110f'),rgb('41342c'),np.clip(.40+.45*grain+.16*grow,0,1)); H=over(H,rgb('7b6856'),step(.026,.002,y)*(.45+.5*grain)); C=over(C,H,hoof); h=h*(1-hoof)+hoof*(.0005*grow+.0004*grain); band=step(.094,.086,y)*step(.074,.080,y); C=over(C,rgb('5a463a'),band*.45)
    mud=step(.22,.08,y)*(1-hoof)*np.clip(.5+rag,0,1); C=over(C,rgb('4b3b2c'),mud*.45)
    # Creases
    fold=np.clip(-folds(p)*420,0,1)*step(.09,.11,y)*np.where(y<.55,.4,1.); C=over(C,C*.45,fold*.55)
    rough=.80-.10*fur-nose*.32*peb+lid*.05-maw*.40-hoof*.28+.05*lump; return C,h,np.clip(rough,.24,.95),np.zeros(len(p))

# ---- the crest: ringed horn, flat as a rudder, with a swollen tip ----
PATH=np.array([V(*a)*(1-t)**3+V(*b)*3*t*(1-t)**2+V(*c)*3*t*t*(1-t)+V(*d)*t**3 for a,b,c,d in [((0,1.700,-.735),(0,1.86,-.62),(0,1.915,-.36),(0,1.838,-.205))] for t in np.linspace(0,1,25)]); RUN=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(PATH,axis=0),axis=1))]); RUN/=RUN[-1]
def along(p):
    d=np.linalg.norm(p[...,None,1:]-PATH[None,:,1:],axis=-1); k=np.clip(d.argmin(-1),1,23); D=unit(PATH[k+1]-PATH[k-1]); q=p-PATH[k]; s=(q*D).sum(-1); up=np.stack([0*D[...,0],-D[...,2],D[...,1]],-1); up*=np.sign(up[...,1:2]+1e-9); return RUN[k]+s*(RUN[k+1]-RUN[k-1])/np.linalg.norm(PATH[k+1]-PATH[k-1],axis=-1),(q*up).sum(-1)
def crest(p):
    sh=p.shape[:-1]; q=p.reshape(-1,3); u,v=along(q); t=np.clip(u,0,1); tall=np.interp(t,[0,.12,.3,.6,.80,.92,1.],[.026,.040,.040,.029,.027,.032,.022]); wide=np.interp(t,[0,.15,.4,.75,.92,1.],[.030,.034,.024,.0165,.0215,.015]); over_=np.maximum(np.abs(u-t)-0,0)*.62
    a=np.sqrt((q[:,0]/wide)**2+(v/tall)**2+(over_/.020)**2); keel=np.maximum(np.abs(q[:,0])*1.6+v-tall*1.22,0-1)            # a sharp upper edge
    return np.minimum((a-1)*np.minimum(wide,tall)*.8,9.).reshape(sh)
S=Body(); S.shapes.append(Made("head",crest,(-.06,1.64,-.80),(.06,1.95,-.14),HIDE,.004))
def rings(p):
    u,v=along(p); return u,v,np.sin(u*176+2.2*noise(p,.04,100)+.8*np.abs(p[:,0])*90)
def crest_fold(p): u,v,r=rings(p); return .0007*r*step(.02,.10,u)*step(.95,.55,u)+.0013*cloud(p,.03,101,3)
def crest_paint(p,n):
    u,v,r=rings(p); lump=cloud(p,.03,102,3); grain=cloud(p*V(1,1,.25),.0045,103,3); q=cells(p*V(1,.8,.5),.022,104); crack=step(.045,.012,q[1])*step(.2,.6,cloud(p,.05,105,2))*step(.80,.70,u)*step(.08,.16,u); C=over(rgb('2f1813'),rgb('663627'),np.clip(.40+.25*lump+.35*grain,0,1)); C=over(C,over(rgb('84502f'),rgb('bb8650'),np.clip(.5+.4*lump+.3*grain,0,1)),step(.50,.98,u+.04*lump)); C=over(C,rgb('dcb27a'),step(.90,1.,u+.03*grain)*.55)
    C=over(C,rgb('26100c'),np.clip(step(.1,-.7,r)*.42*step(.98,.55,u)+crack*.6+step(.12,.02,u)*.6,0,.9)); edge=step(.55,.95,v/np.interp(u,[0,.12,.6,.92,1.],[.026,.040,.029,.032,.022])); C=over(C,rgb('d09a62'),edge*.18); return C,.0004*grain-.0011*crack,np.clip(.46+.12*lump+.15*step(.1,-.7,r),.28,.8),np.zeros(len(p))
# ---- jaw ----
J=Body(); J.cone("jaw",(0,1.632,-.705),(0,1.586,-.875),.031,.0215,HIDE,.03); J.cone("jaw",(0,1.586,-.875),(0,1.566,-.928),.0215,.0165,HIDE,.02); J.cone("jaw",(0,1.622,-.77),(0,1.592,-.945),.013,.010,MAW,.008,cut=True)
def chin(p,n):
    C,h,rough,g=coat(p,n*V(1,.0,1)); wet=step(.35,.7,n[:,1])*step(-.735,-.76,p[:,2]); C=over(C,over(rgb('361319'),rgb('66303a'),np.clip(.5+cloud(p,.02,33,2),0,1)),wet); return C,h*(1-wet),np.clip(rough-wet*.3,.25,1),g

# ---- build ----
N0=int(os.environ.get("SHEET","2048")); TALL=.80
hidep=Part(B,.0038,26000,folds,coat,hide_cut,1.); hidep.denser={2:1.75,3:1.75,16:1.2,1:1.,0:1.}
crestp=Part(S,.0034,2600,crest_fold,crest_paint,lambda p,n:(p[:,0]>0).astype(int),1.7); jawp=Part(J,.0034,1100,None,chin,lambda p,n:(n[:,1]>.35).astype(int),1.7); crestp.wide=1.4
crestp.prune([hidep],.006); parts=[hidep,crestp,jawp]; flat=lay(parts,TALL); sheet=Sheet(N0); M=Animal(names)
def skull(w,P):
    w=w/w.sum(1,keepdims=True); k=step(1.655,1.700,P[:,1]+(-.60-P[:,2])*.35)*(P[:,1]>1.3); h=names.index("head"); w=w*(1-k)[:,None]; w[:,h]+=k; return w
for q,(P,N,U,F,_) in zip(parts,flat):
    N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T); w=skull(weights(q.body,P,names,.028),P) if q is hidep else weights(q.body,P,names,.012); w=w/w.sum(1,keepdims=True); keep=w[:,[k for k,n in enumerate(names) if n in("head","jaw") or n[-1] in "4" or n[-1]=="3" and n[0] in "fh"]].sum(1); M.add(P,N,U,F,w,1-step(.35,.65,keep) if q is hidep else 0,T=T)
say("skin painted")
WEB=[(i/4+.004,TALL+.006,.242,.120) for i in range(4)]; RIB=[(i/8+.004,TALL+.134,.117,.060) for i in range(4)]; BARB=[(.5+i/8+.004,TALL+.134,.117,.060) for i in range(4)]
def tile(t,wide,long,f): sheet.tile(int(t[0]*N0),int(t[1]*N0),int(t[2]*N0),int(t[3]*N0),wide,long,f)
for i in range(4):
    def web(u,v,i=i):
        p=np.stack([u*.10+i*1.3,v*.26,u*0+i],1); warp=.006*noise(p,.04,200+i); q=np.stack([p[:,0]+warp,p[:,1]*.17,p[:,2]],1); vein=step(.18,.02,ridge(q,.020,210+i)); hairs=step(.24,.03,ridge(q,.0072,220+i)); cross=step(.12,.02,ridge(np.stack([p[:,0]*.35,p[:,1]+warp*2,p[:,2]],1),.018,230+i)); lump=cloud(p,.035,240+i,3); fleck=cells(p*V(1,.7,1),.014,245+i); dot=step(.34,.22,fleck[0])*step(.55,.6,fleck[2])
        C=over(rgb('4d2016'),rgb('86412a'),np.clip(.40+.55*lump+.2*v,0,1)); C=over(C,over(rgb('a05528'),rgb('cc8a4a'),np.clip(.5+.6*lump,0,1)),step(.40,1.,v+.10*lump)*.85); C=over(C,rgb('3c140f'),dot*.60*step(1.,.55,v)); C=over(C,rgb('c8773c'),np.clip(vein*.55+hairs*.30,0,1)*.55); C=over(C,rgb('2f100d'),np.clip(cross*.35+step(.24,.0,v)*.75,0,.85)); C=over(C,rgb('ecc083'),step(.88,1.,v+.05*lump)*.6)
        return C,.0009*vein+.0004*hairs-.0007*cross+.0005*lump,np.clip(.56+.1*lump,.35,.85)
    tile(WEB[i],.10,.26,web)
    def rib(u,v,i=i):
        g=u*2*np.pi; p=np.stack([np.cos(g)*.008+i*2.,v*.30,np.sin(g)*.008],1); f=cloud(p*V(1,.10,1),.004,270+i,3); lump=cloud(p,.02,275+i,3); C=over(rgb('54210f'),rgb('8a4526'),np.clip(.45+.4*f+.4*lump,0,1)); C=over(C,rgb('dba768'),step(.45,1.,v)*.80); C=over(C,rgb('2c110c'),step(.20,.0,v)*.7); return C,.0005*f+.0005*lump,np.clip(.50+.1*lump,.35,.8)
    tile(RIB[i],.05,.30,rib)
    def barb(u,v,i=i):
        g=u*2*np.pi; p=np.stack([np.cos(g)*.005+i*2.,v*.08,np.sin(g)*.005],1); f=cloud(p*V(1,.12,1),.0022,280+i,3); C=over(rgb('241614'),rgb('4d3530'),np.clip(.45+.5*f,0,1)); C=over(C,rgb('b49a78'),step(.35,1.,v)*.75); return C,.0002*f,np.clip(.42+.1*f,.3,.7)
    tile(BARB[i],.03,.08,barb)
sheet.save("fleetling")

# ---- the sail: ribs with skin stretched between them, hanging slack and torn at the edge ----
def back(z): y=np.linspace(1.42,.9,1101); d=B.dist(np.stack([y*0,y,y*0+z],-1)); return y[np.argmax(d<0)]
RIBS=[]; HIGH=(.075,.125,.170,.215,.252,.278,.292,.290,.265,.222,.165,.100); K=len(HIGH); top=[]
for t in np.linspace(.02,.27,7): c=V(0,1.42,-.53)+AX*t; line=c-FRONT*np.linspace(.20,.0,500)[:,None]; top.append(line[np.argmax(B.dist(line)<0)])
top+=[V(0,back(z),z) for z in np.linspace(-.13,.46,16)]; top=np.array(top); far=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(top,axis=0),axis=1))])
for i,l in enumerate(HIGH):
    a=far[-1]*i/(K-1); root=V(0,np.interp(a,far,top[:,1])-.012,np.interp(a,far,top[:,2])); up=unit(V(0,np.interp(i,[0,4],[.55,.88]),np.interp(i,[0,4],[.84,.50]))); RIBS.append((root,root+up*l*.62+V(0,.012,-.012),root+up*l+V(0,-.010,.030)))
def bow(q,t): a,b,c=q[:3]; t=np.asarray(t)[...,None]; return a*(1-t)**2+b*2*t*(1-t)+c*t*t
for i,q in enumerate(RIBS): W=weights(B,q[0][None],names,.03)[0]; W=W/W.sum(); M.horn(W,q[0],q[1],q[2],.0072,RIB[i%4],2,6,7,blunt=.16)
for i,(A,D) in enumerate(zip(RIBS,RIBS[1:])):
    wa,wd=(weights(B,q[0][None],names,.03)[0] for q in (A,D)); wa,wd=wa/wa.sum(),wd/wd.sum(); nw,nt=11,8; w=np.linspace(0,1,nw); jag=rng.uniform(-.045,.02,nw)-np.where(rng.random(nw)<.20,rng.uniform(.03,.14,nw),0); jag[[0,-1]]=0; end=.955-.20*np.sin(np.pi*w)**.8+jag; u=np.linspace(0,1,nt)[:,None]*end[None]; g=bow(A,u)*(1-w[None,:,None])+bow(D,u)*w[None,:,None]
    g[...,0]+=(.0085*np.sin(np.pi*w)[None]*np.sin(np.pi*np.clip(u,0,1)*.9)*(1 if i%2 else -1)+.0022*np.sin(w*19+i)[None]*u); s=WEB[i%4]; uv=np.stack([s[0]+s[2]*(.03+.94*np.broadcast_to(w,u.shape)),s[1]+s[3]*(.02+.96*u)],-1); no=unit(np.cross(np.gradient(g,axis=1),np.gradient(g,axis=0))); Q=[]; W=(wa*(1-w[:,None])+wd*w[:,None])[None].repeat(nt,0).reshape(-1,len(names))
    for r in range(nt-1):
        for c in range(nw-1): k=r*nw+c; Q+=[[k,k+1,k+nw],[k+1,k+nw+1,k+nw]]
    for sgn in (1,-1): Pp=(g+no*sgn*.0011).reshape(-1,3); Nn=(no*sgn).reshape(-1,3); Ff=np.array(Q); c=np.cross(Pp[Ff[:,1]]-Pp[Ff[:,0]],Pp[Ff[:,2]]-Pp[Ff[:,0]]); bad=np.einsum('ij,ij->i',c,Nn[Ff].sum(1))<0; Ff[bad]=Ff[bad][:,::-1]; M.add(Pp,Nn,uv.reshape(-1,2),Ff,W,2)
# A flag of the same skin at the end of the tail
for t in range(6): a=V(0,1.155+.022*t,1.065+.034*t); M.horn("tail3",a,a+V(0,.035+.014*t,.05+.012*t),a+V(rng.normal(0,.008),.050+.018*t,.13+.024*t),.0125,WEB[t%4],0,6,6,flat=.22,blunt=.06)
# Feeding comb round the lip, and two pairs of feelers
for m in (1,-1):
    for i in range(13): u=i/12; a=V(m*(.003+.0245*u),1.5745+.030*u,-.968+.110*u); M.horn("head",a,a+V(m*.003,-.012,-.004),a+V(m*.001,-.024-.004*(i%2),.001),.0036,BARB[i%4],0,5,4,blunt=.2)
    M.horn("head",(m*.024,1.598,-.915),(m*.052,1.580,-.968),(m*.066,1.528,-.985),.0040,BARB[0],0,6,7,blunt=.25); M.horn("head",(m*.030,1.612,-.860),(m*.066,1.594,-.905),(m*.086,1.545,-.925),.0040,BARB[1],0,6,7,blunt=.25)
M.finish("fleetling",bones,near=.05,reach=.40)
