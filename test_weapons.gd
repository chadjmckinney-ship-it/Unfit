extends RefCounted
# Run with godot --headless -s art/view_weapons.gd -- --check
func verify(g):
 var f=g.combat
 var inv=g.inventory
 var bench=g.workbench
 var ids=g.RECIPES.map(func(r): return r.id)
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
 assert(bench.craft() and bench.craft() and f.arrows()==36)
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
 assert(inv.use("breaker_maul") and g.load_game())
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
 assert(f.shots.is_empty() and c.hp==168.,str([c.hp,c.position,g.pos]))
 f.cooldown=0.
 assert(inv.pay({"arrow":35},"",0,true))
 assert(not f.attack() and not f.loose())
 print("PASS Bow cancellation, full draw, single arrow payment, projectile hit and empty pack")
 await g.get_tree().create_timer(.35).timeout

func click(g,button,pressed):
 var event=InputEventMouseButton.new()
 event.button_index=button
 event.pressed=pressed
 g.diagnostic=false
 g._input(event)
 g.diagnostic=true
