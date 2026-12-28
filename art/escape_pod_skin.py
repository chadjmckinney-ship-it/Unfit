# Paints the escape pod's skin: escape_pod_c (colour, roughness), _r (metal, tilt down, orange band, tilt across),
# _h (crash damage: soot, mud, bared metal, orange smears) and _n (the numbers and star).
# Run: python art/escape_pod_skin.py <folder>, then art/escape_pod.py, then art/bake_escape_pod.gd.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,cv2; from PIL import Image,ImageDraw,ImageFont; from escape_pod_shape import *
OUT=sys.argv[1]; f32=np.float32; rng=np.random.default_rng(7)
hexa=lambda h: np.array([int(h[i:i+2],16)/255 for i in (0,2,4)],f32)
def step(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a+(b-a)*t[...,None]
def blur(a,s): return cv2.GaussianBlur(a.astype(f32),(0,0),s,borderType=cv2.BORDER_REPLICATE)
def grain(h,w,size,seed,stretch=1.,fall=1.6):
    # Seamless noise about `size` px across, `stretch` times longer downwards; spread is one
    r=np.random.default_rng(seed); F=np.fft.rfft2(r.standard_normal((h,w)).astype(f32)); fy=np.fft.fftfreq(h)[:,None]*size*stretch; fx=np.fft.rfftfreq(w)[None]*size; k=np.sqrt(fx*fx+fy*fy); a=np.fft.irfft2(F*(1/(1+k**2)**fall),(h,w)).astype(f32); return (a-a.mean())/a.std()
def runs(src,keep):
    # Whatever leaks from src trails down the picture
    out=np.zeros_like(src); go=np.zeros(src.shape[1],f32)
    for i in range(len(src)): go=np.maximum(go*keep[i],src[i]); out[i]=go
    return out
def tilt(h,kx,ky):
    h=h.astype(f32)
    gx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)/8*kx; gy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)/8*ky; n=1/np.sqrt(1+gx*gx+gy*gy); return -gx*n,-gy*n
def rbox(x,y,b): cx,cy,hw,hh,r=b; qx=np.abs(x-cx)-hw+r; qy=np.abs(y-cy)-hh+r; return np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0)-r
CREAM,CREAM2,ORANGE,PRIMER=hexa('b9a689'),hexa('9c886b'),hexa('c2492a'),hexa('a59a8a'); IRON,RUST,DEEP=hexa('6f665f'),hexa('7a4526'),hexa('3a2a20'); DARK,DARK2=hexa('413b39'),hexa('57504c')
C=np.zeros((H,W,3),f32); ROUGH=np.full((H,W),.7,f32); METAL=np.zeros((H,W),f32); TINT=np.zeros((H,W),f32); NX=np.zeros((H,W),f32); NY=np.zeros((H,W),f32)

# ---- hull ----
h,w=HULL,W; s=(1-(np.arange(h)+.5)/h)*LONG; y=y_s(s).astype(f32)[:,None]; r=np.maximum(r_s(s),.05).astype(f32)[:,None]; th=((np.arange(w)+.5)/w*2*np.pi-np.pi).astype(f32)[None]; deg=np.degrees(th)
kx=w/(2*np.pi*r); ky=h/LONG    # px in a metre, across and down
def px(a,yy): return np.stack([(np.asarray(a,float)+180)/360*w,(1-s_y(np.asarray(yy,float))/LONG)*h],-1)
line=np.zeros((h,w),np.uint8); screws=[]
for path in SEAMS:
    pts=np.concatenate([px(np.linspace(a[0],b[0],12),np.linspace(a[1],b[1],12)) for a,b in zip(path,path[1:])]); cv2.polylines(line,[np.round(pts*16).astype(np.int32)],False,255,3,cv2.LINE_AA,4)
    a=np.array(path,float); 
    if len(path)==2 and abs(path[0][1]-path[1][1])>.25:
        for k in (.06,.94): 
            t=a[0]+(a[1]-a[0])*k
            for side in (-1,1): screws.append((t[0]+side*2.1*1.455/max(r_y(t[1]),.3),t[1],.012))
line=line.astype(f32)/255; far=cv2.distanceTransform((line<.4).astype(np.uint8),cv2.DIST_L2,5).astype(f32)/420.   # metres to the nearest seam
n,plate=cv2.connectedComponents((line<.4).astype(np.uint8),connectivity=4); tone=np.random.default_rng(3).uniform(-1,1,n+1).astype(f32)[plate]
for a in range(-176,180,8): screws.append((a+rng.uniform(-.6,.6),SKIRT-.07,.013))
for a in range(-172,180,12): screws.append((a+rng.uniform(-1,1),2.94,.011))
for _ in range(26): screws.append((rng.uniform(-175,175),rng.uniform(.95,2.8),.016))
G=[grain(h,w,x,20+i,q) for i,(x,q) in enumerate([(700,1),(160,1.3),(34,1.),(9,1.),(60,6.),(2.6,1.)])]
# Dirt gathers behind whatever is bolted on
fit=np.zeros((h,w),f32); yy,xx=np.arange(h)[:,None],np.arange(w)[None]
for a,b,hw_,hh in FIT.values(): fit=np.maximum(fit,step(.035,-.01,np.maximum(np.abs((deg-a)*np.pi/180*r_y(b))-hw_,np.abs(y-b)-hh)))
for side in STRAPS:
    pts=np.stack([[(t_+np.pi)/(2*np.pi)*w,(1-s_/LONG)*h] for t_,s_ in (strap(side,t) for t in np.linspace(0,1,30))]); m=np.zeros((h,w),np.uint8); cv2.polylines(m,[np.round(pts).astype(np.int32)],False,255,52,cv2.LINE_AA); fit=np.maximum(fit,m.astype(f32)/255)
fx=r*np.sin(th); front=np.where(np.cos(th)>0,rbox(fx,y,(FRAME[0],FRAME[1]+.03,FRAME[2]+.02,FRAME[3]+.05,FRAME[4])),9.); fit=np.maximum(fit,step(.05,-.02,front))
under=blur(fit,26)*.6+blur(fit,9)*.55
skirt=step(SKIRT+.004,SKIRT-.004,y)*1.; cream=1-skirt
band=((y>BAND[0])&(y<BAND[1])).astype(f32); band=np.minimum(band,step(.0,.012,np.minimum(y-BAND[0],BAND[1]-y)))
edge=np.minimum(np.abs(y-BAND[0]),np.abs(y-BAND[1]))
base=mix(np.broadcast_to(CREAM,(h,w,3)),CREAM2,np.clip(.34+.17*G[0]+.20*G[1]+.10*G[4]+.13*tone,0,1)); base=base*(1+.03*G[2]+.018*G[5])[...,None]
# Orange, worn through to primer in flakes, mostly along edges and seams
flake=G[2]*.75+G[3]*.55+G[1]*.35; worn=step(1.35,1.5,flake+.75*step(.05,.0,edge)+.55*step(.03,0,far)+.35*step(.05,0,y*0+np.abs(front))); orange=band*(1-worn)
ob=mix(np.broadcast_to(ORANGE,(h,w,3)),hexa('a33a22'),np.clip(.35+.25*G[1]+.2*G[4],0,1))*(1+.05*G[2])[...,None]; base=mix(base,np.broadcast_to(PRIMER,(h,w,3))*1.08,band*worn*.75); base=mix(base,ob,orange*.96)
# Chips down to metal: small, few, and in the places that get knocked
chip=step(3.25,3.4,G[3]*.9+G[2]*.8+.95*step(.022,.0,far)+.8*step(.06,0,np.abs(front))+.5*under+.35*G[1])*cream; halo=np.clip(blur(chip,2.2)*1.5,0,1)
base=mix(base,np.broadcast_to(RUST,(h,w,3))*.95,halo*.55*(1-chip)); base=mix(base,mix(np.broadcast_to(IRON,(h,w,3))*.8,DEEP,np.clip(.4+.4*G[5],0,1)),chip)
H1=-.0036*step(.0048,.0012,far)+.0011*np.clip(G[0]*.7+G[1]*.12,-2,2)*.8-.0006*chip-.0004*band*worn+.00009*G[3]+.0005*step(.02,.0065,far)*0
drop=np.zeros((h,w),f32)
for a,b,q in screws:
    if abs(np.sin(np.radians(a))*r_y(b))<.72 and np.cos(np.radians(a))>0 and .4<b<3.05: continue
    c=px(a,b); R=q*3; x0,x1=int(c[0]-R*kx[int(c[1]),0])-2,int(c[0]+R*kx[int(c[1]),0])+3; y0,y1=int(c[1]-R*ky)-2,int(c[1]+R*ky)+3
    if x0<0 or x1>w or y0<0 or y1>h: continue
    q2=np.s_[y0:y1,x0:x1]; d=np.hypot((np.arange(x0,x1)-c[0])[None]/kx[int(c[1]),0],(np.arange(y0,y1)-c[1])[:,None]/ky); on=step(q*1.05,q*.9,d); H1[q2]+=.0032*step(q*1.05,q*.55,d)-.0018*step(q*.32,q*.2,d)-.0015*step(q*1.5,q*1.15,d)*(1-on); base[q2]=mix(base[q2],base[q2]*.45,step(q*1.75,q*1.05,d)*(1-on)*.8); base[q2]=mix(base[q2],np.broadcast_to(IRON,base[q2].shape)*1.05,on*.62); drop[q2]=np.maximum(drop[q2],step(q*1.2,q*.6,d)*rng.uniform(.15,1))
# Rust and dirty water run down from chips, screws and seams
src=np.clip(chip*(G[2]>.35)*.8+drop*.9+step(.006,0,far)*np.clip(G[3]*.4-.15,0,.6)*.6+step(.5,1,fit)*np.clip(G[3]*.5-.2,0,.7)*.55,0,1); trail=blur(runs(src,np.full(h,.9885,f32)*(1-.004*(G[1][:,0]>9))),1.1); trail=trail*np.clip(.65+.35*G[4],.1,1.3)*step(3.32,3.0,y)
base=mix(base,base*(hexa('8a5a36')*1.12),np.clip(trail*.62,0,.6)*cream); grime=np.clip(under*.75+.55*step(.045,0,far)*(.6+.4*np.clip(G[1],-1,1))+.55*step(SKIRT+.42,SKIRT,y)*np.clip(.55+.4*G[4]+.25*G[1],0,1),0,1)*cream
base=mix(base,base*hexa('80664c'),grime*.6); base=base*(1-.74*step(.0044,.0012,far))[...,None]
# The skirt: dark, scraped, rust showing through
low=mix(np.broadcast_to(DARK,(h,w,3)),DARK2,np.clip(.4+.25*G[1]+.2*G[4]+.2*tone,0,1))*(1+.07*G[2]+.05*G[5])[...,None]; rub=step(1.75,2.2,G[3]*.6+G[4]*.75+.6*step(.03,0,far)+.9*step(SKIRT-.035,SKIRT,y)); low=mix(low,np.broadcast_to(hexa('9a5a30'),(h,w,3))*(.85+.2*G[2])[...,None],rub*.72); low=mix(low,low*.35,step(.0055,.0015,far)*.9); low=mix(low,low*(1.35),step(.0,1,np.clip(G[4]-.9,0,1))*.5)
C[:h]=mix(base,low,skirt); ROUGH[:h]=np.clip(.62+.06*G[1]+.05*G[3]+.16*grime+.1*trail-.10*orange,.35,.95)*cream+skirt*np.clip(.66+.08*G[2]-.12*rub,.4,.9); METAL[:h]=np.clip(chip*.75+skirt*.35,0,1); TINT[:h]=orange
H1-=.0009*rub*skirt; NX[:h],NY[:h]=tilt(H1,kx,ky); print('hull',flush=True)

# ---- hatch, its frame and the light hood, lying on their side ----
k=DOOR['k']; h,w=1024,1664; Y=(np.arange(w)+.5)[None]/k+DOOR['y0']; X=(np.arange(h)+.5)[:,None]/k+DOOR['x0']; X,Y=np.broadcast_arrays(X.astype(f32),Y.astype(f32))
g=[grain(h,w,x*1.5,50+i,1/q) for i,(x,q) in enumerate([(420,1),(130,1.3),(30,1.),(9,1.),(52,7.),(2.6,1.)])]
d=rbox(X,Y,HATCH); m=rbox(X,Y,MOUTH); fr=rbox(X,Y,FRAME); sl=rbox(X,Y,SLOT); door=(d<.004).astype(f32)
b=mix(np.broadcast_to(CREAM,(h,w,3))*1.02,CREAM2,np.clip(.30+.22*g[0]+.2*g[1]+.14*g[4]+.32*(1-door),0,1))*(1+.03*g[2]+.018*g[5])[...,None]
ring=np.minimum(np.abs(d+.052),np.abs(d+.062)); groove=np.maximum(step(.0055,.0015,np.abs(d+.056)),step(.006,.002,np.abs(m-.062))); H2=-.0032*groove+.0009*np.clip(g[1]*.15+g[0]*.5,-2,2)+.00009*g[3]
near=np.minimum(np.abs(d+.056),np.minimum(np.abs(d),np.abs(m-.062))); chip=step(3.25,3.4,g[3]*.9+g[2]*.8+1.2*step(.02,0,np.abs(d))+.75*step(.02,0,near)+.6*step(.03,0,np.abs(sl-.02))+.3*g[1]+.5*step(1.1,.75,Y)*door)
halo=np.clip(blur(chip,2.4)*1.5,0,1); b=mix(b,np.broadcast_to(RUST,(h,w,3)),halo*.55*(1-chip)); b=mix(b,mix(np.broadcast_to(IRON,(h,w,3))*.85,DEEP,np.clip(.35+.4*g[5],0,1)),chip); H2-=.0006*chip
drop=np.zeros((h,w),f32); pts=[]
def round_box(bx,off,gap):
    cx,cy,hw,hh,q=bx; hw+=off; hh+=off; q=max(q+off,.01); a=[]
    for sx,sy,a0 in ((1,1,0),(-1,1,90),(-1,-1,180),(1,-1,270)): a+= [(cx+sx*(hw-q)+q*np.cos(np.radians(a0+t)),cy+sy*(hh-q)+q*np.sin(np.radians(a0+t))) for t in range(0,91,6)]
    a=np.array(a+a[:1]); l=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(a,axis=0).T))]); t=np.arange(0,l[-1],l[-1]/round(l[-1]/gap)); return np.stack([np.interp(t,l,a[:,0]),np.interp(t,l,a[:,1])],1)
pts=[(p,.0085) for p in round_box(HATCH,-.029,.21)]+[(p,.0095) for p in round_box(FRAME,-.045,.235)]
for (cx,cy),q in pts:
    dd=np.hypot(X-cx,Y-cy); on=step(q*1.05,q*.9,dd); H2+=.003*step(q*1.05,q*.5,dd)-.0016*step(q*1.5,q*1.15,dd)*(1-on); b=mix(b,b*.45,step(q*1.8,q*1.05,dd)*(1-on)*.8); b=mix(b,np.broadcast_to(IRON,(h,w,3))*1.05,on*.6); drop=np.maximum(drop,step(q*1.3,q*.6,dd)*rng.uniform(.1,.9))
src=np.clip(chip*(g[2]>.3)*.8+drop*.9+step(.012,0,np.abs(sl-.03))*np.clip(g[3]*.5-.1,0,.7)*.9+groove*np.clip(g[3]*.4-.2,0,.5)*.5,0,1); trail=blur(runs(src.T[::-1],np.full(w,.988,f32))[::-1].T.copy(),1.2)*np.clip(.65+.35*g[4],.1,1.3)
b=mix(b,b*hexa('8a5a36')*1.12,np.clip(trail*.55,0,.55)); dirt=np.clip(.65*step(.05,0,near)*(.6+.4*np.clip(g[1],-1,1))+.6*step(.05,0,np.abs(sl-.015))+.55*step(1.25,.72,Y)*np.clip(.6+.45*g[4]+.2*g[1],0,1)+.3*(1-door),0,1); b=mix(b,b*hexa('80664c'),dirt*.5)
# One long scratch, as painted
a0,a1=np.array([-.30,1.50]),np.array([-.06,1.74]); t=np.clip(((X-a0[0])*(a1-a0)[0]+(Y-a0[1])*(a1-a0)[1])/((a1-a0)**2).sum(),0,1); dd=np.hypot(X-a0[0]-t*(a1-a0)[0],Y-a0[1]-t*(a1-a0)[1]); sc=step(.0035,.001,dd-.0012*g[3]*.5)*(g[3]>-1.1); b=mix(b,np.broadcast_to(DEEP,(h,w,3))*1.6,sc*.85); H2-=.0008*sc
b=b*(1-.75*groove)[...,None]; q=np.s_[2048:,0:1664]; C[q]=b; ROUGH[q]=np.clip(.62+.06*g[1]+.05*g[3]+.15*dirt+.1*trail,.35,.95); METAL[q]=np.clip(chip*.75,0,1); NX[q],NY[q]=tilt(H2,k,k); print('hatch',flush=True)

# ---- plain patches for the fittings ----
for name,(x0,y0,w,h) in PATCH.items():
    g=[grain(h,w,x,80+i+len(name)*10,q) for i,(x,q) in enumerate([(300,1),(90,1.),(26,1.),(7,1.),(2.2,9.),(2.4,1.)])]; wear=step(1.95,2.3,g[3]*.8+g[2]*.8+.4*g[1]); one=np.ones((h,w,3),f32)
    if name=='steel':
        b=mix(one*hexa('756c65'),hexa('544b45'),np.clip(.45+.3*g[1]+.2*g[2],0,1))*(1+.05*g[4]+.03*g[5])[...,None]; rust=step(1.1,2.1,g[1]*.7+g[2]*.6+g[3]*.25); b=mix(b,one*hexa('6b4128'),rust*.6); b=mix(b,one*hexa('a39a92'),wear*.55*(1-rust)); ro=.46+.05*g[3]+.28*rust; me=.6-.45*rust; z=.00007*g[3]+.0001*g[2]+.00008*g[4]-.0003*rust
    elif name=='cream':
        b=mix(one*CREAM,CREAM2,np.clip(.4+.25*g[1]+.2*g[0],0,1))*(1+.035*g[2]+.02*g[5])[...,None]; halo=np.clip(blur(wear,2.2)*1.5,0,1); b=mix(b,one*RUST,halo*.5); b=mix(b,one*IRON*.85,wear); b=mix(b,b*hexa('80664c'),np.clip(.2+.25*g[1],0,1)*.45); ro=.64+.05*g[3]; me=wear*.75; z=.00009*g[3]+.0002*g[1]-.0006*wear
    else:
        b=mix(one*DARK,DARK2,np.clip(.35+.3*g[1]+.2*g[2],0,1))*(1+.06*g[4]+.04*g[5])[...,None]; b=mix(b,one*hexa('8f5732'),wear*.7); ro=.66+.06*g[3]-.1*wear; me=.35+.1*wear; z=.0001*g[3]+.00015*g[2]-.0004*wear
    q=np.s_[y0:y0+h,x0:x0+w]; C[q]=b; ROUGH[q]=np.clip(ro,.3,.95); METAL[q]=np.clip(me,0,1); NX[q],NY[q]=tilt(z.astype(f32),DENSE,DENSE)

save=lambda name,*a: cv2.imwrite(os.path.join(OUT,name+'.png'),(np.clip(np.dstack([a[2],a[1],a[0],a[3]]),0,1)*255+.5).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,1])
save('escape_pod_c',C[...,0],C[...,1],C[...,2],ROUGH); save('escape_pod_r',METAL,NY*.5+.5,TINT,NX*.5+.5); print('skin',flush=True)

# ---- what the crash did, at half size ----
h,w=HULL//2,W//2; s=(1-(np.arange(h)+.5)/h)*LONG; y=y_s(s).astype(f32)[:,None]; r=np.maximum(r_s(s),.05).astype(f32)[:,None]; deg=((np.arange(w)+.5)/w*360-180).astype(f32)[None]; G=[grain(h,w,x,120+i,q) for i,(x,q) in enumerate([(260,1),(70,1.4),(16,1.),(30,7.),(4,1.)])]; D=np.zeros((H//2,W//2,4),f32)
def blot(a,yy,wide,tall): return np.exp(-(((deg-a)*np.pi/180*r)/wide)**2-((y-yy)/tall)**2)
soot=np.clip((blot(60,3.02,.26,.28)*1.35+blot(70,2.45,.20,.46)*1.25+blot(66,1.75,.09,.5)*.95+blot(46,1.10,.13,.26)*1.15+blot(38,.88,.18,.14)*1.0+blot(-150,2.4,.5,.6))*(1.0+.55*G[1]+.35*G[2]+.35*G[3])-.30,0,1); soot=np.clip(soot+.55*runs(np.clip(soot-.55,0,1)*(G[2]>.4),np.full(h,.982,f32)),0,1)
mud=np.clip(step(.95,.12,y+.22*G[0]*.5)*1.25*(.75+.35*G[1]+.35*G[2])+step(1.5,2.0,G[4]*.55+G[2]*.6+1.1*step(1.35,.5,y))*step(1.7,.8,y)*.8,0,1)
cut=np.zeros((h,w),np.uint8); q=np.random.default_rng(4)
for _ in range(110):
    a=q.uniform(-95,45); b=q.uniform(.1,.95); l=q.uniform(.12,.7); t=q.uniform(-.5,.2); P0=(int((a+180)/360*w),int((1-s_y(b)/LONG)*h)); P1=(int(P0[0]+l*np.cos(t)*224),int(P0[1]-l*np.sin(t)*200)); cv2.line(cut,P0,P1,int(q.uniform(90,255)),1 if q.random()<.75 else 2,cv2.LINE_AA)
D[:h]=np.stack([soot,mud,np.clip(cut/255.*(.6+.5*G[4]),0,1),np.zeros((h,w))],-1)
k=DOOR['k']/2; h,w=512,832; Y=(np.arange(w)+.5)[None]/k+DOOR['y0']; X=(np.arange(h)+.5)[:,None]/k+DOOR['x0']; X,Y=np.broadcast_arrays(X.astype(f32),Y.astype(f32)); G=[grain(h,w,x,140+i,q_) for i,(x,q_) in enumerate([(180,1),(50,1.),(14,1.),(5,1.)])]; cut=np.zeros((h,w),np.uint8); red=np.zeros((h,w),np.uint8); P2=lambda x,yy:(int((yy-DOOR['y0'])*k),int((x-DOOR['x0'])*k))
for x0,y0,x1,y1,v,t in [(-.44,1.02,.02,1.44,255,2),(.02,1.44,.30,1.58,200,1),(-.42,.98,-.16,1.22,220,2),(-.40,.92,-.20,1.12,180,1),(-.30,1.30,-.02,1.52,150,1),(-.10,.86,.26,1.10,160,1),(-.34,.84,-.12,.94,230,3),(.05,.84,.2,.92,190,2),(-.45,1.2,-.3,1.36,150,1)]:
    c=np.array([P2(x0+(x1-x0)*u+.012*np.sin(u*5+x0*9),y0+(y1-y0)*u+.05*u*(1-u)) for u in np.linspace(0,1,14)],np.int32); cv2.polylines(cut,[c],False,v,t,cv2.LINE_AA)
for x,yy,a,l,t in [(-.02,.90,.2,.17,7),(.12,.99,.35,.15,5),(-.36,.88,1.2,.12,7),(.02,.86,-.6,.10,5),(.2,1.04,.3,.10,4),(-.40,.98,1.,.07,5)]: cv2.line(red,P2(x-l/2*np.cos(a),yy-l/2*np.sin(a)),P2(x+l/2*np.cos(a),yy+l/2*np.sin(a)),255,t,cv2.LINE_AA)
soot=np.clip(np.exp(-((X-.62)/.12)**2-((Y-2.6)/.4)**2)*(1+.6*G[1])-.2,0,1); mud=np.clip(step(1.12,.66,Y+.07*G[0]+.06*G[1])*(.7+.4*G[2]),0,1)
D[1024:,:832]=np.stack([soot,mud*.75,np.clip(cut/255.*(.75+.35*G[3]),0,1),np.clip(red/255.*(step(-.3,.7,G[2]+.6*G[3])),0,1)],-1); D[1024:,832:,1]=.12; save('escape_pod_h',D[...,0],D[...,1],D[...,2],D[...,3])

# ---- numbers ----
font=ImageFont.truetype('C:/Windows/Fonts/bahnschrift.ttf',196); font.set_variation_by_axes([700,88]) if hasattr(font,'set_variation_by_axes') else None
for i,t in enumerate(['07','12','19','23','31']):
    im=Image.new('L',(1024,512)); d=ImageDraw.Draw(im); d.text((545,256),t,font=font,fill=255,anchor='mm'); a=np.asarray(im).astype(f32)/255; a=cv2.warpAffine(a,np.float32([[1.28,0,-545*.28],[0,1.62,-256*.62]]),(1024,512))
    # Stencil bridges, where a digit closes on itself
    left=545-font.getlength(t)*.64
    for j,ch in enumerate(t):
        wide=font.getlength(ch)*1.28; mid=int(left+wide/2); left+=wide
        if ch in '0': a[:,mid-6:mid+7]*=(np.abs(np.arange(512)-256)<60)[:,None]
    st=np.zeros((512,1024),np.uint8); c=np.array([215,256]); star=[(c[0]+(118 if j%2==0 and j%4==0 else 118 if j%2==0 else 22)*np.sin(j*np.pi/4),c[1]-(118 if j%2==0 else 22)*np.cos(j*np.pi/4)) for j in range(8)]; cv2.fillPoly(st,[np.array(star,np.int32)],255,cv2.LINE_AA); half=np.zeros_like(st)
    for j in range(0,8,2): cv2.fillPoly(half,[np.array([c,star[j],star[(j+1)%8]],np.int32)],255,cv2.LINE_AA)
    cv2.imwrite(os.path.join(OUT,'escape_pod_n%d.png'%i),(np.dstack([half/255.*(st/255.),st/255.,a])*255).astype(np.uint8))
print('done',flush=True)
