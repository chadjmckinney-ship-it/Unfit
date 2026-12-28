extends RefCounted
# What beating Old Mother Cap is worth. The first heart amber comes out with Bodd's filter, whatever you decide after that.
# Spare her and she grows another piece every few days for as long as you like, and it waits for you. Kill her and you cut
# all of it out at once, with what her bark and roots are worth, and that is the last there will ever be.
const FIRST=2
const DAYS=3
const MORE=4
const CUTS=[{"heart_amber":MORE,"resin":12},{"cinderwood":15,"mycelium_fiber":10},{"cinderwood":15,"mycelium_fiber":10}]
const NAMES={"heart_amber":"Heart amber","resin":"Amber resin","cinderwood":"Cinderwood","mycelium_fiber":"Mycelium fiber"}
# Living in her breath changes you: Capwood food lasts half as long again, and spores build up a quarter slower
const LONGER=1.5
const RESIST=.25
const CUT_TIME=6.
const Lump=preload("res://living_filter.gd")
var m
var g
var given=false
# The day the piece now growing was started
var since=0
var cuts=0
var left=0.
var known=false
var wait=0.
var lumps=[]

func setup(mother):
 m=mother
 g=m.g
func today(): return int(g.elapsed/g.Clock.DAY)
func reset():
 given=false
 since=0
 cuts=0
 left=0.
 known=false
 wait=0.
 clear()
func clear():
 for l in lumps:
  if is_instance_valid(l): l.queue_free()
 lumps.clear()

# With the filter organ
func first():
 if given: return
 given=true
 g.inventory.give("heart_amber",FIRST)
func spared():
 since=today()
func grown(): return maxi(0,(today()-since)/DAYS)
func ripe(): return (0 if given else FIRST)+grown() if m.spared else 0

func near(): return m.by_heart(5.)
func prompt():
 if g.rescue.cook.stage==g.rescue.cook.FILTER or not near(): return ""
 if m.state=="dead": return ["HOLD E    Cut out the heart amber","HOLD E    Strip her bark and roots","HOLD E    Strip her bark and roots",""][cuts]
 if m.state!="sated": return ""
 var n=ripe()
 if n>0: return "E    Take the heart amber    +%d"%n
 var days=since+DAYS-today()
 return "Heart amber growing    /    "+("ready tomorrow" if days==1 else "%d days"%days)
func take():
 var n=ripe()
 if n==0: return
 since+=grown()*DAYS
 given=true
 g.inventory.give("heart_amber",n)
 g.creatures.sound("thud")
 g.say("Heart amber +%d    /    She grows another every %d days"%[n,DAYS],3.5,"SUIT   /   PACK")
 g.save_game()

func work_at(): return m.chambers()[0][0]+Vector3.DOWN*(.0 if cuts==0 else .9)
func work(dt,holding):
 if not holding or m.state!="dead" or not is_instance_valid(m.body) or cuts>=CUTS.size() or g.building or prompt()=="": return false
 left+=dt*(1.45 if g.has_gear("cutter_mk2") else 1.)/CUT_TIME
 if left<1.: return true
 left=0.
 var got=CUTS[cuts].duplicate()
 if not given: got.heart_amber+=FIRST
 given=true
 cuts+=1
 var words=[]
 for id in got:
  g.inventory.give(id,got[id])
  words.append(NAMES[id]+" +"+str(got[id]))
 g.say("    /    ".join(words),4.,"SUIT   /   PACK")
 if cuts==CUTS.size(): g.say("That is everything she had. Nothing will grow back.",5.)
 g.save_game()
 return true

func tick(dt):
 if not m.won or known or not given: return
 wait+=dt
 if wait<9. or g.message_time>0.: return
 known=true
 g.say("You have been breathing her spores for several minutes. An Orrun would be dead. Your body has decided they are nutritious. Food from this forest will last you half as long again.",9.)
# The pieces waiting for you, on the ground at her feet, and how much of her is left
func show():
 var body=m.body
 body.hollow=move_toward(body.hollow,1. if m.killed and cuts>0 else 0.,.03)
 body.bare=[0.,0.,.5,1.][cuts] if m.killed else 0.
 var n=mini(3,ripe()) if m.state=="sated" else 0
 if lumps.size()==n: return
 clear()
 for i in n:
  var l=Lump.lump()
  m.add_child(l)
  l.set_instance_shader_parameter("alive",1.9)
  var at=m.w.to_local(body.to_global(Vector3([.0,.115,-.10][i],0.,[-.93,-.90,-.99][i])))
  at.y=m.ground.height(at.x,at.z)
  l.position=at
  l.rotation=Vector3(.12*i,1.9*i,.2-.1*i)
  l.scale=Vector3.ONE*[1.5,1.15,1.3][i]
  lumps.append(l)

func serialize(d): d.merge({"given":given,"since":since,"cuts":cuts,"known":known})
func deserialize(d):
 reset()
 given=m.won and m.yes(d,"given")
 known=given and m.yes(d,"known")
 # Beaten before there was anything to give: it starts growing now
 since=today()
 if g.records.is_number(d.get("since")): since=clampi(int(d.since),0,today())
 if m.killed and g.records.is_number(d.get("cuts")): cuts=clampi(int(d.cuts),0,CUTS.size())
