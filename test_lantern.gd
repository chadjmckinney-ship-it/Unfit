extends RefCounted
const Probes=preload("res://test_collision.gd")

static func run(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 # Past the crash tether, at her pod, before anyone has met her
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.rescue.restore({"stage":g.rescue.SAFE,"home":[-7.,0.,-3.]})
 g.begin()
 g.elapsed=300.
 var wild=g.world.wilds
 g.set_player_pos(g.world.ground(wild.distress.pods[2].p.x,wild.distress.pods[2].p.y+6.))
 var p=wild.distress.pods[2].p
 var saved=wild.distress.serialize()
 var site=wild.tiles[wild.cell(p)].encounter
 var unit=site.get_node("SevenLantern")
 var weather=wild.flats.weather
 while not wild.pending.is_empty(): await g.get_tree().process_frame
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 assert(g.world.wilds.index_at(p)==2 and wild.distress.BAND[2]=="Indigo")
 assert(unit.player.is_playing() and unit.voices.size()==6)
 var streams={}
 var starts=[]
 for voice in unit.voices:
  var stream=voice.stream
  assert(stream.mix_rate==48000 and not stream.stereo and stream.get_length()>2.)
  assert(voice.max_distance>=60. and voice.get_parent().get_node("Swing"))
  streams[stream.resource_path]=true
  starts.append(voice.get_parent().quaternion)
 assert(streams.size()==6)
 var heard={}
 for j in 600:
  unit.tick(.05,.13,0.,.72)
  if unit.previous>=0: heard[unit.previous]=true
 assert(heard.size()==6)
 var calm=unit.breeze
 var hits=0
 var prior=unit.previous
 for j in 80:
  unit.tick(.05,.67,1.,.72)
  if prior!=unit.previous: hits+=1
  prior=unit.previous
 assert(unit.breeze>calm+.5 and hits>=5)
 for i in 6:
  assert(starts[i].angle_to(unit.voices[i].get_parent().quaternion)>.002)
 unit.tick(.05,.6,1.,0.)
 assert(unit.voices.all(func(voice):return not voice.playing))
 print("PASS Six positional strikes, independent animation, storm response, ambient mute")
 await g.get_tree().physics_frame
 Probes.lantern_probes(g,site)
 # Walk straight up the approach with the actual 1.8 m player capsule.
 g.set_player_pos(g.world.ground(p.x,p.y+4.4)+Vector3.UP*.035)
 for i in 54:
  await g.get_tree().physics_frame
  g.move_player(1./60.,Vector3.FORWARD,false)
 var end=site.to_local(g.player.global_position)
 print("Walk ended at ",end)
 assert(end.z>1.77 and end.z<2.43 and end.y>.09 and end.y<.27)
 print("PASS Player reaches the step, stopping outside the hatch")
 # Find an actual patch of terrain shaded by the translucent hook, not the hull.
 g.elapsed=2.*g.Clock.DAY+620.
 var shade=false
 var sun=g.world.sun.global_basis.z
 for ix in range(-12,8):
  for iz in range(-14,0):
   var q=Vector3(.5*ix,0.,.5*iz)
   var hit=Probes.ray(g,site.to_global(q+Vector3.UP*1.44),sun*32.,1)
   if hit.get("collider")!=site.get_child(0) or site.to_local(hit.position).y<5.3: continue
   if not wild.clear(g.world.ground(p.x+q.x,p.y+q.z),.32): continue
   g.set_player_pos(g.world.ground(p.x+q.x,p.y+q.z))
   weather.heat=.65
   g.climate(1.)
   shade=weather.shade and weather.cooling and weather.heat<.65
   if shade: break
  if shade: break
 assert(shade,"No accessible shade underneath the sail")
 g.set_player_pos(g.world.ground(p.x,p.y+12.))
 var heat=weather.heat
 g.climate(3.)
 assert(not weather.shade and weather.heat>heat)
 print("PASS Actual overhang cools the player, open Flats heat them again")
 var old=weakref(unit)
 g.set_player_pos(g.world.ground(8.,8.))
 await g.get_tree().process_frame
 await g.get_tree().process_frame
 assert(not old.get_ref() and not wild.tiles.has(wild.cell(p)))
 g.set_player_pos(g.world.ground(p.x,p.y+3.8))
 await g.get_tree().physics_frame
 assert(wild.tiles[wild.cell(p)].encounter.has_node("SevenLantern"))
 assert(wild.distress.serialize()==saved)
 assert(g.save_game() and g.load_game())
 assert(g.world.wilds.distress.serialize()==saved)
 var back=g.world.wilds.tiles[g.world.wilds.cell(p)].encounter
 assert(back.has_node("SevenLantern") and back.get_node("SevenLantern").voices.size()==6)
 print("PASS Tile unload and reload, original Indigo coordinates and save round trip")
