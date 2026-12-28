extends RefCounted
const Inventory=preload("res://inventory.gd")
const RackTimber=preload("res://rack_timber.gd")
const PileStones=preload("res://pile_stones.gd")
const SurfaceCollision=preload("res://surface_collision.gd")
# Only storage interaction, dismantling and spacing queries opt into this layer.
const RACK_TARGET=1<<5
const SIZES={"chest":Vector3(1.16,.78,.78),"large_chest":Vector3(1.65,.98,.88),
 "cupboard":Vector3(1.12,1.85,.64),"log_rack":Vector3(1.85,1.08,.95),"stone_pile":Vector3(1.56,.76,1.25),
 "outpost_cabinet":Vector3(1.4,2.02,.76),"outpost_rack":Vector3(1.94,1.49,1.12),"outpost_bin":Vector3(1.84,1.09,1.32),
 "fired_stack":Vector3(2.02,1.14,1.12)}
const STEEL="374a52"
const EDGE="81979c"
const WOOD="8c5540"

static func cupboard(w,node):
 var size=SIZES.cupboard
 var x=size.x*.5
 var z=size.z*.5
 var h=size.y
 for side in [-1,1]:
  w.box(node,Vector3(0,.08,side*(z-.11)),Vector3(size.x,.15,.15),STEEL)
 for i in 6:
  w.box(node,Vector3(0,.17,(i-2.5)*size.z/6.),Vector3(size.x,.08,size.z/6.-.008),WOOD)
 for side in [-1,1]:
  for end in [-1,1]:
   var p=Vector3(side*(x-.066),h*.5,end*(z-.062))
   w.box(node,p,Vector3(.117,h,.113),STEEL)
   w.box(node,p+Vector3.UP*(h*.5-.081),Vector3(.123,.12,.124),EDGE)
   w.orb(node,p+Vector3(0,h*.5-.079,end*.067),Vector3.ONE*.038,"d6ccab")
 w.box(node,Vector3(0,h*.5+.04,0),Vector3(size.x-.05,h-.13,size.z-.05),"372c2a")
 for i in 8:
  var px=(i-3.5)*(size.x-.15)/8.
  for end in [-1,1]:
   w.box(node,Vector3(px,h*.5+.05,z*end),Vector3((size.x-.15)/8.-.008,h-.22,.052),["9c6848","804932","a36e50"][i%3])
 for side in [-1,1]:
  for n in 3:
   w.box(node,Vector3(x*side,.19+(n+.5)*(h-.27)/3.,0),Vector3(.04,(h-.27)/3.-.012,size.z-.15),WOOD)
  var center=Vector3(side*x,h*.59,0)
  w.box(node,center,Vector3(.11,.12,.32),STEEL)
  w.box(node,center+Vector3(side*.062,0,0),Vector3(.035,.057,.22),EDGE)
 w.box(node,Vector3(0,h-.045,0),Vector3(size.x+.03,.09,size.z+.04),WOOD)
 for end in [-1,1]:
  for side in [-1,1]:
   var p=Vector3(side*x*.6,h*.5+.04,end*(z+.035))
   w.box(node,p,Vector3(.068,h-.1,.034),STEEL)
   w.box(node,Vector3(side*x*.6,h,0),Vector3(.069,.021,size.z+.10),EDGE)
  w.box(node,Vector3(0,h*.72,end*(z+.05)),Vector3(size.x,.057,.033),STEEL)
  w.box(node,Vector3(0,h*.72,end*(z+.07)),Vector3(.23,.19,.044),STEEL)
  w.box(node,Vector3(0,h*.72,end*(z+.099)),Vector3(.135,.036,.016),"73ffe4",.65)
  w.box(node,Vector3(0,.92,end*(z+.03)),Vector3(.04,1.51,.028),STEEL)
  for side in [-1,1]: w.box(node,Vector3(.09*side,.88,end*(z+.08)),Vector3(.044,.29,.06),EDGE)

static func contents(w,parent,id,count,special=0):
 if id in ["log_rack","outpost_rack"]:
  if not w.rack_timber: w.rack_timber=RackTimber.new()
  w.rack_timber.fill(parent,id,count,special)
  return
 if id=="stone_pile":
  if not w.pile_stones: w.pile_stones=PileStones.new(w)
  w.pile_stones.fill(w.flora,parent,count,special)
  return
 for i in count:
  var row=i/4
  var col=i%4
  # Two broad layers and a smaller crown, rising above the front slats.
  var p=Vector3((col-1.5)*.371,.337+(i/12)*.268,(row%3-1)*.357)
  if i>=24: p=Vector3((i%3-1)*.39,.878,(-.18 if i<27 else .18))
  p+=Vector3(.025*cos(i*2.),.021*sin(i*1.7),.028*sin(i))
  var rock=w.part(parent,w.flora.stone(i%7),p,Vector3(.222,.211,.214),"647180")
  rock.material_override=w.wilds.cap.basalt.material if i>=count-special else w.flora.rock_mat
  rock.rotation.y=i*1.7

static func add_target(rec):
 if rec.id not in Inventory.BULK: return
 var target=StaticBody3D.new()
 target.collision_layer=RACK_TARGET
 target.collision_mask=0
 target.set_meta("piece",rec)
 var box=BoxShape3D.new()
 box.size=SIZES[rec.id]
 SurfaceCollision.attach(target,box)
 target.position.y=box.size.y*.5
 rec.node.add_child(target)

static func update_fill(w,rec):
 if rec.id=="fired_stack":
  # The brick stack shows a load for each of its three materials while it holds any of it
  for pair in [["LoadBrick","brick"],["LoadTile","roof_tile"],["LoadClay","clay"]]:
   var held=Inventory.total(rec.stock,pair[1])>0
   var load=rec.node.get_node_or_null(pair[0])
   if load: load.visible=held
   var col=rec.body.get_node_or_null(pair[0])
   if col: col.disabled=not held
  return
 if rec.id not in Inventory.BULK: return
 var amount=0
 for s in rec.stock:
  if s: amount+=s[1]
 # Keep draw and collision cost bounded even with thousands of units.
 var full=0
 match rec.id:
  "stone_pile": full=PileStones.LAYOUT.size()
  "log_rack": full=RackTimber.FRONTIER.size()
  "outpost_rack": full=RackTimber.OUTPOST.size()
  "outpost_bin": full=30
 # Older saves may hold more material than the current model can show.
 var count=mini(full,ceili(float(amount)*full/Inventory.bulk_capacity(rec.id)))
 var amount_special=Inventory.total(rec.stock,Inventory.SPECIAL[Inventory.BULK[rec.id]])
 var special=ceili(float(amount_special)*count/amount) if amount else 0
 if amount_special<amount and count>1: special=mini(special,count-1)
 if rec.get("shown_count",0)==count and rec.get("shown_special",0)==special: return
 rec.shown_special=special
 rec.shown_count=count
 var old=rec.node.get_node_or_null("Contents")
 if old: old.free()
 if not count: return
 var parent=w.group(rec.node,Vector3.ZERO)
 parent.name="Contents"
 contents(w,parent,rec.id,count,special)
 # Each visible stack is solid only for as long as it exists.
 var body=StaticBody3D.new()
 body.collision_layer=2
 body.collision_mask=0
 body.set_meta("piece",rec)
 SurfaceCollision.attach(body,SurfaceCollision.from_model(parent))
 parent.add_child(body)

static func aimed(g):
 var origin=g.cam.global_position
 var query=PhysicsRayQueryParameters3D.create(origin,origin-g.cam.global_basis.z*4.3,3|RACK_TARGET)
 var hit=g.get_world_3d().direct_space_state.intersect_ray(query)
 if not hit.is_empty() and hit.collider.has_meta("piece"):
  var rec=hit.collider.get_meta("piece")
  if rec.has("stock"): return rec
 for box in g.inventory.drops:
  if box.pos.distance_to(g.pos)<2.6 and Inventory.used(box.stock)>0: return box
 return null
