extends RefCounted
# One pair per outer biome. Neither the chart nor the ordinary site survey
# sees these cells. A footprint reserves the ground before scattering.
const SURVIVORS=["Issa","Bodd","Seven","Oona","Echo Four"]
const KEEPERS=["Strider","Old Mother Cap","Stormback","The Undertow","The Warden"]
const BAND=["","Amber","Indigo","Coral","Frost"]
const BEARINGS=["east","southeast","south","southwest","west","northwest","north","northeast"]
const SIGNS=["","three pale caps with glowing gills","a fan of amber crystal blades","a broken arch of coral","a black spire with a split crown"]
const VOICE=["","The filters held. Barely.","I thought I was the only one left.","You’re breathing that air? Remarkable.","I’m keeping this channel open."]
var bodd_away=false
var cells={}
var pods={}
var dens={}

static func bearing(delta):
 return BEARINGS[posmod(roundi(delta.angle()/(PI*.25)),8)]

static func suitable(wild,p,region):
 if wild.index_at(p)!=region: return false
 var terrain=wild.layout.terrain
 var height=terrain.sample(p).x if terrain else 0.
 for offset in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
  var q=p+offset*26.
  if terrain:
   var geo=terrain.sample(q)
   if geo.z>.12 or geo.x< -8. or absf(geo.x-height)>12.: return false
   if terrain.blend(q,geo).max_axis_index()+1!=region: return false
  elif wild.layout.water(q)>.1 or wild.index_at(q)!=region: return false
 return true

static func local_stretch(wild,a,b,region):
 for i in range(1,16):
  if wild.index_at(a.lerp(b,i/16.))!=region: return false
 return true

func place(wild,region,p,keeper):
 var id=wild.cell(p)
 var record={"p":p,"region":region,"keeper":keeper,"kind":-1}
 cells[id]=record
 if keeper: dens[region]=record
 else: pods[region]=record

# Sector center is deliberately offset from the den. Search, don't follow a dot.
func area(region):
 var p=dens[region].p
 var radius=clampf(p.distance_to(pods[region].p)*.22,140.,580.)
 var rng=RandomNumberGenerator.new()
 rng.seed=hash(p)
 var center=p+Vector2.from_angle(rng.randf()*TAU)*radius*rng.randf_range(.32,.76)
 return {"center":center.clampf(-14900.,14900.),"radius":radius}

func serialize():
 var rows=[]
 for region in pods:
  if not dens.has(region): continue
  var a=pods[region].p
  var b=dens[region].p
  rows.append([region,a.x,a.y,b.x,b.y])
 return rows

func generate(wild,rows=[],pieces=[],harvest=null):
 cells.clear()
 pods.clear()
 dens.clear()
 # Keep established coordinates across saves, including any rerolls made
 # while importing an older world containing remote homesteads.
 if rows is Array:
  for row in rows:
   if not row is Array or row.size()!=5 or not row.all(func(v):return (v is float or v is int) and is_finite(v)): continue
   var region=int(row[0])
   if region<1 or region>4 or pods.has(region): continue
   var a=Vector2(row[1],row[2])
   var b=Vector2(row[3],row[4])
   if a.distance_to(b)<320.: continue
   if not valid_saved(wild,a,region) or not valid_saved(wild,b,region): continue
   place(wild,region,a,false)
   place(wild,region,b,true)
 if pods.size()==4: return
 var occupied={}
 for piece in pieces:
  occupied[wild.cell(Vector2(piece.p[0],piece.p[2]))]=true
 if harvest is Dictionary and harvest.get("picked") is Array:
  for key in harvest.picked:
   if key is String: occupied[wild.decode(key.get_slice("/",0))]=true
 var options=[[],[],[],[],[]]
 var rng=RandomNumberGenerator.new()
 rng.seed=wild.layout.stream(913460)
 # Sample the entire planet, not just tiles on the player's current route.
 # The second and third passes fill rare coast or ridge habitats if needed.
 var seen={}
 for pass_id in 3:
  for n in [2300,6400,29929][pass_id]:
   var id=Vector2i(rng.randi_range(-86,86),rng.randi_range(-86,86)) if pass_id<2 else Vector2i(n%173-86,n/173-86)
   if seen.has(id) or cells.has(id): continue
   seen[id]=true
   if maxi(absi(id.x),absi(id.y))<6 or wild.footprint(id): continue
   var p=Vector2(id)*wild.TILE+Vector2(rng.randf_range(-26.,26.),rng.randf_range(-26.,26.))
   if occupied.has(id): continue
   var biome=wild.index_at(p)
   if biome==0 or pods.has(biome) or options[biome].size()>=220: continue
   if pass_id>0 and options[biome].size()>=12: continue
   if suitable(wild,p,biome): options[biome].append(p)
  var complete=true
  for region in range(1,5):
   if not pods.has(region) and options[region].size()<12: complete=false
  if complete: break
 for region in range(1,5):
  if pods.has(region): continue
  var choices=options[region]
  if choices.size()<2:
   push_warning("No dry encounter pair for "+wild.NAMES[region]+" on "+wild.layout.key)
   continue
  var survivor_rng=RandomNumberGenerator.new()
  survivor_rng.seed=wild.layout.stream(914500+region)
  # Favor an achievable first expedition, without forcing a compass direction.
  var near=[]
  for q in choices:
   if q.length()<[0.,4600.,8600.,11000.,14200.][region]: near.append(q)
  var pool=near if near else choices
  var a=pool[survivor_rng.randi_range(0,pool.size()-1)]
  var keeper_rng=RandomNumberGenerator.new()
  keeper_rng.seed=wild.layout.stream(915500+region)
  var local=[]
  var separated=[]
  var other=[]
  for q in choices:
   var d=a.distance_to(q)
   if d<320.: continue
   other.append(q)
   if d<=2200. and local_stretch(wild,a,q,region): local.append(q)
   elif d>2200. and d<12000. and not local_stretch(wild,a,q,region): separated.append(q)
  # A lucky roll keeps both in one stretch. A second patch is optional.
  var preferred=local if keeper_rng.randf()<.33 else separated
  if not preferred: preferred=other
  if not preferred:
   push_warning("No distinct Keeper ground for "+wild.NAMES[region])
   continue
  var b=preferred[keeper_rng.randi_range(0,preferred.size()-1)]
  place(wild,region,a,false)
  place(wild,region,b,true)

func valid_saved(wild,p,region):
 if maxf(absf(p.x),absf(p.y))>wild.LIMIT-90.: return false
 var id=wild.cell(p)
 var off=(p-Vector2(id)*wild.TILE).abs()
 if maxf(off.x,off.y)>30. or maxi(absi(id.x),absi(id.y))<6: return false
 return not cells.has(id) and not wild.footprint(id) and suitable(wild,p,region)
