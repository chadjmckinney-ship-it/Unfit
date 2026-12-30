extends AudioStreamPlayer3D
# The voice of one animal: Fleetling, Shardback, any of the Capwood's five or the Flats' four. Four players, so nothing it does can cut
# short a warning: its throat (and whatever it does with all of itself), its pain, its body hitting things, and the bits
# that come off it. Same calls as grimmaw_voice.gd: creatures.gd doesn't care whose throat it is.
const CLIPS={
 "fleetling":{
  "alarm":[preload("res://audio/fleetling/alarm_1.res"),preload("res://audio/fleetling/alarm_2.res")],
  "murmur":[preload("res://audio/fleetling/murmur_1.res"),preload("res://audio/fleetling/murmur_2.res")],
  "hurt":[preload("res://audio/fleetling/hurt.res")],
  "winded":[preload("res://audio/fleetling/winded.res")],
  "death":[preload("res://audio/fleetling/death.res")]},
 "shardback":{
  "grumble":[preload("res://audio/shardback/grumble.res")],
  "stamp":[preload("res://audio/shardback/stamp.res")],
  "curl":[preload("res://audio/shardback/curl.res")],
  "roll":[preload("res://audio/shardback/roll.res")],
  "crack":[preload("res://audio/shardback/crack.res")],
  "clink":[preload("res://audio/shardback/clink.res")],
  "hurt":[preload("res://audio/shardback/hurt.res")],
  "upset":[preload("res://audio/shardback/upset.res")],
  "winded":[preload("res://audio/shardback/winded.res")],
  "death":[preload("res://audio/shardback/death.res")],
  "greeting":[preload("res://audio/shardback/happy.res")],
  "dig":[preload("res://audio/shardback/dig.res")]},
 "lanternback":{
  "hoot":[preload("res://audio/lanternback/hoot_1.res"),preload("res://audio/lanternback/hoot_2.res")],
  "call":[preload("res://audio/lanternback/call_1.res"),preload("res://audio/lanternback/call_2.res")],
  "snort":[preload("res://audio/lanternback/snort.res")],
  "kick":[preload("res://audio/lanternback/kick.res")],
  "hurt":[preload("res://audio/lanternback/hurt.res")],
  "winded":[preload("res://audio/lanternback/winded.res")],
  "death":[preload("res://audio/lanternback/death.res")]},
 "cinderling":{
  "chirp":[preload("res://audio/cinderling/chirp_1.res"),preload("res://audio/cinderling/chirp_2.res")],
  "answer":[preload("res://audio/cinderling/answer_1.res"),preload("res://audio/cinderling/answer_2.res")],
  "chatter":[preload("res://audio/cinderling/chatter_1.res"),preload("res://audio/cinderling/chatter_2.res")],
  "rattle":[preload("res://audio/cinderling/rattle.res")],
  "leap":[preload("res://audio/cinderling/leap.res")],
  "bite":[preload("res://audio/cinderling/bite.res")],
  "hurt":[preload("res://audio/cinderling/hurt.res")],
  "flail":[preload("res://audio/cinderling/flail.res")],
  "snuffle":[preload("res://audio/cinderling/snuffle.res")],
  "death":[preload("res://audio/cinderling/death.res")]},
 "ambermaw":{
  "bellow":[preload("res://audio/ambermaw/bellow.res")],
  "scrape":[preload("res://audio/ambermaw/scrape.res")],
  "stampede":[preload("res://audio/ambermaw/stampede.res")],
  "ram":[preload("res://audio/ambermaw/ram.res")],
  "shatter":[preload("res://audio/ambermaw/shatter.res")],
  "tap":[preload("res://audio/ambermaw/tap.res")],
  "huff":[preload("res://audio/ambermaw/huff.res")],
  "butt":[preload("res://audio/ambermaw/butt.res")],
  "hurt":[preload("res://audio/ambermaw/hurt.res")],
  "dazed":[preload("res://audio/ambermaw/dazed.res")],
  "munch":[preload("res://audio/ambermaw/munch.res")],
  "greeting":[preload("res://audio/ambermaw/greeting.res")],
  "snore":[preload("res://audio/ambermaw/snore.res")],
  "death":[preload("res://audio/ambermaw/death.res")],
  "drop":[preload("res://audio/ambermaw/drop.res")]},
 "hushcap":{
  "wake":[preload("res://audio/hushcap/wake.res")],
  "fold":[preload("res://audio/hushcap/fold.res")],
  "lift":[preload("res://audio/hushcap/lift.res")],
  "tread":[preload("res://audio/hushcap/tread.res")],
  "heave":[preload("res://audio/hushcap/heave.res")],
  "gust":[preload("res://audio/hushcap/gust.res")],
  "club":[preload("res://audio/hushcap/club.res")],
  "stomp":[preload("res://audio/hushcap/stomp.res")],
  "uproot":[preload("res://audio/hushcap/uproot.res")],
  "knock":[preload("res://audio/hushcap/knock.res")],
  "breath":[preload("res://audio/hushcap/breath.res")],
  "hurt":[preload("res://audio/hushcap/hurt.res")],
  "reel":[preload("res://audio/hushcap/reel.res")],
  "death":[preload("res://audio/hushcap/death.res")]},
 # Nothing of its own yet: leaves, leather and other animals' sounds, most of them slowed right down
 "drape":{
  "breath":[preload("res://audio/hushcap/breath.res")],
  "rustle":[preload("res://audio/harvesting/fiber.res")],
  "whoosh":[preload("res://audio/hushcap/gust.res")],
  "wrap":[preload("res://audio/harvesting/hide.res")],
  "bite":[preload("res://audio/cinderling/bite.res")],
  "tear":[preload("res://audio/harvesting/plant.res")],
  "flop":[preload("res://audio/hushcap/tread.res")],
  "flail":[preload("res://audio/cinderling/flail.res")],
  "hurt":[preload("res://audio/cinderling/hurt.res")],
  "death":[preload("res://audio/cinderling/death.res")]},
 # Nor have these: sand, breath and other animals, pitched to the size of them
 "sicklefin":{
  "hiss":[preload("res://audio/hushcap/gust.res")],
  "rattle":[preload("res://audio/cinderling/rattle.res")],
  "burst":[preload("res://audio/hushcap/uproot.res")],
  "roar":[preload("res://audio/grimmaw/lunge.res")],
  "land":[preload("res://audio/hushcap/stomp.res")],
  "crash":[preload("res://audio/ambermaw/ram.res")],
  "snap":[preload("res://audio/ambermaw/butt.res")],
  "dig":[preload("res://audio/shardback/dig.res")],
  "swim":[preload("res://audio/harvesting/fiber.res")],
  "tread":[preload("res://audio/hushcap/tread.res")],
  "hurt":[preload("res://audio/grimmaw/hurt.res")],
  "winded":[preload("res://audio/lanternback/winded.res")],
  "dazed":[preload("res://audio/ambermaw/dazed.res")],
  "death":[preload("res://audio/ambermaw/death.res")]},
 "weatherjack":{
  "chirp":[preload("res://audio/fleetling/murmur_1.res"),preload("res://audio/fleetling/murmur_2.res")],
  "thump":[preload("res://audio/shardback/stamp.res")],
  "munch":[preload("res://audio/harvesting/plant.res")],
  "hurt":[preload("res://audio/fleetling/hurt.res")],
  "greeting":[preload("res://audio/fleetling/murmur_2.res")],
  "death":[preload("res://audio/fleetling/death.res")]},
 "saltbill":{
  "rasp":[preload("res://audio/workshop/saw.res")],
  "murmur":[preload("res://audio/lanternback/call_1.res"),preload("res://audio/lanternback/call_2.res")],
  "honk":[preload("res://audio/lanternback/hoot_1.res"),preload("res://audio/lanternback/hoot_2.res")],
  "hurt":[preload("res://audio/lanternback/hurt.res")],
  "winded":[preload("res://audio/lanternback/winded.res")],
  "death":[preload("res://audio/lanternback/death.res")]},
 "glarewing":{
  "call":[preload("res://audio/fleetling/alarm_2.res")],
  "cry":[preload("res://audio/fleetling/alarm_1.res")],
  "whoosh":[preload("res://audio/strider/sweep_3.res")],
  "stroke":[preload("res://audio/hushcap/gust.res")],
  "snap":[preload("res://audio/cinderling/bite.res")],
  "crash":[preload("res://audio/ambermaw/shatter.res")],
  "land":[preload("res://audio/hushcap/stomp.res")],
  "flail":[preload("res://audio/cinderling/flail.res")],
  "hurt":[preload("res://audio/cinderling/hurt.res")],
  "death":[preload("res://audio/cinderling/death.res")]}
}
# How far some of those are slowed
const DEEP={"drape":{"breath":1.35,"wrap":.8,"bite":.62,"flop":1.2,"flail":.62,"hurt":.55,"death":.6},
 "sicklefin":{"hiss":.72,"rattle":1.08,"burst":.8,"roar":.74,"land":.92,"crash":1.05,"snap":1.15,"dig":.6,"swim":.5,"hurt":.72,"winded":.55,"dazed":.85,"death":.8},
 "weatherjack":{"chirp":1.6,"thump":1.3,"munch":1.5,"hurt":1.5,"greeting":1.7,"death":1.45},
 "saltbill":{"rasp":1.16,"murmur":1.5,"honk":1.4,"hurt":1.25,"winded":1.25,"death":1.2},
 "glarewing":{"call":.72,"cry":.52,"whoosh":1.2,"stroke":1.35,"snap":.7,"crash":1.1,"land":1.25,"flail":.6,"hurt":.55,"death":.55}}
# Gain at the source, and how many metres off it can still be heard
const MIX={
 "fleetling":{"alarm":[0.8,46.],"murmur":[0.95,30.],"hurt":[0.7,30.],"winded":[0.75,20.],"death":[0.8,36.]},
 "shardback":{"grumble":[0.95,34.],"stamp":[0.9,34.],"curl":[0.9,34.],"roll":[0.95,38.],"crack":[1.,42.],"clink":[0.6,28.],"hurt":[0.75,28.],"upset":[0.75,30.],"winded":[0.75,20.],"death":[0.9,38.],"greeting":[0.75,14.],"dig":[0.8,16.]},
 "lanternback":{"hoot":[0.95,60.],"call":[0.95,44.],"snort":[1.,30.],"kick":[1.,34.],"hurt":[0.8,36.],"winded":[0.75,16.],"death":[0.95,50.]},
 "cinderling":{"chirp":[0.95,46.],"answer":[0.7,36.],"chatter":[0.5,26.],"rattle":[0.85,36.],"leap":[0.85,32.],"bite":[0.75,24.],"hurt":[0.7,28.],"flail":[0.5,24.],"snuffle":[0.9,24.],"death":[0.75,40.]},
 "ambermaw":{"bellow":[1.,80.],"scrape":[0.95,44.],"stampede":[1.,55.],"ram":[1.,70.],"shatter":[0.95,55.],"tap":[0.75,30.],"huff":[0.95,34.],"butt":[1.,36.],"hurt":[0.85,40.],"dazed":[0.65,34.],"munch":[0.95,34.],"greeting":[0.8,16.],"snore":[0.75,16.],"death":[1.,60.],"drop":[0.8,50.]},
 "hushcap":{"wake":[1.,50.],"fold":[0.9,40.],"lift":[1.,42.],"tread":[0.8,44.],"heave":[1.,40.],"gust":[0.9,34.],"club":[1.,36.],"stomp":[1.,60.],"uproot":[0.9,36.],"knock":[1.,60.],"breath":[0.95,16.],"hurt":[0.75,34.],"reel":[0.9,40.],"death":[1.,60.]},
 "drape":{"breath":[0.6,11.],"rustle":[1.,16.],"whoosh":[0.9,20.],"wrap":[1.,18.],"bite":[0.8,14.],"tear":[1.,20.],"flop":[0.9,24.],"flail":[0.8,20.],"hurt":[0.8,28.],"death":[0.9,34.]},
 "sicklefin":{"hiss":[1.,26.],"rattle":[1.,34.],"burst":[1.,44.],"roar":[0.95,60.],"land":[1.,60.],"crash":[1.,60.],"snap":[1.,34.],"dig":[1.,36.],"swim":[0.8,22.],"tread":[0.6,26.],"hurt":[0.8,40.],"winded":[0.95,26.],"dazed":[0.7,30.],"death":[1.,60.]},
 "weatherjack":{"chirp":[0.8,20.],"thump":[0.9,34.],"munch":[0.6,12.],"hurt":[0.6,26.],"greeting":[0.75,14.],"death":[0.7,30.]},
 "saltbill":{"rasp":[0.55,62.],"murmur":[0.6,30.],"honk":[0.9,64.],"hurt":[0.75,36.],"winded":[0.7,18.],"death":[0.85,50.]},
 "glarewing":{"call":[0.6,95.],"cry":[1.,120.],"whoosh":[1.,46.],"stroke":[0.45,40.],"snap":[1.,30.],"crash":[1.,60.],"land":[0.8,50.],"flail":[0.7,28.],"hurt":[0.8,70.],"death":[0.9,80.]}
}
const BODY=["stamp","crack","clink","dig","kick","bite","scrape","ram","butt","gust","club","stomp","knock","tear","land","crash","snap","thump","rasp"]
const BITS=["shatter","tap","tread","uproot","whoosh","flop","burst","swim","stroke"]
const PAIN=["hurt","drop"]
# Cut to the length of what it is doing at the time
const TIMED=["curl","rattle","lift","wake","heave"]
# These go on for as long as the animal does, with a breath between them
const GOES_ON={
 "fleetling":{"winded":["winded",.12]},
 "shardback":{"winded":["winded",.12],"stagger":["upset",.7],"roll":["roll",0.]},
 "lanternback":{"winded":["winded",.9]},
 "cinderling":{"stagger":["flail",.1]},
 "ambermaw":{"stagger":["dazed",.25],"charge":["stampede",0.],"sleep":["snore",.9]},
 "hushcap":{"stagger":["reel",.3]},
 "drape":{"stagger":["flail",.1]},
 "sicklefin":{"winded":["winded",.15],"stagger":["dazed",.2]},
 "weatherjack":{},
 "saltbill":{"winded":["winded",.7]},
 "glarewing":{"stagger":["flail",.15]}
}
# What it says to nobody in particular: how long between, and how near you have to be before it is worth saying
const QUIET={
 "fleetling":{"idle":["murmur",8.,20.,22.]},
 "shardback":{},
 "lanternback":{"idle":["call",9.,20.,34.],"eat":["call",9.,20.,34.]},
 "cinderling":{"roam":["snuffle",3.,8.,20.],"alert":["answer",.25,1.1,30.],"circle":["chatter",1.6,4.,20.]},
 "ambermaw":{"eat":["munch",2.4,5.5,26.]},
 "hushcap":{"stump":["breath",13.,16.,12.]},
 "drape":{"hang":["breath",7.,11.,10.]},
 "sicklefin":{},
 "weatherjack":{"roam":["chirp",7.,18.,16.],"munch":["munch",.5,.9,10.]},
 "saltbill":{"comb":["murmur",11.,26.,28.]},
 "glarewing":{"soar":["call",14.,30.,95.]}
}
const HEIGHT={"fleetling":.7,"shardback":.35,"lanternback":1.9,"cinderling":.4,"ambermaw":1.3,"hushcap":2.4,"drape":1.,"sicklefin":1.,"weatherjack":.4,"saltbill":2.,"glarewing":0.}
const POLITE=["greeting","murmur","call","snuffle","answer","chatter","munch","breath"]

var kind=""
var pain=AudioStreamPlayer3D.new()
var slate=AudioStreamPlayer3D.new()
var bits=AudioStreamPlayer3D.new()
var rng=RandomNumberGenerator.new()
var now=""
var was=""
var rest=0.
var hurt_wait=0.

func _init(of="fleetling"):
 kind=of
 position.y=HEIGHT[kind]
 for player in [pain,slate,bits]: add_child(player)
 for player in [self,pain,slate,bits]: player.attenuation_model=ATTENUATION_DISABLED
 # Made in the same instant, they would all draw the same numbers and speak in chorus
 rng.seed=hash(get_instance_id())
 rest=rng.randf_range(3.,12.)

func call_out(id,pace=1.):
 if not CLIPS[kind].has(id): return
 var player=pain if id in PAIN else slate if id in BODY else bits if id in BITS else self
 if id=="hurt":
  if hurt_wait>0.: return
  hurt_wait=.45
 # A pat, or talking to itself, never talks over a warning
 if id in POLITE and playing: return
 if id=="death":
  pain.stop()
  slate.stop()
 var set_of=CLIPS[kind][id]
 var mix=MIX[kind][id]
 player.stream=set_of[rng.randi()%set_of.size()]
 player.pitch_scale=(pace if id in TIMED else rng.randf_range(.94,1.06))*DEEP.get(kind,{}).get(id,1.)
 player.volume_db=linear_to_db(mix[0]*(rng.randf_range(.6,1.) if id=="dig" else 1.))
 player.max_distance=mix[1]
 player.play()
 if player==self: now=id

func tick(c,dt,listener):
 hurt_wait=maxf(0.,hurt_wait-dt)
 rest-=dt
 if c.state in ["dead","gone"]: return
 var on=GOES_ON[kind]
 var quiet=QUIET[kind]
 if c.state!=was:
  # Back on its feet, or into a wall: whatever went with the last thing it was doing stops
  if on.has(was):
   if playing and now==on[was][0]: stop()
   rest=rng.randf_range(8.,20.)
  was=c.state
  if on.has(was): rest=0.
  # The rest of a pack answers the first of them, one after another
  elif quiet.has(was) and quiet[was][2]<5.: rest=rng.randf_range(quiet[was][1],quiet[was][2])
 if on.has(was):
  var id=on[was][0]
  # Rolled over for a pat, it isn't furious in the least
  if id=="upset" and c.pet: return
  if rest<=0. and not (playing and now==id):
   call_out(id)
   rest=stream.get_length()/pitch_scale+on[was][1]
 elif quiet.has(was) and rest<=0.:
  rest=rng.randf_range(quiet[was][1],quiet[was][2])
  if c.position.distance_to(listener)<quiet[was][3]: call_out(quiet[was][0])
