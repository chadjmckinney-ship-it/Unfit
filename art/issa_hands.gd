extends RefCounted
# Issa's hands. Meshy fitted them back to front: its thumb joints sit in her little finger, its
# little-finger joints in her thumb, and index and ring changed places. The knuckles also sat 4 cm from
# the wrist, so half the palm folded with the fingers. This puts every joint where her own hand has it,
# ties the skin to it again, and takes the bends from Seven, who has the same takes with sound hands.
# Used by bake_issa.gd and bake_home_clips.gd. Measured on Live Wire 02: measure again for another model.
const FINGERS=["Index","Middle","Ring","Pinky"]
# frame: toward the thumb, toward the fingertips, out of the palm. Fingers: knuckle, middle, end joint, tip.
const HANDS={
 "Left":{
  "frame":[Vector3(-0.0911,0.1366,0.9864),Vector3(0.5472,-0.8208,0.1641),Vector3(-0.8320,-0.5547,0.0000)],
  "Index":[Vector3(0.5130,0.9721,0.0043),Vector3(0.5327,0.9276,0.0082),Vector3(0.5472,0.9047,0.0103),Vector3(0.5605,0.8836,0.0124)],
  "Middle":[Vector3(0.5209,0.9682,-0.0171),Vector3(0.5431,0.9244,-0.0176),Vector3(0.5573,0.8997,-0.0178),Vector3(0.5695,0.8786,-0.0181)],
  "Ring":[Vector3(0.5165,0.9700,-0.0423),Vector3(0.5321,0.9313,-0.0442),Vector3(0.5472,0.9045,-0.0456),Vector3(0.5604,0.8814,-0.0468)],
  "Pinky":[Vector3(0.5070,0.9776,-0.0578),Vector3(0.5221,0.9430,-0.0683),Vector3(0.5325,0.9256,-0.0740),Vector3(0.5428,0.9082,-0.0797)],
  "Thumb":[Vector3(0.4540,1.0306,-0.0125),Vector3(0.4638,0.9832,0.0226),Vector3(0.4766,0.9557,0.0373),Vector3(0.4886,0.9299,0.0511)],
 },
 "Right":{
  "frame":[Vector3(0.0911,0.1366,0.9864),Vector3(-0.5472,-0.8208,0.1641),Vector3(0.8320,-0.5547,-0.0000)],
  "Index":[Vector3(-0.5142,0.9730,0.0047),Vector3(-0.5347,0.9290,0.0087),Vector3(-0.5494,0.9063,0.0109),Vector3(-0.5630,0.8854,0.0130)],
  "Middle":[Vector3(-0.5218,0.9682,-0.0201),Vector3(-0.5447,0.9253,-0.0186),Vector3(-0.5582,0.9004,-0.0178),Vector3(-0.5698,0.8790,-0.0171)],
  "Ring":[Vector3(-0.5185,0.9714,-0.0419),Vector3(-0.5347,0.9332,-0.0431),Vector3(-0.5497,0.9065,-0.0441),Vector3(-0.5627,0.8833,-0.0449)],
  "Pinky":[Vector3(-0.5073,0.9770,-0.0618),Vector3(-0.5231,0.9437,-0.0680),Vector3(-0.5339,0.9271,-0.0714),Vector3(-0.5447,0.9104,-0.0748)],
  "Thumb":[Vector3(-0.4540,1.0306,-0.0125),Vector3(-0.4634,0.9863,0.0215),Vector3(-0.4736,0.9602,0.0337),Vector3(-0.4834,0.9351,0.0456)],
 },
}
# How far along the hand two neighbours stop sharing skin, in metres from the wrist
const WEBS={"Left":{"Index":.163,"Middle":.150,"Ring":.127,"Thumb":.095},"Right":{"Index":.163,"Middle":.152,"Ring":.122,"Thumb":.092}}
# The most two neighbouring knuckles fold apart
const SPREAD=.42
# Takes Seven does not have under the same name
const OTHER={"Idle_6":"Idle_4"}

static func joints(bones,index):
 for side in HANDS:
  for f in FINGERS+["Thumb"]:
   for k in 3: bones[index[side+"Hand"+f+str(k+1)]][2]=HANDS[side][f][k]

# ---------------------------------------------------------------- the skin
static func spot(p,wrist,frame):
 var d=p-wrist
 return Vector3(d.dot(frame[0]),d.dot(frame[1]),d.dot(frame[2]))

# Where the middle of a finger lies across the hand, this far from the wrist
static func across(line,way):
 var k=0
 while k<line.size()-2 and way>line[k+1].y: k+=1
 return lerpf(line[k].x,line[k+1].x,(way-line[k].y)/(line[k+1].y-line[k].y))

static func skin(a,bones,index):
 var points=a[Mesh.ARRAY_VERTEX]
 var ids=a[Mesh.ARRAY_BONES]
 var weights=a[Mesh.ARRAY_WEIGHTS]
 # Points along a texture seam are doubled and have to move as one
 var same={}
 var of=PackedInt32Array()
 for p in points:
  var key=Vector3i((p*100000.).round())
  if not same.has(key): same[key]=same.size()
  of.append(same[key])
 for side in HANDS:
  var hand=index[side+"Hand"]
  var family=[hand]
  for f in FINGERS+["Thumb"]:
   for k in 3: family.append(index[side+"Hand"+f+str(k+1)])
  var share={}
  var at={}
  for i in points.size():
   var sum=0.
   for k in 4: if ids[i*4+k] in family: sum+=weights[i*4+k]
   if sum>.001:
    share[i]=sum
    at[of[i]]=points[i]
  var next={}
  var tri=a[Mesh.ARRAY_INDEX]
  for t in range(0,tri.size(),3):
   for k in 3:
    var u=of[tri[t+k]]
    var v=of[tri[t+(k+1)%3]]
    if not at.has(u) or not at.has(v): continue
    if not next.has(u): next[u]={}
    if not next.has(v): next[v]={}
    next[u][v]=true
    next[v][u]=true
  var held={}
  var depth={}
  for v in at:
   var s=spot(at[v],bones[hand][2],HANDS[side].frame)
   held[v]=hold(s,side,bones[hand][2])
   depth[v]=s.y
  # Ease the palm and the skin between the fingers. The fingers themselves stay as sharp as they are.
  for turn in 4:
   var was=held.duplicate()
   for v in at:
    var ease=.5*(1.-smoothstep(.150,.172,depth[v]))
    if ease<=0. or not next.has(v): continue
    var mean=PackedFloat32Array()
    mean.resize(16)
    for u in next[v]:
     for k in 16: mean[k]+=was[u][k]/next[v].size()
    var out=was[v].duplicate()
    for k in 16: out[k]=lerpf(out[k],mean[k],ease)
    held[v]=out
  for i in share:
   var all=[]
   for k in 4:
    if weights[i*4+k]>0. and ids[i*4+k] not in family: all.append([weights[i*4+k],ids[i*4+k]])
   for k in 16:
    if held[of[i]][k]>.004: all.append([held[of[i]][k]*share[i],family[k]])
   all.sort_custom(func(x,y): return x[0]>y[0])
   all.resize(mini(all.size(),4))
   var sum=0.
   for x in all: sum+=x[0]
   for k in 4:
    ids[i*4+k]=all[k][1] if k<all.size() else 0
    weights[i*4+k]=all[k][0]/sum if k<all.size() else 0.
 a[Mesh.ARRAY_BONES]=ids
 a[Mesh.ARRAY_WEIGHTS]=weights

# Weights in the order hand, index 1-3, middle 1-3, ring 1-3, little 1-3, thumb 1-3
static func hold(s,side,wrist):
 var out=PackedFloat32Array()
 out.resize(16)
 var lines={}
 for f in HANDS[side]:
  if f!="frame": lines[f]=HANDS[side][f].map(func(p): return spot(p,wrist,HANDS[side].frame))
 var web=WEBS[side]
 # The thumb first: all of it beyond the web, and the ball of it fading into the palm
 var t=lines.Thumb
 var near=Geometry3D.get_closest_point_to_segment(s,t[0],t[3])
 var ball=1.-smoothstep(.012,.036,Vector2(s.x-near.x,(s.z-near.z)*.7).length())
 var edge=(across(lines.Index,s.y)+across(t,s.y))*.5
 var thumb=lerpf(ball,1. if s.x>edge else 0.,smoothstep(web.Thumb-.004,web.Thumb+.006,s.y))
 var rest=1.-thumb
 chain(out,13,s,t,thumb,[[-.004,.034],[-.012,.012],[-.008,.008]])
 # Then the four fingers side by side. Beyond the web a point belongs to one of them only.
 var part=PackedFloat32Array([1.,0.,0.,0.])
 for k in 3:
  var mine=across(lines[FINGERS[k]],s.y)
  var other=across(lines[FINGERS[k+1]],s.y)
  var u=clampf((s.x-mine)/(other-mine),0.,1.)
  var wide=.5*(1.-smoothstep(web[FINGERS[k]]-.018,web[FINGERS[k]]+.005,s.y))
  var over=smoothstep(.5-wide,.5+wide,u) if wide>.01 else (1. if u>.5 else 0.)
  for j in k+1: part[j]*=1.-over
  part[k+1]=over
 for k in 4: chain(out,1+k*3,s,lines[FINGERS[k]],part[k]*rest,[[-.017,.013],[-.009,.009],[-.007,.007]])
 return out

static func chain(out,first,s,line,amount,bands):
 var along=(line[3]-line[1]).normalized()
 var left=amount
 for k in 3:
  var past=(s-line[k]).dot((line[1]-line[0]).normalized() if first==13 and k==0 else along)
  var on=left*smoothstep(bands[k][0],bands[k][1],past)
  if k==0: out[0]+=left-on
  else: out[first+k-1]+=left-on
  left=on
 out[first+2]+=left

# ---------------------------------------------------------------- the bends
# What Seven's fingers do in this frame: how far each knuckle and middle joint is bent, and where the
# two bones of the thumb point, all seen from the palm
static func bends(sk):
 var out={}
 for side in HANDS:
  var p={}
  for f in FINGERS+["Thumb"]:
   for k in ["1","2","3"]: p[f+k]=sk.get_bone_global_pose(sk.find_bone("mixamorig_"+side+"Hand"+f+k)).origin
  var way=((p.Middle1+p.Ring1)*.5-sk.get_bone_global_pose(sk.find_bone("mixamorig_"+side+"Hand")).origin).normalized()
  var to=p.Index1-p.Pinky1
  to=(to-way*to.dot(way)).normalized()
  var palm=way.cross(to)*(1. if side=="Left" else -1.)
  var row={}
  for f in FINGERS:
   var turn=[]
   for k in 2:
    var d=p[f+str(k+2)]-p[f+str(k+1)]
    turn.append(atan2(d.dot(palm),d.dot(way)))
   row[f]=[turn[0],wrapf(turn[1]-turn[0],-PI,PI)]
  var thumb=[]
  for k in 2:
   var d=(p["Thumb"+str(k+2)]-p["Thumb"+str(k+1)]).normalized()
   thumb.append(Vector3(d.dot(to),d.dot(way),d.dot(palm)))
  row.Thumb=thumb
  out[side]=row
 return out

static func swing(from,to,most):
 var angle=from.angle_to(to)
 if angle<.001: return Quaternion.IDENTITY
 return Quaternion(from.cross(to).normalized(),minf(angle,most))

# Put those bends on Issa's fingers. Every rotation is in model axes, as her clips are.
static func pose(row,frame,index):
 for side in HANDS:
  var h=HANDS[side]
  var palm=h.frame[2]
  # Neighbours share skin up to the web, so one knuckle cannot fold far without the next
  var folds=FINGERS.map(func(f): return clampf(row[side][f][0],-.1,1.25))
  for turn in 4:
   for k in 3:
    var apart=folds[k+1]-folds[k]
    var over=(absf(apart)-SPREAD)*signf(apart)*.5 if absf(apart)>SPREAD else 0.
    folds[k]+=over
    folds[k+1]-=over
  for f in FINGERS:
   var line=(h[f][3]-h[f][1]).normalized()
   var axis=line.cross(palm).normalized()
   var knuckle=folds[FINGERS.find(f)]-atan2(line.dot(palm),line.dot(h.frame[1]))
   var middle=clampf(row[side][f][1],.07,1.45)
   for k in 3: frame[index[side+"Hand"+f+str(k+1)]]=Quaternion(axis,[knuckle,middle,minf(middle*.6,.8)][k])
   # Her little finger was sculpted wide open. Bring it in beside the others.
   var first=index[side+"Hand"+f+"1"]
   frame[first]=Quaternion(h.frame[1].cross(h.frame[0]).normalized(),{"Pinky":.13,"Ring":.03}.get(f,0.))*frame[first]
  var t=h.Thumb
  var aim=row[side].Thumb.map(func(d): return h.frame[0]*d.x+h.frame[1]*d.y+h.frame[2]*d.z)
  var one=swing((t[1]-t[0]).normalized(),aim[0],.5)
  var two=swing((t[2]-t[1]).normalized(),one.inverse()*aim[1],.65)
  frame[index[side+"HandThumb1"]]=one
  frame[index[side+"HandThumb2"]]=two
  frame[index[side+"HandThumb3"]]=Quaternion.IDENTITY.slerp(two,.6)
