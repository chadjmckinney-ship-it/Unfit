extends CanvasLayer
# Resting until morning: the evening fades to black, the night goes by, and morning fades back in.
# The world stands still on the way down. You have your hands back as soon as the light starts to return.
const DOWN=1.5
const DARK=1.7
const UP=2.4
# What MARA says as you open your eyes. One a day, in turn, so none comes round again for weeks
const MORNINGS=[
 "Good morning. You are still alive. I have stopped being surprised, but I do still log it.",
 "You snore at sixty-one decibels. I believe two predators reconsidered.",
 "Eight hours unconscious on a planet that wants you dead. Your species calls this self-care.",
 "Sleep complete. Nothing ate you. We are calling that a good night.",
 "You talked in your sleep. You were arguing with a bear. You were winning.",
 "Sunrise. Today’s forecast is hostile, with a chance of lunch.",
 "I kept watch all night. You drooled. We all have our duties.",
 "Rise and shine. I have read that this phrase makes humans angry. Confirmed.",
 "Your vital signs are normal. For a human, that is already alarming.",
 "Good news: you slept well. Bad news: you woke up here.",
 "I calculated the odds of you seeing this sunrise. Then I deleted them. You never listen anyway.",
 "The wildlife went quiet around midnight. I believe they could smell you.",
 "The survey still says nobody can live here. You have bed hair. One of you is wrong.",
 "Day %d. The survey board gave you one. I have started sending them postcards.",
 "Most species wake slowly, somewhere safe, with a nutritionist. You have a pointed stick and an attitude."]
var g
var clock=-1.
var turned=false
var shade=ColorRect.new()
var words=Label.new()
var under=Label.new()

func setup(game):
 g=game
 layer=90
 visible=false
 shade.color=Color("02060b")
 shade.set_anchors_preset(Control.PRESET_FULL_RECT)
 shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(shade)
 for l in [[words,.46,44,"f3e2c2",g.hud.bold],[under,.55,18,"9fb6bf",g.hud.regular]]:
  l[0].set_anchors_preset(Control.PRESET_FULL_RECT)
  l[0].anchor_top=l[1]
  l[0].anchor_bottom=l[1]
  l[0].grow_vertical=Control.GROW_DIRECTION_BOTH
  l[0].horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  l[0].mouse_filter=Control.MOUSE_FILTER_IGNORE
  l[0].add_theme_font_override("font",l[4])
  l[0].add_theme_color_override("font_color",Color(l[3]))
  l[0].set_meta("size",l[2])
  add_child(l[0])
 set_process(false)

func morning():
 var day=int(g.elapsed/g.Clock.DAY)
 if day<=1: return "Morning. Your shelter held through the cold. Reeds and capfruit have regrown in the basin."
 var lines=MORNINGS.duplicate()
 if g.world.rescued: lines.append("Issa asked me if you always sleep like that. I said yes. I said it with concern.")
 if g.creatures.all.any(func(c): return c.pet): lines.append("One of your animals watched you sleep. I am choosing to call it affection.")
 # Steps of seven go through all of them before any repeats, whichever of 15, 16 or 17 there are
 var line=lines[(day*7)%lines.size()]
 return line%(day+1) if line.contains("%d") else line

func busy(): return clock>=0.

func begin():
 if busy(): return
 clock=0.
 turned=false
 g.mode="rest"
 g.building=false
 g.builder.set_ghost_visible(false)
 g.beam.visible=false
 g.harvest_progress=0.
 g.combat.cancel_draw()
 g.combat.blocking=false
 for l in [words,under]: l.add_theme_font_size_override("font_size",roundi(l.get_meta("size")*g.get_viewport().get_visible_rect().size.y/720.))
 visible=true
 set_process(true)
 paint()

func _process(delta): tick(minf(delta,.1))

func tick(dt):
 clock+=dt
 if not turned and clock>=DOWN+DARK*.35:
  turned=true
  g.pass_night()
  words.text="Day %d"%(1+int(g.elapsed/g.Clock.DAY))
  under.text="First light"
  if g.comfort.rested(): under.text+="    /    Comfort %d of %d    /    Rested +%s"%[g.comfort.score,g.comfort.FULL,g.comfort.percent_text()]
  # The new sky, the wildlife and the reeds are all in place before anything can be seen
  g.climate(0.)
 if turned and g.mode=="rest" and clock>=DOWN+DARK: g.mode="play"
 if clock>=DOWN+DARK+UP: done()
 else: paint()

# How black it is
func dark():
 if clock<DOWN: return smoothstep(0.,DOWN,clock)
 return 1.-smoothstep(DOWN+DARK,DOWN+DARK+UP,clock)

func paint():
 var a=dark()
 shade.modulate.a=a
 var shown=smoothstep(DOWN+DARK*.38,DOWN+DARK*.65,clock)*(1.-smoothstep(DOWN+DARK,DOWN+DARK+UP*.4,clock))
 words.modulate.a=shown
 under.modulate.a=shown
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,1.-a)))

func done():
 clock=-1.
 visible=false
 set_process(false)
 AudioServer.set_bus_volume_db(0,0.)

# Leaving part way through must not leave the next landing silent
func _exit_tree(): AudioServer.set_bus_volume_db(0,0.)
