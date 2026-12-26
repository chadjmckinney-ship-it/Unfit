"""Issa, metres, Y up, looking along +Z.
From project root: python art/issa.py (NumPy), then godot --headless --path . -s art/bake_issa.gd
art/issa_head.png supplies skin and fin colours. art/issa.png is the original costume reference.
"""
import json, sys
sys.dont_write_bytecode=True
from pathlib import Path
import numpy as np
from math import pi, sin, cos, sqrt, exp

bones = []
def bone(name, parent, xyz):
    bones.append([name, parent, xyz])
    return len(bones)-1

hips = bone("hips", -1, [0, 1.06, 0])
chest = bone("chest", hips, [0, 1.24, 0])
head = bone("head", chest, [0, 1.82, 0])
jaw = bone("jaw", head, [0, 1.897, .052])
skin, cloth, leather, metal, lamp, face, sail, quilted = range(8)
mesh = {k: [] for k in "p n c u b w i".split()}
def fade(v):
    t = min(1., max(0., v))
    return t*t*(3-2*t)

mesh["blinks"]=[[],[]]

def grid(rows, cols, sample, mat, color, rig, loop=False, flip=False, blink=None):
    """Oriented parametric patch. Vertex payload is xyz, uv, paint strength, shade."""
    start = len(mesh['p'])
    data = np.array([sample(i/rows, j/cols) for i in range(rows+1) for j in range(cols+1)])
    p = data[:,:3]
    a = np.arange(len(p)).reshape(rows+1, cols+1)[:-1,:-1].reshape(-1)
    tri = np.vstack([np.stack([a,a+1,a+cols+1],1), np.stack([a+1,a+cols+2,a+cols+1],1)])
    if flip: tri = tri[:,::-1]
    def normals(points):
        norm=np.zeros_like(points)
        flat=np.cross(points[tri[:,1]]-points[tri[:,0]],points[tri[:,2]]-points[tri[:,0]])
        for k in range(3): np.add.at(norm,tri[:,k],flat)
        if loop:
            first=np.arange(rows+1)*(cols+1)
            norm[first]+=norm[first+cols]
            norm[first+cols]=norm[first]
        return norm/np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-14)
    norm=normals(p)
    if blink is not None:
        closed=np.array([sample(i/rows,j/cols,True)[:3] for i in range(rows+1) for j in range(cols+1)])
        delta=closed-p
        if mat==9: assert np.allclose(delta[-(cols+1):],0)
        mesh["blinks"][blink].append([start,delta.round(6).tolist(),(normals(closed)-norm).round(5).tolist()])
    rgb = np.array(list(bytes.fromhex(color)))/255
    mesh['c'].extend(np.clip(data[:,6:7]*rgb,0,1).round(4).tolist())
    mesh['u'].extend(np.column_stack([data[:,3:5],np.full(len(p),mat),data[:,5]]).round(5).tolist())
    mesh['p'].extend(p.round(6).tolist())
    mesh['n'].extend(norm.round(4).tolist())
    mesh['i'].extend((start+tri[:,::-1]).ravel().tolist()) # clockwise in Godot
    for x,y,z in p:
        b,d,w = rig(x,y,z) if callable(rig) else (rig,0,0)
        mesh['b'].extend((b,d,0,0))
        mesh['w'].extend((round(1.-w,5),round(w,5),0,0))

def curve(profile,t):
    # Cubic through the supplied ring centres, radii and details
    k = min(len(profile)-2,int(t*(len(profile)-1)))
    f = t*(len(profile)-1)-k
    a,b,c,d = profile[[max(0,k-1),k,k+1,min(k+2,len(profile)-1)]]
    return b+f*.5*(c-a+f*(2*a-5*b+4*c-d+f*(3*(b-c)+d-a)))

def tube(path,r,color,rig,mat=leather,sides=7):
    points = np.array(path)
    dy = np.gradient(points,axis=0)
    dy /= np.linalg.norm(dy,axis=1,keepdims=True)
    axis = np.eye(3)[np.argmin(np.max(abs(dy),axis=0))]
    ex = np.cross(dy,axis)
    ex /= np.linalg.norm(ex,axis=1,keepdims=True)
    ez = np.cross(ex,dy)
    def point(t,v):
        i = round(t*(len(path)-1))
        w = r[i] if isinstance(r,list) else r
        return (* (points[i]+w*(sin(2*pi*v)*ex[i]+cos(2*pi*v)*ez[i])),v,t,0,1)
    grid(len(path)-1,sides,point,mat,color,rig,True)

def loft(rings,color,rig,mat=cloth,sides=24,detail=2,power=1.,wrinkle=0.):
    # y, centre x/z, radii x/z, occlusion
    profile=np.array(rings)
    def signed(v): return np.sign(v)*abs(v)**power
    def point(t,v):
        y,x,z,rx,rz,ao=curve(profile,t)
        a=2*pi*v
        d=wrinkle*(sin(106*y+1.7*cos(3*a))+.5*sin(172*y-2*sin(a)))
        return (x+signed(sin(a))*(rx+d),y,z+signed(cos(a))*(rz+d),a*.09,y,0,ao+7*d)
    grid((len(rings)-1)*detail,sides,point,mat,color,rig,True)

def case(x,y,z,w,h,d,color,rig,mat=leather):
    bevel=min(h*.2,.004)
    loft([(y+h*t+bevel*b,x,z,w*.5*k,d*.5*k,l) for t,b,k,l in
          [(-.5,0,.01,.72),(-.5,0,.95,.83),(-.5,1,1,.92),(.5,-1,1,1),(.5,0,.95,1),(.5,0,.01,1)]],
         color,rig,mat,16,1,.29)

def raise_shoulders(y):
    # Fit jacket and arm rig together. Add 6.8 cm above the waist, taper to zero at the belt.
    return y+.068*fade((y-1.29)/.28)

def bump(a,b,ra,rb):
    return exp(-((a/ra)**2+(b/rb)**2))

from issa_head import make_head
make_head(grid,loft,bone,head,chest,jaw)

def torso(x,y,z): return hips,chest,fade((y-1.13)/.28)
coat_start=len(mesh['p'])
# Panelled, flared field jacket. The two front hems separate over the thighs.
coat=np.array([[.905,.276,.188],[.93,.277,.188],[1.08,.246,.161],[1.19,.217,.144],
               [1.28,.188,.131],[1.345,.177,.13],[1.46,.193,.154],[1.55,.217,.162],
               [1.605,.223,.138],[1.647,.184,.112],[1.67,.116,.085]])
def jacket(t,v):
    y,rx,rz=curve(coat,t)
    slit=.008+.26*fade((1.255-y)/.35)
    a=slit+(2*pi-2*slit)*v
    quilt=sin(5*a)**2 * sin((y-.904)*pi/.071+cos(2*a)*.45)**2
    y+=.009*cos(4*a)*fade((1.25-y)/.22)-.015*max(cos(a),0)*fade((y-1.56)/.07)
    return ((rx+.007*quilt)*sin(a), y, (rz+.007*quilt)*cos(a), a*.21,y,
            0,(.84+.24*quilt)*(.94+.06*cos(5*a))*(1-.25*bump(y-1.27,0,.044,1)))
grid(64,88,jacket,quilted,'36506a',torso)
loft([(1.003,0,0,.209,.137,.52),(1.21,0,0,.16,.107,.78),(1.5,0,0,.15,.115,.77),
      (1.6,0,0,.14,.107,.94),(1.64,0,0,.151,.109,.88)],'263444',torso)
for v in [0,1,.095,.905,.21,.79]:
    tube([jacket(t,v)[:3] for t in np.linspace(0,1,42)],.008 if v in (0,1) else .0038,'25384e',torso)
for t in [0,.033]:
    tube([jacket(t,v)[:3] for v in np.linspace(0,1,65)],.006,'263a4b',torso)
# Hood rolled into a padded collar with a dipped throat.
def cowl(t,v):
    a=(v-.5)*2*pi
    b=t*2*pi
    p=cos(a)
    roll=.049+.003*sin(21*a)
    radius=.159+.017*p+roll*cos(b)
    return (radius*sin(a),1.691-.055*p-.039*p**7+roll*sin(b),
            radius*p-.044,a*.143,b*.046,0,.84+.17*sin(b)+.085*sin(a*21))
grid(22,92,cowl,cloth,'d38d47',chest)
tube([cowl(.46,i/90)[:3] for i in range(91)],.005,'8f5937',chest)
tube([cowl(.86,i/90)[:3] for i in range(91)],.025,'27394d',chest,cloth,12)

# Waist belt, chest harness, buckles, service pockets and tools
def belt(t,v):
    a=2*pi*v
    return (.212*sin(a),1.25+.052*t-.026*sin(a),.159*cos(a),v,t,0,.89+.1*sin(pi*t))
grid(5,56,belt,leather,'5a4540',torso,True)
for t in [0,1]:
    tube([belt(t,i/56)[:3] for i in range(57)],.004,'ac8661',torso)
case(.023,1.275,.166,.09,.063,.018,'c69768',torso,metal)
case(.023,1.275,.178,.067,.039,.01,'483934',torso)
def strap(t,v):
    y=1.191+.45*t
    x=-.184+.318*t+.047*(v-.5)
    rx,rz=[np.interp(y,coat[:,0],col) for col in coat.T[1:]]
    return (x,y-.029*(v-.5),.016+rz*sqrt(max(.15,1-(x/rx)**2))+.018*bump(y-1.26,0,.06,1),v,t,0,.95)
grid(35,5,strap,leather,'574743',torso)
for v in [0,1]: tube([strap(t,v)[:3] for t in np.linspace(0,1,40)],.003,'aa8862',torso)
for t in [.4,.47]:
    tube([strap(t,v)[:3] for v in [0,.5,1]],.007,'cea780',torso,metal)
for i in range(7):
    x=-.102+i*.013
    for m in [-1,1]:
        path=[]
        for d in [-1,1]:
            u=x+.005*d
            path.append((u,1.035+.65*(u+.08)+m*.007*d,.011+.174*sqrt(1-(u/.255)**2)))
        tube(path,.0018,'edd0a5',hips,cloth,5)
for m in [-1,1]:
    case(.134*m,1.183,.138,.119,.146,.069,'483839',hips)
    case(.134*m,1.22,.157,.125,.055,.053,'74584a',hips)
    if m>0:
        case(.134,1.203,.187,.032,.089,.016,'352e33',hips)
        case(.134,1.20,.20,.019,.02,.014,'e5bb7f',hips,metal)
    else:
        for i in range(2):
            x=-.158+i*.045
            for y,end,r,c in [(1.148,1.321,.014,'2d3238'),(1.293,1.345,.012,'d97937'),(1.345,1.364+.025*i,.006,'b9c5c1')]:
                tube([(x,y,.2),(x,end,.2)],r,c,torso,metal,10)
            case(x,1.192,.206,.042,.105,.025,'644438',hips)
# Compact diagnostic with trace and keys
for w,h,z,c,material in [(.089,.112,.175,'20252f',leather),(.078,.098,.195,'a09278',metal),
                         (.068,.085,.204,'263440',metal),(.053,.044,.212,'53d6cb',lamp)]:
    case(-.074,1.526,z,w,h,.018,c,chest,material)
tube([(-.096+i*.005,1.526+.011*u,.223) for i,u in enumerate([0,0,.4,-.9,1.2,-.1,0,.25,0,0])],.0016,'d8ffea',chest,lamp)
for i in range(3): case(-.092+.017*i,1.493,.216,.009,.006,.008,'eac092',chest,metal)

for s in [-1,1]:
    # Long narrow limbs, thumbs opposed, fingers curled inward at rest.
    arm=bone("arm"+str(s),chest,[s*.21,raise_shoulders(1.573),0])
    elbow=bone("elbow"+str(s),arm,[s*.276,1.235,-.016])
    hand=bone("hand"+str(s),elbow,[s*.301,.963,.068])
    def sleeve(x,y,z): return arm,elbow,fade((1.304-y)/.138)
    def side(rings,col,rig,*args,**kwargs):
        loft([(y,s*x,z,rx,rz,ao) for y,x,z,rx,rz,ao in rings],col,rig,*args,**kwargs)
    side([(.966,.304,.071,.054,.052,.7),(1.047,.298,.048,.061,.063,.84),
          (1.136,.292,.014,.07,.079,1),(1.207,.278,-.012,.063,.07,.87),
          (1.24,.276,-.015,.075,.084,.99),(1.285,.271,-.013,.067,.076,.91),
          (1.417,.241,.003,.082,.086,1),(1.525,.221,0,.092,.097,.94),
          (1.58,.211,0,.084,.087,.84),(1.64,.19,0,.034,.06,.88)],
          '394e65',sleeve,detail=5,wrinkle=.004)
    side([(1.492,.239,0,.095,.109,.83),(1.503,.238,0,.096,.109,1),
          (1.583,.219,0,.09,.108,.92),(1.63,.195,0,.071,.092,1),(1.66,.158,0,.022,.071,1)],
          'aa896b',arm,cloth,28,3,.82)
    side([(.944,.303,.073,.056,.064,.78),(.954,.303,.071,.069,.069,.98),
          (1.007,.301,.057,.07,.073,1),(1.019,.301,.055,.061,.064,.81)],'90745f',elbow)
    for y,x,z,rx,rz,rig in [(.952,.303,.072,.067,.068,elbow),(1.493,.239,0,.095,.109,arm),
                             (1.011,.301,.056,.069,.071,elbow)]:
        tube([(x*s+rx*sin(a),y,z+rz*cos(a)) for a in np.linspace(0,2*pi,33)],.005,'674f44',rig)
    side([(.846,.307,.092,.018,.031,.73),(.872,.31,.085,.031,.053,1),
          (.921,.308,.083,.032,.048,1),(.959,.303,.069,.034,.04,.72),
          (.985,.301,.062,.033,.039,.55)],'78b7ad',hand,skin,18,3)
    for j in range(4):
        z=.046+.026*j
        y=.769+.014*abs(j-1.65)
        tube([(s*x,h,z+shift) for x,h,shift in [(.312,.882,0),(.318,.84,0),(.313,y+.034,.001),
            (.298,y+.005,.005),(.29,y,.006),(.286,y,.006)]],
            [.014,.013,.012,.01,.008,.001],'7ab8ac',hand,skin,10)
    tube([(s*x,y,z) for x,y,z in [(.299,.917,.107),(.284,.888,.126),(.269,.866,.139),
          (.267,.839,.142),(.268,.828,.14)]],[.024,.021,.016,.013,.002],'84bcb1',hand,skin,12)
    # Double-stitched edge of the reinforced shoulder.
    for y,x,r,d in [(1.51,.237,.096,.109),(1.522,.234,.096,.109)]:
        path=[]
        for a in np.linspace(-1.56,1.56,24):
            path.append((s*(x+(r+.002)*cos(a)**.82),y,(d+.002)*np.sign(a)*abs(sin(a))**.82))
        tube(path,.0017,'d2b78e',arm,cloth,6)
    thigh=bone("thigh"+str(s),hips,[s*.102,1.064,0])
    shin=bone("knee"+str(s),thigh,[s*.128,.577,.025])
    foot=bone("foot"+str(s),shin,[s*.145,.128,0])
    leg=lambda x,y,z:(thigh,shin,fade((.639-y)/.126))
    side([(.212,.144,-.016,.059,.058,.75),(.289,.144,-.023,.071,.074,.95),
          (.37,.139,-.022,.079,.09,1),(.467,.133,.003,.077,.08,.85),
          (.551,.128,.023,.074,.088,1),(.604,.126,.023,.08,.091,.98),
          (.672,.12,.013,.089,.096,.89),(.814,.112,0,.102,.111,.89),
          (.939,.103,0,.107,.123,.59),(1.084,.098,0,.109,.127,.52)],
          '424656',leg,detail=5,wrinkle=.0048)
    case(.188*s,.756,.021,.077,.153,.151,'353a45',thigh)
    case(.194*s,.806,.021,.09,.064,.16,'655754',thigh)
    side([(.027,.145,.058,.08,.154,.7),(.066,.145,.055,.082,.151,.96),(.099,.145,.043,.078,.133,1),
          (.144,.145,.003,.068,.085,.89),(.21,.144,-.013,.071,.082,1),(.27,.144,-.013,.078,.083,.98),
          (.284,.144,-.013,.073,.079,.79)],'594948',foot,leather,28,3,.76)
    side([(.002,.145,.057,.084,.155,.53),(.017,.145,.057,.086,.159,.84),
          (.043,.145,.057,.084,.159,1),(.049,.145,.057,.082,.15,1)],'2b2931',foot,leather,26,2,.73)
    for y in [.16,.231,.278]:
        tube([(.145*s+.075*sin(a),y,-.011+.085*cos(a)) for a in np.linspace(0,2*pi,27)],
             .013 if y<.27 else .008,'87664f',foot)
        if y<.27: case(.219*s,y,.014,.023,.036,.054,'be9564',foot,metal)

# Refit the whole coat including sleeves, tabs, stitched seams and harness.
for p,n in zip(mesh['p'][coat_start:],mesh['n'][coat_start:]):
    u=min(1,max(0,(p[1]-1.29)/.28))
    n[1]/=1+.068*6*u*(1-u)/.28
    p[1]=round(raise_shoulders(p[1]),6)
mesh['bones']=bones
print(len(mesh['p']),"vertices",len(mesh['i'])//3,"triangles")
Path(__file__).with_suffix('.tmp').write_text(json.dumps(mesh,separators=(',',':')))
