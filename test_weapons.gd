extends RefCounted
# Run with godot --headless -s art/view_weapons.gd -- --check
func verify(g):
 var f=g.combat
 var inv=g.inventory
 var bench=g.workbench
 var ids=g.RECIPES.map(func(r): return r.id)
 for x in [["hide",30],["blackstone",30],["mycelium_fiber",40],["cinderwood",100],["timber",30],["hull_alloy",36],["resin",2],["spear",1]]: inv.give(x[0],x[1])
 g.gear.shell_guard=true
 g.open_bench()
 bench.browse("Weapons")
 for i in range(f.BOW,f.MAUL+1):
  var id=f.WEAPONS[i].id
  bench.select(ids.find(id))
  assert(bench.craft() and f.held==i and not bench.craft())
  assert(inv.assign_key(i,id))
  if i in [f.BOW,f.MAUL]:
   assert(inv.worn("Off hand")=="" and inv.total(inv.slots,"shell_guard")==1)
   assert(not inv.wear("shell_guard"))
  if i==f.ALLOY_SPEAR: assert(inv.wear("shell_guard"))
  assert(f.guard_active()==(i in [f.HATCHET,f.ALLOY_SPEAR]))
  assert(preload("res://item_icons.gd").has(id))
 bench.select(ids.find("arrow"))
 var wood=inv.stash("cinderwood")
 var fiber=inv.stash("mycelium_fiber")
 var stock=g.bag.duplicate()
 assert(bench.craft() and bench.craft() and f.arrows()==36)
 assert(g.bag[0]==stock[0]-20 and g.bag[3]==stock[3]-4)
 assert(inv.stash("cinderwood")==wood-8 and inv.stash("mycelium_fiber")==fiber-8)
 inv.give("timber",6)
 var timber=g.bag[0]
 var alloy=g.bag[3]
 bench.select(ids.find("wooden_arrow"))
 assert(bench.craft() and inv.total(inv.slots,"wooden_arrow")==12)
 assert(g.bag[0]==timber-10 and g.bag[3]==alloy and f.arrows()==36)
 assert(inv.valid_slots([["wooden_arrow",50]],1,"chest"))
 assert(not inv.valid_slots([["wooden_arrow",51]],1,"pack"))
 for id in inv.Gear.ARROWS: assert(preload("res://item_icons.gd").has(id))
 bench.select(ids.find("arrow"))
 var pack=inv.slots.duplicate(true)
 for i in pack.size():
  if not inv.slots[i]: inv.slots[i]=["stone",50]
  elif inv.slots[i][0]=="arrow": inv.slots[i][1]=50
 inv.publish()
 var before=inv.slots.duplicate(true)
 assert(not bench.craft() and inv.slots==before)
 inv.slots.assign(pack)
 inv.publish()
 g.resume_play()
 assert(inv.use(inv.hotbar[f.BOW]) and inv.worn("Ammo")=="arrow")
 var path="user://weapon_test_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 g.save_path=path
 assert(g.save_game())
 var old=g.records.read_slot(path)
 old.inventory.erase("chosen_arrow")
 for i in old.inventory.slots.size():
  var item=old.inventory.slots[i]
  if item and item[0]=="wooden_arrow": old.inventory.slots[i]=null
 assert(g.records.write_slot(path,old) and g.load_game())
 inv=g.inventory
 assert(inv.worn("Ammo")=="arrow" and g.combat.arrows()==36)
 inv.give("wooden_arrow",12)
 g.open_screen("pack")
 g.pack.click(["ammo","arrow"],false)
 assert(g.pack.selected==["ammo","arrow"])
 g.pack.click(["pick_arrow","wooden_arrow"],false)
 assert(g.pack.selected==["ammo","wooden_arrow"] and not inv.select_arrow("stone"))
 g.resume_play()
 assert(inv.use("breaker_maul") and inv.worn("Ammo")=="")
 assert(inv.use("canopy_bow") and inv.worn("Ammo")=="wooden_arrow")
 assert(g.save_game())
 assert(inv.use("breaker_maul") and g.load_game())
 assert(g.inventory.worn("Ammo")=="wooden_arrow" and g.combat.arrows()==12)
 assert(g.inventory.Gear.compare(g.inventory,"canopy_bow","alloy_spear").has(["Damage",17,22]))
 g.open_screen("pack")
 g.pack.finish_drag(["pack",g.inventory.slots.find(["arrow",36])],["ammo","wooden_arrow"])
 g.resume_play()
 f=g.combat
 assert(g.combat.held==f.BOW and g.combat.arrows()==36)
 assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(path))==OK)
 g.save_path=""
 inv=g.inventory
 print("PASS Forge weapons, toolbar, shield, repeat crafting, capacity and reload")
 g.creatures.clear_wild()
 g.set_player_pos(g.world.ground(0.,0.))
 g.pitch=0.
 g.yaw=0.
 g.update_camera()
 var c=g.creatures.spawn("grimmaw",g.pos+Vector3.FORWARD*1.85)
 await g.get_tree().physics_frame
 await g.get_tree().physics_frame
 for i in [f.HATCHET,f.ALLOY_SPEAR,f.MAUL]:
  var id=f.WEAPONS[i].id
  var stats=f.Gear.STATS[id]
  assert(inv.use(inv.hotbar[i]) and f.held==i)
  c.hp=200.
  g.stamina=stats["Stamina cost"]-1.
  f.cooldown=0.
  assert(not f.attack())
  g.stamina=70.
  assert(f.attack() and not f.attack())
  assert(g.stamina==70.-stats["Stamina cost"])
  f.tick(f.MELEE[i].hit-.01)
  assert(c.hp==200.)
  f.tick(.02)
  assert(c.hp==200.-stats.Damage and f.strike<0.,str([id,c.hp]))
  if i==f.MAUL: assert(c.push.length()>6.)
 f.cooldown=0.
 assert(f.attack() and inv.use("canopy_bow") and f.strike<0.)
 print("PASS Thrust, chop and maul strike timing, stamina, damage and knockback")
 f.cooldown=0.
 g.stamina=60.
 assert(f.attack())
 f.tick(.32)
 assert(f.tension>0. and f.tension<1.)
 g.open_screen("pack")
 assert(not f.loose() and f.arrows()==36 and g.stamina==60.)
 g.resume_play()
 c.position=g.pos+Vector3.FORWARD*6.
 c.hp=200.
 var mid=c.position+Vector3.UP*g.creatures.MIDDLE[c.kind][1]
 g.pitch=(mid-g.cam.global_position+g.position).normalized().y
 g.update_camera()
 # Exercise actual mouse dispatch without allowing a live game tick.
 click(g,MOUSE_BUTTON_LEFT,true)
 assert(f.drawing)
 click(g,MOUSE_BUTTON_RIGHT,true)
 click(g,MOUSE_BUTTON_LEFT,false)
 assert(not f.drawing and f.arrows()==36 and f.shots.is_empty())
 click(g,MOUSE_BUTTON_LEFT,true)
 for i in 60: f.tick(1./60.)
 assert(f.tension==1.)
 click(g,MOUSE_BUTTON_LEFT,false)
 assert(f.shots.size()==1 and not f.loose())
 assert(f.arrows()==35 and g.stamina==53.)
 for i in 20: f.fly(1./60.)
 assert(f.shots.is_empty() and c.hp==175.,str([c.hp,c.position,g.pos]))
 f.cooldown=0.
 assert(inv.pay({"arrow":35},"",0,true))
 assert(not f.attack() and not f.loose())
 assert(inv.total(inv.slots,"wooden_arrow")==12 and g.message.contains("Ammo"))
 assert(inv.select_arrow("wooden_arrow") and f.attack())
 f.tension=1.
 assert(f.loose() and f.arrows()==11 and f.shots[0].damage==17)
 for i in 20: f.fly(1./60.)
 assert(f.shots.is_empty() and c.hp==158.,str(c.hp))
 inv.give("arrow",12)
 assert(inv.pay({"wooden_arrow":11},"",0,true))
 f.cooldown=0.
 assert(not f.attack() and not inv.select_arrow("wooden_arrow"))
 assert(inv.total(inv.slots,"arrow")==12 and inv.select_arrow("arrow") and f.arrows()==12)
 print("PASS Wooden and alloy arrows, inventory, damage, empty selection, switch, legacy and new saves")
 print("PASS Bow cancellation, full draw, single arrow payment, projectile hit and empty pack")
 var noise=g.creatures.weapon_voice
 for clip in noise.CLIPS.values(): assert(clip.mix_rate==48000 and not clip.stereo and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED)
 noise.release.stream=null
 noise.hit.stream=null
 var had=g.bag[1]
 g.bag[1]=2
 f.held=2
 f.cooldown=0.
 assert(f.attack() and noise.release.stream==noise.CLIPS.sling)
 g.bag[1]=had
 for shot in f.shots: shot.node.queue_free()
 f.shots.clear()
 f.held=f.BOW
 f.cooldown=0.
 g.stamina=60.
 assert(f.attack())
 f.tension=1.
 assert(f.loose() and noise.release.stream==noise.CLIPS.bow)
 for shot in f.shots: shot.node.queue_free()
 f.shots.clear()
 # A spear hit is heard from where it lands, and nothing the animal does can cut it short
 assert(noise.hit.stream==null)
 c.hp=200.
 g.creatures.hurt(c,1.,"spear")
 assert(noise.hit.stream==noise.CLIPS.stab and noise.hit.position.distance_to(c.position)<1.1)
 g.creatures.sound("thud",c.position)
 assert(noise.hit.stream==noise.CLIPS.stab and g.creatures.far_voice.stream==g.creatures.sounds.thud)
 print("PASS Bow, sling and spear sounds: each plays its own, and a cry can't swallow a hit")
 await g.get_tree().create_timer(.35).timeout

func click(g,button,pressed):
 var event=InputEventMouseButton.new()
 event.button_index=button
 event.pressed=pressed
 g.diagnostic=false
 g._input(event)
 g.diagnostic=true
