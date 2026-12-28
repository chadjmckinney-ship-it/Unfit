extends AudioStreamPlayer

# Gill-Strike Protocol. One opening per encounter, then the heartbeat
# rejoins the build at 63.5 s. The loop is baked into the Vorbis stream.
const DEFAULT_VOLUME=.48
const RELEASE=2.4
var volume=DEFAULT_VOLUME
var active=false
var fade=0.

# Several roots can erupt together beneath the score. Leave headroom
# for all four voices while keeping the slam and warnings distinct.
static func effect_gain(id):
 if id in ["burst","pop","crack"]: return .25
 return .55 if id=="slam" else .38

func _init():
 name="MotherScore"
 stream=preload("res://audio/gill_strike_protocol.res")
 volume_db=-80.

func reset():
 stop()
 active=false
 fade=0.
 volume_db=-80.

func tick(mother,dt):
 if stream_paused: return
 var fighting=is_instance_valid(mother) and mother.fighting()
 if not fighting and not active and fade<=0.: return
 if fighting and not active:
  fade=0.
  volume_db=-80.
  play()
 active=fighting
 fade=move_toward(fade,float(active),dt/(.38 if active else RELEASE))
 if not active and fade<=0.:
  reset()
  return
 volume_db=linear_to_db(volume*smoothstep(0.,1.,fade))
