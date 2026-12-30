"""Ribway 02, in metres, local +Y up, skull at -Z.

Run from the project directory, using the same temporary path for both steps:
    blender -b --factory-startup -t 8 -P art/ribway.py -- <path-to-ribway.bin>
    godot --headless -s art/bake_ribway.gd -- <path-to-ribway.bin>
The baked resource is the source of both rendering and collision in Godot.
"""
from pathlib import Path
from math import sin, cos, exp, pi, sqrt
import sys
import bpy, bmesh, struct
from mathutils import Vector, Matrix, noise
import numpy as np

if '--' not in sys.argv or sys.argv.index('--')+1>=len(sys.argv):
    raise SystemExit("Pass the output file after --")
path=Path(sys.argv[sys.argv.index('--')+1])

bpy.ops.wm.read_factory_settings(use_empty=True)
V, F = [], []
pieces=[]

def normalize(a):
    return a / max(np.linalg.norm(a),1.e-8)

def curve(points,n):
    a=np.array(points,float)
    p=np.vstack([2*a[0]-a[1],a,2*a[-1]-a[-2]])
    out=[]
    for i in range(len(a)-1):
        x,y,z,w=p[i:i+4]
        for t in np.arange(n)/n:
            out.append(y+.5*t*((z-x)+t*((2*x-5*y+4*z-w)+t*(3*y-3*z+w-x))))
    return out+[a[-1]]

def tube(rows,sides=22,steps=3,ref=(1,0,0),phase=0,rough=.018,flute=.045):
    rings=curve(rows,steps)
    points=np.array(rings)[:,:3]
    start=len(V)
    t0=np.array(ref,float)
    for i,(x,y,z,width,depth) in enumerate(rings):
        d=normalize(points[min(i+1,len(rings)-1)]-points[max(0,i-1)])
        v=normalize(np.cross(d,t0))
        t0=np.cross(v,d)
        for j in range(sides):
            a=j*2*pi/sides
            k=1+flute*cos(3*a+phase+i*.055)+rough*(cos(a*7+phase+i*.27)+.48*sin(a*11-i*1.65))
            pt=points[i]+k*(t0*cos(a)*width+v*sin(a)*depth)
            V.append(tuple(pt))
            if i:
                l=start+(i-1)*sides+j
                r=start+(i-1)*sides+(j+1)%sides
                F.append((l,r,r+sides,l+sides))
    F.append(tuple(range(start,start+sides))[::-1])
    F.append(tuple(range(len(V)-sides,len(V))))

def ball(center,size,tilt=0.,n=22):
    origin=Vector(center)
    rot=Matrix.Rotation(tilt,3,'Z')
    start=len(V)
    for j in range(1,n//2):
        w=pi*j/(n//2)
        for i in range(n):
            a=i*2*pi/n
            V.append(tuple(origin+rot@Vector((size[0]*sin(w)*cos(a),size[1]*sin(w)*sin(a),size[2]*cos(w)))))
            if j>1:
                l=start+(j-2)*n+i
                r=start+(j-2)*n+(i+1)%n
                F.append((l,l+n,r+n,r))
    for side in [1,-1]:
        k=len(V)
        V.append(tuple(origin+Vector((0,0,side*size[2]))))
        base=start if side==1 else k-1-n
        for i in range(n):
            face=(k,base+i,base+(i+1)%n)
            F.append(face if side>0 else face[::-1])

def active(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj

def build(name):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(V,[],F)
    mesh.update()
    V.clear()
    F.clear()
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    active(obj)
    return obj

def apply(obj,kind,**params):
    active(obj)
    mod=obj.modifiers.new('fossil',kind)
    for k,v in params.items(): setattr(mod,k,v)
    bpy.ops.object.modifier_apply(modifier=mod.name)

def remesh(obj,step):
    active(obj)
    obj.data.remesh_voxel_size=step
    bpy.ops.object.voxel_remesh()
    apply(obj,'SMOOTH',factor=.74,iterations=4)

def sat(t):return max(0.,min(1.,t))

def finish(obj,maximum,sigma,stretch=(1.,1.,1.),face=False):
    mesh=obj.data
    mesh.update()
    normals=[v.normal.copy() for v in mesh.vertices]
    for vert,n in zip(mesh.vertices,normals):
        p=vert.co
        x,y,z=p
        v=Vector((x*stretch[0],y*stretch[1],z*stretch[2]))
        a=noise.noise(p*.82)
        b=noise.noise(v*2.8)
        c=noise.noise(v*6.2)
        d=noise.noise(p*4.8)
        # Thin pits and worn ridges, broad fluting, granular fractures in the exposed crest.
        k=sigma*(.74*a+.42*b+.21*c+.17*d)
        pit=sat((noise.noise(p*2.83)+d*.31-.32)*3.4)
        k-=sigma*1.24*pit*pit
        if face:
            # Preserve a crisp, flush edge around each socket.
            for ox,oy,oz,r,t in orbits:
                v=Vector((abs(x)-ox,y-oy,z-oz))
                depth=v.dot(D)
                if depth<-.22 or depth>.72 or abs(v.z)>1.64:continue
                radius=sqrt((v.dot(T)/r)**2+(v.dot(B)/t)**2)
                k+=.082*sat(1-abs(radius-1.09)*5.2)*sat(2.+7.*depth)
            if z<-28.:
                k+=.038*sin(x*13.2+z*.4+.8*a)*sat((-28-z)/2.)
        vert.co=p+n*k
    mesh.update()
    mesh.calc_loop_triangles()
    count=len(mesh.loop_triangles)
    if count>maximum:apply(obj,'DECIMATE',ratio=maximum/count,use_collapse_triangulate=True)
    apply(obj,'TRIANGULATE')
    pieces.append(obj.data)
    print('Part',obj.name,len(obj.data.polygons),flush=True)

def loft(lines):
    base=len(V)
    L=len(lines[0])
    for i,row in enumerate(lines):
        V.extend(row)
        if not i:continue
        for j in range(L):
            a=base+(i-1)*L+j
            b=base+(i-1)*L+(j+1)%L
            F.append((a,b,b+L,a+L))
    F.append(tuple(range(base,base+L))[::-1])
    F.append(tuple(range(len(V)-L,len(V))))

# A continuous spatulate cranium. The nose is a wide, low, scalloped plate.
lines=[]
for z,w,h,m,low,skew in curve([
 (-31.14,.25,.25,.14,-.01,-.14),(-30.99,1.12,.42,.23,-.08,-.1),
 (-30.48,2.04,.56,.28,-.15,-.07),(-29.65,2.45,.79,.33,-.27,-.05),
 (-28.4,2.56,1.18,.37,-.25,-.02),(-27.29,2.66,1.89,.54,-.37,0.),
 (-25.85,2.9,3.00,.86,-.51,.01),(-24.57,3.13,3.79,1.27,-.47,.01),
 (-23.15,3.02,4.52,1.76,-.23,.08),(-21.6,2.84,5.23,2.34,.54,.08),
 (-20.55,2.66,5.62,2.89,1.43,.07),(-19.71,2.49,5.81,3.33,1.67,.09),
 (-18.75,2.10,5.63,3.8,2.08,.11),(-18.02,1.56,5.2,3.89,2.87,.03),
 (-17.43,.84,4.72,4.04,3.4,.03),(-17.15,.46,4.43,4.03,3.75,0.)
 ],5):
    line=[]
    for u in range(88):
        a=2*pi*u/88; s=sin(a); c=cos(a)
        x=w*s+skew
        y=m+(h-m)*c**1.48 if c>0 else m-(m-low)*abs(c)**.7
        y+=sat(c*2)*(.079*cos(s*10.+.25*z)+.072*cos(s*4.6-.07*z))+.027*x
        line.append((x,y,z))
    lines.append(line)
loft(lines)
for s in [-1,1]:
    # A shallow dish with a rolled outer edge runs right into the broad cheek blade.
    lines=[]
    for z,inner,outer,h,drop,rise,th in curve([
        (-28.47,1.92,2.54,.60,.21,.16,.12),
        (-27.65,1.66,3.36,.84,.34,.32,.16),
        (-26.32,1.58,4.21,1.24,.39,.82,.25),
        (-24.74,1.87,4.92,1.83,.5,1.04,.27),
        (-23.41,1.89,5.16,2.14,.44,1.,.28),
        (-22.34,1.65,5.22,2.43,.42,.61,.27),
        (-21.36,1.85,5.12,2.49,.4,.29,.35),
        (-20.57,2.18,4.91,2.38,.64,.01,.39),
        (-19.97,3.41,4.9,1.81,.45,.11,.34),
        (-19.57,3.99,4.99,.43,.26,.2,.31),
        (-19.32,4.18,4.88,-.77,.04,.15,.23)
        ],5):
        line=[]
        for j in range(48):
            a=2*pi*j/48
            f=.5-.5*cos(a)
            x=inner+(outer-inner)*f
            y=h-drop*sin(.5*pi*f)**.7+rise*f**4+th*(1+.29*f)*(1 if sin(a)>0 else -1)*abs(sin(a))**.46
            y+=.13*s*f+.024*sin(4*z+s)
            line.append((s*x,y,z+.12*s*f))
        lines.append(line)
    loft(lines)
    # Knife edge follows the flare into the buried trailing spur.
    tube([(s*2.22,.39,-28.65,.083,.082),(s*3.19,.74,-27.81,.149,.11),
          (s*4.08,1.57,-26.42,.136,.161),(s*4.9,2.29,-24.71,.155,.166),
          (s*5.1,2.63,-23.33,.162,.14),(s*5.16,2.43,-22.28,.18,.11),
          (s*5.,2.26,-21.28,.17,.18),(s*4.83,1.34,-20.01,.13,.16),
          (s*4.82,.01,-19.48,.15,.12)],16,4)
    # Occipital crest and low nasal ridges.
    tube([(s*.23,1.31,-28.,.12,.092),(s*.43,2.69,-26.18,.16,.11),
          (s*.68,3.78,-24.56,.15,.125),(s*.63,4.58,-22.85,.14,.13),
          (s*.57,5.36,-21.14,.18,.135),(s*.55,5.69,-19.74,.19,.12),
          (s*.6,5.23,-18.53,.16,.13)],16,4)
    tube([(s*.49,5.55,-19.82,.27,.12),(s*1.25,5.38,-19.65,.24,.19),
          (s*1.84,4.99,-19.54,.29,.25),(s*2.22,4.34,-19.74,.32,.18),
          (s*2.38,3.39,-20.04,.29,.26),(s*2.48,2.41,-20.79,.29,.24)],18,4,(0,0,1))
orbits=[(1.65,2.37,-25.73,.91,1.24),(1.71,3.62,-23.11,.78,1.027),(1.54,4.68,-20.72,.67,.87)]
D=Vector((.68,.68,-.29)).normalized()
B=Vector((.02,.42,1.)).normalized()
T=B.cross(D).normalized()
B=D.cross(T).normalized()
head=build('01    Shovel and cheek blades')
remesh(head,.055)
for s in [-1,1]:
    for index,(x,y,z,r,t) in enumerate(orbits):
        rings=[]
        for d,rd in curve([(-1.78,.17),(-1.65,.63),(-1.26,1.02),(-.76,1.11),(-.21,.985),(.27,1.03),(.78,1.24),(1.9,1.26)],3):
            row=[]
            for j in range(38):
                a=j*2*pi/38
                f=rd*(1+.047*sin(3*a-index*.92)+.023*cos(5*a+s)+.008*cos(7*a+d))
                p=Vector((x,y,z))+D*d+T*(r*f*cos(a))+B*(t*f*sin(a))
                row.append((s*p.x,p.y,p.z))
            rings.append(row)
        loft(rings)
    ball((s*2.42,3.99,-19.28),(.71,.82,.52),s*.31)
    ball((s*1.35,5.56,-19.52),(.48,.55,.41),s*.4)
    ball((s*1.95,2.93,-18.97),(.64,.51,.49),s*.24)
tool=build('Six oblique wells')
remesh(tool,.039)
apply(head,'BOOLEAN',object=tool,operation='DIFFERENCE',solver='EXACT')
bpy.data.objects.remove(tool,do_unlink=True)
remesh(head,.043)
apply(head,'SMOOTH',factor=.82,iterations=3)
finish(head,56400,.076,(1.24,1.03,.48),True)

mesh=pieces[-1]
for vert in mesh.vertices:
    x,y,z=vert.co
    spoon=sat((-26.4-z)/3.2)
    lip=sat((abs(x)-2.48)/1.75)*sat((-19.57-z)/2.)*sat((27.9+z)/1.3)
    # Round off the taper and give the outer fan a longer flowing crest.
    x=x*(1+.165*spoon+.146*lip)
    y-=sat((-26.7-z)/2.25)*(.08*cos((x/3.)*10.+.25*z)+.068*cos(x/3.*4.6-.07*z))
    y+=sat((-27.1-z)/2.1)*sat((y+.05)*3.)*.12
    y+=.14*lip*sat((abs(x)-3.1)*.6)
    y=y+.27*spoon*sat((y+.25)/.55)-.165*lip
    z=z+.43*spoon-1.1*lip
    vert.co=(x,y,z)
mesh.update()

# A tilted spine with progressively smaller vertebrae towards the tail.

def back(z):
    if z< -7.1:
        y=8.31-.034*(z+7.1)**2
    elif z<15:
        y=8.31-.0105*(z+7.1)**2-.094*(z+7.1)
    else:
        y=.31+.84*exp(-.21*(z-15))+.10*sin(.61*z)-max(0.,z-31.)**2*.09
    x=.43*sin((z+17)*.235)
    if z>8: x+=.0082*(z-8)**2+.64*sin((z-8)*.31)
    if z>20: x-=1.1*sin((z-20)*.27)
    if z>27: x+=.049*(z-27)**2
    x+=1.68*exp(-((z+10.6)*.178)**2)+.34*exp(-((z+2.)*.18)**2)
    return np.array([x,y,z])

def frame(z):
    axis=normalize(back(z+.12)-back(z-.12))
    right=normalize(np.cross([0,1,0],axis))
    up=np.cross(axis,right)
    tilt=.155*sin(z*.426)-.07+.05*sin(4.72*z)
    return np.stack([right*cos(tilt)+up*sin(tilt),up*cos(tilt)-right*sin(tilt),axis],axis=1)

tube([(0,-.035,-1.03,.55,.53),(0,.0,-.92,.9,.79),(0,-.025,-.71,.88,.81),
      (0,-.1,-.48,.71,.7),(0,-.17,-.12,.57,.57),(0,-.17,.28,.6,.57),
      (0,-.1,.53,.76,.71),(0,0,.73,.95,.85),(0,0,.84,.92,.83),
      (0,0,.99,.55,.55)],28,3)
tube([(0,.24,.0,.66,.69),(0,.68,.04,.6,.55),(0,.96,-.01,.42,.39),
      (0,1.23,-.13,.31,.37),(0,1.53,-.34,.39,.46),(0,1.72,-.48,.46,.53),
      (0,1.82,-.51,.36,.43),(0,1.87,-.54,.1,.23)],24,3)
for s in [-1,1]:
    tube([(s*.21,.26,-.45,.34,.51),(s*.61,.64,-.28,.31,.37),
          (s*.96,.56,-.23,.26,.32),(s*1.19,.38,-.32,.27,.32),
          (s*1.37,.23,-.46,.32,.38),(s*1.44,.17,-.53,.176,.26)],18,3,(0,0,1))
    tube([(s*.8,.18,.52,.23,.19),(s*.75,.51,.28,.19,.14),(s*.53,.74,.21,.21,.19),
          (s*.4,.86,-.22,.14,.17)],16,3)
    tube([(s*.49,.08,.65,.18,.31),(s*.79,.34,.53,.21,.27),(s*1.05,.34,.64,.18,.22)],14,2)
    ball((s*.39,.78,.47),(.33,.25,.46))
joint=build('Vertebra')
remesh(joint,.061)
for s in [-1,1]:
    ball((s*.84,-.07,-.024),(.53,.42,.51),-.24*s,18)
tool=build('Foramina')
apply(joint,'BOOLEAN',object=tool,operation='DIFFERENCE',solver='EXACT')
bpy.data.objects.remove(tool,do_unlink=True)
remesh(joint,.053)
finish(joint,2160,.056)
template=pieces.pop()

def lower(detail,name):
    o=bpy.data.objects.new(name,template.copy())
    bpy.context.scene.collection.objects.link(o)
    apply(o,'DECIMATE',ratio=detail,use_collapse_triangulate=True)
    return o.data
mid=lower(.56,'Lumbar')
end=lower(.26,'Caudal')
z=-17.8
k=0
while z<33:
    girth=min(1.23,1.03+.2*cos((z+6)*.126)) if z<8 else max(.106,.944-(z-8)*.0347)
    girth*=1.-.225*exp(-((z+1.2)*.199)**2)
    length=1.09 if z<9 else max(.219,1.025-(z-9)*.0358)
    basis=frame(z)@np.diag([girth,girth*(.925+.09*sin(k*3.7)),length])
    bm=(template if z<7 else (mid if z<20 else end)).copy()
    bm.transform(Matrix(basis.tolist()).to_4x4())
    bm.transform(Matrix.Translation(Vector(back(z))))
    bm.name='02    Vertebra %02d'%k
    pieces.append(bm)
    z+=length*1.845/max(1.,np.linalg.norm(back(z+.5)-back(z-.5)))
    k+=1

# Flattened blades. The flutes, tapers, fractures and ragged lips are physical surfaces.

def crescent(rows,phase,chipped,steps=6,cols=42):
    rings=curve(rows,steps)
    pts=np.array(rings)[:,:3]
    long_axis=np.array([0.,0.,1.])
    lines=[]
    for i,(x,y,z,r,b) in enumerate(rings):
        d=normalize(pts[min(i+1,len(rings)-1)]-pts[max(0,i-1)])
        side=normalize(np.cross(long_axis,d))
        long_axis=np.cross(d,side)
        u=i/(len(pts)-1.)
        row=[]
        for j in range(cols):
            a=j*2*pi/cols
            t=a+.23*u+phase*.38
            k=1+.086*cos(3*t)+.05*sin(5*a+phase)+.022*sin(10*a+2*u+phase)+.017*cos(14*a+u*4.)+.012*cos(7*i+j*133.)
            k+=.069*max(0,cos(7*a+phase+3.*u))**3
            c=cos(a);h=sin(a)
            f=(.3*cos(3*a+phase)+.105*sin(a*7+.7)+.06*cos(a*9+phase))*chipped*(1.-u)**10
            v=pts[i]+side*(r*h*k)+long_axis*(b*c*k)+d*f
            row.append(v)
        lines.append(row)
    loft(lines)

def rib_row(root,z,s,width,bow,thick):
    def row(f,h,v,r,t):
        return [root[0]+s*width*f,h,z+bow*v,thick*r,thick*t]
    return row

for i in range(8):
    z=-11.62+3.02*i
    root=back(z)
    radius=6.48-.44*i+.35*sin(i*.69)
    thick=[.91,.69,.655,.54,.54,.47,.415,.38][i]
    for s in [1,-1]:
        root[0]=.43*sin((z+17)*.235)
        width=radius*(1+s*.05*sin(i*1.8))
        bow=1.48+.43*sin(i*1.17+s)
        # Outer edges rise from broad triangular feet then taper into a thin, worn blade.
        row=rib_row(root,z,s,width,bow,thick)
        h=root[1]
        crest=h+[.36,.16,.67,.29,.31,.22,.11,.1][i]
        rows=[row(.12,h+.25,-.09,.73,.89),row(.23,crest+.13,-.095,.61,.97),
              row(.36,crest+.02,-.015,.53,.92),row(.59,crest*.915,.11,.59,.96),
              row(.78,crest*.737,.39,.68,1.11),row(.91,crest*.49,.7,.71,1.08),
              row(.992,crest*.27,.99,.784,1.15),row(.953,.88,1.105,.941,1.26),
              row(.938,.15,1.14,1.33,1.62),row(.923,-.72,1.155,1.59,1.8)]
        if s==1 and i<3:
            # Most of the arch survives. Its fractured end comes forward of the vertebrae.
            hy=[9.21,7.96,8.81][i]
            iz=[-.84,-.16,.48][i]
            xx=[-4.62,-3.96,-4.52][i]
            def top(l,d,r,t):
                return [xx+l,hy+d,z+iz*(1.-sat(l/8.))+l*.036-1.18*sin(pi*l/8.),thick*r,thick*t]
            blade=[top(0.,-.17,.07,.27),top(.19,-.041,.235,.52),
                   top(.64,.084,.35,.69),top(1.6,.115,.48,.87),
                   top(3.15,-.069,.636,1.01),top(4.65,-.36,.72,1.09),
                   top(6.04,-.77,.727,1.06),row(.54,crest*.875,-.22,.74,1.12),
                   row(.762,crest*.706,.36,.83,1.17)]
            crescent(blade+rows[5:],i+1.4,.72)
        elif s==-1 and i<3:
            # The foremost near-side ribs sheared away. The tall stump is still in the ground.
            if i<2:
                hcut=.04 if i==0 else .31
                crescent([row(.958,hcut,1.07,.4,.68),row(.949,hcut-.24,1.11,.88,1.01),rows[-1]],i,.37,4,22)
            else:
                crescent([row(.959,2.77,.69,.14,.31),row(.993,2.29,.81,.57,.81),
                          row(1.03,1.32,.89,.86,1.03)]+rows[-3:],i+1.,1.21)
                crescent([row(1.06,2.35,1.05,.065,.14),row(.959,1.66,1.34,.27,.33),
                          row(.951,.21,1.32,.57,.6)],i,.63,5,22)
        elif s==-1 and i in [3,4,6]:
            stop={3:.296,4:.415,6:.545}[i]
            tiph=crest*{3:.94,4:.885,6:.86}[i]
            crescent([row(stop,tiph,.085,.117,.32),row(stop+.055,tiph+.096,.11,.37,.58),
                      row(stop+.137,tiph+.105,.145,.48,.78),
                      row(.72,crest*.816,.348,.57,.94)]+rows[4:],i*1.2,.74)
        else:
            crescent(rows,i+s*.71,0.)
# Extra taper at the rear and a half-buried final pair.
for i,z in enumerate([12.2,14.32]):
    root=back(z)
    for s in [-1,1]:
        radius=2.75-i*.7
        thick=.355-i*.038
        row=rib_row(root,z,s,radius,1.01,thick)
        h=root[1]
        crescent([row(.18,h+.2,0.,.56,.78),row(.53,h+.1,.13,.68,.84),
                  row(.83,h*.66,.5,.67,.9),row(.91,.35,.78,.78,.96),
                  row(.99,-.47,1.05,1.19,1.61)],1.45*i,0.,4,28)
ribs=build('03    Recurved ribs and sheared bases')
finish(ribs,64000,.079,(1.,.61,1.2))

# Godot uses clockwise faces. Positions are already expressed in game space.
vs=[]; ns=[]; fs=[]
offset=0
for mesh in pieces:
    mesh.update()
    mesh.calc_loop_triangles()
    v=np.empty(len(mesh.vertices)*3,'<f4')
    n=np.empty_like(v)
    f=np.empty(len(mesh.loop_triangles)*3,'<i4')
    mesh.vertices.foreach_get('co',v)
    mesh.vertices.foreach_get('normal',n)
    mesh.loop_triangles.foreach_get('vertices',f)
    vs.append(v)
    ns.append(n)
    fs.append(f.reshape((-1,3))[:,::-1]+offset)
    offset+=len(mesh.vertices)
with path.open('wb') as out:
    out.write(struct.pack('<II',offset,sum(f.size for f in fs)))
    for values in (vs,ns,fs): out.write(np.concatenate(values).tobytes())
print('BAKED',offset,'vertices',sum(len(f) for f in fs),'triangles,',k,'vertebrae')
