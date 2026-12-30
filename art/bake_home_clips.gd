extends SceneTree
# Gives Bodd and Issa the busy hands Seven has at her Kiln: Bodd stirring at his stove, Issa at a bench.
# godot --headless --path . -s res://art/bake_home_clips.gd   ->   models/home_clips.res
const OUT="res://models/home_clips.res"
const SOURCE="Work"
const RATE=30.
const Hands=preload("res://art/issa_hands.gd")
const NEXT={"Hips":"Spine","Spine":"Spine1","Spine1":"Spine2","Spine2":"Neck","Neck":"Head","LeftShoulder":"LeftArm","LeftArm":"LeftForeArm","LeftForeArm":"LeftHand","RightShoulder":"RightArm","RightArm":"RightForeArm","RightForeArm":"RightHand","LeftUpLeg":"LeftLeg","LeftLeg":"LeftFoot","RightUpLeg":"RightLeg","RightLeg":"RightFoot"}
const PARTS=["Hips","Spine","Spine1","Spine2","Neck","Head","LeftShoulder","LeftArm","LeftForeArm","LeftHand","RightShoulder","RightArm","RightForeArm","RightHand","LeftUpLeg","LeftLeg","LeftFoot","LeftToeBase","RightUpLeg","RightLeg","RightFoot","RightToeBase"]

var fingers=[]

func _initialize(): bake.call_deferred()

func turn(b): return b.orthonormalized().get_rotation_quaternion()

# How a limb points at rest, so an arm that hangs at another angle still ends up where hers does
func aims(at):
 var out={}
 for a in NEXT: out[a]=(at[NEXT[a]]-at[a]).normalized()
 return out

func bake():
 var her=load("res://models/seven.scn").instantiate()
 root.add_child(her)
 var s=her.find_children("*","Skeleton3D",true,false)[0]
 var player=her.find_children("*","AnimationPlayer",true,false)[0]
 var rest={}
 var where={}
 for p in PARTS:
  var i=s.find_bone("mixamorig_"+p)
  rest[p]=turn(s.get_bone_global_rest(i).basis)
  where[p]=s.get_bone_global_rest(i).origin
 var from=aims(where)
 var length=player.get_animation(SOURCE).length
 player.play(SOURCE)
 var out=Resource.new()
 var his=watch(s,player,rest,where,RATE)
 out.set_meta("bodd",for_bodd(his[0],his[1],from,length))
 var hers=watch(s,player,rest,where,load("res://models/issa.res").get_meta("fps"))
 out.set_meta("issa",for_issa(hers[0],hers[1],from))
 var err=ResourceSaver.save(out,OUT,ResourceSaver.FLAG_COMPRESS)
 print("BAKE home clips ",error_string(err)," frames ",his[0].size()," and ",hers[0].size())
 her.free()
 quit(err)

# What every joint does in the world, frame by frame
func watch(s,player,rest,where,rate):
 var length=player.get_animation(SOURCE).length
 var count=roundi(length*rate)
 var moves=[]
 var sway=[]
 fingers.clear()
 for f in count+1:
  player.seek(minf(f/rate,length-.0001),true)
  var row={}
  for p in PARTS: row[p]=(turn(s.get_bone_global_pose(s.find_bone("mixamorig_"+p)).basis)*rest[p].inverse()).normalized()
  moves.append(row)
  fingers.append(Hands.bends(s))
  sway.append((s.get_bone_global_pose(s.find_bone("mixamorig_Hips")).origin-where.Hips)/where.Hips.y)
 # The loop closes on itself
 for p in PARTS: moves[count][p]=moves[0][p]
 sway[count]=sway[0]
 fingers[count]=fingers[0]
 return [moves,sway]

func for_bodd(moves,sway,from,length):
 var him=load("res://models/bodd.scn").instantiate()
 var s=him.find_children("*","Skeleton3D",true,false)[0]
 var player=him.find_children("*","AnimationPlayer",true,false)[0]
 var idle=player.get_animation("Idle_11")
 var base=str(idle.track_get_path(0)).get_slice(":",0)
 var where={}
 var rest={}
 for p in PARTS:
  var t=s.get_bone_global_rest(s.find_bone("mixamorig_"+p))
  where[p]=t.origin
  rest[p]=turn(t.basis)
 var mine=aims(where)
 var clip=Animation.new()
 clip.length=length
 clip.loop_mode=Animation.LOOP_LINEAR
 for i in s.get_bone_count():
  var bone=s.get_bone_name(i)
  var p=bone.trim_prefix("mixamorig_")
  if p in PARTS: continue
  # Fingers and the rest as he holds them when he stands
  for t in idle.get_track_count():
   if str(idle.track_get_path(t))!=base+":"+bone or idle.track_get_type(t)!=Animation.TYPE_ROTATION_3D: continue
   var track=clip.add_track(Animation.TYPE_ROTATION_3D)
   clip.track_set_path(track,NodePath(base+":"+bone))
   clip.rotation_track_insert_key(track,0.,idle.rotation_track_interpolate(t,0.))
 for p in PARTS:
  var i=s.find_bone("mixamorig_"+p)
  var up=s.get_bone_name(s.get_bone_parent(i)).trim_prefix("mixamorig_") if s.get_bone_parent(i)>=0 else ""
  var track=clip.add_track(Animation.TYPE_ROTATION_3D)
  clip.track_set_path(track,NodePath(base+":mixamorig_"+p))
  for f in moves.size():
   var world=placed(moves[f],p,mine,from)*rest[p]
   var parent=placed(moves[f],up,mine,from)*rest[up] if up in PARTS else Quaternion.IDENTITY
   clip.rotation_track_insert_key(track,minf(f/RATE,length),(parent.inverse()*world).normalized())
 var hips=clip.add_track(Animation.TYPE_POSITION_3D)
 clip.track_set_path(hips,NodePath(base+":mixamorig_Hips"))
 for f in sway.size(): clip.position_track_insert_key(hips,minf(f/RATE,length),where.Hips+sway[f]*where.Hips.y)
 him.free()
 return clip

func placed(row,p,mine,from):
 if p in NEXT and p not in ["Hips","Spine","Spine1","Spine2","Neck"]: return (row[p]*Quaternion(mine[p],from[p])).normalized()
 return row[p]

# Her joints rest without any turn of their own. Run this again whenever her model changes.
func for_issa(moves,sway,from):
 var model=load("res://models/issa.res")
 var bones=model.get_meta("bones")
 var where={}
 var index={}
 for i in bones.size():
  where[bones[i][0]]=bones[i][2]
  index[bones[i][0]]=i
 var mine=aims(where)
 var frames=[]
 var roots=[]
 for f in moves.size():
  var world=[]
  var row=[]
  for i in bones.size():
   var b=bones[i]
   var parent=world[int(b[1])] if int(b[1])>=0 else Quaternion.IDENTITY
   var now=placed(moves[f],b[0],mine,from) if b[0] in PARTS else parent
   world.append(now)
   row.append((parent.inverse()*now).normalized())
  Hands.pose(fingers[f],row,index)
  frames.append(row)
  roots.append(where.Hips+sway[f]*where.Hips.y)
 return {"frames":frames,"roots":roots}
