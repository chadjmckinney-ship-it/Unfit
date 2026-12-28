extends AudioStreamPlayer

# One continuous track from the first bolt through the last stand.
# Keep the playhead during the short window to cut the relay free.
const WARNINGS=["roar","break","charge_up","stomp_up","kick_up"]
const RELEASE=1.8
var level=0.

func _init():
 name="ChaseTheBeast"
 stream=preload("res://audio/chase_the_beast.res")
 volume_db=-80.

func reset():
 stop()
 level=0.
 volume_db=-80.

func tick(boss,dt,music):
 if stream_paused: return
 var hunting=boss.engaged() and not boss.relay
 var down=boss.state=="down"
 if not playing:
  if not hunting or down: return
  play()
 # Leave room for the wind-up, the last-stand bellow and the impact.
 var target=0.
 if hunting and not down:
  target=.62 if boss.state in WARNINGS else 1.
 var seconds=RELEASE if target==0. else (.15 if target<level else .33)
 level=move_toward(level,target,dt/seconds)
 if not hunting and level<=0.:
  reset()
  return
 volume_db=linear_to_db(music*level)
