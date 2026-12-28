# The escape pod's hull and where everything on it sits. escape_pod_skin.py paints from it and
# escape_pod.py builds from it, so stains and seams land where the fittings are. Metres, y up,
# hatch facing +Z, zero at the lowest point of the hull. Concept: "A - Egg on legs", 2026-12-27.
import numpy as np
LINE=np.array([(0,0),(.5,.012),(.88,.10),(1.14,.28),(1.33,.54),(1.425,.85),(1.455,1.25),(1.435,1.62),(1.372,2.0),(1.262,2.35),(1.10,2.67),(.885,2.97),(.64,3.19),(.37,3.335),(0,3.40)],float)
def _curve(p,n=160):
    q=np.concatenate([[p[0]*[-1,1]*1.+[0,0] if p[0][0] else [-p[1][0],p[1][1]]],p,[[-p[-2][0],p[-2][1]]]]); out=[]
    for i in range(1,len(q)-2):
        a,b,c,d=q[i-1:i+3]; t=np.linspace(0,1,n,endpoint=False)[:,None]; out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t**2+(-a+3*b-3*c+d)*t**3))
    return np.concatenate(out+[p[-1:]])
_P=_curve(LINE); _P[:,0]=np.maximum(_P[:,0],0); _S=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(_P,axis=0),axis=1))]); LONG=_S[-1]
def r_s(s): return np.interp(s,_S,_P[:,0])
def y_s(s): return np.interp(s,_S,_P[:,1])
def s_y(y): return np.interp(y,_P[:,1],_S)
def r_y(y): return r_s(s_y(y))
def lean(s):
    e=.004; dr=r_s(s+e)-r_s(s-e); dy=y_s(s+e)-y_s(s-e); k=np.hypot(dr,dy)+1e-12; return dy/k,-dr/k   # outward, up parts of the normal
# Sheet: hull wrapped round the top two thirds, then the hatch lying on its side, then steel, cream and dark
W,H=4096,3072; HULL=2048
DOOR=dict(x=0,y=2048,k=660.,y0=.50,x0=-.775)
PATCH={'steel':(1664,2048,816,1024),'cream':(2480,2048,816,1024),'dark':(3296,2048,800,1024)}; DENSE=850.
def uv_hull(th,s): return np.stack([(th+np.pi)/(2*np.pi),(1-s/LONG)*HULL/H],-1)
def uv_door(x,y): return np.stack([(DOOR['x']+(y-DOOR['y0'])*DOOR['k'])/W,(DOOR['y']+(x-DOOR['x0'])*DOOR['k'])/H],-1)
# Hatch space: across and up, as seen from the front
FRAME=(0.,1.70,.645,1.155,.40)      # middle, half size, corner
MOUTH=(0.,1.685,.505,.965,.29)
HATCH=(0.,1.685,.478,.938,.265)
SLOT=(0.,2.13,.285,.108,.108)
HOOD=[(-.47,2.72),(.47,2.72),(.44,2.82),(.30,3.02),(-.30,3.02),(-.44,2.82)]
SKIRT=.78; BAND=(1.47,2.0)
LEGS=(-50.,50.,180.)
NUMBER=dict(th=56.,y=2.60,wide=.87,tall=.435)
def number_rect():
    s=s_y(NUMBER['y']); r=r_s(s); w=NUMBER['wide']/(2*np.pi*r); h=NUMBER['tall']/LONG*HULL/H; c=uv_hull(np.radians(NUMBER['th']),s); return [float(c[0]-w/2),float(c[1]-h/2),float(w),float(h)]
# Round the hull: angle, height, half width, half height. Used for dirt behind each and to build them
FIT={'handle_l':(-34,1.68,.055,.29),'handle_r':(34,1.68,.055,.29),'low_l':(-44,1.04,.045,.21),'low_r':(66,1.04,.045,.21),'vent':(49,.96,.165,.125),'port_r':(91,2.50,.17,.24),'port_l':(-91,2.50,.17,.24),'plate_l':(-62,1.02,.04,.10)}
STRAPS=(-68.,68.,-140.,140.)
def strap(side,t):
    # Middle line of a lifting strap: t 0 at the collar, 1 at its lower end
    a=abs(side); th=np.radians((a-5+13*t)*np.sign(side)); y=3.27-1.10*t; return th,s_y(y)
# Seams: angle and height
_v=lambda a,y0,y1:[(a,y0),(a,y1)]
SEAMS=[[(a,2.90) for a in range(-180,181,4)],[(a,SKIRT) for a in range(-180,181,4)],
 _v(0,3.05,3.34),_v(-30,2.90,3.30),_v(30,2.90,3.30),_v(-75,2.90,3.30),_v(75,2.90,3.30),_v(120,2.90,3.30),_v(-120,2.90,3.30),_v(180,2.90,3.30),
 [(26,2.25),(33,2.25),(40,2.33),(58,2.33),(63,2.25),(110,2.25)],[(-26,2.18),(-40,2.18),(-46,2.25),(-110,2.25)],[(110,2.25),(118,2.12),(180,2.12)],[(-110,2.25),(-118,2.12),(-180,2.12)],
 _v(58,SKIRT,2.33),_v(-56,SKIRT,2.25),_v(97,SKIRT,2.90),_v(-97,SKIRT,2.90),_v(140,SKIRT,2.12),_v(-140,SKIRT,2.12),_v(180,2.12,2.90),_v(158,2.12,2.90),_v(-158,2.12,2.90),
 _v(-29.5,2.18,2.90),_v(29.5,2.25,2.62),_v(-66,2.25,2.90),
 [(a,.50) for a in range(-180,181,4)],[(a,.22) for a in range(-180,181,4)]]+[_v(a,.02,.50) for a in range(-172,181,22)]+[_v(a,.50,SKIRT) for a in (-88,-30,30,88,125,-125,155,-155)]
