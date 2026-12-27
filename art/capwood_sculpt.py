"""Fused muscle volumes use the shared Blender sculpt. Membranes, plates and
filaments use oriented rings, with rig weights and tissue coordinates baked in.
Metres, Y up, facing -Z. See capwood_fauna.py for the entry point.
"""
from math import sin, cos, pi, exp
from pathlib import Path
import json
from sculpt import Body, V, np, skin, weights, tones, shade, col

HIDE, PEARL, BARK, GILL, WINE, ENAMEL, EYE, LIGHT, RESIN, MOSS, COAL, CAP, INCLUSION, DRIP = range(14)
tau = 2*pi
sides = (('l', -1), ('r', 1))

def unit(p):
    return p/max(1e-10, np.linalg.norm(p))

def tint(a, b, t):
    t = np.clip(t, 0, 1)
    return col(a)*(1-t)+col(b)*t

class Creature:
    def __init__(self, name):
        self.name = name
        self.bones, self.names = [], []
        self.data = {key: [] for key in 'p n c uv b w i'.split()}
        self.rng = np.random.default_rng(213)
        self.skin = Body()

    def bone(self, name, parent, at):
        assert name not in self.names
        self.bones.append([name, self.names.index(parent) if parent else -1, list(at)])
        self.names.append(name)

    def chain(self, prefix, parent, points):
        for i, p in enumerate(points, 1):
            name = prefix+str(i)
            self.bone(name, parent, p)
            parent = name

    def add(self, p, n, c, rig, f, mat, uv=None):
        count = len(p)
        if isinstance(rig, str):
            b = np.zeros((count,4), int)
            b[:,0] = self.names.index(rig)
            w = np.zeros((count,4))
            w[:,0] = 1
        else:
            b = np.argsort(-rig, axis=1)[:,:4]
            w = np.take_along_axis(rig,b,axis=1)
            w /= w.sum(1,keepdims=True)
        assert np.isfinite(p).all() and np.isfinite(w).all()
        if uv is None:
            uv = np.zeros((count,2))
        tags = np.column_stack([uv, np.broadcast_to(mat,count)])
        off = len(self.data['p'])//3
        for key, a in zip(('p','n','c','uv','b','w','i'), (p,n,np.sqrt(np.clip(c,0,1)),tags,b,w,f[:,::-1]+off)):
            self.data[key].extend(a.round(6).ravel().tolist())

    def fuse(self, cell, faces, mat, softness, paint=None, body=None):
        body = body or self.skin
        p,n,f = skin(body,cell,faces)
        rgb = tones(body,p,softness*.5)
        if paint:
            rgb = paint(p,n,rgb)
        rgb *= shade([body],p,n)[:,None]
        self.add(p,n,rgb,weights(body,p,self.names,softness),f,mat)

    def ring(self, bone, rows, cols, sample, mat, flip=False, blend=None):
        # Rings share seam vertices. Coordinates are circular radians and radial t.
        pts, rgb, uv = [], [], []
        for i in range(rows+1):
            t = i/rows
            for j in range(cols):
                a = tau*j/cols
                point, paint = sample(a,t)
                pts.append(point)
                rgb.append(col(paint) if isinstance(paint,str) else paint)
                uv.append((a,t))
        p = np.asarray(pts)
        a = np.arange(rows*cols)
        b = np.where(a%cols==cols-1, a-cols+1, a+1)
        f = np.vstack([np.stack([a,b,a+cols],1),np.stack([b,b+cols,a+cols],1)])
        if flip:
            f = f[:,::-1]
        n = np.zeros_like(p)
        cross = np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
        for k in range(3):
            np.add.at(n,f[:,k],cross)
        n /= np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
        uv = np.asarray(uv)
        self.add(p,n,np.array(rgb),blend(uv) if blend else bone,f,mat,uv)

    def oval(self, bone, at, r, tone, mat, cols=10, rows=6):
        def sample(a,t):
            b = pi*(.999*t-.4995)
            return at+V(r[0]*cos(a)*cos(b), r[1]*sin(b), r[2]*sin(a)*cos(b)), tone
        self.ring(bone,rows,cols,sample,mat,True)

    def strand(self, bone, points, radii, colors, mat, cols=6):
        points = np.array(points)
        axis = V(1,0,0)
        frames = []
        for i, pt in enumerate(points):
            tangent = unit(points[min(i+1,len(points)-1)]-points[max(0,i-1)])
            if abs(tangent@axis)>.97:
                axis = V(0,1,0) if abs(tangent[1])<.9 else V(0,0,1)
            side = unit(np.cross(tangent,axis))
            axis = np.cross(side,tangent)
            frames.append((axis,side))
        def sample(a,t):
            i = round(t*(len(points)-1))
            x,y = frames[i]
            return points[i]+radii[i]*(cos(a)*x+sin(a)*y), colors if isinstance(colors,str) else colors[i]
        self.ring(bone,len(points)-1,cols,sample,mat)

    def drop(self, bone, start, length, size):
        tip = start-V(0,length,0)
        self.strand(bone,[start,tip],[min(size*.21,.0075),min(size*.105,.005)],'ae5424',ENAMEL,5)
        self.oval(bone,tip,V(.84,1.25,.84)*size,'ffad32',LIGHT,8,5)

    def save(self):
        self.data['bones'] = self.bones
        path = Path(__file__).with_name(self.name+'.tmp')
        path.write_text(json.dumps(self.data,separators=(',',':'),allow_nan=False))
        print(self.name, len(self.bones),'bones',len(self.data['i'])//3,'triangles',flush=True)

def legs(m, front, rear):
    for s, k in sides:
        for prefix, parent, points in [('f','chest',front),('h','body',rear)]:
            m.chain(prefix+s,parent,[V(x*k,y,z) for x,y,z in points])

def limb(b, name, points, widths, color, blend=.6):
    for i,(a,c) in enumerate(zip(points,points[1:])):
        b.cone(name+str(i+1),a,c,widths[i],widths[i+1],color,widths[i+1]*blend,True)

def eyes(m, at, r, iris, direction=(.88,.1,-.46)):
    for s,k in sides:
        p = V(*at)*V(k,1,1)
        d = unit(V(*direction)*V(k,1,1))
        m.oval('head',p,V(1.12,1.03,1.18)*r,'241822',ENAMEL,14,9)
        m.oval('head',p+d*r*.38,V(1,1,1)*r,iris,EYE,14,9)
        m.oval('head',p+d*r*.94,V(.62,.72,.62)*r,'0c0914',EYE,12,8)
        m.oval('head',p+d*r*1.39+V(0,.39,-.12)*r,V(.13,.13,.13)*r,'ffebc8',LIGHT,7,4)
