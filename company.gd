extends RefCounted
# The people you brought home, talking. It begins once Bodd has a bed: Issa has evenings to spare and somebody to be
# overheard by. Seven joins in when she moves in. Words only: nothing here changes what anybody does or makes.
const Say=preload("res://company_lines.gd")
const VOICES={"ISSA":"ISSA   /   VELN ENGINEER","BODD":"BODD   /   ORRUN COOK","SEVEN":"SEVEN   /   TIK GLASSMAKER","MARA":"MARA   /   SHIP AI"}
const EYES={"ISSA":1.94,"BODD":1.08,"SEVEN":1.6}
const EVENING=1000.
const NEAR=8.
const EARSHOT=15.
# Beds this far apart are separate houses
const APART=14.
const SHOUT=45.
const QUIET=75.
const AGAIN=3
var g
var home
var started=false
var talks=0
var talk_day=-1
var seen=0.
var missed=false
# What has been said, and the day it was last heard
var told={}
# One overheard joke by day and one in the evening
var slot=-1
var wait=0.
var look=0.
var turn={"ISSA":0,"BODD":0,"WORK":0,"COOK":0}
var lines=[]
var cast=[]
var overheard=false
var finish=""
var speaking=0.
var speaker=""
var current=""

func day(): return floori(g.elapsed/g.Clock.DAY)
func hour(): return fmod(g.elapsed,g.Clock.DAY)

func body(who):
 match who:
  "ISSA": return home.issa if home.stage==home.SAFE else null
  "BODD": return home.cook.actor if home.cook.stage==home.cook.HOME else null
  "SEVEN": return home.seven.actor if home.seven.stage==home.seven.HOME else null
 return null

func away(who):
 var it=body(who)
 return it.position.distance_to(g.pos) if it else INF

func bed_gap():
 var cook=home.cook
 if not cook.bed: return 0.
 return cook.bed.pos.distance_to(home.residents.bed.pos if home.residents.bed else home.issa.position)

func talk_ready():
 return started and talks<Say.TALKS.size() and day()>talk_day and hour()>=EVENING

# ---- Saying it

func begin(list,then=""):
 lines=list.duplicate()
 finish=then
 overheard=then=="joke"
 home.seven.lines=[]
 cast=[]
 for it in lines:
  if it[0] not in cast and it[0]!="MARA": cast.append(it[0])
 go_on()

func go_on():
 var next=lines.pop_front()
 speaker=next[0]
 current=next[1]
 speaking=clampf(current.length()*.075,2.6 if overheard else 5.,11.)
 g.say(current,speaking+(.3 if overheard else 1.),VOICES[speaker])
 if speaker=="SEVEN": home.seven.speaking=speaking
 if speaker=="BODD" and overheard: body("BODD").startle()
 if lines.is_empty() and finish=="talk":
  talks+=1
  talk_day=day()

func drop():
 lines=[]
 finish=""
 overheard=false
 speaker=""
 cast=[]
 if home.issa: home.issa.attend=null

func solo(who,text): begin([[who,text]],"solo")

func answer(who,list,key):
 solo(who,list[turn[key]%list.size()])
 turn[key]+=1

func prompt():
 return "E    Go on" if lines and not overheard and away(speaker)<5.5 else ""

func issa_prompt(): return "E    Spend some time with Issa" if talk_ready() else "E    Talk to Issa"

func press():
 go_on()
 if lines.is_empty(): g.save_game()

# False leaves it to what she says before Bodd comes
func issa():
 if not started: return false
 if talk_ready():
  var part=Say.TALKS[talks].map(func(text): return ["ISSA",text])
  begin(part,"talk")
 elif talks==Say.TALKS.size() and not told.has("other"):
  remember("other")
  solo("ISSA",Say.OTHER)
 elif not g.strider.relay: return false
 else:
  # At work she says something about it every other time
  if busy() and turn.WORK<=turn.ISSA: answer("ISSA",Say.ISSA_WORK,"WORK")
  else: answer("ISSA",Say.ISSA+(Say.ISSA_LATER if talks==Say.TALKS.size() else []),"ISSA")
 g.save_game()
 return true

func bodd():
 if home.cook.at_stove and turn.COOK<=turn.BODD: answer("BODD",Say.BODD_COOK,"COOK")
 else: answer("BODD",Say.BODD if bed_gap()<=APART else Say.BODD_APART,"BODD")
 g.save_game()

# ---- Left to themselves

func calm():
 if g.mode!="play" or g.message_time>0. or g.building or g.combat.dodging>0. or home.seven.lines or g.comfort.boss(): return false
 return not g.creatures.all.any(func(c): return (g.creatures.hunting(c) or g.creatures.life.menacing(c)) and c.position.distance_to(g.pos)<30.)

func busy(): return ["bench","forge","brick_forge"].any(home.residents.errands.at)

func fits(what):
 match what:
  "close": return bed_gap()<=APART
  "apart": return bed_gap()>APART
  "seven": return body("SEVEN")!=null
  "arrows": return home.residents.on_duty
  "kiln": return home.seven.kiln()!=null
  "missed": return missed
  "working": return busy()
  "cooking": return home.cook.at_stove
  "sunning": return home.seven.lying()
 return false

func in_earshot(joke):
 var shouted="apart" in joke.when
 var nearest=INF
 for it in joke.say:
  if it[0]=="MARA": continue
  var d=away(it[0])
  if d>(SHOUT if shouted and it[0]=="BODD" else EARSHOT): return false
  nearest=minf(nearest,d)
 return nearest<NEAR

func joke():
 var pick=null
 for it in Say.OVERHEARD:
  if not it.when.all(fits) or not in_earshot(it): continue
  if not told.has(it.id): return it
  if day()-told[it.id]>=AGAIN and it.id not in ["hello","always"] and (pick==null or told[it.id]<told[pick.id]): pick=it
 return pick

func remember(id): told[id]=day()

func notice():
 var near=away("ISSA")
 if near<25.:
  if g.elapsed-seen>g.Clock.DAY: missed=true
  seen=g.elapsed
 if wait>0. or not calm(): return
 if away("BODD")<NEAR and bed_gap()>APART and told.has("hello") and not told.has("own_house"):
  remember("own_house")
  return solo("BODD",Say.OWN_HOUSE)
 if near<NEAR:
  if missed:
   var both=Say.OVERHEARD.filter(func(it): return it.id=="late")[0]
   if both.when.all(fits) and in_earshot(both): overhear(both)
   else:
    missed=false
    solo("ISSA",Say.MISSED)
   return
  if g.combat.health<g.combat.max_health()*.45 and told.get("hurt",-1)!=day():
   remember("hurt")
   return solo("ISSA",Say.HURT)
  var worn=g.inventory.worn("Body")
  if worn in Say.WEAR and not told.has(worn):
   remember(worn)
   return solo("ISSA",Say.WEAR[worn])
 var now=day()*2+int(hour()>=EVENING)
 if now==slot: return
 var next=joke()
 if next==null: return
 slot=now
 overhear(next)

func overhear(it):
 remember(it.id)
 if it.id=="late":
  missed=false
  home.seven.missed=false
 begin(it.say,"joke")

func tick(dt):
 if not started:
  if home.cook.stage!=home.cook.HOME: return
  started=true
  seen=g.elapsed
 speaking=maxf(0.,speaking-dt)
 wait-=dt
 if speaker!="":
  # Somebody else has the channel, or you have walked off
  if home.seven.lines or (g.message_time>0. and g.message!=current) and overheard: drop()
  elif lines and overheard and cast.all(func(who): return away(who)>EARSHOT+4.): drop()
  elif lines and not overheard and away(speaker)>7.: drop()
  elif speaking<=0.:
   if lines.is_empty():
    drop()
    wait=QUIET
   elif overheard and g.mode=="play": go_on()
 else:
  look-=dt
  if look<=0.:
   look=.5
   notice()
 attend()

# ---- Looking at whoever is talking

func eyes(who):
 if not overheard or who not in cast: return null
 var other=speaker
 if who==speaker or speaker=="MARA":
  if cast.size()<2: return null
  other=cast[(cast.find(who)+1)%cast.size()]
 var it=body(other)
 # Shouted from another house, she looks at you instead
 if not it or it.position.distance_to(body(who).position)>EARSHOT: return null
 return it.position+Vector3.UP*(.35 if other=="SEVEN" and home.seven.lying() else EYES[other])

func attend(): home.issa.attend=eyes("ISSA")

# ---- Saves

func serialize():
 return {"talks":talks,"talk_day":talk_day,"seen":seen,"missed":missed,"told":told.duplicate(),"slot":slot,"turn":turn.duplicate()} if started else {}

func restore(data):
 drop()
 started=false
 talks=0
 talk_day=-1
 seen=g.elapsed
 missed=false
 told={}
 slot=-1
 wait=6.
 look=0.
 speaking=0.
 for who in turn: turn[who]=0
 if not data is Dictionary or data.is_empty(): return
 var number=func(key): return g.records.is_number(data.get(key))
 started=true
 if number.call("talks"): talks=clampi(int(data.talks),0,Say.TALKS.size())
 if number.call("talk_day"): talk_day=clampi(int(data.talk_day),-1,day())
 if number.call("seen"): seen=clampf(data.seen,0.,g.elapsed)
 if number.call("slot"): slot=clampi(int(data.slot),-1,day()*2+1)
 missed=data.get("missed")==true
 if data.get("told") is Dictionary:
  for id in data.told:
   if id is String and g.records.is_number(data.told[id]): told[id]=clampi(int(data.told[id]),0,day())
 if data.get("turn") is Dictionary:
  for who in turn:
   if g.records.is_number(data.turn.get(who)): turn[who]=clampi(int(data.turn[who]),0,9999)
