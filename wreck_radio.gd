extends AudioStreamPlayer3D

# Making a Home Here includes four seconds of quiet after the final chord.
# The save's playtime keeps the stereo going while the player is away,
# without decoding an inaudible track across the rest of the planet.
const NEAR=12.
const FAR=40.
const LEVEL=.86

func _init():
 name="WreckRadio"
 stream=preload("res://audio/making_a_home_here.res")
 attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
 panning_strength=.55
 volume_db=-80.

static func reception(distance):
 return 1.-smoothstep(NEAR,FAR,distance)

func tune(distance,played,music_volume):
 var gain=LEVEL*music_volume*reception(distance)
 if gain<=0.:
  if playing: stop()
  volume_db=-80.
  return
 if stream_paused: return
 volume_db=linear_to_db(gain)
 if not playing: play(fposmod(played,stream.get_length()))
