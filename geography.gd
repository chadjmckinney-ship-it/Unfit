extends RefCounted
# Generators 2 and 3. All samples are in stable world metres, independent of chunk
# order. Drainage coordinates run from the interior towards the tidal shelf.
var relief=FastNoiseLite.new()
var climate=FastNoiseLite.new()
var folds=FastNoiseLite.new()
var grain=FastNoiseLite.new()
var axis:Vector2
var wind:float
var phase:float
var coast:float
var divide:float
var rain:float
var rivers:Array[Vector4]=[]
const SEA=-12.
# Metres from the actual crash transmitter, in Wilds.NAMES order.
const MIN_DISTANCE=[0.,0.,3000.,6000.,10000.]
var progression:bool
var wreck:Vector2
var frontier=FastNoiseLite.new()
const MAP_COLORS=[Color("a34e69"),Color("e7ae69"),Color("388b91"),Color("a8b4d6")]

func _init(value:int,revision:int,origin:Vector2):
 progression=revision>=3
 wreck=origin
 frontier.seed=value
 frontier.frequency=.00041
 frontier.fractal_octaves=3
 var rng=RandomNumberGenerator.new()
 rng.seed=value
 axis=Vector2.from_angle(rng.randf()*TAU)
 phase=rng.randf()*TAU
 wind=1. if rng.randf()>.5 else -1.
 coast=rng.randf_range(6200.,9400.)
 divide=rng.randf_range(-6700.,-3800.)
 rain=rng.randf_range(-.08,.08)
 for field in [relief,climate,folds,grain]:
  field.seed=rng.randi() & 0x7fffffff
  field.fractal_octaves=4
 relief.frequency=.000108
 climate.frequency=.000092
 folds.frequency=.00029
 grain.frequency=.00144
 # Distinct catchments. The second and third straddle the landing plateau.
 for offset in [-11500.,-3650.,4250.,11600.]:
  rivers.append(Vector4(offset+rng.randf_range(-880.,880.),rng.randf()*TAU,
   rng.randf_range(-2050.,4300.),rng.randf_range(440.,1220.)))

# x elevation, y aridity, z water coverage, w tidal or flooded lowland.
func sample(p:Vector2,footprint=0.)->Vector4:
 var u=p.dot(axis)
 var v=p.cross(axis)
 var broad=relief.get_noise_2d(p.x,p.y)
 var weather=climate.get_noise_2d(p.x,p.y)
 var rock=folds.get_noise_2d(p.x,p.y)
 var fine=grain.get_noise_2d(p.x,p.y)
 var arc=sin(v*.00042+phase)*2100.+sin(v*.00093-phase)*720.
 var shore=u-coast+5300.*broad+2100.*rock+240.*fine+arc
 var spine=u-divide+arc+3400.*weather+1060.*rock
 var ridge=1.-smoothstep(400.,5700.,absf(spine))
 if progression:
  # Keep the foothills near home, but move the main divide into the
  # backcountry. The off-centre spine never encircles the landing.
  var outer=u+11900.+arc+2400.*weather+950.*rock
  ridge=maxf(.46*ridge,1.-smoothstep(450.,4550.,absf(outer)))
 var dry=wind*v*.000051+.67*weather+.24*rock+.33*broad+rain
 var table=smoothstep(.03,.57,dry)
 var foothills=1.-smoothstep(-2900.,3300.,u)
 var h=48.+foothills*46.+broad*178.+rock*44.+fine*9.
 # Rain-shadow flats have little relief. A broken ridge and spurs rise
 # through them instead of switching height at a biome boundary.
 h=lerpf(h,32.+broad*52.+rock*14.+fine*4.,table*.86)
 h+=ridge*(184.+104.*weather+85.*rock+fine*31.)+maxf(0.,broad-.27)*270.
 h=lerpf(h,-17.+rock*3.+fine*1.6,smoothstep(-2700.,1000.,shore))
 var water=0.
 var mapped=0.
 var flood=0.
 for r in rivers:
  # Once the ground reaches the sea, let the channel merge into open
  # water. Raising its banks offshore would draw stripes across the bay.
  if h<=SEA or absf(v-r.x)>5400.: continue
  var course=river_center(u,r)
  var cross=v-course+rock*265.+fine*36.
  var dist=absf(cross)
  var downstream=smoothstep(-7200.,6600.,u)
  var width=31.+downstream*52.+rock*15.
  var basin=Vector2((u-r.z)*.74,cross).length()-r.w*(.87+.38*rock+.12*fine)
  var head=(-11900. if progression else divide)-600.+sin(r.y)*1500.
  var spring=smoothstep(head,head+980.,u)
  # A tributary joins upstream of the outlet. Its bed rises away from
  # the junction. The lake has one spill elevation across its footprint.
  var up=smoothstep(0.,3050.,r.z-u)
  var tributary=absf(cross-signf(r.x)*up*(1650.+rock*320.))
  var branch=tributary-width*.62+smoothstep(.88,1.,up)*420.
  var bank=minf(dist-width,minf(branch,basin))
  var valley=(1.-smoothstep(0.,1150.+rock*390.,bank))*spring
  if valley<=0.: continue
  var surface=river_level(u,r)
  surface+=up*14.*smoothstep(60.,570.,basin)*smoothstep(width,780.,dist)
  var channel=(1.-smoothstep(-10.,13.,bank))*spring
  if footprint>0.: mapped=maxf(mapped,(1.-smoothstep(.1*footprint,.73*footprint+5.,bank))*spring)
  var floor_h=surface+maxf(0.,bank)*.055+fine*minf(4.,maxf(bank,0.)*.08)
  # Raise low banks as well as carving high ones. Taper the outer
  # catchment margin so relief never jumps at the edge of a valley.
  var coast_blend=smoothstep(SEA,SEA+10.,h)
  valley*=coast_blend*(1.-smoothstep(4250.,5400.,absf(v-r.x)))
  h=lerpf(h,floor_h,valley)
  h=lerpf(h,surface,(1.-smoothstep(0.,68.,bank))*channel*coast_blend)
  water=maxf(water,channel)
  dry-=valley*.37
  flood=maxf(flood,(1.-smoothstep(0.,640.,basin))*spring)
 var inland=smoothstep(900.,2020.,p.length())
 h=lerpf(12.+broad*12.+fine*3.,h,inland)
 dry=lerpf(-.45,dry,inland)
 water=maxf(maxf(water,mapped)*inland,1.-smoothstep(SEA,SEA+3.,h))
 flood=maxf(flood*inland,1.-smoothstep(-6.,19.,h))
 return Vector4(maxf(SEA,h),dry,water,flood)

func river_center(u:float,r:Vector4)->float:
 var wave=1160.*sin(u*.00058+r.y)+430.*sin(u*.00139-r.y)+120.*sin(u*.0031+phase+r.y)
 # Deflect the inner watersheds around the crash plateau.
 var course=absf(r.x)+signf(r.x)*wave
 course+=maxf(0.,3150.-course)*(1.-smoothstep(0.,3000.,absf(u)))
 return course*signf(r.x)

func river_level(u:float,r:Vector4)->float:
 # The entire lake occupies a level shelf. Main channels never rise in
 # the downstream direction, even where a bay folds back into the land.
 var distance=u-r.z
 var reach=r.w*1.8
 var lake=clampf((coast-r.z-reach)*.006+SEA,2.,35.)
 var outlet=maxf(coast,r.z+reach+1750.)
 var fall=clampf((distance-reach)/(outlet-r.z-reach),0.,1.)
 return lerpf(lake,SEA,fall)+maxf(0.,-distance-reach)*.009

func blend(p:Vector2,s:Vector4)->Vector4:
 var peaks=smoothstep(108.,164.,s.x)
 var flood=s.w
 var desert=smoothstep(.03,.29,s.y)*(1.-smoothstep(66.,121.,s.x))
 if progression:
  var d=p.distance_to(wreck)
  # Delay the transition by a varying, non-negative amount. No biome
  # weight is allowed inside its minimum, even at a perfect habitat.
  var delay=clampf(.45+frontier.get_noise_2d(p.x,p.y),0.,1.)*1000.
  var reach=d-delay
  desert*=smoothstep(MIN_DISTANCE[2],MIN_DISTANCE[2]+720.,reach)
  flood*=smoothstep(MIN_DISTANCE[3],MIN_DISTANCE[3]+960.,reach)
  peaks*=smoothstep(MIN_DISTANCE[4],MIN_DISTANCE[4]+1120.,reach)
 var shelf=flood*(1.-peaks)
 var land=1.-peaks-shelf
 return Vector4(land*(1.-desert),land*desert,shelf,peaks)

static func dominant(weights:Vector4)->int:
 return weights.max_axis_index()+1

func cover(weights:Vector4,roll:float)->int:
 if roll<weights.x: return 1
 if roll<weights.x+weights.y: return 2
 if roll<weights.x+weights.y+weights.z: return 3
 # randf includes 1.0. Never select a zero-weight biome on a rounding tie.
 if progression and weights.w==0.: return dominant(weights)
 return 4

static func tint(weights:Vector4,palette:Array)->Color:
 return palette[0]*weights.x+palette[1]*weights.y+palette[2]*weights.z+palette[3]*weights.w

func chart_color(p:Vector2,s:Vector4,light:float,explored:bool)->Color:
 var weights=blend(p,s)
 var color=tint(weights,MAP_COLORS)
 color=color.lerp(Color("edeaf6"),smoothstep(178.,310.,s.x)*.84*(weights.w if progression else 1.))
 color=color.lerp(Color("52c9ce") if s.x> -11. else Color("14618a"),s.z)
 color*=clampf(.94+light,.5,1.35)
 if not explored: color=Color("041527").lerp(color,.68)
 return color
