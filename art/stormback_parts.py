# Fits the parts you bump into (stormback_body.gd, PARTS) to the Stormback as sculpted: python stormback_parts.py <folder with stormback.bin>
# It lays ribs along the barrel, a thin part along every plate edge, one for each toe, claw and length of tail and two up each blade,
# sizes each against the skin it covers, brings in any that stand too far past the skin, and writes <folder>/stormback_parts.txt
# to paste into PARTS. Everything is in sculpted metres, at rest, and worked on the right side only: the left is its mirror.
import struct,json,numpy as np,sys
OUT=sys.argv[1]; b=open(OUT+"/stormback.bin","rb").read(); n=struct.unpack("<I",b[:4])[0]; h=json.loads(b[4:4+n]); N=h["points"]; o=4+n
P=np.frombuffer(b,"<f4",N*3,o).reshape(-1,3).astype(float); o+=N*12; NRM=np.frombuffer(b,"<f4",N*3,o).reshape(-1,3).astype(float); o+=N*12; o+=N*16; o+=N*8; C=np.frombuffer(b,"<f4",N*4,o).reshape(-1,4); o+=N*16; UV2=np.frombuffer(b,"<f4",N*2,o).reshape(-1,2); o+=N*8; W=np.frombuffer(b,"<f4",N*4,o).reshape(-1,4); o+=N*16; Bn=np.frombuffer(b,"<i4",N*4,o).reshape(-1,4)
names=[x[0] for x in h["bones"]]; rest={x[0]:np.array(x[2],float) for x in h["bones"]}
K=.003016
def Q(x,y,X=0.): return np.array([X,(635-y)*K,(x-800)*K])
sx=P[:,2]/K+800; sy=635-P[:,1]/K
dom=np.array(names)[Bn[:,0]]; glass=C[:,1]>.5; plate=(C[:,2]>.5)&(C[:,0]<.5); claw=(C[:,2]>.5)&(C[:,0]>.5)
wof=lambda nm:np.where(Bn==names.index(nm),W,0).sum(1)
pauld=plate&((wof("fl1")>.3)|(wof("fr1")>.3))
PF=P*np.array([1,1,1.]); PF[:,0]=np.abs(PF[:,0]); NF=NRM*np.sign(P[:,:1]+1e-9)*np.array([1,0,0])+NRM*np.array([0,1,1])   # folded onto its right side: it is the same both sides
PARTS=[]   # [name, boneA, pointA, boneB, pointB, radius or None, how much of its own skin it should cover]
def part(name,ba,a,bb,b_,r=None,cover=92.,least=.02): PARTS.append([name,ba,np.array(a,float),bb,np.array(b_,float),r,cover,least])
def seg(p,a,b_):
    ab=b_-a; t=np.clip(((p-a)@ab)/max(ab@ab,1e-9),0,1); return np.linalg.norm(p-a-t[:,None]*ab,axis=1)
def outside(p,parts=None):
    parts=PARTS if parts is None else parts; best=np.full(len(p),9.); who=np.zeros(len(p),int)
    for i,q in enumerate(parts):
        d=seg(p,q[2],q[4])-q[5]; w=d<best; best=np.where(w,d,best); who=np.where(w,i,who)
    return best,who
def settle(rounds=4):
    for q in PARTS:
        if q[5] is None: q[5]=q[7]*2
    solid=~glass
    for k in range(rounds):
        d,who=outside(PF[solid])
        for i,q in enumerate(PARTS):
            if q[6] is None: continue
            w=who==i
            if w.sum()<8: continue
            q[5]=max(q[7],float(np.percentile(seg(PF[solid][w],q[2],q[4]),q[6])))
def ball(n):
    k=np.arange(n)+.5; hh=1-2*k/n; return np.stack([np.cos(k*2.39996)*np.sqrt(1-hh*hh),hh,np.sin(k*2.39996)*np.sqrt(1-hh*hh)],1)
def report(tag=""):
    solid=~glass; d,who=outside(PF[solid]); g=d*5
    print("%s parts %d | skin proud >0.25 m: %.1f%%  >0.15 m: %.1f%%  worst %.2f m"%(tag,len(PARTS),100*(g>.25).mean(),100*(g>.15).mean(),g.max()))
    # the other way: every part's surface, where it is not inside another part, against the skin
    Bq=ball(90); far=[]; V=PF[~glass].astype(np.float32); hide=(~glass)&(~plate)&(C[:,0]>.5); HP=PF[hide][::2]; HN=NF[hide][::2]; HV=HP.astype(np.float32)
    for i,q in enumerate(PARTS):
        s=np.concatenate([q[2]+(q[4]-q[2])*t+Bq*q[5] for t in (0,.25,.5,.75,1.)]); s=s[(s[:,1]>.01)&(s[:,0]>=0)]
        e,_=outside(s,[x for j,x in enumerate(PARTS) if j!=i]); s=s[e>-.01]
        if not len(s): far.append(0.); continue
        dd=[]
        for c in np.array_split(s,len(s)//200+1):
            D=np.linalg.norm(c[:,None,:].astype(np.float32)-V[None,::2,:],axis=2); H=np.linalg.norm(c[:,None,:].astype(np.float32)-HV[None,:,:],axis=2); k=H.argmin(1); out=((c-HP[k])*HN[k]).sum(1)>0; dd.append(np.where(out,D.min(1),0.))
        dd=np.concatenate(dd)
        far.append(float(np.percentile(dd,97)))
    far=np.array(far)*5; order=np.argsort(-far)[:8]
    print("   parts standing past the skin (97 in 100 of each part's bare surface): worst %.2f m; "%far.max()+", ".join("%s %.2f"%(PARTS[i][0],far[i]) for i in order))
    pr=np.zeros(len(PARTS)); 
    for i in range(len(PARTS)):
        w=(who==i)&(g>.15); pr[i]=w.sum()
    order=np.argsort(-pr)[:8]; print("   skin most proud near: "+", ".join("%s %d"%(PARTS[i][0],pr[i]) for i in order))
    return far
solid=~glass; R=np.radians
legbones=[a+b+c for a in "fh" for b in "lr" for c in "123"]
trunk=solid&np.isin(dom,["body","chest","neck"])&~pauld
def station(s,wide=12,who=None):
    w=(trunk if who is None else who)&(np.abs(sx-s)<wide); q=P[w]; return q,(q[:,1].min()+q[:,1].max())/2
def rib(s,ang,keep=.58,who=None):
    q,yc=station(s,12,who); d=np.array([np.cos(ang),np.sin(ang)]); e=np.stack([np.abs(q[:,0]),q[:,1]-yc],1); along=e@d; side=np.abs(e[:,0]*d[1]-e[:,1]*d[0]); near=(side<.07)&(along>0); far=np.percentile(along[near],95)
    return np.array([d[0]*far*keep,yc+d[1]*far*keep,(s-800)*K])
flip=lambda p:p*np.array([-1,1,1])
bone_at=lambda s:"neck" if s<588 else "chest" if s<=800 else "body"
# ---- barrel: ribs running its length, all the way round ----
ST=[640,730,820,910,1000]
for a,nm,keep in ((8,"flank",.62),(50,"shoulder",.60),(90,"ridge",.55)):
    for i in range(len(ST)-1):
        p0,p1=rib(ST[i],R(a),keep),rib(ST[i+1],R(a),keep)
        for m in ((1,) if abs(a)==90 else (1,)): part("%s %d%s"%(nm,i,"" if abs(a)==90 else "r" if m>0 else "l"),bone_at(ST[i]),p0*[m,1,1],bone_at(ST[i+1]),p1*[m,1,1],None,93.)
# Its belly is flat and close to the ground, so the parts under it are small and sit right on the skin: nothing hangs below it
def under(s,X,r):
    w=trunk&(np.abs(sx-s)<14)&(np.abs(np.abs(P[:,0])-X)<.05); return np.array([X,np.percentile(P[w][:,1],3)+r-.012,(s-800)*K])
BS=[650,730,820,910,985]
# Something down the middle, so it is solid right through
part("core 0","chest",Q(665,515),"chest",Q(800,512),.20,None); part("core 1","chest",Q(800,512),"body",Q(900,512),.20,None); part("core 2","body",Q(900,512),"body",Q(975,520),.19,None); part("core 3","neck",Q(590,497),"chest",Q(665,515),.15,None)
for X,nm,r in ((0.,"keel",.115),(.17,"bilge",.115),(.33,"chine",.115)):
    for i in range(len(BS)-1):
        if X>.3 and i in (0,3): continue      # its legs are there
        p0,p1=under(BS[i],X,r),under(BS[i+1],X,r)
        for m in ((1,) if X==0 else (1,)): part("%s %d%s"%(nm,i,"" if X==0 else "r" if m>0 else "l"),bone_at(BS[i]),p0*[m,1,1],bone_at(BS[i+1]),p1*[m,1,1],r,None)
# ---- neck ----
neckv=solid&np.isin(dom,["neck","chest","head"])&~pauld
NS=[588,614,640]
for i in range(2):
    w_=lambda s:np.array([0,np.percentile(P[neckv&(np.abs(sx-s)<10)&(np.abs(P[:,0])<.05)][:,1],3)+.108,(s-800)*K]); part("throat %d"%i,bone_at(NS[i]),w_(NS[i]),bone_at(NS[i+1]),w_(NS[i+1]),.12,None)
for a,nm in ((5,"neck side"),(90,"nape")):
    for i in range(2):
        p0,p1=rib(NS[i],R(a),.55,neckv),rib(NS[i+1],R(a),.55,neckv)
        for m in ((1,) if abs(a)==90 else (1,)): part("%s %d%s"%(nm,i,"" if abs(a)==90 else "r" if m>0 else "l"),bone_at(NS[i]),p0*[m,1,1],bone_at(NS[i+1]),p1*[m,1,1],None,93.)
# ---- head and jaw ----
def mid(who,s,wide=8):
    w=who&(np.abs(sx-s)<wide)
    while w.sum()<12: wide+=4; w=who&(np.abs(sx-s)<wide)
    q=P[w]; return np.array([0,(np.percentile(q[:,1],5)+np.percentile(q[:,1],95))/2,(s-800)*K])
skull=solid&np.isin(dom,["head","neck"])&~plate
for a,b_ in ((562,532),(532,500),(500,476)): part("skull %d"%a,"neck" if a>548 else "head",mid(skull,a),"head",mid(skull,b_),None,90.)
for m in (1,): part("cheek "+("r" if m>0 else "l"),"head",Q(545,505,.12*m),"head",Q(505,508,.075*m),None,90.)
jawv=solid&(dom=="jaw")
for a,b_ in ((540,510),(510,476)): part("jaw %d"%a,"jaw",mid(jawv,a),"jaw",mid(jawv,b_),None,90.)
for m in (1,): part("jaw side "+("r" if m>0 else "l"),"jaw",Q(538,532,.11*m),"jaw",Q(490,533,.075*m),None,90.)
# ---- plates that stand clear of what is under them: a thin part along every edge ----
def rim(name,bone,pts,cover=88.,least=.022):
    for i,(a,b_) in enumerate(pts):
        for m in ((1,) if a[0]==0 and b_[0]==0 else (1,)): part("%s %d%s"%(name,i,"" if a[0]==0 and b_[0]==0 else "r" if m>0 else "l"),bone,a*np.array([m,1,1]),bone,b_*np.array([m,1,1]),None,cover,least)
rim("brow","head",[(Q(465,485,0),Q(503,475,.20)),(Q(503,475,.20),Q(555,464,.215)),(Q(466,484,0),Q(556,441,0)),(Q(556,448,.02),Q(556,462,.20)),(Q(500,463,.02),Q(505,472,.19))])
rim("collar","neck",[(Q(525,443,0),Q(562,455,.24)),(Q(562,455,.24),Q(610,452,.245)),(Q(528,441,0),Q(578,430,0)),(Q(590,430,.03),Q(606,446,.23))])
rim("yoke","chest",[(Q(567,412,0),Q(602,431,.33)),(Q(602,431,.33),Q(676,440,.365)),(Q(570,410,0),Q(628,398,0)),(Q(640,400,.05),Q(668,430,.35))])
for m,s in ((1,"r"),):
    w=pauld&(P[:,0]*m>0); q=P[w]; c=q.mean(0); u,sg,vt=np.linalg.svd(q-c,full_matrices=False); t=(q-c)@vt[0]; t2=(q-c)@vt[1]
    for k in (-1,1): o=c+vt[1]*k*np.percentile(np.abs(t2),60); part("shoulder plate %s%d"%(s,k),"chest",o+vt[0]*np.percentile(t,8),"chest",o+vt[0]*np.percentile(t,92),None,88.,.03)
# ---- legs, feet and claws ----
F2y,F3y=(635-546)*K,(635-606)*K
for leg,pad,xk in (("f",Q(640,621,.40),618.),("h",Q(946,621,.40),926.)):
    for m,s in ((1,"r"),):
        n=leg+s; w=solid&np.isin(dom,[n+"1",n+"2",n+"3"])&(P[:,0]*m>0)
        def at_y(y): k=w&(np.abs(P[:,1]-y)<.03); q=P[k]; return np.array([(np.percentile(q[:,0],4)+np.percentile(q[:,0],96))/2,y,(np.percentile(q[:,2],4)+np.percentile(q[:,2],96))/2])
        part(n+" haunch",n+"1",at_y(.42),n+"1",at_y(.33),None,90.)
        part(n+" upper",n+"1",at_y(.33),n+"2",at_y(F2y-.02),None,92.); part(n+" lower",n+"2",at_y(F2y-.02),n+"3",at_y(.15),None,92.)
        P_=pad*[m,1,1]; part(n+" ankle",n+"3",at_y(.15),n+"3",P_+[0,.04,.012],None,92.)
        for k in (-1,1): part(n+" pad %d"%k,n+"3",P_+[k*.085,.02,.055],n+"3",P_+[k*.095,.02,-.03],None,90.,.04)
        for j in ((-2,-1,0,1) if leg=="f" else (-1,0,1)):
            small=j==-2; X=pad[0]+(-.160 if small else j*.094); out=-.016 if small else j*.012; back=14 if small else 3*abs(j)
            a=Q(xk+8+back,618,X*m); b_=Q(xk-22+back,622,(X+out*.6)*m); c=Q(xk-46+back+(10 if small else 5*abs(j)),630.5,(X+out)*m)
            part(n+" toe %d"%j,n+"3",a,n+"3",b_,None,90.,.03); part(n+" claw %d"%j,n+"3",b_,n+"3",c,None,88.,.02)
# ---- tail ----
tailv=solid&((sx>1000)|np.isin(dom,["tail1","tail2","tail3","tail4","tail5"]))&~np.isin(dom,legbones)
TS=[1005,1040,1070,1100,1130,1160,1188,1215,1242,1268,1294,1316]; tb=lambda s:"body" if s<1040 else "tail1" if s<1100 else "tail2" if s<1160 else "tail3" if s<1215 else "tail4" if s<1268 else "tail5"
for i in range(len(TS)-1): part("tail %d"%i,tb(TS[i]),mid(tailv,TS[i],6),tb(TS[i+1]),mid(tailv,TS[i+1],6),None,93.)
settle(5)
far=report("first")
def used():
    d,who=outside(PF[solid]); return np.bincount(who,minlength=len(PARTS))
for turn in range(4):
    worst=0
    for i,q in enumerate(PARTS):
        if far[i]>.35 and q[6] is not None and q[6]>72: q[6]-=5; worst+=1
    if not worst: break
    settle(3); far=report("turn %d (%d parts brought in)"%(turn,worst))
# parts that hold no skin of their own are not needed
n_=used(); PARTS[:]=[q for q,k in zip(PARTS,n_) if k>=8 or q[0].startswith("core")]; settle(2); far=report("kept")
# ---- blades: two lengths down the middle of each, following its bow ----
BL=[]
for s_,m in (("l",-1),("r",1)):
    for j in range(6):
        w=glass&(np.round(UV2[:,1])==1+j*2+(m>0)); q=P[w]; t=C[w][:,2]; root=rest["b%s%d"%(s_,j+1)]
        pts=[q[np.abs(t-a)<.06].mean(0) for a in (.06,.5,.93)]
        for a,b_,lo,hi in ((pts[0],pts[1],0.,.5),(pts[1],pts[2],.5,1.)):
            k=(t>=lo)&(t<=hi); BL.append(["blade %s%d"%(s_,j+1),"b%s%d"%(s_,j+1),a,"b%s%d"%(s_,j+1),b_,float(np.percentile(seg(q[k],a,b_),80))])
gl=np.concatenate([np.minimum.reduce([seg(P[glass],x[2],x[4])-x[5] for x in BL])[:,None]],1)[:,0]*5
print("blades: %d parts; amber proud >0.15 m: %.1f%%, worst %.2f m; radii %.2f to %.2f m"%(len(BL),100*(gl>.15).mean(),gl.max(),min(x[5] for x in BL)*5,max(x[5] for x in BL)*5))
other=lambda b:(b[0]+"l"+b[2:]) if len(b)==3 and b[0] in "fh" and b[1]=="r" else b
ALL=[]
for q in PARTS:
    ALL.append([q[0],q[1],q[2],q[3],q[4],q[5]])
    if abs(q[2][0])>1e-6 or abs(q[4][0])>1e-6: ALL.append([q[0]+" (left)",other(q[1]),q[2]*[-1,1,1],other(q[3]),q[4]*[-1,1,1],q[5]])
d0=np.min([seg(P[solid],x[2],x[4])-x[5] for x in ALL],0)*5; print("both sides, as sculpted: %d parts; skin proud >0.25 m: %.2f%%  >0.15 m: %.1f%%  worst %.2f m"%(len(ALL),100*(d0>.25).mean(),100*(d0>.15).mean(),d0.max()))
ALL=ALL+BL
f=lambda v:"Vector3(%s)"%",".join(("%.3f"%x).rstrip("0").rstrip(".") if abs(x)>=.0005 else "0" for x in v)
lines=[' ["%s",%s,"%s",%s,%s],'%(q[1],f(q[2]-rest[q[1]]),q[3],f(q[4]-rest[q[3]]),("%.3f"%q[5]).rstrip("0")) for q in ALL]
open(OUT+"/stormback_parts.txt","w").write("\n".join(lines).rstrip(",")); print("written",len(ALL),"parts")

