extends RefCounted
# Generator 0 is the original fixed map. Never reinterpret an old save as a
# new seed. Keep generator 1's stream names and placement order stable.
const VERSION=4
const WRECK=Vector2(-5.9,-4.9)
var generator=0
var terrain
const MAX_LENGTH=16
const TILE=172
const LETTERS="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CARDINALS=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
var key=""
var pod=Vector2(98,-79)
var pass_axis=Vector2.RIGHT
var station=Vector2(676,0)
var landmarks={}
var phases=Vector2.ZERO
var regions=[1,2,3,4]
var warp=Vector2.ZERO
var angle=0.
var spacing=Vector2(5700.,4800.)
var channel_axis=Vector2.RIGHT
var channel_shift=0.
var channel_width=0.

static func random_key():
 var value=""
 for i in 10:
  if i==5: value+="-"
  value+=LETTERS[randi()%LETTERS.length()]
 return value

static func valid(value):
 if not value is String or value.is_empty() or value.length()>MAX_LENGTH: return false
 for c in value:
  if c not in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_": return false
 return true

func stream(salt:int)->int:
 if key=="": return salt
 return (key+"/"+str(salt)).hash() & 0x7fffffff

func _init(value="",revision=VERSION):
 key=value
 generator=0 if key=="" else revision
 if generator>=2: terrain=preload("res://geography.gd").new(stream(210),generator,WRECK)
 var depot=Vector2(1376,-344)
 var cave=Vector2(1204,516)
 if key!="":
  var r=RandomNumberGenerator.new()
  r.seed=stream(101)
  # Each bearing follows an existing valley trail away from the wreck.
  pod=Vector2.from_angle([-.68,.41,1.76,1.76-PI,PI-.68][r.randi_range(0,4)])*r.randf_range(104.,131.)
  phases=Vector2(r.randf(),r.randf())*TAU
  if generator<4:
   pass_axis=CARDINALS[r.randi_range(0,3)]
   station=pass_axis*r.randf_range(660.,712.)
   var side=pass_axis.orthogonal()*(1. if r.randf()<.5 else -1.)
   depot=outpost(r,side)
   cave=outpost(r,-side)
  r.seed=stream(102)
  angle=r.randf()*TAU
  warp=Vector2(r.randf(),r.randf())*TAU
  spacing=Vector2(r.randf_range(4800.,6060.),r.randf_range(4250.,5310.))
  # Keep the first province Capwood. Permute the three frontier biomes.
  for i in [3,2]:
   var j=r.randi_range(1,i)
   var swap=regions[j]
   regions[j]=regions[i]
   regions[i]=swap
  channel_axis=Vector2.from_angle(r.randf()*TAU)
  channel_shift=r.randf_range(-550.,550.)
  channel_width=r.randf_range(26.,44.)
 # Older worlds keep their level ground and vegetation exclusions beneath saved builds.
 if generator>=4: return
 for point in [station,depot,cave]:
  var id=Vector2i((point/float(TILE)).round())
  var kind=[0,3,4][landmarks.size()]
  landmarks[id]={"p":point,"kind":kind}

func outpost(r,side):
 var tile=pass_axis*r.randi_range(6,9)+side*r.randi_range(2,4)
 return tile*TILE+Vector2(r.randf_range(-28.,28.),r.randf_range(-28.,28.))

func bearing():
 return ["east","southeast","south","southwest","west","northwest","north","northeast"][posmod(roundi(pod.angle()/(PI*.25)),8)]

func on_pass(p:Vector2,width:float,length:float)->bool:
 if generator>=4: return false
 var along=p.dot(pass_axis)
 return along>0. and along<length and absf(p.cross(pass_axis))<width

# Keep trees and boulders off the rescue path and legacy exits.
func clear_lane(p:Vector2)->bool:
 return key=="" or (not on_pass(p,3.,55.) and (p.dot(pod)<0. or absf(p.cross(pod.normalized()))>3.))

func province_point(p:Vector2)->Vector2:
 if key!="": p=p.rotated(angle)
 var x=p.x+640.*sin(p.y*.0019+warp.x)+250.*cos(p.y*.0053+p.x*.0016+warp.y)
 var z=p.y+450.*sin(p.x*.0021+warp.y)+260.*sin(p.x*.0035+p.y*.0023+warp.x)
 return Vector2(x,z)

# Shallow meltwater channels. Fade out around Landfall and level site pads.
func water(p:Vector2)->float:
 if key=="": return 0.
 var u=p.dot(channel_axis)
 var v=p.cross(channel_axis)+channel_shift+214.*sin(.002*u+warp.x)+58.*cos(.005*u+warp.y)
 var bank=absf(wrapf(v,-1700.,1700.))
 if bank>channel_width: return 0.
 return (1.-smoothstep(channel_width*.45,channel_width,bank))*smoothstep(940.,1300.,p.length())
