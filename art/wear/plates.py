# What the plated sets share: panels drawn as edge lines in the front and side views, domes, shin guards
from scout import *
import basic
def at_view(p,side,k):
    # Canvas place of a point, its side turned to his right for the front view and to his left for the side view
    q=p*np.array([-side if k==0 else side,1,1]); return canon(q,k)[0]
def line(uv,pts): q=np.array(pts,float); return np.interp(uv[:,1],q[:,0],q[:,1])
@memo
def panel(side,base,off,top,bottom,inner=None,rear=None,even=24,bulge=0.,fine=0,pull=0.):
    """A plate over his thigh. inner: (row, column) of its inner edge in the front view of his right leg; rear: of its back edge in the side view."""
    P0,F0=BASE[base]; s=lay_over(P0,F0,(P0[:,0]*side>.0)&(P0[:,1]>Yc(bottom)-.03)&(P0[:,1]<Yc(top)+.03),off,even,fine)
    def d(p):
        a,b=at_view(p,side,0),at_view(p,side,1); v=np.minimum(a[:,1]-top,bottom-a[:,1])
        if inner: v=np.minimum(v,np.where(p[:,2]>-.04,line(a,inner)-a[:,0],60)); v=np.where((p[:,2]<=-.04)&(p[:,0]*side<.12),-30,v)
        if rear: v=np.minimum(v,line(b,rear)-b[:,0])
        return v
    v=d(s.P); s.push(bulge*np.clip(v/45,0,1)**.6); s.cut(lambda p:d(p)); s.tidy(120); s.edge(5); return s
@memo
def dome(side,base,off,centre,size,height,power=2.2,even=80,slant=0.,fine=1,back=.012):
    # A knee cap: an oval in the front view (his right leg), swollen in the middle
    P0,F0=BASE[base]; s=lay_over(P0,F0,(P0[:,0]*side>0)&(np.abs(P0[:,1]-Yc(centre[1]))<size[1]/PXM+.03),off,even,fine)
    def d(p): a=at_view(p,side,0); u=(a[:,0]-centre[0]+slant*(a[:,1]-centre[1]))/size[0]; w=(a[:,1]-centre[1])/size[1]; q=1-(np.abs(u)**power+np.abs(w)**power); return np.where(p[:,2]>back,q,-1.)
    s.push(height*np.clip(d(s.P),0,1)**.5); s.cut(lambda p:d(p)); s.tidy(100); s.edge(5); return s
@memo
def greave(side,base,sheet,off,lo,hi,own,reach=20,most=.02,even=16):
    # Round his shin, over the trousers: lo and hi are its rows in front, at the side and behind
    P0,F0=BASE[base]; s=lay_over(P0,F0,(P0[:,0]*side>0)&(P0[:,1]>Yc(max(lo))-.05)&(P0[:,1]<Yc(min(hi))+.05),off,even,0); s.fit(SHEETS[sheet],own=OWNS[own],views=(0,1,2) if side>0 else (0,2,3),reach=reach,least=off*.6,most=most,relax=.6)
    c=s.P[np.abs(s.P[:,1]-Yc((min(lo)+max(hi))/2))<.05].mean(0)
    def e(p,q): a=np.arctan2(p[:,0]-c[0],p[:,2]-c[2]); k=np.cos(a); f,m,b=[Yc(v) for v in q]; return m+np.where(k>0,(f-m)*k**2,(b-m)*k**2)
    s.cut(lambda p:p[:,1]-e(p,lo)); s.cut(lambda p:e(p,hi)-p[:,1]); s.tidy(200); s.edge(5); return s
tr=basic.trousers(); sh=basic.shirt(); BASE.update(trousers=(tr.P.copy(),tr.F.copy()),shirt=(sh.P.copy(),sh.F.copy())); SHEETS={}; OWNS={}
def both(*q): return region(*q,*[[[896-x,y] for x,y in p] for p in q])
def belt_only():
    b,_=belt(); return b
