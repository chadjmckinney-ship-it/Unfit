extends RefCounted
# A day at home: where Issa, Bodd and Seven go, that they walk there round everything, and that nobody jumps while you look.
const Errands=preload("res://errands.gd")
var g
var home
var been={}
var worst=0
var moved=0.

func settle():
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame

func who(name): return home.people().filter(func(p): return p.person()==name)[0]

func look_at(p):
 var d=p-g.pos
 g.yaw=atan2(-d.x,-d.z)
 g.pitch=atan2(p.y-g.pos.y-1.62,Vector2(d.x,d.z).length())
 g.update_camera()

# One tick for everybody. Watched: nobody may move further than a step takes them.
func step(n,dt=1./30.,watched=true):
 for i in n:
  var was=home.people().map(func(p): return p.body().position)
  g.elapsed+=dt
  g.message_time-=dt
  g.creatures.clear_wild() if i==0 else null
  var t=Time.get_ticks_usec()
  home.tick(dt)
  worst=maxi(worst,Time.get_ticks_usec()-t)
  var all=home.people()
  for k in all.size():
   var p=all[k]
   var body=p.body()
   var far=Vector2(body.position.x-was[k].x,body.position.z-was[k].z).length()
   moved+=far
   if p.errands.there and p.errands.spot: been[p.person()+" "+p.errands.spot.key]=true
   if watched and (p.errands.in_sight(body.position) or p.errands.in_sight(was[k])):
    assert(far<=p.walk_pace*dt*1.02+.052,"%s jumped %.2f m to %s"%[p.person(),far,p.errands.spot])
   if p.errands.walking():
    assert(p.errands.fits(body.position,.12),"%s walked into something at %s on the way to %s"%[p.person(),body.position,p.errands.spot])
    assert(absf(body.position.y-g.creatures.floor_at(body.position))<Errands.STEP)

func at(day,hour):
 g.elapsed=g.Clock.DAY*day+hour
 g.message_time=0.
 home.company.seen=g.elapsed
 home.seven.seen=g.elapsed
 home.company.slot=99999
 home.company.wait=1e9
 home.company.drop()
 home.seven.lines=[]
 home.seven.speaking=0.

func clear_sky():
 var s=g.weather
 g.day=1.
 for key in ["rain","storm","cloud","fog"]: s.set(key,0.)
 s.bloom.storm_front=0.
 g.world.wilds.flats.weather.storm=0.

func ground(q): return g.world.ground(q.x,q.z)

# The flattest yard near the landing site
func level_ground():
 var best=null
 var least=INF
 for x in range(-60,61,10):
  for z in range(-60,61,10):
   var low=INF
   var high=-INF
   var free=true
   for i in range(-3,4):
    for j in range(-1,4):
     var q=g.world.ground(x+i*3.2,z+j*3.2)
     low=minf(low,q.y)
     high=maxf(high,q.y)
     if g.world.build_limit(Vector2(q.x,q.z))!="" or not g.world.clear_at(q,1.3): free=false
   if free and high-low<least:
    least=high-low
    best=g.world.ground(x,z)
 print("  yard at ",best," level to %.2f m"%least)
 return best

func room(b,p,door):
 var out={}
 for x in [-1,1]:
  for z in [-1,1]:
   b.place_piece("roof",p+Vector3(x,2.5,z),0.)
   b.place_piece("wall",p+Vector3(2*x,0,z),PI*.5)
   b.place_piece("doorway" if x==1 and z==door else "wall",p+Vector3(x,0,2*z),0.)
 return out

# Three beds under two roofs, and somewhere to work
func yard():
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 home=g.rescue
 g.creatures.clear_wild()
 var b=g.builder
 b.clear_all()
 var p=level_ground()
 # A yard: two bedrooms side by side, the workbench and forge in front, the kitchen and the kiln past them
 for row in [[Vector3(-3,0,0),"bed"],[Vector3(3,0,0),"outpost_bed"]]:
  room(b,ground(p+row[0]),1)
 var core=b.place_piece("core",ground(p+Vector3(0,0,4.6)),0.)
 var bi=b.place_piece("bed",ground(p+Vector3(-4.2,0,-.6)),0.)
 var bb=b.place_piece("outpost_bed",ground(p+Vector3(1.8,0,-.6)),0.)
 var bs=b.place_piece("bed",ground(p+Vector3(4.2,0,-.6)),0.)
 b.place_piece("heater",ground(p+Vector3(-1.75,0,-1.1)),0.)
 b.place_piece("heater",ground(p+Vector3(3.,0,-1.35)),0.)
 b.place_piece("workbench",ground(p+Vector3(-7.4,0,3.)),PI*.5)
 b.place_piece("forge",ground(p+Vector3(-5.6,0,7.6)),PI)
 b.place_piece("outpost_range",ground(p+Vector3(7.6,0,2.2)),-PI*.5)
 b.place_piece("kiln",ground(p+Vector3(6.4,0,8.4)),PI)
 b.place_piece("chest",ground(p+Vector3(1.4,0,8.2)),PI)
 await settle()
 home.restore({"stage":2,"home":[p.x-5.2,p.y,p.z+.6]})
 home.cook.restore({"stage":4})
 home.seven.restore({"stage":4,"talks":3})
 home.seven.told.merge({"housed":true,"kiln":true,"firing":true})
 for row in [[home.residents,bi],[home.cook,bb],[home.seven,bs]]:
  g.set_player_pos(core.pos+Vector3.BACK*1.5)
  if row[0]!=home.residents: row[0].actor.position=g.pos+Vector3.RIGHT
  var issue=row[0].assign(core,row[1])
  assert(issue=="",row[0].person()+": "+issue)
 for x in home.people(): print("  ",x.person()," sleeps at ",(x.anchor()-p).snapped(Vector3.ONE*.1))
 assert(home.people().size()==3)
 clear_sky()
 home.company.started=true
 return p

func run(game):
 g=game
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 var p=await yard()
 # Straight from bed in the morning, with you watching from the yard
 at(5,60.)
 g.set_player_pos(p+Vector3(0,0,12.5))
 look_at(p+Vector3(0,1,0))
 step(30*40)
 print("  first errands: ",home.people().map(func(x): return x.person()+" "+str(x.errands.spot.get("key"))+" "+str(x.errands.there)))
 assert(moved>4.)
 # The rest of the day, a stretch in each part of it
 for i in 14:
  at(5,150.*i/2.+130.)
  for x in home.people():
   x.errands.clock=g.elapsed
   x.errands.look=0.
  step(30*28)
 var need=["Issa bench","Issa forge","Bodd stove","Seven kiln","Seven sun"]
 print("  been: ",been.keys())
 for key in need: assert(been.has(key),"Never got to: "+key)
 print("PASS Issa at the bench and forge, Bodd at the stove, Seven at the kiln and in the sun, all on foot in plain sight. %.0f m walked, slowest frame %.1f ms"%[moved,worst/1000.])
 # What they say about it
 var talk=home.company
 at(5,300.)
 g.strider.relay=true
 for row in [[home.residents,"bench",func(): talk.issa(),"ISSA_WORK"],[home.cook,"stove",func(): talk.bodd(),"BODD_COOK"]]:
  row[0].errands.spot={"key":row[1],"p":row[0].body().position,"turn":0.,"stamp":0}
  row[0].errands.there=true
  talk.talks=0
  talk.told.other=0
  row[2].call()
  assert(g.message in talk.Say.get_script_constant_map()[row[3]],g.message)
  row[2].call()
  assert(not g.message in talk.Say.get_script_constant_map()[row[3]],g.message)
 assert(talk.fits("working") and talk.fits("cooking"))
 talk.drop()
 g.strider.relay=false
 # Lying down and getting up
 var r=home.seven
 at(6,460.)
 for x in home.people(): x.errands.reset()
 var tries=0
 while not r.errands.at("sun") and tries<8:
  at(6+tries,460.)
  r.errands.reset()
  step(2,1./30.,false)
  tries+=1
 assert(r.errands.at("sun"))
 var spread=r.actor.position
 step(30*6)
 assert(r.rest=="flat" and r.actor.player.current_animation=="Sleep" and is_instance_valid(r.mat),r.rest)
 assert(r.lit(spread,r.along_of(r.actor.rotation.y)) and r.actor.position==spread)
 g.set_player_pos(spread+Vector3(1.3,.02,.9))
 look_at(spread+Vector3.UP*.35)
 step(2)
 g.message_time=0.
 assert(r.actor.awake and home.interaction()=="E    Talk to Seven" and home.interact() and g.message in r.IN_THE_SUN,home.interaction()+" / "+g.message)
 r.speaking=0.
 g.message_time=0.
 # Rain: she is up and off, and nobody stands about in it
 g.weather.rain=.8
 step(30*2)
 assert(r.rest=="up")
 step(30*22)
 assert(r.rest=="" and r.mat==null)
 for x in home.people(): assert(not x.errands.there or not home.open_sky(x.body().position) or x.errands.spot.key=="home",x.person()+" out in the rain at "+str(x.errands.spot))
 clear_sky()
 print("PASS Seven lies down, answers with her eyes open, gets up for rain, and everybody goes in")
 # Night
 at(9,1420.)
 for x in home.people():
  x.errands.clock=g.elapsed
  x.errands.look=0.
 g.set_player_pos(p+Vector3(0,0,12.5))
 look_at(p+Vector3(0,1,0))
 step(30*32)
 for x in home.people(): assert(x.errands.at("home") and x.body().position.distance_to(x.anchor())<.1,x.person()+" is not in bed: "+str(x.errands.spot))
 # A morning later they are where the hour puts them, without a walk nobody saw
 at(10,300.)
 step(2,1./30.,false)
 for x in home.people(): assert(x.errands.there)
 var places=home.people().map(func(x): return x.body().position)
 assert(g.save_game() and g.load_game())
 home=g.rescue
 var b=g.builder
 clear_sky()
 await settle()
 step(2,1./30.,false)
 for k in 3: assert(home.people()[k].body().position.distance_to(places[k])<1.5,home.people()[k].person()+" moved in the save: "+str(home.people()[k].errands.spot))
 assert(home.home.distance_to(home.residents.bed.pos)<1.7)
 print("PASS Everybody by their bed at night, up in the morning, and in the same place after a reload")
 # You in the doorway. They wait or find another way, and never walk into you
 await doorway(p)
 await shut_in(p)
 # Danger brings everybody home
 var c=home.residents
 at(12,300.)
 g.set_player_pos(p+Vector3(0,0,12.5))
 step(2,1./30.,false)
 var beast=g.creatures.spawn("grimmaw",g.world.ground(p.x-9.,p.z+9.))
 beast.state="stalk"
 assert(g.creatures.hunting(beast) and c.errands.wish()==["home"])
 g.creatures.clear_wild()
 assert(c.errands.wish()!=["home"])
 home.restore(null)
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Standing in the way, a walled-in bench, and danger")

func doorway(p):
 var c=home.residents
 at(11,300.)
 clear_sky()
 for x in home.people(): x.errands.reset()
 home.roam=false
 step(2,1./30.,false)
 home.roam=true
 assert(c.errands.at("home"))
 # In her doorway, looking out
 g.set_player_pos(p+Vector3(-2.,.02,2.))
 look_at(p+Vector3(-2.,1.,12.))
 await settle()
 for x in home.people(): x.errands.look=0.
 var closest=9.
 for i in 30*14:
  step(1)
  closest=minf(closest,c.body().position.distance_to(g.pos))
 assert(closest>.55,"She came within %.2f m of you"%closest)
 g.set_player_pos(p+Vector3(0,0,12.5))
 look_at(p+Vector3(0,1,0))
 step(30*20)
 assert(c.errands.spot.key!="home" and c.errands.there,str(c.errands.spot))

# A bench walled off on every side: she cannot walk to it, so she never does while you are watching
func shut_in(p):
 var b=g.builder
 var c=home.residents
 var bench=b.pieces.filter(func(it): return it.id=="workbench")[0]
 for row in [[Vector3(-1,0,2),0.],[Vector3(1,0,2),0.],[Vector3(-1,0,-2),0.],[Vector3(1,0,-2),0.],[Vector3(2,0,1),PI*.5],[Vector3(2,0,-1),PI*.5],[Vector3(-2,0,1),PI*.5],[Vector3(-2,0,-1),PI*.5]]:
  b.place_piece("wall",bench.pos+row[0],row[1])
 await settle()
 home.roam=false
 for x in home.people(): x.errands.reset()
 step(2,1./30.,false)
 home.roam=true
 at(11,320.)
 var seen_there=false
 for i in 8:
  at(11,160.*i/1.5+100.)
  for x in home.people(): x.errands.clock=g.elapsed
  step(30*10)
  if c.errands.at("bench"): seen_there=true
 assert(not seen_there,"She walked through a wall")
