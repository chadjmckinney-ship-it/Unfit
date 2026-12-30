extends RefCounted

# Each resident owns one bed in one world. Keep live piece references during play and
# recover them by position on load, independent of the order and names of Cores.
const Core=preload("res://settlement.gd")
const INTERVAL=60.
const WALK=12.
const LIMIT=240
const PRODUCTS=["wooden_arrow","arrow"]
var g
var core
var bed
var on_duty=false
var engineer: # Original save and Issa control.
 get: return on_duty
 set(value): on_duty=value
var product="wooden_arrow"
var target=0
var progress=0.
var revision=-1
var problem=""
var fallback=Vector3.ZERO
var refit_on_load=false

# Where she spends the day, and how she gets there
var errands=preload("res://errands.gd").new()
var walk_pace=1.4
var girth=.29
var rise=1.9

func person(): return "Issa"
func body(): return g.rescue.issa
func anchor(): return g.rescue.home
func hour(): return fmod(g.elapsed,g.Clock.DAY)
func rise_up(_dt): return true
func eye_line(): return 1.36

func haunts():
 var h=hour()
 if h<50. or h>1350.: return ["home"]
 if h>1000.: return ["fire","home","fire"]
 return ["bench","bench","forge","bench","brick_forge","bench"] if on_duty else ["bench","forge","fire","bench","brick_forge","home"]

func place_for(key):
 match key:
  "home": return {"p":anchor(),"turn":body().rotation.y}
  "fire": return dry(errands.round_fire(g.builder.nearest_heat(anchor(),10.)))
  "bench": return dry(errands.beside(errands.nearest("workbench"),[Vector2(-.5,.86),Vector2(.5,.86),Vector2(0,.88),Vector2(-1.3,.2),Vector2(1.3,.2)]))
  "forge": return dry(errands.beside(errands.nearest("forge"),[Vector2(.55,1.2),Vector2(-.55,1.2),Vector2(0,1.22),Vector2(1.38,.2),Vector2(-1.4,.2)]))
  "brick_forge": return dry(errands.beside(errands.nearest("brick_forge"),[Vector2(.6,.96),Vector2(-.6,.96),Vector2(0,1.)]))
 return null

# Nobody stands out in the rain or an ash storm
func dry(at):
 return null if at!=null and g.rescue.foul() and g.rescue.open_sky(at.p) else at
func station_id(): return "workbench"
func others(): return [g.rescue.residents,g.rescue.cook,g.rescue.seven].filter(func(p): return p!=self)
# Who sleeps where decides who has a neighbour
func stir():
 for p in others(): p.revision=-1
func products(): return PRODUCTS
func duty_name(): return "engineer"
func quantity(): return recipe().quantity
func outputs(): return g.inventory.CHESTS
func rescued(): return g.rescue.stage==g.rescue.SAFE

func pace(): return 1.

func at_home(c): return core!=null and is_same(c,core)

func local_beds(c):
 return g.builder.beds.filter(func(it): return it.pos.distance_to(c.pos)<=Core.LOCAL)

# A closed chain of full-width wall segments must surround the bed. Count
# crossings of an eastward ray modulo two along each path from a vertex.
# Two paths with different parity form a loop around the bed. This also
# works for angled cabins, interior partitions and non-rectangular rooms.
static func enclosed(segments,p):
 var edges={}
 var vertices={}
 for wall in segments:
  var axis=Vector3.RIGHT.rotated(Vector3.UP,wall.rot_y)
  var ends=[]
  for end in [wall.pos-axis,wall.pos+axis]:
   var v=Core.flat(end)
   # Adjacent pieces are rounded separately to millimetres in a save.
   var cell=Vector2i((v*20.).round())
   var key=cell
   for adjacent in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
    var test=cell+adjacent
    if vertices.has(test) and vertices[test].distance_to(v)<.04:
     key=test
     break
   if not vertices.has(key):
    vertices[key]=v
    edges[key]=[]
   ends.append(key)
  var a=vertices[ends[0]]
  var b=vertices[ends[1]]
  var cross=0
  if (a.y>p.y)!=(b.y>p.y) and p.x<a.x+(p.y-a.y)*(b.x-a.x)/(b.y-a.y): cross=1
  edges[ends[0]].append([ends[1],cross])
  edges[ends[1]].append([ends[0],cross])
 var parity={}
 for start in edges:
  if parity.has(start): continue
  parity[start]=0
  var stack=[start]
  while not stack.is_empty():
   var current=stack.pop_back()
   for edge in edges[current]:
    var expected=parity[current]^edge[1]
    if parity.has(edge[0]):
     if parity[edge[0]]!=expected: return true
    else:
     parity[edge[0]]=expected
     stack.append(edge[0])
 return false

func room(c,it):
 var b=g.builder
 var roof=false
 var walls=[]
 var p=it.pos
 for rec in b.pieces:
  var dy=rec.pos.y-p.y
  if dy< -1.5 or dy>5.: continue
  var kind=Core.encloses(b,rec)
  if kind=="wall" and dy<1.: walls.append(rec)
  elif dy>1. and (kind=="roof" or rec.id=="floor"):
   var offset=(p-rec.pos).rotated(Vector3.UP,-rec.rot_y)
   if absf(offset.x)<=1.05 and absf(offset.z)<=1.05: roof=true
 var closed=enclosed(walls,Core.flat(p))
 var source=b.nearest_heat(p)
 var distance=source.pos.distance_to(p) if source else INF
 var heat=distance<8.
 var bench=b.nearest_piece(p,station_id(),Core.LOCAL)
 var walk=bench.pos.distance_to(p) if bench else INF
 var score=int(roof)+int(closed)+int(heat)+int(walk<=WALK)
 var reason=""
 var owner=others().filter(func(p): return is_same(p.bed,it))
 if owner: reason=owner[0].person()+" sleeps here."
 elif not roof: reason="Cover the bed with a roof or upper floor."
 elif not closed: reason="Close the walls around the bed."
 elif not heat:
  reason="Move heat to within 8 m of the bed." if source else "Add heat within 8 m of the bed."
 elif not c.active: reason="Bring this Core online."
 return {"bed":it,"roof":roof,"closed":closed,"heat":heat,"distance":distance,"score":score,"walk":walk,"reason":reason}

# Probe in bed space so a wall on one side still leaves the other usable.
# Use actual deck height, including upstairs rooms and a shifted world origin.
func standing_space(it):
 var space=g.get_world_3d().direct_space_state
 var shape=CapsuleShape3D.new()
 shape.radius=.32
 shape.height=2.09
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=shape
 query.collision_mask=3
 var foot=g.builder.BedModel.CENTER.z+g.builder.BedModel.LENGTH*.5+.49
 for offset in [Vector3(.96,0,0),Vector3(-.96,0,0),Vector3(0,0,foot),Vector3(0,0,-1.48),Vector3(.96,0,.65),Vector3(-.96,0,.65),Vector3(.96,0,-.65),Vector3(-.96,0,-.65)]:
  var p=it.pos+offset.rotated(Vector3.UP,it.rot_y)
  var down=PhysicsRayQueryParameters3D.create(g.to_global(p+Vector3.UP*.38),g.to_global(p-Vector3.UP*.45),2)
  var floor_hit=space.intersect_ray(down)
  p.y=g.to_local(floor_hit.position).y if floor_hit else g.world.height(p.x,p.z)
  if absf(p.y-it.pos.y)>.36 or others().any(func(o): return o.bed and p.distance_to(o.home_position())<.76): continue
  var ray=PhysicsRayQueryParameters3D.create(g.to_global(it.pos+Vector3.UP*1.25),g.to_global(p+Vector3.UP*1.25),3)
  if not space.intersect_ray(ray).is_empty(): continue
  query.transform=Transform3D(Basis.IDENTITY,g.to_global(p+Vector3.UP*1.10))
  if space.intersect_shape(query,1).is_empty(): return p
 return null

func home_position(): return g.rescue.home

func place(p):
 refit_on_load=false
 g.rescue.home=p
 g.rescue.issa.position=p
 errands.settle(p,g.rescue.issa.rotation.y)

func assign(c,it):
 var b=g.builder
 Core.refresh(b)
 if not rescued(): return "Rescue "+person()+" first."
 if c not in b.cores or it not in local_beds(c): return "Choose a bed within 25 m."
 var info=room(c,it)
 if info.reason!="": return info.reason
 var p=standing_space(it)
 if p==null: return "Clear standing room beside the bed."
 if not bed: fallback=home_position()
 if not at_home(c): stop_order()
 core=c
 bed=it
 revision=b.housing_revision
 problem=""
 place(p)
 stir()
 return ""

func stop_order():
 on_duty=false
 progress=0.
 target=0
 product=products()[0]

func release():
 if bed and rescued(): place(fallback)
 core=null
 bed=null
 stop_order()
 problem=""
 stir()

func sync():
 var b=g.builder
 Core.refresh(b)
 if not bed or revision==b.housing_revision: return
 revision=b.housing_revision
 if not rescued() or core not in b.cores or bed not in b.beds:
  release()
  return
 problem=room(core,bed).reason

func recipe():
 for r in g.RECIPES:
  if r.id==product: return r
 return null

func needs():
 var r=recipe()
 var cost=r.get("parts",{}).duplicate()
 for i in r.cost.size():
  if r.cost[i]>0: cost[g.inventory.MATERIALS[i]]=r.cost[i]
 return cost

func count_stock(boxes):
 var count=0
 for box in boxes: count+=g.inventory.total(box.stock,product)
 return count

func work_problem():
 if not engineer: return "Assign engineering duty."
 if not g.builder.nearest_piece(bed.pos,station_id(),WALK+.001): return "Place a workbench within 12 m of her bed."
 var need=recipe().get("bench",1)
 if need>1 and g.builder.best_bench(bed.pos,WALK+.001).level<need: return "%ss need a %s within 12 m."%[g.inventory.defs[product].name,g.builder.bench_model.NAMES[need-1]]
 return ""

# Trial changes on private copies. Commit only if the entire batch can fit.
func batch(commit=false):
 sync()
 if not core: return "Assign "+person()+" a room."
 if problem!="": return problem
 var issue=work_problem()
 if issue!="": return issue
 if target==0: return "Choose a stock target."
 var inv=g.inventory
 var boxes=inv.network(core.pos)
 if count_stock(boxes)>=target: return "Stock target met."
 var copies=[]
 for box in boxes: copies.append(box.stock.duplicate(true))
 var need=needs()
 for id in need:
  var left=need[id]
  for slots in copies:
   left=inv.subtract(slots,id,left)
   if left==0: break
  if left>0: return "Store %d more %s."%[left,inv.defs[id].name.to_lower()]
 var extra=quantity()
 for kind in outputs():
  for i in boxes.size():
   if boxes[i].id==kind: extra=inv.insert(copies[i],product,extra)
   if extra==0: break
  if extra==0: break
 if extra>0: return "Make room in linked storage."
 if commit:
  for i in boxes.size():
   if boxes[i].stock==copies[i]: continue
   boxes[i].stock.assign(copies[i])
   inv.refresh_model(boxes[i])
 return ""

func production_sound(sound):
 var bench=g.builder.nearest_piece(bed.pos,station_id(),WALK+.001)
 if bench and sound.audible(g,bench.pos): sound.craft(recipe(),bench.pos+Vector3.UP,false)

func tick(dt):
 if not bed: return
 sync()
 # Resolve the old foot-of-bed pose once, after the rebuilt colliders enter physics.
 if bed and refit_on_load:
  refit_on_load=false
  var clear=standing_space(bed)
  if clear!=null: place(clear)
  else: place(fallback)
 if not on_duty or target==0 or problem!="": return
 progress+=dt*pace()
 if progress>=INTERVAL:
  progress=0.
  var issue=batch(true)
  if issue=="" and g.weather.audio and g.mode=="play":
   production_sound(g.weather.audio.workshop)

func serialize():
 sync()
 if not bed: return {}
 return {"core":[core.pos.x,core.pos.y,core.pos.z],"bed":[bed.pos.x,bed.pos.y,bed.pos.z],
  "fallback":[fallback.x,fallback.y,fallback.z],duty_name():on_duty,
  "product":product,"target":target,"progress":progress}

func locate(pieces,xyz):
 if not g.records.numbers(xyz) or xyz.size()!=3: return null
 var p=Vector3(xyz[0],xyz[1],xyz[2])
 for rec in pieces:
  if rec.pos.distance_to(p)<.005: return rec
 return null

func restore(data):
 errands.reset()
 refit_on_load=false
 core=null
 bed=null
 problem=""
 revision=-1
 stop_order()
 if not rescued() or not data is Dictionary: return
 var c=locate(g.builder.cores,data.get("core"))
 var it=locate(g.builder.beds,data.get("bed"))
 var xyz=data.get("fallback")
 if not c or not it or it not in local_beds(c) or not g.records.numbers(xyz) or xyz.size()!=3: return
 core=c
 bed=it
 fallback=Vector3(xyz[0],xyz[1],xyz[2])
 if others().any(func(o): return is_same(it,o.bed)):
  core=null
  bed=null
  return
 var offset=(home_position()-g.builder.bed_center(bed)).rotated(Vector3.UP,-bed.rot_y)
 var extent=g.builder.BedModel.clearance(bed.id)*.5
 refit_on_load=absf(offset.x)<extent.x+.32 and absf(offset.z)<extent.z+.32 and absf(offset.y)<1.
 on_duty=data.get(duty_name())==true
 if data.get("product") in products(): product=data.product
 if g.records.is_number(data.get("target")): target=clampi(int(data.target),0,LIMIT)
 if g.records.is_number(data.get("progress")): progress=clampf(data.progress,0.,INTERVAL)
 sync()
