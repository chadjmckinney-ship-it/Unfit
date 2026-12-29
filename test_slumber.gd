extends RefCounted
# Resting fades out, turns the day in the dark, and gives you your hands back as morning fades in.
func run(g):
 var s=g.slumber
 var D=g.Clock.DAY
 assert(g.save_game())
 var original=g.records.read_slot(g.save_path)
 g.mode="play"
 g.elapsed=D*3.+g.Clock.SUNSET+20.
 g.warmth=40.
 g.creatures.clear_wild()
 g.creatures.spawn("grimmaw",g.pos+Vector3.FORWARD*20.)
 var evening=g.elapsed
 s.begin()
 s.set_process(false)
 assert(s.busy() and g.mode=="rest" and s.visible and s.shade.modulate.a==0.)
 # Nothing you press interrupts it, and pressing rest again changes nothing
 for code in [KEY_ESCAPE,KEY_TAB,KEY_M,KEY_R,KEY_E]:
  var e=InputEventKey.new()
  e.keycode=code
  e.physical_keycode=code
  e.pressed=true
  g._unhandled_input(e) if g.has_method("_unhandled_input") else g._input(e)
 assert(g.mode=="rest" and g.elapsed==evening)
 var last=-1.
 var time=0.
 var seen_black=false
 var back=-1.
 while s.busy():
  var a=s.shade.modulate.a
  if time<s.DOWN: assert(a>=last and g.elapsed==evening)
  # The day only ever turns while it is fully black. Your own animals are still there; the wild ones have moved on
  if g.elapsed!=evening and not seen_black:
   seen_black=true
   assert(a==1. and g.elapsed==D*4. and g.warmth==100. and g.creatures.all.all(func(c): return c.pet) and s.words.text=="Day 5")
  if g.mode=="play" and back<0.:
   back=time
   assert(a>.98)
  last=a
  s.tick(1./60.)
  time+=1./60.
  assert(time<8.)
 assert(seen_black and absf(back-(s.DOWN+s.DARK))<.04 and g.mode=="play" and not s.visible and AudioServer.get_bus_volume_db(0)==0.)
 # Going to the menu as morning comes up is not undone by the end of the fade
 g.elapsed=D*4.+g.Clock.SUNSET+20.
 s.begin()
 s.set_process(false)
 while g.mode=="rest": s.tick(1./60.)
 g.mode="pause"
 while s.busy(): s.tick(1./60.)
 assert(g.mode=="pause")
 # MARA has something else to say every morning
 var held=g.elapsed
 var pool=s.MORNINGS.size()+int(g.world.rescued)+int(g.creatures.all.any(func(c): return c.pet))
 var said={}
 for day in range(2,2+pool):
  g.elapsed=D*day
  var line=s.morning()
  assert(not said.has(line) and not line.contains("%"),str(line))
  said[line]=true
 g.elapsed=D
 assert(s.morning().contains("regrown"))
 g.elapsed=held
 g.mode="play"
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 print("PASS Rest: fades to black, the day turns unseen, control comes back with the light, keys can't break it")
