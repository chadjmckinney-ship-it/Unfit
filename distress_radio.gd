extends RefCounted
# Reception and encounters are separate. Anyone can find either site on foot.
var contacted={}
var found={}
var tuned=0
var received=0
var listening=0.
var bearing=""
var g

func setup(game): g=game
func layout(): return g.world.wilds.distress

func serialize():
 return {"sites":layout().serialize(),"contacted":contacted.keys(),"found":found.keys(),"tuned":tuned}

func restore(data):
 contacted.clear()
 found.clear()
 tuned=0
 listening=0.
 bearing=""
 if not data is Dictionary: return
 for key in ["contacted","found"]:
  if not data.get(key) is Array: continue
  for value in data[key]:
   if not g.records.is_number(value) or not layout().pods.has(int(value)): continue
   if key=="contacted": contacted[int(value)]=true
   else: found[int(value)]=true
 var choice=data.get("tuned",0)
 if g.records.is_number(choice) and available(int(choice)): tuned=int(choice)

func available(r):
 if not g.world.rescued or not layout().pods.has(r): return false
 if contacted.has(r) or found.has(r): return true
 if not g.trip.powered(): return false
 return r==1 or g.trip.discoveries.has(r)

func channels():
 var result=[]
 for r in range(1,5):
  if available(r): result.append(r)
 return result

func select(r):
 if not available(r): return
 tuned=r
 listening=0.
 bearing=""

func channel():
 if available(tuned): return tuned
 for r in channels():
  if not contacted.has(r): return r
 return 0

func listen():
 if not g.world.rescued: return
 if not g.trip.powered():
  g.say("The receiver needs the Strider’s long-range relay.",4.)
  return
 var r=channel()
 if r==0 or contacted.has(r):
  for candidate in channels():
   if not contacted.has(candidate):
    r=candidate
    break
 if r==0 or contacted.has(r):
  if g.scanner<=0.: g.say("No unanswered calls in range. Try listening in another biome.",5.)
  return
 received=r
 var d=layout().pods[r].p-g.trip.here()
 var strength="faint"
 if d.length()<180.: strength="strong"
 elif d.length()<850.: strength="clear"
 bearing=layout().bearing(d).to_upper()
 listening=g.elapsed+8.
 g.say("Distress band "+layout().BAND[r]+". A "+strength+" signal to the "+bearing.to_lower()+". Take another reading after you move.",5.)

func tick(dt):
 if dt<=0. or not layout().pods.has(1): return
 var p=layout().pods[1].p
 if p.distance_squared_to(g.trip.here())>100.*100.: return
 var wild=g.world.wilds
 var tile=wild.tiles.get(wild.cell(p))
 if tile and tile.has("bodd"): tile.bodd.tick(dt)

func by_bodd(rec):
 return not layout().bodd_away and not rec.keeper and rec.region==1 and g.trip.here().distance_to(rec.p+preload("res://bodd.gd").OFFSET)<2.9

func by_seven(rec):
 return not rec.keeper and rec.region==2 and not g.rescue.seven.rescued() and g.trip.here().distance_to(rec.p+g.rescue.seven.Pod.STAND)<2.9

func near():
 if not g.world.rescued: return {}
 var p=g.trip.here()
 var rec=layout().cells.get(g.world.wilds.cell(p))
 if rec and rec.region==1 and not rec.keeper and layout().bodd_away: return {}
 if rec and rec.region==2 and not rec.keeper and g.rescue.seven.rescued(): return {}
 if rec and (p.distance_to(rec.p)<(13. if rec.keeper else 4.6) or by_bodd(rec) or by_seven(rec)):
  if absf(g.pos.y-g.world.height(rec.p.x,rec.p.y))<5.: return rec
 return {}

func prompt():
 var rec=near()
 if not rec: return ""
 if g.rescue.cook.can_take(rec): return "E    Recover filter organ"
 if by_bodd(rec) and g.rescue.cook.stage==g.rescue.cook.READY: return "E    Fit respirator and escort Bodd"
 # Once you know whose ground it is, E there is hers
 if rec.keeper and rec.region==1 and (found.has(1) or g.mother.busy()): return ""
 # Nobody takes notes with him awake, or needs to once they have met him
 if rec.keeper and rec.region==2 and (found.has(2) or g.stormback.busy()): return ""
 if rec.region==2 and not rec.keeper: return g.rescue.seven.prompt()
 if rec.keeper: return "E    Inspect "+layout().KEEPERS[rec.region]+" territory"
 if by_bodd(rec) or contacted.has(rec.region): return "E    Talk to "+layout().SURVIVORS[rec.region]
 return "E    Answer shelter intercom"

func clue(r):
 var sites=layout()
 var target=sites.dens[r].p
 var diff=target-sites.pods[r].p
 var zone=g.world.wilds.zone_at(target)
 var location=g.world.Wilds.ZONES[r][zone]
 var span=diff.length()
 var range_text="under a kilometre" if span<1000. else "about %d km"%roundi(span/1000.)
 var direction=sites.bearing(diff)
 return "%s is in the %s, %s %s of my shelter. Look for %s."%[sites.KEEPERS[r],location,range_text,direction,sites.SIGNS[r]]

func interact():
 var rec=near()
 if not rec: return false
 if rec.keeper and prompt()=="": return false
 var r=rec.region
 if g.rescue.cook.can_take(rec):
  found[r]=true
  g.rescue.cook.collect()
 elif rec.keeper:
  found[r]=true
  g.say("I’ve logged the signs of "+layout().KEEPERS[r]+". This is its territory.",5.)
 elif by_bodd(rec) and g.rescue.cook.stage==g.rescue.cook.READY:
  contacted[r]=true
  g.rescue.cook.depart()
 elif r==2:
  contacted[r]=true
  g.rescue.seven.interact()
 else:
  var again=contacted.has(r)
  contacted[r]=true
  var source="ORRUN COOK" if by_bodd(rec) else "SHELTER INTERCOM"
  var line=known_line(r)
  if r==1:
   if again or found.has(r): line=g.rescue.cook.hint()
   else: line="I need her filter organ to breathe out there. "+line
  g.say(line,12.,layout().SURVIVORS[r].to_upper()+"   /   "+source)
 select(r)
 g.save_game()
 return true

func known_line(r):
 if found.has(r): return "You’ve seen "+layout().KEEPERS[r]+" too? "+layout().VOICE[r]
 return clue(r)

func draw_search(chart,h):
 var r=channel()
 if not contacted.has(r) or found.has(r): return
 var area=layout().area(r)
 var center=chart.screen(area.center)
 var size=area.radius*chart.scale_factor()
 if not chart.BOUNDS.grow(size).has_point(center): return
 chart.fill_disk(h,center,size,Color("ffbd651c"))
 for i in 24:
  var angle=i*TAU/24.
  chart.ring(h,center,size,angle,angle+.165,8,chart.GOLD,1.8)
 var p=center-Vector2(94,size+6)
 if chart.BOUNDS.encloses(Rect2(p-Vector2(0,16),Vector2(188,21))):
  h.draw_rect(Rect2(p-Vector2(0,16),Vector2(188,21)),chart.INK)
  h.txt(p,"KEEPER SEARCH AREA",14,chart.GOLD,h.mono,HORIZONTAL_ALIGNMENT_CENTER,188)

func journal(ui):
 var bands=channels()
 if not bands: return false
 var r=channel()
 if r==0: r=bands[0]
 ui.tag(751,129,"FIELD JOURNAL   /   DISTRESS RADIO",ui.ICE)
 for i in bands.size():
  var id=bands[i]
  var label=layout().SURVIVORS[id] if contacted.has(id) else layout().BAND[id]
  ui.button(Rect2(751+i*114,149,107,37),label,["distress",id],id==r)
 if contacted.has(r):
  ui.txt(751,231,layout().SURVIVORS[r],26,ui.TEXT,ui.hud.bold)
  ui.tag(751,262,"ORRUN COOK   /   TRANSCRIPT" if r==1 else "TIK GLASSMAKER   /   "+g.rescue.seven.status().to_upper() if r==2 else "SHELTER INTERCOM   /   TRANSCRIPT",ui.ICE)
  var entry=g.rescue.cook.hint() if r==1 and (found.has(1) or g.rescue.cook.stage>0) else g.rescue.seven.hint() if r==2 and found.has(2) else clue(r)
  ui.draw_multiline_string(ui.hud.regular,Vector2(751,303),entry,HORIZONTAL_ALIGNMENT_LEFT,437,18,5,ui.TEXT)
  if r==1 and g.rescue.cook.stage>0: ui.txt(751,453,g.rescue.cook.status(),17,ui.GOLD)
  elif found.has(r): ui.txt(751,453,"Keeper territory found",17,ui.GOLD)
  else: ui.button(Rect2(751,417,437,43),"View search area on map",["search_area",r],true)
 else:
  ui.txt(751,231,layout().BAND[r]+" band",26,ui.TEXT,ui.hud.bold)
  ui.tag(751,262,"UNANSWERED DISTRESS CALL",ui.GOLD)
  var hint="Press Q outside to sample the signal. Move and compare bearings. Look for the amber mast and the lights of a sealed shelter."
  if r==2: hint="Press Q outside to sample the signal. Move and compare bearings. Look for an amber lamp and six glass chimes under a big spire."
  if not g.trip.powered(): hint="Recover the long-range relay for a bearing. A shelter can also be found on foot."
  ui.draw_multiline_string(ui.hud.regular,Vector2(751,303),g.bindings.instructions(hint),HORIZONTAL_ALIGNMENT_LEFT,430,18,5,ui.TEXT)
  if found.has(r): ui.txt(751,453,layout().KEEPERS[r]+" territory found",17,ui.GOLD)
 ui.tag(751,505,"EMERGENCY OVERDRIVE",ui.ICE)
 if g.trip.powered():
  ui.txt(751,537,g.bindings.label("drive")+"    3 minutes of speed, one day to recharge.",17,ui.TEXT)
  ui.txt(751,563,"Attacking or blocking ends it early.",17,ui.DIM)
 else:
  ui.txt(751,537,"Recover the Strider’s relay to restore power.",17,ui.DIM)
 ui.tag(751,608,"RELAY ONLINE" if g.trip.powered() else "RELAY OFFLINE",ui.ICE)
 ui.txt(751,639,"New regions can bring new calls into range.",16,ui.DIM)
 return true
