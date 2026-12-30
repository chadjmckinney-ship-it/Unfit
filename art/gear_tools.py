"""What the gear scripts carve with: tubes, collars, hide wraps, forged leaves and billets.
begin(part) starts a part, save(path) writes them all for art/bake_arms.gd. Metres, Y up.
"""
import json
from collections import defaultdict
import numpy as np

WOOD, STONE, STEEL, LEATHER, CORD = 0, 1, 2, 3, 4
IRON, EDGE, BRASS, STRIPE = '626069', 'd3c6af', 'ca904b', 'ec8729'
name = ''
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
    if kind == STONE:
        # Ironstone: dark, chipped, with rust where the ore shows
        v *= rng.uniform(.72, 1.2, len(p))
        ore = np.clip((np.sin(31*x+2.1*np.sin(23*z)+4)*np.sin(27*y+3*np.sin(19*z)+1)-.42)*3.2, 0, 1)
        col = col*(1-ore[:, None]) + np.array([.23, .062, .022])*ore[:, None]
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


def wrap(start,end,r,count,lace=False,tones=('643953','744660','633d58','59364f'),seam='ac7465'):
    # Overlapping hide turns with a raised seam and crossed sinew stitches.
    for i in range(count):
        h = (end-start)/count
        a = start+i*h
        tube([Y*(a+t*h) for t in [-.05,.06,.33,.9,1.05]], np.array([.9,1,1.025,1,.91])*r,
             LEATHER, tones[i%4], sides=18)
        if lace and i:
            for side in [-1,1]:
                for slope in [-1,1]:
                    tube([Y*(a+q*h*.34*slope)+side*X*(r+.002-.002*q*q)+Z*.009*q
                          for q in np.linspace(-1,1,5)],.00155,CORD,'e5b07c',sides=6)
    a = np.linspace(0, count*2*np.pi, count*16)
    tube(np.stack([r*np.cos(a),np.linspace(start,end,len(a)),r*np.sin(a)],1),.0014,LEATHER,seam,sides=6)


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


def leaf(a,b,r,thick,tones=(IRON, '504f56','a5a2a0','c7b7a3',EDGE)):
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
                strip(grid, tones[[0,.12,.21,.8,.95].index(u)])


def strip(grid,tone):
    # Keep the front two triangles of each two-sided profile.
    skin(grid, STEEL, tone, True)
    p,n,c,uv,f=parts[name][STEEL][-1]
    parts[name][STEEL][-1]=(p,n,c,uv,f[::2])


def billet(z0,z1,w,h,bevel,tone,y=.73):
    # Chamfered rectangular forging, relieved both around the rim and at the ends.
    grid=[]
    for z,k in [(z0,.89),(z0+bevel,1),(z1-bevel,1),(z1,.89)]:
        corners=[(w,h*.76),(w*.78,h),(-w*.78,h),(-w,h*.76),(-w,-h*.76),(-w*.78,-h),(w*.78,-h),(w,-h*.76)]
        grid.append([[x*k,y+v*k,z] for x,v in corners[::-1]])
    skin([[[0,y,z0]]*8,*grid,[[0,y,z1]]*8],STEEL,tone,True)


def begin(part):
    global name
    name = part


def save(path):
    out={}
    for key,groups in parts.items():
        out[key]={}
        for kind,meshes in groups.items():
            offsets=np.cumsum([0]+[len(m[0]) for m in meshes])
            p,n,c,uv=(np.concatenate([m[j] for m in meshes]) for j in range(4))
            f=np.concatenate([m[-1]+offset for m,offset in zip(meshes,offsets)])
            out[key][kind]={k:v.round(6).flatten().tolist() for k,v in zip('pncui',(p,n,c,uv,f))}
    with open(path,'w') as file:
        json.dump(out,file)
