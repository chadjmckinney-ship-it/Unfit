extends RefCounted
# Times are real seconds. Active playtime stays independent of sleeping and travel.
const DAY=1800.
const DECAY=3.*DAY
const SUNSET=1200.
const NIGHT=DAY-SUNSET

static func sunlight(t):
 var phase=fposmod(t,DAY)
 return 1.-smoothstep(SUNSET-90.,SUNSET+90.,phase)+smoothstep(DAY-60.,DAY,phase)

static func upgrade(data):
 # v2-v4 used 225 seconds of daylight and a 135-second night.
 if data.get("version",2)>=5: return
 if not data.has("played"):
  data.played=data.elapsed
  data.estimated_playtime=true
 var old=fposmod(data.elapsed,360.)
 var phase=old*SUNSET/225. if old<225. else SUNSET+(old-225.)*NIGHT/135.
 data.elapsed=floor(data.elapsed/360.)*DAY+phase
 data.version=5
