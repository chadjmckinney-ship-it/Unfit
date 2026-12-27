"""Cindercap gear. python art/cinder_weapons.py <scratch.json>
godot --headless -s art/bake_arms.gd -- --weapons <scratch.json>
Metres, Y up. Spear grips are offset from the shaft origin. Arrow origin is its point.
"""
import json
import sys
from collections import defaultdict
import numpy as np

WOOD, STEEL, LEATHER, CORD = 0, 2, 3, 4
IRON, EDGE, BRASS, STRIPE = '626069', 'd3c6af', 'ca904b', 'ec8729'
parts = defaultdict(lambda: defaultdict(list))
rng = np.random.default_rng(22)
Y = np.array([0., 1., 0.])
X = np.array([1., 0., 0.])
Z = np.array([0., 0., 1.])


def unit(a):
    return a / np.maximum(1e-9, np.linalg.norm(a, axis=-1, keepdims=True))


def skin(grid, kind, tone, flat=False):
    # Rows of closed profiles. Normals run across each seam except on the ground bevels.
    p = np.asarray(grid)
    rows, sides = p.shape[:2]
    a = np.arange((rows-1)*sides)
    b = a + 1 - sides*((a+1) % sides == 0)
    f = np.vstack([np.stack([a, a+sides, b], 1), np.stack([b, a+sides, b+sides], 1)])
    p = p.reshape(-1, 3)
    n = np.cross(p[f[:, 1]]-p[f[:, 0]], p[f[:, 2]]-p[f[:, 0]])
    if flat:
        p = p[f].reshape(-1, 3)
        normals = np.repeat(unit(n), 3, axis=0)
        f = np.arange(len(p)).reshape(-1, 3)
    else:
        normals = np.zeros_like(p)
        for j in range(3):
            np.add.at(normals, f[:, j], unit(n))
        normals = unit(normals)
    x, y, z = p.T
    # Edge burnishing, forge scale, intermittent pitting. Lit texture detail comes from gear.gdshader.
    col = (np.array(list(bytes.fromhex(tone)))/255.)**2.2
    v = np.ones(len(p))
    if kind == STEEL:
        v *= rng.uniform(.74, 1.15, len(p))
    if kind == WOOD:
        v *= .87 + .18*np.sin(np.arctan2(x,z)*13 + np.sin(15*y))
    uv = np.stack([y, x, z, normals[:, 2]**2], axis=1)
    ends = abs(normals[:, 1]) > .8
    uv[ends, 0] = z[ends]
    uv[ends, 3] = 1.
    if kind == CORD:
        uv[:, 0] = np.repeat(np.arange(rows)*.005, sides)
        uv[:, 1] = np.tile(np.arange(sides)/sides, rows)
    parts[name][kind].append((p, normals, v[:, None]*col, uv, f[:, ::-1]))


def tube(centres, radius, kind, tone, width=None, sides=14, ref=X):
    c = np.array(centres, float)
    t = unit(np.gradient(c, axis=0))
    if abs(t[0]@ref) > .95:
        ref = Y
    u = unit(np.cross(t, ref))
    v = np.cross(u, t)
    a = np.arange(sides)*np.pi*2/sides
    rx = np.broadcast_to(radius, len(c))
    rz = np.broadcast_to(width if width is not None else radius, len(c))
    grid = (c[:,None] + (rx[:,None]*np.cos(a))[...,None]*v[:,None]
            - (rz[:,None]*np.sin(a))[...,None]*u[:,None])
    skin(grid, kind, tone)


def rod(a,b,r,tone,kind=STEEL):
    tube(np.linspace(a,b,6), np.array([.001,.96,1,1,.96,.001])*r, kind, tone, sides=10)


def collar(y,r,h,z=0.,rivets=True):
    tube([Y*(y+i*h)+Z*z for i in [-.51,-.5,-.42,.42,.5,.51]],
         np.array([.001,.92,1,1,.92,.001])*r, STEEL, IRON, sides=20)
    for s in (-1,1):
        tube([Y*(y+s*h*.43+i*.0018)+Z*z for i in [-1,0,1]], [r,r+.0018,r], STEEL, BRASS, sides=20)
        if rivets:
            rod(Y*y+Z*z+s*X*r*.94,Y*y+Z*z+s*X*(r+.005),min(.006,h*.2),EDGE)


def wrap(start,end,r,count,lace=False):
    # Overlapping hide turns with a raised seam and crossed sinew stitches.
    for i in range(count):
        h = (end-start)/count
        a = start+i*h
        tube([Y*(a+t*h) for t in [-.05,.06,.33,.9,1.05]], np.array([.9,1,1.025,1,.91])*r,
             LEATHER, ['643953','744660','633d58','59364f'][i%4], sides=18)
        if lace and i:
            for side in [-1,1]:
                for slope in [-1,1]:
                    tube([Y*(a+q*h*.34*slope)+side*X*(r+.002-.002*q*q)+Z*.009*q
                          for q in np.linspace(-1,1,5)],.00155,CORD,'e5b07c',sides=6)
    a = np.linspace(0, count*2*np.pi, count*16)
    tube(np.stack([r*np.cos(a),np.linspace(start,end,len(a)),r*np.sin(a)],1),.0014,LEATHER,'ac7465',sides=6)


def cap(a,b,r,count=5):
    # Swept overlapping fungal scales on the tool socket.
    for i in range(count):
        h = (b-a)/count
        t = np.arange(24)*np.pi/12
        grid = []
        for f,k in [(-.5,.75),(.32,1),(.8,1.12),(1.,1.12),(1.15,.84)]:
            radius = r*k*(1+.05*np.cos(6*t))
            grid.append(np.stack([radius*np.cos(t),a+(f+i+.64*np.sin(t*2+i*.7))*h,radius*np.sin(t)],1))
        skin(grid,LEATHER,['822f2a','ab3b31','c24d3e'][i%3])


def leaf(a,b,r,thick):
    # Forged diamond section with a raised fuller, broad bevel and silver cutting lip.
    for u,v in zip([0,.12,.21,.8,.95],[.12,.21,.8,.95,1.]):
        for s in [-1,1]:
            for side in [-1,1]:
                grid=[]
                for h,w in [(0,.32),(.22,.86),(.36,1),(.62,.76),(.84,.39),(1.,.001)]:
                    row=[]
                    for f in [u,v]:
                        d={0:1,.12:.79,.21:.47,.8:.24,.95:.09,1.:0}[f]
                        row.append([side*thick*d*min(1,w*2),a+h*(b-a),s*f*r*w])
                    grid.append(row if s*side>0 else row[::-1])
                # The blade strips have open sides.
                strip(grid, [IRON, '504f56','a5a2a0','c7b7a3',EDGE][[0,.12,.21,.8,.95].index(u)])


def strip(grid,tone):
    # Keep the front two triangles of each two-sided profile.
    skin(grid, STEEL, tone, True)
    p,n,c,uv,f=parts[name][STEEL][-1]
    parts[name][STEEL][-1]=(p,n,c,uv,f[::2])


name='alloy_spear'
tube([Y*y for y in np.linspace(-.67,.94,64)],.022,WOOD,'b58153',sides=20)
collar(-.65,.027,.063)
# +Y points toward the tip. Keep the socket binding separate from the grips.
wrap(-.36,-.04,.026,13)
wrap(.375,.625,.025,11)
wrap(.66,.785,.025,6)
for y in [-.37,-.03,.8]:
    collar(y,.029,.025)
# Give the new front collars their own finish without changing the
# random sequence shared by the blade and the remaining weapons.
finish_state = rng.bit_generator.state
for y in [.365,.635]:
    collar(y,.029,.025)
rng.bit_generator.state = finish_state
for y in [-.48,-.44]:
    tube([Y*(y+i) for i in [0,.022]],.0226,STEEL,STRIPE,sides=20)
cap(.82,.971,.046)
leaf(.89,1.43,.091,.026)
for s in [-1,1]:
    tube([[.013,.775,.017],[.028,.74,.05],[.035,.712+s*.017,.10],[.018,.68+s*.039,.149]],
         [.003,.010,.009,.004],LEATHER,'e99a39',.002,ref=Y)

name='arrow'
tube([Y*y for y in [-.846,-.84,-.15,-.035]],.007,WOOD,'c79669')
leaf(-.091,0,.019,.009)
for y in [-.835,-.675,-.66,-.245,-.22,-.098]:
    collar(y,.0085,.011,rivets=False)
for j in range(3):
    a=j*2*np.pi/3
    d=X*np.cos(a)+Z*np.sin(a)
    for i in range(11):
        h=-.82+i*.012
        tube([Y*h,Y*(h-.004)+d*.013,Y*(h-.012)+d*(.035-i*.0019)],
             [.007,.007,.006],LEATHER,'b24136' if i%2 else '91312d',.0015,sides=6,ref=Y)

# A fire-hardened point cut from the shaft, split-wood flights and pale bark ties.
# Match the alloy nock and tip so the draw mechanics stay identical.
name='wooden_arrow'
tube([Y*y for y in [-.846,-.843,-.16,-.064,-.045,-.022,0]],
     [.001,.0075,.0075,.009,.008,.005,.0002],WOOD,'da9951',sides=12)
for y in [-.834,-.68,-.661,-.24,-.112]:
    tube([Y*(y+i) for i in [-.007,-.006,.006,.007]],
         [.007,.009,.009,.007],WOOD,'764124',sides=12)
for j in range(3):
    d=X*np.cos(j*2*np.pi/3)+Z*np.sin(j*2*np.pi/3)
    for i in range(12):
        h=-.82+i*.012
        tube([Y*h,Y*(h-.004)+d*.014,Y*(h-.018)+d*(.037-i*.002)],
             [.006,.007,.006],WOOD,'fff2bc' if i%4 else 'c28c49',.0014,sides=6,ref=Y)

name='bow_grip'
tube([Y*y for y in [-.13,.13]],.022,WOOD,'ab6b3f')
wrap(-.102,.102,.026,9)
for s in [-1,1]:
    collar(.119*s,.031,.034)
name='limb'
# The tip sits behind the riser. Each limb bends about its collar as the string comes back.
t=np.linspace(0,1,42)
curve=np.stack([t*0,t*.627,-.119*np.sin(np.pi*t)+.158*t**2+.048*np.sin(2*np.pi*t)**3],1)
r=.025-.014*t+.006*np.sin(t*np.pi)
tube(curve,r,WOOD,'966138',r*1.12,20)
for side in [-1,1]:
    tube(curve+side*X*r[:,None]*.93-Z*.002,.0025,STEEL,'ce8433',sides=8)
for i in range(6):
    start=1+i*4
    pts=curve[start:start+13]
    u=np.linspace(0,1,len(pts))
    w=.033*(1.-i*.073)*np.sin(np.pi*(.16+.84*u))+.0004
    path=pts-Z*(r[start:start+13,None]+.011*np.sin(np.pi*u)[:,None])
    tube(path,w,LEATHER,['932f28','b74436','aa392f'][i%3],w*.56)
    for s in [-1,1]:
        tube(path+s*X*w[:,None]*.92-Z*.003,.00185,LEATHER,'df7754',sides=6)
tube(curve[-6:], [.011,.016,.018,.018,.016,.014],STEEL,IRON)
rod(curve[-1],curve[-1]+Y*.015-Z*.014,.015,EDGE)

name='cinder_hatchet'
haft=[(-.19,0,.032),(-.165,0,.026),(.10,0,.024),(.166,.012,.028),(.23,.016,.03),(.31,-.006,.038),(.39,0,.037),(.442,0,.028)]
tube([[0,y,z] for y,z,r in haft],[r for y,z,r in haft],WOOD,'be8451',[r*1.28 for y,z,r in haft],20)
wrap(-.144,.102,.033,10,True)
collar(-.166,.038,.039)
cap(.397,.45,.041,4)
collar(.313,.046,.038)
t=np.linspace(0,2*np.pi,32)
tube(np.stack([.007*np.sin(2*t),-.181-.112*np.sin(t*.5),.034*np.sin(t)],1),.0045,LEATHER,'6f3d3f',sides=8)
# The cheek narrows at the eye, flares to a hook, and grinds down to a fine edge.
sections=[(.132,-.277,-.277),(.168,-.248,-.296),(.199,-.219,-.305),(.231,-.191,-.311),
          (.255,-.152,-.313),(.268,-.103,-.313),(.266,-.059,-.311),(.248,-.015,-.303),
          (.276,.025,-.295),(.338,.045,-.285),(.379,.042,-.279),(.412,.023,-.269)]
# Cross sections from spine to lip.
profile=[]
for i,(y,back,front) in enumerate(sections):
    b=1 if i else .06
    w=min(.04,(back-front)*.67)
    profile.append([[x*b,y,z] for x,z in [(.022,back),(.03,back-.009*b),(.015,front+w),(.001,front),
                                             (-.001,front),(-.015,front+w),(-.03,back-.009*b),(-.022,back)]])
for i,tone in enumerate(['968a80',IRON,EDGE,'fff3d0',EDGE,IRON,'968a80',IRON]):
    strip([[row[(i+1)%8],row[i]] for row in profile],tone)
skin([[[0,.412,-.09]]*8,profile[-1]],STEEL,IRON,True)
for side in [-1,1]:
    rod([side*.041,.31,-.032],[side*.036,.403,-.082],.014,IRON)
    rod([side*.045,.339,-.047],[side*.055,.339,-.047],.009,BRASS)
    strip([[[side*.023,.275,z],[side*.024,.41,z+.011]] for z in ([-.183,-.164] if side<0 else [-.164,-.183])],STRIPE)

name='breaker_maul'
tube([Y*y for y in np.linspace(-.205,.762,48)],.026,WOOD,'b07949',sides=20)
for a,b in [(-.145,.129),(.348,.58)]:
    wrap(a,b,.032,10,True)
collar(-.18,.037,.05)
collar(.595,.04,.032)


def billet(z0,z1,w,h,bevel,tone,y=.73):
    # Chamfered rectangular forging, relieved both around the rim and at the ends.
    grid=[]
    for z,k in [(z0,.89),(z0+bevel,1),(z1-bevel,1),(z1,.89)]:
        corners=[(w,h*.76),(w*.78,h),(-w*.78,h),(-w,h*.76),(-w,-h*.76),(-w*.78,-h),(w*.78,-h),(w,-h*.76)]
        grid.append([[x*k,y+v*k,z] for x,v in corners[::-1]])
    skin([[[0,y,z0]]*8,*grid,[[0,y,z1]]*8],STEEL,tone,True)


billet(-.23,-.088,.107,.151,.012,IRON)
billet(-.232,-.207,.106,.15,.006,'99938c')
billet(-.16,-.127,.108,.152,.002,STRIPE)
billet(-.103,.157,.061,.112,.01,'423d43')
billet(.108,.192,.081,.104,.013,'766f66')
# Inset red compression ribs and the two bolted cheek straps.
for s in [-1,1]:
    for i in range(10):
        z=-.09+.021*i
        tube([[s*.065,.621,z],[s*.07,.645,z],[s*.071,.805,z],[s*.064,.836,z]],
             [.006,.014,.014,.007],WOOD,['842622','b2402d','9e372a'][i%3],.012)
    for h in [.619,.842,.666,.79]:
        path=[[s*x,h,z] for x,z in [(.071,-.112),(.087,-.083),(.09,.018),(.086,.09),(.066,.137)]]
        tube(path,.009,STEEL,IRON if h in [.619,.842] else '908981',.018,10)
        rod([s*.095,h,.012],[s*.105,h,.012],.009,BRASS)
    for h in [.62,.84]:
        rod([s*.05,h,.104],[s*.069,h,-.13],.022,'807469')

out={}
for key,groups in parts.items():
    out[key]={}
    for kind,meshes in groups.items():
        offsets=np.cumsum([0]+[len(m[0]) for m in meshes])
        p,n,c,uv=(np.concatenate([m[j] for m in meshes]) for j in range(4))
        f=np.concatenate([m[-1]+offset for m,offset in zip(meshes,offsets)])
        out[key][kind]={k:v.round(6).flatten().tolist() for k,v in zip('pncui',(p,n,c,uv,f))}
with open(sys.argv[1],'w') as file:
    json.dump(out,file)
