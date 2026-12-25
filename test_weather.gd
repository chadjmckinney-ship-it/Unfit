extends RefCounted

# Uses only the --verify landing and restores the previous play state.
static func verify(g):
 assert(g.diagnostic)
 var s=g.weather
 var clock=g.Clock
 var saved=[g.elapsed,g.last_day_num,g.warmth,g.pos,g.night_seen,s.released,g.gear,g.food.active]
 g.gear={}
 g.food.active=[]
 var first={}
 var cold_rain=0.
 for slot in range(1,2001):
  var t=slot*s.SLOT+88.
  var id=s.front(slot)
  if fmod(t,clock.DAY)<clock.SUNSET:
   first[id]=t
  elif id==5: cold_rain=t
 assert(first.size()==7 and cold_rain>0.)
 g.set_player_pos(g.world.ground(0.,35.))
 s.released=-1.
 s.sample(first[5])
 assert(s.rain==0. and s.label=="Clear")
 s.released=0.
 s.sample(179.)
 assert(s.label=="Clear" and s.rain==0.)
 for id in first:
  g.elapsed=first[id]
  g.last_day_num=int(g.elapsed/clock.DAY)
  g.climate(0.)
  assert(s.label==s.NAMES[id] and s.zone==1.)
  assert(is_equal_approx(s.rain,s.FRONTS[id].y))
  var at=g.elapsed-88.
  s.sample(at-.001)
  var old=s.rain
  s.sample(at+.001)
  assert(absf(old-s.rain)<.001)
 g.elapsed=first[4]
 g.last_day_num=int(g.elapsed/clock.DAY)
 g.warmth=100.
 g.climate(60.)
 assert(not s.dry and is_equal_approx(g.warmth,93.88))
 g.climate(1000.)
 assert(g.warmth==55.)
 g.elapsed=cold_rain
 g.last_day_num=int(g.elapsed/clock.DAY)
 g.warmth=100.
 g.climate(30.)
 var loss=100.-g.warmth
 assert(loss>30.*.202*1.48)
 g.gear={"hide_cloak":true}
 g.warmth=100.
 g.climate(30.)
 assert(is_equal_approx(100.-g.warmth,loss*.6))
 g.set_player_pos(g.world.ground(0.,8.)+Vector3.UP*.3)
 g.climate(5.)
 assert(s.dry and g.warmth==100.)
 g.set_player_pos(g.world.ground(610.,0.))
 g.climate(0.)
 assert(s.zone==0. and s.rain==0. and s.label=="" and s.exposure()==1.)
 g.elapsed=saved[0]
 g.last_day_num=saved[1]
 g.warmth=saved[2]
 g.set_player_pos(saved[3])
 g.night_seen=saved[4]
 s.restore(saved[5])
 g.gear=saved[6]
 g.food.active=saved[7]
 g.day=clock.sunlight(g.elapsed)
 g.world.set_day(g.day)
 g.shelter=g.builder.shelter_state(g.pos)
 s.tick(0.)
 print("PASS 7 forecasts, clear opening, smooth fronts, heat, shelter, insulation and Basin boundary")
