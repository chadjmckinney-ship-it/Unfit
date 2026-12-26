import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
# Category-9 Khepri apex predator: deep-chested, narrow-waisted stalker with articulated bone
# carapace plates, swept twin cranial horns, overhanging brow ridges, split twin mandibles
# lined with interlocking fangs, muscular forelimbs with elbow spurs, and a spiked tail club.
HIDE,DARK,PALE,FOOT,STONE,BONE,MAW='463a52','2a2234','7e5a56','211b26','5e5854','e8dcc0','7c2336'
MASK,MASK_DK,CREST,TIP='c4b69d','786d5f','3a3040','d8c7a3'
bones=[["body",-1,[0,.95,.2]],["chest",0,[0,1.0,-.25]],["neck",1,[0,1.06,-.58]],["head",2,[0,1.08,-.86]],["jawl",3,[-.17,1.02,-.95]],["jawr",3,[.17,1.02,-.95]],
 ["tail1",0,[0,.9,.7]],["tail2",6,[0,.8,1.08]],["tail3",7,[0,.7,1.42]]]
for s,m in (("l",-1),("r",1)):
    n=len(bones); bones+=[["f%s1"%s,1,[m*.34,.96,-.4]],["f%s2"%s,n,[m*.43,.55,-.25]],["f%s3"%s,n+1,[m*.4,.19,-.42]]]
    bones+=[["h%s1"%s,0,[m*.2,.84,.5]],["h%s2"%s,n+3,[m*.29,.52,.36]],["h%s3"%s,n+4,[m*.27,.26,.68]]]
names=[b[0] for b in bones]

B=Body()
# --- Torso: massive hunched predator chest, deep ribcage, cinched sinewy waist, muscular haunches ---
B.ball("chest",(0,.96,-.30),(.40,.39,.47),HIDE,.09)
B.ball("chest",(0,1.25,-.26),(.28,.23,.37),DARK,.13)          # high shoulder hump
B.ball("chest",(.23,1.10,-.32),(.18,.22,.27),HIDE,.09,True)  # scapular muscle ridges
B.cone("body",(0,.94,-.08),(0,.87,.46),.33,.19,HIDE,.12)     # tapered ribcage to lumbar
B.ball("body",(0,.87,.53),(.23,.21,.27),HIDE,.09)            # pelvis
# Cinched abdominal flank hollows for lean predator silhouette
B.ball("body",(.24,.78,.28),(.10,.15,.22),DARK,.06,True,cut=True)
B.cone("chest",(0,.69,-.44),(0,.73,.02),.21,.19,PALE,.09)    # sternal keel / belly
B.cone("body",(0,.77,-.02),(0,.80,.46),.18,.11,PALE,.08)

# --- Forelimbs: heavy deltoids, muscular forearms, swept elbow spurs, armored wrists ---
B.ball("f*1",(.33,1.04,-.38),(.21,.28,.24),HIDE,.08,True)    # deltoid
B.cone("f*1",(.36,.88,-.40),(.43,.56,-.26),.17,.12,HIDE,.06,True)
B.ball("f*1",(.41,.70,-.31),(.13,.15,.14),HIDE,.05,True)     # triceps bulge
B.cone("f*2",(.43,.55,-.25),(.40,.20,-.42),.12,.10,DARK,.05,True)
B.ball("f*2",(.43,.39,-.34),(.125,.19,.13),DARK,.05,True)    # forearm flexor
B.cone("f*2",(.44,.57,-.24),(.48,.65,-.06),.072,.024,MASK_DK,.035,True) # elbow bone spur

# --- Hindlimbs: powerful haunches, defined knee, tendon-sculpted hock ---
B.ball("h*1",(.21,.87,.50),(.19,.24,.24),HIDE,.08,True)      # thigh / glute
B.cone("h*1",(.19,.83,.50),(.29,.55,.38),.18,.115,HIDE,.07,True)
B.cone("h*2",(.29,.53,.37),(.27,.27,.67),.105,.058,DARK,.05,True)
B.cone("h*2",(.27,.45,.48),(.27,.28,.69),.042,.038,DARK,.03,True) # Achilles tendon ridge
B.cone("h*3",(.27,.26,.68),(.27,.09,.57),.062,.072,DARK,.04,True)

# --- Splayed predator paws: padded knuckles + 3 toes + wicked curved talons ---
FEET=(("f",.40,-.50,1.28),("h",.27,.50,.98)); TOES=((-.62,-1.),(.62,-1.),(.16,.95))
for leg,x,z,w in FEET:
    b=leg+"*3"
    if leg=="f": B.cone(b,(x,.20,-.42),(x,.08,-.48),.102,.092,DARK,.04,True)
    B.ball(b,(x,.062,z),(.095*w,.065,.095*w),FOOT,.045,True)
    for tx,tz in TOES:
        B.cone(b,(x+tx*.05*w,.058,z+tz*.05*w),(x+tx*.125*w,.044,z+tz*.155*w),.052*w,.038*w,FOOT,.025,True)
        B.ball(b,(x+tx*.11*w,.062,z+tz*.14*w),(.036*w,.032*w,.036*w),DARK,.02,True)

# --- Thick muscular neck with throat cords ---
B.cone("neck",(0,1.08,-.44),(0,1.10,-.92),.32,.22,HIDE,.11)
B.cone("neck",(.16,1.05,-.52),(.14,1.08,-.88),.12,.09,DARK,.07,True)
B.cone("neck",(0,.87,-.54),(0,.98,-.88),.18,.15,PALE,.08)

# --- Head core: broad low-slung wedge, sculpted cheek/masseter muscles, deep orbital recesses ---
B.ball("head",(0,1.12,-1.00),(.28,.145,.25),HIDE,.075)
B.cone("head",(.10,1.11,-1.08),(.045,1.09,-1.43),.145,.085,DARK,.065,True)
B.ball("head",(.22,1.07,-.97),(.10,.105,.14),HIDE,.05,True)  # powerful jaw-hinge masseter
B.ball("head",(0,1.00,-1.24),(.135,.072,.28),MAW,.03,cut=True) # deep mouth cavity
# Sculpted eye sockets matching creatures.gd eye coordinates
B.ball("head",(.185,1.14,-1.225),(.065,.048,.075),'0c0912',.028,True,cut=True)
B.ball("head",(.155,1.12,-1.365),(.042,.032,.048),'0c0912',.022,True,cut=True)

# --- Muscular tail ending in a heavy armored bone club ---
B.cone("tail1",(0,.92,.67),(0,.80,1.08),.16,.11,HIDE,.09)
B.cone("tail2",(0,.80,1.08),(0,.70,1.42),.11,.078,HIDE,.045)
B.cone("tail3",(0,.70,1.42),(0,.66,1.67),.078,.055,DARK,.04)
B.ball("tail3",(0,.665,1.66),(.115,.095,.155),DARK,.045)

# --- Split lower mandibles (jawl / jawr): armored bone chin keels + deep fleshy inner maw ---
J=[]
for m,s in ((-1,"l"),(1,"r")):
    j=Body(); at="jaw"+s
    j.cone(at,(m*.195,1.02,-.95),(m*.16,.96,-1.23),.082,.072,DARK,.045)
    j.cone(at,(m*.16,.96,-1.23),(m*.045,.985,-1.49),.072,.038,MASK_DK,.04)
    # Armored chin ridge along underside of each mandible
    j.cone(at,(m*.17,.945,-1.06),(m*.06,.945,-1.44),.042,.028,MASK,.025)
    j.ball(at,(m*.07,1.025,-1.21),(.078,.056,.21),MAW,.025,cut=True)
    J.append(j)

# --- Forked fleshy tongue inside the upper/lower maw ---
T=Body()
T.cone("head",(0,1.00,-.98),(0,.975,-1.30),.062,.028,'9e384c',.02)

# --- Rich leather hide & sinew surface relief ---
relief=lambda p:(
    .007*np.sin(p[...,1]*48+p[...,2]*34+3*np.sin(p[...,0]*22+p[...,2]*10))
        *np.sin(p[...,2]*43-p[...,1]*19+2*np.sin(p[...,1]*15))
    +.004*np.sin(p[...,2]*26+2.2*np.sin(p[...,0]*14)) # subtle rib/hide folds
)*np.clip((p[...,1]-.18)*3,0,1)*np.clip((p[...,2]+1.02)*4,.12,1)

# --- Ossified Skull Mask + Twin Swept Horns + Articulated Dorsal Carapace Plates + Tail Club Armor ---
S=Body()
# Cranial dome plates split along the center suture
S.ball("head",(.095,1.23,-1.06),(.13,.048,.21),MASK,.028,True,rot=.12)
S.cone("head",(.072,1.195,-1.20),(.028,1.145,-1.48),.072,.052,MASK,.045,True)
S.cone("head",(.028,1.145,-1.48),(.012,1.02,-1.58),.052,.014,MASK,.028,True) # hooked bone beak tip
# Sharp overhanging brow ridge framing the eyes
S.cone("head",(.10,1.215,-1.36),(.235,1.22,-1.14),.030,.048,MASK,.035,True)
S.cone("head",(.235,1.22,-1.14),(.275,1.235,-1.00),.048,.052,MASK,.035,True)
# Twin swept-back predator crown horns (curved 2-segment taper)
S.cone("head",(.195,1.24,-.98),(.315,1.37,-.72),.068,.044,MASK,.04,True)
S.cone("head",(.315,1.37,-.72),(.365,1.42,-.42),.044,.010,TIP,.025,True)
# Secondary swept cheekbone/zygomatic flanges over jaw hinge
S.cone("head",(.24,1.14,-.98),(.39,1.12,-.74),.054,.014,MASK_DK,.035,True)
S.cone("head",(.22,1.06,-.98),(.33,1.03,-.80),.038,.012,MASK_DK,.03,True)
# Carved nasal/heat-pit slits on upper snout
for y,z in ((1.215,-1.38),(1.234,-1.31)):
    S.ball("head",(.046,y,z),(.013,.032,.024),'0b0810',.012,True,cut=True)

# Articulated overlapping dorsal carapace scutes hugging the spine contour
PLATES=[
    ("neck",  -.68, .14, .11, .036, MASK_DK),
    ("chest", -.48, .20, .15, .042, MASK),
    ("chest", -.26, .22, .16, .044, MASK),
    ("chest", -.04, .19, .14, .040, MASK_DK),
    ("body",   .18, .15, .13, .036, MASK_DK),
    ("body",   .38, .12, .11, .032, MASK_DK),
]
for bname,pz,pw,pl,pt,pcol in PLATES:
    py=B.top(pz,0.)-.028
    # Paired angled scute wings hugging each side of the spine + sharp central keel
    S.cone(bname,(0,py+.032,pz-pl*.5),(pw*.82,py-.035,pz+pl*.45),pt*.95,pt*.55,pcol,.022,True)
    S.cone(bname,(0,py+.038,pz-pl*.65),(0,py+.072,pz+pl*.70),.036,.016,TIP,.018)

# Armored bone plating on the tail club
S.ball("tail3",(0,.67,1.67),(.125,.095,.155),MASK_DK,.025)
S.ball("tail3",(.095,.68,1.65),(.052,.058,.085),MASK,.02,True)

M=Model(names); al=[B]+J
for body,cell,faces,rel in ((B,.0095,16500,relief),(J[0],.007,850,None),(J[1],.007,850,None),(T,.008,160,None),(S,.007,6200,None)):
    P,N,F=skin(body,cell,faces,rel); C=tones(body,P)
    if body is B:
        # Subtle mottled predator skin pattern + dark dorsal shading
        mottle=np.sin(P[:,1:2]*58+P[:,2:3]*35)*np.sin(P[:,2:3]*49+P[:,0:1]*29)
        C*=1+.15*mottle
        # Faint crimson-amber flank threat striping
        stripe=np.clip(np.sin(P[:,2]*16+np.abs(P[:,0])*12)-.72,0,1)*np.clip((P[:,1]-.65)*3,0,1)*np.clip((.5-P[:,2])*2,0,1)
        C=C*(1-.38*stripe[:,None])+col('8c3c36')*(.38*stripe[:,None])
        inside=(np.abs(P[:,0])<.13)&(P[:,2]<-1.0)&(P[:,1]<1.06)&(N[:,1]<-.52); C[inside]=col(MAW)
        keep=(P,N,F)
    if body in J:
        C[(N[:,0]*np.sign(P[:,0])<-.32)&(P[:,2]<-1.0)]=col(MAW)
    if body is S:
        # Weathered bone grain, suture crack down skull midline & dark plate creases
        crack=np.sin(P[:,2]*68+4*np.sin(P[:,0]*32))*np.sin(P[:,0]*54+P[:,2]*22)
        C*=(.86+.19*crack)[:,None]
        head_zone=(P[:,2]<-.80)
        mid_seam=np.where(head_zone,np.clip(np.abs(P[:,0])/.013,.32,1.),1.)
        C*=mid_seam[:,None]
    A=shade(al+([S] if body is S else []),P,N)
    M.add(P,N,C*A[:,None],weights(body,P,names,.042 if body is B else .02),F,A)

# --- Layered osteoderm shingles along shoulders, flanks & tail ---
P,N,F=keep; tri=P[F]; area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1); n=18000
pick=rng.choice(len(F),n,p=area/area.sum()); u=rng.random((n,2)); u[u.sum(1)>1]=1-u[u.sum(1)>1]
A=tri[pick,0]+u[:,:1]*(tri[pick,1]-tri[pick,0])+u[:,1:]*(tri[pick,2]-tri[pick,0]); NN=N[F[pick,0]]
x,y,z=np.abs(A[:,0]),A[:,1],A[:,2]
edge=.78+.05*np.sin(z*9)-.10*np.clip((z-.5)*2,0,1)
on=(z>-.88)&(y>edge-.13*np.exp(-((z+.38)**2)/.045))&(z<1.58)&~((z<-.72)&(y>1.25))&(x>.14)
size=.105*np.clip(1.1-.42*np.abs(z+.25),.42,1.1)
got=[]
for i in np.flatnonzero(on):
    if all(np.sum((A[i]-A[k])**2)>(.56*min(size[i],size[k]))**2 for k in got): got.append(i)
A,NN,size=A[got],NN[got],size[got]
flow=np.stack([np.zeros(len(A)),np.full(len(A),-.32),np.ones(len(A))],-1); flow-=np.einsum('ij,ij->i',flow,NN)[:,None]*NN; flow/=np.linalg.norm(flow,axis=1)[:,None]+1e-6
base=np.array([col('342d3f') if rng.random()<.78 else col('483d4d') for _ in A]); tip=np.array([col('9a8f7f')*rng.uniform(.78,1.15) for _ in A])
M.tufts(A-NN*.010-flow*size[:,None]*.34,(flow+NN*.22)*size[:,None]*1.32,size*.50,base,tip,weights(B,A,names),3,NN*size[:,None]*.18,NN)
print("shingles",len(A))

# --- Twin swept rows of long ribbed dorsal quills + shoulder spikes ---
for i,z in enumerate((-.64,-.48,-.30,-.12,.07,.26,.44,.60)):
    big=(.68,1.05,1.28,1.20,.98,.78,.60,.44)[i]; at="neck" if z<-.55 else "chest" if z<.05 else "body"
    for m in (1,-1):
        x0=.105*big+.025; q=B.top(z,x0)-.015; j=rng.uniform(.90,1.10)
        M.spike(at,(m*x0,q,z),(m*(x0+.14*big),q+.29*big*j,z+.26*big*j),.038*big,'2e2733','dfd0ae',6)
# Shoulder-blade forward/outward intimidation spikes
for m,s in ((1,"r"),(-1,"l")):
    M.spike("f"+s+"1",(m*.37,1.08,-.35),(m*.54,1.20,-.20),.034,'2e2733','d8c7a3',5)
    M.spike("f"+s+"1",(m*.40,.98,-.34),(m*.55,1.05,-.18),.026,'2e2733','c4b69d',5)

# --- Spiked ankylosaur tail club spurs (4 lethal pairs) ---
for m,s in ((1,"r"),(-1,"l")):
    for a,b,r in (
        ((.06,.71,1.54),(.23,.82,1.72),.034),
        ((.06,.67,1.66),(.22,.69,1.91),.032),
        ((.05,.62,1.62),(.19,.56,1.80),.024),
        ((.06,.69,1.44),(.19,.78,1.53),.024),
    ):
        M.spike("tail3",(m*a[0],*a[1:]),(m*b[0],*b[1:]),r,'2e2733','dfd0ae',6)

    # --- Interlocking predator teeth: ragged upper fangs + hooked mandible teeth + curved sabre tusks ---
    for i in range(7):
        u=i/6.
        M.spike("head",(m*(.072+.022*i),1.052,-1.45+.058*i),(m*(.076+.023*i),.975-.026*(i%2),-1.44+.058*i),.016 if i%2==0 else .013,BONE,'fff7e6',4)
    for i in range(7):
        u=i/6.; q=V(m*(.052+.125*u),1.005+.02*u,-1.47+.38*u)
        M.spike("jaw"+s,q,q+V(-m*.025,.065+.025*(i%2),-.014),.0155 if i%2==0 else .0125,BONE,'fff7e6',4)
    # Twin curved front sabre-tusks on the split mandible tips (visible even with jaw closed)
    M.spike("jaw"+s,(m*.048,.978,-1.475),(m*.026,1.14,-1.575),.029,BONE,'fff8e8',6)
    M.spike("jaw"+s,(m*.092,.985,-1.385),(m*.074,1.115,-1.445),.022,BONE,'fff8e8',5)

    # --- Scythe-like curved talons on all 4 paws ---
    for leg,x,z,w in FEET:
        for tx,tz in TOES:
            a=(m*(x+tx*.125*w),.052,z+tz*.165*w)
            M.spike(leg+s+"3",a,(m*(x+tx*.175*w),.006,z+tz*.265*w),.028*w,'2b2430','d6c8ad',5)

# Print eye ray anchors to confirm exact alignment with creatures.gd
for d,o in (((.75,.16,-.65),(.06,1.125,-1.12)),((.8,.2,-.6),(.04,1.1,-1.29))):
    d=V(*d)/np.linalg.norm(d); t=np.linspace(0,.4,400); p=V(*o)+t[:,None]*d; k=np.argmax(np.minimum(B.dist(p),S.dist(p))>0); q=p[k]; e=np.eye(3)*.004; g=np.array([B.dist(q+i)-B.dist(q-i) for i in e]); print("EYE",(q-V(0,1.08,-.86)).round(3),(g/np.linalg.norm(g)).round(2))
M.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),"grimmaw.json"),bones)
