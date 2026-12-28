extends RefCounted
const Core=preload("res://settlement.gd")

# Called at the end of --verify, on its disposable landing only.
static func verify(g):
 assert(g.diagnostic and g.save_path.begins_with("user://verify_"))
 var b=g.builder
 var w=g.world
 var p=w.ground(7.,7.)
 verify_planks(g,p)
 verify_styles(g,p)
 var c=b.place_piece("core",p,0.)
 c.title="Haven"
 Core.refresh(b)
 assert(not c.active)
 var bed=p+Vector3.RIGHT*2.
 b.place_piece("bed",bed,0.)
 b.place_piece("roof",bed+Vector3.UP*2.5,0.)
 b.place_piece("wall",bed+Vector3.FORWARD,0.)
 b.place_piece("plank_wall",bed+Vector3.LEFT,PI*.5)
 b.place_piece("heater",bed+Vector3.RIGHT*2.,0.)
 b.place_piece("workbench",bed+Vector3.RIGHT*4.,0.)
 Core.refresh(b)
 assert(c.active and g.difficulty=="Normal")
 for kind in Core.BUFFER:
  var r=100.+Core.BUFFER[kind]
  assert(Core.avoid(g,p+Vector3.RIGHT*(r-1.),kind)!=Vector3.ZERO)
  assert(Core.avoid(g,p+Vector3.RIGHT*(r+1.),kind)==Vector3.ZERO)
 g.bag=[0,0,0,0,0,0]
 assert(not Core.upgrade(g,c) and c.tier==0)
 g.bag=[40,40,40,40,40,40]
 for tier in 3: assert(Core.upgrade(g,c))
 assert(not Core.upgrade(g,c))
 var link=b.place_piece("core",p+Vector3.RIGHT*290.,0.)
 var far=b.place_piece("core",p+Vector3.RIGHT*380.,0.)
 Core.refresh(b)
 assert(link.active and far.active and far.link==link)
 var outside=p+Vector3.RIGHT*415.
 assert(Core.avoid(g,outside,"grimmaw")==Vector3.ZERO)
 for level in g.records.DIFFICULTIES:
  g.difficulty=level
  assert((Core.avoid(g,p,"grimmaw")!=Vector3.ZERO)==(level in ["Easy","Normal"]))
  assert((Core.avoid(g,outside,"grimmaw")!=Vector3.ZERO)==(level=="Easy"))
  assert(g.save_game() and g.records.info(g.save_path).difficulty==level)
 b.deserialize(g.records.read_slot(g.save_path).pieces)
 Core.refresh(b)
 assert(b.cores[0].title=="Haven" and b.cores[0].tier==3 and b.cores[2].active)
 var refund=b.remove_piece(b.cores[0])
 assert(refund==[24,12,0,8,4,0])
 Core.refresh(b)
 assert(not b.cores[0].active and not b.cores[1].active)
 var initial=g.recoveries
 for reason in ["Combat","Exposure"]:
  g.fallen=""
  g.mode="play"
  if reason=="Combat": g.combat.take(500.,g.pos)
  else:
   g.set_player_pos(w.ground(38.,2.))
   g.elapsed=g.Clock.SUNSET+3.
   g.warmth=.00001
   g.climate(.05)
  var info=g.records.info(g.save_path)
  assert(g.mode=="fallen" and g.recoveries==initial and g.fallen==reason)
  assert(info.valid and info.fallen==reason and not g.records.can_play(info))
  g.fallen=""
  assert(not g.load_game())
 print("PASS settlement, linked coverage, field limits, upgrades, refunds, difficulty and both Hardcore deaths")

# Every building style must make a house, including styles added later.
static func verify_styles(g,p):
 var b=g.builder
 var walls=[]
 var roofs=[]
 var others=[]
 for d in b.PIECES:
  if d.cat!="structure": continue
  var part=["half","gable","slope","eave"].any(func(word):return word in d.id)
  if d.id=="floor": roofs.append(d.id)
  elif part or d.subcategory not in ["Walls","Doors","Windows","Roofs"]: others.append(d.id)
  elif d.subcategory=="Roofs": roofs.append(d.id)
  else: walls.append(d.id)
 for id in ["wall","plank_wall","doorway","window","outpost_wall","outpost_doorway","outpost_window"]: assert(id in walls)
 for id in ["roof","roof_ridge","roof_outer","roof_inner","outpost_roof","outpost_roof_ridge","outpost_roof_outer","outpost_roof_inner"]: assert(id in roofs)
 var start=b.pieces.size()
 var room=func(wall,roof):
  var placed=[]
  for r in 4:
   var way=Vector3.BACK.rotated(Vector3.UP,r*PI*.5)
   placed.append(b.place_piece(wall,p+way,r*PI*.5))
  placed.append(b.place_piece(roof,p+Vector3.UP*2.5,0.))
  var housed=Core.covered(b,p)
  for rec in placed: b.remove_piece(rec)
  return housed
 for id in walls: assert(room.call(id,"roof"),id+" is not counted as a wall")
 for id in roofs: assert(room.call("wall",id),id+" is not counted as a roof")
 for id in others:
  assert(not room.call(id,"roof"),id+" should not count as a wall")
  assert(not room.call("wall",id),id+" should not count as a roof")
 assert(b.pieces.size()==start)
 print("PASS houses in every building style: ",walls.size()," walls, ",roofs.size()," roofs")

static func verify_planks(g,p):
 var b=g.builder
 var cost=[2,0,0,0,0,0]
 var start=g.bag[0]
 for pair in [["plank_wall","wall",2.5],["plank_half_wall","half_wall",1.25]]:
  var d=b.piece_def(pair[0])
  assert(d.id==pair[0] and d.cost==cost and b.piece_def(pair[1]).cost[0]==1)
  assert(d.subcategory=="Walls" and b.cat_indices(0).has(b.PIECES.find(d)))
  assert(d.snaps==["wall_edge"] and b.local_sockets(d.id)==b.local_sockets(pair[1]))
  assert(b._same_slot_group(d.id,"gable") and b._same_slot_group(d.id,"wall"))
  g.bag[0]=1
  assert(not g.inventory.spend(d.cost) and g.bag[0]==1)
  g.bag[0]=2
  assert(g.inventory.spend(d.cost) and g.bag[0]==0)
  var log_wall=b.place_piece(pair[1],p+Vector3.LEFT*b.GRID,0.)
  var wall=b.place_piece(d.id,p,PI)
  assert(not log_wall.node.get_node("EndR").visible)
  assert(wall.body.get_child(0).shape.size==Vector3(2.,pair[2],.18))
  assert(wall.node.get_node("Boards").get_child_count()==7)
  assert(b.remove_piece(wall)==cost and log_wall.node.get_node("EndR").visible)
  b.remove_piece(log_wall)
 g.bag[0]=start
 g.inventory.sync()
 var upper=b.place_piece("plank_half_wall",p+Vector3.UP*2.5,PI)
 var lower=b.place_piece("plank_wall",p,0.)
 var cap=b.place_piece("slope_wall",p+Vector3.UP*3.75,0.)
 assert(is_equal_approx(lower.node.get_node("Boards").position.x,-.06))
 assert(is_equal_approx(upper.node.get_node("Boards").position.x,.06))
 b.remove_piece(cap)
 assert(is_zero_approx(lower.node.get_node("Boards").position.x))
 b.remove_piece(upper)
 b.remove_piece(lower)
 print("PASS plank wall catalog, costs, refunds, colliders, sockets, mixed joints and stacked gable alignment")
