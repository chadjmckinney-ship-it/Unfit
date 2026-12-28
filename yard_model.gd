extends RefCounted
# How the Heartbed, the Breathing Post and the Feeding Trough look, and what you bump into. yard.gd decides what they do.
const LF=preload("res://living_filter.gd")
const SurfaceCollision=preload("res://surface_collision.gd")
const BED="heartbed"
const POST="breathing_post"
const TROUGH="feeding_trough"
const ROOM={BED:Vector3(1.16,.62,1.16),POST:Vector3(1.,2.86,1.),TROUGH:Vector3(1.62,.68,.82)}
const NOUN={BED:"planter",POST:"post",TROUGH:"trough"}
# Wild plants stand taller than what fits in a bowl
const FITS={"capfruit":.44,"emberroot":.36,"glowcap":.31,"spore_powder":.34,"mycelium_fiber":.25}
const SPOTS=5
const FEEDS=["haunch","emberroot","resin"]
static var solids={}

static func has(id): return ROOM.has(id)
static func solid(id):
 if not solids.has(id): solids[id]=SurfaceCollision.from_faces(load("res://models/"+id+".res").get_meta("solid"))
 return solids[id]
# What a piece remembers: what is growing and the day it is ripe, or how much of each feed is in it
static func fresh(id):
 match id:
  BED: return {"crop":"","due":0}
  TROUGH: return {"feed":{"haunch":0,"emberroot":0,"resin":0}}
 return {}

func build(b,parent,id,preview):
 var m=LF.show(id)
 m.name="Shape"
 parent.add_child(m)
 if preview: return
 match id:
  BED:
   b.world.lamp(parent,Vector3(0,.66,0),"ff9a3c",.55,2.2).name="Ember"
  POST:
   b.world.lamp(parent,Vector3(0,1.74,.30),"ff9a3c",1.2,4.5).name="Ember"
   b.world.lamp(parent,Vector3(0,2.42,0),"7ff0dc",.7,5.).name="Gills"

# What is in the bed. grown runs from 0, just planted, to 1, ripe
func plant(b,rec,grown):
 var old=rec.node.get_node_or_null("Crop")
 if old:
  rec.node.remove_child(old)
  old.queue_free()
 if rec.crop=="": return
 var all=b.world.group(rec.node,Vector3.ZERO)
 all.name="Crop"
 for i in SPOTS:
  var a=TAU*i/SPOTS+.4
  var one=b.world.group(all,Vector3(sin(a)*.31,.432,cos(a)*.31))
  one.rotation.y=i*2.4
  one.scale=Vector3.ONE*FITS[rec.crop]*lerpf(.42,1.,grown)*[1.,.9,1.06,.94,1.02][i]
  sprout(b,one,rec.crop,grown)
func sprout(b,one,id,grown):
 var w=b.world
 match id:
  "capfruit":
   w.taper(one,Vector3(0,.2,0),.03,.055,.46,"5c4a2c",.0,5)
   for i in 4: w.orb(one,Vector3(.20,.34+.05*(i%2),0).rotated(Vector3.UP,i*TAU/4.),Vector3(.36,.06,.22),"5f7a3a",.05)
   if grown>=1.:
    for i in 3: w.orb(one,Vector3(.17,.52,0).rotated(Vector3.UP,i*TAU/3.+.5),Vector3(.32,.38,.32),"e8902c",.3)
  "emberroot":
   for i in 5:
    var root=w.group(one,Vector3.ZERO)
    root.rotation=Vector3(0,i*TAU/5.,-.42)
    w.taper(root,Vector3(0,.32,0),.02,.09,.70,"8c3327",.25,5)
    if grown>=1.: w.orb(root,Vector3(0,.68,0),Vector3(.13,.20,.13),"ff7a45",1.9)
  _:
   var m=MeshInstance3D.new()
   m.mesh=w.wilds.cap.meshes.get(id) # None are made without a screen
   one.add_child(m)

# A little heap of each kind of feed, in the half of the trough it is kept in
func fill(rec):
 var old=rec.node.get_node_or_null("Feed")
 if old:
  rec.node.remove_child(old)
  old.queue_free()
 var all=Node3D.new()
 all.name="Feed"
 rec.node.add_child(all)
 for k in FEEDS.size():
  for i in mini(3,ceili(rec.feed[FEEDS[k]]*.6)):
   var m=LF.show("feed_"+FEEDS[k])
   all.add_child(m)
   m.position=Vector3((k-1)*.44+[-.08,.09,0.][i],.36+.05*i,[.05,-.05,.01][i])
   m.scale=Vector3.ONE*1.15
   m.rotation.y=[.5,2.7,1.5][i]+k
