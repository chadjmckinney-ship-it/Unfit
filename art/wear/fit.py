import numpy as np,cv2,os
from fit_paths import W,SHEETS_IN
def raw(n):
    b=open(W+n+'.raw','rb').read(); nv,ni=np.frombuffer(b[:8],np.int32); o=8
    P=np.frombuffer(b,np.float32,nv*3,o).reshape(-1,3); o+=nv*12
    N=np.frombuffer(b,np.float32,nv*3,o).reshape(-1,3); o+=nv*12
    U=None
    if len(b)-o>ni*4: U=np.frombuffer(b,np.float32,nv*2,o).reshape(-1,2); o+=nv*8
    return P.astype(float),N.astype(float),U,np.frombuffer(b,np.int32,ni,o).reshape(-1,3)
ANG=[0.,-np.pi/2,np.pi]
def turn(P,k):
    a=ANG[k]; c,s=np.cos(a),np.sin(a); return np.stack([P[:,0]*c+P[:,2]*s,P[:,1],-P[:,0]*s+P[:,2]*c],1)
# the pack camera: 1080 px tall, centre (0,.925,4)
F=540/(1.092/4)
def project(P,k):
    q=turn(P,k); d=4-q[:,2]; return np.stack([F*q[:,0]/d,-F*(q[:,1]-.925)/d],1),d
def silhouette(P,T,k,s,tx,ty,size):
    uv,_=project(P,k); uv=uv*s+[tx,ty]; m=np.zeros(size,np.uint8); t=np.round(uv[T]*16).astype(np.int32)
    for a in t: cv2.fillConvexPoly(m,a,255,shift=4)
    return m
