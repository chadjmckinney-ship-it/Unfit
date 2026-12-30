extends "res://test_kiln.gd"
# Dunewalker, Tileguard and the Mirror Shield: made at a Fired bench, what they do, how they look in both views, and saves.
const DUNE=["dune_hood","dune_vest","dune_legs","dune_boots"]
const TILE=["tile_helm","tile_plate","tile_legs","tile_boots","mirror_shield"]
const SHIELDS=["shell_guard","canopy_buckler","amber_shield","mirror_shield"]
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
 numbers()
 await dazzled()
 await seen()
 saved()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())

func id_at(id): return g.RECIPES.find_custom(func(r): return r.id==id)
func wear(ids):
 g.gear={"hushcap_pack":true}
 for id in ids: g.gear[id]=true
 inv.publish()

func making():
 var p=site()
 g.set_player_pos(p+Vector3(0,.02,1.8))
 var rec=g.builder.place_piece("workbench",p,0.)
 for set_ in [DUNE,TILE.slice(0,4)]:
  var kinds={}
  for id in set_: kinds.merge(inv.bill(g.RECIPES[id_at(id)]))
  assert(kinds.size()==3,str(kinds))
 for id in DUNE+TILE:
  bare()
  var bill=inv.bill(g.RECIPES[id_at(id)])
  assert(bill.size()<=3)
  for part in bill: inv.give(part,bill[part])
  g.builder.set_bench(rec,2)
  assert(not g.craft_recipe(id_at(id)) and g.message=="Needs a Fired bench.",g.message)
  g.builder.set_bench(rec,3)
  assert(g.craft_recipe(id_at(id)) and inv.worn(inv.Gear.slot(id))==id,id+" "+g.message)
  assert(preload("res://item_icons.gd").has(id) and inv.info(id)!="" and not "{" in inv.info(id),inv.info(id))
 g.open_bench()
 g.workbench.browse("Armor")
 g.workbench.select(id_at("tile_plate"))
 await g.shot("Flats-Armor-Bench")
 g.resume_play()
 g.builder.clear_all()
 print("PASS Glass Flats armor: price, Fired bench only, icons")

func numbers():
 wear([])
 assert(f.damage_reduction()==0 and f.heat_scale()==1. and f.shock_scale()==1. and f.dazzle()==0.)
 wear(DUNE)
 assert(f.damage_reduction()==19 and is_equal_approx(f.heat_scale(),.5) and f.shock_scale()==1.)
 wear(TILE)
 assert(f.damage_reduction()==24 and is_equal_approx(f.heat_scale(),1.25) and is_equal_approx(f.shock_scale(),.6) and is_equal_approx(f.shove_scale(),.75))
 assert(f.block_strength()==93 and f.block_cost()==5 and is_equal_approx(f.parry_window(),.32) and f.dazzle()==1.)
 # Mixed, each piece brings its own
 wear(["dune_hood","tile_plate"])
 assert(is_equal_approx(f.heat_scale(),.9) and is_equal_approx(f.shock_scale(),.84))
 print("PASS Glass Flats armor numbers: heat, lightning, knockback, mixed sets")

# A parried Grimmaw stays open a second longer for the Mirror Shield
func dazzled():
 var open={}
 # At night, out where they hunt
 var clock=g.elapsed
 g.elapsed=g.Clock.DAY*4.+1400.
 for id in ["canopy_buckler","mirror_shield"]:
  g.creatures.clear_wild()
  wear([id,"iron_spear"])
  f.equip("iron_spear")
  g.set_player_pos(g.world.ground(0.,-60.))
  g.pitch=0.
  g.yaw=0.
  g.update_camera()
  # The first look at a new day clears the field
  g.creatures.tick(1./60.)
  g.creatures.clear_wild()
  var c=g.creatures.spawn("grimmaw",g.pos+Vector3.FORWARD*1.3)
  await settle()
  f.health=f.max_health()
  c.hp=500.
  c.state="lunge"
  c.t=.5
  c.struck=false
  c.goal=Vector3.BACK
  for i in 30:
   f.blocking=true
   f.guard_age=.05
   g.creatures.tick(1./60.)
   if c.state=="stagger": break
  assert(c.state=="stagger",id+" "+str(c.state))
  open[id]=c.t
  f.blocking=false
 assert(absf(open.mirror_shield-open.canopy_buckler-1.)<.05,str(open))
 g.elapsed=clock
 g.creatures.clear_wild()
 print("PASS Mirror Shield: what it parries stays dazzled a second longer")

# Every shield on his arm, and every outfit in the pack
func seen():
 g.mode="play"
 g.pitch=0.
 g.update_camera()
 f.freeze=0.
 for id in SHIELDS:
  wear([id,"iron_spear"])
  f.equip("iron_spear")
  f.blocking=true
  for i in 60: f.pose(1./60.)
  var arms=f.arms
  assert(arms.shell.visible and arms.current_guard==id and arms.shell.mesh==load("res://models/wear_%s.res"%id),id)
  await g.shot("Shield-Up-"+id)
  f.blocking=false
 print("PASS All four shields on the arm")

func saved():
 wear(DUNE.slice(0,2)+TILE.slice(2))
 inv.levels={"dune_vest":3}
 var was=[f.damage_reduction(),f.heat_scale(),f.shock_scale()]
 assert(g.save_game() and g.load_game())
 assert(was==[g.combat.damage_reduction(),g.combat.heat_scale(),g.combat.shock_scale()] and g.inventory.level("dune_vest")==3)
 print("PASS Glass Flats armor is kept in a save")
