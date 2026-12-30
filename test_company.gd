extends RefCounted
# What Issa, Bodd and Seven say at home: when it starts, one talk an evening, jokes that know who is there, saves.
const Homes=preload("res://test_residency.gd")
const Company=preload("res://company.gd")
const Say=preload("res://company_lines.gd")
var g
var c
var heard=[]

func step(n,dt=1./20.):
 for i in n:
  g.elapsed+=dt
  g.message_time-=dt
  g.rescue.tick(dt)
  if c.overheard and (heard.is_empty() or heard[-1]!=[c.speaker,c.current]): heard.append([c.speaker,c.current])

func settle():
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame

func see(p,height=1.36):
 var d=p-g.pos
 g.yaw=atan2(-d.x,-d.z)
 g.pitch=atan2(height-1.62,Vector2(d.x,d.z).length())
 g.update_camera()
 g.aim=Vector3(d.x,0,d.z).normalized()

func reload():
 assert(g.save_game() and g.load_game())
 c=g.rescue.company
 g.rescue.roam=false
 g.creatures.clear_wild()

# Move the clock on without the people noticing you were gone
func at(days,hour):
 c.drop()
 g.elapsed=g.Clock.DAY*days+hour
 c.seen=g.elapsed
 g.rescue.seven.seen=g.elapsed
 g.message_time=0.
 c.wait=0.
 c.look=0.
 g.creatures.clear_wild()

# Beside somebody, on the open side of the bed
func beside(who,far=1.4):
 var it=c.body(who)
 for i in 16:
  var way=Vector3.BACK.rotated(Vector3.UP,TAU*i/16.)
  if g.creatures.ray(it.position+Vector3.UP*1.2,it.position+way*(far+.3)+Vector3.UP*1.2).is_empty():
   g.set_player_pos(it.position+way*far+Vector3.UP*.02)
   see(it.position,.95 if who=="BODD" else 1.36)
   return
 assert(false,"No room beside "+who)

func quiet():
 c.drop()
 g.message_time=0.

func overhear():
 heard=[]
 step(14)
 for i in 60:
  if c.speaker=="": break
  step(20)
 assert(c.speaker=="")
 return heard

func run(game):
 g=game
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 # They stay by their beds here. test_errands.gd has them walking about.
 g.rescue.roam=false
 var b=g.builder
 b.clear_all()
 g.creatures.clear_wild()
 g.gear={}
 g.inventory.publish()
 g.combat.health=g.combat.max_health()
 var p=g.world.ground(16.,12.)
 g.rescue.restore({"stage":2,"home":[6.,p.y,12.]})
 c=g.rescue.company
 var cook=g.rescue.cook
 var r=g.rescue.seven
 lines_fit()
 var a=Homes.cabin(b,p,"Hearthside")
 var core=a[0]
 Homes.cabin(b,g.world.ground(215.,20.),"East Ridge")
 var workshop=Homes.cabin(b,g.world.ground(6.,12.),"Workshop")
 var annex=Homes.cabin(b,g.world.ground(21.5,13.),"Annex")
 var far=Homes.cabin(b,g.world.ground(33.,21.),"Bodd’s")
 g.set_player_pos(core.pos+Vector3.BACK*1.7)
 await settle()
 assert(g.rescue.residents.assign(core,workshop[1])=="")
 # Before Bodd she says what she always has, whatever the hour
 at(5,1200.)
 beside("ISSA")
 await settle()
 g.strider.relay=false
 assert(g.rescue.interaction()=="E    Talk to Issa" and g.rescue.interact() and "long-range relay" in g.message)
 g.strider.relay=true
 assert(g.rescue.interact() and "filing a correction" in g.message)
 g.message_time=0.
 step(60)
 assert(not c.started and c.serialize().is_empty() and heard.is_empty())
 cook.restore({"stage":4})
 step(60)
 assert(not c.started)
 print("PASS Issa keeps to her old lines until Bodd has a bed, also while he is only following you")
 # Bodd moves in next door
 g.set_player_pos(core.pos+Vector3.BACK*1.7)
 step(2)
 await settle()
 assert(cook.assign(core,a[1])=="")
 at(5,300.)
 g.set_player_pos(c.body("ISSA").position.lerp(c.body("BODD").position,.45)+Vector3.UP*.02)
 step(14)
 assert(c.started and c.overheard and c.speaker=="ISSA" and "You must be Bodd" in g.message and g.channel.begins_with("ISSA"),g.message)
 assert(g.rescue.interaction()!="E    Go on")
 # They look at each other, not at you
 step(50)
 assert(g.rescue.issa.attend!=null and g.rescue.issa.attend.distance_to(c.body("BODD").position)<1.2)
 var facing=c.body("BODD").rotation.y
 var to=c.body("ISSA").position-c.body("BODD").position
 assert(absf(angle_difference(facing,atan2(to.x,to.z)))<.2)
 for i in 40:
  if c.speaker=="": break
  step(20)
 assert(heard.map(func(it): return it[0])==["ISSA","BODD","ISSA","BODD"],str(heard))
 assert(c.told.has("hello") and g.rescue.issa.attend==null)
 step(300)
 assert(absf(angle_difference(c.body("BODD").rotation.y,cook.bed.rot_y))<.02)
 # Nothing more until evening, and never over somebody else, a screen or a fight
 c.wait=0.
 assert(overhear().is_empty())
 at(5,1050.)
 g.say("Something else.",30.)
 assert(overhear().is_empty())
 at(5,1060.)
 g.mode="pack"
 assert(overhear().is_empty())
 g.mode="play"
 at(5,1070.)
 g.building=true
 assert(overhear().is_empty())
 g.building=false
 at(5,1080.)
 assert(overhear().size()==3 and c.told.has("resin"))
 print("PASS Issa meets Bodd, they face each other and turn back, one joke by day and one in the evening, nobody talks over anything")
 # An evening with Issa
 beside("ISSA")
 await settle()
 quiet()
 assert(c.talk_ready() and g.rescue.interaction()=="E    Spend some time with Issa" and g.rescue.interact())
 assert(g.message==Say.TALKS[0][0] and g.rescue.interaction()=="E    Go on")
 # Walking off leaves it for another time
 g.set_player_pos(g.pos+Vector3(0,0,-9))
 step(2)
 assert(c.lines.is_empty() and c.talks==0 and c.talk_ready())
 for n in 3:
  at(6+n,300.)
  beside("ISSA")
  quiet()
  assert(not c.talk_ready() and g.rescue.interaction()=="E    Talk to Issa")
  at(6+n,1010.)
  quiet()
  assert(g.rescue.interact())
  var said=[g.message]
  while c.lines:
   assert(g.rescue.interaction()=="E    Go on" and g.rescue.interact())
   said.append(g.message)
  assert(said==Say.TALKS[n] and c.talks==n+1 and not c.talk_ready())
  reload()
  cook=g.rescue.cook
  r=g.rescue.seven
  b=g.builder
  assert(c.started and c.talks==n+1 and c.talk_day==6+n and c.told.has("hello"))
 beside("ISSA")
 quiet()
 assert(g.rescue.interact() and g.message==Say.OTHER)
 var every={}
 for i in Say.ISSA.size()+Say.ISSA_LATER.size():
  quiet()
  assert(g.rescue.interact())
  every[g.message]=true
 assert(every.size()==Say.ISSA.size()+Say.ISSA_LATER.size())
 print("PASS Issa's three talks, one an evening, kept in a save, and every line of hers comes round")
 # Bodd answers for himself now, near her or in a house of his own
 beside("BODD")
 await settle()
 quiet()
 every={}
 for i in Say.BODD.size():
  assert(g.rescue.interaction()=="E    Talk to Bodd" and g.rescue.interact() and g.channel.begins_with("BODD"))
  every[g.message]=true
 assert(every.size()==Say.BODD.size())
 # Everything they can say with only the two of them, each once
 var days=10
 var close=Say.OVERHEARD.filter(func(it): return it.when.all(func(w): return w=="close")).map(func(it): return it.id)
 g.set_player_pos(c.body("ISSA").position.lerp(c.body("BODD").position,.45)+Vector3.UP*.02)
 var before=c.told.duplicate()
 for i in close.size()-before.keys().filter(func(id): return id in close).size():
  at(days+i/2,300. if i%2==0 else 1100.)
  assert(not overhear().is_empty())
  assert(c.told.size()==before.size()+1,str(c.told))
  before=c.told.duplicate()
 assert(close.all(func(id): return c.told.has(id)))
 days+=20
 at(days,300.)
 for id in c.told: c.told[id]=days-Company.AGAIN+1
 assert(overhear().is_empty())
 at(days,1100.)
 c.told.resin=days-Company.AGAIN
 assert(overhear()[0][1]==Say.OVERHEARD.filter(func(it): return it.id=="resin")[0].say[0][1])
 # He keeps facing you while he talks: no turning round for a look at the room
 var bodd=g.rescue.cook.actor
 at(days+9,300.)
 beside("BODD")
 await settle()
 quiet()
 bodd.player.play(bodd.LOOK)
 assert(g.rescue.interact() and g.rescue.talking(g.rescue.cook))
 for i in 3:
  bodd.remaining=0.
  g.rescue.cook.about(.05)
  assert(bodd.player.current_animation==bodd.IDLE)
 c.drop()
 print("PASS Bodd talks, every joke for two is heard once before any comes round again")
 # A house of his own: he says thank you, and can still hear them
 var far_core=b.cores.filter(func(it): return it.title=="Hearthside")[0]
 var bed=b.beds.filter(func(it): return it.pos.distance_to(far[1].pos)<.1)[0]
 g.set_player_pos(far_core.pos+Vector3.BACK*1.7)
 await settle()
 assert(cook.assign(far_core,bed)=="",cook.room(far_core,bed).reason)
 assert(c.bed_gap()>Company.APART)
 at(days+1,300.)
 beside("BODD",1.2)
 await settle()
 step(14)
 assert(g.message==Say.OWN_HOUSE and c.told.has("own_house"))
 quiet()
 see(c.body("BODD").position,.95)
 assert(g.rescue.interact() and g.message in Say.BODD_APART)
 at(days+1,1100.)
 beside("ISSA")
 var shouted=overhear()
 assert(shouted.size()==3 and "still hear you" in shouted[0][1] and c.told.has("far"),str(shouted))
 print("PASS Bodd's own house: thanks, other lines, and a shout from across the yard")
 # Seven moves in between them
 bed=b.beds.filter(func(it): return it.pos.distance_to(a[1].pos)<.1)[0]
 g.set_player_pos(far_core.pos+Vector3.BACK*1.7)
 await settle()
 assert(cook.assign(far_core,bed)=="")
 r.restore({"stage":4,"talks":3})
 step(2)
 await settle()
 bed=b.beds.filter(func(it): return it.pos.distance_to(annex[1].pos)<.1)[0]
 assert(r.assign(far_core,bed)=="",r.room(far_core,bed).reason)
 r.speaking=0.
 r.lines=[]
 r.told.kiln=true
 g.set_player_pos(c.body("BODD").position.lerp(c.body("ISSA").position,.3)+Vector3.UP*.02)
 at(days+2,300.)
 var three=overhear()
 assert(three[0]==["SEVEN","Is it always like this?"] and three.size()==3,str(three))
 at(days+2,1100.)
 assert(overhear()[0][1].begins_with("Seven’s got your side"))
 # Away more than a day: together at the door, or Issa alone
 for alone in [false,true]:
  g.set_player_pos(g.world.ground(300.,200.))
  step(2)
  g.elapsed+=g.Clock.DAY*1.4
  g.message_time=0.
  c.wait=0.
  if alone: c.told.late=c.day()
  if alone: r.restore(null)
  g.set_player_pos(c.body("BODD").position.lerp(c.body("ISSA").position,.6)+Vector3.UP*.02)
  g.creatures.clear_wild()
  heard=[]
  step(14)
  assert(g.message==(Say.MISSED if alone else "You’re late."),g.message)
  assert(not c.missed and not r.missed)
  quiet()
 print("PASS Seven joins in, and everybody notices a day away once")
 # New clothes, and coming home hurt
 for id in Say.WEAR:
  assert(g.inventory.Gear.slot(id)=="Body")
  g.gear={id:true}
  g.inventory.publish()
  c.slot=c.day()*2+int(c.hour()>=1000.)
  quiet()
  c.wait=0.
  c.look=0.
  step(3)
  assert(g.message==Say.WEAR[id],id+" "+g.message)
  quiet()
  c.wait=0.
  c.look=0.
  step(3)
  assert(g.message_time<=0.)
 g.combat.health=g.combat.max_health()*.3
 c.wait=0.
 c.look=0.
 step(3)
 assert(g.message==Say.HURT)
 quiet()
 g.combat.health=g.combat.max_health()
 print("PASS Issa notices each new outfit once, and when you are hurt")
 # Old saves know nothing of this, and damaged ones do no harm
 var data=g.records.read_slot(g.save_path)
 data.issa.erase("company")
 assert(g.records.write_slot(g.save_path,data) and g.load_game())
 c=g.rescue.company
 assert(not c.started and c.talks==0)
 for junk in [[],3,{"talks":"x"},{"talks":99,"told":[1],"turn":{"ISSA":"a"}},{"told":{"hello":"x","resin":1e9},"slot":-7,"seen":1e12,"talk_day":1e9}]:
  c.restore(junk)
  assert(c.talks<=3 and c.talk_day<=c.day() and c.seen<=g.elapsed and c.told.get("resin",0)<=c.day() and c.turn.ISSA>=0)
  step(3)
 g.strider.relay=false
 g.rescue.roam=true
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Homes from before this, and damaged saves")

func lines_fit():
 var ids={}
 for it in Say.OVERHEARD:
  assert(not ids.has(it.id) and it.say.all(func(l): return l.size()==2 and l[0] in Company.VOICES))
  ids[it.id]=true
  assert(it.say.any(func(l): return l[0]=="SEVEN" or "SEVEN" not in it.when))
  for l in it.say: assert(l[1].length()<=130 and not "'" in l[1] and not "—" in l[1])
  if it.say.any(func(l): return l[0]=="SEVEN"): assert("seven" in it.when)
