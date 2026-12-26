extends RefCounted

# Continuous field in unshifted survey metres. Calibrate against the actual
# Capwood on this planet, before streaming any tiles or rolling any rewards.
const GARDEN_SHARE=.30
const GRID=128
var stands=FastNoiseLite.new()
var banks=FastNoiseLite.new()
var threshold=0.

func _init(layout):
 stands.seed=layout.stream(621971)
 stands.frequency=.00184
 stands.fractal_octaves=3
 banks.seed=layout.stream(359981)
 banks.frequency=.0102
 banks.fractal_octaves=2
 var r=RandomNumberGenerator.new()
 r.seed=layout.stream(209913)
 var ranked=PackedFloat32Array()
 for j in GRID:
  for i in GRID:
   var p=(Vector2(i+r.randf(),j+r.randf())/GRID-Vector2(.5,.5))*30000.
   if p.length_squared()<430.*430.: continue
   if layout.terrain:
    var geo=layout.terrain.sample(p)
    if layout.terrain.blend(p,geo).max_axis_index()!=0: continue
    ranked.append(score(p,geo))
   else:
    ranked.append(score(p,Vector4(64.,0.,layout.water(p),0.)))
 ranked.sort()
 if not ranked.is_empty(): threshold=ranked[int((1.-GARDEN_SHARE)*ranked.size())]

func score(p:Vector2,geo:Vector4)->float:
 var shade=stands.get_noise_2d(p.x,p.y)+.24*banks.get_noise_2d(p.x,p.y)
 var wet=.17*(.5-smoothstep(0.,134.,geo.x))-.094*clampf(geo.y,-1.,1.)
 return shade+wet+.24*geo.w+.72*geo.z

func garden(p:Vector2,geo:Vector4)->float:
 return smoothstep(threshold-.093,threshold+.093,score(p,geo))

# A broken fringe of pools and wet rock even in groves far from a river.
func pool(p:Vector2,g:float)->float:
 return smoothstep(.55,.91,g)*smoothstep(.09,.34,banks.get_noise_2d(p.x+493.,p.y-735.))
