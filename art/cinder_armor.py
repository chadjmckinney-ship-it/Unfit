"""python art/cinder_armor.py <scratch folder>, then run art/bake_armor.gd.
All dimensions are millimetres in Titan's bind pose, +Z toward the viewer.
Shields use X across the arm, Y outwards and Z toward the elbow.
"""
import json
import sys
from pathlib import Path
from math import sin, cos, pi
import numpy as np

TAU=2*pi
V=lambda *p: np.array(p,dtype=float)
X,Y,Z=np.eye(3)
parts={}
# Pigment, metallic response. Finish is varied in the material.
plum='402e39'
hide='673c29'
dark='30212a'
lining='241b20'
red='743722'
rust='592b1c'
gold='a46228'
brass='aa7543'
iron='56505a'
steel='aba699'
thread='875c35'
cloth='332c2a'

def start(name):
    global part
    part=parts.setdefault(name,[])

def grid(a,tone):
    a=np.array(a)
    m,n,_=a.shape
    i=np.arange((m-1)*n).reshape(m-1,n)[:,:-1].ravel()
    idx=np.stack([i,i+1,i+n,i+n,i+1,i+n+1],1).reshape(-1,3)
    p=a.reshape(-1,3)
    t=p[idx]
    normal=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])
    normals=np.zeros_like(p)
    for k in range(3):
        np.add.at(normals,idx[:,k],normal)
    norm=normals.reshape(m,n,3)
    if np.allclose(a[:,0],a[:,-1]):
        norm[:,0]+=norm[:,-1]
        norm[:,-1]=norm[:,0]
    normals/=np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1.e-9)
    part.append((tone,p,normals,idx))

def unit(v):
    return v/max(1.e-7,np.linalg.norm(v))

def cord(path,r,tone,n=7):
    path=np.array(path)
    d=np.gradient(path,axis=0)
    seed=np.eye(3)[np.argmin(abs(d[0]))]
    rings=[]
    a=np.linspace(0,TAU,n+1)[:,None]
    for p,v in zip(path,d):
        b=unit(np.cross(seed,v))
        seed=unit(np.cross(v,b))
        rings.append(p+r*(np.cos(a)*seed+np.sin(a)*b))
    grid(rings,tone)

def oval(c,r,tone,n=12):
    u=np.linspace(0,TAU,n+1)
    grid([c+np.array(r)*np.stack([np.sin(u)*cos(v),np.ones_like(u)*sin(v),np.cos(u)*cos(v)],1)
          for v in np.linspace(-1.56,1.56,7)],tone)

def strap(a,b,width,tone,normal=Z):
    side=unit(np.cross(b-a,normal))
    grid([[p+side*i+normal*j for i,j in [(-width,-3),(-width,1),(1-width,3),(width-1,3),(width,1),(width,-3),(-width,-3)]] for p in [a,b]],tone)

# Section arrays give height, centre x,z and radii x,z, sampled bottom up.
def lathe(rows,tone,arc=(-pi,pi),warp=None,n=40,rim=None):
    a=np.linspace(*arc,n+1)
    mesh=[]
    for i,(y,x,z,w,d) in enumerate(rows):
        mesh.append([V(x+w*sin(u),y,z+d*cos(u))+(warp(u,i) if warp else 0) for u in a])
    grid(mesh,tone)
    if rim:
        cord(mesh[0],rim[0],rim[1])
        cord(mesh[-1],rim[0]*.7,rim[1])
        if arc!=(-pi,pi):
            for k in [0,-1]: cord([row[k] for row in mesh],rim[0]*.7,rim[1])
    return mesh

def band(y,x,z,w,d,h,tone,rim=None):
    lathe([(y+dy,x,z,w+dr,d+dr) for dy,dr in [(-h,-4),(-h+2,0),(h-2,0),(h,-4)]],tone,rim=rim)

def rivet(p,r=6):
    oval(p,(r,r,r),brass,8)

def solid(mesh,center,depth,trim=None):
    # Roll the edge into a dark, inset lining, including the visible underside.
    a=np.asarray(mesh)
    ray=a-center
    ray[:,:,1]*=.18
    ray/=np.maximum(1.,np.linalg.norm(ray,axis=2,keepdims=True))
    inner=a-ray*depth
    grid(inner,lining)
    for edge,back in [(a[0],inner[0]),(a[-1],inner[-1]),(a[:,0],inner[:,0]),(a[:,-1],inner[:,-1])]:
        grid([edge,(edge+back)*.5,back],hide if trim is None else trim)

def stitches(path,offset=Y*7):
    path=np.array(path)+offset
    for a,b in zip(path[::2],path[1::2]):
        cord([a,a*.38+b*.62],1.8,thread,5)

def lamella(rows,tone,arc,warp,center,depth=18,trim=gold):
    # Bow each panel out between attachments with a rolled lip and uneven grain.
    sections=[]
    for i in range(len(rows)-1):
        for k in range(5):
            sections.append(np.array(rows[i])*(1-k/5.)+np.array(rows[i+1])*k/5.)
    sections.append(rows[-1])
    def bulge(u,i):
        f=i/(len(sections)-1)
        j=min(len(rows)-2,i//5)
        t=i/5.-j
        bow=sin(pi*f)**.75*(10+2*cos(5*u))+1.1*sin(13*u+f*3)+.65*sin(28*u-2*f)
        return warp(u,j)*(1-t)+warp(u,j+1)*t+V(sin(u)*bow,2.5*sin(8*u+f),cos(u)*bow)
    a=lathe(sections,tone,arc,bulge,n=54)
    solid(a,center,depth)
    lip=np.array(a[0])
    cord(lip,4.2,trim)
    if trim==hide: stitches(a[1])
    else:
        for k in [7,21,39,45]:
            v=lip[k]
            oval(v,(4,6+3*cos(k),4),gold,8)
    for k in [0,-1]:
        cord([row[k] for row in a],3,hide)
    return a

def buckle(x,y,z,w,h,tilt=0):
    points=[]
    for a,b in [(-1,-1),(-1,1),(1,1),(1,-1),(-1,-1)]:
        points.append(V(x+a*w-b*h*tilt,y+b*h+a*w*tilt,z))
    cord(points,4,brass)
    cord([V(x-w,y-w*tilt,z),V(x+w,y+w*tilt,z+3)],3,steel)

def textile(rows,tone,fold):
    # Crease the leather along lines of tension at the knee, hip and armpit.
    rings=[]
    for i in range(len(rows)-1):
        for j in range(5):
            rings.append(np.array(rows[i])*(1-j/5.)+np.array(rows[i+1])*j/5.)
    rings.append(rows[-1])
    def wrinkles(u,i):
        y=rings[i][0]
        t=y/17+1.9*sin(u*2+y*.009)+.45*sin(4*u+.04*y)
        k=fold*(sin(t)+.6*sin(t*1.9)+.35*sin(6*u+2.9*t))
        return V(k*sin(u),k*.5,k*cos(u))
    return lathe(rings,tone,warp=wrinkles,n=54)

# A sleeve follows the relaxed upper arm. Twist the band about the same
# shoulder and elbow pivots as the skinned character.
def turn_arm(items,s,fore=False):
    def rotate(p,n,center,angle,elbow=False):
        a,b=cos(angle),sin(angle)
        R=np.array([[a,-b,0],[b,a,0],[0,0,1]]) if not elbow else np.array([[1,0,0],[0,a,-b],[0,b,a]])
        p[:]=(p-center)@R.T+center
        n[:]=n@R.T
    for tone,p,n,idx in items:
        if fore: rotate(p,n,V(364,1269,-45),-.16,True)
        rotate(p,n,V(215*s,1484,-45),-s*.38)


# Boots and leggings surround the original anatomy. The toe turns out.
for s in (-1,1):
    def leg(rows):
        return [(y,s*x,z,w,d) for y,x,z,w,d in rows]
    start('base')
    trousers=leg([(100,200,-41,56,89),(196,193,-67,56,67),(254,186,-66,77,82),
        (307,181,-60,85,89),(367,178,-57,102,102),(419,176,-57,103,104),(483,171,-48,95,100),
        (535,159,-15,88,100),(572,148,-6,94,105),(627,141,2,99,105),(704,134,6,111,117),
        (806,126,8,128,132),(870,119,1,135,142),(923,110,0,132,159),(989,105,-4,122,160)])
    textile(trousers,cloth,5)

    for kind in ['base','scout_boots','amber_boots']:
        start(kind)
        heavy=kind=='amber_boots'
        plain=kind=='base'
        tone=dark if plain else (hide if heavy else plum)
        if not plain:
            band(15,s*215,20,93,189,13,dark,(3,brass))
            for k in range(24):
                u=k*TAU/24
                oval(V(s*215+83*sin(u),-3,20+175*cos(u)),(13,11,14),lining,8)
        lathe(leg([(-10,215,20,85,183),(-4,215,20,89,185),(14,215,20,89,185),(22,215,20,86,183)]),lining,rim=(3,iron))
        lathe(leg([(20,215,20,85,182),(47,215,20,85,179),(69,212,14,81,159),
                   (93,205,-14,73,134),(128,199,-48,66,97),(172,197,-59,64,82)]),tone,rim=(3,hide))
        if plain:
            oval(V(s*215,6,20),(87,16,183),lining,32)
            continue
        lathe(leg([(22,215,20,89,186),(48,215,22,88,181),(68,213,18,84,166),
                   (79,212,9,79,152)]),steel if heavy else rust,(-1.12,1.12),rim=(3,brass))
        boot=lathe(leg([(106,201,-31,74,123),(151,198,-57,68,91),(207,191,-62,73,83),
              (300,181,-60,99,106),(334,180,-59,110,113),(353,179,-58,110,115)]),tone,rim=(5,brass if heavy else hide))
        for y in range(160,309,27):
            x=s*(198-(y-151)*.11)
            z=36+max(0,y-215)*.19
            for side in [-1,1]:
                a=V(x+side*29,y,z-4)
                rivet(a,5)
                cord([a,V(x,y+11,z+5),V(x-side*29,y+24,z)],3,thread)
        for y in [163,308]:
            band(y,s*(197 if y<200 else 181),-60,78 if y<200 else 109,103 if y<200 else 121,11,hide,(2,brass))
        if heavy:
            lathe(leg([(172,197,-58,84,112),(231,191,-59,96,120),(327,180,-58,119,136),(365,178,-52,120,137)]),
                  red,(-1.2,1.2),lambda u,i:Y*([17,0,0,-19][i])*abs(sin(u)),rim=(6,gold))
            for a in [-1,1]: rivet(V(s*178+a*96,328,25),7)
    for strong in [False,True]:
        start('amber_legs' if strong else 'scout_legs')
        tint=red if strong else plum
        for y,x,z,w,d in [(478,174,-54,108,116),(678,136,2,115,128),(862,123,0,140,148)]:
            band(y,s*x,z,w,d,16,hide,(2,dark))
            buckle(s*(x+67),y,z+.85*d,16,15,.1*s)
        # Slim flexible knee pad over articulated trousers.
        knee=lamella(leg([(438,173,-42,76,107),(497,168,-30,104,126),(555,156,-9,91,118),
                       (608,148,-4,74,107)]),rust if strong else dark,(-1.29,1.29),
                       lambda u,i:Y*([47,6,0,-31][i]*abs(sin(u))**2),V(s*164,520,-28),16,brass if strong else hide)
        for k in [4,50]: rivet(knee[6][k],6)
        for row in [1,12]: cord(knee[row],2.3,hide if strong else thread)
        if strong:
            lamella(leg([(381,179,-56,90,121),(416,174,-62,104,131),(474,172,-49,109,115)]),
              rust,(-1.15,1.15),lambda u,i:Y*(18*abs(sin(u))),V(s*175,425,-60),14,hide)
        # A single continuous curved outer cuisse, strapped to a shaped lining.
        arc=(-.63,2.09) if s>0 else (-2.09,.63)
        def edge(u,i):
            return Y*([54*abs(sin(u))**1.7,9,15,27,-14][i]+s*18*sin(u)+18*cos(u*2.5+i*.6))
        thigh=lamella(leg([(605,145,2,97,117),(650,140,2,111,127),(746,132,4,129,135),
             (849,123,2,139,151),(948,111,-5,135,157)]),tint,arc,edge,V(s*133,782,0),17,brass if strong else hide)
        for u in [3,51]:
            for j in [3,17]: rivet(thigh[j][u],7)
            stitches([row[u] for row in thigh],Z*3)
        if strong:
            ledge=lamella(leg([(808,127,1,151,172),(883,118,0,155,181),(962,110,-6,135,170)]),
               rust,arc,lambda u,i:Y*(39*s*sin(u)+14*cos(u*3)),V(s*125,882,0),14)
            for u in [5,48]: rivet(ledge[3][u],6)
            stitches(ledge[2],Z*4)
        else:
            for j in [9,12]:
                cord(np.array(thigh[j])+Z*3,4,hide)
        strap(V(s*182,887,184),V(s*152,1040,158),19,hide)
        buckle(s*175,935,184,21,14,s*.12)
        rivet(V(s*182,899,187),8)

start('base')
lathe([(865,0,0,233,142),(935,0,-1,255,173),(1030,0,-3,226,167),(1090,0,0,198,155)],cloth)
band(1034,0,0,246,188,30,hide,(3,brass))
strap(V(-45,1034,194),V(45,1034,194),24,brass)
strap(V(-31,1034,198),V(31,1034,198),15,iron)
for s in [-1,1]:
    for x in [71,131,182]:
        z=188*(1-(x/246)**2)**.5
        strap(V(s*x,1000,z+3),V(s*x,1067,z+3),12,dark)
        rivet(V(s*x,1048,z+8),5)
    # A flapped belt pouch on each hip.
    cx=s*239
    lathe([(900,cx,35,29,58),(912,cx,35,42,74),(992,cx,35,41,78),
        (1029,cx,35,34,73),(1032,cx,35,1,1)],hide,rim=(3,dark))
    band(994,cx,35,45,83,19,dark,(3,hide))
    strap(V(cx,962,116),V(cx,1025,116),11,hide)
    rivet(V(cx,975,119),6)
shirt=[(1060,0,-1,223,169),(1190,0,7,196,158),(1290,0,-5,221,175),
       (1390,0,-12,250,181),(1495,0,-25,282,177),(1550,0,-41,275,148),
       (1595,0,-37,218,121),(1622,0,-23,102,101)]
textile(shirt,cloth,4)
band(1618,0,-22,109,108,14,dark,(3,hide))
for s in [-1,1]:
    mark=len(part)
    sleeve=lathe([(y,s*x,z,w,d) for y,x,z,w,d in [(1325,323,-47,97,95),(1343,325,-47,104,106),
        (1450,282,-48,114,119),(1520,246,-44,106,118),(1571,224,-50,75,92),(1595,200,-50,25,48)]],cloth,
        warp=lambda u,i:Y*s*sin(u)*[47,47,0,0,0,0][i]+3*sin(7*u),rim=(6,dark))
    solid(sleeve,V(s*295,1400,-46),12)
    stitches(sleeve[1],Z*2)
    turn_arm(part[mark:],s)
# MARA on the left wrist
mark=len(part)
def cuff(u):
    return V(502,1080,4)+V(.78,.62,0)*cos(u)*70+Z*sin(u)*65
grid([[cuff(u)+V(-.62,.78,0)*t for u in np.linspace(0,TAU,33)] for t in [-32,32]],lining)
for t in [-28,28]: cord([cuff(u)+V(-.62,.78,0)*t for u in np.linspace(0,TAU,33)],3,steel)
strap(V(470,1060,70),V(534,1107,70),26,iron)
strap(V(475,1064,74),V(529,1103,74),21,lining)
for i in range(5):
    p=V(484,1072,78)+V(8,6,0)*i
    cord([p,p+V(-.63,.78,0)*[9,17,24,11,15][i]],2,'69f8f1')

turn_arm(part[mark:],1,True)
for kind in ['hide_vest','scout_vest','amber_plate']:
    start(kind)
    heavy=kind=='amber_plate'
    scout=kind=='scout_vest'
    vest=[(y,x,z,w+18,d+18) for y,x,z,w,d in shirt]
    coat=textile(vest,plum if scout else hide,3.5)
    cord(coat[0],5,dark)
    stitches(coat[1])
    # Fit straps to the vest contour so both their ends sit on the shell.
    for s in [-1,1]:
        cord([V(s*w*.55,y,z-d*.84-4) for y,x,z,w,d in vest],6,hide)
        for y,x,z,w,d in vest[1:4]:
            straps=lathe([(y+h,0,z,w+5,d+4) for h in [-15,15]],dark,
                         (.87,pi-.87) if s>0 else (-pi+.87,-.87),rim=(2,brass))
            rivet(straps[1][9],6)
        line=[V(s*131,1471,-202),V(s*131,1541,-202),V(s*127,1618,-136),
              V(s*119,1623,-62),V(s*124,1610,72),V(s*151,1470,169)]
        for a,b in zip(line,line[1:]): strap(a,b,20,hide)
    if not heavy:
        for side in [-1,1]:
            lapel=[V(side*(13+max(y-1410,0)*.45),y,z+d+7) for y,x,z,w,d in vest]
            cord(lapel,7,hide)
            for a,b in zip(lapel,lapel[1:]): stitches(np.linspace(a,b,12),Z*7)
        for y,z in [(1125,198),(1250,201),(1370,201)]:
            for x in range(-84,84,12):
                def at(j): return V(j,y+j*.25,z-j*j*.0018)
                strap(at(x),at(x+12),15,hide)
            buckle(30,y+7,z+6,19,17,.25)
            for x in [-68,70]: rivet(at(x)+Z*3)
    if scout:
        lathe([(1529,0,-18,148,146),(1608,0,-28,158,139),(1671,0,-28,187,149)],plum,
              (.72,TAU-.72),rim=(5,thread))
        # Mantle of individually edged scales.
        for s in [-1,1]:
            for i in range(4):
                for k in range(5):
                    a=.39+.35*k+.09*(i%2)
                    x=s*(258+i*11)*sin(a)
                    y=1370+i*45+37*cos(a)-14*k
                    z=-23+(205-i*7)*cos(a)
                    scale=[]
                    for v in np.linspace(0,1,6):
                        scale.append([V(x+s*(u*50*cos(a)+sin(a)*22*(1-v)),y+v*95+u*u*28*(1-v)-8*u,
                          z-u*49*sin(a)+15*cos(a)*(1-v)-11*u*u-40*v**3) for u in np.linspace(-1,1,9)])
                    grid(scale,red if (i+k)%2 else rust)
                    solid(scale,V(0,1480,0),10)
                    cord([row[0] for row in scale[:4]],2,hide)
                    cord(scale[0],3,brass)
                    rivet(scale[2][4],4)
    if heavy:
        for face in [0,pi]:
            for i in range(3):
                y=1102+126*i
                w=[229,247,286][i]
                d=[211,226,246][i]
                def scallop(u,j):
                    return Y*((1-j/3)*(-38*cos(u*2)+9*cos(u*6))+j*6*cos(u*4)) + Z*6*cos(u*7)
                plate=lamella([(y,0,-12,w,d),(y+24,0,-12,w+2,d+3),(y+127,0,-14,w-7,d-11),
                             (y+173,0,-19,w-22,d-39)],red if i!=1 else rust,(face-1.41,face+1.41),scallop,V(0,y+100,-20),27)
                # Resin scallops cut back to the striated gill seam.
                for j in [2,3]:
                    cord([v+V(sin(u),0,cos(u))*1.5 for u,v in zip(np.linspace(face-1.41,face+1.41,55),plate[j])],1.35,rust)
                for u in [5,49,11,43]:
                    for j in [2,10]: rivet(plate[j][u],8)
                if i>0:
                    for k,p in enumerate(plate[0][1:-1]):
                        h=44+6*sin(k*.63)
                        cord([p,p*V(.96,1,.96)-Y*(.58*h),p*V(.85,1,.85)-Y*h],4,'713529')
        band(1580,0,-30,150,139,42,dark,(4,hide))
        for s in [-1,1]:
            strap(V(s*132,1617,73),V(s*166,1522,176),24,dark)
            buckle(s*169,1514,184,21,14,s*.13)
            strap(V(s*166,1522,176),V(s*174,1461,181),24,dark)
            for y in [1504,1551]:
                rivet(V(s*(174 if y==1504 else 158),y,183 if y==1504 else 150),9)
            for i in range(2):
                shell=lamella([(1403+i*86,s*(287-i*25),-37,136,161),(1463+i*61,s*(267-i*19),-39,129,154),
                     (1559+i*40,s*251,-39,91,126),(1591+i*42,s*231,-28,1,1)],red if i else rust,
                       (-pi,pi),lambda u,j:Y*((-s*sin(u)*29+7*cos(4*u))*(1-j/3)),V(s*245,1485+i*81,-30),17)
                for k in [15,27,38]: rivet(shell[3][k],8)
for heavy in [False,True]:
    start('amber_helm' if heavy else 'scout_hood')
    rows=[(1812,0,-10,114,138),(1837,0,-10,116,142),(1885,0,-6,103,124),
            (1918,0,-3,71,86),(1933,0,-3,32,36),(1936,0,-3,1,1)]
    crown=lathe(rows,red if heavy else plum,warp=lambda u,i:Y*(1-i*.2)*(-32+32*cos(u)),rim=(5,brass))
    lathe([(1687,0,-13,115,129),(1770,0,-11,118,139),(1803,0,-12,111,132)],rust if heavy else dark,(1.04,TAU-1.04),rim=(4,hide))
    visor=lathe([(1803,0,23,118,152),(1825,0,7,121,145),(1840,0,-5,118,143)],rust if heavy else dark,(-1.36,1.36),
                lambda u,i:Y*(-18*abs(sin(u))),rim=(4,brass if heavy else thread))
    solid(visor,V(0,1818,-12),14)
    for s in [-1,1]:
        rivet(V(114*s,1779,16),10)
        seam=[level[20+s*3] for level in crown[:-1]]
        seam+=[level[20+s*17] for level in reversed(crown[:-1])]
        cord(seam,3,brass if heavy else hide)
        strap(V(111*s,1735,49),V(107*s,1807,48),18,iron if heavy else rust,X*s)
    if heavy: strap(V(-14,1834,144),V(12,1891,119),10,gold)
    for side in [-1,1]:
        for j in [0,1]: rivet(V(112*side,1720+j*43,8),6)

start('hide_cloak')
grid([[V(u*(253+v*78),1571-v*(828+18*cos(7*u)),-232-40*v+18*sin(14*u)) for u in np.linspace(-1,1,41)] for v in np.linspace(0,1,12)],hide)
start('field_pack')
lathe([(1060,0,-295,145,65),(1110,0,-295,192,101),(1440,0,-295,187,100),(1520,0,-295,130,80),
       (1524,0,-295,4,4)],hide,rim=(5,dark))
for x in [-105,105]:
    strap(V(x,1085,-384),V(x,1508,-384),14,dark,-Z)
    strap(V(x,1508,-384),V(x,1530,-219),14,dark,-Z)
    strap(V(x,1530,-219),V(x,1512,-134),14,dark,-Z)
    strap(V(x,1085,-384),V(x,1127,-110),14,dark,-Z)
    rivet(V(x,1310,-388),11)
band(1420,0,-300,196,105,22,dark,(4,brass))

# Domed wrist guards. Layered flutes, inset metal bezel and handle on back.
for heavy in [False,True]:
    start('amber_shield' if heavy else 'canopy_buckler')
    width,length=(216,291) if heavy else (164,165)
    def point(u,r,h=0):
        scallop=1+.019*cos(8*u)
        if heavy:
            scallop*=1+.11*abs(sin(2*u))-.13*max(0,cos(u))
        return V(width*sin(u)*r*scallop,h+49*(1-r*r),length*cos(u)*r*scallop+115)
    def ring(r,h,rad,tone):
        cord([point(u,r,h) for u in np.linspace(0,TAU,81)],rad,tone)
    def plate(u,v,lo,hi,h,tone):
        grid([[point(a,r,h) for a in np.linspace(u,v,65)] for r in np.linspace(lo,hi,9)],tone)
    for u in [0,pi]:
        plate(u,u+pi,.001,1,-16,hide)
    plate(0,TAU,.001,1,0,iron if heavy else dark)
    ring(.987,-8,13,steel if heavy else hide)
    ring(.95,-20,6,brass if heavy else rust)
    ring(.94,3,6,gold if heavy else brass)
    sectors=8 if heavy else 12
    for k in range(sectors):
        a=k*TAU/sectors
        b=(k+1)*TAU/sectors
        plate(a+.016,b-.016,.28,.91,6,(red if k%2 else rust) if heavy else plum)
        cord([point(a,r,7) for r in np.linspace(.26,.94,9)],6 if heavy else 3,brass if heavy else hide)
        if heavy:
            cord([point(a,r,-20) for r in np.linspace(.03,.97,12)],9,iron)
        for h in [-21,10]:
            rivet(point(a,.82,h),8 if heavy else 6)
    ring(.33,9,9,gold)
    if heavy:
        for side in [-1,1]:
            for k in range(3):
                a=side*(1.18+.47*k)
                ridge=[point(a+.18*sin(pi*r),r,16) for r in np.linspace(.33,.89,14)]
                cord(ridge,10,iron)
                cord([v+Y*8 for v in ridge],4,brass)
                rivet(ridge[-1]+Y*7,10)
    else:
        for k in range(12):
            a=(k+.5)*TAU/12
            border=[point(a+.215*u,.54+.15*u*u,11) for u in np.linspace(-1,1,12)]
            grid([border,[point(a+.215*u,.92,11) for u in np.linspace(-1,1,12)]],red if k%2 else rust)
            cord(border,3,brass)
    center=V(0,54,115)
    oval(center,(width*.29,40,length*.27),steel if heavy else brass,24)
    for z in [47,179]:
        loop=[[V(cos(u)*86,-41-132*sin(u),z+t) for u in np.linspace(-.50,pi+.50,33)] for t in [-17,17]]
        grid(loop,hide)
        for edge in loop: cord(edge,4,brass)
        for s in [-1,1]:
            rivet(V(79*s,8,z),10)
    ring(.74,-19,4,brass)
    ring(.91,-18,5,hide)
    for k in range(16):
        a=k*TAU/16
        cord([point(a,.84,-18),point(a+.1,.84,-18)],3,thread)

    # Brushed leather edging and a raised rib across the back of each guard.
    for k in [-1,1]:
        cord([point(k*.58,abs(t),-23) if t>0 else point(pi-k*.58,abs(t),-23)
              for t in np.linspace(-.91,.91,18)],7,hide)

# Bake a single indexed surface per wearable. Two sided, vertex painted.
dest=Path(sys.argv[1])
for name,data in parts.items():
    vertices=[]
    indices=[]
    count=0
    for tone,p,n,idx in data:
        rgb=V(*bytes.fromhex(tone))/255.
        finish=.86 if tone in [brass,steel,iron] else (.42 if tone==gold else .06)
        vertices.append(np.column_stack([p/1000,n,np.tile(np.r_[rgb,finish],(len(p),1))]))
        indices.append(idx+count)
        count+=len(p)
    with (dest/(name+'.bin')).open('wb') as f:
        np.asarray([count],'<i4').tofile(f)
        np.vstack(vertices).astype('<f4').tofile(f)
        np.vstack(indices).astype('<i4').tofile(f)
(dest/'armor.json').write_text(json.dumps(list(parts)))
