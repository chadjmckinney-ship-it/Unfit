"""Issa's head. Coordinates measured on the approved 1774x887 turnaround.
x is signed distance from the facial midline, y increases DOWN the plate,
z is horizontal position in its rightmost (profile) drawing.
"""
from math import cos, sin, pi, sqrt, exp
import numpy as np

SCALE=.00062
EYE_Y=366
FACE, FIN, GLOBE, LID = 5, 6, 8, 9

def pos(x,y,z):
    return x*SCALE, 1.97+(EYE_Y-y)*SCALE, (z-1465)*SCALE

def soft(t):
    t=max(0.,min(1.,t))
    return t*t*(3-2*t)

def bell(d,r):
    return exp(-(d/r)**2)

# Height, half-width, projected bridge/chin, nape. Use a slope-limited cubic
# so the tangent at the widest parts doesn't put a crease into the silhouette.
outline=np.array([
 [110,.3,1469,1469],[114,39,1514,1418],[129,78,1562,1363],
 [152,112,1608,1328],[186,143,1644,1298],[225,166,1669,1278],
 [265,182,1682,1269],[300,189,1688,1267],[336,187,1690,1268],
 [366,181,1691,1274],[403,173,1696,1286],[429,163,1700,1304],
 [458,149,1702,1332],[489,136,1701,1372],[517,127,1700,1418],
 [543,115,1699,1459],[569,95,1691,1497],[591,71,1691,1542],
 [610,49,1683,1598],[621,25,1668,1634],[624,.3,1652,1652]],float)
def interpolate(points):
    y=points[:,0]
    p=points[:,1:]
    d=np.diff(p,axis=0)/np.diff(y)[:,None]
    g=np.zeros_like(p)
    g[0],g[-1]=d[0],d[-1]
    a,b=d[1:],d[:-1]
    same=a*b>0
    g[1:-1][same]=2*a[same]*b[same]/(a[same]+b[same])
    def sample(v):
        k=min(len(y)-2,max(0,int(y.searchsorted(v))-1))
        h=y[k+1]-y[k]
        t=(v-y[k])/h
        return p[k]+(p[k+1]-p[k])*soft(t)+h*t*(1-t)*((1-t)*g[k]-t*g[k+1])
    return sample
profile=interpolate(outline)

class Eye:
    # Shared opening, socket and eyeball coordinates. q is +1 toward the temple.
    def __init__(self,x,y,w,h,depth,slope):
        self.x,self.y,self.w,self.h,self.z,self.slope=x,y,w,h,depth,slope

    def coords(self,u,y):
        q=(u-self.x)/self.w
        return q,(y-self.y)/self.h+.73*q

    def surface(self,q,r):
        # Convex cornea on a sloping orbital plane.
        return self.z-self.slope*q+self.h*2.35*(sqrt(max(0.,1-(q/1.39)**2-(r/1.95)**2))-1)

    def point(self,q,r):
        return self.x+q*self.w,self.y+self.h*(r-.73*q)

eyes=[Eye(97,367,47,21,1655,39),Eye(124,300,29,13,1629,33)]

def relief(y,a):
    # Three raised arches run from the forehead back along each side of the skull.
    result=0.
    for j in range(3):
        start=.40-.085*j
        t=max(0.,a-start)
        crest=268-48*j-(75-9*j)*sin(min(pi,t*1.42))
        result+=(8.6*bell(y-crest,8.8)-2*bell(y-crest+13,9))*soft(t/.39)*soft((2.72-a)/.79)
    return result

def sculpt(u,y):
    # Orbital floors, malar pads and soft hollows above the mandible.
    z=16*bell(u-110,52)*bell(y-421,44)-8*bell(u-113,37)*bell(y-486,39)
    for eye in eyes:
        q,r=eye.coords(u,y)
        z+=eye.h*.38*bell(q,1.45)*bell(r+1.64,.75)
    # Shallow bridge, rounded tip and a pair of recessed, oblique nostrils.
    z+=10*bell(u,24)*bell(y-428,43)+20*bell(u,29)*bell(y-462,22)
    z+=8*bell(u-23,13)*bell(y-465,13)-11*bell(u-18+.55*(y-471),4.6)*bell(y-471,10)
    # Lips and chin follow the profile. The crease follows the corner of her smile.
    lip=y-530+.0028*u*u
    z+=8*bell(u,67)*bell(y-528,37)+8*bell(u-14,29)*bell(lip+10,8)
    z+=10*bell(u,38)*bell(lip-10,9)-6*bell(u,50)*bell(lip,4)
    z-=8*bell(u-55,12)*bell(lip,12)+5*bell(u,38)*bell(y-560,10)
    return z

def socket(u,y,z):
    # Beyond the opening carry the skin continuously over the globe,
    # including the receding temporal corner and the upper brow.
    for eye in eyes:
        q,r=eye.coords(u,y)
        # Round the edge of the socket into the cheek with continuous tangents.
        d=q*q+(r*.71)**2
        if d>=2.8: continue
        base=eye.z-eye.slope*q
        dome=base+eye.h*(.06-.73*q*q-.30*r*r)
        inset=eye.h*.48*(1-soft((d-.50)/.69))
        z+=(dome-inset-z)*(1-soft((d-1.05)/1.75))
    return z

def front(u,y):
    radius,nose,nape=profile(y)
    c=sqrt(max(0.,1-(u/radius)**2))
    return socket(u,y,nape+(nose-nape)*(.5+.5*c)+sculpt(u,y)*soft(c*3))

def skull(t,v):
    y=624-514*t
    radius,nose,nape=profile(y)
    a=2*pi*(v-.5)
    c=cos(a)
    u=radius*abs(sin(a))
    ridge=relief(y,abs(a))
    x=(radius+ridge)*sin(a)
    z=nape+(nose-nape)*(.5+.5*c)+ridge*c
    if c>0: z=socket(u,y,z+sculpt(u,y)*soft(3*c))
    # Recenter the shallow three-quarter bias in the front artwork.
    px=325+14*soft((y-230)/165)+10*soft((y-387)/122)-6*soft((y-515)/100)+x
    py=y-3.5*sin(a)
    strength=soft((c-.39)/.40)*soft((y-113)/55)*soft((622-y)/43)
    strength*=soft((radius-abs(x)-10)/38)
    # No painted eyes under the real ones, even when seen from above.
    for eye in eyes:
        q,r=eye.coords(u,y)
        strength*=soft((q*q+r*r-1.18)/.85)
    # Unwrap skin in arc length where the frontal projection runs out.
    if abs(a)>.99:
        px+=np.sign(a)*(abs(a)-.99)*130
    shade=(.725+.021*ridge)*(.76+.24*soft((595-y)/120))
    return (*pos(x,y,z),px/1024,py/1024,strength,shade)

def make_head(grid,loft,bone,head,chest,jaw):
    def mandible(x,y,z):
        return head,jaw,soft((1.876-y)/.019)*soft((z-.051)/.073)
    grid(133,144,skull,FACE,'74a8a1',mandible,True)
    loft([(1.68,0,0,.11,.097,.64),(1.74,0,0,.093,.087,.84),(1.79,0,0,.078,.071,.86),
          (1.855,0,.019,.071,.069,.64),(1.94,0,.018,.071,.068,.7)],'77aaa0',
          lambda x,y,z:(chest,head,soft((y-1.76)/.10)),0,36,4)
    for s in [-1,1]:
        for pair,eye in enumerate(eyes):
            make_eye(grid,head,eye,pair,s)
        make_fin(grid,head,bone,s)


def make_eye(grid,head,eye,pair,s):
    def globe(t,v):
        # A closed ellipsoid, with its own iris coordinates, set behind the lids.
        latitude=(t-.5)*pi
        a=(v-.5)*2*pi
        q=1.39*sin(a)*cos(latitude)
        r=-1.95*sin(latitude)
        u,y=eye.point(q,r)
        z=eye.z-eye.slope*q+eye.h*2.35*(cos(a)*cos(latitude)-1)
        return (*pos(s*u,y,z),s*(q+.064)*eye.w/eye.h,r-.73*q+.085,pair,1)
    grid(26,48,globe,GLOBE,'ffffff',head,True,s<0)

    # The lash line sweeps across the globe during a blink. The outer rings
    # meet the same cheek/brow surface in both poses, burying the final edge.
    for lower in [False,True]:
        def lid(t,v,close=False):
            q=(v-.5)*2.50
            arc=max(0.,1-abs(q)**1.88)**.78
            seam=.41*arc+.07+.32*bell(q+.92,.29)-.13*bell(q-.9,.20)
            edge=seam if close else seam+(.45 if lower else -1.31)*arc
            r=edge*(1-t)+(1.65 if lower else -1.67)*t
            u,y=eye.point(q,r)
            cornea=eye.surface(q,r)
            # t=0 is the dark waterline. Keep the middle of the lid above the cornea.
            outer=soft((q*q+(r*.71)**2-.83)/.73)
            z=cornea+eye.h*(.124+.125*bell(t-.26,.23))
            z+=(front(u,y)-1.6-z)*outer
            shade=.47+.49*soft(t/.4)
            return (*pos(s*u,y,z),t,q,1 if lower else 0,shade)
        grid(15,48,lid,LID,'68857c',head,False,lower==(s>0),pair)
        # Tapered upper lash fans follow the mobile rim, including on a full blink.
        if lower: continue
        for k in range(14):
            q0=.17+.059*k
            def lash(t,v,close=False):
                q=q0+(v-.5)*.088*(1-t)
                root=lid(.01,.5+q/2.50,close)
                reach=SCALE*eye.h*(.17+.63*q0**2)*(1+.13*sin(k*5))
                return (root[0]+s*reach*t*q0,root[1]+reach*t*t*.73,
                        root[2]+reach*t*(1.-.65*q0),t,v,0,.7)
            grid(4,2,lash,0,'241c1b',head,False,s<0,pair)

def make_fin(grid,head,bone,s):
    # Front span, lower/upper margin, depth at base/tip of each rib and atlas strip.
    ear=bone("fin"+str(s),head,list(pos(s*149,384,1498)))
    fin=interpolate(np.array([
        [0,117,440,351,1475,1504,476,345,431],
        [1,145,472,318,1480,1497,494,325,433],
        [2,174,453,294,1456,1474,514,321,430],
        [3,222,411,238,1397,1405,550,287,393],
        [4,268,358,202,1347,1337,581,251,333],
        [5,298,286,173,1292,1286,603,214,274],
        [6,310,160,154,1257,1257,612,171,182]],float))
    def fan(t,v):
        x,low,high,z0,z1,px,py,bottom=fin(t*6)
        a=2*pi*v
        f=.5-.5*cos(a)
        y=low+(high-low)*f
        z=z0+(z1-z0)*f
        # Rolled helix, recessed concha and branching cartilage in the fin.
        thick=(1-t**5)*(8+19*bell(t-.16,.16))
        rim=bell(f-.89,.10)+.63*bell(f-.09,.09)
        ridge=thick*(rim+(.13*sin(32*f+7*t)+.75)*sin(a))
        z+=ridge+18*bell(t-.14,.14)*sin(a)+23*bell(t-.19,.13)*bell(f-.82,.19)
        x+=ridge*.43+5*bell(t-.23,.12)
        return (*pos(s*x,y,z),px/1024,(bottom+(py-bottom)*f)/1024,
                .95*soft(t/.54),.83+.21*rim)
    grid(38,42,fan,FIN,'658e87',lambda x,y,z:(head,ear,soft((abs(x)-.087)/.043)),True,s>0)
