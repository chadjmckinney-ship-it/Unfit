# Paints the three surfaces every animal shares, as art/skins.png: wrinkled hide, short coat, and
# horn. Red and green are how the surface tilts, blue its height, alpha broad patches of tone.
# Run with any Python that has numpy and Pillow, then art/bake_skins.gd turns it into models/skins.res.
import numpy as np, os
from PIL import Image
N=512; rng=np.random.default_rng(3)
fx,fy=np.meshgrid(np.fft.fftfreq(N)*N,np.fft.fftfreq(N)*N)
def noise(sx,sy):
    # Tiles by construction: white noise filtered to blobs about 1/sx by 1/sy of the picture
    a=np.fft.ifft2(np.fft.fft2(rng.standard_normal((N,N)))*np.exp(-((fx/sx)**2+(fy/sy)**2)/2)).real
    return a/a.std()
def cells(n,squash=1.,warp=None):
    # Distance to the border between neighbouring cells: zero in the creases
    g=np.stack(np.meshgrid(np.arange(n),np.arange(n)),-1).reshape(-1,2)
    p=(g+.5+rng.uniform(-.42,.42,g.shape))/n
    y,x=np.meshgrid((np.arange(N)+.5)/N,(np.arange(N)+.5)/N,indexing='ij')
    if warp is not None: x=x+warp[0]; y=y+warp[1]
    a=np.full((N,N),9.); b=a.copy()
    for q in p:
        dx=(x-q[0]+.5)%1-.5; dy=((y-q[1]+.5)%1-.5)*squash
        d=np.hypot(dx,dy); far=d>=a; b=np.where(far,np.minimum(b,d),a); a=np.where(far,a,d)
    return (b-a)*n
unit=lambda h:(h-h.mean())/h.std()
def layer(h,patch,tilt):
    h=unit(h); gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2; gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2
    s=tilt/np.sqrt((gx**2+gy**2).mean()/2)
    f=lambda v:np.clip(v*127.5+127.5,0,255)
    return np.stack([f(gx*s),f(gy*s),f(np.clip(h/2.6,-1,1)),f(np.clip(unit(patch)/2.6,-1,1))],-1).astype(np.uint8)
crease=lambda d,w:1-np.exp(-(d/w)**1.5)
W=lambda k,a:(noise(k,k)*a,noise(k,k)*a)
big=cells(8,1.5,W(5,.018)); mid=cells(20,1.25,W(9,.007)); fine=cells(46,1.,W(20,.002))
hide=1.5*crease(big,.16)+.85*crease(mid,.2)*(1+.25*noise(7,7))+.38*crease(fine,.32)+.1*noise(120,120)
# Hair: short thin strands running down the picture, lying in soft tufts
lock=noise(20,11); strand=noise(95,17)+.8*noise(150,26)
coat=strand*(1+.2*lock)+.55*lock
fibre=noise(48,2.2)+.6*noise(110,5)
nick=np.clip(noise(26,40)-1.6,0,2)
horn=fibre+.28*noise(3,22)-1.1*nick
Image.fromarray(np.concatenate([layer(hide,noise(4,4)+.6*noise(11,11),.36),layer(coat,noise(5,3),.3),layer(horn,noise(6,3)+.5*noise(20,8),.26)]),'RGBA').save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'skins.png'))
