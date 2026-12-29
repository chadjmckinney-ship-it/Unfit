extends RefCounted

const RADII=[100,150,200,300]
const TIERS=["Basic","Advanced","Expanded","Metropolitan"]
const COSTS=[[4,2,0,1,0,0],[10,0,0,2,1,0],[16,0,0,3,2,0]]
const BUFFER={"fleetling":50,"grimmaw":100}
const LOCAL=25.
static var fits={}

static func flat(p):
 return Vector2(p.x,p.z)

static func eligible(level,region):
 return level=="Easy" or (level=="Normal" and region==0)

static func refund(rec,base):
 var total=base.duplicate()
 for step in rec.tier:
  for i in total.size(): total[i]+=COSTS[step][i]
 return total

# What a piece does for a room, in any building style: "wall", "roof" or "".
# New styles only need the right subcategory in PIECES. Size comes from the
# fitted collider, so half walls, gables and porch overhangs do not count.
static func encloses(b,rec):
 if fits.has(rec.id): return fits[rec.id]
 var d=b.piece_def(rec.id)
 var kind=""
 if d.id==rec.id and d.cat=="structure" and d.subcategory in ["Walls","Doors","Windows","Roofs"]:
  var box=AABB()
  for col in rec.body.get_children():
   if not col is CollisionShape3D or not col.shape: continue # log walls clear the shape of a hidden end
   var part=col.transform*col.shape.get_debug_mesh().get_aabb()
   box=part if box.size==Vector3.ZERO else box.merge(part)
  if d.subcategory=="Roofs":
   if minf(box.size.x,box.size.z)>=1.8: kind="roof"
  elif box.size.y>=2.2: kind="wall"
 fits[rec.id]=kind
 return kind

# Check the bed, not the player. Use structural pieces only so a cluster
# of stations or low furniture cannot masquerade as walls or roofing.
static func covered(b,p):
 var roof=false
 var walls=0
 for rec in b.pieces:
  var kind=encloses(b,rec)
  # An upper deck is also the ceiling of the room below it.
  if rec.id=="floor": kind="roof"
  if kind=="": continue
  var local=(p-rec.pos).rotated(Vector3.UP,-rec.rot_y)
  if kind=="roof":
   if local.y< -1. and local.y>= -5. and absf(local.x)<=1.05 and absf(local.z)<=1.05: roof=true
  elif local.y> -1. and local.y<1.6 and absf(local.x)<=1.1 and absf(local.z)<=6.5:
   var normal=Vector3.BACK.rotated(Vector3.UP,rec.rot_y)*signf(local.z)
   if absf(normal.z)>=absf(normal.x): walls|=1 if normal.z>0 else 2
   else: walls|=4 if normal.x>0 else 8
 return roof and (walls & (walls-1))!=0

# Recompute only when pieces change. Overlapping cores extend an established
# settlement when placed inside its footprint. Orphaned chains go offline.
static func refresh(b):
 if not b.claims_dirty: return
 b.claims_dirty=false
 var online=[]
 for c in b.cores:
  c.bench=b.nearest_piece(c.pos,"workbench",LOCAL)!=null
  c.bed=false
  c.roof=false
  c.heat=false
  c.link=null
  for bed in b.beds:
   if bed.pos.distance_to(c.pos)>LOCAL: continue
   c.bed=true
   if not covered(b,bed.pos): continue
   c.roof=true
   if b.has_heater_near(bed.pos):
    c.heat=true
    break
  c.active=c.bench and c.heat
  if c.active: online.append(c)
 var i=0
 while i<online.size():
  var parent=online[i]
  i+=1
  for c in b.cores:
   if c.active or flat(c.pos).distance_to(flat(parent.pos))>RADII[parent.tier]: continue
   c.active=true
   c.link=parent
   online.append(c)

static func upgrade(g,c):
 if c not in g.builder.cores or not c.active or c.tier>=COSTS.size(): return false
 var cost=COSTS[c.tier]
 if not g.inventory.spend(cost): return false
 c.tier+=1
 g.builder.claims_dirty=true
 refresh(g.builder)
 return true

# Query for wildlife integration. Pass absolute map coordinates in metres.
# Returns zero outside coverage, otherwise the strongest field's outward normal.
static func avoid(g,p,kind,extra=0.):
 var b=g.builder
 if b.cores.is_empty() or g.difficulty in ["Hard","Hardcore"] or not BUFFER.has(kind): return Vector3.ZERO
 refresh(b)
 var here=flat(p)
 if g.difficulty=="Normal" and g.world.Landscape.distance_left(here)<0.: return Vector3.ZERO
 var best=0.
 var way=Vector3.ZERO
 for c in b.cores:
  if not c.active or not eligible(g.difficulty,c.region): continue
  var diff=here-flat(c.pos)
  var depth=RADII[c.tier]+BUFFER[kind]+extra-diff.length()
  if depth>best:
   best=depth
   way=Vector3(diff.x,0.,diff.y).normalized() if diff.length_squared()>.001 else Vector3.RIGHT
 return way

# The same ground as circles, [x, how far round, z], for finding a way past it
static func fields(g,p,kind):
 var b=g.builder
 if b.cores.is_empty() or g.difficulty in ["Hard","Hardcore"] or not BUFFER.has(kind): return []
 refresh(b)
 if g.difficulty=="Normal" and g.world.Landscape.distance_left(flat(p))<0.: return []
 return b.cores.filter(func(c): return c.active and eligible(g.difficulty,c.region)).map(func(c): return Vector3(c.pos.x,RADII[c.tier]+BUFFER[kind],c.pos.z))

static func model(w,parent):
 w.taper(parent,Vector3.UP*.11,.5,.62,.22,"22364a",0.,8)
 w.taper(parent,Vector3.UP*.43,.34,.44,.46,"537184",0.,8)
 w.taper(parent,Vector3.UP*.7,.47,.36,.12,"e59a62",0.,8)
 w.taper(parent,Vector3.UP*.78,.41,.46,.06,"16293c")
 w.orb(parent,Vector3.UP*1.15,Vector3.ONE*.38,"52ffdd",2.)
 for i in 3:
  var axis=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3.)
  w.rod(parent,axis*.4+Vector3.UP*.74,axis*.56+Vector3.UP*1.34,.052,"8aabb4")
  w.orb(parent,axis*.56+Vector3.UP*1.34,Vector3.ONE*.11,"ffbc71",1.7)
 for i in 16:
  var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/16.)*.355
  var b=a.rotated(Vector3.UP,TAU*.86/16.)
  w.rod(parent,a+Vector3.UP*(1.15+a.z*.56),b+Vector3.UP*(1.15+b.z*.56),.013,"85fff0",2.)
