extends "res://test_capwood_life.gd"
# How many of each hit you survive in what you would be wearing, and that running is not a way out of everything.
# When a number here stops being true, a fight has gone soft or turned into a wall.
const KITS={
 "unfed":[[],[]],
 "spear and supper":[["seared","roast"],[]],
 "Basin gear":[["seared","ribs"],["hide_vest"]],
 "Scout":[["cinder_steak","hunter_stew"],["scout_hood","scout_vest","scout_legs","scout_boots"]],
 "Amberguard":[["cinder_steak","spore_ribs"],["amber_helm","amber_plate","amber_legs","amber_boots"]],
 "Dunewalker":[["salt_sicklefin","cinder_steak"],["dune_hood","dune_vest","dune_legs","dune_boots"]],
 "Tileguard":[["salt_sicklefin","cinder_steak"],["tile_helm","tile_plate","tile_legs","tile_boots"]],
 "Amberguard at level 3":[["cinder_steak","spore_ribs"],["amber_helm","amber_plate","amber_legs","amber_boots"],3]}

func survives(kit,amount):
 g.gear={}
 g.inventory.levels={}
 for id in KITS[kit][1]:
  g.gear[id]=true
  if KITS[kit].size()>2: g.inventory.levels[id]=KITS[kit][2]
 g.food.active=KITS[kit][0].map(func(id): return {"id":id,"left":900.})
 return ceili(g.combat.max_health()/(amount*(1.-g.combat.damage_reduction()*.01)))

# One chase over open ground, until it has jumped once. True if it got you
func chased(how,back,aside):
 ready()
 full()
 var c=b.spawn("grimmaw",along(back,aside))
 c.state="stalk"
 c.roams=true
 c.anchor=c.position
 await beat(2)
 var pounced=false
 for i in int(8./DT):
  var d=way.cross(Vector3.UP) if g.combat.dodging>0. else way
  var step_=d*((11. if g.combat.dodging>0. else 7.6)*DT)
  g.set_player_pos(g.world.ground(g.pos.x+step_.x,g.pos.z+step_.z))
  g.yaw=atan2(-way.x,-way.z)
  g.update_camera()
  g.stamina=75.
  if c.state=="lunge":
   pounced=true
   if how=="dodge" and g.combat.dodging<=0.: g.combat.dodge(way.cross(Vector3.UP))
  step(300.)
  g.combat.tick(DT)
  if pounced and c.state!="lunge": break
 return g.combat.health<FULL

func run(game,_home=null):
 g=game
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var level=g.difficulty
 g.difficulty="Normal"
 assert(g.save_game())
 var original=g.records.read_slot(g.save_path)
 b=g.creatures
 s=b.life
 cap=g.world.wilds.cap
 var M=preload("res://mothercap.gd")
 # What it takes to put you down: [fewest, most] hits
 var want=[
  ["spear and supper",b.BITE,3,5],["Basin gear",b.BITE,4,6],["unfed",b.BITE,3,3],
  ["Basin gear",g.strider.STOMP_DAMAGE,3,5],["Basin gear",g.strider.CHARGE_DAMAGE,3,4],
  ["spear and supper",s.NIP,3,5],["Scout",s.NIP,7,10],["Amberguard",s.NIP,7,10],
  ["unfed",s.maw.CHARGE,1,1],["unfed",s.maw.SWIPE,1,1],["spear and supper",s.maw.CHARGE,2,2],["spear and supper",s.maw.SWIPE,2,2],["Amberguard",s.maw.SWIPE,4,6],["Scout",s.maw.CHARGE,3,5],["Amberguard",s.maw.CHARGE,4,6],
  ["spear and supper",s.hush.SWING,3,4],["Scout",s.hush.SWING,4,6],
  ["spear and supper",s.hush.STOMP,2,3],["Amberguard",s.hush.STOMP,3,5],
  ["Scout",M.SLAM,3,5],["Amberguard",M.SLAM,4,6],["Amberguard",M.BLAST,3,5],
  ["unfed",b.flats.fin.BITE,1,2],["spear and supper",b.flats.fin.LUNGE,1,2],["Amberguard",b.flats.fin.LUNGE,2,3],["Amberguard",b.flats.fin.BITE,3,5],["Dunewalker",b.flats.fin.LUNGE,2,4],["Tileguard",b.flats.fin.LUNGE,3,4],["Tileguard",b.flats.fin.BITE,4,7],
  ["unfed",b.flats.wing.RAKE,1,2],["spear and supper",b.flats.wing.RAKE,2,3],["Amberguard",b.flats.wing.RAKE,3,5],["Dunewalker",b.flats.wing.RAKE,3,5],["Tileguard",b.flats.wing.RAKE,4,6],
  ["Amberguard at level 3",s.NIP,8,12],["Amberguard at level 3",s.maw.CHARGE,4,6],["Amberguard at level 3",s.hush.STOMP,4,5],["Amberguard at level 3",M.SLAM,5,7]]
 var off=[]
 for w in want:
  var n=survives(w[0],w[1])
  print("%s  %d  ->  %d hits"%[w[0],w[1],n])
  if n<w[2] or n>w[3]: off.append("%s survives %d hits of %d, wanted %d to %d"%[w[0],n,w[1],w[2],w[3]])
 assert(off.is_empty(),"\n".join(off))
 # Run from a Grimmaw in a straight line and it bites you. Keep dodging as it jumps and it doesn't
 g.gear={"spear":true}
 g.mode="play"
 g.elapsed=g.Clock.DAY*5.
 g.strider.spared=true
 hush()
 g.set_player_pos(g.world.ground(60.,60.))
 for i in 3: await g.get_tree().physics_frame
 assert(clearing(Vector2(60.,60.)))
 # Your own Grimmaw would take the bite for you
 if b.companion: b.companion.stays=true
 for how in ["run","dodge"]:
  var bites=0
  for n in 6:
   b.rng.seed=400+n
   if await chased(how,-4.-n*.8,(n%3-1)*2.): bites+=1
  assert(bites>=5 if how=="run" else bites<=1,"%s: bitten %d times in 6"%[how,bites])
 b.clear_wild()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())
 g.difficulty=level
 print("PASS Balance: hits you survive in each area's food and armor, and a Grimmaw that can catch a runner")
