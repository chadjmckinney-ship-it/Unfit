"""Fossil skull in game metres, nose toward -Z. Run in Blender, then bake_leviathan.gd."""
import os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import Body, V, np, skin, shade, json
b=Body()
def egg(p,r,k=.21,rot=0,cut=False):
    b.ball("shell",p,r,"ffffff",k,cut=cut,rot=rot)
def ridge(a,z,r,t,k=.18):
    b.cone("shell",a,z,r,t,"ffffff",k,pair=True)

# Two broad plates taper to a hooked scoop. The long jugal and brow
# sweep back past the brain case and split at the temples.
egg((0,1.72,.53),(2.42,2.31,2.85))
egg((0,1.52,-1.54),(2.04,1.43,3.38),.38,-.39)
egg((0,.24,-2.26),(1.71,.62,2.55),.14,-.07)
egg((0,1.58,-3.08),(1.52,.88,2.29),.2,-.47)
ridge((1.16,.83,-3.39),(2.42,1.68,1.25),.23,.34)
ridge((2.36,1.68,1.1),(3.18,2.74,3.62),.39,.044)
ridge((2.14,1.23,.91),(2.77,1.73,2.99),.31,.07)
ridge((.43,2.3,-3.15),(1.42,3.57,.24),.15,.36)
ridge((1.42,3.57,.24),(1.68,4.41,2.19),.33,.03)
ridge((.16,3.89,.8),(.42,4.56,1.54),.23,.05)
ridge((1.68,2.92,-1.45),(2.34,3.04,.98),.23,.23)
ridge((2.34,3.04,.98),(2.66,3.53,2.06),.23,.036)
ridge((.4,1.52,-4.7),(.71,2.87,-2.),.094,.13,.085)
egg((0,1.82,.62),(1.91,1.79,2.15),.1,cut=True)
for m in (-1,1):
    for x,y,z,rx,ry,rz,tilt in [(1.87,2.42,-.58,1.28,.68,.99,-.23),
            (1.82,2.35,1.36,1.16,.56,.64,.21),(1.69,1.14,-1.28,1.06,.38,.95,-.27),
            (1.24,1.72,-3.45,.84,.29,.78,-.42),(1.87,.53,.44,.9,.66,1.15,-.24)]:
        egg((x*m,y,z),(rx,ry,rz),.085,tilt,True)
    for j in range(6):
        egg((m*(1.08+j*.108),1.12+j*.096,-4.29+j*.245),(.18,.085,.08),.03,cut=True)
egg((0,.57,-3.36),(2.15,.12,2.21),.038,-.066,True)
egg((0,1.68,3.14),(1.06,1.17,1.17),.16,cut=True)
def relief(p):
    x,y,z=p[...,0],p[...,1],p[...,2]
    return .058*np.sin(3*y+np.sin(z*4))*np.sin(4*x+z)+.022*np.cos(10*x+2*y)*np.sin(z*9+3*y)
p,n,f=skin(b,.049,17700,relief)
ao=shade([b],p,n)
json.dump(dict(p=p.round(5).flatten().tolist(),n=n.round(5).flatten().tolist(),
               a=ao.round(4).tolist(),f=f[:,::-1].flatten().tolist()),open('art/leviathan.tmp','w'))
print('Skull bounds',p.min(0),p.max(0))
