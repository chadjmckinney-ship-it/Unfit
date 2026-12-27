"""Issa, metres, Y up, looking along +Z.
From project root: python art/issa.py (NumPy, Pillow), then godot --headless --path . -s art/bake_issa.gd
art/issa_head.png supplies skin and fin colours. Source model and clips: art/characters/issa/issa_mixamo_base.glb.
"""
import json, sys
sys.dont_write_bytecode=True
from pathlib import Path
import numpy as np
from math import pi, sin, cos

bones = []
def bone(name, parent, xyz):
    bones.append([name, parent, xyz])
    return len(bones)-1

from issa_mixamo import load, unit
names,xyz,clips,costume=load(bone)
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

# The measured head's eye line was 1.97 m. Fit it to the Meshy neck without
# changing any socket, lid or lash coordinates relative to one another.
from issa_head import make_head
head = names.index("Head")
neck = names.index("Neck")
jaw = bone("jaw",head,[0,1.897,.052])
make_head(grid,loft,bone,head,neck,jaw)
scale = .908
def fit(p):
    return (np.array(p)-[0,1.97,0])*scale+[0,1.756,-.023]
for b in bones[jaw:]:
    b[2]=fit(b[2]).tolist()
mesh['p']=fit(mesh['p']).round(6).tolist()
for pair in mesh['blinks']:
    for lid in pair:
        lid[1]=(np.asarray(lid[1])*scale).round(6).tolist()

def make_hand(side,s):
    wrist=names.index(side+'Hand')
    arm=names.index(side+'ForeArm')
    base=xyz[wrist]
    along=unit(base-xyz[arm])
    across=unit(np.array([0.,0.,1.])-along*along[2])
    inward=s*np.cross(along,across)
    # Millimetres in a frame aligned with the forearm, thumb toward +across.
    def point(y,x=0,z=0):
        return base+.001*(along*y+across*x+inward*(z+6))
    def palm(t,v):
        y,w,h,offset,shade=curve(palm_rings,t)
        a=2*pi*v
        arch=2.6*sin(a)**2*fade((y-40)/35)
        return (*point(y,w*sin(a),offset+h*cos(a)+arch),v,t,0,shade)
    palm_rings=np.array([[0,32,25,0,.55],[29,36,26,0,.68],[45,39,24,0,.86],
                        [65,43,21,0,1],[87,43,18,0,1],[97,40,15,0,.95],
                        [103,30,10,0,.86],[107,8,2,0,.76],[107,0,0,0,.76]])
    grid(24,32,palm,skin,'679991',lambda x,y,z:(arm,wrist,fade((np.dot([x,y,z]-base,along)-.01)/.035)),True,s>0)
    # Recessed lining hides the cut edge even as the palm moves inside the sleeve.
    def lining(t,v):
        a=2*pi*v
        return (*point(26+6*t,(56-28*t)*sin(a),(51-32*t)*cos(a)-4),v,t,0,.8-.42*t)
    grid(3,32,lining,leather,'685145',arm,True,s>0)

    # Each finger has its own pivot. Build a continuous tapered surface along
    # a gently curled centreline, with staggered knuckles and rounded pads.
    for j,(name,x,y,length,radius) in enumerate([
            ('Little',-30,85,65,9.1),('Ring',-10,90,79,10.2),
            ('Middle',10,92,85,10.7),('Index',30,88,79,10.2),
            ('Thumb',25,48,74,14)]):
        thumb=name=='Thumb'
        pivot=point(y,x,7 if thumb else 0)
        joint_name=side+'Hand'+name+'1'
        if joint_name in names:
            joint=names.index(joint_name)
            bones[joint][2]=pivot.tolist()
        else:
            joint=bone(joint_name,wrist,pivot.tolist())
        flex_axis=unit(np.cross(along,inward))
        curls.append([joint,flex_axis.tolist(),j,s])
        # The thumb opposes the other fingers. The little finger curls most.
        if thumb:
            path=np.array([[0,-12,-4,1.03],[8,3,3,1.04],[19,13,11,.91],
                           [32,20,18,.8],[48,24,23,.72],[57,24,24,.55],[61,24,24,.03]])
        else:
            curl=.93-.14*j
            path=np.array([[a*length,(j-1.5)*b,c*curl*length,r] for a,b,c,r in
                [(-.16,0,0,.97),(.08,.3,0,1.05),(.29,1.6,.04,.95),(.48,2.7,.11,.98),
                 (.61,3.2,.21,.84),(.76,3.6,.36,.87),(.84,3.8,.51,.76),
                 (.88,3.9,.61,.52),(.89,4,.65,.04)]])
        def digit(t,v):
            q=curve(path,t)
            def direction(u):
                dy,dx,dz=curve(path,u)[:3]
                return along*dy+across*dx+inward*dz
            axis=unit(direction(min(1,t+.01))-direction(max(0,t-.01)))
            e=unit(np.cross(axis,across))
            f=np.cross(e,axis)
            a=2*pi*v
            section=(e*cos(a)+f*sin(a)*.92)*max(.025,q[3])*radius
            p=pivot+.001*(direction(t)+section)
            return (*p,v,t,0,.82+.17*fade(t*4)+.05*cos(a))
        def weight(px,py,pz):
            return wrist,joint,fade((np.dot(np.array([px,py,pz])-pivot,along)*1000+6)/21)
        grid(20,12,digit,skin,'6b9b93',weight,True,True)

curls=[]
make_hand('Left',1)
make_hand('Right',-1)
mesh.update(bones=bones,clips=clips,costume=costume,curls=curls)
print(len(mesh['p']),"detail vertices,",len(costume['p']),"costume vertices,",len(bones),"joints")
Path(__file__).with_suffix('.tmp').write_text(json.dumps(mesh,separators=(',',':')))
