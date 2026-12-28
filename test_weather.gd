extends RefCounted
const Air=preload("res://basin_air.gd")

# Uses only the --verify landing and restores the previous play state.
static func verify(g):
 assert(g.diagnostic)
 verify_radio(g)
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
 verify_slam(g)
 verify_veil(g)
 verify_roofs(g)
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

static func verify_radio(g):
 var radio=preload("res://wreck_radio.gd").new()
 g.weather.add_child(radio)
 assert(radio.stream.loop and radio.stream.loop_offset==0.)
 assert(absf(radio.stream.get_length()-187.16)<.05)
 assert(radio.reception(0.)==1. and radio.reception(12.)==1.)
 assert(is_equal_approx(radio.reception(26.),.5))
 assert(radio.reception(40.)==0. and radio.reception(800.)==0.)
 radio.tune(8.,0.,.5)
 var near=db_to_linear(radio.volume_db)
 radio.tune(26.,1.,.5)
 assert(is_equal_approx(db_to_linear(radio.volume_db),near*.5))
 radio.tune(10.,2.,.25)
 assert(is_equal_approx(db_to_linear(radio.volume_db),near*.5))
 radio.tune(10.,3.,0.)
 assert(not radio.playing)
 radio.tune(10.,4.,.5)
 radio.tune(40.,5.,.5)
 assert(not radio.playing)
 radio.free()
 print("PASS wreck radio range, music volume, mute and repeat interval")

class TestLimb:
 var heavy=false
 var struck=false
 var playing=true
 func busy(): return playing

static func verify_slam(g):
 var fx=g.weather.veil.slam
 var limb=TestLimb.new()
 var hit=fx.hits[0]
 limb.struck=true
 assert(not hit.contact(limb),"A sweep must not set off the slam")
 limb.heavy=true
 limb.struck=false
 assert(not hit.contact(limb))
 limb.struck=true
 assert(hit.contact(limb) and not hit.contact(limb))
 assert(fx.hits[1].contact(limb),"Other arm can strike independently")
 limb.playing=false
 assert(not hit.contact(limb))
 limb.playing=true
 assert(hit.contact(limb))
 hit.start(g.world,Vector3(7.,99.,-2.),Vector3.ZERO)
 assert(hit.at==g.world.ground(7.,-2.))
 var near=hit.shake(hit.at).length()
 var far=hit.shake(hit.at+Vector3.RIGHT*12.).length()
 assert(near>far and far>0. and hit.shake(hit.at+Vector3.RIGHT*23.)==Vector3.ZERO)
 hit.age=.55
 assert(hit.shake(hit.at)==Vector3.ZERO)
 g.weather.veil.reset()
 for h in fx.hits: assert(not h.latched and h.age>=fx.LIFE)
 print("PASS Mother Cap heavy contact, no sweep or repeat, two arms, slope, distance falloff and cleanup")

# Exercise the same pose data as the streamed body, including the time
# between breaths. These tests also run before the animated den is installed.
static func verify_veil(g):
 var v=g.weather.veil
 var body={"awake":0.,"spent":0.,"heart":1.,"caps":Vector3.ONE,"lungs":-1.}
 v.update(5.,0.,body)
 assert(v.strength==0.)
 body.awake=1.
 body.lungs=1.
 v.update(5.,0.,body)
 assert(v.strength==0.)
 body.lungs=-1.
 v.update(v.COVER_TIME*.5,10.,body)
 assert(is_equal_approx(v.strength,.5))
 body.lungs=0.
 v.update(v.COVER_TIME*.5,v.FULL,body)
 assert(v.strength==1.)
 body.lungs=1.
 body.caps=Vector3(1,0,1)
 v.update(1.,0.,body)
 assert(v.strength==1. and v.inhale==1. and is_equal_approx(v.light,2./3.))
 body.caps=Vector3(1,0,0)
 v.update(1.,(v.FULL+v.EDGE)*.5,body)
 assert(is_equal_approx(v.strength,.5) and is_equal_approx(v.light,1./3.))
 v.update(0.,v.EDGE,body)
 assert(v.strength==0.)
 for end in [{"spent":1.},{"heart":0.},{"caps":Vector3.ZERO},{"awake":0.},null]:
  body.lungs=-1.
  v.update(v.COVER_TIME,0.,body)
  assert(v.strength==1.)
  var done=body.merged(end,true) if end else null
  v.update(v.CLEAR_TIME*.5,0.,done)
  assert(is_equal_approx(v.strength,.5))
  v.update(v.CLEAR_TIME*.5,0.,done)
  assert(v.strength==0. and not v.engaged)
 v.update(v.COVER_TIME,0.,body)
 g.weather.restore(g.weather.released)
 assert(v.strength==0. and v.progress==0. and not v.engaged)
 print("PASS Old Mother Cap first exhale, range, cap loss, retreat, surrender, death, unload and restore")

# Rain lands on every deck and roof, including building styles added later.
static func verify_roofs(g):
 var b=g.builder
 var air=Air.new()
 air.g=g
 var p=g.world.ground(0.,35.)
 air.anchor=Vector2i(floori(p.x),floori(p.z))
 var over=0
 for d in b.PIECES:
  if d.cat!="structure": continue
  var covers=d.subcategory in ["Foundations","Floors","Roofs","Stairs"]
  for turn in [0.,.7,PI]:
   var rec=b.place_piece(d.id,p+Vector3.UP*2.5,turn)
   air.roof_index()
   var at=p+Vector3(0,0,.4).rotated(Vector3.UP,turn)
   var h=air.surface(Vector2(at.x,at.z))-p.y
   if covers: assert(h>1.9 and h<5.2,"Rain falls through "+d.id)
   else: assert(h<1.,"Rain stops on "+d.id)
   var outside=2.4
   if d.id=="foundation":
    var rim=p+Vector3(0,0,1.18).rotated(Vector3.UP,turn)
    assert(is_equal_approx(air.surface(Vector2(rim.x,rim.z)),rec.pos.y))
    outside=1.22
   if d.id in b.stone_steps.WIDTH:
    # Check every tread and the first clear point past the variable toe.
    var tread=b.stone_steps.TREAD
    for i in roundi(rec.run/tread):
     var q=p+Vector3(0,0,(i+.5)*tread).rotated(Vector3.UP,turn)
     var y=rec.pos.y-(i+.5)*rec.step_cover.rise
     assert(is_equal_approx(air.surface(Vector2(q.x,q.z)),maxf(y,g.world.height(q.x,q.z))))
    outside=rec.run+.08
   var out=p+Vector3(0,0,outside).rotated(Vector3.UP,turn)
   assert(is_equal_approx(air.surface(Vector2(out.x,out.z)),g.world.height(out.x,out.z)),"Rain stops beside "+d.id)
   # Removal queues the body until frame end. The exposure test probes
   # this same spot immediately, before those temporary solids are freed.
   rec.body.collision_layer=0
   b.remove_piece(rec)
  if covers: over+=1
 air.free()
 print("PASS rain lands on all ",over," deck and roof pieces")
