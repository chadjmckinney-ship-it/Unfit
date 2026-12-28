extends SceneTree
# godot --headless --script res://test_animal_voice.gd
# What a Fleetling and a Shardback say, and when they stop saying it.
const Voice=preload("res://animal_voice.gd")
const D=1./60.
const Life=preload("res://capwood_life.gd")
var g
var h
var heard=[]

func _initialize(): run.call_deferred()
func saying(player,kind,id): return player.stream in Voice.CLIPS[kind][id]
# Everything it starts to say over this long, in order
func listen(c,secs):
 var said=[]
 for i in int(secs/D):
  h.tick(D)
  for p in [c.calls,c.calls.slate,c.calls.pain]:
   if p.stream==null or not p.playing: continue
   for id in Voice.CLIPS[c.kind]:
    if saying(p,c.kind,id) and (said.is_empty() or said[-1]!=id) and not said.has(id): said.append(id)
  await physics_frame
 return said

func run():
 g=preload("res://landing.tscn").instantiate()
 root.add_child(g)
 g.diagnostic=true
 g.save_path=""
 g.mode="play"
 g.set_player_pos(g.world.ground(0.,-3.))
 g.update_camera()
 h=g.creatures
 # The first tick of a day changes the animals over
 h.tick(D)
 h.clear_wild()
 await physics_frame
 await physics_frame
 for kind in Voice.CLIPS:
  assert(Voice.CLIPS[kind].keys().all(func(id): return Voice.MIX[kind].has(id)) and Voice.MIX[kind].size()==Voice.CLIPS[kind].size())
  for set_of in Voice.CLIPS[kind].values():
   for clip in set_of: assert(clip.mix_rate==48000 and not clip.stereo and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED)
 assert(is_equal_approx(Voice.CLIPS.shardback.curl[0].get_length(),h.shards.CURL))
 # Three of them see you at once. One calls
 var herd=[]
 for i in 3: herd.append(h.spawn("fleetling",g.world.ground(-1.+i,-9.)))
 for c in herd: h.start_bolt(c)
 await physics_frame
 assert(herd.filter(func(c): return c.calls.playing).size()==1 and saying(herd[0].calls,"fleetling","alarm"))
 # Hurt while calling: both are heard. Dead: only that
 var f=herd[0]
 h.hurt(f,1.,"spear")
 await physics_frame
 assert(f.calls.playing and f.calls.pain.playing and saying(f.calls.pain,"fleetling","hurt"))
 h.wear(f,200.)
 assert(f.state=="winded" and saying(f.calls,"fleetling","winded"))
 f.calls.tick(f,D,g.pos)
 assert(saying(f.calls,"fleetling","winded"))
 f.state="idle"
 f.calls.tick(f,D,g.pos)
 assert(not f.calls.playing,"Still panting with its breath back")
 h.kill(f)
 await physics_frame
 assert(saying(f.calls,"fleetling","death") and not f.calls.pain.playing)
 f.calls.tick(f,D,g.pos)
 assert(f.calls.playing,"Its last sound was cut off")
 # Left alone it murmurs, and only to someone near enough to hear
 var calm=herd[1]
 calm.calls.stop()
 calm.state="idle"
 calm.calls.rest=0.
 calm.calls.tick(calm,D,calm.position+Vector3(40,0,0))
 assert(not calm.calls.playing and calm.calls.rest>7.)
 calm.calls.rest=0.
 calm.calls.tick(calm,D,calm.position+Vector3(12,0,0))
 assert(calm.calls.playing and saying(calm.calls,"fleetling","murmur"))
 print("PASS Fleetling voice: one alarm to a herd, pain over panting, panting that stops, a murmur up close")
 h.clear_wild()
 # Slate never cuts off the throat it is wrapped round
 var c=h.spawn("shardback",g.world.ground(0.,-6.))
 var v=c.calls
 c.home={"rock":c.position,"of":null,"at":c.position}
 c.state="dig"
 h.shards.warn(c,true)
 h.hurt(c,1.,"spear")
 await physics_frame
 assert(v.playing and saying(v,"shardback","grumble") and saying(v.slate,"shardback","clink") and saying(v.pain,"shardback","hurt"))
 # A roll into a wall: the rolling stops as the crack lands, then it lies there complaining until it is up
 c.state="roll"
 v.tick(c,D,g.pos)
 await physics_frame
 assert(v.playing and saying(v,"shardback","roll") and v.slate.playing,"A clink in the way of the rolling")
 v.call_out("crack")
 c.goal=Vector3.FORWARD
 h.shards.flip(c,2.)
 v.tick(c,D,g.pos)
 await physics_frame
 assert(saying(v.slate,"shardback","crack") and v.slate.playing and saying(v,"shardback","upset"))
 c.state="stalk"
 v.tick(c,D,g.pos)
 assert(not v.playing)
 c.state="winded"
 v.tick(c,D,g.pos)
 assert(saying(v,"shardback","winded"))
 # A pat never talks over anything, and yours is not furious on its back
 v.call_out("greeting")
 assert(saying(v,"shardback","winded"))
 v.stop()
 c.pet=true
 c.state="stagger"
 v.tick(c,D,g.pos)
 v.call_out("greeting")
 v.tick(c,D,g.pos)
 assert(saying(v,"shardback","greeting"))
 c.pet=false
 v.stop()
 h.shards.warned=true
 c.state="warn"
 c.t=9.
 c.since=0.
 c.sure=true
 var said=await listen(c,1.4)
 assert(said.has("stamp"),"Stamped without a sound "+str(said))
 h.kill(c)
 assert(saying(v,"shardback","death") and not v.slate.playing)
 print("PASS Shardback voice: slate and throat apart, rolling that stops, complaints that end, a pat that waits its turn")
 h.clear_wild()
 await capwood()
 h.deserialize(null)
 await process_frame
 await process_frame
 assert(not is_instance_valid(v))
 g.queue_free()
 await process_frame
 quit()

func capwood():
 var life=h.life
 var maw=life.maw
 var hush=life.hush
 assert(is_equal_approx(Voice.CLIPS.cinderling.rattle[0].get_length(),Life.FLARE))
 assert(absf(Voice.CLIPS.hushcap.lift[0].get_length()-hush.LIFT)<.001 and is_equal_approx(Voice.CLIPS.hushcap.heave[0].get_length(),hush.DRAW[0]))
 for kind in Voice.CLIPS:
  for id in Voice.CLIPS[kind]: assert(int(id in Voice.BODY)+int(id in Voice.BITS)+int(id in Voice.PAIN)<=1)
  for row in Voice.GOES_ON[kind].values()+Voice.QUIET[kind].values(): assert(Voice.CLIPS[kind].has(row[0]),kind+" has no "+row[0])
 # Lanternbacks: one hoot for the lot of them
 h.alarm_wait=0.
 var herd=[]
 for i in 3: herd.append(h.spawn("lanternback",g.world.ground(-3.+i*3.,-10.)))
 for c in herd: life.bolt(c)
 await physics_frame
 assert(herd.filter(func(c): return c.calls.playing).size()==1 and saying(herd[0].calls,"lanternback","hoot"))
 print("PASS Lanternback voice: one hoot to a herd")
 h.clear_wild()
 # Cinderlings: the first one calls, and the others answer it one after another
 var pack={"at":g.world.ground(0.,-9.),"state":"roam","t":9.,"eyes":0.,"slain":0,"heard":0.,"turn":0.,"spin":1.,"back":0.,"next":9.,"lost":0.,"dull":0.,"from":g.pos,"keen":false}
 life.packs.append(pack)
 for i in 4:
  var c=h.spawn("cinderling",g.world.ground(-2.+i,-9.))
  c.lot=pack
  c.slot=i
  c.state="roam"
  c.calls.tick(c,D,g.pos)
 var mates=life.mob(pack)
 life.alarm(pack,mates)
 var answers=[]
 for i in int(1.2/D):
  for c in mates:
   c.calls.tick(c,D,g.pos)
   if c.calls.stream!=null and saying(c.calls,"cinderling","answer") and not answers.any(func(a): return a[0]==c): answers.append([c,i])
 assert(answers.size()>=3 and answers[0][1]>=int(.24/D) and answers[-1][1]>answers[0][1]+5,"Answers "+str(answers.map(func(a): return a[1])))
 # Its rattle is as long as the time you get, and dying takes the breath out of it
 var c=mates[1]
 c.state="flare"
 c.calls.call_out("rattle")
 assert(c.calls.pitch_scale==1.)
 h.kill(c)
 assert(saying(c.calls,"cinderling","death"))
 print("PASS Cinderling voice: one calls, the pack answers, a rattle exactly as long as the warning")
 h.clear_wild()
 life.packs.clear()
 # Ambermaw: it hardly notices you through whole resin. Then a tree
 var m=h.spawn("ambermaw",g.world.ground(0.,-9.))
 var v=m.calls
 m.wind=100.
 m.state="alert"
 h.hurt(m,5.,"spear")
 assert(saying(v.bits,"ambermaw","tap") and v.pain.stream==null)
 m.state="charge"
 v.tick(m,D,g.pos)
 await physics_frame
 assert(v.playing and saying(v,"ambermaw","stampede"))
 m.goal=Vector3.FORWARD
 maw.ram(m,null)
 v.tick(m,D,g.pos)
 await physics_frame
 assert(v.slate.playing and saying(v.slate,"ambermaw","ram") and v.bits.playing and saying(v.bits,"ambermaw","shatter") and saying(v,"ambermaw","dazed"),"The resin cut off the tree")
 assert(m.wind==0.)
 h.hurt(m,5.,"spear")
 assert(saying(v.pain,"ambermaw","hurt"))
 print("PASS Ambermaw voice: resin that taps, hooves that stop at the tree, all of the crash at once")
 h.clear_wild()
 # Hushcap: both swings creak for as long as they are drawn, and a stump breathes only for somebody close
 var s=h.spawn("hushcap",g.world.ground(0.,-9.))
 var w=s.calls
 s.state="stump"
 w.rest=0.
 w.tick(s,D,s.position+Vector3(20,0,0))
 assert(w.stream==null)
 w.rest=0.
 w.tick(s,D,s.position+Vector3(5,0,0))
 assert(saying(w,"hushcap","breath") and w.rest>12.)
 s.slot=0
 hush.pull_back(s,Vector3.BACK)
 assert(saying(w,"hushcap","heave") and is_equal_approx(w.pitch_scale,1.))
 hush.pull_back(s,Vector3.BACK)
 assert(is_equal_approx(w.stream.get_length()/w.pitch_scale,hush.DRAW[1]))
 hush.raise_foot(s,Vector3.BACK)
 assert(saying(w,"hushcap","lift") and w.pitch_scale==1.)
 print("PASS Hushcap voice: creaks as long as each swing, and breathing you have to lean in for")
 h.clear_wild()
