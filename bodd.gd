extends Node3D
# One actor owned by the streamed Capwood shelter. Local +Z faces out of the hatch.
const MODEL=preload("res://models/bodd.scn")
const IDLE="Idle_11"
const LOOK="Look_Around_Dumbfounded"
const OFFSET=Vector2(1.53,2.76)
const RADIUS=.276
const BLEND=.32
const HEIGHT=1.25
var actor=MODEL.instantiate()
var player=actor.get_node("AnimationPlayer")
var chance=RandomNumberGenerator.new()
var remaining=0.

func _init():
 name="Bodd"
 add_child(actor)
 actor.scale=Vector3.ONE*(HEIGHT/1.89)
 actor.rotation.y=-.34
 # Keep his physical footprint separate from the shelter mesh and talk radius.
 var body=StaticBody3D.new()
 add_child(body)
 var capsule=CapsuleShape3D.new()
 capsule.radius=RADIUS
 capsule.height=HEIGHT
 var solid=CollisionShape3D.new()
 solid.shape=capsule
 solid.position.y=HEIGHT*.5
 body.add_child(solid)
 chance.randomize()
 player.play(IDLE)
 player.advance(0.)
 remaining=chance.randf_range(6.,15.)

func tick(dt):
 if dt<=0.: return
 remaining-=dt
 if remaining<=0.:
  if player.current_animation==IDLE:
   player.play(LOOK,BLEND)
   # Begin the return blend while the outgoing clip is still playing.
   remaining=player.get_animation(LOOK).length-BLEND
  else:
   player.play(IDLE,BLEND)
   remaining=chance.randf_range(18.,42.)
 player.advance(dt)
