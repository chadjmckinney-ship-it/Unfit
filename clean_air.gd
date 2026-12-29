extends RefCounted
# The Living Filter: Old Mother Cap's amber, grown over with her gills, breathing for a room. It works in any room that is
# closed all the way round and roofed, in any biome. Inside, spores leave your lungs at once. Stay a minute and you carry
# Clean Air out with you: quicker breath for a quarter of an hour.
#
# A room is found by walking outward from the filter over a grid of half metre squares until walls stop it. Doorways and
# windows count as wall, the same as when a Settlement Core looks at a bedroom.
const Core=preload("res://settlement.gd")
const ID="living_filter"
const CELL=.5
const FAR=14.
const STOREY=2.4
# How much of the floor has to have a roof over it
const COVER=.9
const WAIT=60.
const LASTS=900.
const STAMINA=.15
# Exposure lost a second in there. It fills in about twenty
const CLEAR=1.4
const SIDES=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
var g
var list=[]
var revision=-1
# Each world has its own builder, and each counts from nought
var counted
var clean=false
var inside=0.
var fresh=0.
# What has been said about it, so it is said once
var told={}

func setup(game): g=game
func reset():
 list.clear()
 revision=-1
 clean=false
 inside=0.
 fresh=0.
 told={}

func filters():
 var b=g.builder
 if revision!=b.housing_revision or not is_same(counted,b):
  counted=b
  revision=b.housing_revision
  list=b.pieces.filter(func(rec): return rec.id==ID)
  for rec in list: rec.erase("air")
 return list
func room(rec):
 if not rec.has("air"):
  rec.air=survey(rec)
  g.builder.filter_model.breathe(rec.node,rec.air.sealed)
 return rec.air
func square(rec,p):
 return Vector2((p.x-rec.pos.x)/CELL,(p.z-rec.pos.z)/CELL)
func crosses(a,b,wall): return Geometry2D.segment_intersects_segment(a,b,wall[0],wall[1])!=null

func survey(rec):
 var walls=[]
 var shut={}
 var roofed={}
 for it in g.builder.pieces:
  var dy=it.pos.y-rec.pos.y
  if dy<-1.5 or dy>5. or Core.flat(it.pos-rec.pos).length()>FAR+2.: continue
  var kind=Core.encloses(g.builder,it)
  var mid=square(rec,it.pos)
  if kind=="wall" and dy<1.:
   # A little long at each end, so corners meet
   var along=Vector2(cos(it.rot_y),-sin(it.rot_y))*(1.04/CELL)
   # Both faces of it. A square can land right on a wall, and a single line a hair off true would let it through
   var face=along.orthogonal().normalized()*(.03/CELL)
   for wall in [[mid-along-face,mid+along-face],[mid-along+face,mid+along+face]]:
    walls.append(wall)
    for x in range(floori(mid.x)-3,ceili(mid.x)+4):
     for y in range(floori(mid.y)-3,ceili(mid.y)+4):
      for way in 2:
       var step=Vector2i(1-way,way)
       if crosses(Vector2(x,y),Vector2(x+step.x,y+step.y),wall): shut[[x,y,way]]=true
  elif dy>1. and (kind=="roof" or it.id=="floor"):
   for x in range(floori(mid.x)-3,ceili(mid.x)+4):
    for y in range(floori(mid.y)-3,ceili(mid.y)+4):
     var off=((Vector2(x,y)-mid)*CELL).rotated(it.rot_y)
     if maxf(absf(off.x),absf(off.y))<=1.05: roofed[Vector2i(x,y)]=true
 var cells={Vector2i.ZERO:true}
 var edge=[Vector2i.ZERO]
 var open=false
 while not edge.is_empty():
  var c=edge.pop_back()
  if Vector2(c).length()*CELL>FAR:
   open=true
   break
  for s in SIDES:
   var n=c+s
   if cells.has(n): continue
   var low=c if s.x+s.y>0 else n
   if shut.has([low.x,low.y,0 if s.x!=0 else 1]): continue
   cells[n]=true
   edge.append(n)
 var covered=0
 for c in cells:
  if roofed.has(c): covered+=1
 var why=""
 if open: why="Close the walls around it"
 elif covered<cells.size()*COVER: why="Finish the roof over this room"
 return {"cells":cells,"walls":walls,"sealed":why=="","why":why}

func holds(rec,p):
 if p.y<rec.pos.y-.6 or p.y>rec.pos.y+STOREY or Core.flat(p-rec.pos).length()>FAR: return false
 var air=room(rec)
 if not air.sealed: return false
 var at=square(rec,p)
 var c=Vector2i(floori(at.x),floori(at.y))
 for off in [Vector2i.ZERO,Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
  # The square has to be on your side of every wall
  if air.cells.has(c+off) and not air.walls.any(func(wall): return crosses(at,Vector2(c+off),wall)): return true
 return false
func at(p): return filters().any(func(rec): return holds(rec,p))

func tick(dt):
 clean=at(g.pos)
 if not clean:
  inside=0.
  fresh=maxf(0.,fresh-dt)
  return
 inside+=dt
 if inside>=WAIT: breathe()
func breathe():
 fresh=LASTS
 if told.has("fresh") or g.message_time>0.: return
 told.fresh=true
 g.say("Your lungs are clear for the first time since we landed. It will stay with you for a while after you go out. Your breath comes back faster.",7.)
func slept():
 if at(g.pos): fresh=LASTS
func stamina(): return STAMINA if fresh>0. else 0.
func way(v):
 v.y=0.
 return v.normalized()
# Beside one: whether it is doing anything, and if not, what the room needs
func prompt():
 for rec in filters():
  var to=rec.pos-g.pos
  if absf(to.y)>1.2 or Core.flat(to).length()>2.2 or g.aim.dot(way(to))<.7: continue
  var why=room(rec).why
  return "LIVING FILTER    /    "+("The air in here is clean" if why=="" else why)
 return ""
func hud_line():
 if fresh>0.: return "CLEAN AIR / Stamina regen +%d%%"%roundi(STAMINA*100.)
 if clean: return "CLEAN AIR / %d s to full lungs"%ceili(WAIT-inside)
 return g.yard.hud_line()

func serialize(): return {"fresh":snappedf(fresh,.1),"told":told.keys()}
func deserialize(d):
 reset()
 if not d is Dictionary: return
 if g.records.is_number(d.get("fresh")): fresh=clampf(d.fresh,0.,LASTS)
 if d.get("told") is Array:
  for k in d.told:
   if k is String: told[k]=true
