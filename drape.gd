extends RefCounted
# The Drape: a flat, soft hunter that hangs under the low side caps of the Cinder Canopy with its threads among the amber
# strands. The wind moves every strand up there but its own. Walk beneath it and it rustles, comes down on your head and
# closes. Tear it off and it is helpless on the ground, but what it put in you goes on working. Its gland is the cure.
# capwood_life.gd (life) runs this with the rest of the forest; h is creatures.gd, g is landing.gd.

const Forms=preload("res://capwood_mesh.gd")
const HP=45.
# How many hang about in the forest round you, by day and after dark
const HANGING=2
const HANGING_DARK=4
# Clear of the cap, so none of it shows through
const GAP=.13
const APART=26.
const AGAIN=420.
# How high over the ground it will hang, and how far off to the side it notices you
const LOW=4.
const HIGH=8.6
const FEELS=4.3
const RUSTLE=.5
# Coming down: how fast it falls, how fast it can slide sideways after you, and how near the end it stops steering
const FALL=7.2
const GLIDE=6.
const COMMITS=1.1
const CATCH=1.15
# Over your head: health a second, how often you feel it, how many pulls it takes, and how much it slows you
const SQUEEZE=10.
const EVERY=.5
const PULLS=3
const PULL_GAP=.26
const DRAG=.55
# Venom: health a second, and for how long. Armor doesn't stop it. Somewhere warm it burns off this much faster
const VENOM=1.25
const LASTS=60.
const WARM=3.
# On the ground: how long it is helpless after you throw it, or after a stone brings it down
const FLOPS=4.
const FLOORED=6.
const CRAWL=2.6
const CLIMB=3.4
const SULKS=14.
# How far over your feet its middle sits when it is on you
const CROWN=1.98
const FIGHTING=["rustle","drop","wrap","falls","stagger"]
const UP=["hang","rustle","drop","climb","falls"]

var life:
 get: return h.life
var h
var g
var rng
var wait=0.
var forms=Forms.new()
# Its threads and gills over your eyes, 0 to 1, for the screen
var dark=0.

func setup(forest):
 h=forest.h
 g=forest.g
 rng=forest.rng
 forms.wet=false
 forms.far=false
 forms.phase=2.31+.71

func all(): return h.all.filter(func(c): return c.kind=="drape" and not c.state in ["dead","gone"])
# Met one yet, one way or another
func met(): return ["wrapped","missed","down","drape"].any(func(id): return life.told.has(id))
func up(but=null): return h.all.any(func(c): return c.kind=="drape" and not is_same(c,but) and c.state in FIGHTING)
# The one that is on you, if any
func rider():
 for c in h.all:
  if c.kind=="drape" and c.state=="wrap": return c
 return null
func drag(): return DRAG if rider() else 1.

func tick(dt):
 wait-=dt
 if life.ready() and wait<=0.:
  wait=2.
  if all().size()<(HANGING_DARK if g.elapsed-floorf(g.elapsed/h.Clock.DAY)*h.Clock.DAY>=h.DUSK else HANGING) and arrive(): life.breath=.25
 dark=move_toward(dark,1. if rider() else 0.,dt*(7. if rider() else 2.6))

# ---- up there ----

# Where the underside of a tree's low side cap is, at t of the way out from its middle and a round it
func under(tree,t,a):
 var d=forms.radial(forms.phase+1.)
 var q=forms.rim(t,a,forms.phase+2.1)
 q.y+=lerpf(-.042,.052,(t-.32)/.30) if t<.62 else lerpf(.052,.036,(t-.62)/.29)
 return tree.pos+tree.pose.basis*(d*5.6+Vector3.UP*7.+q*4.7)
func fits(tree):
 # Only the red forest's lower caps, and only the trees that have one
 return not tree.taken and tree.variant==1 and tree.pose.basis.y.length()*7.<HIGH+2.
func nest(tree,a):
 var p=under(tree,.60,a)
 var land=g.world.height(p.x,p.z)
 var over=p.y-land
 if over<LOW or over>HIGH: return null
 return {"at":Vector3(p.x,land,p.z),"over":over,"a":a,"tree":tree}
# Low over open ground, near where you are going, and best of all over something you would stop to pick up
func arrive():
 var best=null
 var least=INF
 for tile in g.world.wilds.tiles.values():
  for tree in tile.trees:
   if not fits(tree): continue
   var off=tree.pos-g.pos
   off.y=0.
   var d=off.length()
   if d<34. or d>105. or not life.handy(off): continue
   var side=absf(off.dot(h.flat(life.drifting).cross(Vector3.UP))) if life.drifting.length()>2. else d*.3
   side+=rng.randf()*9.
   if side>=least: continue
   var spot=nest(tree,rng.randf()*TAU)
   if spot==null or not open(spot.at): continue
   least=side
   best=spot
 if best==null: return false
 hang(best)
 return true
func open(p):
 var f=life.field(p)
 if f.x<.6 or f.y>.42 or not life.allowed(p,"drape") or not h.clear_at(p,.9): return false
 if h.all.any(func(c): return c.kind in ["drape","hushcap"] and c.state!="gone" and c.position.distance_to(p)<(APART if c.kind=="drape" else 9.)): return false
 if life.cleared.any(func(e): return e[0]=="drape" and e[3]>g.elapsed and Vector2(e[1]-p.x,e[2]-p.z).length()<APART): return false
 return not g.builder.pieces.any(func(b): return Vector2(b.pos.x-p.x,b.pos.z-p.z).length()<12.)
func hang(spot):
 var c=life.spawn("drape",spot.at)
 c.home=spot
 settle_in(c)
 return c
func settle_in(c):
 var b=c.beast
 c.state="hang"
 c.position=Vector3(c.home.at.x,h.floor_at(c.home.at),c.home.at.z)
 c.high=c.home.at.y+c.home.over-GAP
 c.slot=0
 c.sure=false
 b.display=0.
 b.hung=1.
 b.spread=0.
 b.down=0.
 b.fuss=0.
 b.line=1.
 # Each edge follows the cap over it
 for i in 8:
  var out=(c.global_basis*Vector3(cos(TAU*i/8.),0,sin(TAU*i/8.))).normalized()
  var here=c.home.at+out*1.05
  b.lay[i]=clampf(atan2(ceiling(c.home.tree,here,c.high+GAP)-c.high-GAP,1.05),-.5,.5)
 set_height(c)
# The height of that cap over any point near it, by walking in on it: the cap is drawn round its middle, not over a grid
func ceiling(tree,p,otherwise):
 var mid=tree.pos+tree.pose.basis*(forms.radial(forms.phase+1.)*5.6)
 var q=tree.pose.basis.inverse()*(Vector3(p.x,mid.y,p.z)-mid)
 var a=atan2(q.z,q.x)
 var t=.6
 for i in 5:
  var e=forms.rim(t,a,forms.phase+2.1)
  var r=Vector2(e.x,e.z).length()
  t=clampf(t*Vector2(q.x,q.z).length()/4.7/maxf(r,.05),.33,.99)
 var top=under(tree,t,a)
 return top.y if Vector2(top.x-p.x,top.z-p.z).length()<.9 else otherwise

# ---- what it does ----

func run(c,dt):
 var to=g.pos-c.position
 to.y=0.
 var d=to.length()
 if d>life.FAR_OFF or (c.state=="hang" and life.left_behind(c.position)):
  c.state="gone"
  return
 # Cut down its tree and it comes down with it
 if c.state in ["hang","rustle"] and c.home.tree.taken: shot(c)
 match c.state:
  "hang":
   c.hp=minf(c.max_hp,c.hp+dt)
   c.heard+=dt
   if g.scanner>0. and d<g.scan_range() and d<34. and c.heard>12.:
    c.heard=0.
    if not life.say("above","Something is hanging in the caps, "+h.bearing(c.position)+". It is the only thing up there the wind is not moving.",8.): g.say("Something hangs in the caps, "+h.bearing(c.position)+".",4.,"SUIT   /   SCAN")
   if c.rest<=0. and d<FEELS and wants(c):
    c.state="rustle"
    c.t=RUSTLE
    c.calls.call_out("rustle")
  "rustle":
   if c.t<=0.:
    if life.haven():
     settle_in(c)
     c.rest=6.
     return
    c.state="drop"
    c.calls.call_out("whoosh")
    c.goal=Vector3.ZERO
    c.wind=0.
  "drop": drop(c,to,d,dt)
  "wrap": smother(c)
  "falls":
   c.wind=minf(12.,c.wind+14.*dt)
   c.high-=c.wind*dt
   if c.high<=c.position.y+.2: flop(c,c.left)
  "stagger":
   c.high=c.position.y
   if c.t<=0.:
    c.state="crawl"
    c.t=16.
  "crawl": crawl(c,dt)
  "climb": climb(c,dt)
# Not through a roof, not over a wall, and not while something else has hold of you
func wants(c):
 if life.haven() or life.brawl(c) or g.building or g.shelter.roof or g.strider.engaged(): return false
 return g.pos.y<c.high-2.6 and h.ray(g.pos+Vector3.UP*1.9,Vector3(g.pos.x,c.high-.5,g.pos.z),3).is_empty()
func drop(c,to,d,dt):
 c.wind=minf(FALL,c.wind+17.*dt)
 c.high-=c.wind*dt
 var over=c.high-(g.pos.y+CROWN)
 # It slides after you like a sheet of paper, until it is nearly there
 if over>COMMITS: c.goal=c.goal.lerp(h.flat(to)*minf(GLIDE,d*9.),1.-exp(-dt*9.))
 var next=c.position+c.goal*dt
 if h.clear_at(next,.35): c.position=Vector3(next.x,c.position.y,next.z)
 if over<=.1 and not c.struck:
  c.struck=true
  if d<CATCH and over>-.9:
   caught(c)
   return
 if c.high<=c.position.y+.2:
  life.say("missed","It missed. I would not leave it lying there.",4.)
  flop(c,FLOPS)
func caught(c):
 var f=g.combat
 if f.dodging>0.: return
 # Anything held up over your head will do
 if f.blocking and g.stamina>=f.block_cost():
  g.stamina-=f.block_cost()
  f.since_hit=0.
  f.kick=Vector3(-.05,0,0)
  h.sound("block")
  throw(c)
  return
 c.state="wrap"
 c.t=.12
 c.slot=0
 c.rest=.15
 c.calls.call_out("wrap")
 f.kick=Vector3(.09,0,.05)
 f.cancel_draw()
 f.strike=-1.
 g.trip.end_drive()
 life.say("wrapped","It is on your face! Pull it off! Pull it OFF!",4.)
func smother(c):
 c.position=Vector3(g.pos.x,c.position.y,g.pos.z)
 c.high=g.pos.y+CROWN
 if c.t>0.: return
 c.t+=EVERY
 c.calls.call_out("bite")
 g.combat.poison(LASTS)
 g.combat.kick+=Vector3(rng.randf_range(-.02,.03),0,rng.randf_range(-.035,.035))
 g.combat.sap(SQUEEZE*EVERY)
# A pull at it: Space, a dodge or a thrust. The third has it off
func pull():
 var c=rider()
 if c==null: return false
 if c.rest>0.: return true
 c.rest=PULL_GAP
 c.slot+=1
 g.combat.kick+=Vector3(.05,0,.10*(1. if c.slot%2 else -1.))
 c.calls.call_out("tear")
 if c.slot>=PULLS:
  throw(c)
  life.say("venom","It put something in you, and it is still working. Its own gland makes the cure. Cut it open. Quickly.",8.)
 return true
func throw(c):
 var way=g.aim
 c.position=Vector3(g.pos.x+way.x*.7,c.position.y,g.pos.z+way.z*.7)
 c.high=g.pos.y+1.5
 c.state="falls"
 c.wind=1.
 c.left=FLOPS
 c.push=way*7.5
 c.beast.shown=.55
func flop(c,secs):
 c.high=c.position.y
 c.state="stagger"
 c.t=secs
 c.calls.call_out("flop")
# Back to a trunk, up it, and along to the cap it came from
func crawl(c,dt):
 c.high=c.position.y
 var tree=c.home.tree
 var foot=tree.pos-c.position
 foot.y=0.
 if tree.taken:
  h.turn(c,h.flat(c.position-g.pos),dt,4.)
  h.go(c,h.steer(c,c.dir,2.),CRAWL,dt)
  if c.t<=0. and c.position.distance_to(g.pos)>26.: c.state="gone"
  return
 if foot.length()<1.61*tree.scale+1.:
  c.state="climb"
  c.t=20.
  return
 var way=life.trails.way(c,tree.pos,.5,dt)
 h.turn(c,way,dt,5.)
 h.go(c,way,CRAWL,dt)
 if c.t<-12.: c.state="gone" if c.position.distance_to(g.pos)>26. else "crawl"
func climb(c,dt):
 var top=c.home.at.y+c.home.over-GAP
 if c.high<top-.6:
  c.high+=CLIMB*dt
  # Belly to the bark, over the swell of the roots and in against the trunk
  var tree=c.home.tree
  var out=c.position-tree.pos
  out.y=0.
  out=h.flat(out)
  h.turn(c,-out,dt,9.)
  var hold=tree.pos+out*(lerpf(1.61,.72,smoothstep(0.,2.6,c.high-c.position.y))*tree.scale+.25)
  c.position.x=lerpf(c.position.x,hold.x,1.-exp(-dt*6.))
  c.position.z=lerpf(c.position.z,hold.z,1.-exp(-dt*6.))
  return
 # Along under the cap to its place
 var off=c.home.at-c.position
 off.y=0.
 if off.length()<.25:
  settle_in(c)
  c.rest=SULKS
  return
 var step=h.flat(off)*minf(CLIMB*dt,off.length())
 c.position+=Vector3(step.x,0,step.z)
 c.high=lerpf(c.high,top,1.-exp(-dt*3.))

# A stone or an arrow while it is up there
func shot(c):
 c.state="falls"
 c.wind=0.
 c.left=FLOORED
 c.push=Vector3.ZERO
 c.calls.call_out("tear")
func struck(c):
 if c.state in ["hang","rustle","drop","climb"]:
  shot(c)
  life.say("down","That was not an amber strand. It is on the ground now, and it does not like it there.",5.)
func died(c):
 life.clear_out(c,AGAIN)
 if not life.say("drape","Drape down. Hold E to cut out its gland. I have amended the survey. The entry reads, in full: do not look up.",7.): g.say("Drape down. Hold E to cut out its gland.",4.,"SUIT   /   MOTION")
 g.save_game()
# Not while it is on you: there is nothing to aim at but yourself
func pulls_left(): return PULLS-rider().slot if rider() else 0
func untouchable(c): return c.state=="wrap"

func prompt(c): return "HOLD E    "+("Cut out the venom gland" if c.cuts==0 else "Take the spore leather")
func reward(c):
 if c.cuts==1:
  g.inventory.give("antivenom",1)
  g.inventory.keep_handy("antivenom")
  var key=g.inventory.hotbar.find("antivenom")
  if not life.say("gland","Antivenom +1. "+("It is on %s. "%g.inventory.key_label(key) if key>=0 else "")+"I can copy it, too: 3 amber resin and 2 Glowcaps, at any heater. Make some before you need it.",8.): g.say("Antivenom +1",3.,"SUIT   /   PACK")
  return
 c.life=60.
 var n=1 if c.ragged else 2
 g.inventory.give("spore_leather",n)
 g.say("Spore leather +%d"%n+("    /    Torn up by sling stones" if c.ragged else ""),3.,"SUIT   /   PACK")

# ---- the look of it ----

func pose(c,dt):
 var b=c.beast
 b.hung=1. if c.state in ["hang","rustle"] else 0.
 b.spread=1. if c.state in ["drop","falls"] else 0.
 b.down=1. if c.state in ["stagger","crawl"] else 0.
 b.display=1. if c.state=="wrap" else 0.
 b.fuss={"rustle":1.,"wrap":1.,"stagger":1.,"crawl":.7,"climb":.6}.get(c.state,0.)
 b.line=move_toward(b.line,.12 if c.state in ["drop","wrap","falls"] else 1.,dt*5.)
 # It comes at you face first
 if c.state=="drop" and c.high-(g.pos.y+CROWN)<1.6: b.display=.35
 set_height(c)
 var tip=Vector3.ZERO
 var shake=Vector3.ZERO
 match c.state:
  "rustle": shake=Vector3(sin(c.since*71.),0,sin(c.since*57.))*.025
  "drop","falls": tip=Vector3(.12*sin(c.since*5.),0,.16*sin(c.since*6.3))
  "wrap": shake=Vector3(sin(c.since*31.)*.02,sin(c.since*23.)*.025,sin(c.since*27.)*.02)
  "climb": tip=Vector3(1.25*(1.-smoothstep(c.home.at.y+c.home.over-2.4,c.home.at.y+c.home.over-.7,c.high)),0,0)
 c.rig.rotation=c.rig.rotation.lerp(tip,1.-exp(-dt*9.))
 c.rig.rotation.z+=sin(c.knock*15.)*.10*c.knock
 c.rig.position.x=shake.x
 c.rig.position.z=shake.z
 c.rig.position.y+=shake.y
 b.follow(c,dt,{"wrap":.6+.4*sin(c.since*13.),"stagger":.5+.5*sin(c.since*17.),"rustle":.5,"drop":1.}.get(c.state,0.))
 c.calls.position.y=c.high-c.position.y
# Its middle rides .2 m under where it holds on, so on the ground it is let down that far
func set_height(c): c.rig.position.y=c.high-c.position.y+(.30 if c.state in ["stagger","crawl","dead"] else 0.)
func slump(c,amount):
 var b=c.beast
 b.down=1.
 b.hung=0.
 b.spread=0.
 b.fuss=0.
 b.display=0.
 b.line=1.
 var over=c.rig.position.y
 c.high=c.position.y
 c.rig.rotation=c.rig.rotation.lerp(Vector3.ZERO,minf(1.,amount*2.))
 c.rig.position=Vector3(0,move_toward(over,.24,amount*1.6),0)
 if amount>=1.:
  b.laid=1.
  b.held=0.
