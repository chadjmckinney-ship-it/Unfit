import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from painted import *
# A stubborn little digger under a roof of slate: barrel body, stub legs with shovel claws, a blunt
# wedge of a face. Makes three models that share one look: it standing, it rolled into a ball, and the
# guard made of its shell.
# Run: blender -b --python art/shardback.py -- <folder> [which one], then art/bake_painted.gd
HIDE,PALE,DUSK,NOSE,MAW='a08262','cbb491','7a6049','4a3733','6b3034'
WHICH=[a for a in sys.argv[sys.argv.index("--")+2:]] if "--" in sys.argv else []
want=lambda n:not WHICH or n in WHICH
SOFT=lambda p:np.abs(p[:,0])
def rgb(h): return col(h)

# ---- slate ----
# bd is how far a point is from the skin, u runs back along the animal and v out from its spine, in metres.
# Each plate starts under the one before it and lifts toward its broken back edge.
TUCK=.05     # how far each plate runs in under the one ahead of it
def wave(a,b,s): return np.sin(a*61+s*3.1)*np.sin(b*53-s*1.7)+.5*np.sin(a*131+b*97+s*5.3)
class Slate:
    def __init__(s,coords,edges,rows,lo,hi,lift=(.085,.062,.045,.03),seed=3,off=lambda k,j:False,tame=lambda k:1.):
        s.bone,s.tone,s.k,s.cut='body',col('7b6e61'),.0001,False
        s.coords,s.lo,s.hi=coords,V(*lo),V(*hi); s.plates=[]
        r=np.random.default_rng(seed)
        for k,(a,b) in enumerate(zip(edges,edges[1:])):
            row=[w*r.uniform(.86,1.14) for w in rows]
            for j,(v0,v1) in enumerate([(-row[0],row[0])]+[(x,y) for x,y in zip(row,row[1:])]):
                for m in ((1,) if j==0 else (1,-1)):
                    q=r.uniform(-1,1,8)
                    if off(k,j): continue
                    mid=(v0+v1)/2; cut=[]
                    # Two broken corners each, at their own angles
                    for c in range(2):
                        t=(c*np.pi+.55*np.pi/2+q[c]*.45) if q[2]>0 else (c*np.pi+1.2*np.pi/2+q[c]*.45)
                        cut.append((np.cos(t),np.sin(t),.5*(v1-v0)*abs(np.cos(t))+.5*(b-a)*abs(np.sin(t))-.011-.009*abs(q[3+c])))
                    s.plates.append((k,j,m,v0,v1,a+.006*q[5],b+.02*q[6]+.012,lift[j]*(1+.22*q[7])*tame(k),mid,cut,q))
        s.list()
    def list(s): s.ahead=np.array([q[5] for q in s.plates]); s.way=np.array([q[10][:6] for q in s.plates])
    def only(s,keep):
        # The plates of some rows alone, as a solid of their own
        import copy; o=copy.copy(s); o.plates=[q for q in s.plates if keep(q[0])]; o.list(); return o
    def each(s,p):
        bd,u,v=s.coords(p); best=np.full(u.shape,1.); who=np.full(u.shape,-1); edge=np.zeros(u.shape); high=np.zeros(u.shape)
        for i,(k,j,m,v0,v1,a,b,rise,mid,cut,q) in enumerate(s.plates):
            on=np.flatnonzero(((u>a-.06)&(u<b+.05)&(v*m>v0-.05)&(v*m<v1+.05)).ravel())
            if not len(on): continue
            U,W,H=u.ravel()[on],v.ravel()[on]*m,bd.ravel()[on]
            jag=.0026*wave(U*.55,W*.55,i)+.0011*wave(U*2.1,W*2.3,i+4)
            e=np.maximum.reduce([v0-(.014 if j else -.0)-W,W-v1,a-TUCK-U,U-b])+jag
            for c,n,o in cut: e=np.maximum(e,(W-mid)*c+(U-(a+b)/2)*n-o-.012+jag)
            t=np.clip((U-a+TUCK)/(b-a+TUCK),0,1)
            # Split into leaves: each sits further in from the edge than the one under it
            leaf=.0065*(np.clip((-e-.005)*420,0,1)+np.clip((-e-.017-.006*q[3]+.004*wave(U*.9,W*.8,i+2))*420,0,1)+np.clip((-e-.031-.008*q[4]+.006*wave(U*.7,W*.9,i+7))*420,0,1)*(j<2))
            tilt=rise*t**1.25+.10*q[2]*(W-mid)*t-.012
            top=tilt+leaf+.0012*wave(U*1.7,W*1.4,i+9)
            d=np.maximum.reduce([e,H-top,tilt-.02-H])*.85
            f=best.ravel(); less=d<f[on]
            for full,val in ((f,d),(who.ravel(),np.full(len(on),i)),(edge.ravel(),e),(high.ravel(),H-tilt)): full[on[less]]=val[less]
        return best,who,edge,high
    def d(s,p): return s.each(p)[0]
    def rock(s,p,n):
        d,who,edge,high=spread(s.each,p); bd,u,v=spread(s.coords,p); k=np.maximum(who,0); r=np.random.default_rng(5); w=s.way[k]
        # Cleaved slate: long splits running back along each plate, layers showing at every broken edge
        turn=.35*w[:,0]; q=np.stack([(v*np.cos(turn)+u*np.sin(turn)),(u*np.cos(turn)-v*np.sin(turn)),bd*.6+k*.731],1); bend=.010*noise(q,.07,300); z=np.stack([q[:,0]+bend,q[:,1]*.22,q[:,2]],1)
        a=step(0,.060,ridge(z,.026,310)); b=step(0,.09,ridge(z,.0100,320)); lump=cloud(q,.035,340,3); patch=cloud(q,.075,350,3); grit=cloud(q,.0050,360,2)
        # Shivered into flakes, each at its own height, big ones broken again into small
        jog=.0035*np.stack([noise(q,.010,371),noise(q,.010,372),noise(q,.010,373)],1); f1=cells((q+jog)*V(1,.62,1),.040,370); f2=cells((q+jog*.6)*V(1,.70,1),.0165,375); lip=step(.012,.055,f1[1]); lip2=step(.015,.10,f2[1]); up1=f1[2]*(.35+.65*lip); up2=f2[2]*(.4+.6*lip2)
        side=step(.22,.75,1-np.abs(np.einsum('ij,ij->i',n,s.up(p)))); layer=.5+.5*np.sin(bd*1500+2.2*noise(q,.018,390)+k*2.1); rim=step(-.010,-.001,edge)
        h=.0030*up1+.0013*up2+.0006*a+.0004*b+.0009*lump+.00030*grit+side*.0010*layer
        light=r.uniform(.82,1.20,len(s.plates))[k]; C=over(rgb('45444a'),rgb('817f80'),np.clip(.30+.30*lump+.18*patch+.18*grit+.26*f1[2]+.14*f2[2],0,1))*light[:,None]; C=over(C,rgb('66553f'),np.clip(patch*.9,0,1)*.42)
        C=over(C,over(rgb('3b3836'),rgb('9d9587'),layer),side*.65); C=over(C,rgb('b1aa9d'),np.clip(rim*(.45+.7*grit)*(1-side*.5),0,.75)); chalk=(step(.10,.055,f1[1])*step(.02,.05,f1[1])*.7+step(.16,.11,f2[1])*step(.05,.09,f2[1])*.4)*step(-.3,.4,grit+lump); C=over(C,rgb('a9a49a'),np.clip(chalk,0,1)*.45)
        C=over(C,rgb('151312'),np.clip((1-lip)*.60+(1-lip2)*.30+(1-a)*.28+(1-b)*.14,0,.88))
        # Crusts of lichen in rosettes, and moss where dirt gathers under the plate ahead
        seat=np.clip((u-s.ahead[k]),-.05,.3); wet=step(.050,.004,seat+.012*lump); moss=np.clip(wet*step(-.35,.45,cloud(q,.030,400,3)+.25*grit),0,1)*(1-side*.6); tuft=cells(p,.0042,405); C=over(C,over(rgb('1f240f'),rgb('5d6a2a'),np.clip(.9-tuft[0]*1.1+.3*lump,0,1)),moss*.90); h=h+moss*.0014*(1-tuft[0])
        for size,seed,tone1,tone2,much in ((.044,410,'6f5a20','b3902f',.66),(.030,420,'6c7060','959880',.72),(.020,430,'7d4a24','a8692e',.88)):
            f=cells(p+.004*np.stack([noise(p,.012,seed+1),noise(p,.012,seed+2),noise(p,.012,seed+3)],1),size,seed); big=.10+.30*np.clip((f[2]-much)*4,0,1); on=step(big,big-.07,f[0]+.05*grit)*step(much,much+.03,f[2])*step(.05,.45,cloud(p,.13,seed+5,2))*(1-side*.5); crumb=cells(p,.0050,seed+7); C=over(C,over(rgb(tone1),rgb(tone2),np.clip(1.-crumb[0]*.9+.25*step(big-.14,big-.02,f[0]),0,1)),on*.78*(1-moss)); h=h+on*.0008*(1-crumb[0])
        deep=step(.030,-.012,high)*(1-rim)*.0; C=over(C,rgb('17130f'),deep); return C,h,np.clip(.76-.10*lip*lip2*(.5+grit)+.14*moss-.04*side,.45,.95),np.zeros(len(p))
    def up(s,p):
        e=.004; return unit(spread(lambda q:np.stack([s.coords(q+V(*x)*e)[0]-s.coords(q-V(*x)*e)[0] for x in ((1,0,0),(0,1,0),(0,0,1))],-1),p))
    def piece(s,p,n): return np.maximum(spread(s.each,p)[1],0)*2+(np.einsum('ij,ij->i',n,s.up(p))<-.15)
    def hush(s,part): part.denser={2*i+1:.4 for i in range(len(s.plates))}; part.even=True; return part

# ---- hide: thick, pebbled, creased at every fold ----
def hide(p,body,dirt=None,smooth=None):
    base=spread(lambda q:tones(body,q,.022),p); q=p+.006*np.stack([noise(p,.03,1),noise(p,.03,2),noise(p,.03,3)],1); lump=cloud(p,.035,30,3); rag=cloud(p,.012,31,3); some=step(-.25,.55,cloud(p,.08,32,2)); smooth=np.zeros(len(p)) if smooth is None else smooth
    big=1-(1-step(0,.16,ridge(q,.036,11)))*some; mid=step(0,.20,ridge(q,.0165,12)); a=cells(q,.0088,13); peb=1-np.exp(-(a[1]/.26)**1.3); b=cells(q,.0046,14); fine=1-np.exp(-(b[1]/.30)**1.3); wart=cells(p,.030,15); knob=step(.30,.08,wart[0])*step(.70,.76,wart[2])*(1-smooth)
    h=.0015*big+.0010*mid+(.0012*peb+.0005*fine)*(1-.6*smooth)+.0016*knob+.0007*lump
    C=base*(.80+.34*np.clip(.5+.6*lump,0,1)+.10*rag)[:,None]; C=over(C,base*V(1.30,1.24,1.14)+V(.014,.012,.010),np.clip(peb*mid*(.4+.7*lump),0,1)*.60); C=over(C,rgb('6d4a3a'),np.clip(cloud(p,.09,33,3)-.15,0,1)*.30); C=over(C,rgb('c0a17c'),knob*.35)
    deep=(1-big)*.62+(1-mid)*.50+(1-peb)*.42*(1-.5*smooth)+(1-fine)*.10; C=over(C,base*V(.20,.16,.14),np.clip(deep*.80,0,.80))
    if dirt is not None: C=over(C,over(rgb('33271c'),rgb('5e4a34'),np.clip(.5+rag,0,1)),np.clip(dirt*(1+.5*rag+.4*(1-mid)),0,1)*.75)
    return C,h,np.clip(.74+.14*deep-.10*peb*mid,.4,.95),lump,rag
def flesh(C,rough,on,p): return over(C,over(rgb('35141a'),rgb('6b343c'),np.clip(.5+cloud(p,.02,40,2),0,1)),on),rough-.30*on
def horned(M,at,pts,r,tile,sides=9,rings=7,blunt=.10,tint=(1,1,1)): M.horn(at,*pts,r,tile,0,sides,rings,tint,.9,blunt)
def strips(sheet,N0,top):
    # Claw and tusk, wrapped strips along the bottom of the sheet
    CL=[(i/8+.004,top+.004,.117,.112) for i in range(4)]; TU=[(.5+i/8+.004,top+.004,.117,.112) for i in range(4)]
    for i in range(4):
        def claw(u,v,i=i):
            g=u*2*np.pi; p=np.stack([np.cos(g)*.014+i*2.,v*.09,np.sin(g)*.014],1); f=cloud(p*V(1,.10,1),.0036,500+i,3); lump=cloud(p,.015,505+i,3); ring=np.sin(v*34+2*noise(p,.02,510)); C=over(rgb('2b221c'),rgb('5f5042'),np.clip(.42+.45*f+.35*lump,0,1)); C=over(C,rgb('9b8a74'),step(.50,1.,v)*.75); C=over(C,rgb('1b1411'),step(.22,.0,v)*.8); chip=step(.05,.012,cells(p*V(1,.4,1),.013,515+i)[1])*step(0,.4,lump); C=over(C,rgb('15100d'),chip*.6); return C,.0004*f+.0004*ring*(1-v)-.0007*chip,np.clip(.48+.12*lump,.3,.8)
        sheet.tile(int(CL[i][0]*N0),int(CL[i][1]*N0),int(CL[i][2]*N0),int(CL[i][3]*N0),.08,.09,claw)
        def tusk(u,v,i=i):
            g=u*2*np.pi; p=np.stack([np.cos(g)*.014+i*2.,v*.12,np.sin(g)*.014],1); f=cloud(p*V(1,.08,1),.0034,520+i,3); lump=cloud(p,.018,525+i,3); C=over(rgb('a8926b'),rgb('dccdab'),np.clip(.50+.35*f+.4*lump,0,1)); C=over(C,rgb('5b4327'),np.clip(step(.42,.0,v)*.85+.25*step(.2,.6,-lump),0,.9)); cr=step(.045,.010,cells(p*V(1,.25,1),.016,530+i)[1])*step(-.1,.4,lump); C=over(C,rgb('4a3520'),cr*.55); return C,.0003*f-.0004*cr,np.clip(.36+.12*lump,.22,.6)
        sheet.tile(int(TU[i][0]*N0),int(TU[i][1]*N0),int(TU[i][2]*N0),int(TU[i][3]*N0),.08,.12,tusk)
    return CL,TU
TOP=.875

# ---- standing ----
def standing():
    bones=[["body",-1,[0,.34,.2]],["chest",0,[0,.35,-.06]],["neck",1,[0,.35,-.3]],["head",2,[0,.325,-.43]],["jaw",3,[0,.265,-.47]],
     ["tail1",0,[0,.35,.37]],["tail2",5,[0,.3,.44]],["tail3",6,[0,.25,.49]]]
    for s,m in (("l",-1),("r",1)):
        n=len(bones); bones+=[["f%s1"%s,1,[m*.165,.345,-.2]],["f%s2"%s,n,[m*.2,.205,-.135]],["f%s3"%s,n+1,[m*.195,.085,-.2]]]
        bones+=[["h%s1"%s,0,[m*.13,.32,.22]],["h%s2"%s,n+3,[m*.185,.2,.125]],["h%s3"%s,n+4,[m*.175,.1,.265]]]
    names=[b[0] for b in bones]; EYE=(.0835,.350,-.5665); BALL=.0250; GAZE=unit(V(.80,.16,-.58))
    B=Body()
    B.ball("chest",(0,.355,-.14),(.205,.185,.23),HIDE,.07)
    B.ball("body",(0,.375,.05),(.21,.2,.26),HIDE,.07)
    B.ball("body",(0,.345,.23),(.19,.18,.175),HIDE,.06)
    B.cone("chest",(0,.265,-.2),(0,.25,.02),.125,.135,PALE,.05)
    B.cone("body",(0,.25,-.02),(0,.265,.24),.135,.12,PALE,.05)
    # Front legs do the digging: heavy shoulders, forearms like posts, wide hands
    B.ball("f*1",(.155,.31,-.2),(.085,.12,.105),HIDE,.045,True)
    B.cone("f*1",(.165,.3,-.19),(.2,.205,-.14),.088,.080,HIDE,.04,True)
    lobe(B,"f*1",(.180,.36,-.150),(.225,.19,-.105),.052,.8,HIDE,.020,pair=True)
    B.cone("f*2",(.2,.2,-.14),(.195,.09,-.2),.080,.066,DUSK,.03,True)
    lobe(B,"f*2",(.235,.225,-.165),(.215,.085,-.215),.046,.8,DUSK,.018,pair=True)
    lobe(B,"f*2",(.195,.205,-.205),(.190,.090,-.245),.040,.8,DUSK,.018,pair=True)
    B.ball("f*3",(.197,.050,-.235),(.068,.044,.076),DUSK,.026,True)
    for i in (-1,0,1): B.cone("f*3",(.197+i*.026,.060,-.250),(.197+i*.042,.043,-.302+.012*abs(i)),.026,.0255,DUSK,.010,True)
    B.ball("h*1",(.118,.285,.215),(.085,.125,.125),HIDE,.045,True)
    B.cone("h*1",(.14,.28,.2),(.182,.2,.14),.094,.078,HIDE,.035,True)
    lobe(B,"h*1",(.165,.345,.245),(.205,.185,.165),.055,.75,HIDE,.020,pair=True)
    B.cone("h*2",(.182,.195,.14),(.175,.1,.25),.072,.053,DUSK,.03,True)
    B.ball("h*3",(.176,.042,.2),(.054,.040,.086),DUSK,.024,True)
    B.cone("h*3",(.175,.1,.26),(.176,.045,.235),.042,.043,DUSK,.025,True)
    for i in (-1,0,1): B.cone("h*3",(.176+i*.022,.050,.165),(.176+i*.034,.036,.118+.010*abs(i)),.021,.0205,DUSK,.009,True)
    # A neck like a bag, with folds, then a wedge of a head carried low
    B.cone("neck",(0,.34,-.28),(0,.325,-.44),.146,.114,HIDE,.05)
    for i,(y,z,r) in enumerate(((.318,-.318,.146),(.308,-.360,.137),(.302,-.402,.126))): B.ball("neck",(0,y,z),(r,r*.97,.021),HIDE,.012)
    B.ball("head",(0,.332,-.48),(.126,.113,.113),HIDE,.035)
    B.cone("head",(.036,.32,-.5),(.034,.27,-.64),.088,.060,HIDE,.04,True)
    lobe(B,"head",(.092,.318,-.440),(.070,.246,-.560),.042,.85,HIDE,.020,pair=True)
    lobe(B,"head",(.060,.300,-.520),(.050,.262,-.665),.040,.9,HIDE,.018,pair=True)
    B.cone("head",(0,.372,-.560),(0,.318,-.670),.034,.026,HIDE,.025)
    B.cone("head",(.034,.292,-.655),(.026,.262,-.688),.053,.041,NOSE,.018,True)
    B.ball("head",(EYE[0]-.004,EYE[1],EYE[2]+.002),(.0300,.0292,.0305),HIDE,.014,True)
    lobe(B,"head",(.058,.381,-.602),(.114,.378,-.520),.0150,.9,HIDE,.014,(0,1,0),True)
    lobe(B,"head",(.064,.324,-.598),(.106,.322,-.530),.0095,.9,HIDE,.012,(0,1,0),True)
    def opening(m):
        g=GAZE*V(m,1,1); a=unit(np.cross(V(0,1,0),g)); b=np.cross(g,a); c=V(EYE[0]*m,EYE[1],EYE[2])
        def f(p):
            q=p-c; u,v,w=q@a*m,q@b,q@g; return np.maximum(np.maximum((np.hypot(u/.0238,v/np.where(v>0,.0168,.0186))-1)*.014,.005-w),.0205-np.linalg.norm(q,axis=-1))
        return f
    for m in (1,-1): B.shapes.append(Made("head",opening(m),np.minimum(V(m*.055,.31,-.62),V(m*.135,.31,-.62)),np.maximum(V(m*.055,.40,-.52),V(m*.135,.40,-.52)),HIDE,.004,True))
    B.ball("head",(.030,.273,-.732),(.0125,.0100,.022),'1c1210',.007,True,cut=True)
    B.ball("head",(0,.222,-.56),(.055,.022,.12),MAW,.02,cut=True)
    B.cone("tail1",(0,.35,.36),(0,.3,.44),.098,.060,HIDE,.045)
    B.cone("tail2",(0,.3,.44),(0,.25,.49),.060,.041,DUSK,.025)
    B.cone("tail3",(0,.25,.49),(0,.215,.52),.041,.025,DUSK,.018)
    J=Body(); J.cone("jaw",(0,.258,-.46),(0,.21,-.61),.078,.054,PALE,.04); J.ball("jaw",(0,.207,-.62),(.062,.034,.036),HIDE,.03)
    J.ball("jaw",(.052,.222,-.598),(.026,.024,.030),HIDE,.012,True)
    trunk=Body(); trunk.shapes=[q for q in B.shapes if q.bone in ("body","chest","neck","tail1") or q.bone[2:]=="1"]
    def back(p):
        lead=np.abs(p[...,0])*.22; return trunk.dist(p),p[...,2]-lead,np.arctan2(p[...,0],p[...,1]-.27)*.215
    skull_=Body(); skull_.shapes=[q for q in B.shapes if q.bone=="head" and not q.cut and not (isinstance(q,Lobe) and q.a[1]>.37)]
    def crown(p): return skull_.dist(p),p[...,2]+np.abs(p[...,0])*.1,p[...,0]*1.05
    EDGE=[-.365,-.255,-.125,.01,.145,.275,.385,.465]
    S=Slate(back,EDGE,(.1,.225,.34,.42),(-.36,.1,-.45),(.36,.72,.6),(.09,.068,.05,.035),tame=lambda k:.62 if k==0 else 1.,off=lambda k,j:(k in (0,6) and j>1) or (k in (1,5) and j>2))
    K=Slate(crown,[-.6,-.51,-.4],(.062,.13),(-.2,.3,-.66),(.2,.55,-.33),(.034,.03),seed=8,off=lambda k,j:k==0 and j==1)
    def folds(p):
        x,y,z=SOFT(p),p[:,1],p[:,2]; w=noise(p,.05,3); h=.0034*np.sin(y*150+14*np.sin(z*9)+z*30)*np.exp(-((y-.2)/.075)**2)*step(-.10,-.05,z)*step(.12,.07,z)*step(.23,.20,x)
        for ky,kz,r in ((.205,-.12,.05),(.085,-.20,.035),(.20,.13,.045),(.085,.25,.030)): h=h+.0011*np.exp(-((y-ky)**2+(z-kz)**2)/r**2)*np.sin((y-ky)*230+7*w)*step(.12,.16,x)
        d=np.sqrt((x-EYE[0])**2+(y-EYE[1])**2+(z-EYE[2])**2); h=h+.0010*np.cos((d-.0325)*620)*step(.056,.043,d)*step(.029,.0315,d)
        snout=step(-.60,-.655,z)*step(.25,.28,y); return h+.0011*snout*np.sin(z*330+3*w)*step(-.70,-.68,z)+.0024*cloud(p,.05,9,2)
    def under(p): _,u,v=spread(back,p); return step(-.350,-.325,u)*step(.45,.42,u)*step(.33,.30,np.abs(v))*(p[:,1]>.2)
    def coat(p,n):
        x,y,z=SOFT(p),p[:,1],p[:,2]; dirt=step(.17,.03,y); C,h,rough,lump,rag=hide(p,B,dirt); C=over(C,rgb('1b130e'),under(p)*.72)
        nose=step(-.690,-.712,z+.006*rag)*step(.245,.262,y); a=cells(p,.0062,44); peb=1-np.exp(-(a[1]/.26)**1.3); C=over(C,over(rgb('1a1110'),rgb('4c3733'),np.clip(peb*(.7+.5*lump),0,1)),nose*.9); rough=rough-nose*.34*peb
        C,rough=flesh(C,rough,((y<.262)&(z<-.52)&(z>-.700)&(n[:,1]<-.62)&(x<.054)).astype(float),p)
        cheek=np.exp(-((x-.085)**2+(y-.275)**2+(z+.545)**2)/.0016); C=over(C,rgb('c2a57f'),cheek*.35)
        hole=np.linalg.norm((np.stack([x,y,z],1)-V(.030,.273,-.732))/V(.0145,.0120,.024),axis=1); C=over(C,rgb('0a0606'),step(1.25,.85,hole)); rough=rough+step(1.35,.95,hole)*.5; h=h*step(.8,1.3,hole)
        q=np.stack([x,y,z],1)-V(*EYE); g=q@GAZE; a_=unit(np.cross(V(0,1,0),GAZE)); b_=np.cross(GAZE,a_); u_,v_=q@a_,q@b_; d=np.linalg.norm(q,axis=1); al=np.hypot(u_/.0238,v_/.0176); lid=step(1.40,1.12,al)*step(-.004,.008,g)*step(.0365,.0315,d); C=over(C,rgb('0e0908'),lid*.95); shut=lid*step(.0232,.0216,d); C=over(C,over(rgb('4a3424'),rgb('86684a'),np.clip(.5+lump,0,1)),shut); C=over(C,rgb('100a08'),shut*step(.0024,.0010,np.abs(v_+.003+.003*np.cos(u_*75))))
        return C,h,np.clip(rough+lid*.05,.25,.95),np.zeros(len(p))
    def chin(p,n): C,h,rough,lump,rag=hide(p,J,None,np.ones(len(p))*.5); C,rough=flesh(C,rough,step(.35,.7,n[:,1])*step(-.48,-.50,p[:,2])*step(.052,.044,SOFT(p)),p); return C,h,np.clip(rough,.3,.95),np.zeros(len(p))
    LINE={"f":[V(.10,.5,-.2),V(.165,.345,-.2),V(.2,.205,-.135),V(.195,.0,-.2)],"h":[V(.09,.5,.2),V(.13,.32,.22),V(.185,.2,.125),V(.175,.0,.2)]}
    def split(p,n):
        who=weights(B,p,names,.012).argmax(1); right=(p[:,0]>0).astype(int); out=right+0; h=who==3; out[h]=2+right[h]; hid=under(p)>.5; out[hid]=20+right[hid]
        for k,leg in enumerate("fh"):
            for m,s in ((1,"r"),(-1,"l")):
                w=np.isin(who,[names.index(leg+s+str(j)) for j in (1,2,3)])&~hid; q=p[w]*V(m,1,1); L=LINE[leg]; ax=np.interp(q[:,1],[a[1] for a in L[::-1]],[a[0] for a in L[::-1]]); sole=(n[w][:,1]<-.75)&(q[:,1]<.03); out[w]=4+k*6+(3 if m>0 else 0)+np.where(sole,2,(q[:,0]-ax)<0)
        maw=h&(n[:,1]<-.45)&(np.abs(p[:,0])<.058)&(p[:,1]<.27); out[maw]=16; return out
    N0=int(os.environ.get("SHEET","2048")); hidep=Part(B,.0036,17000,folds,coat,split,1.); hidep.denser={2:1.5,3:1.5,20:.55,21:.55,16:.7,6:.6,9:.6,12:.6,15:.6}
    jawp=Part(J,.0036,1000,None,chin,lambda p,n:(n[:,1]>.35).astype(int),1.1); K_=Body(); K_.shapes=[K]; slates=[]
    # A solid for each part of the back that bends, so plates slide over each other
    for bone,keep,many in (('neck',lambda k:k==0,2600),('chest',lambda k:0<k<4,9400),('body',lambda k:3<k<6,6400),('tail1',lambda k:k==6,1800)):
        T_=S.only(keep); b=Body(); b.shapes=[T_]; q=T_.hush(Part(b,.0030,many,None,T_.rock,T_.piece,1.,1)); q.bone=bone; slates.append(q)
    crownp=Part(K_,.0030,2200,None,K.rock,K.piece,1.4,1); crownp.prune([hidep],.010,200); K.hush(crownp)
    parts=[hidep,jawp,crownp]+slates; flat=lay(parts,TOP); sheet=Sheet(N0); M=Animal(names)
    for q,(P,N,U,F,_) in zip(parts,flat):
        N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T)
        if q in slates: w=M.one(q.bone); off=2
        elif q is crownp: w=M.one("head"); off=0
        else:
            w=weights(q.body,P,names,.028); w=w/w.sum(1,keepdims=True); off=0
            if q is hidep: k=step(-.425,-.475,P[:,2])*(P[:,1]>.2); w=w*(1-k)[:,None]; w[:,3]+=k; off=1-step(.35,.65,w[:,[3]+[names.index(a+b+"3") for a in "fh" for b in "lr"]].sum(1))
        M.add(P,N,U,F,w,off,T=T)
    say("skin painted"); CL,TU=strips(sheet,N0,TOP); sheet.save("shardback")
    for m,s in ((1,"r"),(-1,"l")):
        for i in (-1,0,1):
            x=.197+i*.042; z=-.312+.012*abs(i); horned(M,"f"+s+"3",((m*x,.050,z),(m*(x+i*.008),.058,z-.060),(m*(x+i*.012),.004,z-.100)),.0205,CL[(i+1+(m>0))%4])
            x=.176+i*.034; z=.108+.010*abs(i); horned(M,"h"+s+"3",((m*x,.036,z),(m*x,.042,z-.028),(m*(x+i*.004),.004,z-.048)),.0140,CL[(i+2+(m>0))%4],8,5)
        # Tusks out of the lower jaw, worn blunt from digging
        horned(M,"jaw",((m*.054,.216,-.598),(m*.112,.204,-.645),(m*.104,.287,-.702)),.0205,TU[m>0],10,9,.22)
    M.finish("shardback",bones,near=.05,reach=.35); print("EYES",[round(EYE[0],3),round(EYE[1]-.325,3),round(EYE[2]+.43,3),BALL])

# ---- rolled up ----
def rolled():
    R,WIDE=.228,.205; O=Body()
    O.ball("body",(0,0,0),(WIDE,R,R),HIDE,.05); O.ball("body",(0,-.115,-.115),(.15,.08,.08),PALE,.05)
    # Snout tucked in against the tail, with the feet folded either side
    O.cone("body",(0,-.02,-.235),(0,-.115,-.2),.062,.05,HIDE,.03); O.ball("body",(0,-.135,-.195),(.045,.03,.035),NOSE,.02)
    O.cone("body",(0,-.235,-.02),(0,-.2,-.115),.055,.03,DUSK,.03); O.ball("body",(.085,-.12,-.18),(.045,.05,.05),DUSK,.025,True)
    O.ball("body",(.1,-.185,-.09),(.042,.045,.055),DUSK,.025,True); O.ball("body",(.185,0,0),(.045,.075,.075),HIDE,.03,True)
    shell=Body(); shell.ball("body",(0,0,0),(WIDE,R,R),HIDE,.05)
    def curl(p):
        # u runs round the ball from the brow, over the back, to the tail. The seam is down and in front.
        a=(np.arctan2(p[...,1],-p[...,2])+.12)%(2*np.pi); a=np.where(a>6.,a-2*np.pi,a); return shell.dist(p),a*R,np.arctan2(p[...,0],np.hypot(p[...,1],p[...,2]))*.215
    n=8; L=Slate(curl,[R*(5.3*i/n+.05) for i in range(n+1)],(.1,.21,.325),(-.34,-.36,-.36),(.34,.36,.36),(.085,.06,.04),seed=12)
    def hid(p): _,u,v=curl(p); return step(0,.04,u)*step(R*5.3,R*5.3-.04,u)*step(.30,.27,np.abs(v))
    def coat(p,n): C,h,rough,lump,rag=hide(p,O); C=over(C,rgb('1b130e'),hid(p)*.8); return C,h,rough,np.zeros(len(p))
    N0=int(os.environ.get("SHEET","1024")); OB,LB=O,Body(); LB.shapes=[L]
    skinp=Part(OB,.0045,3000,lambda p:.0022*cloud(p,.05,9,2),coat,lambda p,n:np.where(hid(p)>.5,2,0)+(p[:,0]>0),1.); skinp.denser={2:.3,3:.3}; slatep=L.hush(Part(LB,.0034,14000,None,L.rock,L.piece,1.,1))
    parts=[skinp,slatep]; flat=lay(parts,TOP); sheet=Sheet(N0); M=Animal(["body","a","b","c"]); one=M.one("body")
    for q,(P,N,U,F,_) in zip(parts,flat): N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T); M.add(P,N,U,F,one,0,T=T)
    CL,TU=strips(sheet,N0,TOP); sheet.save("shardback_ball")
    for m in (1,-1):
        horned(M,"body",((m*.045,-.1,-.225),(m*.09,-.075,-.255),(m*.08,-.02,-.275)),.017,TU[m>0],9,6,.2)
        for i in (-1,0,1): horned(M,"body",((m*(.085+i*.026),-.145,-.21),(m*(.085+i*.028),-.18,-.225),(m*(.08+i*.026),-.215,-.19)),.015,CL[i+1],8,5)
    # At rest the seam faces the ground
    c,s=np.cos(1.08),np.sin(1.08); X=np.array([[1,0,0],[0,c,s],[0,-s,c]])
    for b in M.b: b['P']=b['P']@X.T; b['N']=b['N']@X.T; b['T']=np.concatenate([b['T'][:,:3]@X.T,b['T'][:,3:]],1)
    M.finish("shardback_ball",[["body",-1,[0,0,0]]]+[["idle%d"%i,0,[0,0,0]] for i in range(3)],near=.05,reach=.35)

# ---- the guard ----
def guard():
    # Four plates strapped along a forearm that runs from the wrist at 0 toward +z. Up is outward.
    def strap(z): return Made("body",lambda p:np.maximum(np.abs(np.hypot(p[...,0],p[...,1])-.066)-.0045,np.abs(p[...,2]-z)-.014),(-.09,-.09,z-.03),(.09,.1,z+.03),'4a3020',.0001)
    def bowl(p): r=np.hypot(p[...,0],p[...,1]+.075); return r-.152,.315-p[...,2],np.arctan2(p[...,0],p[...,1]+.075)*.152
    G=Slate(bowl,[-.035,.065,.165,.265,.375],(.128,),(-.2,-.05,-.12),(.2,.2,.42),(.05,),seed=21); GB,TB=Body(),Body(); GB.shapes=[G]; TB.shapes=[strap(.075),strap(.225)]
    def leather(p,n):
        z=np.where(p[:,2]<.15,p[:,2]-.075,p[:,2]-.225); a=np.arctan2(p[:,0],p[:,1]); lump=cloud(p,.02,30,3); b=cells(p,.0030,31); peb=1-np.exp(-(b[1]/.28)**1.3); cr=step(0,.16,ridge(p,.012,32)); C=over(rgb('2b1a10'),rgb('6b4729'),np.clip(.42+.5*lump+.15*peb,0,1)); C=over(C,rgb('150c07'),np.clip((1-cr)*.5+(1-peb)*.2,0,.8)); edge=step(.0095,.0125,np.abs(z)); C=over(C,rgb('8a6440'),edge*.45); st=step(.0012,.0006,np.abs(np.abs(z)-.0085))*step(-.2,.2,np.sin(a*46)); C=over(C,rgb('b59a6c'),st*.8); return C,.0004*peb+.0006*cr+.0005*st,np.clip(.62+.1*lump,.4,.85),np.zeros(len(p))
    N0=int(os.environ.get("SHEET","1024")); strapp=Part(TB,.0028,1600,None,leather,lambda p,n:(n[:,0]*p[:,0]+n[:,1]*p[:,1]>0).astype(int)+2*(p[:,0]>0),1.); slatep=Part(GB,.0026,8000,None,G.rock,G.piece,1.,1); G.hush(slatep)
    parts=[strapp,slatep]; flat=lay(parts,.99); sheet=Sheet(N0); M=Animal(["body","a","b","c"]); one=M.one("body")
    for q,(P,N,U,F,_) in zip(parts,flat): N=q.lean(P); T=tangents(P,N,U,F)[0]; sheet.paint(q,P,N,U,F,T); M.add(P,N,U,F,one,0,T=T)
    sheet.save("shell_guard"); M.finish("shell_guard",[["body",-1,[0,0,0]]]+[["idle%d"%i,0,[0,0,0]] for i in range(3)],near=.03,reach=.25)
if want("shardback"): standing()
if want("shardback_ball"): rolled()
if want("shell_guard"): guard()
