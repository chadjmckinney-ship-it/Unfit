extends RefCounted
# The Living Filter: which rooms it will breathe for, what a minute in one is worth, and what it does for Bodd.
# Run from landing.gd verify(). Rooms stand on an isolated deck in the air, clear of the ground.
const STEP=.1
var g
var b
var air
var p

func near(a,c,e=.01): return absf(a-c)<=e
func wall(at,rot): return b.place_piece("wall",p+at,rot)
# A room of two metre pieces, w by d of them, with one corner at p. Returns every wall and roof piece
func shell(w,d,roofed=true,skip=[]):
 var out=[]
 for i in w:
  for z in [0,d]:
   if not [i,z,0] in skip: out.append(wall(Vector3(i*2+1,0,z*2),0.))
  if roofed:
   for k in d:
    if not [i,k] in skip: out.append(b.place_piece("roof",p+Vector3(i*2+1,2.5,k*2+1),0.))
 for k in d:
  for x in [0,w]:
   if not [x,k,1] in skip: out.append(b.place_piece("doorway" if x==0 and k==0 else "wall",p+Vector3(x*2,0,k*2+1),PI*.5))
 return out
func wipe():
 while not b.pieces.is_empty(): b.remove_piece(b.pieces[-1])
func at(x,z,y=0.):
 g.set_player_pos(p+Vector3(x,y+.05,z))
 return air.at(g.pos)
func run_(secs):
 for i in roundi(secs/STEP): air.tick(STEP)

func run(game):
 g=game
 var original=g.records.read_slot(g.save_path)
 g.select_world("ASH",g.BASIN.Layout.VERSION,true)
 g.begin()
 g.rescue.restore({"stage":2,"home":[-7.,0.,-3.]})
 b=g.builder
 air=g.air
 p=Vector3(16.,74.,7.)
 locks()
 await rooms()
 lungs()
 bodd()
 collision()
 wipe()
 assert(g.records.write_slot(g.save_path,original) and g.load_game())

func locks():
 var d=b.PIECES[b.PIECES.find_custom(func(q): return q.id=="living_filter")]
 var core=b.PIECES[b.PIECES.find_custom(func(q): return q.id=="core")]
 assert(d.parts=={"heart_amber":2,"mycelium_fiber":6} and d.cost==[0,0,0,2,0,0])
 assert(not g.mother.won and b.locked(d).contains("Old Mother Cap"))
 g.mother.won=true
 assert(b.locked(d)=="" and b.locked(core)=="")
 g.mother.won=false
 g.world.rescued=false
 assert(b.locked(core)=="Rescue Issa")
 g.world.rescued=true
 var plain=b.PIECES[b.PIECES.find_custom(func(q): return q.id=="wall")]
 assert(b.locked(plain)=="")
 # Heart amber packs, stacks and can be put away
 assert(g.inventory.accepts("chest","heart_amber") and not g.inventory.accepts("cupboard","heart_amber"))
 assert(g.inventory.defs.heart_amber.limit==20)
 print("PASS Living Filter unlocks with Old Mother Cap")

func rooms():
 var made=shell(3,2)
 var rec=b.place_piece("living_filter",p+Vector3(1.4,0,1.3),.4)
 assert(at(3.,2.) and at(5.6,3.7) and at(.4,.4))
 # Outside, past the walls, on the roof and under the floor
 for q in [[-.4,1.],[6.4,2.],[3.,-.4],[3.,4.4],[12.,2.]]: assert(not at(q[0],q[1]),str(q))
 assert(not at(3.,2.,2.9) and not at(3.,2.,-2.))
 g.aim=(rec.pos-g.pos).normalized()
 at(1.4,2.6)
 g.aim=air.way(rec.pos-g.pos)
 assert(air.prompt().contains("clean"))
 # A missing wall, and it is only a mushroom
 b.remove_piece(made[0])
 assert(not at(3.,2.) and air.room(air.filters()[0]).why.contains("walls"))
 made[0]=wall(Vector3(1,0,0),0.)
 assert(at(3.,2.))
 # The same for a hole in the roof
 var top=made.filter(func(r): return r.id=="roof")[0]
 b.remove_piece(top)
 assert(not at(3.,2.) and air.room(air.filters()[0]).why.contains("roof"))
 wipe()
 # Every way round, and with the filter anywhere on the floor
 for q in [[.5,.5],[1.,2.],[3.,3.],[5.5,3.5],[2.25,1.75],[4.,2.]]:
  shell(3,2)
  b.place_piece("living_filter",p+Vector3(q[0],0,q[1]),0.)
  # As built, and as it comes back from a save, where angles are rounded
  for again in 2:
   if again: b.deserialize(JSON.parse_string(JSON.stringify(b.serialize())))
   for s in [[.4,.4],[5.6,.4],[.4,3.6],[5.6,3.6],[3.,2.]]: assert(at(s[0],s[1]),str(q)+str(s))
   for s in [[-.3,2.],[6.3,2.],[3.,-.3],[3.,4.3]]: assert(not at(s[0],s[1]),str(q)+str(s))
  wipe()
 # Walls a hair off true, turned the other way each time, and a filter on every half metre
 shell(3,2)
 for rec_ in b.pieces: rec_.rot_y+=(.0006 if int(rec_.pos.x+rec_.pos.z)%2 else -.0006)
 var f=b.place_piece("living_filter",p+Vector3(1,0,1),0.)
 for x in range(1,12):
  for z in range(1,8):
   f.pos=p+Vector3(x*.5,0,z*.5)
   assert(air.survey(f).sealed,str(f.pos-p))
 wipe()
 # A room bent round a corner is one room
 for i in 3:
  wall(Vector3(i*2+1,0,0),0.)
  wall(Vector3(0,0,i*2+1),PI*.5)
 wall(Vector3(6,0,1),PI*.5)
 wall(Vector3(3,0,2),0.)
 wall(Vector3(5,0,2),0.)
 wall(Vector3(2,0,3),PI*.5)
 wall(Vector3(2,0,5),PI*.5)
 wall(Vector3(1,0,6),0.)
 for q in [[1,1],[3,1],[5,1],[1,3],[1,5]]: b.place_piece("roof",p+Vector3(q[0],2.5,q[1]),0.)
 b.place_piece("living_filter",p+Vector3(1,0,1),0.)
 assert(at(5.4,1.) and at(1.,5.4) and not at(4.,4.) and not at(2.4,2.6))
 wipe()
 # A wall across the middle makes two rooms, and it only cleans its own
 shell(4,2)
 wall(Vector3(4,0,1),PI*.5)
 wall(Vector3(4,0,3),PI*.5)
 b.place_piece("living_filter",p+Vector3(1.5,0,2.),0.)
 assert(at(3.6,2.) and not at(4.4,2.) and not at(7.,2.))
 var saved=JSON.parse_string(JSON.stringify(b.serialize()))
 b.deserialize(saved)
 assert(at(3.6,2.) and not at(4.4,2.))
 wipe()
 # A field with one in it is not a room, and working that out is quick
 for i in 40: wall(Vector3(i%8*2-7,0,floori(i/8.)*2-5),0.)
 var one=b.place_piece("living_filter",p+Vector3(0,0,0),0.)
 var t=Time.get_ticks_usec()
 var got=air.survey(one)
 print("  survey of an open field ",Time.get_ticks_usec()-t," us, ",got.cells.size()," squares")
 assert(not got.sealed)
 wipe()
 await g.get_tree().process_frame
 print("PASS Living Filter finds closed, roofed rooms of any shape")

func lungs():
 var cap=g.world.wilds.cap
 shell(3,2)
 b.place_piece("living_filter",p+Vector3(1.4,0,1.3),0.)
 air.reset()
 at(3.,2.)
 run_(30.)
 assert(air.clean and air.fresh==0. and air.hud_line().contains("30 s") and air.stamina()==0.)
 # Leave early and it starts over
 at(12.,2.)
 run_(1.)
 assert(not air.clean and air.inside==0. and air.fresh==0.)
 at(3.,2.)
 var breath=g.food.stamina_recovery()
 g.message_time=0.
 run_(61.)
 assert(air.fresh==air.LASTS and near(g.food.stamina_recovery()-breath,.15,.0001) and air.told.has("fresh"))
 # It doesn't run down while you stay in
 run_(30.)
 assert(air.fresh==air.LASTS)
 at(12.,2.)
 run_(300.)
 assert(near(air.fresh,600.,.5) and air.hud_line().contains("+15%"))
 var kept=JSON.parse_string(JSON.stringify(air.serialize()))
 air.reset()
 air.deserialize(kept)
 assert(near(air.fresh,600.,.5) and air.told.has("fresh"))
 run_(601.)
 assert(air.fresh==0. and air.stamina()==0. and g.food.stamina_recovery()==breath)
 for bad in [null,5,{"fresh":"x","told":3},{"fresh":-9.},{"fresh":1e9}]:
  air.deserialize(bad)
  assert(air.fresh>=0. and air.fresh<=air.LASTS)
 air.reset()
 # A night in there counts as a minute
 at(3.,2.)
 air.slept()
 assert(air.fresh==air.LASTS)
 # Spores out of your lungs in half a minute, and none in, however thick it is outside
 cap.exposure=1.
 air.tick(STEP)
 for i in 300: cap.tick(g,STEP)
 assert(cap.exposure==0.)
 air.reset()
 wipe()
 print("PASS Clean Air takes a minute, lasts fifteen, and clears spores")

func bodd():
 var r=g.rescue.cook
 shell(3,2)
 var was=[r.stage,r.bed]
 r.bed={"pos":p+Vector3(4.6,0,2.),"rot_y":0.}
 assert(r.pace()==1.)
 b.place_piece("living_filter",p+Vector3(1.4,0,1.3),0.)
 assert(r.pace()==1.25)
 if is_instance_valid(r.actor):
  var spot=r.actor.position
  r.stage=r.HOME
  r.actor.position=p+Vector3(3.,0,2.)
  r.breathe()
  assert(r.actor.mask.visible==false)
  r.actor.position=p+Vector3(12.,0,2.)
  r.breathe()
  assert(r.actor.mask.visible)
  r.actor.position=spot
 r.stage=was[0]
 r.bed=was[1]
 wipe()
 print("PASS Bodd breathes easy and cooks a quarter faster beside a Living Filter")

func collision():
 # You bump into what you can see: the roots and the bowl, and there is air between the caps
 var rec=b.place_piece("living_filter",p,0.)
 var shapes=rec.node.find_children("*","CollisionShape3D",true,false)
 assert(shapes.size()>=1)
 var box=AABB()
 for s in shapes:
  for q in s.shape.get_faces() if s.shape is ConcavePolygonShape3D else s.shape.points: box=box.expand(q)
 var seen=load("res://models/living_filter.res").get_aabb()
 assert(box.position.distance_to(seen.position)<.05 and box.end.distance_to(seen.end)<.05)
 var lump=preload("res://living_filter.gd").lump()
 assert(lump.mesh.get_aabb().size.y>.08)
 lump.free()
 print("PASS Living Filter is as solid as it looks")
