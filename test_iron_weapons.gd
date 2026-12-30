extends "res://test_kiln.gd"
# Iron Spear, Cleaver and Maul, and the Bolt Thrower: made at a Fired bench, what they do, loading, bolts and saves.
var f
var inv

func run(game):
 g=game
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.builder.clear_all()
 g.creatures.clear_wild()
 g.elapsed=g.Clock.DAY*4.+200.
 g.gear={"hushcap_pack":true}
 g.inventory.levels={}
 g.combat.held=0
 f=g.combat
 inv=g.inventory
 bare()
 await making()
 await striking()
 await shooting()
 await hands()
 saved()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())

func id_at(id): return g.RECIPES.find_custom(func(r): return r.id==id)

func making():
 var p=site()
 g.set_player_pos(p+Vector3(0,.02,1.8))
 var rec=g.builder.place_piece("workbench",p,0.)
 var price={"iron_spear":{"iron":20,"cinderwood":30,"hide":12},"iron_cleaver":{"iron":18,"cinderwood":15,"hide":12},
  "iron_maul":{"iron":30,"ironstone":36,"cinderwood":20},"bolt_thrower":{"iron":20,"cinderwood":30,"mycelium_fiber":18},"iron_bolt":{"iron":3,"cinderwood":10}}
 for id in price: assert(inv.bill(g.RECIPES[id_at(id)])==price[id],str(inv.bill(g.RECIPES[id_at(id)])))
 g.gear.shell_guard=true
 for id in price:
  bare()
  for part in price[id]: inv.give(part,price[id][part])
  g.builder.set_bench(rec,2)
  assert(not g.craft_recipe(id_at(id)) and g.message=="Needs a Fired bench.",g.message)
  g.builder.set_bench(rec,3)
  assert(g.craft_recipe(id_at(id)),id+" "+g.message)
  assert(preload("res://item_icons.gd").has(id))
  if id=="iron_bolt":
   assert(count("iron_bolt")==12 and inv.info(id).contains("60 damage"),inv.info(id))
   continue
  assert(f.WEAPONS[f.held].id==id and inv.level(id)==1)
  # A shield fits beside the spear and the cleaver, and gets put away for the other two
  assert(f.guard_active()==(id in ["iron_spear","iron_cleaver"]),id)
  if id in ["iron_maul","bolt_thrower"]:
   assert(count("shell_guard")==1 and not inv.wear("shell_guard"))
  if id=="iron_maul": g.gear.shell_guard=true
 g.open_bench()
 g.workbench.browse("Weapons")
 g.workbench.select(id_at("bolt_thrower"))
 await g.shot("Iron-Bench")
 g.workbench.select(id_at("iron_spear"))
 await g.shot("Iron-Bench-Spear")
 g.resume_play()
 g.builder.clear_all()
 print("PASS Iron weapons: price, Fired bench only, icons and shields")

func striking():
 bare()
 g.gear={"hushcap_pack":true,"iron_spear":true,"iron_cleaver":true,"iron_maul":true,"breaker_maul":true}
 g.set_player_pos(site())
 g.pitch=0.
 g.yaw=0.
 g.update_camera()
 var c=g.creatures.spawn("grimmaw",g.pos+Vector3.FORWARD*1.85)
 await settle()
 var flung={}
 for i in [f.IRON_SPEAR,f.IRON_CLEAVER,f.MAUL,f.IRON_MAUL]:
  var id=f.WEAPONS[i].id
  var stats=f.Gear.STATS[id]
  f.equip(id)
  assert(f.held==i)
  c.hp=500.
  c.push=Vector3.ZERO
  f.cooldown=0.
  f.freeze=0.
  g.stamina=stats["Stamina cost"]-1.
  assert(not f.attack())
  g.stamina=70.
  assert(f.attack() and not f.attack() and g.stamina==70.-stats["Stamina cost"])
  f.tick(f.MELEE[i].hit-.01)
  assert(c.hp==500.)
  f.tick(.02)
  assert(c.hp==500.-stats.Damage,"%s %s"%[id,c.hp])
  flung[i]=c.push.length()
 assert(flung[f.IRON_MAUL]>flung[f.MAUL]*1.25,str(flung))
 inv.levels.iron_maul=3
 assert(f.power()==93)
 inv.levels={}
 g.creatures.clear_wild()
 print("PASS Iron melee: timing, stamina, damage by level, and the maul's knockback")

func shooting():
 bare()
 g.mode="play"
 f.strike=-1.
 g.gear={"hushcap_pack":true,"bolt_thrower":true,"iron_spear":true}
 f.equip("bolt_thrower")
 f.cooldown=0.
 g.stamina=70.
 assert(inv.worn("Ammo")=="iron_bolt" and f.arrows()==0)
 inv.give("arrow",12)
 # Arrows are no use to it
 assert(not f.attack() and f.shots.is_empty() and "iron bolts" in g.message and f.arrows()==0)
 inv.give("iron_bolt",5)
 var c=g.creatures.spawn("grimmaw",g.pos+Vector3.FORWARD*9.)
 await settle()
 c.hp=500.
 var mid=c.position+Vector3.UP*g.creatures.MIDDLE[c.kind][1]
 g.pitch=(mid-g.cam.global_position+g.position).normalized().y
 g.update_camera()
 f.cooldown=0.
 assert(f.attack() and f.arrows()==4 and f.shots.size()==1 and g.stamina==62. and f.wind==f.Thrower.LOAD)
 var noise=g.creatures.weapon_voice
 assert(noise.release.stream==noise.CLIPS.bolt)
 for i in 20: f.fly(1./60.)
 assert(f.shots.is_empty() and c.hp==440.,str(c.hp))
 # One every 2.2 seconds, and only while it is in his hands
 f.cooldown=0.
 assert(not f.attack() and f.arrows()==4)
 var steps=0
 while f.wind>0. and steps<400:
  f.tick(1./60.)
  steps+=1
 assert(absf(steps/60.-2.2)<.04,str(steps))
 f.cooldown=0.
 assert(f.attack())
 for i in 45: f.tick(1./60.)
 var left=f.wind
 f.equip("iron_spear")
 for i in 200: f.tick(1./60.)
 assert(f.wind==left)
 f.equip("bolt_thrower")
 f.blocking=true
 f.tick(1./60.)
 assert(f.wind==left)
 f.blocking=false
 for i in 200: f.tick(1./60.)
 assert(f.wind==0. and f.thrower.bolt.visible)
 # Loaded, it stays loaded through anything
 f.equip("iron_spear")
 for i in 30: f.tick(1./60.)
 f.equip("bolt_thrower")
 f.cooldown=0.
 assert(f.wind==0. and f.attack() and f.arrows()==2)
 # The last bolt leaves it with the string back and the groove empty, waiting for more
 assert(inv.pay({"iron_bolt":2},"",0,true))
 for i in 300: f.tick(1./60.)
 assert(f.wind>0. and f.wind<=f.Thrower.EMPTY and not f.thrower.bolt.visible and f.thrower.draw==1.)
 inv.give("iron_bolt",1)
 for i in 60: f.tick(1./60.)
 assert(f.wind==0. and f.thrower.bolt.visible)
 inv.levels.bolt_thrower=3
 f.cooldown=0.
 assert(f.attack() and f.shots[-1].damage==90)
 for s in f.shots: s.node.queue_free()
 f.shots.clear()
 inv.levels={}
 # In the pack: its ammo box shows bolts, and arrows can't go in
 inv.give("iron_bolt",24)
 g.open_screen("pack")
 g.pack.tab=0
 g.pack.click(["ammo","iron_bolt"],false)
 await g.shot("Iron-Pack")
 g.pack.finish_drag(["pack",inv.slots.find(["arrow",12])],["ammo","iron_bolt"])
 assert("Bolt Thrower" in g.pack.notice,g.pack.notice)
 g.resume_play()
 f.tick(1./60.)
 await g.shot("Iron-Bolt-Thrower")
 g.creatures.clear_wild()
 print("PASS Bolt Thrower: bolts only, damage, 2.2 s to load by hand, stays loaded, waits when empty")

# No hand ever comes off what it holds or bends past what a wrist can do, at any moment
func hands():
 var a=f.arms
 g.gear={"hushcap_pack":true}
 f.freeze=0.
 for i in range(f.IRON_SPEAR,f.BOLT_THROWER+1):
  g.gear[f.WEAPONS[i].id]=true
  f.held=i
  f.wind=0.
  f.swing=0.
  for pose in ["carry","use","guard","back"]:
   f.blocking=pose=="guard"
   for frame in 111:
    if pose=="use":
     if i==f.BOLT_THROWER: f.wind=f.Thrower.LOAD*(1.-frame/110.)
     else: f.swing=1.-frame/110.
    f.pose(1./60.)
    for side in a.arms:
     var arm=a.arms[side]
     if not arm.visible: continue
     assert(arm.transform.is_finite() and arm.basis.determinant()>.99 and arm.basis.determinant()<1.01)
     assert(arm.position.distance_to(arm.wrist_frame.origin)<.001 and is_finite(a.bent[side]) and a.bent[side]<rad_to_deg(a.HINGE)+.1,"%s %s %s"%[f.WEAPONS[i].id,side,a.bent[side]])
    if i in [f.IRON_MAUL,f.BOLT_THROWER]: assert(a.arms.l.visible and a.arms.r.visible)
  f.blocking=false
  f.swing=0.
  f.wind=0.
 # The left hand never moves on the fore end, whatever the right one is doing
 f.held=f.BOLT_THROWER
 for frame in 60:
  f.wind=f.Thrower.LOAD*(1.-frame/59.)
  f.pose(0.)
  assert(a.arms.l.grip_point.is_equal_approx(f.Thrower.FORE))
 f.wind=0.
 print("PASS Iron weapons: both hands stay on them and every wrist stays in range")

func saved():
 bare()
 inv.give("iron_bolt",30)
 inv.levels={"iron_spear":2}
 g.gear={"hushcap_pack":true,"iron_spear":true,"bolt_thrower":true}
 f.equip("iron_spear")
 f.equip("bolt_thrower")
 g.gear.erase("iron_spear")
 inv.give("iron_spear",1)
 assert(g.save_game() and g.load_game())
 f=g.combat
 inv=g.inventory
 assert(f.held==f.BOLT_THROWER and inv.worn("Ammo")=="iron_bolt" and f.arrows()==30 and inv.level("iron_spear")==2)
 assert(inv.valid_slots([["iron_bolt",50]],1,"chest") and not inv.valid_slots([["iron_bolt",51]],1,"chest") and not inv.valid_slots([["iron_bolt",1]],1,"cupboard"))
 bare()
 g.gear={}
 inv.levels={}
 f.held=0
 print("PASS Iron weapons and bolts are saved and reloaded")
