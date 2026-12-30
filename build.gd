extends Node3D

const GRID = 2.0
const WALL_H = 2.5
# Three interlocking courses per half wall. Two halves line up with a full story.
const HALF_LOGS = 3
const FULL_LOGS = 2 * HALF_LOGS
const LOG_PITCH = WALL_H / FULL_LOGS
const LOG_RADIUS = LOG_PITCH * .544
const LOG_TAIL = LOG_RADIUS + .094
const LOG_FACE = LOG_RADIUS + .009
const LOG_SILL = LOG_RADIUS + .016

# Piece definitions: id, name, short, cat ("structure"|"station"|"storage"), cost [timber, stone, reed, alloy, crystal, hide], snap_kinds, rot_step
const Settlement = preload("res://settlement.gd")
const BossGround = preload("res://boss_ground.gd")
const Storage = preload("res://storage.gd")
const Inventory = preload("res://inventory.gd")
const Forge = preload("res://field_forge.gd")
const Kiln = preload("res://kiln.gd")
const BrickForge = preload("res://brick_forge_model.gd")
# Brick stations: the room each takes
const MASONRY = {"kiln": Kiln.Model.ROOM, "brick_forge": BrickForge.ROOM}
const WOOD_SHADER = preload("res://build_wood.gdshader")
const OUTPOST_SHADER = preload("res://build_outpost.gdshader")
const WALL_LOG_TONES = ["log_a", "log_b", "log_c"]
var frontier = preload("res://frontier_timber.gd").new()
const LOG_WALLS = ["wall", "doorway", "window", "half_wall"]
const PLANK_WALLS = ["plank_wall", "plank_half_wall"]
const OUTPOST_FRAMES = ["outpost_wall", "outpost_doorway", "outpost_window"]
const OUTPOST_WALLS = OUTPOST_FRAMES + ["outpost_half_wall"]
const JOINT_TOLERANCE = 0.01 # Allow for rounded save positions and angles.
const OUTPOST_GABLES = ["outpost_gable", "outpost_slope_l", "outpost_slope_r"]
# The Glass Flats brick set. Its models, piers and roof edges are fired_model.gd's.
const FIRED_WALLS = ["fired_wall", "fired_doorway", "fired_window", "fired_arch", "fired_half_wall", "fired_half_up", "fired_half_fan"]
const FIRED_GABLES = ["fired_gable", "fired_gable_fan", "fired_slope_l", "fired_slope_r"]
const STRAIGHT_WALLS = LOG_WALLS + PLANK_WALLS + OUTPOST_WALLS + FIRED_WALLS
const GABLES = ["gable", "slope_wall", "slope_wall_r"]
const WALL_SLOTS = STRAIGHT_WALLS + GABLES + OUTPOST_GABLES + FIRED_GABLES
# How far each wall's timbers stand out from its middle. Kitchen pieces sit against that face, on either side.
const WALL_FACE = {"outpost_wall": .127, "wall": LOG_FACE, "plank_wall": .078, "fired_wall": .129}
const WALL_SILL = {"outpost_window": .162, "window": LOG_SILL, "outpost_half_wall": .132, "half_wall": LOG_FACE, "plank_half_wall": .078}
const HEAT = ["heater", "outpost_range", "outpost_hearth"]
const TRANSIT_PADS = ["waystone_pad", "waystone_field", "transit_hub", "transit_pad"]
var containers = []
var cores = []
const BedModel = preload("res://cabin_beds.gd")
const Filter = preload("res://living_filter.gd")
const Rod = preload("res://lightning_rod.gd")
var filter_model = Filter.new()
const YardModel = preload("res://yard_model.gd")
const Yard = preload("res://yard.gd")
var yard_model = YardModel.new()
const BED_IDS = ["bed", "outpost_bed"]
var beds = []
var transit_pads = []
var claims_dirty = false
var housing_revision = 0
const PIECES = [
	{"id": "foundation", "name": "Stone Foundation", "short": "FOUND", "cat": "structure", "subcategory": "Foundations", "cost": [0, 4, 0, 0, 0, 0], "snaps": ["deck_center"], "snap_rot": PI * 0.5},
	{"id": "floor",      "name": "Timber Floor",     "short": "FLOOR", "cat": "structure", "subcategory": "Floors", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["deck_center"], "snap_rot": PI * 0.5},
	{"id": "wall",       "name": "Timber Wall",      "short": "WALL",  "cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "doorway",    "name": "Timber Doorway",   "short": "DOOR",  "cat": "structure", "subcategory": "Doors", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "window",     "name": "Window Wall",      "short": "WIN",   "cat": "structure", "subcategory": "Windows", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "pillar",      "name": "Timber Post",      "short": "POST",      "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["corner"], "snap_rot": PI * 0.5},
	{"id": "pillar_half", "name": "Half Post",        "short": "HALF POST", "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["corner"], "snap_rot": PI * 0.5},
	{"id": "beam",        "name": "Timber Beam 2m",   "short": "BEAM 2M",   "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["beam_2m", "wall_edge"], "snap_rot": PI * 0.5},
	{"id": "beam_half",   "name": "Timber Beam 1m",   "short": "BEAM 1M",   "cat": "structure", "subcategory": "Supports", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["beam_1m", "wall_edge"], "snap_rot": PI * 0.5},
	{"id": "half_wall",  "name": "Half Wall",        "short": "HALF",  "cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "roof",       "name": "Sloped Roof",      "short": "ROOF",  "cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "roof_ridge", "name": "Roof Ridge",       "short": "RIDGE", "cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "roof_outer", "name": "Roof Outer Corner","short": "HIP",   "cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "roof_inner", "name": "Roof Inner Corner","short": "VALLEY","cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "roof_eave",  "name": "Porch Overhang",   "short": "EAVE",  "cat": "structure", "subcategory": "Roofs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "plank_wall", "name": "Timber Plank Wall", "short": "PLANK WALL", "cat": "structure", "subcategory": "Walls", "cost": [2, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI, "description": "Full-height vertical boards to match the gables. Fits a 2 m wide, 2.5 m tall opening."},
	{"id": "plank_half_wall", "name": "Timber Plank Half Wall", "short": "HALF PLANK", "cat": "structure", "subcategory": "Walls", "cost": [2, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI, "description": "Vertical boards for the space below a gable. Stack two 1.25 m panels for a full wall."},
	{"id": "gable",      "name": "Gable Wall",       "short": "GABLE", "cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "slope_wall", "name": "Sloped Wall L",    "short": "SLOPE L","cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "slope_wall_r","name": "Sloped Wall R",   "short": "SLOPE R","cat": "structure", "subcategory": "Walls", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "stairs",     "name": "Timber Stairs",    "short": "STAIR", "cat": "structure", "subcategory": "Stairs", "cost": [1, 0, 0, 0, 0, 0], "snaps": ["deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "stone_steps", "name": "Stone Steps", "short": "STEPS 1M", "cat": "structure", "subcategory": "Stairs", "cost": [0, 2, 0, 0, 0, 0], "snaps": ["stone_edge"], "snap_rot": TAU, "description": "1 m wide. Aim at a foundation edge to fit flagstone steps to the ground beneath a doorway."},
	{"id": "wide_stone_steps", "name": "Wide Stone Steps", "short": "STEPS 2M", "cat": "structure", "subcategory": "Stairs", "cost": [0, 4, 0, 0, 0, 0], "snaps": ["stone_edge"], "snap_rot": TAU, "description": "2 m wide. Aim at a foundation edge to fit a full-width stone entrance to the terrain."},
	{"id": "outpost_wall",       "name": "Outpost Wall",       "short": "OUT WALL",   "cat": "structure", "subcategory": "Walls",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_doorway",    "name": "Outpost Doorway",    "short": "OUT DOOR",   "cat": "structure", "subcategory": "Doors",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1,"glowcap":1},"old_cost":[1,0,0,0,0,0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_window",     "name": "Outpost Window",     "short": "OUT WIN",    "cat": "structure", "subcategory": "Windows",  "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1,"glowcap":1},"old_cost":[1,0,0,0,0,0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_half_wall",  "name": "Outpost Half Wall",  "short": "OUT HALF",   "cat": "structure", "subcategory": "Walls",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_gable",      "name": "Outpost Gable",      "short": "OUT GABLE",  "cat": "structure", "subcategory": "Walls",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_slope_l",    "name": "Outpost Slope L",    "short": "OUT SL L",   "cat": "structure", "subcategory": "Walls",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_slope_r",    "name": "Outpost Slope R",    "short": "OUT SL R",   "cat": "structure", "subcategory": "Walls",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "outpost_post",       "name": "Outpost Post",       "short": "OUT POST",   "cat": "structure", "subcategory": "Supports", "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["corner"], "snap_rot": PI * 0.5},
	{"id": "outpost_post_half",  "name": "Outpost Half Post",  "short": "OUT HPOST",  "cat": "structure", "subcategory": "Supports", "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["corner"], "snap_rot": PI * 0.5},
	{"id": "outpost_beam",       "name": "Outpost Beam 2m",    "short": "OUT BEAM 2", "cat": "structure", "subcategory": "Supports", "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["beam_2m", "wall_edge"], "snap_rot": PI * 0.5},
	{"id": "outpost_beam_half",  "name": "Outpost Beam 1m",    "short": "OUT BEAM 1", "cat": "structure", "subcategory": "Supports", "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["beam_1m", "wall_edge"], "snap_rot": PI * 0.5},
	{"id": "outpost_roof",       "name": "Outpost Roof",       "short": "OUT ROOF",   "cat": "structure", "subcategory": "Roofs",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "outpost_roof_ridge", "name": "Outpost Roof Ridge", "short": "OUT RIDGE",  "cat": "structure", "subcategory": "Roofs",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "outpost_roof_outer", "name": "Outpost Hip Roof",   "short": "OUT HIP",    "cat": "structure", "subcategory": "Roofs",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "outpost_roof_inner", "name": "Outpost Valley Roof","short": "OUT VAL",    "cat": "structure", "subcategory": "Roofs",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["roof_center", "deck_center", "surface_center"], "snap_rot": PI * 0.5},
	{"id": "outpost_eave",       "name": "Outpost Overhang",   "short": "OUT EAVE",   "cat": "structure", "subcategory": "Roofs",    "cost":[1,0,0,0,0,0],"parts":{"cinderwood":1},"old_cost":[1,0,0,0,0,0], "snaps": ["wall_edge"], "snap_rot": PI},
	{"id": "workbench",  "name": "Workbench",        "short": "BENCH", "cat": "station",   "subcategory": "Crafting", "cost": [10, 5, 0, 0, 0, 0], "old_cost": [2, 1, 0, 0, 0, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id":"forge", "name":"Frontier Field Forge", "short":"FORGE", "cat":"station", "subcategory":"Crafting", "cost":[0,20,0,0,0,0],"parts":{"blackstone":8,"spore_leather":2},"old_cost":[6,20,0,0,0,0],"old_parts":{"resin":4,"spore_leather":2}, "snaps":["surface_center"], "snap_rot":PI/12.0, "description":"Line the forge with Blackstone. Smelt 3 alloy ore with 2 timber per ingot."},
	{"id":"kiln", "name":"Kiln", "short":"KILN", "cat":"station", "subcategory":"Crafting", "cost":[0,0,0,0,0,0],"parts":{"clay":12,"ironstone":8,"blackstone":4}, "snaps":[], "snap_rot":PI/12.0, "description":"Fires clay into brick and roof tile, and Stormglass into panes. Seven works it for you if it stands within 12 m of her bed."},
	{"id":"brick_forge", "name":"Brick Forge", "short":"B FORGE", "cat":"station", "subcategory":"Crafting", "cost":[0,0,0,4,0,0],"parts":{"brick":24,"ironstone":6}, "snaps":[], "snap_rot":PI/12.0, "description":"Smelts iron: 3 iron ore with 1 Cinderwood per bar. A Fired bench needs one within 12 m."},
	{"id": "heater",     "name": "Heater",           "short": "HEAT",  "cat": "station",   "subcategory": "Heating", "cost": [0, 0, 0, 1, 1, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id":"outpost_hearth", "name":"Outpost Hearth", "short":"HEARTH", "cat":"station", "subcategory":"Kitchen", "cost":[0,12,0,2,0,0],"parts":{"blackstone":8},"old_cost":[4,16,0,2,0,0], "snaps":["wall_face"], "snap_rot":TAU, "description":"Fieldstone fireplace that warms the room. Aim at a wall to place it."},
	{"id":"outpost_range", "name":"Salvaged Range", "short":"RANGE", "cat":"station", "subcategory":"Kitchen", "cost":[0,4,0,6,0,0],"parts":{"blackstone":6},"old_cost":[2,2,0,6,0,0], "snaps":["wall_face"], "snap_rot":TAU, "description":"Outpost stove. Cooks advanced meals and brews Cindercap drinks. Warms the room. Place against a wall."},
	{"id":"juice_press", "name":"Juice Press", "short":"PRESS", "cat":"station", "subcategory":"Kitchen", "cost":[4,0,0,2,0,0],"parts":{"cinderwood":2},"old_cost":[6,0,0,2,0,0], "snaps":[], "snap_rot":PI/12.0, "description":"Screw press for capfruit. Press E to turn fruit into juice."},
	{"id":"prep_counter", "name":"Prep Counter", "short":"COUNTER", "cat":"decor", "subcategory":"Kitchen", "cost":[4,0,0,1,0,0],"parts":{"cinderwood":2},"old_cost":[6,0,0,1,0,0], "snaps":["wall_face","wall_sill"], "snap_rot":TAU, "description":"Butcher block counter with bowls and tools. Aim at a wall to set it in place. Decoration."},
	{"id":"kitchen_rack", "name":"Spice and Kettle Rack", "short":"RACK", "cat":"decor", "subcategory":"Kitchen", "cost":[1,0,0,1,0,0],"parts":{"cinderwood":1},"old_cost":[2,0,0,1,0,0], "snaps":["wall_face"], "snap_rot":TAU, "description":"Shelf and rail for jars, kettle and pans. Aim at a solid wall to hang it. Decoration."},
	{"id": "beacon",     "name": "Distress Beacon",  "short": "BEACON","cat": "station",   "subcategory": "Signals", "cost": [0, 0, 0, 1, 1, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id":"lightning_rod","name":"Lightning Rod","short":"ROD","cat":"station","subcategory":"Signals","cost":[0,1,0,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Takes a Stormback’s bolt in your place, if it stands within 14 m of him when he lets go. He will break any he can reach."},
	{"id": "waystone_pad", "name": "Base Waystone", "short": "WAYSTONE", "cat": "station", "subcategory": "Signals", "cost": [2, 4, 0, 0, 2, 0], "snaps": ["surface_center"], "snap_rot": PI / 4.0, "description": "Early base portal, three crystals. Step on it to open the map and choose where to go. Outer pads come back to the nearest base."},
	{"id": "waystone_field", "name": "Field Waystone", "short": "WAYSTONE", "cat": "station", "subcategory": "Signals", "cost": [1, 2, 0, 0, 1, 0], "snaps": ["surface_center"], "snap_rot": PI / 4.0, "description": "Early outer pad, one crystal. Step on it and you are back at your nearest base portal, with no menu. Leave them wherever you explore."},
	{"id": "transit_hub", "name": "Transit Hub", "short": "HUB", "cat": "station", "subcategory": "Signals", "cost": [0, 0, 0, 4, 2, 0], "snaps": ["surface_center"], "snap_rot": PI / 4.0, "description": "Metal base portal, three crystal cells. Step on it to open the map and choose where to go. Outer pads come back to the nearest base."},
	{"id": "transit_pad", "name": "Transit Disk", "short": "TRANSIT", "cat": "station", "subcategory": "Signals", "cost": [0, 0, 0, 2, 1, 0], "snaps": ["surface_center"], "snap_rot": PI / 4.0, "description": "Metal outer pad, one crystal cell. Step on it and you are back at your nearest base portal, with no menu. Leave them wherever you explore."},
	{"id": "core", "name": "Settlement Core", "short": "CORE", "cat": "station", "subcategory": "Settlement", "cost": [0, 0, 0, 2, 1, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id": "bed", "name": "Frontier Bed", "short": "FRONTIER BED", "cat": "station", "subcategory": "Settlement", "cost": [2, 0, 2, 0, 0, 0], "snaps": [], "snap_rot": PI / 12.0},
	{"id":"outpost_bed","name":"Outpost Bed","short":"OUTPOST BED","cat":"station","subcategory":"Settlement","cost":[0,0,0,0,0,3],"parts":{"cinderwood":6,"mycelium_fiber":3},"snaps":[],"snap_rot":PI/12.0},
	{"id":"living_filter","name":"Living Filter","short":"FILTER","cat":"station","subcategory":"Settlement","cost":[0,0,0,2,0,0],"parts":{"heart_amber":2,"mycelium_fiber":6},"snaps":[],"snap_rot":PI/12.0,"description":"Cleans the air of a closed, roofed room. A minute inside speeds stamina recovery for 15 minutes."},
	{"id":"heartbed","name":"Heartbed","short":"HEARTBED","cat":"station","subcategory":"Settlement","cost":[0,0,0,0,0,0],"parts":{"heart_amber":1,"hushcap_crown":1,"cinderwood":2},"snaps":[],"snap_rot":PI/12.0,"description":"Grows three wild plants’ worth of capfruit, emberroot, Glowcap, spores or fiber, in any biome."},
	{"id":"breathing_post","name":"Breathing Post","short":"POST","cat":"station","subcategory":"Settlement","cost":[0,0,0,0,0,0],"parts":{"heart_amber":2,"cinderwood":6,"mycelium_fiber":6},"snaps":[],"snap_rot":PI/12.0,"description":"No spores within 12 m of it, even in a storm. For yards and paths. It gives no Clean Air."},
	{"id":"feeding_trough","name":"Feeding Trough","short":"TROUGH","cat":"station","subcategory":"Settlement","cost":[0,0,0,0,0,0],"parts":{"shell_plate":2,"cinderwood":2},"snaps":[],"snap_rot":PI/12.0,"description":"Pets you leave at home eat here once a day. A fed one digs, guards or sheds more."},
	{"id":"chest","name":"Timber Chest","short":"CHEST","cat":"storage","subcategory": "Chests", "cost":[6,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"16 slots for supplies and gear. Use racks or piles for wood and stone."},
	{"id":"large_chest","name":"Reinforced Large Chest","short":"LARGE CHEST","cat":"storage","subcategory": "Chests", "cost":[6,0,0,2,0,0],"parts":{"cinderwood":6},"old_cost":[12,0,0,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"24 slots for supplies and gear. Use racks or piles for wood and stone."},
	{"id":"cupboard","name":"Food Cupboard","short":"CUPBOARD","cat":"storage","subcategory": "Food", "cost":[8,0,2,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"24 slots for meals, drinks and raw ingredients."},
	{"id":"log_rack","name":"Log Rack","short":"LOG RACK","cat":"storage","subcategory": "Bulk", "cost":[4,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Holds up to 1,200 timber and Cinderwood combined."},
	{"id":"stone_pile","name":"Stone Pile","short":"STONE PILE","cat":"storage","subcategory": "Bulk", "cost":[4,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Holds up to 1,200 stone and Blackstone combined."},
	{"id":"outpost_cabinet","name":"Outpost Food Cabinet","short":"FOOD CABINET","cat":"storage","subcategory":"Food","cost":[6,0,0,2,0,0],"parts":{"cinderwood":6},"old_cost":[12,0,2,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"36 ventilated slots for meals, drinks and raw ingredients."},
	{"id":"outpost_rack","name":"Reinforced Log Rack","short":"HEAVY LOG RACK","cat":"storage","subcategory":"Bulk","cost":[4,0,0,2,0,0],"parts":{"cinderwood":4},"old_cost":[8,0,0,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Holds up to 1,800 timber and Cinderwood combined."},
	{"id":"outpost_bin","name":"Reinforced Stone Bin","short":"STONE BIN","cat":"storage","subcategory":"Bulk","cost":[4,0,0,2,0,0],"parts":{"blackstone":4},"old_cost":[8,0,0,2,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Holds up to 1,800 stone and Blackstone combined."},
	{"id":"table","name":"Timber Table","short":"TABLE","cat":"decor","subcategory": "Furniture", "cost":[2,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Crafted breadboard timber table. Lamps and gear can be placed on top."},
	{"id":"chair","name":"Timber Chair","short":"CHAIR","cat":"decor","subcategory": "Furniture", "cost":[1,0,0,0,0,0],"snaps":[],"snap_rot":PI/12.0,"description":"Slatted timber chair with a padded leather seat."},
	{"id":"rug","name":"Hide Rug","short":"RUG","cat":"decor","subcategory": "Rugs", "cost":[0,0,1,0,0,1],"snaps":[],"snap_rot":PI/12.0,"description":"Woven reed hearth mat topped with a trimmed predator hide pelt."},
	{"id":"lamp","name":"Crystal Lamp","short":"LAMP","cat":"decor","subcategory": "Lighting", "cost":[1,0,0,0,1,0],"snaps":[],"snap_rot":PI/12.0,"description":"Caged bronze-and-timber crystal lantern. Sets on tables, floors, or ground."},
	{"id":"pen_frontier_short","name":"Frontier Short Fence 1 m","short":"SHORT FENCE","cat":"structure","subcategory":"Fences","cost":[1,0,0,0,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"1 m wide. Open rails. Aim at a post to extend. Rotate with the wheel or R. Hold Alt to place freely."},
	{"id":"pen_frontier_rail","name":"Frontier Fence 2 m","short":"FENCE","cat":"structure","subcategory":"Fences","cost":[2,0,0,0,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"2 m wide. Open rails. Aim at a post to extend. Rotate with the wheel or R. Hold Alt to place freely."},
	{"id":"pen_frontier_single","name":"Frontier Gate 2 m","short":"GATE","cat":"structure","subcategory":"Fences","cost":[3,0,0,0,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"2 m wide. Build on level ground. Press E to swing the gate."},
	{"id":"pen_frontier_pair","name":"Frontier Double Gate 4 m","short":"DOUBLE GATE","cat":"structure","subcategory":"Fences","cost":[5,0,0,0,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"4 m wide. Build on level ground. Press E to swing both leaves."},
	{"id":"pen_frontier_stakes","name":"Frontier Palisade 2 m","short":"PALISADE","cat":"structure","subcategory":"Fences","cost":[5,0,0,0,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"2 m wide. Defensive stakes. Aim at a post to extend. Rotate with the wheel or R. Hold Alt to place freely."},
	{"id":"pen_outpost_short","name":"Outpost Short Fence 1 m","short":"OUT SHORT FENCE","cat":"structure","subcategory":"Fences","cost":[1,0,0,0,0,0],"parts":{"cinderwood":1,"blackstone":1},"old_cost":[0,0,0,0,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"1 m wide. Open rails. Aim at a post to extend. Rotate with the wheel or R. Hold Alt to place freely.","old_parts":{"cinderwood":1,"blackstone":1}},
	{"id":"pen_outpost_rail","name":"Outpost Fence 2 m","short":"OUT FENCE","cat":"structure","subcategory":"Fences","cost":[1,0,0,0,0,0],"parts":{"cinderwood":2,"blackstone":1},"old_cost":[0,0,0,0,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"2 m wide. Open rails. Aim at a post to extend. Rotate with the wheel or R. Hold Alt to place freely.","old_parts":{"cinderwood":2,"blackstone":1}},
	{"id":"pen_outpost_single","name":"Outpost Gate 2 m","short":"OUT GATE","cat":"structure","subcategory":"Fences","cost":[0,0,0,1,0,0],"parts":{"cinderwood":4,"blackstone":1},"old_cost":[0,0,0,1,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"2 m wide. Build on level ground. Press E to swing the gate.","old_parts":{"cinderwood":3,"blackstone":1}},
	{"id":"pen_outpost_pair","name":"Outpost Double Gate 4 m","short":"OUT DOUBLE GATE","cat":"structure","subcategory":"Fences","cost":[0,0,0,2,0,0],"parts":{"cinderwood":7,"blackstone":2},"old_cost":[0,0,0,2,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"4 m wide. Build on level ground. Press E to swing both leaves.","old_parts":{"cinderwood":5,"blackstone":2}},
	{"id":"pen_outpost_stakes","name":"Outpost Palisade 2 m","short":"OUT PALISADE","cat":"structure","subcategory":"Fences","cost":[0,0,0,1,0,0],"parts":{"cinderwood":6,"blackstone":4},"old_cost":[0,0,0,1,0,0],"snaps":["pen_end"],"snap_rot":PI/12.,"description":"2 m wide. Defensive stakes. Aim at a post to extend. Rotate with the wheel or R. Hold Alt to place freely.","old_parts":{"cinderwood":4,"blackstone":4}},
	{"id":"fired_wall","name":"Brick Wall","short":"BRICK WALL","cat":"structure","subcategory":"Walls","cost":[0,0,0,0,0,0],"parts":{"brick":4},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_half_wall","name":"Brick Half Wall","short":"BRICK HALF","cat":"structure","subcategory":"Walls","cost":[0,0,0,0,0,0],"parts":{"brick":2},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_half_up","name":"Brick Upper Half Wall","short":"UPPER HALF","cat":"structure","subcategory":"Walls","cost":[0,0,0,0,0,0],"parts":{"brick":2},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_half_fan","name":"Brick Fanlight Panel","short":"FAN PANEL","cat":"structure","subcategory":"Windows","cost":[0,0,0,0,0,0],"parts":{"brick":2,"stormglass_pane":1,"iron":1},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_doorway","name":"Brick Doorway","short":"BRICK DOOR","cat":"structure","subcategory":"Doors","cost":[0,0,0,0,0,0],"parts":{"brick":4,"stormglass_pane":1,"iron":1},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_window","name":"Brick Window","short":"BRICK WINDOW","cat":"structure","subcategory":"Windows","cost":[0,0,0,0,0,0],"parts":{"brick":4,"stormglass_pane":1,"iron":1},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_arch","name":"Brick Porch Arch","short":"ARCH","cat":"structure","subcategory":"Arches","cost":[0,0,0,0,0,0],"parts":{"brick":4,"iron":1},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_gable","name":"Brick Gable","short":"BRICK GABLE","cat":"structure","subcategory":"Walls","cost":[0,0,0,0,0,0],"parts":{"brick":2},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_gable_fan","name":"Brick Gable Fanlight","short":"GABLE FAN","cat":"structure","subcategory":"Windows","cost":[0,0,0,0,0,0],"parts":{"brick":2,"stormglass_pane":1,"iron":1},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_slope_l","name":"Brick Slope Wall L","short":"BRICK SLOPE L","cat":"structure","subcategory":"Walls","cost":[0,0,0,0,0,0],"parts":{"brick":3},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_slope_r","name":"Brick Slope Wall R","short":"BRICK SLOPE R","cat":"structure","subcategory":"Walls","cost":[0,0,0,0,0,0],"parts":{"brick":3},"snaps":["wall_edge"],"snap_rot":PI},
	{"id":"fired_roof","name":"Tile Roof","short":"TILE ROOF","cat":"structure","subcategory":"Roofs","cost":[0,0,0,0,0,0],"parts":{"roof_tile":3,"cinderwood":1},"snaps":["roof_center","deck_center","surface_center"],"snap_rot":PI*0.5},
	{"id":"fired_roof_ridge","name":"Tile Roof Ridge","short":"TILE RIDGE","cat":"structure","subcategory":"Roofs","cost":[0,0,0,0,0,0],"parts":{"roof_tile":3,"cinderwood":1},"snaps":["roof_center","deck_center","surface_center"],"snap_rot":PI*0.5},
	{"id":"fired_roof_outer","name":"Tile Roof Outer Corner","short":"TILE HIP","cat":"structure","subcategory":"Roofs","cost":[0,0,0,0,0,0],"parts":{"roof_tile":4,"cinderwood":1},"snaps":["roof_center","deck_center","surface_center"],"snap_rot":PI*0.5},
	{"id":"fired_roof_inner","name":"Tile Roof Inner Corner","short":"TILE VALLEY","cat":"structure","subcategory":"Roofs","cost":[0,0,0,0,0,0],"parts":{"roof_tile":4,"cinderwood":1},"snaps":["roof_center","deck_center","surface_center"],"snap_rot":PI*0.5},
	{"id":"fired_floor","name":"Paved Floor","short":"PAVED FLOOR","cat":"structure","subcategory":"Floors","cost":[0,0,0,0,0,0],"parts":{"brick":2},"snaps":["deck_center"],"snap_rot":PI*0.5},
	{"id":"fired_chimney","name":"Brick Chimney","short":"CHIMNEY","cat":"decor","subcategory":"Fittings","cost":[0,0,0,0,0,0],"parts":{"brick":4,"iron":1},"snaps":[],"snap_rot":PI/12.0},
	{"id":"fired_stack","name":"Brick Stack","short":"BRICK STACK","cat":"storage","subcategory":"Bulk","cost":[4,0,0,0,0,0],"parts":{"ironstone":2},"snaps":[],"snap_rot":PI/12.0,"description":"Holds clay, brick and roof tile, 36 stacks of 50."},
]
const CATS = ["structure", "station", "storage", "decor"]
const CAT_NAMES = ["STRUCTURE", "STATIONS", "STORAGE", "DECOR"]

var world
var pieces = [] # Array of dicts: {id, node, body, pos, rot_y, sockets}
var active_cat = 0
var selected = 0
var free_rot = 0.0
var ghost_root = Node3D.new()
var ghost_piece = null
var ghost_type = ""
var preview_pos = Vector3.ZERO
var preview_rot = 0.0
var preview_valid = false
var preview_snapped = false
var preview_reason = ""
var aim_dismantle = null
var ghost_ok_mat = StandardMaterial3D.new()
var ghost_bad_mat = StandardMaterial3D.new()
var furniture = preload("res://cabin_furniture.gd").new()
var forge_model = preload("res://forge_model.gd").new()
var kiln_model = preload("res://kiln_model.gd").new()
var brick_forge_model = BrickForge.new()
var transit_model = preload("res://transit_pad.gd").new()
var kitchen = preload("res://kitchen_model.gd").new()
var bench_model = preload("res://bench_model.gd").new()
var outpost = preload("res://outpost_model.gd").new()
var fired = preload("res://fired_model.gd").new()
var fences = preload("res://fences.gd").new()
var masonry = preload("res://foundation.gd").new()
var stone_steps = preload("res://stone_steps.gd").new()
var loading_pieces = false
var forges = []
var kilns = []
var pbr_mats = {}
var pbr_ready = false

func _make_noise_tex(freq, stretch_y = 1.0, seed_val = 11):
	var n = FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 3
	var tex = NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = n
	return tex

func _build_pbr_pair(sz, h_buf, c_buf, bump = 1.6):
	var alb = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var nrm = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in sz:
		var ym = (y - 1 + sz) % sz
		var yp = (y + 1) % sz
		for x in sz:
			var xm = (x - 1 + sz) % sz
			var xp = (x + 1) % sz
			var idx = y * sz + x
			alb.set_pixel(x, y, c_buf[idx])
			var dx = (h_buf[y * sz + xp] - h_buf[y * sz + xm]) * bump
			var dy = (h_buf[yp * sz + x] - h_buf[ym * sz + x]) * bump
			var v = Vector3(-dx, -dy, 1.0).normalized()
			nrm.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5, 1.0))
	return [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(nrm)]

func _make_stone_pbr():
	var sz = 128
	var n1 = FastNoiseLite.new()
	n1.seed = 73
	n1.frequency = 0.08
	n1.fractal_octaves = 3
	var h_buf = PackedFloat32Array()
	h_buf.resize(sz * sz)
	var c_buf = PackedColorArray()
	c_buf.resize(sz * sz)
	var rows = 4
	var cols = 4
	for y in sz:
		var fy = float(y) / float(sz) * float(rows)
		var row = int(fy) % rows
		var ly = fy - floorf(fy)
		var shift = 0.45 if row % 2 == 1 else 0.0
		for x in sz:
			var fx = fposmod(float(x) / float(sz) * float(cols) + shift, float(cols))
			var col_i = int(fx) % cols
			var lx = fx - floorf(fx)
			var rough = n1.get_noise_2d(float(x) * 1.4, float(y) * 1.4) * 0.5 + 0.5
			var mortar = smoothstep(0.03, 0.11, lx) * smoothstep(0.03, 0.11, 1.0 - lx) * smoothstep(0.03, 0.11, ly) * smoothstep(0.03, 0.11, 1.0 - ly)
			var st_hash = fposmod(sin(float(row * 23 + col_i * 41) * 9.137) * 29183.1, 1.0)
			var h = clampf((0.45 + rough * 0.48) * mortar, 0.0, 1.0)
			h_buf[y * sz + x] = h
			var lum = lerpf(0.38, 0.72 + st_hash * 0.24 + (rough - 0.5) * 0.16, mortar)
			c_buf[y * sz + x] = Color(lum, lum, lum * 1.03, 1.0)
	return _build_pbr_pair(sz, h_buf, c_buf, 2.4)

func _make_wood_mat(base_hex, dark_hex, light_hex, axis_mode = 0, bump = 0.30):
	var m = ShaderMaterial.new()
	m.shader = WOOD_SHADER
	m.set_shader_parameter("base_col", Color(base_hex))
	m.set_shader_parameter("dark_col", Color(dark_hex))
	m.set_shader_parameter("light_col", Color(light_hex))
	m.set_shader_parameter("axis_mode", axis_mode)
	m.set_shader_parameter("bump_strength", bump)
	return m

func _make_outpost_mat(base_hex, dark_hex, accent_hex, mat_mode = 0, rust = 0.25, bump = 0.34):
	var m = ShaderMaterial.new()
	m.shader = OUTPOST_SHADER
	m.set_shader_parameter("base_col", Color(base_hex))
	m.set_shader_parameter("dark_col", Color(dark_hex))
	m.set_shader_parameter("accent_col", Color(accent_hex))
	m.set_shader_parameter("mat_mode", mat_mode)
	m.set_shader_parameter("rust_amount", rust)
	m.set_shader_parameter("bump_strength", bump)
	return m

func _init_pbr():
	if pbr_ready:
		return
	pbr_ready = true
	var stone_pair = _make_stone_pbr()
	var reed_tex = _make_noise_tex(0.16, 1.0, 97)
	# GPU procedural matte wood materials (zero texture blur, zero plastic gloss)
	# Keep the lighter wall courses independent of roof rafters and posts.
	pbr_mats["wall_log_a"]  = _make_wood_mat("9c7b70", "5f4843", "ba9788", 0, 0.32)
	pbr_mats["wall_log_b"]  = _make_wood_mat("a78576", "674f47", "c5a290", 0, 0.32)
	pbr_mats["wall_log_c"]  = _make_wood_mat("8e7069", "55413f", "ab8a7e", 0, 0.34)
	pbr_mats["wall_sill"]   = _make_wood_mat("705048", "412e28", "947064", 2, 0.42)
	pbr_mats["threshold"]   = _make_wood_mat("846257", "533b31", "ae8871", 2, 0.38)
	pbr_mats["log_c"]       = _make_wood_mat("7d5d55", "4a3432", "9e7b6e", 0, 0.34)
	pbr_mats["log_dark"]    = _make_wood_mat("664b46", "3c2a29", "85665e", 0, 0.34)
	pbr_mats["log_trim"]    = _make_wood_mat("a6836e", "6b5042", "c7a38b", 0, 0.28)
	pbr_mats["wood_dark"]   = _make_wood_mat("684c47", "3d2b2a", "886860", 2, 0.32)
	pbr_mats["wood_beam"]   = _make_wood_mat("7e5e56", "4b3532", "a07d70", 2, 0.32)
	pbr_mats["wood_plank1"] = _make_wood_mat("8d6b5e", "563d37", "b08c7a", 2, 0.30)
	pbr_mats["wood_plank2"] = _make_wood_mat("9a7666", "5f443b", "bd9884", 2, 0.30)
	pbr_mats["wood_trim"]   = _make_wood_mat("ad8a74", "705445", "cea990", 2, 0.26)
	pbr_mats["wood_cut"]    = _make_wood_mat("c9ae92", "7d624c", "e4ccb0", 3, 0.36)
	pbr_mats["reed_a"]      = _make_wood_mat("846355", "4e3730", "a68270", 2, 0.38)
	pbr_mats["reed_b"]      = _make_wood_mat("926e5c", "573f36", "b58f7a", 2, 0.38)
	# Type B Salvaged-Hull & Timber Outpost materials (plaster, aged walnut-oak, weathered pewter/slate/iron-oxide hull)
	pbr_mats["outpost_timber"]  = _make_wood_mat("674b3b", "3a2820", "8a6852", 2, 0.34)
	pbr_mats["outpost_plank_a"] = _make_wood_mat("785844", "453024", "9b765d", 2, 0.32)
	pbr_mats["outpost_plank_b"] = _make_wood_mat("84624c", "4e3629", "a88166", 2, 0.32)
	pbr_mats["outpost_trim"]    = _make_wood_mat("8f6b53", "553d2e", "b48d71", 2, 0.28)
	pbr_mats["hull_slate"]      = _make_outpost_mat("777880", "45434b", "754633", 1, 0.26, 0.36)
	pbr_mats["hull_iron"]       = _make_outpost_mat("44484e", "26292e", "52362a", 1, 0.04, 0.26)
	var specs = {
		"stone_dark":  {"col": "4b5966", "rough": 0.92, "metal": 0.0, "tex": stone_pair[0], "nrm": stone_pair[1], "nscale": 1.35, "uv": Vector3(0.55, 0.55, 0.55)},
		"stone_mid":   {"col": "637482", "rough": 0.90, "metal": 0.0, "tex": stone_pair[0], "nrm": stone_pair[1], "nscale": 1.30, "uv": Vector3(0.50, 0.50, 0.50)},
		"stone_light": {"col": "7b8c9a", "rough": 0.88, "metal": 0.0, "tex": stone_pair[0], "nrm": stone_pair[1], "nscale": 1.25, "uv": Vector3(0.50, 0.50, 0.50)},
		"chink":       {"col": "a89e92", "rough": 0.96, "metal": 0.0, "tex": reed_tex,      "uv": Vector3(1.2, 1.2, 1.2)},
		"alloy_dark":  {"col": "283544", "rough": 0.42, "metal": 0.72, "tex": null, "uv": Vector3.ONE},
		"alloy_mid":   {"col": "4b5d6e", "rough": 0.34, "metal": 0.82, "tex": null, "uv": Vector3.ONE},
		"alloy_bright":{"col": "9fb3c2", "rough": 0.28, "metal": 0.88, "tex": null, "uv": Vector3.ONE},
		"alloy_orange":{"col": "db6c32", "rough": 0.44, "metal": 0.55, "tex": null, "uv": Vector3.ONE},
		"bronze":      {"col": "8f6c43", "rough": 0.34, "metal": 0.80, "tex": null, "uv": Vector3.ONE},
		"brass":       {"col": "c89f56", "rough": 0.26, "metal": 0.88, "tex": null, "uv": Vector3.ONE},
		"hide_pelt":   {"col": "4b3b52", "rough": 0.86, "metal": 0.0, "tex": reed_tex,  "uv": Vector3(1.1, 1.1, 1.1)},
		"hide_warm":   {"col": "7d5448", "rough": 0.82, "metal": 0.0, "tex": reed_tex,  "uv": Vector3(1.2, 1.2, 1.2)},
		"weave_red":   {"col": "8b3a36", "rough": 0.90, "metal": 0.0, "tex": reed_tex,  "uv": Vector3(2.4, 2.4, 2.4)},
		"glass":       {"col": "88e6f0", "rough": 0.10, "metal": 0.15, "tex": null, "uv": Vector3.ONE, "alpha": 0.24},
		"glass_warm":  {"col": "ffe6b5", "rough": 0.12, "metal": 0.08, "tex": null, "uv": Vector3.ONE, "alpha": 0.28},
		"glow_cyan":   {"col": "5ef7ec", "rough": 0.20, "metal": 0.0, "tex": null, "uv": Vector3.ONE, "glow": 2.1},
		"glow_amber":  {"col": "ff923b", "rough": 0.20, "metal": 0.0, "tex": null, "uv": Vector3.ONE, "glow": 2.6},
		"glow_warm":   {"col": "ffd584", "rough": 0.20, "metal": 0.0, "tex": null, "uv": Vector3.ONE, "glow": 2.2},
	}
	for k in specs.keys():
		var s = specs[k]
		var m = StandardMaterial3D.new()
		var c = Color(s.col)
		if s.has("alpha"):
			c.a = s.alpha
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = c
		m.roughness = s.rough
		m.metallic = s.metal
		if s.tex != null:
			m.albedo_texture = s.tex
			m.uv1_triplanar = s.get("tri", true)
			m.uv1_world_triplanar = false
			m.uv1_scale = s.uv
		if s.has("nrm") and s.nrm != null:
			m.normal_enabled = true
			m.normal_texture = s.nrm
			m.normal_scale = s.get("nscale", 1.2)
		if s.has("glow"):
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = s.glow
		pbr_mats[k] = m

func _m(key):
	_init_pbr()
	return pbr_mats.get(key, pbr_mats["wood_plank1"])

func _pbox(parent, pos, sz, mat_key, rot = Vector3.ZERO):
	var o = world.box(parent, pos, sz, "ffffff")
	o.material_override = _m(mat_key)
	o.rotation = rot
	return o

func _pcyl(parent, pos, r_top, r_bot, h, mat_key, sides = 8, rot = Vector3.ZERO):
	var o = world.taper(parent, pos, r_top, r_bot, h, "ffffff", 0.0, sides)
	o.material_override = _m(mat_key)
	o.rotation = rot
	return o

func _prod(parent, a, b, r, mat_key):
	var o = world.rod(parent, a, b, r, "ffffff")
	o.material_override = _m(mat_key)
	return o

func _porb(parent, pos, sz, mat_key):
	var o = world.orb(parent, pos, sz, "ffffff")
	o.material_override = _m(mat_key)
	return o

func _pmesh(parent, tris, mat_key, flat = false):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if flat: st.set_smooth_group(-1)
	for tri in tris:
		for v in tri:
			st.add_vertex(v)
	st.generate_normals()
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _m(mat_key)
	parent.add_child(mi)
	return mi

func _add_prism(tris, a, b, c, thick_vec):
	# Front face, back face, and 3 side quads for a solid extruded triangle
	var a2 = a + thick_vec
	var b2 = b + thick_vec
	var c2 = c + thick_vec
	tris.append([a, b, c])
	tris.append([a2, c2, b2])
	for edge in [[a, b, b2, a2], [b, c, c2, b2], [c, a, a2, c2]]:
		tris.append([edge[0], edge[1], edge[2]])
		tris.append([edge[0], edge[2], edge[3]])

func _log_count(id):
	return HALF_LOGS if id == "half_wall" else FULL_LOGS

# Project logical coordinates once. Grain then follows the whole run, even
# when the floating origin shifts or the next panel faces the other way.
func _log_axis_is_z(axis):
	# At 45 degrees, perpendicular walls still take opposite corner courses.
	if absf(absf(axis.x) - absf(axis.z)) < .0002:
		return axis.x * axis.z < 0.
	return absf(axis.z) > absf(axis.x)

func _wall_grain(panel, mesh, x):
	var axis = panel.basis.x
	var direction = signf(axis.z if _log_axis_is_z(axis) else axis.x)
	var offset = (panel.position.dot(axis) + x) * direction
	mesh.set_instance_shader_parameter("wall_grain", Vector2(offset, direction))
	var course = roundi((panel.position.y + mesh.position.y)*4.)
	mesh.set_instance_shader_parameter("timber_seed", float(posmod(course*17,83))*.71)

func _course(panel, parent, i, x, length, bottom = -INF, top = INF):
	var y = (i + 0.5) * LOG_PITCH
	var radius = LOG_RADIUS + .002 * sin(float(i % HALF_LOGS) * 1.9)
	var tone = WALL_LOG_TONES[i % HALF_LOGS]
	var bed = LOG_PITCH * .5 + .003
	var limits = Vector2(maxf(-bed, bottom - y), minf(bed, top - y))
	var log_mesh = frontier.wall_log(self, parent, Vector3(x,y,0), radius, length, limits, tone)
	_wall_grain(panel, log_mesh, x)
	log_mesh.name = "Log%d%s" % [i, "L" if x < 0 else "R" if x > 0 else ""]

# A hewn beam with small variations in the bevel along the grain. The bottom
# beds just below the flagstones, leaving no daylight at their chipped edges.
func _hewn(parent, x, length, threshold = false):
	var half = length * .5
	var depth = LOG_RADIUS + (.021 if threshold else .007)
	var height = .028 if threshold else .126
	var runs = 6 if length > 1. else 3
	var tris = []
	var last = []
	for i in range(runs + 1):
		var pos_x = lerpf(-half, half, float(i) / runs)
		var cut = (.007 if threshold else .016) + .003 * sin(i * 3.7 + length)
		var top = height - .0025 * absf(sin(i * 1.7))
		var section = []
		for corner in [Vector2(-.009, -depth + cut), Vector2(-.009, depth - cut),
				Vector2(.003, depth), Vector2(top - cut, depth), Vector2(top, depth - cut),
				Vector2(top, -depth + cut), Vector2(top - cut, -depth), Vector2(.003, -depth)]:
			section.append(Vector3(pos_x, corner.x, corner.y))
		for j in 8:
			var k = (j + 1) % 8
			if i > 0:
				tris.append([last[j], section[k], section[j]])
				tris.append([last[j], last[k], section[k]])
			if i == 0 or i == runs:
				var center = Vector3(pos_x, top * .5, 0)
				tris.append([center, section[j], section[k]] if i == runs else [center, section[k], section[j]])
		last = section
	var beam = _pmesh(parent, tris, "threshold" if threshold else "wall_sill", true)
	beam.material_override = frontier.material("trim" if threshold else "sill")
	beam.position.x = x
	_wall_grain(parent if threshold else parent.get_parent(), beam, x)
	return beam

func _log_panel(parent, id):
	var count = _log_count(id)
	var sill = world.group(parent, Vector3.ZERO)
	sill.name = "Sill"
	sill.visible = false
	if id == "doorway":
		for side in [-1, 1]:
			_hewn(sill, side * .75, .50)
	else:
		_hewn(sill, 0., GRID)
	# The frames keep their original openings. Cut only the middle of any
	# log crossing a sill or lintel so the course continues on both sides.
	var opening = .5 if id == "doorway" else (.55 if id == "window" else 0.)
	var base = 1. if id == "window" else 0.
	var head = 2. if id == "window" else 2.25
	for i in count:
		var low = i * LOG_PITCH
		var high = (i + 1) * LOG_PITCH
		if opening == 0. or high <= base or low >= head:
			_course(parent, parent, i, 0., GRID)
			continue
		for side in [-1, 1]:
			_course(parent, parent, i, side * (.5 + opening * .5), 1. - opening)
		if low < base:
			_course(parent, parent, i, 0., opening * 2., -INF, base)
		if high > head:
			_course(parent, parent, i, 0., opening * 2., head)
	# Recessed backing covers the ends of the floor boards and joists.
	if id == "doorway":
		for side in [-1, 1]:
			_pbox(parent, Vector3(.75 * side, 1.25, 0), Vector3(.5, 2.48, .09), "chink")
		_pbox(parent, Vector3(0, 2.32, 0), Vector3(1., .30, .09), "chink")
		_hewn(parent, 0., 1.06, true).name = "Threshold"
	elif id == "window":
		_pbox(parent, Vector3(0, .5, 0), Vector3(2., .98, .09), "chink")
		_pbox(parent, Vector3(0, 2.25, 0), Vector3(2., .48, .09), "chink")
		for side in [-1, 1]:
			_pbox(parent, Vector3(side * .775, 1.5, 0), Vector3(.45, 1.04, .09), "chink")
	else:
		var height = count * LOG_PITCH
		_pbox(parent, Vector3(0, height * .5, 0), Vector3(GRID, height - .02, .09), "chink")
	for side in [-1, 1]:
		var ends = world.group(parent, Vector3.ZERO)
		ends.name = "EndL" if side < 0 else "EndR"
		for i in count:
			var stub = world.group(ends, Vector3.ZERO)
			stub.visible = i % 2 == 0
			_course(parent, stub, i, side * (GRID + LOG_TAIL) * .5, LOG_TAIL)

func _on_stone(p, yaw):
	var normal = Basis(Vector3.UP, yaw).z
	for side in [-1., 1.]:
		var base = masonry.lookup(p + normal * side)
		if base and absf(sin(2. * (base.rot_y - yaw))) < .004:
			return true
	return false

func _refresh_log_panel(rec):
	var axis = Basis(Vector3.UP, rec.rot_y).x
	var count = _log_count(rec.id)
	var on_stone = _on_stone(rec.pos, rec.rot_y)
	rec.node.get_node("Sill").visible = on_stone
	# Count from the foot of the stack. Three courses reverse the corner
	# pattern on an upper half wall, while six preserve it on the next floor.
	var phase = int(_log_axis_is_z(axis))
	var down = rec.pos
	var neighbors = [[], []]
	var eave = 0.
	var crown = rec.pos + Vector3.UP*(count*LOG_PITCH)
	for other in pieces:
		if other.id == "roof":
			var foot = other.pos + Basis(Vector3.UP,other.rot_y).z
			if foot.distance_to(crown)<JOINT_TOLERANCE: eave = count*LOG_PITCH
		if other.id not in STRAIGHT_WALLS or other == rec: continue
		if absf(cos(other.rot_y - rec.rot_y)) < .999: continue
		var delta = other.pos - rec.pos
		var flat = Vector3(delta.x, 0, delta.z)
		var side = 0 if flat.dot(axis) < 0 else 1
		if flat.distance_to(axis * (-GRID if side == 0 else GRID)) < JOINT_TOLERANCE:
			var h = WALL_H * .5 if other.id.ends_with("half_wall") else WALL_H
			neighbors[side].append(Vector2(delta.y, delta.y + h))
		elif flat.length() < JOINT_TOLERANCE and other.id in LOG_WALLS:
			if other.pos.y < down.y: down = other.pos
	phase += roundi((rec.pos.y - down.y) / LOG_PITCH)
	for side in 2:
		var ends = rec.node.get_node("EndL" if side == 0 else "EndR")
		var exposed = false
		for i in count:
			var visible_tail = (i + phase) % 2 == 0
			if visible_tail:
				var y = (i + .5) * LOG_PITCH
				for span in neighbors[side]:
					if y > span.x and y < span.y:
						visible_tail = false
						break
			ends.get_child(i).visible = visible_tail
			exposed = exposed or visible_tail
		ends.visible = exposed
		frontier.fit_ends(self,rec,ends,side)
	var left = rec.node.get_node("EndL").visible
	var right = rec.node.get_node("EndR").visible
	var shade = Vector3(float(left),float(right),eave)
	if rec.get("shade")==shade and rec.get("stone")==on_stone: return
	rec.shade = shade
	rec.stone = on_stone
	rec.body.get_node("Sill").disabled = not on_stone
	var jamb = -.50 if rec.id=="doorway" else (.55 if rec.id=="window" else 0.)
	for log_mesh in rec.node.get_children():
		if log_mesh is MeshInstance3D and log_mesh.name.begins_with("Log"):
			log_mesh.set_instance_shader_parameter("shelter",shade)
			var joint = Vector4(log_mesh.position.x,log_mesh.position.y,jamb,float(on_stone))
			log_mesh.set_instance_shader_parameter("joinery",joint)

# Only a change in this column can affect the boards below its gable.
# Walk down from the cap so stacks and reversed panels stay aligned.
func _align_planks(changed):
	var column = []
	for other in pieces:
		if other.id not in PLANK_WALLS and other.id not in GABLES:
			continue
		var delta = other.pos - changed.pos
		if delta.x * delta.x + delta.z * delta.z < 0.0025 and absf(cos(other.rot_y - changed.rot_y)) > 0.999:
			column.append(other)
	column.sort_custom(func(a, b): return a.pos.y > b.pos.y)
	var offset = Vector3.ZERO
	var above_y = INF
	for rec in column:
		if rec.id in GABLES:
			# The slope boards start at +/-0.84 m, the centered boards at +/-0.78 m.
			var side = -1.0 if rec.id == "slope_wall" else (1.0 if rec.id == "slope_wall_r" else 0.0)
			offset = Basis(Vector3.UP, rec.rot_y).x * (0.06 * side)
		else:
			if absf(rec.pos.y + _plank_height(rec.id) - above_y) > 0.05:
				offset = Vector3.ZERO
			rec.node.get_node("Boards").position.x = offset.dot(Basis(Vector3.UP, rec.rot_y).x)
		above_y = rec.pos.y

func _refresh_headers(changed = null):
	if changed and changed.id not in frontier.POSTS and changed.id not in frontier.BEAMS: return
	for rec in pieces:
		if rec.id not in frontier.BEAMS: continue
		if changed and rec.pos.distance_squared_to(changed.pos)>8.: continue
		frontier.fit_header(self,rec.node,rec.id,rec.pos,rec.node.basis.x,rec.body)

func refresh_wall_ends():
	for rec in pieces:
		if not is_instance_valid(rec.node):
			continue
		if rec.id in LOG_WALLS:
			_refresh_log_panel(rec)
		elif rec.id in ["roof", "outpost_roof"]:
			var rp = rec.node.get_node_or_null("RidgePole")
			if rp:
				var rpos = rec.pos + Basis(Vector3.UP, rec.rot_y) * Vector3(0.0, 1.32, -1.0)
				var hide_rp = false
				for other in pieces:
					if other == rec or other.id not in ["roof", "outpost_roof"]:
						continue
					var opos = other.pos + Basis(Vector3.UP, other.rot_y) * Vector3(0.0, 1.32, -1.0)
					if rpos.distance_to(opos) < 0.15:
						if other.pos.x < rec.pos.x - 0.01 or (absf(other.pos.x - rec.pos.x) <= 0.01 and other.pos.z < rec.pos.z - 0.01):
							hide_rp = true
							break
				rp.visible = not hide_rp
		elif rec.id in ["slope_wall_r", "outpost_slope_r"]:
			var rp = rec.node.get_node_or_null("RidgePole")
			if rp:
				var rpos = rec.pos + Basis(Vector3.UP, rec.rot_y) * Vector3(1.0, 1.32, 0.19)
				var hide_rp = false
				for other in pieces:
					if other.id not in ["slope_wall", "outpost_slope_l"]:
						continue
					var opos = other.pos + Basis(Vector3.UP, other.rot_y) * Vector3(-1.0, 1.32, 0.19)
					if rpos.distance_to(opos) < 0.15:
						hide_rp = true
						break
				rp.visible = not hide_rp

func setup(basin):
	world = basin
	world.terrain_graded.connect(masonry.graded)
	masonry.setup(world)
	world.terrain_graded.connect(_grade_steps)
	add_child(ghost_root)
	ghost_root.visible = false
	for pair in [[ghost_ok_mat, Color("56ffea", 0.45), Color("56ffea")], [ghost_bad_mat, Color("ff5c47", 0.45), Color("ff5c47")]]:
		var m = pair[0]
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = pair[1]
		m.emission_enabled = true
		m.emission = pair[2]
		m.emission_energy_multiplier = 1.15
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	rebuild_ghost()

func piece_def(id_or_idx):
	if id_or_idx is int:
		return PIECES[clampi(id_or_idx, 0, PIECES.size() - 1)]
	for d in PIECES:
		if d.id == id_or_idx:
			return d
	return PIECES[0]

func cat_indices(cat_idx = -1):
	var ci = active_cat if cat_idx < 0 else cat_idx
	var cname = CATS[posmod(ci, CATS.size())]
	var out = []
	for i in PIECES.size():
		if PIECES[i].cat == cname and not PIECES[i].get("deferred", false):
			out.append(i)
	return out

func select_in_category(slot):
	var idxs = cat_indices(active_cat)
	if slot >= 0 and slot < idxs.size():
		select_piece(idxs[slot])

func select_piece(idx):
	var next = posmod(idx, PIECES.size())
	if PIECES[next].get("deferred", false): return
	selected = next
	var cname = PIECES[selected].cat
	var ci = CATS.find(cname)
	if ci != -1:
		active_cat = ci
	rebuild_ghost()

func rotate_piece(dir):
	if preview_snapped and fences.has(ghost_type) and fences.anchor!=null:
		fences.snap_turn+=1 if dir>0 else -1
		return
	var d = piece_def(selected)
	var step = d.snap_rot if preview_snapped else (PI / 12.0)
	var base = preview_rot if preview_snapped else free_rot
	free_rot = wrapf(base + (1.0 if dir > 0 else -1.0) * step, -PI, PI)

func set_ghost_visible(v):
	ghost_root.visible = v
	if not v:
		aim_dismantle = null

func rebuild_ghost():
	fences.reset_snap()
	if ghost_piece:
		ghost_piece.queue_free()
		ghost_piece = null
	var d = piece_def(selected)
	ghost_type = d.id
	ghost_piece = Node3D.new()
	ghost_root.add_child(ghost_piece)
	build_visuals(ghost_piece, d.id, true)
	apply_ghost_mat(ghost_ok_mat)

func apply_ghost_mat(mat):
	if not ghost_piece:
		return
	for child in ghost_piece.find_children("*", "MeshInstance3D", true, false):
		child.material_override = mat
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _add_box_col(body, pos, sz, rot = Vector3.ZERO):
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	cs.position = pos
	cs.rotation = rot
	body.add_child(cs)

func _plank_height(id):
	return WALL_H if id == "plank_wall" else WALL_H * 0.5


# Posts belong to an existing piece, so saving a wall never creates another item.
# A separate player-built support takes precedence over the shared end post.
func _refresh_outpost_joints(changed):
	if changed.id == "outpost_post":
		_sync_outpost_joint(changed.pos)
	elif changed.id in OUTPOST_FRAMES:
		var axis = Basis(Vector3.UP, changed.rot_y).x
		_sync_outpost_joint(changed.pos - axis)
		_sync_outpost_joint(changed.pos + axis)

# Match to the same endpoint after a save has rounded position and rotation.
func _outpost_end(rec, point):
	if rec.id not in OUTPOST_FRAMES or rec.pos.distance_squared_to(point) > 1.05:
		return 0.0
	var axis = Basis(Vector3.UP, rec.rot_y).x
	var side = 1.0 if axis.dot(point - rec.pos) > 0.0 else -1.0
	return side if (rec.pos + axis * side).distance_to(point) < JOINT_TOLERANCE else 0.0

func _sync_outpost_joint(point, preview = false):
	var ends = []
	var supported = false
	for rec in pieces:
		if rec.id == "outpost_post" and rec.pos.distance_to(point) < JOINT_TOLERANCE:
			if preview: return true
			supported = true
		var side = _outpost_end(rec, point)
		if side != 0.0:
			if preview: return true
			ends.append([rec, side])
	for end in ends:
		var rec = end[0]
		var side = end[1]
		var key = "JointL" if side < 0 else "JointR"
		var post = rec.node.get_node_or_null(key)
		if supported:
			if post:
				post.free()
				rec.body.get_node(key).free()
			continue
		supported = true
		if post:
			continue
		post = world.group(rec.node, Vector3(side, 0, 0))
		outpost.upright(post, key)
		var col = SurfaceCollision.attach(rec.body, outpost.post_shape())
		col.name = key
		col.position = post.position
	return supported

# The slope the hull roofs are carved to. A piece's look and its fitted shape must pick the same layout after reload.
const HULL_PITCH = 0.625
const HULL_DECK = 0.105

func _finish_seed(p):
	# Use logical coordinates, independent of floating origin or build order.
	return hash(Vector3i(roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0))) % 64

func build_visuals(parent, id, is_ghost = false):
	bench_model.kitchen = kitchen
	if fences.has(id):
		fences.draw(self,parent,id)
		return
	if id in stone_steps.WIDTH:
		stone_steps.create(masonry, parent, id, is_ghost)
		return
	if id == "foundation":
		masonry.create(world, parent, is_ghost)
		return
	if id == Filter.ID:
		filter_model.build(self, parent, is_ghost)
		return
	if id == Rod.ID:
		Rod.build(self, parent, is_ghost)
		return
	if YardModel.has(id):
		yard_model.build(self, parent, id, is_ghost)
		return
	if id == "forge":
		_init_pbr()
		forge_model.build(self, parent, is_ghost)
		return
	if id in outpost.LOOKS:
		_init_pbr()
		outpost.create(self, parent, id, is_ghost)
		return
	if id in fired.FILE:
		_init_pbr()
		fired.create(self, parent, id, is_ghost)
		return
	if id == Kiln.Model.ID:
		_init_pbr()
		kiln_model.create(self, parent, is_ghost)
		return
	if id == BrickForge.ID:
		_init_pbr()
		brick_forge_model.create(self, parent, is_ghost)
		return
	if id in kitchen.ROOM:
		_init_pbr()
		kitchen.create(self, parent, id, is_ghost)
		return
	if id in TRANSIT_PADS:
		_init_pbr()
		transit_model.build(self, parent, id, is_ghost)
		return
	if id in ["chest", "large_chest", "table", "chair", "log_rack", "stone_pile", "outpost_cabinet", "outpost_rack", "outpost_bin"]:
		_init_pbr()
		furniture.model(self, parent, id, Storage.SIZES.get(id, Vector3.ZERO))
		if is_ghost and id in Inventory.BULK:
			var preview = {"log_rack":16, "stone_pile":24}.get(id, 27)
			Storage.contents(world, parent, id, preview)
		return
	if id == "cupboard":
		Storage.cupboard(world, parent)
		return
	_init_pbr()
	if id in LOG_WALLS:
		_log_panel(parent, id)
	match id:
		"core":
			Settlement.model(world, parent)
		"floor", "stairs", "bed", "outpost_bed":
			furniture.model(self, parent, id)
		"plank_wall", "plank_half_wall", "gable", "slope_wall", "slope_wall_r":
			frontier.boards(self,parent,id)
		"doorway", "window":
			frontier.frame(self,parent,id=="doorway",is_ghost)
		"pillar", "pillar_half", "beam", "beam_half":
			frontier.supports(self,parent,id)
		"roof", "roof_ridge", "roof_outer", "roof_inner", "roof_eave":
			frontier.roof(self,parent,id)
		"workbench":
			bench_model.show(parent, 1)
			if not is_ghost: bench_model.lights(world, parent, 1)
		"heater":
			# Cast-alloy thermal stove on octagonal stone hearth with visible glowing firebox grate, radiator fins & flue
			_pcyl(parent, Vector3(0, 0.08, 0), 0.48, 0.52, 0.16, "stone_dark", 8)
			_pcyl(parent, Vector3(0, 0.22, 0), 0.38, 0.42, 0.14, "alloy_dark", 8)
			# Glowing ember core inside vertical alloy grate bars
			_pcyl(parent, Vector3(0, 0.52, 0), 0.25, 0.26, 0.42, "glow_amber", 10)
			for i in 8:
				var a = i * TAU / 8.0
				_pbox(parent, Vector3(cos(a) * 0.30, 0.52, sin(a) * 0.30), Vector3(0.055, 0.48, 0.055), "alloy_dark", Vector3(0, -a, 0))
			# Stacked radiator heat-exchanger fins
			for f in 3:
				_pcyl(parent, Vector3(0, 0.78 + f * 0.09, 0), 0.34 - f * 0.03, 0.36 - f * 0.03, 0.05, "alloy_mid", 8)
			# Top hood & exhaust flue with rain cap
			_pcyl(parent, Vector3(0, 1.04, 0), 0.14, 0.26, 0.16, "alloy_dark", 8)
			_pcyl(parent, Vector3(0, 1.30, 0), 0.10, 0.11, 0.40, "alloy_dark", 8)
			_pcyl(parent, Vector3(0, 1.54, 0), 0.18, 0.20, 0.05, "alloy_orange", 8)
			if not is_ghost:
				world.lamp(parent, Vector3(0, 0.95, 0), "ff9d4d", 4.5, 9.5)
		"beacon":
			# Ruggedized expedition comms console with twin crystal power cells, angled display & lattice mast
			_pbox(parent, Vector3(0, 0.08, 0), Vector3(1.32, 0.16, 0.72), "alloy_dark")
			_pbox(parent, Vector3(0, 0.50, -0.04), Vector3(1.18, 0.76, 0.54), "alloy_mid")
			# Sloped front control panel + glowing telemetry screen
			_pbox(parent, Vector3(0, 0.92, 0.04), Vector3(1.14, 0.16, 0.50), "alloy_dark", Vector3(0.32, 0, 0))
			_pbox(parent, Vector3(-0.16, 0.99, 0.08), Vector3(0.62, 0.04, 0.30), "glow_cyan", Vector3(0.32, 0, 0))
			for i in 3:
				_pbox(parent, Vector3(0.34, 0.97 + i * 0.01, -0.04 + i * 0.09), Vector3(0.18, 0.03, 0.05), "glow_amber" if i == 0 else "alloy_orange", Vector3(0.32, 0, 0))
			# Twin caged flux-crystal power cells on sides
			for sx in [-0.64, 0.64]:
				_pcyl(parent, Vector3(sx, 0.50, 0.02), 0.09, 0.09, 0.52, "glow_cyan", 6)
				_pcyl(parent, Vector3(sx, 0.78, 0.02), 0.12, 0.12, 0.08, "alloy_dark", 6)
				_pcyl(parent, Vector3(sx, 0.22, 0.02), 0.12, 0.12, 0.08, "alloy_dark", 6)
			# Braced antenna mast, cross-arms, dish & beacon orb
			_pcyl(parent, Vector3(0, 2.65, -0.14), 0.045, 0.075, 3.6, "alloy_bright", 8)
			for side in [-1, 1]:
				_prod(parent, Vector3(side * 0.42, 0.88, -0.14), Vector3(0, 2.15, -0.14), 0.024, "alloy_dark")
			_pbox(parent, Vector3(0, 3.45, -0.14), Vector3(0.92, 0.05, 0.05), "alloy_orange")
			_pbox(parent, Vector3(0, 3.95, -0.14), Vector3(0.56, 0.05, 0.05), "alloy_bright")
			_pcyl(parent, Vector3(0, 3.15, 0.02), 0.34, 0.10, 0.16, "alloy_mid", 10, Vector3(1.15, 0, 0))
			_porb(parent, Vector3(0, 4.52, -0.14), Vector3(0.28, 0.28, 0.28), "glow_cyan")
			if not is_ghost:
				world.lamp(parent, Vector3(0, 4.52, -0.14), "64ffff", 2.4, 6.0)
		"rug":
			# Layered woven reed & crimson-bordered hearth rug with organic predator-hide pelt centerpiece
			_pbox(parent, Vector3(0, 0.008, 0), Vector3(2.04, 0.014, 1.44), "reed_a")
			_pbox(parent, Vector3(0, 0.011, 0), Vector3(1.88, 0.014, 1.28), "weave_red")
			_pbox(parent, Vector3(0, 0.014, 0), Vector3(1.68, 0.014, 1.08), "reed_b")
			# Woven fringe tassels along both short ends
			for sx in [-1.05, 1.05]:
				for i in 11:
					var fz = -0.65 + i * 0.13
					_pbox(parent, Vector3(sx, 0.006, fz), Vector3(0.09, 0.008, 0.045), "reed_b" if i % 2 == 0 else "wood_trim")
			# Contoured predator-hide pelt centerpiece (body + 4 splayed limb lobes + spine stripe)
			_pcyl(parent, Vector3(0, 0.018, 0), 0.56, 0.58, 0.014, "hide_pelt", 12)
			_pbox(parent, Vector3(0, 0.019, 0), Vector3(1.18, 0.014, 0.68), "hide_pelt")
			for sx in [-0.58, 0.58]:
				for sz in [-0.36, 0.36]:
					_pcyl(parent, Vector3(sx, 0.018, sz), 0.18, 0.20, 0.013, "hide_pelt", 8)
					_pcyl(parent, Vector3(sx * 1.04, 0.020, sz * 1.04), 0.10, 0.11, 0.012, "hide_warm", 8)
			_pbox(parent, Vector3(0, 0.022, 0), Vector3(1.22, 0.009, 0.14), "wood_dark")
			_pbox(parent, Vector3(0, 0.023, 0), Vector3(0.96, 0.008, 0.05), "hide_warm")
		"lamp":
			# Heirloom bronze-and-timber caged crystal lantern with glass chimney & brass carry bail
			_pcyl(parent, Vector3(0, 0.025, 0), 0.135, 0.155, 0.05, "wood_dark", 8)
			_pcyl(parent, Vector3(0, 0.065, 0), 0.115, 0.130, 0.035, "bronze", 8)
			# Glowing faceted flux-crystal core + warm glass chimney
			_pcyl(parent, Vector3(0, 0.165, 0), 0.042, 0.058, 0.15, "glow_warm", 6)
			_pcyl(parent, Vector3(0, 0.255, 0), 0.006, 0.042, 0.045, "glow_warm", 6)
			if not is_ghost:
				_pcyl(parent, Vector3(0, 0.18, 0), 0.088, 0.095, 0.20, "glass_warm", 10)
			# 4 protective bronze lantern cage ribs
			for i in 4:
				var a = i * PI * 0.5 + PI * 0.25
				var rx = cos(a) * 0.105
				var rz = sin(a) * 0.105
				_prod(parent, Vector3(rx, 0.075, rz), Vector3(rx * 0.92, 0.295, rz * 0.92), 0.011, "bronze")
			# Stepped vented bronze hood, brass cap & tilted carry bail
			_pcyl(parent, Vector3(0, 0.30, 0), 0.115, 0.138, 0.035, "bronze", 8)
			_pcyl(parent, Vector3(0, 0.335, 0), 0.055, 0.110, 0.045, "alloy_dark", 8)
			_pcyl(parent, Vector3(0, 0.372, 0), 0.028, 0.042, 0.032, "brass", 8)
			_prod(parent, Vector3(-0.10, 0.31, 0), Vector3(-0.07, 0.42, 0.05), 0.009, "brass")
			_prod(parent, Vector3(0.10, 0.31, 0), Vector3(0.07, 0.42, 0.05), 0.009, "brass")
			_prod(parent, Vector3(-0.07, 0.42, 0.05), Vector3(0.07, 0.42, 0.05), 0.010, "brass")
			if not is_ghost:
				world.lamp(parent, Vector3(0, 0.22, 0), "ffd28a", 2.8, 9.0)

const SurfaceCollision = preload("res://surface_collision.gd")
var fitted_shapes = {}

func build_colliders(body, id):
	if fences.has(id): return # Fitted after the record exists.
	if id in stone_steps.WIDTH:
		# Each flight gets its own terrain-fitted solid when placed.
		body.add_child(CollisionShape3D.new())
		return
	if id in fired.FILE:
		fired.fit(self, body, id)
		return
	if id in OUTPOST_FRAMES:
		for key in ["BraceL", "BraceR"]:
			var brace = body.get_parent().get_node(key)
			_add_box_col(body, brace.position, brace.scale, brace.rotation)
	# Smooth surfaces for walking, solid rectangular construction and glazed walls.
	# Everything else defaults to its assembled local shape, shared across placements.
	match id:
		"living_filter":
			SurfaceCollision.attach(body, filter_model.solid())
		"heartbed", "breathing_post", "feeding_trough":
			SurfaceCollision.attach(body, YardModel.solid(id))
		"workbench":
			SurfaceCollision.attach(body, bench_model.solid(1))
		"forge":
			if not fitted_shapes.has(id):
				fitted_shapes[id] = SurfaceCollision.from_faces(forge_model.meshes.Hearth.get_faces())
			SurfaceCollision.attach(body, fitted_shapes[id])
		Kiln.Model.ID:
			SurfaceCollision.attach(body, kiln_model.solid("kiln"))
		BrickForge.ID:
			SurfaceCollision.attach(body, brick_forge_model.solid(BrickForge.ID))
		"outpost_hearth", "outpost_range", "juice_press", "prep_counter", "kitchen_rack":
			for shape in kitchen.solids(id):
				SurfaceCollision.attach(body, shape)
		"waystone_pad", "waystone_field", "transit_hub", "transit_pad":
			for shape in transit_model.solids(id):
				SurfaceCollision.attach(body, shape)
		"foundation":
			_add_box_col(body, Vector3(0, -0.12, 0), Vector3(2.0, 0.24, 2.0))
		"floor":
			# Flush walking surface, with the spaces below open between joists.
			for part in furniture.floor_parts():
				_add_box_col(body, part[0], part[1])
		"wall", "window", "doorway", "half_wall":
			frontier.fit_wall(self,body,id)
		"plank_wall":
			_add_box_col(body, Vector3(0, WALL_H * 0.5, 0), Vector3(2.0, WALL_H, 0.18))
		"outpost_wall", "outpost_doorway", "outpost_window", "outpost_half_wall":
			for part in outpost.FRAME[id]:
				_add_box_col(body, part[0], part[1])
		"plank_half_wall":
			_add_box_col(body, Vector3(0, 0.625, 0), Vector3(2.0, 1.25, 0.18))
		"stairs":
			# Smooth walkable ramp collider
			var ang = atan2(WALL_H, 2.0)
			var rlen = sqrt(WALL_H * WALL_H + 4.0)
			_add_box_col(body, Vector3(0, WALL_H * 0.5 - 0.08, 0), Vector3(1.96, 0.16, rlen), Vector3(ang, 0, 0))
		"rug":
			_add_box_col(body, Vector3(0, 0.008, 0), Vector3(2.04, 0.016, 1.44))
		_:
			# Old saves can contain unavailable pieces. Keep their records on reload.
			if piece_def(id).id != id: return
			if id in outpost.LOOKS:
				outpost.fit(self, body, id)
				return
			if not fitted_shapes.has(id):
				fitted_shapes[id] = SurfaceCollision.from_model(body.get_parent())
			SurfaceCollision.attach(body, fitted_shapes[id])

# Where a hearth or a counter stands against either side of a wall. Not a joint: nothing builds on from here.
func face_sockets(id):
	var face = WALL_FACE.get(id, WALL_SILL.get(id, 0.))
	if face == 0.: return []
	return range(2).map(func(side): return {"pos": Vector3(0, 0, face if side == 0 else -face), "rot": side * PI, "kind": "wall_face" if id in WALL_FACE else "wall_sill"})

const OUTPOST_BEAM_HEIGHT = .256

func local_sockets(id):
	var s = []
	match id:
		"foundation", "floor", "fired_floor":
			if id == "foundation":
				for i in 4:
					s.append({"pos": masonry.EDGES[i] * masonry.OUTER, "rot": i * PI * 0.5, "kind": "stone_edge"})
			for off in [Vector3(GRID, 0, 0), Vector3(-GRID, 0, 0), Vector3(0, 0, GRID), Vector3(0, 0, -GRID)]:
				s.append({"pos": off, "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3.ZERO, "rot": 0.0, "kind": "surface_center"})
			s.append({"pos": Vector3(0, 0, -1.0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(0, 0, 1.0), "rot": PI, "kind": "wall_edge"})
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": PI * 0.5, "kind": "wall_edge"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": -PI * 0.5, "kind": "wall_edge"})
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					s.append({"pos": Vector3(sx, 0, sz), "rot": 0.0, "kind": "corner"})
			for mid in [Vector3(0, 0, -1.0), Vector3(0, 0, 1.0), Vector3(-1.0, 0, 0), Vector3(1.0, 0, 0)]:
				s.append({"pos": mid, "rot": 0.0, "kind": "corner"})
			for hs in [-0.5, 0.5]:
				s.append({"pos": Vector3(hs, 0, -1.0), "rot": 0.0, "kind": "beam_1m"})
				s.append({"pos": Vector3(hs, 0, 1.0), "rot": PI, "kind": "beam_1m"})
				s.append({"pos": Vector3(-1.0, 0, hs), "rot": PI * 0.5, "kind": "beam_1m"})
				s.append({"pos": Vector3(1.0, 0, hs), "rot": -PI * 0.5, "kind": "beam_1m"})
		"wall", "doorway", "window", "plank_wall", "outpost_wall", "outpost_doorway", "outpost_window", "fired_wall", "fired_doorway", "fired_window", "fired_arch":
			s.append({"pos": Vector3(0, WALL_H, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-0.5, WALL_H, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(0.5, WALL_H, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(0, WALL_H, -1.0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(0, WALL_H, 1.0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": 0.0, "kind": "corner"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": 0.0, "kind": "corner"})
		"pillar", "pillar_half", "outpost_post", "outpost_post_half":
			var h = WALL_H if id in ["pillar", "outpost_post"] else WALL_H * 0.5
			s.append({"pos": Vector3(0, h, 0), "rot": 0.0, "kind": "corner"})
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					s.append({"pos": Vector3(sx, h, sz), "rot": 0.0, "kind": "deck_center"})
			var depth = LOG_PITCH if id in frontier.POSTS else OUTPOST_BEAM_HEIGHT
			var beam_ys = [0.0, WALL_H * 0.5 - depth, WALL_H - depth] if id in ["pillar", "outpost_post"] else [0.0, h - depth]
			for by in beam_ys:
				for d2 in [[Vector3(1.0, by, 0), 0.0], [Vector3(-1.0, by, 0), 0.0], [Vector3(0, by, 1.0), PI * 0.5], [Vector3(0, by, -1.0), PI * 0.5]]:
					s.append({"pos": d2[0], "rot": d2[1], "kind": "beam_2m", "seat": depth if by>0. else 0.})
				for d1 in [[Vector3(0.5, by, 0), 0.0], [Vector3(-0.5, by, 0), 0.0], [Vector3(0, by, 0.5), PI * 0.5], [Vector3(0, by, -0.5), PI * 0.5]]:
					s.append({"pos": d1[0], "rot": d1[1], "kind": "beam_1m", "seat": depth if by>0. else 0.})
		"beam", "outpost_beam":
			var depth = LOG_PITCH if id in frontier.BEAMS else OUTPOST_BEAM_HEIGHT
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "beam_2m"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "beam_2m"})
			s.append({"pos": Vector3(-1.5, 0, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(1.5, 0, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(0, depth, 0), "rot": 0.0, "kind": "wall_edge"})
			for sx in [-1.0, 0.0, 1.0]:
				s.append({"pos": Vector3(sx, depth, 0), "rot": 0.0, "kind": "corner"})
			s.append({"pos": Vector3(0, depth, -1.0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(0, depth, 1.0), "rot": 0.0, "kind": "deck_center"})
		"beam_half", "outpost_beam_half":
			var depth = LOG_PITCH if id in frontier.BEAMS else OUTPOST_BEAM_HEIGHT
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(-1.5, 0, 0), "rot": 0.0, "kind": "beam_2m"})
			s.append({"pos": Vector3(1.5, 0, 0), "rot": 0.0, "kind": "beam_2m"})
			s.append({"pos": Vector3(0, depth, 0), "rot": 0.0, "kind": "beam_1m"})
			for sx in [-0.5, 0.5]:
				s.append({"pos": Vector3(sx, depth, 0), "rot": 0.0, "kind": "corner"})
		"half_wall", "plank_half_wall", "outpost_half_wall", "fired_half_wall", "fired_half_up", "fired_half_fan":
			s.append({"pos": Vector3(0, 1.25, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-0.5, 1.25, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(0.5, 1.25, 0), "rot": 0.0, "kind": "beam_1m"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "wall_edge"})
			s.append({"pos": Vector3(-1.0, 0, 0), "rot": 0.0, "kind": "corner"})
			s.append({"pos": Vector3(1.0, 0, 0), "rot": 0.0, "kind": "corner"})
		"roof", "outpost_roof", "fired_roof":
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 0, -GRID), "rot": PI, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 1.25, -GRID), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, GRID), "rot": 0.0, "kind": "roof_center"})
		"roof_ridge", "outpost_roof_ridge", "fired_roof_ridge":
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, GRID), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, -1.25, -GRID), "rot": PI, "kind": "roof_center"})
		"roof_outer", "roof_inner", "outpost_roof_outer", "outpost_roof_inner", "fired_roof_outer", "fired_roof_inner":
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 0, GRID), "rot": 0.0, "kind": "roof_center"})
			s.append({"pos": Vector3(0, 0, -GRID), "rot": 0.0, "kind": "roof_center"})
		"stairs":
			s.append({"pos": Vector3(0, WALL_H, -GRID), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(0, 0, GRID), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(GRID, 0, 0), "rot": 0.0, "kind": "deck_center"})
			s.append({"pos": Vector3(-GRID, 0, 0), "rot": 0.0, "kind": "deck_center"})
	return s

func update_preview(cam, player_pos, bag, free_place = false):
	var d = piece_def(selected)
	if ghost_type != d.id:
		rebuild_ghost()
	ghost_root.visible = true
	aim_dismantle = null

	var space = get_world_3d().direct_space_state
	var ray_from = cam.global_position
	var ray_dir = -cam.global_basis.z
	var ray_to = ray_from + ray_dir * 8.0
	var q = PhysicsRayQueryParameters3D.create(ray_from, ray_to, 3) # layers 1 (world) + 2 (build)
	var hit = space.intersect_ray(q)

	var hit_pos = to_local(ray_from + ray_dir * 4.5)
	var hit_on_build = false
	if not hit.is_empty():
		hit_pos = to_local(hit.position)
		var col = hit.collider
		if col and col.has_meta("piece"):
			aim_dismantle = col.get_meta("piece")
			hit_on_build = true
	else:
		hit_pos = world.ground(hit_pos.x, hit_pos.z)

	# Allow dismantling through a rack's open center without hovering new pieces on empty air.
	if not containers.is_empty():
		var target = space.intersect_ray(PhysicsRayQueryParameters3D.create(ray_from, hit.position if hit else ray_to, Storage.RACK_TARGET))
		if target: aim_dismantle = target.collider.get_meta("piece")

	var candidate_pos = hit_pos
	var candidate_rot = free_rot
	preview_snapped = false

	if fences.gate_count:
		var pick = space.intersect_ray(PhysicsRayQueryParameters3D.create(ray_from, hit.position if hit else ray_to, fences.HIT))
		if pick: aim_dismantle = pick.collider.get_meta("piece")

	var pen = fences.has(d.id)
	if pen:
		var placement = fences.preview(self,d.id,hit_pos,free_place)
		candidate_pos = placement[0]
		candidate_rot = placement[1]
	elif not free_place and d.snaps.size() > 0 and pieces.size() > 0:
		var best_dist = 1.55
		var best_sock = null
		for p in pieces:
			if p.pos.distance_to(hit_pos) > 5.5:
				continue
			for s in p.sockets:
				if not (s.kind in d.snaps):
					continue
				var target = s.world_pos
				if s.get("seat",0.) > 0.:
					# A mixed post and beam still meet at the same deck height.
					target.y += s.seat - (LOG_PITCH if d.id in frontier.BEAMS else OUTPOST_BEAM_HEIGHT)
				var dist = target.distance_to(hit_pos)
				if s.kind == "stone_edge":
					var outward = Basis(Vector3.UP, s.world_rot).z
					if masonry.lookup(p.pos + outward * GRID): continue
					# Aiming low on a raised foundation still targets its upper lip.
					var delta = hit_pos - s.world_pos
					dist = Vector3(delta.x, maxf(delta.y, 0.), delta.z).length() if delta.y >= -2.5 else INF
				elif s.kind in ["wall_face", "wall_sill"]:
					# Aim anywhere up the wall, on the side you want it
					var delta = hit_pos - s.world_pos
					dist = Vector2(delta.x, delta.z).length() if delta.y > -.4 and delta.y < WALL_H + .1 else INF
				if dist < best_dist:
					best_dist = dist
					best_sock = s
					candidate_pos = target
		if best_sock != null:
			var step = d.snap_rot
			var diff = wrapf(free_rot - best_sock.world_rot, -PI, PI)
			candidate_rot = wrapf(best_sock.world_rot + float(roundi(diff / step)) * step, -PI, PI)
			preview_snapped = true

	if not pen and not preview_snapped:
		if d.id == "foundation":
			var g = world.ground(candidate_pos.x, candidate_pos.z)
			candidate_pos = Vector3(g.x, g.y + 0.20, g.z)
		elif d.id in ["workbench", "heater", "beacon"]:
			if not hit_on_build:
				candidate_pos = world.ground(candidate_pos.x, candidate_pos.z)
		elif d.id in kitchen.ROOM or MASONRY.has(d.id):
			candidate_pos = _floor_below(space, hit, candidate_pos)
		elif not hit_on_build:
			candidate_pos = world.ground(candidate_pos.x, candidate_pos.z)
			if d.id in TRANSIT_PADS:
				candidate_pos.y = transit_model.seat(world, d.id, candidate_pos).y

	preview_pos = candidate_pos
	preview_rot = candidate_rot
	ghost_root.position = preview_pos
	ghost_root.rotation = Vector3(0, preview_rot, 0)
	if pen:
		fences.fit(ghost_piece,d.id,fences.profile(self,d.id,preview_pos,preview_rot))
	elif d.id == "foundation":
		masonry.preview(ghost_piece, preview_pos, preview_rot)
	elif d.id in LOG_WALLS:
		ghost_piece.get_node("Sill").visible = _on_stone(preview_pos, preview_rot)
	elif d.id in frontier.BEAMS:
		frontier.fit_header(self,ghost_piece,d.id,preview_pos,ghost_root.basis.x)
	elif d.id in stone_steps.WIDTH:
		stone_steps.preview(masonry, ghost_piece, d.id, preview_pos, preview_rot, preview_snapped)
	if d.id in OUTPOST_FRAMES:
		var axis = ghost_root.basis.x
		ghost_piece.get_node("JointL").visible = not _sync_outpost_joint(preview_pos - axis, true)
		ghost_piece.get_node("JointR").visible = not _sync_outpost_joint(preview_pos + axis, true)
	if fired.PIER.has(d.id):
		var along = ghost_root.basis.x
		ghost_piece.get_node("JointL").visible = not fired.sync_joint(self, preview_pos - along, true)
		ghost_piece.get_node("JointR").visible = not fired.sync_joint(self, preview_pos + along, true)

	preview_valid = validate_placement(d, preview_pos, preview_rot, player_pos, bag)
	apply_ghost_mat(ghost_ok_mat if preview_valid else ghost_bad_mat)
	return preview_valid

# Aimed at a wall or a shelf, a standing piece goes on the floor in front of it
func _floor_below(space, hit, p):
	if hit.is_empty(): return world.ground(p.x, p.z)
	if hit.normal.y > .7: return p
	var from = hit.position + Vector3(hit.normal.x, 0, hit.normal.z).normalized() * .45
	var under = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 5., 3))
	return to_local(under.position) if under else world.ground(p.x, p.z)

func _same_slot_group(a, b):
	if a in WALL_SLOTS and b in WALL_SLOTS:
		return true
	var decks = ["foundation", "floor", "fired_floor"]
	if a in decks and b in decks:
		return true
	var roofs = ["roof", "roof_ridge", "roof_outer", "roof_inner", "outpost_roof", "outpost_roof_ridge", "outpost_roof_outer", "outpost_roof_inner"] + fired.ROOFS
	if a in roofs and b in roofs:
		return true
	var posts = ["pillar", "pillar_half", "outpost_post", "outpost_post_half"]
	if a in posts and b in posts:
		return true
	var beams = ["beam", "beam_half", "outpost_beam", "outpost_beam_half"]
	if a in beams and b in beams:
		return true
	return a == b

# What has to happen before a piece can be built at all
func locked(d):
	if d.id == "core" and not world.rescued: return "Rescue Issa"
	if d.id in [Filter.ID, YardModel.BED, YardModel.POST] and not get_parent().mother.won: return "Beat Old Mother Cap"
	if d.id == Kiln.Model.ID and not get_parent().rescue.seven.settled(): return "Give Seven a home"
	if d.id == YardModel.TROUGH and get_parent().creatures.pets.all().is_empty(): return "Win over an animal first"
	return ""

func validate_placement(d, p, rot_y, player_pos, bag):
	preview_reason = ""
	if d.get("deferred", false): return false
	if locked(d) != "":
		preview_reason = locked(d) + " to unlock " + ("the Core" if d.id == "core" else "the " + d.name)
		return false
	if not affordable(d, bag):
		preview_reason = "Need " + cost_text(d.cost, d.get("parts", {}))
		return false
	preview_reason = world.build_limit(Vector2(p.x,p.z))
	if preview_reason == "":
		preview_reason = BossGround.limit(get_parent(), d.id, Vector2(p.x,p.z))
	if preview_reason != "":
		return false
	if fences.has(d.id):
		preview_reason = fences.check(self,d.id,p,rot_y,player_pos)
		return preview_reason.is_empty()
	if d.id in stone_steps.WIDTH:
		if not preview_snapped:
			preview_reason = "Aim at a stone foundation edge"
			return false
		preview_reason = stone_steps.check(self, d.id, p, rot_y, player_pos)
		return preview_reason.is_empty()
	if d.id == "foundation":
		if p.y - world.height(p.x, p.z) > 2.2:
			preview_reason = "Too high above ground"
			return false
		var local = (player_pos - p).rotated(Vector3.UP, -rot_y)
		if local.y < -0.02 and maxf(absf(local.x), absf(local.z)) < masonry.OUTER + .30:
			preview_reason = "Step clear of the foundation"
			return false
		for rec in pieces:
			if rec.id not in stone_steps.WIDTH: continue
			var out = Basis(Vector3.UP, rec.rot_y).z
			if p.distance_to(rec.pos + out * (GRID - masonry.OUTER)) < JOINT_TOLERANCE:
				preview_reason = "Dismantle the steps on this edge first"
				return false
		if not world.clear_for_build(p, 1.35):
			preview_reason = "Blocked by wreck or obstacle"
			return false
	elif d.id in ["workbench", "heater", "beacon"]:
		if not world.clear_for_build(p, 0.65):
			preview_reason = "Obstructed"
			return false
	else:
		if not world.clear_for_build(p, 0.95 if MASONRY.has(d.id) or d.id in TRANSIT_PADS and d.id != "transit_pad" else 0.65):
			preview_reason = "Obstructed"
			return false
	if d.id in TRANSIT_PADS and transit_model.too_steep(world, d.id, p) and not _on_deck(p):
		preview_reason = "Too steep here. Level it or lay a foundation"
		return false
	if d.id in Storage.SIZES or d.id in ["forge", Filter.ID] or YardModel.has(d.id) or d.id in TRANSIT_PADS or d.id in BED_IDS:
		var bounds = Filter.ROOM if d.id == Filter.ID else YardModel.ROOM[d.id] if YardModel.has(d.id) else Storage.SIZES.get(d.id, transit_model.PADS[d.id].room if d.id in TRANSIT_PADS else Vector3(1.94, 1.48, 1.45))
		var center = p
		if d.id in BED_IDS:
			bounds = BedModel.clearance(d.id)
			center += BedModel.CENTER.rotated(Vector3.UP, rot_y)
		var local_player = (player_pos - center).rotated(Vector3.UP, -rot_y)
		if abs(local_player.x) < bounds.x * 0.5 + 0.32 and abs(local_player.z) < bounds.z * 0.5 + 0.32 and abs(local_player.y) < bounds.y:
			preview_reason = "Too close to you"
			return false
		var query = PhysicsShapeQueryParameters3D.new()
		query.shape = BoxShape3D.new()
		query.shape.size = bounds - Vector3.ONE * 0.04
		query.transform = Transform3D(Basis(Vector3.UP, rot_y), to_global(center + Vector3.UP * bounds.y * 0.5))
		query.collision_mask = 2 | Storage.RACK_TARGET
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			preview_reason = "Leave space for the bed" if d.id in BED_IDS else "Leave space for the forge" if d.id == "forge" else "Leave space for the filter" if d.id == Filter.ID else "Leave space for the " + YardModel.NOUN[d.id] if YardModel.has(d.id) else ("Leave space for the pad" if d.id in TRANSIT_PADS else "Leave space for storage")
			return false
	if d.id in kitchen.ROOM or MASONRY.has(d.id):
		if d.id == "kitchen_rack" and not pieces.any(func(o): return o.id in WALL_FACE and o.sockets.any(func(s): return s.kind == "wall_face" and s.world_pos.distance_to(p) < .02 and absf(wrapf(s.world_rot - rot_y, -PI, PI)) < .02)):
			preview_reason = "Aim at a solid wall"
			return false
		var room = kitchen.box_of(d.id) if d.id in kitchen.ROOM else MASONRY[d.id]
		var turn = Basis(Vector3.UP, rot_y)
		var near = (player_pos - p).rotated(Vector3.UP, -rot_y)
		if room.grow(.32).has_point(Vector3(near.x, clampf(near.y + .9, room.position.y, room.end.y), near.z)) and near.y > room.position.y - 1.8 and near.y < room.end.y:
			preview_reason = "Too close to you"
			return false
		var query = PhysicsShapeQueryParameters3D.new()
		query.shape = BoxShape3D.new()
		# A rug or a step in the floor doesn't stop it standing there
		query.shape.size = room.size - Vector3(.04, .08, .04)
		query.transform = Transform3D(turn, to_global(p + turn * (room.get_center() + Vector3.UP * .03)))
		query.collision_mask = 2 | Storage.RACK_TARGET
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			preview_reason = "Leave space for the " + kitchen.CALLED.get(d.id, "forge" if d.id == BrickForge.ID else "kiln")
			return false
	# Prevent duplicate overlap in the same slot
	for existing in pieces:
		if (d.id == "core" or d.id in BED_IDS) and (existing.id in kitchen.ROOM and kitchen.gap(existing, p) < .62 or MASONRY.has(existing.id) and kitchen.gap(existing, p, MASONRY[existing.id]) < .62):
			preview_reason = "Leave room between stations"
			return false
		if (d.id == "core" or d.id in BED_IDS) and (existing.id in BED_IDS or existing.id in ["heater", "workbench", "beacon", "core", "forge"]) and existing.pos.distance_to(p) < 1.05:
			preview_reason = "Leave room between stations"
			return false
		if existing.pos.distance_to(p) < 0.22 and _same_slot_group(existing.id, d.id):
			preview_reason = "Already built here"
			return false
	# Prevent trapping player inside solid wall/station
	if d.id in PLANK_WALLS:
		var local_player = (player_pos - p).rotated(Vector3.UP, -rot_y)
		var height = _plank_height(d.id)
		if absf(local_player.x) < GRID * 0.5 + 0.32 and absf(local_player.z) < 0.41 and local_player.y > -1.8 and local_player.y < height:
			preview_reason = "Too close to you"
			return false
	if d.id in ["wall", "outpost_wall", "fired_wall", "workbench", "heater", "beacon", "core"] and player_pos.distance_to(p + Vector3.UP * 0.9) < 0.72:
		preview_reason = "Too close to you"
		return false
	return true

func place_piece(id, p, rot_y):
	var root = Node3D.new()
	root.position = p
	root.rotation = Vector3(0, rot_y, 0)
	add_child(root)
	build_visuals(root, id, false)

	var body = StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	root.add_child(body)
	build_colliders(body, id)

	var basis = Basis(Vector3.UP, rot_y)
	var world_socks = []
	for s in local_sockets(id) + face_sockets(id):
		world_socks.append({
			"world_pos": p + basis * s.pos,
			"world_rot": wrapf(rot_y + s.rot, -PI, PI),
			"kind": s.kind
		})
		if s.has("seat"): world_socks[-1].seat = s.seat

	var rec = {
		"id": id,
		"node": root,
		"body": body,
		"pos": p,
		"rot_y": rot_y,
		"sockets": world_socks
	}
	body.set_meta("piece", rec)
	pieces.append(rec)
	if fences.has(id):
		fences.install(self,rec)
		if fences.gate(id) and not loading_pieces: sync_grass_decks()
	if not loading_pieces: _refresh_headers(rec)
	_refresh_outpost_joints(rec)
	fired.changed(self, rec)
	if id in Inventory.STORAGE:
		rec.merge({"title":piece_def(id).name, "stock":Inventory.empty(Inventory.STORAGE[id])})
		containers.append(rec)
		Storage.add_target(rec)
	elif Forge.WORKS.has(id):
		(forge_model if id == "forge" else brick_forge_model).fit(rec)
		Forge.install(rec)
		forges.append(rec)
	elif id == Kiln.Model.ID:
		kiln_model.fit(rec)
		Kiln.install(rec)
		kilns.append(rec)
	elif id == "workbench":
		rec.level = 1
	elif id == "core":
		rec.merge({"title": "Settlement %02d" % (cores.size()+1), "tier": 0, "active": false, "region": world.wilds.index_at(Vector2(p.x,p.z))})
		cores.append(rec)
	elif YardModel.has(id):
		rec.merge(YardModel.fresh(id))
		if not loading_pieces: sync_grass_decks()
	elif id in BED_IDS:
		beds.append(rec)
	elif id in TRANSIT_PADS:
		var region = world.wilds.index_at(Vector2(p.x, p.z))
		var rname = world.wilds.NAMES[region] if region >= 0 and region < world.wilds.NAMES.size() else "Field"
		var number = transit_pads.size() + 1
		while transit_pads.any(func(other): return other.title == "%s %02d" % [rname, number]): number += 1
		rec.merge({"title": "%s %02d" % [rname, number], "region": region})
		transit_pads.append(rec)
		if not loading_pieces: sync_grass_decks()
	claims_dirty = true
	housing_revision += 1
	if id == "foundation":
		masonry.add(rec, loading_pieces)
		if not loading_pieces: _refresh_sills(rec.pos)
		if not loading_pieces: sync_grass_decks()
	elif id in stone_steps.WIDTH:
		stone_steps.fit(masonry, rec)
		if not loading_pieces: sync_grass_decks()
	if id in PLANK_WALLS or id in GABLES:
		_align_planks(rec)
	if not loading_pieces and (id in STRAIGHT_WALLS or id in ["roof", "outpost_roof", "slope_wall", "slope_wall_r", "outpost_slope_l", "outpost_slope_r"]):
		refresh_wall_ends()
	return rec

func _refresh_sills(center):
	for wall in pieces:
		if wall.id in LOG_WALLS and absf(wall.pos.distance_to(center) - 1.) < JOINT_TOLERANCE:
			_refresh_log_panel(wall)

# A piece placed before mixed recipes keeps its original refund across saves.
# Look up both prices locally. Saves only identify the recipe generation.
func refund_parts(rec):
	var d = piece_def(rec.id)
	if rec.id == "workbench": return bench_model.paid(rec)[1]
	return d.get("old_parts", {}) if rec.get("legacy_cost", false) else d.get("parts", {})

# Swap the bench for the same one a level up or down, where it stands
func set_bench(rec, level):
	if rec.level == level: return
	rec.level = level
	for o in rec.node.get_children() + rec.body.get_children():
		if o == rec.body: continue
		o.get_parent().remove_child(o)
		o.queue_free()
	bench_model.show(rec.node, level)
	bench_model.lights(world, rec.node, level)
	SurfaceCollision.attach(rec.body, bench_model.solid(level))

func best_bench(p, max_dist):
	var best = null
	for rec in pieces:
		if rec.id == "workbench" and rec.pos.distance_to(p) < max_dist and (best == null or rec.level > best.level): best = rec
	return best

func remove_piece(rec):
	if not rec or not (rec in pieces):
		return null
	if Forge.WORKS.has(rec.id):
		if rec.queued + rec.ready > 0: return null
		forges.erase(rec)
	if rec.id == Kiln.Model.ID:
		if Kiln.busy(rec): return null
		kilns.erase(rec)
	if rec.has("stock"):
		if Inventory.used(rec.stock) > 0: return null
		containers.erase(rec)
	var d = piece_def(rec.id)
	pieces.erase(rec)
	if fences.has(rec.id): fences.remove(rec)
	_refresh_headers(rec)
	_refresh_outpost_joints(rec)
	fired.changed(self, rec)
	if rec.id == "core":
		cores.erase(rec)
	elif rec.id in BED_IDS:
		beds.erase(rec)
	elif rec.id in TRANSIT_PADS:
		transit_pads.erase(rec)
		sync_grass_decks()
	claims_dirty = true
	housing_revision += 1
	if is_instance_valid(rec.node):
		rec.node.queue_free()
	if rec.id == "foundation":
		masonry.remove(rec)
		_refresh_sills(rec.pos)
		sync_grass_decks()
	elif rec.id in stone_steps.WIDTH or fences.gate(rec.id) or YardModel.has(rec.id):
		sync_grass_decks()
	if rec.id in PLANK_WALLS or rec.id in GABLES:
		_align_planks(rec)
	if rec.id in STRAIGHT_WALLS or rec.id in ["roof", "outpost_roof", "slope_wall", "slope_wall_r", "outpost_slope_l", "outpost_slope_r"]:
		refresh_wall_ends()
	if rec.id == "workbench":
		var back = (d.old_cost if rec.get("legacy_cost", false) else d.cost).duplicate()
		var extra = bench_model.paid(rec)[0]
		for i in 6: back[i] += extra[i]
		return back
	if rec.get("legacy_cost", false): return d.old_cost
	return Settlement.refund(rec, d.cost) if rec.id == "core" else d.cost

func clear_all():
	housing_revision += 1
	for rec in pieces:
		if is_instance_valid(rec.node):
			rec.node.queue_free()
	pieces.clear()
	fences.clear()
	masonry.clear()
	forges.clear()
	kilns.clear()
	cores.clear()
	beds.clear()
	transit_pads.clear()
	containers.clear()
	claims_dirty = true
	sync_grass_decks()

func _grade_steps(area):
	fences.graded(self,area)
	var changed = false
	for rec in pieces:
		if rec.id in stone_steps.WIDTH and area.grow(stone_steps.MAX_RUN + 1.).has_point(Vector2(rec.pos.x, rec.pos.z)):
			stone_steps.fit(masonry, rec)
			changed = true
	if changed: sync_grass_decks()

func sync_grass_decks():
	if not world or not world.has_method("set_grass_decks"):
		return
	var decks = []
	for rec in transit_pads:
		if not _on_deck(rec.pos):
			decks.append(Vector4(rec.pos.x, rec.pos.z, cos(rec.rot_y), sin(rec.rot_y)))
	for rec in pieces:
		if rec.id == "foundation":
			decks.append(Vector4(rec.pos.x, rec.pos.z, cos(rec.rot_y), sin(rec.rot_y)))
		elif rec.id in stone_steps.WIDTH:
			var axis = Basis(Vector3.UP, rec.rot_y).z
			var count = ceili(rec.run / GRID)
			for i in count:
				var center = rec.pos + axis * rec.run * (i + 0.5) / count
				decks.append(Vector4(center.x, center.z, axis.z, axis.x))
	# Keep grass out of the swing. Foundations and steps get first claim.
	for rec in fences.runs:
		if fences.gate(rec.id):
			for offset in ([-1., 1.] if fences.kind(rec.id)=="pair" else [0.]):
				var center=rec.pos+rec.node.basis.x*offset
				decks.append(Vector4(center.x,center.z,cos(rec.rot_y),sin(rec.rot_y)))
	# Nor through anything standing in the yard
	for rec in pieces:
		if YardModel.has(rec.id) and not _on_deck(rec.pos): decks.append(Vector4(rec.pos.x, rec.pos.z, cos(rec.rot_y), sin(rec.rot_y)))
	# Nor through the blanket Seven has spread out
	var g = world.get_parent()
	var mat = g.rescue.seven.mat if g and "rescue" in g and g.rescue else null
	if is_instance_valid(mat): decks.push_front(Vector4(mat.position.x, mat.position.z, cos(mat.rotation.y), sin(mat.rotation.y)))
	world.set_grass_decks(decks)

func _on_deck(p):
	for rec in pieces:
		if rec.id in ["foundation", "floor"] and absf(rec.pos.y - p.y) < 0.05 and Vector2(rec.pos.x - p.x, rec.pos.z - p.z).length() < 1.0:
			return true
	return false

func count_of(id):
	var c = 0
	for rec in pieces:
		if rec.id == id:
			c += 1
	return c

func bed_center(rec):
	return rec.pos + BedModel.CENTER.rotated(Vector3.UP, rec.rot_y)

func nearest_bed(p, radius):
	var best = null
	for rec in beds:
		var distance = bed_center(rec).distance_to(p)
		if distance < radius:
			best = rec
			radius = distance
	return best

func nearest_piece(p, id, max_dist = 999.0):
	var best = null
	var bd = max_dist
	for rec in pieces:
		if rec.id != id:
			continue
		var d = rec.pos.distance_to(p)
		if d < bd:
			bd = d
			best = rec
	return best

# Heaters, the hearth and the range all warm a room and keep wild things off
func nearest_heat(p, max_dist = 999.0):
	var best = null
	for rec in pieces:
		if rec.id not in HEAT: continue
		var d = rec.pos.distance_to(p)
		if d < max_dist:
			max_dist = d
			best = rec
	return best

func has_heater_near(p, radius = 8.0):
	return nearest_heat(p, radius) != null

func shelter_state(p):
	# Returns {sheltered: bool, roof: bool, walls: int, warm_heater: bool}
	var space = get_world_3d().direct_space_state
	var origin = to_global(p) + Vector3.UP * 1.15
	var up_q = PhysicsRayQueryParameters3D.create(origin, origin + Vector3.UP * 10.0, 2)
	var roof = not space.intersect_ray(up_q).is_empty()
	var walls = 0
	for dir in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var hq = PhysicsRayQueryParameters3D.create(origin, origin + dir * 6.5, 2)
		if not space.intersect_ray(hq).is_empty():
			walls += 1
	var warm_heater = has_heater_near(p, 8.0)
	return {
		"sheltered": roof and walls >= 2,
		"roof": roof,
		"walls": walls,
		"warm_heater": warm_heater
	}

func serialize():
	var arr = []
	for rec in pieces:
		arr.append({
			"id": rec.id,
			"p": [snappedf(rec.pos.x, 0.001), snappedf(rec.pos.y, 0.001), snappedf(rec.pos.z, 0.001)],
			"r": snappedf(rec.rot_y, 0.0001)
		})
		if not rec.get("legacy_cost", false) and piece_def(rec.id).has("old_cost"): arr[-1].mixed = true
		if rec.has("swing"): arr[-1].swing = rec.swing
		if rec.id in frontier.BEAMS: arr[-1].beam_depth = LOG_PITCH
		if rec.has("stock"):
			arr[-1].merge({"title":rec.title, "stock":rec.stock.duplicate(true)})
		elif Forge.WORKS.has(rec.id):
			arr[-1].merge({"queued":rec.queued, "ready":rec.ready, "due":rec.due})
		elif rec.id == Kiln.Model.ID:
			arr[-1].merge({"queue":rec.queue.duplicate(), "ready":rec.ready.duplicate(), "due":rec.due})
		elif rec.id == "core":
			arr[-1].merge({"title": rec.title, "tier": rec.tier})
		elif rec.id == "workbench":
			arr[-1].level = rec.level
		elif YardModel.has(rec.id):
			arr[-1].merge(Yard.pack(rec))
		elif rec.id in TRANSIT_PADS:
			arr[-1].merge({"title": rec.title})
	return arr

# Older saves store positions, not attachment IDs. Only refit a wall-mounted
# piece if both its location and its facing match a former Frontier socket.
func _refit_log_mounts():
	var old_depths = {"wall": .145, "half_wall": .145, "window": .152}
	var anchors = []
	for wall in pieces:
		if wall.id not in old_depths: continue
		for socket in wall.sockets:
			if socket.kind not in ["wall_face", "wall_sill"]: continue
			var old_pos = wall.pos + Basis(Vector3.UP, socket.world_rot).z * old_depths[wall.id]
			anchors.append([old_pos, socket])
	for rec in pieces:
		if rec.id not in kitchen.ROOM: continue
		var snaps = piece_def(rec.id).snaps
		if snaps.is_empty(): continue
		for anchor in anchors:
			if rec.pos.distance_to(anchor[0]) > .003: continue
			var socket = anchor[1]
			if socket.kind not in snaps or absf(wrapf(rec.rot_y - socket.world_rot, -PI, PI)) > .001: continue
			rec.pos = socket.world_pos
			rec.node.position = rec.pos
			break

# Saved positions are the bottoms of beams. Preserve the top elevation
# at old upper post sockets and deck edges. Leave low rails on the floor.
func _refit_headers(old_beams):
	for beam in old_beams:
		var axis = beam.node.basis.x
		var span = GRID * (.25 if beam.id == "beam_half" else .5)
		var top = beam.pos + Vector3.UP*OUTPOST_BEAM_HEIGHT
		for other in pieces:
			var delta = other.pos - top
			if delta.length_squared() > 8.: continue
			if other.id in ["pillar","pillar_half","outpost_post","outpost_post_half"]:
				var level = -delta.y
				if absf(level-WALL_H*.5)>.004 and (other.id.ends_with("half") or absf(level-WALL_H)>.004): continue
				delta.y = 0.
				if minf((delta-axis*span).length(),(delta+axis*span).length())>.004: continue
			elif other.id == "floor":
				var deck = other.node.basis.inverse()*delta
				if absf(deck.y)>.004 or absf(delta.dot(axis))>GRID*.5-span+.004: continue
				if absf(absf(delta.dot(beam.node.basis.z))-GRID*.5)>.004: continue
				if absf(sin(2.*(beam.rot_y-other.rot_y)))>.004: continue
			else: continue
			var shift = Vector3.UP*(OUTPOST_BEAM_HEIGHT-LOG_PITCH)
			beam.pos += shift
			beam.node.position = beam.pos
			for socket in beam.sockets: socket.world_pos += shift
			break

func deserialize(arr):
	clear_all()
	if not (arr is Array):
		return
	loading_pieces = true
	var old_beams = []
	for row in arr:
		if row is Dictionary and row.has("id") and row.has("p") and row.has("r"):
			var p = row.p
			var rec = place_piece(str(row.id), Vector3(float(p[0]), float(p[1]), float(p[2])), float(row.r))
			if not row.get("mixed", false) and piece_def(rec.id).has("old_cost"): rec.legacy_cost = true
			if rec.has("swing"): fences.restore(rec,row.get("swing",0))
			if rec.id in frontier.BEAMS and not row.has("beam_depth"): old_beams.append(rec)
			if rec.has("stock"):
				rec.title = row.get("title", rec.title)
				rec.stock = Inventory.decode(row.get("stock", rec.stock))
				Inventory.fit_storage(rec)
				Storage.update_fill(world, rec)
			elif Forge.WORKS.has(rec.id):
				rec.queued = int(row.queued)
				rec.ready = int(row.ready)
				rec.due = float(row.due)
				Forge.light(rec)
			elif rec.id == Kiln.Model.ID:
				rec.queue = row.queue.duplicate()
				for item in row.ready: rec.ready[item] = int(row.ready[item])
				rec.due = float(row.due)
				Kiln.light(rec)
			elif rec.id == "core":
				rec.title = row.get("title",rec.title)
				rec.tier = int(row.get("tier",0))
			elif rec.id == "workbench":
				# Every bench from before there were levels could make Capwood gear, so it still can
				set_bench(rec, clampi(int(row.get("level", 2 if rec.get("legacy_cost", false) else 1)), 1, bench_model.NAMES.size()))
			elif YardModel.has(rec.id):
				Yard.restore(self, rec, row)
			elif rec.id in TRANSIT_PADS:
				rec.title = row.get("title", rec.title)
	loading_pieces = false
	_refit_log_mounts()
	_refit_headers(old_beams)
	_refresh_headers()
	masonry.rebuild_all()
	# Old saves anchored the top tread to the wall line. Move only
	# those flights, after all foundations are indexed, regardless of order.
	for rec in pieces:
		if rec.id not in stone_steps.WIDTH: continue
		var out = Basis(Vector3.UP, rec.rot_y).z
		var base = masonry.lookup(rec.pos - out)
		if base and absf(sin(2. * (base.rot_y - rec.rot_y))) < .004:
			rec.pos = base.pos + out * masonry.OUTER
			rec.node.position = rec.pos
			stone_steps.fit(masonry, rec)
	sync_grass_decks()
	refresh_wall_ends()

func affordable(d, supply):
	for i in 6:
		if supply[i] < d.cost[i]: return false
	for key in d.get("parts", {}):
		if get_parent().inventory.stash(key) < d.parts[key]: return false
	return true

func cost_text(cost, extra = {}):
	var names = ["timber", "stone", "reed", "alloy", "crystal", "hide"]
	var parts = []
	for i in 6:
		if cost[i] > 0:
			parts.append(str(cost[i]) + " " + names[i])
	for key in extra:
		parts.append(str(extra[key]) + " " + get_parent().inventory.defs[key].name.to_lower())
	return ", ".join(parts)
