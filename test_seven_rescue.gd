extends RefCounted
# Seven: the lamp, the walk home, a room beside a neighbour, the fireside talks, saves.
const Homes=preload("res://test_residency.gd")
const Seven=preload("res://seven_rescue.gd")
var g
var r

func step(n,dt=1./30.):
 for i in n:
  g.elapsed+=dt
  g.message_time-=dt
  g.comfort.tick(dt)
  r.tick(dt)

func settle():
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame

func see(p):
 var d=p-g.pos
 g.yaw=atan2(-d.x,-d.z)
 g.pitch=0.
 g.update_camera()
 g.aim=Vector3(d.x,0,d.z).normalized()

func hear():
 var said=[]
 while r.lines:
  assert(r.prompt()=="E    Go on" and r.interact())
  said.append(g.message)
 return said

func reload():
 assert(g.save_game() and g.load_game())
 r=g.rescue.seven

func run(game):
 g=game
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 r=g.rescue.seven
 var radio=g.trip.radio
 var inv=g.inventory
 var camp=radio.layout().pods[2].p
 var spot=camp+Seven.Pod.STAND
 r.tick(.03)
 assert(r.stage==Seven.WAITING and not r.actor and not r.rescued() and r.objective().is_empty())
 # Found: she is standing there, and talks in person
 g.set_player_pos(g.world.ground(spot.x,spot.y+2.))
 step(3)
 await settle()
 assert(r.actor and r.actor.solid and r.pod() and r.pod().state==Seven.Pod.FAILING)
 assert(absf(r.actor.position.y-g.world.height(spot.x,spot.y))<.02)
 assert(radio.prompt()=="E    Talk to Seven" and radio.interact())
 assert("only one left" in g.message and radio.contacted.has(2) and r.stage==Seven.ASKED)
 var said=hear()
 assert(said.size()==5 and radio.layout().SIGNS[2] in said[-1])
 step(30)
 assert(r.actor.player.current_animation=="Talking")
 step(500)
 assert(r.actor.player.current_animation=="Idle_4")
 # Short of glass, nothing is taken
 inv.slots=inv.empty(inv.capacity())
 inv.insert(inv.slots,"stormglass",4)
 inv.insert(inv.slots,"clay",3)
 inv.insert(inv.slots,"salt",9)
 inv.publish()
 assert(radio.prompt()=="E    Talk to Seven" and radio.interact() and r.stage==Seven.ASKED)
 assert(inv.stash("stormglass")==4 and inv.stash("salt")==9 and "Clay 3/4" in r.objective()[1])
 inv.insert(inv.slots,"clay",3)
 inv.publish()
 reload()
 radio=g.trip.radio
 inv=g.inventory
 assert(r.stage==Seven.ASKED)
 step(2)
 await settle()
 assert(radio.prompt().contains("4 stormglass") and radio.interact())
 assert(r.stage==Seven.FIRING and inv.stash("stormglass")==0 and inv.stash("clay")==2 and inv.stash("salt")==6)
 step(60)
 assert(r.pod().state==Seven.Pod.OUT and r.actor.player.current_animation=="Work" and radio.prompt()=="")
 reload()
 radio=g.trip.radio
 inv=g.inventory
 assert(r.stage==Seven.FIRING and r.fire<13. and r.fire>10.)
 step(420)
 assert(r.stage==Seven.READY and radio.prompt()=="E    Fit the lens with Seven" and radio.interact())
 assert(r.stage==Seven.ESCORT and r.rescued() and not r.actor.solid)
 step(2)
 assert(r.pod().state==Seven.Pod.BRIGHT and radio.near().is_empty())
 hear()
 print("PASS Seven found in person, lens needs all three, firing survives a reload, lamp stays bright")
 # Shade: half the heat while she is close
 var air=g.world.wilds.flats.weather
 assert(r.shading())
 var gains=[]
 for close in [true,false]:
  g.elapsed=g.Clock.DAY*6.+600.
  while g.elapsed-air.start(floori(g.elapsed/(2.5*g.Clock.DAY)))<air.DURATION+5. and g.elapsed>air.start(floori(g.elapsed/(2.5*g.Clock.DAY))): g.elapsed+=g.Clock.DAY
  var at=r.actor.position
  if not close: r.actor.position+=Vector3(12,0,0)
  air.heat=0.
  g.food.drinks.clear()
  g.set_player_pos(g.world.ground(camp.x-9.,camp.y+16.))
  if close: r.actor.position=g.pos+Vector3.RIGHT*2.
  await settle()
  for i in 40:
   g.elapsed+=.25
   air.tick(g.weather,.25)
  gains.append(air.heat)
  r.actor.position=at
 print("Seven shade: 10 s of midday heat with her %.3f, without %.3f"%gains)
 assert(gains[1]>.05 and absf(gains[0]*2.-gains[1])<.01)
 g.set_player_pos(g.world.ground(spot.x,spot.y+2.))
 r.was=g.pos
 # Walking beside you across open ground
 await settle()
 var near_time=0
 var worst=0.
 var base=g.pos
 for i in 420:
  var p=Vector2(base.x,base.z)+Vector2(.6,.8)*4.5*i/30.
  g.pos=g.world.ground(p.x,p.y)
  g.player.position=g.pos+g.position
  step(1)
  worst=maxf(worst,r.away())
  if r.away()<3.2: near_time+=1
  assert(absf(r.actor.position.y-g.world.height(r.actor.position.x,r.actor.position.z))<1.2)
  if i%3==0: await g.get_tree().physics_frame
 print("Seven walk: within 3.2 m %d%% of the way, worst %.1f m"%[near_time*100/420,worst])
 assert(near_time>250 and worst<14.)
 step(60)
 assert(r.away()<3.6 and r.actor.player.current_animation in ["Idle_4","Talking"])
 var flats_line=r.told.duplicate()
 reload()
 radio=g.trip.radio
 inv=g.inventory
 assert(r.stage==Seven.ESCORT and r.actor and r.away()<3. and r.told==flats_line)
 # A travel pad takes her too, and the pod stays empty behind her
 var home=g.world.ground(16.,12.)
 g.trip.arrive(home,null)
 step(2)
 assert(r.away()<3.)
 g.set_player_pos(g.world.ground(spot.x,spot.y+2.))
 step(1)
 assert(radio.near().is_empty() and r.pod().state==Seven.Pod.BRIGHT and radio.contacted.has(2))
 print("PASS Seven walks beside you, reloads, follows a jump and leaves her lamp lit")
 # A fire on the way
 g.builder.clear_all()
 g.trip.arrive(home,null)
 step(2)
 var b=g.builder
 var fire=b.place_piece("heater",g.pos+Vector3(0,0,-2.4),0.)
 g.yaw=0.
 await settle()
 g.elapsed=g.Clock.DAY*4.+200.
 r.seen=g.elapsed
 g.comfort.sit()
 assert(g.comfort.sitting)
 step(150)
 assert(r.seated() and r.actor.player.current_animation==Seven.SEAT and r.actor.position.distance_to(fire.pos)>=.95,str(r.seat))
 g.message_time=0.
 r.lines=[]
 see(r.actor.position)
 assert(r.prompt()=="E    Talk to Seven" and g.rescue.interaction()==r.prompt() and g.rescue.interact())
 # Walking off in the middle leaves the talk for another time
 assert(r.talks==0)
 r.lines=[]
 assert(g.rescue.interact())
 hear()
 assert(r.talks==1 and r.talk_day==4 and not r.talk_ready())
 g.comfort.stand()
 step(200)
 assert(r.seat.is_empty() and r.actor.player.current_animation in ["Idle_4","Talking"])
 print("PASS Seven sits down with you at a fire, first talk once")
 # A room beside somebody
 b.clear_all()
 var a=Homes.cabin(b,home,"Hearthside")
 var c=a[0]
 var next=Homes.cabin(b,g.world.ground(6.,12.),"Workshop")
 Homes.cabin(b,g.world.ground(215.,20.),"East Ridge")
 g.set_player_pos(c.pos+Vector3.BACK*1.7)
 step(2)
 await settle()
 Seven.Core.refresh(b)
 assert("House Issa or Bodd" in r.room(c,a[1]).reason and r.assign(c,a[1])!="")
 assert(g.rescue.residents.assign(c,next[1])=="")
 assert(r.neighbour(a[1])>8. and "Too far" in r.assign(c,a[1]))
 var extra=b.place_piece("bed",g.world.ground(home.x-1.,home.z),0.)
 b.remove_piece(extra)
 var close=Homes.cabin(b,g.world.ground(21.5,13.),"Annex")
 await settle()
 assert(g.rescue.residents.assign(c,close[1])=="",g.rescue.residents.room(c,close[1]).reason)
 print("Seven neighbour gap %.1f m"%r.neighbour(a[1]))
 var menu=preload("res://flight_menu.gd").new()
 g.menu=menu
 g.add_child(menu)
 menu.setup(g,true)
 g.open_screen("core")
 menu.manage_core(c)
 await g.shot("Seven-Core")
 Homes.click(menu,"House Seven")
 await g.shot("Seven-Housing")
 Homes.click(menu,"Assign Seven")
 assert(r.stage==Seven.HOME and is_same(r.bed,a[1]),menu.notice.text)
 await g.shot("Seven-Resident")
 for title in ["Issa","Bodd","Seven","Production","Residents","Relocation","Overview"]: Homes.click(menu,title)
 assert(g.rescue.residents.assign(c,a[1])!="")
 Homes.click(menu,"Close")
 g.menu=null
 menu.free()
 # What she says about a kiln waits until you walk over
 assert(r.lines.size()==1)
 g.set_player_pos(r.actor.position+Vector3(0,.02,1.2))
 assert("kiln near my bed" in hear()[0])
 assert(not r.shading() and r.objective().is_empty() and r.actor.position.distance_to(a[1].pos)<3.)
 reload()
 b=g.builder
 assert(r.stage==Seven.HOME and r.bed and r.core.title=="Hearthside" and r.talks==1 and r.problem=="")
 # If her neighbour moves out, the panel says so and she stays
 var issa=g.rescue.residents
 var old=[issa.core,issa.bed]
 issa.release()
 step(1)
 assert(r.stage==Seven.HOME and "House Issa" in r.problem)
 assert(issa.assign(old[0],old[1])=="")
 step(1)
 assert(r.problem=="")
 print("PASS Seven needs a warm room within 8 m of a neighbour, panel, reload, neighbour leaving and returning")
 # One talk an evening at home, beside her bed
 for n in [2,3]:
  g.elapsed=g.Clock.DAY*(5+n)+300.
  r.seen=g.elapsed
  assert(not r.talk_ready())
  g.elapsed=g.Clock.DAY*(5+n)+1150.
  r.seen=g.elapsed
  g.set_player_pos(r.standing_space(r.bed)+Vector3.UP*.02)
  await settle()
  see(r.bed.pos)
  g.creatures.clear_wild()
  g.comfort.sit()
  assert(g.comfort.sitting and r.talk_ready())
  step(120)
  print("Seven at home: ",r.seat," away %.1f"%r.away())
  if not r.seated():
   see(r.actor.position)
   assert(r.prompt().begins_with("E    Talk to Seven"))
   r.speak(Seven.TALKS[r.talks],"talk")
  else: assert(r.interact())
  hear()
  assert(r.talks==n and not r.talk_ready())
  g.comfort.stand()
  step(240)
  assert(r.seat.is_empty() and r.actor.position.distance_to(r.bedside)<.1)
 # Gone more than a day, and she notices
 g.set_player_pos(g.world.ground(300.,200.))
 step(2)
 g.elapsed+=g.Clock.DAY*1.4
 step(2)
 g.set_player_pos(r.bedside+Vector3(0,.02,0)+Vector3.BACK.rotated(Vector3.UP,r.bed.rot_y)*.8)
 g.message_time=0.
 step(2)
 assert("late" in g.message)
 b.remove_piece(r.bed)
 step(2)
 assert(r.stage==Seven.ESCORT and not r.bed)
 # Bodd and Issa's old saves know nothing about her
 var data=g.records.read_slot(g.save_path)
 data.issa.erase("seven")
 assert(g.records.write_slot(g.save_path,data) and g.load_game())
 r=g.rescue.seven
 assert(r.stage==Seven.WAITING and not r.actor)
 for junk in [[],{"stage":"x"},{"stage":9},{"stage":5},{"stage":5,"at":[0,1]},{"stage":4,"talks":"a","told":3}]:
  r.restore(junk)
  assert(r.stage in [Seven.WAITING,Seven.ESCORT])
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Seven's talks one an evening, notices you were gone, bed removed, old and damaged saves")
