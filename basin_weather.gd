extends Node3D

# Each world has an independent deterministic forecast. Weather never rolls
# on the resource, encounter or world generation random streams.
const Clock=preload("res://planet_clock.gd")
const Audio=preload("res://basin_ambience.gd")
const Showers=preload("res://basin_air.gd")
const NAMES=["Clear","Partly cloudy","Overcast","Light rain","Heavy rain","Thunderstorm","Fog"]
# Cloud cover, rain, wind and mist.
const FRONTS=[Vector4(.08,0,.12,0),Vector4(.42,0,.32,0),Vector4(.86,0,.52,.08),
 Vector4(.83,.39,.38,.14),Vector4(.98,.85,.76,.3),Vector4(1,1,.98,.42),Vector4(.59,0,.09,1)]
const SLOT=180.
const BLEND=44.
var g
var w
var key=0
var released=-1.
var label=""
var cloud=0.
var wind=0.
var rain=0.
var fog=0.
var wet=0.
var flash=0.
var aurora=0.
var meteors=0.
var storm=0.
var twilight=0.
var zone=0.
var dry=false
var sheltered=false
var flurry=0.
var audio
var air
var caps=[]
var last_time=-1.
var last_bolt=-1
var thunder_at=-1.
var next_frame=0.
var previous_zone=-1.
var bloom=preload("res://cinder_weather.gd").new()
var veil=preload("res://mother_veil.gd").new()

func setup(game):
 g=game
 w=g.world
 key=w.layout.stream(573131)
 for h in w.harvestables:
  if h.kind=="tree":
   for cap in h.root.get_children():
    if cap is MeshInstance3D: continue
    caps.append([cap,cap.rotation.z,h.pos.x*.4+h.pos.z*.18])
 if DisplayServer.get_name()!="headless":
  audio=Audio.new()
  add_child(audio)
  audio.radio.position=g.WRECK_POS+Vector3.UP*1.8
  air=Showers.new()
  add_child(air)
  air.setup(g)
  w.env.sky.process_mode=Sky.PROCESS_MODE_REALTIME

func restore(value):
 veil.reset()
 bloom.reset()
 if audio:
  audio.basin.reset()
  audio.players.thunder.stop()
  audio.forest.reset()
  audio.score.reset()
  audio.chase.reset()
  audio.radio.stop()
  audio.harvesting.silence()
  audio.construction.silence()
  audio.workshop.silence()
 if air: air.revision=-1
 released=float(value) if (value is float or value is int) and is_finite(value) and value>=0. else (0. if w.rescued else -1.)
 last_time=-1.
 thunder_at=-1.
 last_bolt=-1

func roll(index:int,salt:int)->float:
 return float(hash(Vector3i(key,index,salt))&0x7fffffff)/2147483648.

func front(slot:int)->int:
 if slot<=0: return 0
 var q=roll(slot,41)
 # Concentrate the 5% mist share around dawn.
 var chance=.23 if posmod(slot,10)==0 else .03
 if q<chance: return 6
 q=(q-chance)*.95/(1.-chance)
 for i in 5:
  if q<[.35,.60,.75,.87,.93][i]: return i
 return 5

func sample(t:float):
 var p=Vector2(g.pos.x,g.pos.z)
 zone=smoothstep(0.,42.,w.Landscape.distance_left(p))
 var slot=floori(t/SLOT)
 var phase=fposmod(t,SLOT)
 var frac=smoothstep(0.,BLEND,phase)
 var prev=front(slot-1)
 var now=front(slot)
 var strength=zone*(smoothstep(released,released+BLEND,t) if released>=0. else 0.)
 var state=FRONTS[0].lerp(FRONTS[prev].lerp(FRONTS[now],frac),strength)
 var kind=prev if frac<.5 else now
 label=NAMES[kind if strength>.48 else 0] if zone>.1 else ""
 cloud=state.x
 rain=state.y
 wind=state.z
 storm=lerpf(float(prev==5),float(now==5),frac)*strength
 flurry=wind*(.79+.14*sin(t*.87)+.07*sin(t*2.23))
 var time=fposmod(t,Clock.DAY)
 var dawn=1.-smoothstep(0.,125.,minf(time,Clock.DAY-time))
 fog=maxf(state.w,dawn*.32*strength)
 # Wet ground outlasts the falling rain, including after save/reload.
 wet=maxf(rain,FRONTS[prev].y*(1.-smoothstep(20.,155.,phase))*strength)
 var night=floori(t/Clock.DAY)
 var sky=zone*(1.-g.day)*(1.-smoothstep(.3,.9,cloud))
 aurora=sky if roll(night,73)<.18 else 0.
 meteors=sky if roll(night,79)<.27 else 0.
 twilight=zone*(1.-smoothstep(0.,200.,absf(time-Clock.SUNSET)))
 dry=g.shelter.roof or g.shelter.warm_heater or g.pos.distance_to(g.WRECK_POS)<7.5
 sheltered=g.shelter.sheltered
 update_lightning(t)

func update_lightning(t):
 var cycle=floori(t/17.)
 var event_time=cycle*17.+roll(cycle,21)*10.+1.
 var age=t-event_time
 flash=0.
 if t<last_time or t-last_time>5. or storm<.48:
  thunder_at=-1.
 if storm>.48 and age>=0.:
  flash=storm*exp(-age*7.)*(.76+.24*cos(age*28.))
  if age<.25 and cycle!=last_bolt:
   last_bolt=cycle
   thunder_at=event_time+1.5+roll(cycle,22)*3.2
 if thunder_at>=0. and t>=thunder_at:
  if audio: audio.thunder(sheltered)
  thunder_at=-1.
 last_time=t

# Existing meals and insulating clothing reduce the full exposure penalty.
func exposure():
 var damp=0. if dry else rain
 var gust=zone*maxf(0.,flurry-.18) if not sheltered else 0.
 return 1.+.48*damp+.36*gust

func tick(dt):
 if w.rescued and released<0.: released=g.elapsed
 sample(g.elapsed)
 var cap=w.wilds.cap
 veil.tick(g,dt)
 cap.tick(g,dt,self)
 var flats=w.wilds.flats.weather
 flats.tick(self,dt)
 if DisplayServer.get_name()=="headless": return
 # A retreat can end the encounter outside the streamed forest.
 audio.score.tick(g.get("mother"),dt)
 audio.chase.tick(g.strider,dt,audio.score.volume)
 audio.radio.tune(g.pos.distance_to(g.WRECK_POS),g.played,audio.score.volume*(1.-audio.chase.level))
 w.flora.stream(w,Vector2(g.pos.x,g.pos.z))
 w.sync_landscape_origin()
 # His storm reaches past the Basin and the Capwood, so it keeps this running out on the Flats
 var squall=g.stormback.gloom
 if zone==0. and previous_zone==0. and cap.density==0. and squall<=0. and flats.strength<=0.: return
 var basin_update=zone>0. or previous_zone<0. or w.inside_basin
 if (zone>0.)!=w.inside_basin: w.apply_lighting(w.quality,zone>0.)
 previous_zone=zone+cap.density+squall+flats.strength
 var t=g.elapsed
 var sun=g.day
 var shade=maxf((cloud-.08)*zone,squall*.92)
 var gust=flurry*zone
 var noon=zone*smoothstep(.68,1.,sun)
 w.sun.light_energy=(w.sun.light_energy+noon*.94)*(1.-shade*.81)+flash*.95
 w.env.ambient_light_energy=w.env.ambient_light_energy*(1.-shade*.23)*(1.-.55*squall)+flash*.36
 w.sun.light_energy*=1.-.6*squall
 w.sun.light_color=Color("ffe2b8").lerp(Color("adcfff"),shade)
 w.env.fog_light_color=w.env.fog_light_color.lerp(Color("a1c7de"),noon*.79).lerp(Color("344969").lerp(Color("89b2c3"),sun),maxf(shade,fog))
 # Changing fog mode resets Godot's density. Set the mode before
 # rebuilding the base density, including on the first frame after a storm.
 var mode=Environment.FOG_MODE_DEPTH if bloom.depth_fog else Environment.FOG_MODE_EXPONENTIAL
 if w.env.fog_mode!=mode: w.env.fog_mode=mode
 w.env.fog_density=.0038-.0012*noon+.038*fog+.003*rain
 w.env.fog_height=2.6
 w.env.fog_height_density=.013*fog
 w.env.fog_light_energy+=flash*.4
 w.env.fog_sky_affect=.05+fog*.72
 var forest=cap.density
 var gardens=forest*cap.garden
 var woods=forest-gardens
 var cloud_dust=cap.concentration
 w.sky_mat.set_shader_parameter("basin",maxf(zone,forest))
 var shafts=woods>.05 and w.quality==3
 w.env.volumetric_fog_enabled=shafts
 if shafts:
  w.env.volumetric_fog_density=.0058*woods
  w.env.volumetric_fog_length=74.
  w.env.volumetric_fog_albedo=Color("ffe2aa")
  w.env.volumetric_fog_sky_affect=.18
  w.env.volumetric_fog_anisotropy=.61
  w.env.volumetric_fog_ambient_inject=.05
  w.sun.light_volumetric_fog_energy=2.4
 if zone==0.:
  w.env.ssao_enabled=forest>.32 and w.quality>=2
  w.env.ssil_enabled=forest>.32 and w.quality==3
  w.sun.directional_shadow_max_distance=72.+forest*[0.,4.,19.,43.][w.quality]
  w.sun.shadow_normal_bias=2.-.94*forest
  w.sun.light_energy+=sun*(woods*2.31+gardens*.89)
  w.sun.light_color=w.sun.light_color.lerp(Color("ffca8b"),woods).lerp(Color("ddedff"),gardens)
  w.env.fog_light_color=w.env.fog_light_color.lerp(Color("113443").lerp(Color("3f7488"),sun),woods)
  w.env.fog_light_color=w.env.fog_light_color.lerp(Color("343867").lerp(Color("7d99bd"),sun),gardens)
  w.env.fog_light_color=w.env.fog_light_color.lerp(Color("ffbc55"),cloud_dust*.44)
  w.env.fog_density+=.014*woods+.0048*gardens+.012*cloud_dust
  w.env.fog_sky_affect+=.035*forest
  w.env.ambient_light_energy*=1.-.26*woods
  cap.material.set_shader_parameter("daylight",sun)
 bloom.apply(self)
 veil.apply(w,sun,t)
 flats.apply(self)
 var sky=w.sky_mat
 sky.set_shader_parameter("weather",Vector4(shade,maxf(flash,g.stormback.glare),aurora,meteors))
 sky.set_shader_parameter("clock",fposmod(t,86400.))
 sky.set_shader_parameter("front_seed",roll(1,441)*100.)
 sky.set_shader_parameter("bolt_angle",roll(floori(t/17.),25)*TAU)
 air.update_field(self)
 audio.mix(self,dt)
 if not basin_update: return
 for mat in w.grass:
  mat.set_shader_parameter("light_level",sun*(1.-.48*shade)+flash*.4)
  mat.set_shader_parameter("gust",gust)
  mat.set_shader_parameter("afterglow",wet*(1.-sun*.76))
 w.terrain_mat.set_shader_parameter("wet",wet)
 for mat in [w.flora.rock_mat,w.forest.bark,w.forest.tissue]: mat.set_shader_parameter("wet",wet)
 if t>=next_frame or next_frame-t>.05 or zone==0.:
  next_frame=t+.033
  for crown in caps:
   crown[0].rotation.z=crown[1]+gust*(.07*sin(t*1.9+crown[2])+.055)
 w.salvage.weather(wet,rain,gust,sun)

func _process(_dt):
 if audio and not audio.players.is_empty():
  audio.quiet(g.mode!="play")
  audio.workshop.update(g)
