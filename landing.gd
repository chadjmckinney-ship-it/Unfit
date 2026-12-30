extends Node3D
const Settlement=preload("res://settlement.gd")
var difficulty="Normal"
var fallen=""
var save_path=""
var slot_name="First Landing"
var played=0.
var estimated_playtime=false
var last_saved=false
var last_save_time=0.
var records=preload("res://flight_records.gd").new()
var menu
const LABELS=["Timber","Stone","Silk reed","Alloy","Flux crystal","Hide"]
const TINT=["d49b6a","9bb1bf","d4f18a","ffab64","65e8ff","d68b7a"]
const NODE_TO_BAG=[3,2,4]
const NODE_YIELD=[2,2,1]
const SPAWN=Vector3(0,0,6)
const Clock=preload("res://planet_clock.gd")
const BASIN=preload("res://basin.gd")
const WRECK_POS=Vector3(BASIN.WRECK.x,0,BASIN.WRECK.y)
const RECIPES=[
 {"id":"cutter_mk2","group":"Tools","name":"Alloy Cutter Mk II","desc":"2x harvest speed and +2 bonus timber/stone yield","cost":[0,0,0,2,1,0]},
 {"id":"grader","group":"Tools","name":"Ground Grader","desc":"Level, raise (1 stone) or lower terrain for building","cost":[10,8,0,0,0,0],"line":"A powered earth blade. Nothing says permanent habitation like moving the dirt around."},
 {"id":"spear","group":"Weapons","name":"Spear","desc":"{Damage} damage up close, 6 stamina a strike. Double when it is winded or staggered","cost":[10,8,4,0,0,0],"line":"A sharpened stick. Your species conquered a planet with those. I’ve read the file twice."},
 {"id":"sling","group":"Weapons","name":"Sling","desc":"{Damage} damage at range, 1 stone a shot","cost":[10,0,8,0,0,0],"line":"You intend to throw rocks at it. Statistically, for humans, this works."},
 {"id":"hide_vest","group":"Armor","name":"Hide Vest","desc":"{Armor} armor and 25% slower heat loss","cost":[0,0,8,0,0,12]},
 {"id":"shell_guard","group":"Armor","name":"Shell Guard","desc":"Off-arm shield. Blocks cost {Block cost} stamina instead of 10 and stop {Block strength}% instead of 75%","cost":[0,0,8,0,0,6],"parts":{"shell_plate":12},"line":"It grew that to keep things like you out. You have strapped it to your arm and gone back for more."},
 {"id":"hide_cloak","group":"Armor","name":"Hide Cloak","desc":"Heavy insulation: {Cold protection}% slower heat loss at night","cost":[0,0,8,0,0,16]},
 {"id":"scanner_mk2","group":"Tools","name":"Visor Scanner Mk II","desc":"Extends Q scan range from 32m to 55m","cost":[0,0,0,1,1,0]},
 {"id":"field_pack","group":"Armor","name":"Expedition Pack","desc":"16 extra pack slots and 100 kg more carrying capacity","cost":[0,0,16,4,0,16]},
 {"id":"respirator","group":"Tools","name":"Orrun Respirator","desc":"Fit to Bodd at Breakwater. Recover the filter organ from Old Mother Cap.","cost":[0,0,0,3,0,0],"parts":{"mycelium_fiber":8,"filter_organ":1},"line":"A living filter in a sealed housing. Take it to Bodd at Breakwater."},
 {"id":"canopy_bow","bench":2,"group":"Weapons","name":"Canopy Bow","desc":"Hold LMB to draw, release to shoot. RMB cancels. Click Ammo to switch arrows.","cost":[0,0,0,0,0,0],"parts":{"cinderwood":40,"mycelium_fiber":24,"resin":12},"line":"You’ve persuaded a mushroom to store kinetic energy. I am updating the botany file."},
 {"id":"alloy_spear","bench":2,"group":"Weapons","name":"Alloy Spear","desc":"{Damage} damage, 8 stamina. An alloy point on a Cinderwood shaft, with a longer thrust.","cost":[0,0,0,16,0,0],"parts":{"cinderwood":30,"mycelium_fiber":12},"line":"You kept the stick. You upgraded the point. I should have predicted that."},
 {"id":"capwood_sling","bench":2,"group":"Weapons","name":"Capwood Sling","desc":"{Damage} damage at range, 1 stone a shot. A bigger fork, cut from Cinderwood.","cost":[0,0,0,0,0,0],"parts":{"cinderwood":15,"resin":8,"spore_leather":4},"line":"It is still a rock. It simply arrives with more conviction."},
 {"id":"cinder_hatchet","bench":2,"group":"Weapons","name":"Cinder Hatchet","desc":"{Damage} damage, 5 stamina. Quick one-handed chops at close range.","cost":[0,0,0,12,0,0],"parts":{"cinderwood":30,"resin":8},"line":"I see we’ve reached the part of survival where you want something with a better grip."},
 {"id":"breaker_maul","bench":2,"group":"Weapons","name":"Breaker Maul","desc":"{Damage} damage, 16 stamina. A slow two-handed strike with heavy knockback.","cost":[0,0,0,20,0,0],"parts":{"cinderwood":30,"blackstone":45},"line":"I calculated the force of that swing. Please keep it away from the reactor."},
 {"id":"mothers_thorn","bench":2,"group":"Weapons","name":"Mother’s Thorn","desc":"{Damage} damage to everything in front of you, 12 stamina. Two-handed, and it never hits your own animals.","cost":[0,0,0,0,0,0],"parts":{"heart_amber":2,"cinderwood":50,"mycelium_fiber":30},"after":"mother","line":"You took part of her home and put a handle on it. I have no category for this."},
 {"id":"iron_spear","bench":3,"group":"Weapons","name":"Iron Spear","desc":"{Damage} damage, 8 stamina. A long forged point, and wings to keep what is on it from reaching you.","cost":[0,0,0,0,0,12],"parts":{"iron":20,"cinderwood":30},"line":"Third stick. The point is now longer than my patience. I admit the progress is linear."},
 {"id":"iron_cleaver","bench":3,"group":"Weapons","name":"Iron Cleaver","desc":"{Damage} damage, 5 stamina. Quick, heavy and one-handed, so a shield fits beside it.","cost":[0,0,0,0,0,12],"parts":{"iron":18,"cinderwood":15},"line":"That is a kitchen implement. Do not tell me what you intend to cook."},
 {"id":"iron_maul","bench":3,"group":"Weapons","name":"Iron Maul","desc":"{Damage} damage, 18 stamina. Ironstone in iron bands. What it hits goes somewhere else.","cost":[0,0,0,0,0,0],"parts":{"iron":30,"ironstone":36,"cinderwood":20},"line":"You have tied a boulder to a stick. I have checked, and the physics is entirely in your favor."},
 {"id":"bolt_thrower","bench":3,"group":"Weapons","name":"Bolt Thrower","desc":"{Damage} damage, one iron bolt every 2.2 s. Stays loaded while you move or use something else.","cost":[0,0,0,0,0,0],"parts":{"iron":20,"cinderwood":30,"mycelium_fiber":18},"line":"A machine that stays angry for you until you need it. This may be your species’ defining invention."},
 {"id":"wooden_arrow","group":"Weapons","name":"Wooden Arrows ×12","quantity":12,"desc":"Sharpened timber shafts for the Canopy Bow. {Damage} damage at full draw.","cost":[10,0,0,0,0,0]},
 {"id":"arrow","bench":2,"group":"Weapons","name":"Alloy Arrows ×12","quantity":12,"desc":"Fiber-bound Cinderwood shafts with alloy tips. {Damage} damage at full draw.","cost":[0,0,0,2,0,0],"parts":{"cinderwood":10,"mycelium_fiber":4}},
 {"id":"iron_bolt","bench":3,"group":"Weapons","name":"Iron Bolts ×12","quantity":12,"desc":"Short, square-pointed bolts. The Bolt Thrower takes nothing else. {Damage} damage.","cost":[0,0,0,0,0,0],"parts":{"iron":3,"cinderwood":10}},
 {"id":"scout_hood","bench":2,"group":"Armor","name":"Scout Hood","desc":"{Armor} armor. 20% slower spore buildup.","cost":[0,0,0,0,0,12],"parts":{"spore_leather":6,"mycelium_fiber":24}},
 {"id":"scout_vest","bench":2,"group":"Armor","name":"Scout Vest","desc":"{Armor} armor. 15% slower spore buildup.","cost":[0,0,0,0,0,24],"parts":{"spore_leather":12,"mycelium_fiber":30}},
 {"id":"scout_legs","bench":2,"group":"Armor","name":"Scout Leggings","desc":"{Armor} armor. 10% slower spore buildup.","cost":[0,0,0,0,0,18],"parts":{"spore_leather":8,"mycelium_fiber":24}},
 {"id":"scout_boots","bench":2,"group":"Armor","name":"Scout Boots","desc":"{Armor} armor. 5% slower spore buildup.","cost":[0,0,0,0,0,12],"parts":{"spore_leather":6,"mycelium_fiber":12}},
 {"id":"canopy_buckler","bench":2,"group":"Armor","name":"Canopy Buckler","desc":"1 armor. {Block strength}% block for {Block cost} stamina. 0.40 s parry window.","cost":[0,0,0,0,0,0],"parts":{"cinderwood":30,"hardcap":16,"mycelium_fiber":18}},
 {"id":"amber_helm","bench":2,"group":"Armor","name":"Amberguard Helm","desc":"{Armor} armor. 3% less knockback.","cost":[0,0,0,8,0,0],"parts":{"hardcap":16,"resin":20}},
 {"id":"amber_plate","bench":2,"group":"Armor","name":"Amberguard Plate","desc":"{Armor} armor. 8% less knockback.","cost":[0,0,0,20,0,0],"parts":{"hardcap":28,"resin":32}},
 {"id":"amber_legs","bench":2,"group":"Armor","name":"Amberguard Greaves","desc":"{Armor} armor. 6% less knockback.","cost":[0,0,0,12,0,0],"parts":{"hardcap":20,"resin":24}},
 {"id":"amber_boots","bench":2,"group":"Armor","name":"Amberguard Boots","desc":"{Armor} armor. 8% less knockback.","cost":[0,0,0,8,0,0],"parts":{"hardcap":12,"resin":16}},
 {"id":"amber_shield","bench":2,"group":"Armor","name":"Amberguard Shield","desc":"{Armor} armor. {Block strength}% block for {Block cost} stamina. 0.25 s parry window.","cost":[0,0,0,16,0,0],"parts":{"hardcap":24,"resin":24}},
 {"id":"dune_hood","bench":3,"group":"Armor","name":"Dunewalker Hood","desc":"{Armor} armor. Heat builds 20% slower.","cost":[0,0,0,0,0,12],"parts":{"salt":12,"mycelium_fiber":24},"line":"A wet scarf and some shade. Your ancestors solved this one before they had numbers."},
 {"id":"dune_vest","bench":3,"group":"Armor","name":"Dunewalker Vest","desc":"{Armor} armor. Heat builds 15% slower.","cost":[0,0,0,0,0,24],"parts":{"salt":24,"mycelium_fiber":36}},
 {"id":"dune_legs","bench":3,"group":"Armor","name":"Dunewalker Leggings","desc":"{Armor} armor. Heat builds 10% slower.","cost":[0,0,0,0,0,18],"parts":{"salt":18,"mycelium_fiber":24}},
 {"id":"dune_boots","bench":3,"group":"Armor","name":"Dunewalker Boots","desc":"{Armor} armor. Heat builds 5% slower.","cost":[0,0,0,0,0,12],"parts":{"salt":12,"mycelium_fiber":12}},
 {"id":"tile_helm","bench":3,"group":"Armor","name":"Tileguard Helm","desc":"{Armor} armor. 8% less lightning damage, 3% less knockback. Heat builds 5% faster.","cost":[0,0,0,0,0,12],"parts":{"iron":8,"roof_tile":16}},
 {"id":"tile_plate","bench":3,"group":"Armor","name":"Tileguard Plate","desc":"{Armor} armor. 16% less lightning damage, 8% less knockback. Heat builds 10% faster.","cost":[0,0,0,0,0,24],"parts":{"iron":20,"roof_tile":32},"line":"You are wearing a roof. I have looked for the flaw in this, and it is mostly the weight."},
 {"id":"tile_legs","bench":3,"group":"Armor","name":"Tileguard Greaves","desc":"{Armor} armor. 8% less lightning damage, 6% less knockback. Heat builds 6% faster.","cost":[0,0,0,0,0,18],"parts":{"iron":14,"roof_tile":22}},
 {"id":"tile_boots","bench":3,"group":"Armor","name":"Tileguard Boots","desc":"{Armor} armor. 8% less lightning damage, 8% less knockback. Heat builds 4% faster.","cost":[0,0,0,0,0,12],"parts":{"iron":8,"roof_tile":14}},
 {"id":"mirror_shield","bench":3,"group":"Armor","name":"Mirror Shield","desc":"{Armor} armor. {Block strength}% block for {Block cost} stamina. 0.32 s parry window, and what you parry stays dazzled 1 s longer.","cost":[0,0,0,0,0,12],"parts":{"iron":16,"stormglass_pane":6},"line":"You have taken a window into a fight. Let it see itself coming."},
 {"id":"hushcap_pack","bench":2,"group":"Armor","name":"Hushcap Pack","desc":"32 extra pack slots and 200 kg more carrying capacity","cost":[0,0,0,0,0,24],"parts":{"hushcap_crown":2,"spore_leather":12},"line":"You killed two of them and moved in. I have stopped asking what your species considers luggage."},
 {"id":"bandage","group":"Healing","name":"Bandages ×3","quantity":3,"desc":"Heals 40 over 8 seconds.","cost":[0,0,4,0,0,2]}]
const INTRO=[
 ["MARA   /   EMERGENCY LINK","Autumn Star broke apart on entry. One human life sign. I’m on your wrist now. Try to keep that arm."],
 ["SURVEY   /   KHEPRI  IX","Atmosphere breathable. Gravity 1.14 g. Category 9 deathworld. Permanent habitation deemed impossible."],
 ["MARA   /   SHIP AI","I checked your homeworld. Earth rates a twelve. You can stop looking so pleased with yourself."]]
var world=BASIN.new()
var weather
var trip=preload("res://expedition.gd").new()
var rescue=preload("res://rescue.gd").new()
var builder=preload("res://build.gd").new()
var food=preload("res://food.gd").new()
var combat=preload("res://combat.gd").new()
var strider=preload("res://strider.gd").new()
var mother=preload("res://mothercap.gd").new()
var stormback=preload("res://stormback.gd").new()
var air=preload("res://clean_air.gd").new()
var yard=preload("res://yard.gd").new()
var grader=preload("res://grader.gd").new()
var creatures=preload("res://creatures.gd").new()
var slumber=preload("res://slumber.gd").new()
var healing=preload("res://healing.gd").new()
var comfort=preload("res://comfort.gd").new()
var belt=preload("res://belt.gd").new()
var beast=null
var carcass=null
var bindings=preload("res://key_bindings.gd").new()
var hud=preload("res://hud.gd").new()
var provisions=preload("res://provisions.gd").new()
var catalog=preload("res://build_catalog.gd").new()
var player=CharacterBody3D.new()
var cam=Camera3D.new()
var beam=MeshInstance3D.new()
var pos=SPAWN
var yaw=0.
var pitch=0.
var bag=[0,0,0,0,0,0]
var gear={}
var inventory=preload("res://inventory.gd").new()
var pack=preload("res://pack.gd").new()
var gate_target=null
var container_target=null
var cap_target=null
var workbench=preload("res://workbench.gd").new()
var forge=preload("res://field_forge.gd").new()
var forge_target=null
var kiln=preload("res://kiln.gd").new()
var kiln_target=null
var elapsed=0.
var last_day_num=0
var warmth=100.
var stamina=75.
var mode="intro"
var page=0
var target=null
var harvest_target=null
var cutting_body=null
var cutter_only=false
var harvest_hit=Vector3.ZERO
var harvest_progress=0.
var prompt=""
var message=""
var message_time=0.
var channel="MARA   /   SHIP AI"
var building=false
var valid_site=false
var scanner=0.
var bob=0.
var save_timer=0.
var recoveries=0
var night_seen=false
var opening_time=0.
var touchdown=false
var heard=false

var diagnostic=false
var day=1.
var aim=Vector3.FORWARD
var test_arg=""
var shelter={"sheltered":false,"roof":false,"walls":0,"warm_heater":false}
var torch=SpotLight3D.new()

func _ready():
 var args=OS.get_cmdline_user_args()
 diagnostic="--verify" in args or "--capture" in args
 if diagnostic: test_arg="--capture" if "--capture" in args else "--verify"
 setup_player()
 setup_beam()
 add_child(cam)
 cam.current=true
 cam.fov=75
 cam.near=.035
 cam.far=970.
 cam.top_level=true
 cam.add_child(torch)
 torch.spot_range=17.
 torch.spot_angle=32
 torch.light_color=Color("b8e1ff")
 torch.light_energy=2.8
 torch.visible=false
 setup_world("")
 add_child(hud)
 hud.game=self
 add_child(provisions)
 provisions.setup(self)
 add_child(slumber)
 slumber.setup(self)
 add_child(pack)
 pack.setup(self)
 add_child(catalog)
 catalog.setup(self)
 add_child(workbench)
 workbench.setup(self)
 add_child(forge)
 forge.setup(self)
 add_child(kiln)
 kiln.setup(self)
 if diagnostic: save_path="user://verify_"+str(OS.get_process_id())+".json"
 touchdown=diagnostic
 if not diagnostic:
  mode="menu"
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  menu=preload("res://flight_menu.gd").new()
  add_child(menu)
  menu.setup(self)
 set_player_pos(world.ground(SPAWN.x,SPAWN.z)+Vector3.UP*.05)
 update_camera()
 if diagnostic: call_deferred("verify")

func setup_player():
 player.collision_layer=4
 player.collision_mask=3
 player.floor_max_angle=deg_to_rad(56.0)
 player.floor_snap_length=0.25
 var cs=CollisionShape3D.new()
 var cap=CapsuleShape3D.new()
 cap.radius=0.30
 cap.height=1.80
 cs.shape=cap
 cs.position=Vector3(0,0.90,0)
 player.add_child(cs)
 add_child(player)
 player.top_level=true

func setup_beam():
 var cyl=CylinderMesh.new()
 cyl.top_radius=0.016
 cyl.bottom_radius=0.022
 cyl.height=1.0
 cyl.radial_segments=6
 beam.mesh=cyl
 var m=StandardMaterial3D.new()
 m.albedo_color=Color("72f7ff")
 m.emission_enabled=true
 m.emission=Color("ff9e4a")
 m.emission_energy_multiplier=3.2
 beam.material_override=m
 beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 beam.visible=false
 add_child(beam)

# Keep the controller and camera in a local physics frame. Terrain, saves and
# other scene children use stable coordinates relative to the crash.
func sync_origin(p):
 var origin=Vector3(snappedf(p.x,512.),0,snappedf(p.z,512.))
 if position!=-origin:
  player.position+=-origin-position
  position=-origin
  for piece in world.timber.logs: piece.body.force_update_transform()
  # Static bodies otherwise stay in the old frame until the next physics tick.
  for body in find_children("*","StaticBody3D",true,false): body.force_update_transform()
 world.wilds.stream(Vector2(p.x,p.z))

func set_player_pos(p):
 sync_origin(p)
 pos=p
 player.position=p+position
 player.velocity=Vector3.ZERO

func has_gear(id):
 return bool(gear.get(id,false))

func scan_range():
 return inventory.Gear.STATS.scanner_mk2["Scan range"] if has_gear("scanner_mk2") else inventory.Gear.BASE["Scan range"]

func cold_mult():
 var m=1.0
 if has_gear("hide_vest"): m-=inventory.Gear.stat("hide_vest","Cold protection",inventory.level("hide_vest"))*.01
 if has_gear("hide_cloak"): m-=inventory.Gear.stat("hide_cloak","Cold protection",inventory.level("hide_cloak"))*.01
 return max(0.25,m)

# What has to happen before the bench will make it at all
func shut(r):
 var level=bench_level()
 var need=r.get("bench",1)
 # Away from a bench nothing can be made anyway, so only a bench you are standing at says no
 if level>0 and level<need: return "Needs a "+builder.bench_model.NAMES[need-1]
 if r.has("near"):
  var bench=builder.nearest_piece(pos,"workbench",3.2)
  if bench and not builder.nearest_piece(bench.pos,r.near,builder.bench_model.NEAR): return "Needs a "+builder.piece_def(r.near).name+" within %d m"%builder.bench_model.NEAR
 return "Beat Old Mother Cap" if r.get("after","")=="mother" and not mother.won else ""
func shut_text(r):
 var why=shut(r)
 return why if why=="" or why.begins_with("Needs") else why+" first"
func bench_level():
 var rec=builder.nearest_piece(pos,"workbench",3.2)
 return rec.level if rec else 0
func can_craft(r):
 if shut(r)!="": return false
 if owned(r) and not r.has("to"): return false
 var available=inventory.stock()
 for i in 6:
  if available[i]<r.cost[i]: return false
 for id in r.get("parts",{}):
  if inventory.stash(id)<r.parts[id]: return false
 return true

# On you, or in storage the bench can reach
func owned(r): return not r.has("quantity") and (inventory.has_item(r.id) or inventory.at_hand(r.id))
# What the bench would do with this recipe now: make it, or take the one you have up a level
func offer(r):
 var level=inventory.level(r.id)
 if not inventory.Gear.LEVELS.has(r.id) or level>=inventory.Gear.TOP or not owned(r): return r
 var up=r.duplicate(true)
 up.to=level+1
 up.cost=r.cost.map(func(n): return inventory.Gear.price(n,up.to))
 for id in up.get("parts",{}): up.parts[id]=inventory.Gear.price(r.parts[id],up.to)
 return up

func need_text(r):
 var need=[]
 if r.cost.max()>0: need.append(builder.cost_text(r.cost))
 for id in r.get("parts",{}): need.append("%d %s"%[r.parts[id],inventory.defs[id].name.to_lower()])
 return "Need "+", ".join(need)+" for "+r.name+(" level %d."%r.to if r.has("to") else ".")

# What the bench you are at could become, or nothing
func bench_upgrade(): return builder.bench_model.NEXT.get(maxi(1,bench_level())+1,{})
func upgrade_bench():
 var rec=builder.nearest_piece(pos,"workbench",3.2)
 var r=bench_upgrade()
 if not rec or r.is_empty(): return false
 if shut(r)!="":
  say(shut_text(r)+".",3.,"WORKBENCH")
  return false
 if not can_craft(r):
  say(need_text(r),3.,"WORKBENCH")
  return false
 if not inventory.spend(r.cost,r.parts): return false
 builder.set_bench(rec,rec.level+1)
 if weather.audio:
  var sound=weather.audio.construction
  sound.play_at(sound.placement(builder.piece_def("workbench")),rec.pos)
 say(r.line,7.)
 save_game()
 return true

func craft_recipe(idx):
 if idx<0 or idx>=RECIPES.size(): return false
 var r=offer(RECIPES[idx])
 if owned(r) and not r.has("to"):
  say(r.name+(" is already at its highest level." if inventory.Gear.LEVELS.has(r.id) else " is already crafted."),2.5,"WORKBENCH")
  return false
 if shut(r)!="":
  say(shut_text(r)+".",3.,"WORKBENCH")
  return false
 if not can_craft(r):
  say(need_text(r),3.0,"WORKBENCH")
  return false
 if not (inventory.raise_gear(r) if r.has("to") else inventory.craft_gear(r)): return false
 if weather.audio:
  var bench=builder.nearest_piece(pos,"workbench",3.2)
  if bench: weather.audio.workshop.craft(r,bench.pos+Vector3.UP)
 if r.has("to"): say("%s is now level %d  /  %s"%[r.name,r.to,inventory.info(r.id)],5.5,"WORKBENCH")
 elif r.has("line"):
  say(r.line,7.)
 elif r.id=="bandage":
  belt.offer(r.id)
  say("Bandages +%d. "%r.quantity+kept(r.id),5.5,"WORKBENCH")
 else: say("Crafted "+r.name+"  /  "+inventory.info(r.id),5.5,"WORKBENCH")
 save_game()
 return true

# Which key something you will want in a hurry is on
func kept(id):
 return "Press %s when you are hurt."%belt.label(belt.place(id))

func open_bench():
 open_screen("bench")
 workbench.open()

func say(text,seconds=6.,sender="MARA   /   SHIP AI"):
 message=text
 message_time=seconds
 channel=sender

func setup_world(key,revision=BASIN.Layout.VERSION):
 add_child(world)
 world.build(key,revision)
 add_child(builder)
 builder.setup(world)
 add_child(food)
 food.setup(world)
 inventory=preload("res://inventory.gd").new()
 inventory.setup(self)
 world.wilds.cap.wearer=inventory
 forge.first_ingot=false
 forge.first_iron=false
 kiln.first_load=false
 food.inventory=inventory
 container_target=null
 add_child(rescue)
 rescue.setup(self)
 trip.setup(self)
 healing.setup(self)
 comfort.setup(self)
 belt.setup(self)
 add_child(combat)
 combat.setup(self)
 add_child(grader)
 grader.setup(self)
 add_child(creatures)
 creatures.setup(self)
 add_child(strider)
 strider.setup(self)
 add_child(mother)
 mother.setup(self)
 add_child(stormback)
 stormback.setup(self)
 air.setup(self)
 yard.setup(self)
 weather=preload("res://basin_weather.gd").new()
 world.add_child(weather)
 weather.setup(self)

# The title scene previews the original world. Recreate its world-dependent
# nodes together before restoring saved resource indices or building pieces.
func select_world(key:String,revision=BASIN.Layout.VERSION,force=false):
 if key=="": revision=0
 if world.layout.key==key and world.layout.generator==revision and not force: return
 harvest_target=null
 cap_target=null
 cutting_body=null
 harvest_progress=0.
 for node in [combat.view,combat,grader,strider,mother,stormback,creatures,food,builder,rescue,world]:
  node.free()
 position=Vector3.ZERO
 world=BASIN.new()
 builder=preload("res://build.gd").new()
 food=preload("res://food.gd").new()
 rescue=preload("res://rescue.gd").new()
 trip=preload("res://expedition.gd").new()
 combat=preload("res://combat.gd").new()
 grader=preload("res://grader.gd").new()
 creatures=preload("res://creatures.gd").new()
 strider=preload("res://strider.gd").new()
 mother=preload("res://mothercap.gd").new()
 stormback=preload("res://stormback.gd").new()
 setup_world(key,revision)
 set_player_pos(world.ground(SPAWN.x,SPAWN.z)+Vector3.UP*.05)
 if menu: menu.apply_prefs()

func start_landing(title,key="",level="Normal"):
 if mode!="menu": return false
 if key=="": key=BASIN.Layout.random_key()
 if not BASIN.Layout.valid(key): return false
 if level not in records.DIFFICULTIES: return false
 difficulty=level
 select_world(key)
 save_path=records.new_path()
 slot_name=title
 if save_path=="" or not persist():
  save_path=""
  return false
 mode="intro"
 touchdown=false
 world.set_day(1.)
 return true

func open_landing(rec):
 if mode!="menu": return false
 save_path=rec.path
 if not load_game():
  save_path=""
  return false
 return true

# For trying the Glass Flats brick set before the kiln exists: start the game with -- --brick-kit
# and the pack is topped up once with what the pieces cost. It does nothing without the flag.
var kit_given=false
func brick_kit():
 if kit_given or "--brick-kit" not in OS.get_cmdline_user_args(): return
 kit_given=true
 for row in [["brick",100],["roof_tile",50],["stormglass_pane",10],["iron",15],["cinderwood",20],["ironstone",10],["timber",10]]: inventory.give(row[0],row[1])

func begin():
 touchdown=true
 set_player_pos(world.ground(SPAWN.x,SPAWN.z)+Vector3.UP*.05)
 update_camera()
 mode="play"
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if not diagnostic else Input.MOUSE_MODE_VISIBLE
 if menu: menu.hide()
 say("An escape pod came down %s. Follow SOS and press E to pick up the survivor. You can build later."%world.layout.bearing(),8.)
 brick_kit()

func pause_play():
 combat.clear_guard()
 combat.cancel_draw()
 mode="pause"
 beam.visible=false
 harvest_progress=0.
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 var ok=save_game()
 if menu: menu.paused(ok)

func resume_play():
 combat.clear_guard()
 if mode=="map" and rescue.chart.preview!=null:
  rescue.chart.preview=null
  building=true
  builder.set_ghost_visible(true)
 pack.hide()
 provisions.hide()
 workbench.hide()
 forge.hide()
 forge.station=null
 kiln.hide()
 kiln.station=null
 mode="play"
 brick_kit()
 if menu: menu.hide()
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if not diagnostic else Input.MOUSE_MODE_VISIBLE

func open_catalog():
 mode="catalog"
 builder.set_ghost_visible(false)
 catalog.open()

func close_catalog(exit_build):
 catalog.hide()
 building=not exit_build
 builder.set_ghost_visible(building)
 resume_play()
 find_target()

func _notification(what):
 if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and mode=="play" and not diagnostic: pause_play()
 if what==NOTIFICATION_WM_CLOSE_REQUEST and mode not in ["intro","menu"]:
  if fallen!="" and not last_saved: record_death()
  else: save_game()

func show_map(links=false):
 var preview=builder.preview_pos if building and builder.ghost_type=="core" and world.rescued else null
 open_screen("map")
 rescue.chart.preview=preview
 rescue.chart.open(self,links)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _input(event):
 if diagnostic: return
 if mode in ["menu","pause"] and menu and menu.current=="controls" and menu.bindings_page.handle(event):
  get_viewport().set_input_as_handled()
  return
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_F11:
   menu.fullscreen()
   get_viewport().set_input_as_handled()
   return
  if event.keycode==KEY_ESCAPE and mode in ["menu","pause"]:
   menu.back()
   get_viewport().set_input_as_handled()
   return
 if mode=="core" and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
  resume_play()
  get_viewport().set_input_as_handled()
  return
 if mode in ["menu","pause","fallen","core","rest"]: return
 if mode=="map":
  rescue.chart.handle(self,event)
  return
 if mode=="pack":
  if pack.handle(event): get_viewport().set_input_as_handled()
  return
 if mode in ["catalog","bench","cook"]:
  var panel=catalog if mode=="catalog" else (workbench if mode=="bench" else provisions)
  if panel.scroll_input(event):
   get_viewport().set_input_as_handled()
   return
 if mode=="catalog":
  if event is InputEventKey and event.pressed and not event.echo:
   var selection=bindings.action(event,true)
   if event.keycode==KEY_ESCAPE or selection in ["pack","build"]:
    close_catalog(selection=="build")
   elif selection.begins_with("slot") and selection!="slot10":
    var slot=int(selection.trim_prefix("slot"))-1
    catalog.reveal(slot)
    catalog.choose(slot)
   get_viewport().set_input_as_handled()
  return
 if mode=="name":
  creatures.name_key(event)
  return
 if event is InputEventMouseMotion and mode=="play":
  var speed=.00235*menu.sensitivity
  yaw-=event.relative.x*speed
  pitch=clamp(pitch-event.relative.y*speed*(-1. if menu.inverted else 1.),-1.43,1.4)
  return
 if mode=="forge":
  if event is InputEventKey and event.pressed and not event.echo:
   if event.keycode==KEY_ESCAPE or bindings.action(event) in ["use","pack","build"]: resume_play()
   get_viewport().set_input_as_handled()
  return
 if mode=="bench":
  if event is InputEventKey and event.pressed and not event.echo:
   if bindings.action(event) in ["use","pack","build"]: resume_play()
   else: workbench.shortcut(event.keycode)
   get_viewport().set_input_as_handled()
  return
 if mode=="play":
  play_input(event)
  return
 var primary=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
 var key=0
 if event is InputEventKey and event.pressed and not event.echo: key=event.keycode
 if key==0 and not primary: return
 if mode=="intro":
  if key==KEY_ESCAPE: begin()
  elif primary or key in [KEY_E,KEY_ENTER,KEY_SPACE]:
   if not touchdown:
    touchdown=true
    update_camera()
   elif page<INTRO.size()-1: page+=1
   else: begin()
  return

 if mode=="contact":
  if primary or key in [KEY_ENTER,KEY_E,KEY_SPACE]:
   page+=1
   if page>2:
    heard=true
    resume_play()
    say("I’ve marked Issa’s pod on your map. Press M to check the route.",7.)
    save_game()
  return
 if mode=="cook":
  if key==KEY_ESCAPE or bindings.action(event) in ["pack","use"]:
   resume_play()
  elif key==KEY_0 or (key>=KEY_1 and key<=KEY_9):
   provisions.shortcut(9 if key==KEY_0 else key-KEY_1)
  elif key in [KEY_UP,KEY_DOWN]:
   provisions.select(posmod(provisions.selected+(1 if key==KEY_DOWN else -1),provisions.rows.size()))
  elif key in [KEY_ENTER,KEY_SPACE]: provisions.use_selected(false)
  else: return
  get_viewport().set_input_as_handled()
  return

# Menus and text editors use their own shortcuts. Translate only play controls.
func play_input(event):
 if not (event is InputEventMouseButton or event is InputEventKey): return
 if event is InputEventKey and event.echo: return
 if event is InputEventKey and event.keycode==KEY_ESCAPE:
  if event.pressed:
   if building:
    building=false
    builder.set_ghost_visible(false)
   else: pause_play()
  return
 var action=bindings.action(event,building)
 if action=="attack" and combat.held==combat.BOW:
  if event.pressed: combat.attack()
  else: combat.loose()
  return
 if not event.pressed: return
 if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  var step=1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1
  if building: builder.rotate_piece(step)
  elif combat.held==3: grader.cycle_mode(step)
  return
 if action.begins_with("slot"):
  var idx=int(action.trim_prefix("slot"))-1
  if building:
   if idx<9: builder.select_in_category(idx)
  else:
   var item=inventory.hotbar[idx]
   if inventory.use(item) and item not in food.pantry: save_game()
  return
 match action:
  "attack":
   if combat.held==3 and not healing.busy(): grader.apply(bindings.held("sprint"))
  "block":
   if combat.held==3: grader.cycle_mode(1)
   else:
    combat.press_guard()
    if combat.held==combat.BOW: combat.cancel_draw()
  "place","use": interact()
  "remove": dismantle_aimed()
  "rotate": builder.rotate_piece(-1 if bindings.held("sprint") else 1)
  "map": show_map()
  "rest":
   if combat.held==3 and not can_rest(): grader.cycle_mode(1)
   else: rest()
  "drive": trip.toggle_drive()
  "order":
   if is_instance_valid(beast) and beast.pet:
    creatures.pets.order(beast)
    find_target()
   elif yard.target:
    yard.turn()
    find_target()
  "pack":
   if building: open_catalog()
   else: open_screen("pack")
   get_viewport().set_input_as_handled()
  "scan":
   scanner=8.
   if world.rescued and trip.powered(): trip.radio.listen()
  "dodge": try_dodge()
  "jump":
   if creatures.life.drape.pull(): pass
   elif combat.ready_to_dodge(): try_dodge()
   elif combat.dodging<=0. and player.is_on_floor() and stamina>=8:
    player.velocity.y=5.9
    stamina-=8
  "build":
   trip.end_drive()
   combat.cancel_draw()
   building=not building
   builder.set_ghost_visible(building)
   if building:
    beam.visible=false
    harvest_progress=0.
  "sit": comfort.sit()
  "meal","wrap","drink": belt.press(bindings.defaults[action])
  "lamp": torch.visible=not torch.visible
  "mini": menu.show_minimap(not hud.minimap.shown)
  "save":
   if save_game(): say("Flight record saved.",2.)

func try_dodge():
 if not player.is_on_floor() or player.velocity.y>0. or building or combat.held==3: return false
 # Use the current look direction even if the mouse moved since the last frame.
 aim=Vector3(-sin(yaw),0,-cos(yaw))
 return combat.dodge(walk_input())

func walk_input():
 var move=Vector3.ZERO
 if bindings.held("forward"): move+=aim
 if bindings.held("back"): move-=aim
 if bindings.held("right"): move+=aim.cross(Vector3.UP)
 if bindings.held("left"): move-=aim.cross(Vector3.UP)
 return move

func update_camera():
 aim=Vector3(-sin(yaw),0,-cos(yaw))
 cam.position=player.position+Vector3.UP*(1.66+sin(bob)*.029-comfort.drop())
 cam.h_offset=0.
 cam.v_offset=0.
 cam.rotation=Vector3(pitch,yaw,0)+combat.kick+strider.camera_shake()+mother.camera_shake()+stormback.camera_shake()

const GRAVITY=11.2
func move_player(delta,move,sprint):
 var hurt=healing.busy()
 if move.length()>.01: comfort.stand()
 var speed=2.2 if combat.blocking else (healing.WRAP_SPEED if hurt else 4.5)
 if combat.dodging>0.:
  # The final frame may cover only a fraction of a step.
  speed=combat.DODGE_SPEED*minf(1.,combat.dodging/maxf(delta,.00001))
  move=combat.dodge_dir
 elif combat.blocking: pass
 elif trip.driving and not building:
  speed=trip.DRIVE_SPEED
 elif sprint and not hurt and inventory.weight<=inventory.max_kg() and stamina>1 and move.length()>.1:
  speed=7.6
  stamina=max(0.,stamina-delta*12.)
 else: stamina+=delta*15*food.stamina_recovery()*world.wilds.cap.recovery()*world.wilds.flats.weather.recovery()
 stamina=min(stamina,food.max_stamina())
 var running=speed>4.5
 if inventory.weight>inventory.max_kg() and combat.dodging<=0.: speed*=.65
 speed*=world.wilds.cap.discoveries.traction(world.wilds,pos)*creatures.life.drape.drag()
 var horiz=move.normalized()*speed if move.length()>.01 else Vector3.ZERO
 var prev_pos=player.position
 var was_on_floor=player.is_on_floor()
 player.velocity.x=horiz.x
 player.velocity.z=horiz.z
 if not was_on_floor:
  player.velocity.y-=GRAVITY*delta
 elif player.velocity.y<0:
  player.velocity.y=0.
 player.move_and_slide()
 if was_on_floor and horiz.length()>.05 and combat.dodging<=0.:
  var moved_h=Vector2(player.position.x-prev_pos.x,player.position.z-prev_pos.z).length()
  if moved_h<horiz.length()*delta*.75:
   try_step_up(prev_pos,horiz,delta)
 pos=player.position-position
 var flat=Vector2(pos.x,pos.z)
 # The streamed mesh is a height field. Keep the player above it even
 # when multiple controller steps run before new collision shapes sync.
 if maxf(absf(flat.x),absf(flat.y))>54. and player.velocity.y<=0.:
  var floor_y=world.height(flat.x,flat.y)
  if pos.y<floor_y-.04:
   pos.y=floor_y+.01
   player.position=pos+position
   player.velocity.y=0.
 var confined=world.player_limit(flat)
 if confined!=flat:
  pos.x=confined.x
  pos.z=confined.y
  player.position=pos+position
 if weather.audio:
  var travel=Vector2(player.position.x-prev_pos.x,player.position.z-prev_pos.z)
  weather.audio.footsteps.advance(self,travel.length() if move.length()>.05 else 0.,running,speed,weather.audio.volume)
 sync_origin(pos)
 if player.is_on_floor() and move.length()>.05:
  bob+=move.length()*speed*delta*1.8
 update_camera()

func try_step_up(prev_pos,horiz,delta):
 var max_step=0.48
 var dir=Vector3(horiz.x,0.,horiz.z).normalized()
 var step_dist=horiz.length()*delta
 var probe=dir*(0.34+step_dist)
 var space=get_world_3d().direct_space_state
 var rfrom=prev_pos+probe+Vector3.UP*(max_step+0.08)
 var rto=prev_pos+probe-Vector3.UP*0.05
 var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(rfrom,rto,3))
 if hit.is_empty() or hit.normal.y<0.65: return
 var dy=hit.position.y-prev_pos.y
 if dy<=0.02 or dy>max_step: return
 var lift=dy+0.02
 if player.test_move(Transform3D(player.basis,prev_pos),Vector3.UP*lift): return
 var fwd=dir*maxf(step_dist,0.14)
 if player.test_move(Transform3D(player.basis,prev_pos+Vector3.UP*lift),fwd): return
 player.position=Vector3(prev_pos.x+horiz.x*delta,hit.position.y+0.01,prev_pos.z+horiz.z*delta)
 player.velocity.y=0.

func find_target():
 gate_target=null
 cap_target=null
 forge_target=null
 kiln_target=null
 target=null
 beast=null
 carcass=null
 harvest_target=null
 cutter_only=false
 container_target=null
 yard.target=null
 prompt=""
 if building:
  var free_place=bindings.held("free")
  valid_site=builder.update_preview(cam,pos,inventory.stock(),free_place)
  var d=builder.piece_def(builder.selected)
  if valid_site:
   var tag="SNAP" if builder.preview_snapped else "FREE"
   prompt="LMB / E    Place "+d.name+" ("+builder.cost_text(d.cost,d.get("parts",{}))+")  ["+tag+"]"
   if d.id=="core": prompt="LMB / E    Place Core    /    2 alloy, 1 crystal"
  else:
   prompt=d.name+"    /    "+(builder.preview_reason if builder.preview_reason!="" else "Cannot place here")
  if d.id=="core" and world.rescued: prompt+="    /    M  Preview area"
  return
 gate_target=builder.fences.aimed(self)
 if gate_target:
  prompt="E    "+("Close " if gate_target.swing else "Open ")+builder.piece_def(gate_target.id).name
  return
 # Somebody standing at a chest, a forge or a kiln is who you mean, if you look at them
 var met=rescue.faced()
 container_target=null if met else builder.Storage.aimed(self)
 if container_target:
  prompt="E    Open "+container_target.title
  return
 if not builder.forges.is_empty() and not met:
  forge_target=forge.aimed(self)
  if forge_target:
   prompt=forge.prompt(forge_target,elapsed)
   return
 if not builder.kilns.is_empty() and not met and not rescue.seven.speaks():
  kiln_target=kiln.aimed(self)
  if kiln_target:
   prompt=kiln.prompt(self,kiln_target)
   return
 prompt=trip.prompt()
 if prompt!="": return
 prompt=rescue.interaction()
 if prompt!="": return
 prompt=strider.prompt()
 if prompt!="": return
 prompt=mother.prompt()
 if prompt!="": return
 beast=creatures.aimed(3.)
 if beast: prompt=creatures.prompt(beast)
 if prompt!="": return
 carcass=creatures.carcass_near()
 if carcass:
  prompt=creatures.carcass_prompt(carcass)
  return
 prompt=yard.prompt()
 if prompt!="": return
 var best=4.
 for n in world.nodes+food.plants:
  if n.taken: continue
  var d=n.root.position+Vector3.UP*.7-cam.position+position
  var dist=d.length()
  var alignment=aim.dot(Vector3(d.x,0,d.z).normalized())
  if dist>3.35 or (alignment<.45 and dist>1.55): continue
  var score=dist-alignment*1.4
  if score<best:
   best=score
   target=n
 if target:
  if target.has("plant"): prompt="E    Gather "+food.KINDS[target.type].label+"    +"+str(target.amount)
  else: prompt="E    Gather "+LABELS[NODE_TO_BAG[target.type]]+"    +"+str(NODE_YIELD[target.type])
  find_harvest()
  append_cut_prompt()
  return
 var fixture=near_fixture()
 if fixture!="":
  var bed_prompt="E / R    Rest until morning" if fmod(elapsed,Clock.DAY)>=Clock.SUNSET else "E / R    Rest after sunset"
  if fixture=="bed": bed_prompt+="    /    "+comfort.line()
  prompt={"core":"E    Manage settlement","bed":bed_prompt,"beacon":"E    Listen for survivors","heater":"E    Cook   /   Frontier heater","outpost_range":"E    Cook   /   Outpost stove","juice_press":"E    Press juice    /    %d Capfruit"%food.def("juice").need.capfruit,"workbench":"E    Use Workbench"}[fixture]
 if fixture!="bed" and can_rest(): prompt+=("    /    " if prompt!="" else "")+"R    Rest until morning    /    "+comfort.line()
 if prompt!="":
  find_harvest()
  append_cut_prompt()
  return
 var cap=world.wilds.cap
 find_harvest()
 if cap.density>0. or world.Landscape.distance_left(Vector2(pos.x,pos.z))<0.:
  if harvest_target and harvest_target.kind in ["ore","blackstone","mineral"]:
   cutter_only=true
   prompt="HOLD LMB    "+cut_label() if combat.held==0 else "Equip the cutter to mine "+inventory.defs[harvest_target.id].name
   return
  var close=cap.nearby(self,3.15)
  if not close.is_empty():
   cap_target=close[0][1]
   var verb=cap.Forage.VERB.get(cap_target.id,"Gather")
   prompt="E    %s %s    +%d"%[verb,inventory.defs[cap_target.id].name,cap_target.amount]
   append_cut_prompt()
   return
 if grader.active():
  prompt=grader.prompt()
  return
 if harvest_target:
  prompt="HOLD LMB    "+cut_label() if combat.held==0 else "Switch to the cutter in your pack" if "cutter" not in inventory.hotbar else "%s    Switch to the cutter"%inventory.key_label(inventory.hotbar.find("cutter"))
 if prompt=="": prompt=trip.pad_prompt()
 if prompt=="": prompt=air.prompt()

func harvest_amount(rec):
 return rec.amount+(rec.get("bonus",inventory.Gear.STATS.cutter_mk2["Bonus yield"]) if has_gear("cutter_mk2") else 0)

func mixed_yield(rec):
 var rock=rec.kind=="blackstone" or (rec.kind=="mineral" and rec.id=="ironstone")
 var extra=3 if rock else 1
 if has_gear("cutter_mk2") and (rock or rec.get("index",-1)==0): extra+=1
 return ["stone" if rock else "timber",harvest_amount(rec),rec.id if rock else "cinderwood",extra]

func mixed_text(pair):
 return "+%d %s   +%d %s"%[pair[1],inventory.defs[pair[0]].name,pair[3],inventory.defs[pair[2]].name]

func cut_label():
 if harvest_target.kind=="mineral": return world.wilds.flats.label(self,harvest_target)
 if harvest_target.kind=="blackstone": return "Mine  "+mixed_text(mixed_yield(harvest_target))
 if harvest_target.id is String and harvest_target.kind in ["log","stump"]:
  return ("Clear stump  " if harvest_target.kind=="stump" else "Cut log  ")+mixed_text(mixed_yield(harvest_target))
 if harvest_target.kind=="tree" and harvest_target.has("key"): return "Fell Cinder tree    /    4 logs"
 match harvest_target.kind:
  "ore": return "Mine Alloy ore    +%d"%harvest_amount(harvest_target)
  "tree": return "Fell Tree    /    %d logs"%world.timber.count_logs(harvest_target)
  "log": return "Cut Log    +%d Timber"%harvest_amount(harvest_target)
  "stump": return "Remove Stump    +1 Timber"
 return "Mine Boulder    +%d Stone"%harvest_amount(harvest_target)

func append_cut_prompt():
 cutter_only=true
 if harvest_target and combat.held==0: prompt+="    /    HOLD LMB    "+cut_label()

# Aim at the beacon to sample distress calls after the rescue.
# In a small cabin everything is in reach, so the one you are looking at wins, then the closest
func near_fixture():
 var best=""
 var score=-9.
 for id in ["workbench","heater","outpost_range","juice_press","beacon","core","bed"]:
  if id=="beacon" and heard and not world.rescued: continue
  var f=builder.nearest_bed(pos,2.5) if id=="bed" else builder.nearest_piece(pos,id,3.2 if id=="workbench" else 3.5)
  if not f: continue
  var to=(builder.bed_center(f) if id=="bed" else f.pos)-pos
  to.y=0.
  var s=aim.dot(to.normalized())-to.length()*.3
  if id=="beacon" and world.rescued and s<-.1: continue
  if s>score:
   score=s
   best=id
 return best

func can_rest():
 if builder.nearest_bed(pos,2.5): return true
 if not heard: return false
 return builder.nearest_piece(pos,"beacon",3.5)!=null or (shelter.sheltered and builder.nearest_heat(pos,3.5)!=null)

func rest():
 if not can_rest(): return
 if fmod(elapsed,Clock.DAY)<Clock.SUNSET:
  say("The sun is still up, and you’re not tired. Rest opens at sunset.",4.)
  return
 if diagnostic: pass_night()
 else: slumber.begin()

# What a night's rest does, once it is dark
func pass_night():
 trip.end_drive()
 elapsed=(floor(elapsed/Clock.DAY)+1.)*Clock.DAY
 warmth=100.
 air.slept()
 comfort.slept()
 healing.waits.clear()
 healing.mending=0.
 combat.health=combat.max_health()
 combat.venom=0.
 creatures.clear_wild()
 refresh_daily()
 say(slumber.morning(),7.)
 save_game()

func open_screen(which,box=null):
 combat.cancel_draw()
 building=false
 builder.set_ghost_visible(false)
 beam.visible=false
 harvest_progress=0.
 mode=which
 if which=="pack": pack.open(box)
 if which=="cook": provisions.open(which)

func eat_food(d,slot=-1,replace_index=-1,quiet=false):
 if d.has("heals"): return healing.use(d,slot)
 # Nobody wastes the cure
 if d.get("cures",false) and combat.venom<=0.:
  say("You are not poisoned. Keep it for when you are.",3.,"SUIT   /   PACK")
  return false
 var result=food.eat(d.id,replace_index)
 if result=="none": return false
 if result=="full":
  # Out in the world there is no time to be asked
  if mode=="play": return eat_food(d,slot,belt.give_way(d.id),quiet)
  pack.choose_food(d.id,slot,false)
  return false
 # Changing meals can lower a maximum even while play is paused.
 stamina=minf(stamina,food.max_stamina())
 combat.health=minf(combat.health,combat.max_health())
 if slot>=0 and slot<inventory.slots.size():
  var stack=inventory.slots[slot]
  if stack and stack[0]==d.id:
   stack[1]-=1
   if stack[1]==0: inventory.slots[slot]=null
 if not d.get("cures",false): belt.offer(d.id)
 if quiet: return true
 var line=food.first_line(d.id)
 if line!="": say(line,7.)
 else: say(("Drank" if food.is_drink(d.id) else "Ate")+"  /  "+d.name,2.,"SUIT   /   PACK")
 save_game()
 return true

func cook_food(d,count=1):
 if mode!="cook": return
 var station=near_fixture()
 if station!=provisions.station or d not in provisions.rows: return
 if food.cook(d,station,count):
  if weather.audio:
   var stove=builder.nearest_piece(pos,station,3.5)
   if stove: weather.audio.workshop.cook(d.id,stove.pos+Vector3.UP)
  var quantity="  ×%d"%count if count>1 else ""
  var line=food.cooking_line(d)
  if d.has("heals"): belt.offer(d.id)
  if line!="": say(line,7.)
  elif d.has("heals"): say("Brewed  /  "+d.name+quantity+". "+kept(d.id),4.,"SUIT   /   KITCHEN")
  else: say(("Brewed" if food.is_drink(d.id) else "Cooked")+"  /  "+d.name+quantity,2.,"SUIT   /   KITCHEN")
  save_game()
 elif food.can_cook(d,station): say("Make room in your pack for the cooked food.",3.,"SUIT   /   KITCHEN")
 else: say("You need "+food.need_text(d)+".",3.,"SUIT   /   KITCHEN")

func find_harvest():
 harvest_target=null
 var space=get_world_3d().direct_space_state
 var rfrom=cam.global_position
 var rto=rfrom-cam.global_basis.z*4.3
 var rq=PhysicsRayQueryParameters3D.create(rfrom,rto,3|world.timber.WOOD)
 var rhit=space.intersect_ray(rq)
 if not rhit.is_empty() and rhit.collider and rhit.collider.has_meta("harvestable"):
  var hrec=rhit.collider.get_meta("harvestable")
  if not hrec.taken:
   harvest_target=hrec
   harvest_hit=rhit.position-position

func harvest_sound(kind,point):
 if weather.audio: weather.audio.harvesting.strike(kind,point)

func update_harvest(dt):
 work_on_target(dt,bindings.held("use"))
 if weather.audio: weather.audio.harvesting.cutting(beam.visible,weather.audio.volume)

func work_on_target(dt,holding):
 var before=strider.cuts
 if mother.gift.work(dt,holding):
  harvest_progress=0.
  aim_beam(mother.gift.work_at())
  return
 if strider.work(dt,holding):
  harvest_progress=0.
  aim_beam(strider.work_at())
  if weather.audio and strider.cuts>before:
   weather.audio.harvesting.dress("strider",before,strider.work_at())
  return
 # Use the stage before rewards. A lean Cinderling can skip the meat stage.
 before=carcass.cuts if is_instance_valid(carcass) else 0
 if creatures.cut(dt,holding):
  harvest_progress=0.
  aim_beam(creatures.center(carcass))
  if weather.audio and carcass.cuts>before:
   weather.audio.harvesting.dress(carcass.kind,before,creatures.center(carcass))
  return
 if building or not harvest_target or healing.busy():
  harvest_progress=0.
  beam.visible=false
  return
 if cutting_body!=harvest_target.body:
  cutting_body=harvest_target.body
  harvest_progress=0.
 var active=(combat.held==0 and not combat.blocking and bindings.held("attack")) or (holding and not cutter_only and not target and not beast)
 if not active:
  harvest_progress=max(0.,harvest_progress-dt*2.5)
  beam.visible=false
  return
 var spd=inventory.Gear.STATS.cutter_mk2["Gather speed"] if has_gear("cutter_mk2") else 1.0
 var previous=harvest_progress
 harvest_progress+=(dt*spd)/harvest_target.duration
 if harvest_target.kind not in ["rock","ore","blackstone","mineral"] and (previous==0. or int(previous*9.)!=int(harvest_progress*9.)):
  world.timber.spray(harvest_hit)
 if harvest_target.kind=="rock": creatures.shards.mined(harvest_target.pos)
 aim_beam(harvest_hit)
 if harvest_progress>=1.0:
  complete_harvest(harvest_target)

func aim_beam(at):
 var wrist=cam.global_transform*combat.arms.nozzle(cam.global_transform.affine_inverse()*(at+position))-position
 var d=at-wrist
 var dist=max(0.05,d.length())
 beam.visible=true
 beam.position=(wrist+at)*.5
 beam.quaternion=Quaternion(Vector3.UP,d.normalized())
 var pulse=1.+.25*sin(world.world_time*38.)
 beam.scale=Vector3(pulse,dist,pulse)

func complete_harvest(hrec):
 harvest_progress=0.
 harvest_target=null
 beam.visible=false
 if hrec.taken or not is_instance_valid(hrec.body): return
 if hrec.kind=="mineral":
  world.wilds.flats.mine(self,hrec)
  return
 if hrec.kind=="tree" and hrec.has("key"):
  world.wilds.cap.fell(world.wilds,hrec)
  say("Cut the four logs for timber and Cinderwood. The stump yields more of both.",4.,"SUIT   /   CUTTER")
  save_game()
  return
 if hrec.kind=="blackstone" or (hrec.id is String and hrec.kind in ["log","stump"]):
  var pair=mixed_yield(hrec)
  if not inventory.gather_pair(pair[0],pair[1],pair[2],pair[3]):
   say("Pack full. Make room for both materials.",3.,"SUIT   /   PACK")
   return
  if hrec.kind=="blackstone":
   var cap=world.wilds.cap
   cap.picked[hrec.key]=true
   cap.ore.set_mined(world.wilds,hrec,true)
   harvest_sound("blackstone",hrec.pos)
  else: world.timber.collect(hrec)
  say(mixed_text(pair),2.8,"SUIT   /   CUTTER")
  save_game()
  return
 if hrec.kind=="ore":
  world.wilds.cap.mine(self,hrec)
  return
 var done=world.timber.collect(hrec) if hrec.kind in ["stump","log"] else world.harvest_item(hrec.id)
 if not done: return
 if done.kind=="tree":
  world.timber.fell(done)
  food.refresh(int(elapsed/Clock.DAY))
  say("Cut the fallen logs for timber. Clear the stump for one more.",3.5,"SUIT   /   CUTTER")
  save_game()
  return
 var amt=harvest_amount(done)
 bag[done.bag_idx]+=amt
 if done.kind=="rock": harvest_sound("rock",done.pos)
 food.refresh(int(elapsed/Clock.DAY))
 if done.kind=="log" and bag[0]==amt and builder.pieces.size()==0:
  say("Timber +%d. "%amt+"Mine a boulder for stone. Press B, then Tab, and choose Stations to find the workbench.",6.)
 elif done.bag_idx==1 and bag[1]==amt and builder.pieces.size()==0:
  say("Solid stone. Press B to build, then Tab for the catalog. The workbench is under Stations.",6.)
 else:
  say(("Mined" if done.kind=="rock" else "Harvested")+"  /  "+LABELS[done.bag_idx]+"  +"+str(amt),1.8,"SUIT   /   CUTTER")
 save_game()

func dismantle_aimed():
 if not building or not builder.aim_dismantle:
  return
 var rec=builder.aim_dismantle
 var d=builder.piece_def(rec.id)
 if forge.WORKS.has(rec.id) and rec.queued+rec.ready>0:
  say("Finish or cancel the queue and collect the %s before dismantling."%forge.WORKS[rec.id].name,4.)
  return
 if rec.id=="kiln" and kiln.busy(rec):
  say("Finish or cancel the queue and collect the ledge before dismantling.",4.)
  return
 if rec.has("stock") and inventory.used(rec.stock)>0:
  say("Empty "+rec.title+" before dismantling it.",3.)
  return
 var parts=builder.refund_parts(rec)
 yard.give_back(rec)
 var refund=builder.remove_piece(rec)
 if refund:
  if weather.audio:
   var sound=weather.audio.construction
   sound.play_at(sound.removal(d),rec.pos)
  for i in 6: bag[i]+=refund[i]
  for key in parts: inventory.give(key,parts[key])
  builder.aim_dismantle=null
  say("Dismantled "+d.name+"  /  Refunded "+builder.cost_text(refund,parts),2.4,"SUIT   /   BUILD")
  save_game()

func interact():
 find_target()
 if building:
  if not valid_site:
   if weather.audio: weather.audio.construction.blocked()
   say(builder.preview_reason if builder.preview_reason!="" else "Find clear ground or snap to an existing piece.",3.)
   return
  var d=builder.piece_def(builder.selected)
  if not inventory.spend(d.cost,d.get("parts",{})):
   if weather.audio: weather.audio.construction.blocked()
   return
  var placed=builder.place_piece(d.id,builder.preview_pos,builder.preview_rot)
  if weather.audio:
   var sound=weather.audio.construction
   sound.play_at(sound.placement(d),placed.pos)
  if d.id in inventory.STORAGE:
   say("Leave build mode and press E to open storage. Shift-click to transfer a stack.",5.)
  elif d.id=="core":
   say("Settlement Core placed. Leave Build Mode and press E at the Core to check its status.",6.)
  elif d.id=="forge":
   say("Leave build mode and aim at the forge. Press E to smelt Capwood ore with timber.",6.)
  elif d.id=="brick_forge":
   say("Leave build mode and aim at the Brick Forge. Press E to smelt iron ore with Cinderwood. It keeps working while you are out.",7.)
  elif d.id=="kiln":
   say("Leave build mode and aim at the Kiln. Press E to fire a load, or order from Seven at the Core under Production.",7.)
  elif d.id=="workbench":
   say("Workbench ready. Exit build mode (B) and press E at the bench to craft tools, weapons and armor. You can upgrade it there too.",6.)
  elif builder.pieces.size()==1:
   say("First piece down. Tab opens the build catalog. Use R or the mouse wheel to rotate a piece.",7.)
  elif d.id=="beacon" and not heard:
   say("Distress beacon online. Press B to exit build mode, then E at the beacon to listen on the emergency band.",6.)
  elif d.id in builder.TRANSIT_PADS:
   if builder.transit_model.PADS[d.id].base: say(d.name+" online. Step on it to choose where to go. Every one-crystal pad brings you back to the nearest base.",7.)
   elif trip.base_key()=="": say(d.name+" online. It needs a Base Waystone to bring you to.",6.)
   else: say(d.name+" online. Step on it and you’re back at "+trip.pad_record(trip.base_key()).title+".",6.)
  elif d.id=="heater":
   say("Heater online. Put a roof and walls around it to hold the warmth through the night.",5.)
  elif d.id=="outpost_hearth":
   say("Fire’s lit. With a roof and walls around it, this room stays warm all night.",5.)
  elif d.id=="outpost_range":
   say("Range is hot. Leave build mode and press E to cook. It warms the room too.",5.)
  elif d.id=="juice_press":
   say("Leave build mode and press E at the press. %d capfruits make one juice."%food.def("juice").need.capfruit,5.)
  else:
   say("Built "+d.name,1.5,"SUIT   /   BUILD")
  find_target()
  save_game()
  return
 if gate_target:
  var issue=builder.fences.toggle(builder,gate_target,pos)
  if issue!="": say(issue,2.)
  else:
   if weather.audio: weather.audio.construction.gate(gate_target)
   save_game()
  find_target()
  return
 if yard.target:
  if yard.use(): find_target()
  return
 if container_target:
  open_screen("pack",container_target)
  return
 if forge_target:
  open_screen("forge")
  forge.open(forge_target)
  return
 if kiln_target:
  open_screen("forge")
  kiln.open(kiln_target)
  return
 if trip.interact() or rescue.interact():
  find_target()
  return
 if strider.prompt()!="":
  strider.interact()
  find_target()
  return
 if mother.interact():
  find_target()
  return
 if beast and creatures.interact(beast):
  find_target()
  return
 if carcass: return # held, not tapped: see update_harvest
 if cap_target:
  world.wilds.cap.collect(self,cap_target)
  find_target()
  return
 if target and target.has("plant"):
  var kind=food.KINDS[target.type]
  var first=not food.seen.has("found_"+kind.food)
  food.seen["found_"+kind.food]=true
  food.gather(target,int(elapsed/Clock.DAY))
  if target.type!=5: harvest_sound("plant",target.root.position)
  if first and target.type==3: say("Edible, for you. Tab opens your pack. Two of them roasted at a heater go a lot further. Fell the tree and the fruit goes with it.",8.)
  elif first and target.type==4: say("Emberroot. Your skin temperature went up just holding it. Cook it with Fleetling meat at a heater for ember ribs.",7.)
  elif first and target.type==5: say("Three tins of coffee survived reentry. Nothing else in that locker did. I’m told this is the correct priority.",7.)
  else: say("Recovered  /  "+kind.label+"  +"+str(target.amount),1.8,"SUIT   /   PACK")
  find_target()
  return
 if target:
  var t=target.type
  var bi=NODE_TO_BAG[t]
  var amt=NODE_YIELD[t]
  target.taken=true
  target.root.visible=false
  bag[bi]+=amt
  if t==1:
   food.pantry.reed_heart+=1
   harvest_sound("plant",target.root.position)
  if t==0 and bag[3]==2: say("Alloy is scarce here. In the Capwood, look for rusty seams. A Frontier Field Forge can turn that ore into alloy.",7.)
  elif t==1 and bag[2]==2: say("Reed fiber is waterproof — good for roofing panels. Save the heart for broth or stew at an Outpost stove.",6.)
  elif t==2 and bag[4]==1: say("Flux crystal — powers heaters, beacons, and tool upgrades.",5.)
  else: say("Recovered  /  "+LABELS[bi]+"  +"+str(amt),1.8,"SUIT   /   PACK")
  find_target()
  return
 var fixture=near_fixture()
 if fixture=="core":
  open_screen("core")
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  menu.manage_core(builder.nearest_piece(pos,"core",3.5))
  return
 if fixture=="bed":
  rest()
  return
 if fixture=="workbench":
  open_bench()
  return
 if fixture=="beacon":
  if world.rescued:
   trip.radio.listen()
   return
  combat.cancel_draw()
  mode="contact"
  page=0
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  return
 if fixture in ["heater","outpost_range"]:
  open_screen("cook")
  return
 if fixture=="juice_press":
  press_fruit(builder.nearest_piece(pos,"juice_press",3.5))
  return
 if not harvest_target:
  scanner=5.

# One pull of the press. Fruit in settlement storage counts as well as your pack
func press_fruit(rec):
 var need=food.def("juice").need
 if inventory.pay(need,"juice",1):
  builder.kitchen.squeeze(rec.node)
  if weather.audio: weather.audio.workshop.squeeze(rec.pos+Vector3.UP*.7)
  say("Pressed %d capfruits into 1 juice. Find it under Drinks in your pack."%need.capfruit,3.,"SUIT   /   PACK")
  save_game()
 elif inventory.stash("capfruit")<need.capfruit: say("The press needs %d capfruits. They grow beside trees in the basin."%need.capfruit,4.)
 else: say("Make room in your pack for the juice.",3.,"SUIT   /   PACK")

func refresh_daily():
 var cur_day=int(elapsed/Clock.DAY)
 if cur_day>last_day_num:
  last_day_num=cur_day
  world.regrow_reeds()
  food.refresh(cur_day)
  world.wilds.cap.refresh(world.wilds,cur_day)

func climate(dt):
 refresh_daily()
 var cycle=fmod(elapsed,Clock.DAY)
 day=Clock.sunlight(cycle)
 world.set_day(day)
 shelter=builder.shelter_state(pos)
 air.tick(dt)
 yard.tick(dt)
 weather.tick(dt)
 if cycle<Clock.SUNSET:
  night_seen=false
  if weather.rain>.06 and not weather.dry:
   # Rain chills a warm suit but cannot cause a daytime retrieval.
   warmth-=minf(maxf(0.,warmth-55.),dt*.12*weather.rain*(1.-food.cold_resist())*cold_mult())
  else:
   warmth=min(100.,warmth+dt*6.)
 else:
  if not night_seen:
   say("Temperature falling. Get under a roof with walls, place a heater, or return to the wreck for emergency heat.",7.)
   night_seen=true
  if shelter.sheltered and shelter.warm_heater:
   warmth=min(100.,warmth+dt*8.)
  elif shelter.sheltered:
   warmth=min(100.,warmth+dt*2.5)
  elif shelter.warm_heater:
   warmth=min(100.,warmth+dt*4.)
  elif pos.distance_to(WRECK_POS)<7.5:
   warmth=min(100.,warmth+dt*3.)
  else:
   warmth-=dt*.202*(1.-food.cold_resist())*cold_mult()*weather.exposure()
 if warmth<=0.:
  if end_run("Exposure"): return
  recoveries+=1
  warmth=80.
  healing.fallen()
  comfort.lost()
  creatures.clear_wild()
  trip.recover()
  elapsed=(floor(elapsed/Clock.DAY)+1.)*Clock.DAY
  say("Emergency retrieval. You’re back at a safe landing. Your supplies are intact.",9.)

func _process(delta):
 hud.queue_redraw()
 if not touchdown and mode=="intro":
  opening_time+=min(delta,.05)
  var t=clampf(opening_time/4.2,0.,1.)
  var descent=pow(1.-t,1.35)
  cam.position=Vector3(12.*descent,1.66+descent*65.,6.+descent*46.)
  cam.rotation=Vector3(-.87*descent+.025*sin(t*89.),.16*descent,-.58*descent+.035*sin(t*43.))
  if t>=1.:
   touchdown=true
   update_camera()
  return
 if mode in ["pack","cook","bench"] and message!=food.LAST_COFFEE: message_time-=delta
 if not diagnostic and mode=="forge":
  forge.tick(self,delta)
  kiln.tick(self,delta,delta)
  return
 if diagnostic or mode!="play": return
 var dt=min(delta,.06)
 elapsed+=dt
 if not builder.forges.is_empty(): forge.tick(self)
 if not builder.kilns.is_empty(): kiln.tick(self,dt)
 played+=delta
 combat.sample_guard()
 move_player(dt,walk_input(),bindings.held("sprint"))
 rescue.tick(dt)
 trip.radio.tick(dt)
 trip.tick()
 if trip.step_pad(): return
 find_target()
 update_harvest(dt)
 climate(dt)
 if fallen!="": return
 food.tick(dt)
 combat.tick(dt)
 grader.tick(dt)
 creatures.tick(dt)
 strider.tick(dt)
 mother.tick(dt)
 stormback.tick(dt)
 weather.veil.slam.tick(self,weather.veil.actor,dt)
 inventory.sync()
 if fallen!="": return
 scanner=max(0.,scanner-dt)
 message_time-=dt
 save_timer+=dt
 if save_timer>20: save_game()

func end_run(reason):
 if difficulty!="Hardcore": return false
 if fallen!="": return true
 fallen=reason
 open_screen("fallen")
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 record_death()
 return true

func record_death():
 if fallen=="": return
 var saved=persist()
 if menu: menu.memorial(saved)

func save_game():
 if fallen!="" or mode in ["intro","menu"] or save_path=="": return false
 return persist()

func persist():
 if not builder.forges.is_empty(): forge.tick(self)
 if not builder.kilns.is_empty(): kiln.tick(self,0.)
 var cargo=inventory.serialize()
 var taken=[]
 for i in world.nodes.size():
  if world.nodes[i].taken: taken.append(i)
 var harvested=[]
 for i in world.harvestables.size():
  if world.harvestables[i].taken: harvested.append(i)
 for tree in world.timber.grove:
  if tree.taken: harvested.append(tree.id)
 var data={"version":5,"pos":[pos.x,pos.y,pos.z],"yaw":yaw,"pitch":pitch,"bag":bag,"gear":gear,"elapsed":elapsed,"warmth":warmth,"taken":taken,"harvested":harvested,"pieces":builder.serialize(),"heard":heard,"recoveries":recoveries,"food":food.serialize(),"combat":combat.serialize(),"creatures":creatures.serialize()}
 data["inventory"]=cargo
 data["woodcutting"]=world.timber.serialize()
 data["difficulty"]=difficulty
 if fallen!="": data["fallen"]=fallen
 data["issa"]=rescue.serialize()
 data["journey"]=trip.serialize()
 data["flats"]=world.wilds.flats.serialize()
 data["capwood"]=world.wilds.cap.serialize()
 data["first_ingot"]=forge.first_ingot
 data["first_iron"]=forge.first_iron
 data["first_load"]=kiln.first_load
 data["strider"]=strider.serialize()
 data["mother"]=mother.serialize()
 data["stormback"]=stormback.serialize()
 data["air"]=air.serialize()
 data["healing"]=healing.serialize()
 data["comfort"]=comfort.serialize()
 data["belt"]=belt.serialize()
 data["terrain"]=grader.serialize()
 data["weather_release"]=weather.released if weather.released>=0. or not world.rescued else elapsed
 data["world_km"]=world.Wilds.WIDTH_KM
 if world.layout.key!="":
  data.version=6
  data["world_seed"]=world.layout.key
  data["generator"]=world.layout.generator
 data.merge({"slot_name":slot_name,"played":played,"estimated_playtime":estimated_playtime,"saved_at":Time.get_unix_time_from_system()})
 last_saved=records.write_slot(save_path,data)
 if last_saved: last_save_time=data.saved_at
 save_timer=0.
 if not last_saved: say("Could not write this save. Check disk space.",4.)
 return last_saved

func load_game():
 var data=records.read_slot(save_path)
 if data==null or data.has("fallen") or fallen!="": return false
 difficulty=data.get("difficulty","Normal")
 select_world(data.get("world_seed",""),int(data.get("generator",0)),true)
 # The initial stream covers only the wreck. Restore outer footprints before
 # spawning structures, harvested resources or a player saved far from home.
 var journey=data.get("journey")
 var radio=journey.get("distress") if journey is Dictionary else null
 var sites=radio.get("sites",[]) if radio is Dictionary else []
 world.wilds.distress.generate(world.wilds,sites,data.pieces,data.get("capwood"))
 world.wilds.site_cache.clear()
 world.wilds.flats.restore(world.wilds,data.get("flats"),data.pieces,data.elapsed,data.pos)
 world.wilds.cap.discoveries.prepare(world.wilds,data.get("capwood"),data.pieces)
 slot_name=data.get("slot_name","First Landing")
 played=data.get("played",data.elapsed)
 estimated_playtime=data.get("estimated_playtime",not data.has("played"))
 touchdown=true
 world.set_day(1.)
 builder.deserialize(data.pieces)
 grader.deserialize(data.get("terrain"))
 for i in data.taken:
  var idx=int(i)
  if idx>=0 and idx<world.nodes.size():
   var n=world.nodes[idx]
   n.taken=true
   n.root.visible=false
 for i in data.get("harvested",[]):
  world.harvest_item(int(i))
 elapsed=float(data.elapsed)
 world.timber.restore(data.get("woodcutting",{}))
 if data.bag.size()==6:
  for i in 6: bag[i]=int(data.bag[i])
 elif data.bag.size()==5:
  bag=[int(data.bag[0]),int(data.bag[1]),int(data.bag[2]),int(data.bag[3]),int(data.bag[4]),0]
 elif data.bag.size()==3:
  bag=[0,0,int(data.bag[1]),int(data.bag[0]),int(data.bag[2]),0]
 gear={}
 var gd=data.get("gear",{})
 if gd is Dictionary:
  for k in gd.keys(): gear[str(k)]=bool(gd[k])
 if data.pos.size()==3:
  var saved_pos=Vector3(float(data.pos[0]),float(data.pos[1]),float(data.pos[2]))
  if not data.has("flats") and world.wilds.index_at(Vector2(saved_pos.x,saved_pos.z))==2:
   saved_pos.y=maxf(saved_pos.y,world.height(saved_pos.x,saved_pos.z)+.05)
  set_player_pos(saved_pos)
 else:
  set_player_pos(world.ground(float(data.pos[0]),float(data.pos[1]))+Vector3.UP*.05)
 yaw=float(data.yaw)
 pitch=float(data.pitch)
 last_day_num=int(elapsed/Clock.DAY)
 food.deserialize(data.get("food"),last_day_num)
 warmth=float(data.warmth)
 heard=bool(data.heard)
 rescue.restore(data.get("issa"))
 weather.restore(data.get("weather_release"))
 strider.deserialize(data.get("strider"),not data.has("strider") and trip.had_network(data.get("journey")))
 mother.deserialize(data.get("mother"))
 stormback.deserialize(data.get("stormback"))
 air.deserialize(data.get("air"))
 healing.deserialize(data.get("healing"))
 comfort.deserialize(data.get("comfort"))
 belt.deserialize(data.get("belt"))
 yard.reset()
 trip.restore(data.get("journey"))
 world.wilds.cap.restore(world.wilds,data.get("capwood"),last_day_num)
 forge.first_ingot=data.get("first_ingot",false)==true
 forge.first_iron=data.get("first_iron",false)==true
 kiln.first_load=data.get("first_load",false)==true
 recoveries=int(data.recoveries)
 update_camera()
 var spilled=inventory.restore(data.get("inventory"))
 combat.deserialize(data.get("combat"))
 var gear_overflow=inventory.restore_equipment()
 creatures.deserialize(data.get("creatures"))
 day=Clock.sunlight(elapsed)
 world.set_day(day)
 shelter=builder.shelter_state(pos)
 weather.tick(0.)
 resume_play()
 if spilled: say("Your pack holds less now. What did not fit is in a cargo bag at your feet.",8.,"SUIT   /   PACK")
 elif gear_overflow: say("Pack full. Spare equipment is in a cargo bag at your feet.",8.,"SUIT   /   PACK")
 else: say("Link restored. M opens your map. Q scans nearby terrain." if world.rescued else "Link restored. Check your field log and press M for the rescue route.",4.)
 return true

func shot(name):
 if test_arg!="--capture": return
 await get_tree().process_frame
 await RenderingServer.frame_post_draw
 var img=get_viewport().get_texture().get_image()
 var path=OS.get_environment("LANDING_CAPTURES")
 if path!="": print("SHOT ",name," ",img.save_png(path+"/"+name+".png"))

func verify_felling(tree,expected):
 var before=bag[0]
 complete_harvest(tree)
 var wood=world.timber
 assert(tree.taken and bag[0]==before and wood.stumps.has(tree.id))
 for i in 100:
  if wood.falls.is_empty(): break
  await get_tree().physics_frame
 assert(wood.logs.size()==wood.count_logs(tree))
 for piece in wood.logs.duplicate():
  complete_harvest(piece)
  var saved=records.read_slot(save_path)
  assert(saved!=null and saved.woodcutting.logs.size()==wood.logs.size())
 assert(bag[0]==before+expected and wood.logs.is_empty())

func verify():
 if "--flats" in OS.get_cmdline_user_args():
  await preload("res://test_glass_flats.gd").run(self)
  get_tree().quit()
  return
 if "--fired" in OS.get_cmdline_user_args():
  # The Glass Flats brick set alone: pictures with --capture, its checks with --verify
  if test_arg=="--capture": await preload("res://test_fired.gd").render(self)
  else:
   begin()
   assert(save_game())
   await preload("res://test_fired.gd").verify(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--discoveries" in OS.get_cmdline_user_args():
  if test_arg=="--capture": await preload("res://test_cinder_sites.gd").render(self)
  else: await preload("res://test_cinder_sites.gd").verify(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--cinder-weather" in OS.get_cmdline_user_args():
  if test_arg=="--capture":
   await preload("res://test_cinder_weather.gd").render(self)
  else:
   preload("res://test_cinder_weather.gd").verify(self)
   DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--seven-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_seven_rescue.gd").new().run(self)
  await preload("res://test_lantern.gd").run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--errands-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_errands.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--company-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_company.gd").new().run(self)
  await preload("res://test_errands.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--armor-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  preload("res://test_cinder_armor.gd").verify(self)
  await preload("res://test_flats_armor.gd").new().run(self)
  await preload("res://test_levels.gd").new().run(self)
  await preload("res://test_bench.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--iron-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_brick_forge.gd").new().run(self)
  await preload("res://test_iron_weapons.gd").new().run(self)
  await preload("res://test_flats_armor.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--kiln-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_kiln.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--bodd-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_bodd_home.gd").verify(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--mother-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_mothercap.gd").new().run(self)
  await preload("res://test_living_filter.gd").new().run(self)
  await preload("res://test_yard.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--stormback-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_stormback.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--dunes-only" in OS.get_cmdline_user_args():
  begin()
  if test_arg=="--capture":
   await load("res://view_dunes.gd").new().run(self)
   DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
   get_tree().quit()
   return
  assert(save_game())
  await preload("res://test_dunes.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--mirror-only" in OS.get_cmdline_user_args():
  begin()
  if test_arg=="--capture":
   await load("res://view_mirror.gd").new().run(self)
   DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
   get_tree().quit()
   return
  assert(save_game())
  await preload("res://test_mirror.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--balance-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_balance.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--drape-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  var forest=preload("res://test_capwood_life.gd").new()
  forest.only_drapes=true
  await forest.run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--bench-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_bench.gd").new().run(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--residents-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_residency.gd").verify(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 if "--kitchen-only" in OS.get_cmdline_user_args():
  begin()
  assert(save_game())
  await preload("res://test_cinder_food.gd").verify(self)
  preload("res://test_meats.gd").new().run(self)
  if test_arg=="--verify": preload("res://test_capwood.gd").verify(self)
  DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
  get_tree().quit()
  return
 await get_tree().physics_frame
 await get_tree().physics_frame
 touchdown=false
 for i in 45: _process(.05)
 await shot("Entry")
 for i in 85: _process(.05)
 assert(touchdown)
 await shot("Landing")
 begin()
 scanner=5.
 find_target()
 await shot("Scanner")
 # Harvest tree (+4 timber) and rock (+4 stone)
 var trees=[]
 var test_rock=null
 for h in world.harvestables:
  if h.kind=="tree" and trees.size()<2: trees.append(h)
  if h.kind=="rock" and test_rock==null: test_rock=h
 assert(trees.size()==2 and test_rock!=null)
 await preload("res://test_collision.gd").verify(self)
 # A log falling onto a boulder must hit the stone, not an invisible column.
 var rock_center=test_rock.root.global_position
 var probe=PhysicsRayQueryParameters3D.create(rock_center+Vector3.UP*7.,rock_center,1)
 var hit=get_world_3d().direct_space_state.intersect_ray(probe)
 assert(not hit.is_empty() and hit.collider==test_rock.body)
 assert(hit.position.y<=(test_rock.root.global_transform*test_rock.root.get_aabb()).end.y+.01)
 await verify_felling(trees[0],4)
 complete_harvest(test_rock)
 assert(bag[0]==4 and bag[1]==4)
 # Gather world nodes: 2 alloy (+4), 2 reeds (+4), 2 crystals (+2)
 for i in [0,1,3,4,6,7]:
  var n=world.nodes[i]
  set_player_pos(n.root.position+Vector3(0,0.05,1.2))
  yaw=0.
  pitch=0.
  update_camera()
  interact()
  assert(n.taken)
 assert(bag==[4,4,4,4,2,0],"Unexpected bag: "+str(bag))
 # Place modular shelter + workbench + heater + beacon
 var base_y=world.height(0.0,8.0)+0.30
 var base_p=Vector3(0.0,base_y,8.0)
 builder.place_piece("foundation",base_p,0.0)
 builder.place_piece("wall",base_p+Vector3(0,0,-1.0),0.0)
 builder.place_piece("wall",base_p+Vector3(-1.0,0,0),PI*0.5)
 builder.place_piece("wall",base_p+Vector3(1.0,0,0),-PI*0.5)
 builder.place_piece("doorway",base_p+Vector3(0,0,1.0),PI)
 builder.place_piece("floor",base_p+Vector3(0,2.5,0),0.0)
 # Test walking straight onto foundation through doorway without jumping
 set_player_pos(world.ground(0.0,9.85)+Vector3.UP*.05)
 await get_tree().physics_frame
 await get_tree().physics_frame
 for i in 45:
  move_player(1./60.,Vector3.FORWARD,false)
 assert(pos.z<base_p.z+0.90 and pos.y>=base_p.y-0.02,"Could not walk onto foundation without jumping: "+str(pos)+" vs "+str(base_p))
 # Keep the doorway clear until the step check has finished.
 builder.place_piece("workbench",base_p+Vector3(0.0,0,-0.45),0.0)
 builder.place_piece("heater",base_p+Vector3(-0.6,0,0.2),0.0)
 builder.place_piece("beacon",base_p+Vector3(0.55,0,0.2),0.0)
 assert(builder.pieces.size()==9)
 # Test Workbench interaction and crafting the Alloy Cutter Mk II
 set_player_pos(base_p+Vector3(0.0,0.05,0.4))
 await get_tree().physics_frame
 await get_tree().physics_frame
 interact()
 assert(mode=="bench","Expected bench mode near workbench")
 var bench_bag=bag.duplicate()
 var down=InputEventMouseButton.new()
 down.button_index=MOUSE_BUTTON_WHEEL_DOWN
 down.pressed=true
 assert(workbench.scroll_input(down) and workbench.bar.value>0 and workbench.selected==0)
 workbench.pick(workbench.filtered.size()-1)
 assert(workbench.selected==RECIPES.size()-1)
 var saved_scroll=workbench.bar.value
 workbench.browse("Tools")
 workbench.browse("All")
 assert(workbench.bar.value==saved_scroll)
 workbench.pick(workbench.filtered.size()-1)
 workbench.shortcut(KEY_S)
 assert(workbench.selected==0 and workbench.bar.value==0)
 workbench.browse("Armor")
 assert(workbench.action.disabled and not workbench.craft())
 workbench.browse("Tools")
 workbench.pick(0)
 workbench.pick(0)
 assert(bag==bench_bag and not has_gear("cutter_mk2"))
 await shot("Workbench")
 assert(workbench.craft(),"Failed crafting Alloy Cutter Mk II")
 assert(has_gear("cutter_mk2") and workbench.action.disabled and not workbench.craft())
 assert(bag==[4,4,4,2,1,0] and not craft_recipe(0))
 resume_play()
 # Verify Cutter Mk II bonus yield (+6 instead of +4)
 var timber_before=bag[0]
 await verify_felling(trees[1],6)
 assert(bag[0]==timber_before+6,"Expected +6 timber with Cutter Mk II")
 # Browsing is reversible. Selecting changes the preview without spending materials.
 building=true
 builder.select_piece(0)
 var catalog_bag=bag.duplicate()
 open_catalog()
 assert(catalog.items==builder.cat_indices())
 assert(catalog.cards[0].size==catalog.CARD)
 if catalog.items.size()>=15: assert(catalog.cards[14].get_rect().end==catalog.grid.size)
 if catalog.items.size()>15:
  assert(catalog.scroll_input(down) and catalog.bar.value>0)
  saved_scroll=catalog.bar.value
  close_catalog(false)
  open_catalog()
  assert(catalog.bar.value==saved_scroll and builder.selected==0)
  catalog.reveal(0)
  assert(catalog.bar.value==0)
 catalog.filter_by("Roofs")
 assert(catalog.items.has(builder.PIECES.find(builder.piece_def("roof"))))
 for idx in catalog.items: assert(builder.PIECES[idx].subcategory=="Roofs")
 catalog.browse(builder.CATS.find("storage"))
 assert(catalog.items==builder.cat_indices(catalog.category))
 assert(catalog.bar.visible==(catalog.items.size()>catalog.COLUMNS*catalog.ROWS))
 for i in mini(catalog.items.size(),catalog.COLUMNS):
  assert(catalog.cards[i].position.y==0 and catalog.cards[i].size==catalog.CARD)
 catalog.browse(0)
 assert(catalog.subcategory=="Roofs")
 catalog.filter_by("All")
 assert(catalog.items==builder.cat_indices() and builder.selected==0)
 print("PASS scrolling menus, tab and reopen positions, keyboard reveal and selection")
 preload("res://test_interface.gd").verify(self)
 catalog.browse(builder.CATS.find("station"))
 assert(mode=="catalog" and not builder.ghost_root.visible and builder.selected==0)
 close_catalog(false)
 assert(building and mode=="play" and builder.selected==0)
 open_catalog()
 catalog.browse(builder.CATS.find("station"))
 catalog.choose(0)
 assert(building and builder.ghost_root.visible and builder.ghost_type=="workbench")
 assert(builder.pieces.size()==9 and bag==catalog_bag)
 open_catalog()
 assert(catalog.category==builder.active_cat)
 catalog.browse(0)
 catalog.choose(0)
 assert(builder.active_cat==0 and builder.selected==0)
 set_player_pos(base_p+Vector3(2.0,0.1,3.5))
 yaw=0.0
 pitch=-0.55
 update_camera()
 valid_site=builder.update_preview(cam,pos,bag,false)
 assert(valid_site and builder.preview_snapped)
 var snapped_rec=builder.place_piece("foundation",builder.preview_pos,builder.preview_rot)
 var refund=builder.remove_piece(snapped_rec)
 assert(refund==[0,4,0,0,0,0])
 building=false
 builder.set_ghost_visible(false)
 # Test night cold outside vs warm inside
 elapsed=Clock.SUNSET+51.
 set_player_pos(world.ground(8.0,8.0)+Vector3.UP*.05)
 await get_tree().physics_frame
 climate(7.)
 assert(not shelter.sheltered and warmth<100.)
 set_player_pos(base_p+Vector3(0.55,0.05,0.4))
 await get_tree().physics_frame
 climate(10.)
 assert(shelter.sheltered and shelter.warm_heater and warmth==100.)
 await shot("Beacon")
 await verify_food(base_p)
 await preload("res://test_creatures.gd").new().run(self,base_p)
 await preload("res://test_shardback.gd").new().run(self,base_p)
 var graded_y=await verify_grader()
 # Trigger distress beacon
 set_player_pos(base_p+Vector3(0.55,0.05,0.4))
 yaw=0.
 update_camera()
 interact()
 assert(mode=="contact")
 await shot("Contact")
 heard=true
 mode="play"
 assert(save_game())
 assert(FileAccess.file_exists(save_path))
 # Reload into fresh world/builder and verify harvested tree/rock stay harvested
 var saved_food=JSON.stringify(food.serialize())
 var saved_fight=JSON.stringify([combat.serialize(),creatures.serialize()])
 bag=[0,0,0,0,0,0]
 gear={}
 heard=false
 load_game()
 await get_tree().physics_frame
 await get_tree().physics_frame
 assert(builder.pieces.size()==9)
 assert(JSON.stringify(food.serialize())==saved_food,"Food did not reload")
 assert(JSON.stringify([combat.serialize(),creatures.serialize()])==saved_fight,"Fight state did not reload "+saved_fight)
 assert(creatures.companion and creatures.companion.pet)
 assert(world.harvestables[trees[0].id].taken and world.harvestables[trees[1].id].taken and world.harvestables[test_rock.id].taken,"Harvested state did not reload")
 assert(world.timber.stumps.size()==2 and world.timber.logs.is_empty())
 var old_timber=bag[0]
 var stump=world.timber.stumps[trees[0].id]
 complete_harvest(stump)
 complete_harvest(stump)
 assert(bag[0]==old_timber+1 and world.timber.stumps.size()==1)
 assert(has_gear("cutter_mk2") and inventory.has_item("grader") and inventory.has_item("spear") and inventory.has_item("sling"),"Gear did not reload")
 assert(absf(world.height(6.,6.)-graded_y)<0.01,"Terrain edits did not reload: "+str(world.height(6.,6.))+" vs "+str(graded_y))
 assert(heard and world.nodes[7].taken and world.nodes[0].taken)
 shelter=builder.shelter_state(pos)
 assert(shelter.sheltered and shelter.warm_heater)
 preload("res://test_weather.gd").verify(self)
 await verify_basin()
 verify_layouts()
 # Outer trees use both near and distant batches. Save a partial harvest
 # and load it into the same seed with a previously cleared stump.
 var sail=world.timber.grove[0]
 var sail_id=sail.id
 var before=bag[0]
 complete_harvest(sail)
 assert(records.read_slot(save_path).woodcutting.falls.size()==1)
 for i in 100:
  if world.timber.falls.is_empty(): break
  await get_tree().physics_frame
 assert(world.timber.logs.size()==world.timber.count_logs(sail))
 complete_harvest(world.timber.logs[0])
 var left=world.timber.logs.size()
 assert(load_game())
 assert(world.timber.source(sail_id).taken and world.timber.stumps.has(sail_id))
 assert(world.timber.logs.size()==left and not world.timber.stumps.has(trees[0].id))
 for piece in world.timber.logs.duplicate(): complete_harvest(piece)
 assert(bag[0]==before+6)
 print("PASS red and sail trees, logs, both cutters, stump removal and partial reload")
 assert(save_game())
 await preload("res://test_kitchen.gd").verify(self)
 await preload("res://test_fired.gd").verify(self)
 await preload("res://test_cinder_food.gd").verify(self)
 preload("res://test_meats.gd").new().run(self)
 preload("res://test_inventory.gd").verify(self)
 preload("res://test_cinder_armor.gd").verify(self)
 preload("res://test_capwood.gd").verify(self)
 preload("res://test_cinder_weather.gd").verify(self)
 await preload("res://test_capwood_harvest.gd").verify(self)
 await preload("res://test_forge.gd").verify(self)
 await preload("res://test_residency.gd").verify(self)
 await preload("res://test_bodd_home.gd").verify(self)
 await preload("res://test_seven_rescue.gd").new().run(self)
 await preload("res://test_lantern.gd").run(self)
 await preload("res://test_company.gd").new().run(self)
 await preload("res://test_errands.gd").new().run(self)
 await preload("res://test_kiln.gd").new().run(self)
 await preload("res://test_brick_forge.gd").new().run(self)
 await preload("res://test_iron_weapons.gd").new().run(self)
 await preload("res://test_flats_armor.gd").new().run(self)
 # The settlement test ends with an intentionally unplayable Hardcore slot.
 await preload("res://test_cinder_sites.gd").verify(self)
 preload("res://test_settlement.gd").verify(self)
 await preload("res://test_capwood_life.gd").new().run(self)
 await preload("res://test_mothercap.gd").new().run(self)
 await preload("res://test_stormback.gd").new().run(self)
 await preload("res://test_living_filter.gd").new().run(self)
 await preload("res://test_yard.gd").new().run(self)
 await preload("res://test_bench.gd").new().run(self)
 await preload("res://test_levels.gd").new().run(self)
 preload("res://test_costs.gd").new().run(self)
 preload("res://test_slumber.gd").new().run(self)
 await preload("res://test_healing.gd").new().run(self)
 await preload("res://test_belt.gd").new().run(self)
 await preload("res://test_dunes.gd").new().run(self)
 await preload("res://test_mirror.gd").new().run(self)
 await preload("res://test_balance.gd").new().run(self)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
 print("PASS harvest trees/rocks, pickups, timber/stone build, workbench, gear, build tabs, snapping, dismantle, physics, shelter, heater, beacon, food, creatures, combat, save and reload")
 get_tree().quit()

func verify_grader():
 bag[0]+=10
 bag[1]+=10
 stamina=75.
 var idx=RECIPES.find_custom(func(r): return r.id=="grader")
 assert(idx!=-1 and craft_recipe(idx),"Failed crafting Ground Grader")
 assert(has_gear("grader") and combat.held==3)
 var stone_before=bag[1]
 var h0=world.height(6.,6.)
 set_player_pos(world.ground(6.,9.5)+Vector3.UP*.05)
 yaw=0.
 pitch=-0.52
 update_camera()
 await get_tree().physics_frame
 # Raise ground (costs 1 stone)
 grader.mode=1
 grader.cooldown=0.
 assert(grader.apply(),"Failed raising ground")
 assert(bag[1]==stone_before-1,"Raise should spend 1 stone")
 var h1=world.height(6.,6.)
 assert(h1>h0+0.15,"Ground did not rise: "+str(h0)+" -> "+str(h1))
 await get_tree().physics_frame
 # Lower ground (stamina only)
 grader.mode=2
 grader.cooldown=0.
 assert(grader.apply(),"Failed lowering ground")
 var h2=world.height(6.,6.)
 assert(h2<h1-0.10,"Ground did not lower: "+str(h1)+" -> "+str(h2))
 await get_tree().physics_frame
 # Level ground
 grader.mode=0
 grader.cooldown=0.
 grader.apply()
 await get_tree().physics_frame
 # Raise once more so terrain_edits is guaranteed non-empty for reload check
 grader.mode=1
 grader.cooldown=0.
 assert(grader.apply(),"Failed second raise")
 var h_final=world.height(6.,6.)
 combat.select(0)
 print("PASS Ground Grader (craft, raise/stone cost, lower, level, terrain mesh/collider)")
 return h_final

func verify_layouts():
 var sample=BASIN.Wilds.new()
 for i in 128:
  var key="TEST-%d"%i
  var layout=BASIN.Layout.new(key)
  var copy=BASIN.Layout.new(key)
  assert(layout.pod==copy.pod and layout.station==copy.station and layout.landmarks==copy.landmarks)
  assert(layout.pod.distance_to(world.WRECK)<world.TETHER-5.)
  assert(world.Landscape.route_dist(layout.pod)<1.)
  assert(layout.generator==4 and layout.landmarks.is_empty())
  assert(not layout.on_pass(Vector2(680,0),20.,900.))
  sample.layout=layout
  sample.site_cache.clear()
  sample.site_seed=layout.stream(59731)
  preload("res://test_exploration.gd").verify_sites(sample,i)
  for x in range(-10,11):
   for y in range(-10,11):
    var point=sample.site(Vector2i(x,y))
    if point: assert(point.kind in [1,2,4])
  # Probe one metre inside each boundary in every compass direction
  # with ideal habitat, even if that seed has no such terrain there.
  for id in [2,3,4]:
   var distance=layout.terrain.MIN_DISTANCE[id]
   var ideal=[Vector4(35.,1.,0.,0.),Vector4(0.,0.,1.,1.),Vector4(250.,0.,0.,0.)][id-2]
   for j in 16:
    var ray=Vector2.from_angle(TAU*j/16.)
    var inner=world.WRECK+ray*(distance-1.)
    var outer=world.WRECK+ray*(distance+2500.)
    var blocked=layout.terrain.blend(inner,ideal)
    assert(blocked[id-1]==0. and sample.index_at(inner)<id)
    assert(layout.terrain.cover(blocked,1.)<id)
    assert(layout.terrain.blend(outer,ideal)[id-1]>.99)
  for r in layout.terrain.rivers:
   var last=INF
   for j in range(-12,14):
    var u=j*1000.
    var level=layout.terrain.river_level(u,r)
    assert(level<=last and level>=layout.terrain.SEA-.001)
    last=level
   assert(is_equal_approx(layout.terrain.river_level(r.z-r.w,r),layout.terrain.river_level(r.z+r.w,r)))
  var biomes={}
  for x in range(-5,6):
   for y in range(-5,6):
    var p=Vector2(x,y)*2450.
    var s=layout.terrain.sample(p)
    assert(s==copy.terrain.sample(p) and s.is_finite())
    var mix=layout.terrain.blend(p,s)
    assert(is_equal_approx(mix.dot(Vector4.ONE),1.))
    var region=sample.index_at(p)
    for id in [2,3,4]:
     if p.distance_to(world.WRECK)<layout.terrain.MIN_DISTANCE[id]:
      assert(mix[id-1]==0. and region<id)
    if region==4: assert(s.x>108.)
    if region==2: assert(s.y>.03 and s.x<121.)
    if region==3: assert(s.w>0.)
    biomes[region]=true
  assert(biomes.size()==5)
 var legacy=BASIN.Layout.new("TEST-1",3)
 assert(legacy.landmarks.size()==3 and legacy.on_pass(legacy.station,12.,840.))
 sample.horizon.free()
 sample.free()
 print("PASS four survivor and Keeper pairs per seed, search areas, migration and stable coordinates")
 print("PASS 128 V4 seeds, 3/6/10 km limits, five biomes, rivers, Issa and free exploration")

func verify_basin():
 assert(world.MAP_SIZE==Vector2(30000,30000) and world.VALLEY_SIZE==Vector2(800,600))
 assert(world.nodes.size()==42 and world.harvestables.size()==152 and food.plants.size()==66)
 assert(world.strider_route.size()>0)
 for point in world.strider_route:
  assert(world.clear_at(point,4.) and world.margin(Vector2(point.x,point.z))>4.)
 var outer=Vector2(200,0)
 assert(heard and not world.rescued)
 assert(is_equal_approx(world.player_limit(outer).distance_to(world.WRECK),world.TETHER))
 assert(world.build_limit(outer)!="")
 assert(world.player_limit(world.ISSA_SITE).is_equal_approx(world.ISSA_SITE))
 set_player_pos(rescue.pod.position+Vector3.LEFT*2.)
 assert(rescue.issa.body.is_visible_in_tree() and rescue.issa.cold==1.)
 interact()
 assert(rescue.stage==rescue.CARRYING and not world.rescued)
 var carried=records.read_slot(save_path).issa
 assert(carried.stage==rescue.CARRYING)
 rescue.restore(null)
 rescue.restore(carried)
 update_camera()
 rescue.tick(.016)
 assert(rescue.issa.carrying and rescue.issa.body.is_visible_in_tree())
 var shoulder=Transform3D(Basis(Vector3.UP,yaw),cam.global_position).affine_inverse()
 var head=shoulder*rescue.issa.joint_world("Head")
 var knee=shoulder*rescue.issa.joint_world("LeftLeg")
 assert(head.x<0. and head.y<0. and head.z>0.)
 assert(knee.x<0. and knee.y<0. and knee.z<0.)
 set_player_pos(world.ground(-2.,-1.))
 interact()
 assert(world.rescued and world.player_limit(outer)==outer and world.build_limit(outer)=="")
 rescue.restore(null)
 assert(not world.rescued)
 rescue.restore(records.read_slot(save_path).issa)
 assert(not rescue.issa.carrying and rescue.issa.position.is_equal_approx(rescue.home))
 assert(rescue.issa.cold==0. and rescue.issa.body.is_visible_in_tree())
 assert(world.rescued and world.player_limit(Vector2(20000,-20000))==Vector2(15000,-15000))
 assert(world.player_limit(Vector2(6400,0))==Vector2(6400,0))
 assert(Clock.DAY==1800. and Clock.SUNSET==1200.)
 var legacy={"version":4,"elapsed":585.}
 Clock.upgrade(legacy)
 assert(legacy.played==585. and legacy.elapsed==Clock.DAY+Clock.SUNSET)
 preload("res://test_exploration.gd").verify(self)
 assert(world.wilds.tiles.size()<=49)
 print("PASS 30 km bounds, day migration and streaming")
 await preload("res://test_travel.gd").verify(self)
 await preload("res://test_strider.gd").new().run(self)
 print("PASS Basin, Strider route, tether, Issa pickup, delivery and saved unlock")

func verify_food(home):
 var was={"elapsed":elapsed,"last":last_day_num,"heard":heard}
 # Felled tree loses its fruit; standing trees keep theirs
 food.refresh(0)
 var fruit=food.plants.filter(func(p): return p.type==3)
 for p in fruit: assert(p.taken==world.harvestables[p.tree].taken)
 assert(fruit.any(func(p): return p.taken) and fruit.size()>30,"Fruit count "+str(fruit.size()))
 assert(food.plants.filter(func(p): return p.type==4).size()==14)
 assert(food.pantry.reed_heart==2,"Reeds should give hearts")
 # Gather one of each plant through the real interaction
 for type in [3,4,5]:
  var p=food.plants.filter(func(q): return q.type==type and not q.taken)[0]
  var before=food.pantry[food.KINDS[type].food]
  set_player_pos(p.root.position+Vector3(0,.05,.9))
  yaw=0.
  pitch=-.4
  update_camera()
  await get_tree().physics_frame
  find_target()
  assert(target==p,"Could not target plant "+str(type))
  interact()
  assert(p.taken and food.pantry[food.KINDS[type].food]==before+p.amount)
 # Regrowth: fruit after 1 day, emberroot after 2, coffee never
 var got=food.picked.keys()
 food.refresh(1)
 assert(not food.plants[got[0]].taken and food.plants[got[1]].taken and food.plants[got[2]].taken)
 food.refresh(2)
 assert(not food.plants[got[1]].taken and food.plants[got[2]].taken)
 food.refresh(99)
 assert(food.plants[got[2]].taken)
 # Cooking opens from a heater, spends ingredients and refuses when short
 set_player_pos(home+Vector3(-.5,.05,.3))
 await get_tree().physics_frame
 climate(.01)
 heard=true
 interact()
 assert(mode=="cook")
 # A stocked heater still cannot cook the stove recipes, even by shortcut.
 var original_pantry=food.pantry.duplicate()
 food.pantry.merge({"capfruit":6,"reed_heart":2,"emberroot":4,"haunch":2},true)
 inventory.sync()
 var stocked=food.pantry.duplicate()
 assert(provisions.rows.map(func(d): return d.id)==["roast","seared","ribs"])
 for id in ["stew","broth","mash","ember_tea"]:
  var recipe=food.def(id)
  assert(food.can_cook(recipe,"outpost_range") and not food.cook(recipe,"heater"))
  cook_food(recipe)
 provisions.shortcut(3)
 provisions.select(2)
 assert(food.pantry==stocked and food.servings(food.def("ribs"),"heater")==2)
 provisions.use_selected(true)
 assert(food.pantry.ribs==stocked.ribs+2 and food.pantry.haunch==0 and food.pantry.emberroot==2)
 assert(provisions.batch.disabled and provisions.action.disabled)
 food.pantry.merge(original_pantry,true)
 for k in ["capfruit","reed_heart","emberroot"]: food.pantry[k]=3
 inventory.sync()
 cook_food(food.def("roast"))
 assert(food.pantry.capfruit==1 and food.pantry.roast==1 and not food.can_cook(food.def("roast"),"heater"))
 resume_play()
 var heater_pos=pos
 var stove=builder.place_piece("outpost_range",world.ground(17.,9.),0.)
 set_player_pos(stove.pos+Vector3(0,.05,1.5))
 update_camera()
 open_screen("cook")
 assert(provisions.station=="outpost_range" and provisions.rows.size()==16)
 for id in ["broth","mash","stew"]: cook_food(food.def(id))
 assert(food.pantry.stew==1 and food.pantry.capfruit==0 and not food.cook(food.def("stew"),"outpost_range"))
 provisions.select(3)
 provisions.refresh()
 await shot("Cook")
 resume_play()
 builder.remove_piece(stove)
 set_player_pos(heater_pos)
 update_camera()
 # Any two dishes plus one drink. A third food asks before spending it.
 open_screen("pack")
 for id in ["mash","stew"]:
  var before=food.pantry[id]
  assert(inventory.use(id))
  assert(food.pantry[id]==before-1)
 assert(food.max_stamina()==105. and is_equal_approx(food.cold_resist(),.55))
 assert(not inventory.use("roast") and pack.pending_food.id=="roast")
 pack.resolve_food(-1)
 assert(food.pantry.roast==1 and food.active[0].id=="mash")
 assert(food.eat("broth")=="full" and food.pantry.broth==1)
 assert(inventory.use("coffee") and is_equal_approx(food.recovery(),2.15))
 assert(food.max_stamina()==120. and food.serving(2).left==600.)
 await shot("Pack")
 resume_play()
 # Resting waits for sunset, then moves to morning
 elapsed=100.
 rest()
 assert(elapsed==100.)
 elapsed=Clock.SUNSET+75.
 rest()
 assert(elapsed==Clock.DAY)
 # A fed night outdoors is survivable and an unfed one is not
 set_player_pos(world.ground(8.,8.)+Vector3.UP*.05)
 await get_tree().physics_frame
 for fed in [true,false]:
  if not fed: food.active=[]
  elapsed=2.*Clock.DAY+Clock.SUNSET-10.
  last_day_num=2
  warmth=100.
  var lost=recoveries
  while elapsed<3.*Clock.DAY-.1 and recoveries==lost:
   elapsed+=.5
   climate(.5)
   if fed: food.tick(.5)
  print("Night fed=",fed," warmth ",snappedf(warmth,.1)," recovered ",recoveries-lost)
  assert((recoveries==lost)==fed)
 # Meals run out and stamina settles back to unfed
 food.eat("broth")
 food.tick(food.PREPARED+1.)
 assert(food.active.is_empty() and food.max_stamina()==food.BASE_STAMINA and food.drinks.is_empty())
 # Leave something in every field for the reload check
 food.pantry.mash=1
 eat_food(food.def("mash"))
 food.pantry.stew=2
 recoveries=0
 warmth=100.
 mode="play"
 elapsed=was.elapsed
 last_day_num=was.last
 heard=was.heard
 set_player_pos(home+Vector3(0,.05,.2))
 await get_tree().physics_frame
 climate(.01)
