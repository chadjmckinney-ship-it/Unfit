extends RefCounted
# Three things for the yard, made from what the Capwood gives you.
#   Heartbed: plant one of five crops and it grows three wild plants' worth, over and over, in any biome.
#   Breathing Post: no spores within twelve metres of it, storms included. It is not a room, so it gives no Clean Air.
#   Feeding Trough: a pet you left at home eats from it once a day, and does more until it is hungry again.
const Model=preload("res://yard_model.gd")
const Food=preload("res://food.gd")
const Forage=preload("res://capwood_forage.gd")
const REACH=2.3
# Crop: how much a bed gives, and the days it takes. Three times what the wild plant gives, in the same time
const CROPS={"capfruit":[6,1],"emberroot":[6,2],"glowcap":[6,2],"spore_powder":[6,3],"mycelium_fiber":[9,3]}
const CLEARS=12.
const CLEARS_UP=8.
const HOLDS=5
# How far from where you left it a pet will walk to eat
const WALKS=9.
const DINES=4.
const BROAD={"ambermaw":1.15,"grimmaw":.7,"shardback":.45,"weatherjack":.25}
const SHEDS=3
# Give up on a trough it can't get to, and think again after this
const TRIES=25.
const SULKS=60.
var g
var beds=[]
var posts=[]
var troughs=[]
var revision=-1
# Each world has its own builder, and each counts from nought
var counted
# What you are looking at, and the crop you would plant
var target=null
var pick="capfruit"
# The post is holding something off you right now
var held=false
var beat=0.
var today=-1

func setup(game): g=game
func reset():
 beds.clear()
 posts.clear()
 troughs.clear()
 revision=-1
 target=null
 held=false
 today=-1
func look():
 var b=g.builder
 if revision==b.housing_revision and is_same(counted,b): return
 counted=b
 revision=b.housing_revision
 beds=b.pieces.filter(func(r): return r.id==Model.BED)
 posts=b.pieces.filter(func(r): return r.id==Model.POST)
 troughs=b.pieces.filter(func(r): return r.id==Model.TROUGH)
 today=-1
func day(): return int(g.elapsed/g.Clock.DAY)
func label(id): return g.inventory.defs[id].name
func flat(v): return Vector3(v.x,0,v.z)
func carried(id): return int(g.food.pantry[id]) if id in g.food.pantry else g.inventory.total(g.inventory.slots,id)
func take(id,n):
 if id in g.food.pantry: g.food.pantry[id]-=n
 else: return g.inventory.pay({id:n},"",0,true)
 return true

func tick(dt):
 look()
 if today!=day():
  today=day()
  for rec in beds: g.builder.yard_model.plant(g.builder,rec,grown(rec))
 beat-=dt
 if beat>0.: return
 beat=.5
 for kind in g.creatures.pets.bonds: board(kind,.5)

# ---- the post ----

func clear(p):
 look()
 return posts.any(func(r): return absf(p.y-r.pos.y)<CLEARS_UP and flat(p-r.pos).length()<CLEARS)
func hud_line(): return "BREATHING POST / No spores here" if held else ""

# ---- what you can do with the other two ----

func aimed():
 look()
 target=null
 var best=.72
 for rec in beds+troughs:
  var to=rec.pos-g.pos
  if absf(to.y)>1.3: continue
  to=flat(to)
  if to.length()>REACH: continue
  var facing=g.aim.dot(to.normalized()) if to.length()>.3 else 1.
  if facing>best:
   best=facing
   target=rec
 return target
func prompt():
 if aimed()==null: return ""
 return bed_prompt(target) if target.id==Model.BED else trough_prompt(target)
func use():
 if target.id==Model.TROUGH: return fill(target)
 if target.crop=="": return sow(target)
 return reap(target)
# The other key
func turn():
 if target.id==Model.TROUGH: return empty(target)
 if target.crop!="": return dig(target)
 var some=seeds()
 if some.size()>1: pick=some[(some.find(pick)+1)%some.size()]
 return true

# ---- the bed ----

func seeds(): return CROPS.keys().filter(func(id): return carried(id)>0)
func ripe(rec): return rec.crop!="" and day()>=rec.due
func grown(rec): return 0. if rec.crop=="" else clampf(1.-float(rec.due-day())/CROPS[rec.crop][1],0.,1.)
func days(n): return "ready tomorrow" if n==1 else "ready in %d days"%n
func bed_prompt(rec):
 if rec.crop=="":
  var some=seeds()
  if some.is_empty(): return "HEARTBED    /    Bring a capfruit, emberroot, Glowcap, spore powder or mycelium fiber"
  if pick not in some: pick=some[0]
  return "E    Plant %s    /    +%d every %s"%[label(pick),CROPS[pick][0],"day" if CROPS[pick][1]==1 else "%d days"%CROPS[pick][1]]+("    /    G    Next crop" if some.size()>1 else "")
 if ripe(rec): return "E    Gather %s    +%d"%[label(rec.crop),CROPS[rec.crop][0]]
 return "%s    /    R%s    /    G    Dig it up"%[label(rec.crop).to_upper(),days(rec.due-day()).substr(1)]
func set_crop(rec,id):
 rec.crop=id
 rec.due=day()+CROPS[id][1] if id!="" else 0
 g.builder.yard_model.plant(g.builder,rec,grown(rec))
func sow(rec):
 if carried(pick)<1 or not take(pick,1): return false
 set_crop(rec,pick)
 g.say("%s planted, %s. It will keep coming back."%[label(pick),days(CROPS[pick][1])],3.5,"SUIT   /   YARD")
 g.save_game()
 return true
func reap(rec):
 if not ripe(rec): return false
 var n=CROPS[rec.crop][0]
 g.inventory.give(rec.crop,n)
 g.say("%s +%d"%[label(rec.crop),n],2.5,"SUIT   /   PACK")
 # What is left in the soil starts again
 set_crop(rec,rec.crop)
 g.save_game()
 return true
func dig(rec):
 if ripe(rec): return false
 g.inventory.give(rec.crop,1)
 g.say(label(rec.crop)+" +1. The bed is empty.",2.5,"SUIT   /   PACK")
 set_crop(rec,"")
 g.save_game()
 return true

# ---- the trough ----

# Feed for the animals you have. With none left it still takes any of it
func wanted():
 var pets=g.creatures.pets
 var out=pets.bonds.keys().filter(func(k): return is_instance_valid(pets.bonds[k].who)).map(func(k): return pets.FOOD[k])
 return out if not out.is_empty() else Model.FEEDS
func trough_prompt(rec):
 var list=[]
 var room=false
 for id in Model.FEEDS:
  if id in wanted() or rec.feed[id]>0: list.append("%s %d of %d"%[label(id),rec.feed[id],HOLDS])
  if id in wanted() and rec.feed[id]<HOLDS and carried(id)>0: room=true
 return ("E    Fill the trough    /    " if room else "FEEDING TROUGH    /    ")+"    ".join(list)+("    /    G    Empty it" if held_in(rec)>0 else "")
func held_in(rec): return rec.feed.values().reduce(func(a,n): return a+n,0)
func fill(rec):
 var put=[]
 for id in wanted():
  var n=mini(HOLDS-rec.feed[id],carried(id))
  if n<1 or not take(id,n): continue
  rec.feed[id]+=n
  put.append("%s %d"%[label(id),n])
 if put.is_empty(): return false
 g.builder.yard_model.fill(rec)
 g.say("In the trough: "+", ".join(put)+".",3.,"SUIT   /   YARD")
 g.save_game()
 return true
func empty(rec):
 if held_in(rec)==0: return false
 give_back(rec)
 g.builder.yard_model.fill(rec)
 g.save_game()
 return true
# Whatever is in a piece comes out with it
func give_back(rec):
 if rec.id==Model.BED and rec.crop!="": g.inventory.give(rec.crop,CROPS[rec.crop][0] if ripe(rec) else 1)
 if rec.id==Model.TROUGH:
  for id in rec.feed:
   if rec.feed[id]>0: g.inventory.give(id,rec.feed[id])
   rec.feed[id]=0

# ---- the ones that eat from it ----

# Fed, and at home. One out with you is not eating from a trough
func well(c): return c.pet and c.stays and g.creatures.pets.bonds[c.kind].fed>g.elapsed
func board(kind,dt):
 var pets=g.creatures.pets
 var b=pets.bonds[kind]
 var c=b.who
 if not is_instance_valid(c) or not c.stays:
  b.dish=null
  return
 if kind=="ambermaw": sheds(c,b)
 if b.fed>g.elapsed or b.sulk>g.elapsed or b.dine>0.: return
 var spot=place(c,pets)
 b.dish=spot[0] if spot else null
 if spot==null:
  b.tries=0.
  return
 var gap=flat(spot[1]-c.position).length()
 if gap<.8 or c.position.distance_to(g.pos)>pets.FAR:
  eat(c,b,spot[0])
  return
 if c.state in ["guard","swipe","stalk","warn","sleep","winded","stagger"]: return
 c.nap=0.
 c.spot=spot[1]
 c.t=maxf(c.t,2.)
 b.tries+=dt
 if b.tries>TRIES:
  b.tries=0.
  b.sulk=g.elapsed+SULKS
  b.dish=null
  c.spot=null
# The nearest trough with its food in, and where it would stand to reach it
func place(c,pets):
 look()
 var h=g.creatures
 var best=null
 var least=99.
 for rec in troughs:
  if rec.feed[pets.FOOD[c.kind]]<1 or absf(rec.pos.y-c.anchor.y)>1.6 or flat(rec.pos-c.anchor).length()>WALKS: continue
  # Either long side, or an end if those are taken
  for k in 4:
   var at=rec.pos+Vector3(0,0,pets.NOSE[c.kind]+(.30 if k%2==0 else .72)).rotated(Vector3.UP,rec.rot_y+k*PI*.5)
   var far=flat(at-c.position).length()
   if far>=least or not h.clear_at(at,h.girth(c)*.7) or h.barred(c.position,at) or taken(c,at,pets): continue
   least=far
   best=[rec,at]
 return best
# Another of yours is standing there, or on its way
func taken(c,at,pets):
 for kind in pets.bonds:
  var o=pets.bonds[kind].who
  if kind==c.kind or not is_instance_valid(o): continue
  var room=BROAD[kind]+BROAD[c.kind]
  if flat(o.position-at).length()<room or (pets.bonds[kind].dish!=null and o.spot!=null and flat(o.spot-at).length()<room): return true
 return false
func eat(c,b,rec):
 var kind=c.kind
 var id=g.creatures.pets.FOOD[kind]
 rec.feed[id]-=1
 g.builder.yard_model.fill(rec)
 b.fed=g.elapsed+g.Clock.DAY
 b.dine=DINES
 b.dish=rec
 b.tries=0.
 c.spot=null
 if kind=="ambermaw": c.wind=minf(100.,c.wind+34.)
 if c.position.distance_to(g.pos)<18.:
  c.set_meta("happy",3.)
  g.say(b.name+{"shardback":" has eaten. Today it digs up twice as much.","grimmaw":" has eaten. Tonight it guards twice as far out.","ambermaw":" has eaten. It will shed resin for you.","weatherjack":" has eaten. It will hear trouble coming from twice as far."}[kind],4.,"SUIT   /   YARD")
 g.save_game()
func sheds(c,b):
 if b.fed<=g.elapsed or b.dine>0. or b.gift==day() or c.position.distance_to(g.pos)>9. or c.state in ["swipe","stalk"]: return
 b.gift=day()
 g.inventory.give("resin",SHEDS)
 g.say("%s shed some of its armor.    Resin +%d"%[b.name,SHEDS],4.,"SUIT   /   PACK")
 g.save_game()

# ---- saving ----

static func pack(rec):
 match rec.id:
  Model.BED: return {"crop":rec.crop,"due":rec.due}
  Model.TROUGH: return {"feed":rec.feed.duplicate()}
 return {}
static func number(v): return (v is int or v is float) and is_finite(v)
static func restore(b,rec,row):
 if rec.id==Model.BED and row.get("crop") is String and CROPS.has(row.crop) and number(row.get("due")):
  rec.crop=row.crop
  rec.due=int(row.due)
 if rec.id==Model.TROUGH and row.get("feed") is Dictionary:
  for id in rec.feed:
   if number(row.feed.get(id)): rec.feed[id]=clampi(int(row.feed[id]),0,HOLDS)
  b.yard_model.fill(rec)
