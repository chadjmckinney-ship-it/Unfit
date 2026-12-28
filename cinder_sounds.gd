extends RefCounted

# Original nonmusical spot sounds. Synthesize one small shared mono bank per
# process, then vary location, timing and pitch independently in each world.
const RATE=22050
const LENGTH={"flex":2.65,"call":2.18,"fronds":2.45,"trill":2.58}
static var bank={}

static func sample_for(id):
 if bank.has(id): return bank[id]
 var rng=RandomNumberGenerator.new()
 rng.seed=id.hash()
 var duration=LENGTH[id]
 var count=int(RATE*duration)
 var data=PackedByteArray()
 data.resize(count*2)
 var low=0.
 var mid=0.
 var high=0.
 var phase=0.
 var second=0.
 var pulse=0.
 for i in count:
  var t=float(i)/RATE
  var u=t/duration
  var n=rng.randf_range(-1.,1.)
  low+=(n-low)*.034
  mid+=(n-mid)*.21
  high+=(n-high)*.64
  var x=0.
  match id:
   "flex":
    var strain=sin(PI*u)+.088*sin(14.*t)+.046*sin(t*24.)
    phase+=TAU/RATE*(51.+38.*strain+3.*sin(t*19.)+mid*12.)
    var rasp=pow(.5+.5*sin(phase*.39),3.)
    x=(.37*sin(phase)+.22*sin(phase*2.04)+.14*sin(phase*3.23)+.36*low)
    x=(x*(.56+.44*rasp)+rasp*(mid-low)*.56)*maxf(0.,strain)
   "call":
    # A far, breathy double call with a shorter descending answer.
    var q=t if t<1.2 else (t-1.2)*1.44
    var throat=sin(PI*clampf(q,0.,1.))
    var f=236.+123.*sin(PI*minf(q*1.43,1.))-68.*q+5.*sin(t*35.)
    phase+=TAU/RATE*(f*(1. if t<1.2 else .79)+mid*9.)
    x=(.54*sin(phase)+.15*sin(2.01*phase)+.14*mid)*throat*(1. if t<1.2 else .58)
   "fronds":
    var swell=sin(PI*u)*(.7+.22*sin(t*7.)+.14*sin(t*16.))
    x=(.5*(high-mid)+.44*(mid-low)+.49*mid)*swell*(.82+.18*sin(t*51.+2.*sin(t*20.)))
   "trill":
    # Overlapping wings at night, with gaps between rasping phrases.
    phase+=TAU/RATE*(1480.+185.*sin(t*4.)+42.*sin(t*74.)+mid*57.)
    second+=TAU/RATE*(2440.+122.*sin(t*5.4))
    pulse=pow(.5+.5*sin(t*124.+3.*sin(t*8.)),2.)
    x=(.35*sin(phase)+.16*sin(second)+.24*(high-mid))*pulse
    x*=.24+.76*smoothstep(-.4,.4,sin(t*6.+sin(t*2.)))
  x*=smoothstep(0.,.055,t)*smoothstep(0.,minf(.36,duration*.19),duration-t)
  data.encode_s16(i*2,roundi(clampf(x,-.975,.975)*32767.))
 var sound=AudioStreamWAV.new()
 sound.mix_rate=RATE
 sound.format=AudioStreamWAV.FORMAT_16_BITS
 sound.data=data
 bank[id]=sound
 return sound
