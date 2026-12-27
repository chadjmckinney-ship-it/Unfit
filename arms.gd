extends Node
# What you see of yourself: suit arms, gloved hands and the tool they hold. c is combat.gd.
# combat.gd decides where a tool is; this puts hands on it and arms behind the hands.
# Meshes come from art/arms.py through art/bake_arms.gd.

const PARTS=preload("res://models/arms.res")
const SHADER=preload("res://gear.gdshader")
const Surfaces=preload("res://landing_surfaces.gd")
# Material settings, by the numbers art/arms.py uses: texture, repeats across and along, relief, average brightness
const LOOKS=[[Surfaces.BARK,Vector2(7.,1.9),.55,.115],[Surfaces.BASALT,Vector2(3.4,3.4),.5,.135],[Surfaces.PAINT,Vector2(2.7,2.7),.35,.6],[Surfaces.BASALT,Vector2(11.,11.),.6,.135],null,null]
# Shoulders, in camera space
const RIGHT=Vector3(.36,-.60,.10)
const LEFT=Vector3(-.32,-.60,.06)
# Where the left hand waits, out of sight, until the spear needs it
# The spear for a thrust, and the back of the grader, are held like a sword: palm in, back of the hand up and outside. Degrees round the shaft.
const THRUST=70.
# The spear stood on end, and laid across the body to block. Its top side faces the player in both.
const UPRIGHT=Quaternion(.70710678,0.,0.,.70710678)
static var ACROSS=Basis(Vector3.UP,Vector3(-sin(.32),0.,cos(.32)),Vector3(cos(.32),0.,sin(.32))).get_rotation_quaternion()
const REST=Vector3(-.20,-.66,-.58)
# Work gloves are bulky
const SIZE=1.12
const WRIST_LIMIT=deg_to_rad(17.)
const TORCH=Vector3(.225,-.175,-.44)
const FORK=[Vector3(-.062055,.174,.002),Vector3(.06501,.18,.002)]
# Where each grip's wrist is and which way it leaves the hand, for a right hand (printed by art/arms.py)
const WRISTS={"":[Vector3(.076,.036,.098),Vector3(.1982,.3965,.8964)],"_x":[Vector3(.070,.100,.004),Vector3(.1521,.9843,.0895)]}
const POUCH=Vector3(.100,.085,.19)
# Where the sling is held, in camera space
const SIGHT=Vector3(-.0085,-.200,-.60)
static var looks=[]
var c
var forged
var hands={}
var arms={}
var upper
var fork
var pouch
var pebble
var strands=[]
var bent={}
var better
var shell
var guard=0.
# The two halves of raising the spear to block
var lift=0.
var tip=0.
var raise=1.
var was=-1
var gait=0.
var stir=0.
var before=null
var clock=0.
var struck=Vector3(0,0,-3.)

static func look(kind):
 if looks.is_empty():
  for i in LOOKS.size():
   var m=ShaderMaterial.new()
   m.shader=SHADER
   m.set_shader_parameter("kind",i)
   if LOOKS[i]:
    Surfaces.bind_material(m,LOOKS[i][0])
    m.set_shader_parameter("grain",LOOKS[i][1])
    m.set_shader_parameter("relief",LOOKS[i][2])
    m.set_shader_parameter("mean",LOOKS[i][3])
   looks.append(m)
 return looks[kind]

func part(parent,name):
 var o=MeshInstance3D.new()
 o.mesh=PARTS.get_meta("parts")[name]
 for i in o.mesh.get_surface_count(): o.set_surface_override_material(i,look(int(o.mesh.surface_get_name(i))))
 parent.add_child(o)
 return o

func setup(combat):
 c=combat
 for s in ["l","r"]:
  for way in WRISTS: hands[s+way]=part(c.view,"hand_"+s+way)
  arms[s]=part(c.view,"arm")
 upper=part(c.view,"arm")
 upper.hide()
 part(arms.l,"pad")
 shell=MeshInstance3D.new()
 shell.mesh=preload("res://models/shell_guard.res")
 # Fit both straps around the wider sleeve without lengthening the plates.
 shell.scale=Vector3(1.17,1.17,1.)
 shell.material_override=preload("res://beast.gd").coat("shell_guard",false)
 arms.l.add_child(shell)
 part(c.models[0],"cutter")
 better=part(c.models[0],"cutter_mk2")
 part(c.models[1],"spear")
 fork=part(c.models[2],"sling")
 pouch=part(c.models[2],"pouch")
 pebble=part(pouch,"pebble")
 for i in 2: strands.append(part(c.models[2],"strand"))
 part(c.models[3],"grader")
 forged=c.Forge.new()
 forged.setup(c)

# A fist closed round a bar: where, which way the thumb points, and which way the forearm lies off the bar
func grip(at,thumb,wrist):
 var z=-thumb.normalized()
 var y=(wrist-z*wrist.dot(z)).normalized()
 return Transform3D(Basis(y.cross(z),y,z)*SIZE,at)

# way is "" for a hand lying along the bar, "_x" for one square across it
# straight locks the wrist: the forearm carries on in line with the hand. elbow moves the arm behind the hand.
func hold(side,on,at=Transform3D(),way="",straight=false,elbow=Vector3.ZERO):
 for w in WRISTS: hands[side+w].visible=on and w==way
 arms[side].visible=on
 if not on: return
 var hand=hands[side+way]
 hand.transform=at
 var s=1. if side=="r" else -1.
 var flip=Vector3(s,1.,1.)
 var joint=WRISTS[way][0]*flip
 var wrist=at*joint
 # The camera-space shoulder sets the preferred direction of the sleeve.
 var to_view=c.view.transform.affine_inverse()
 var reach=clampf(-(c.view.transform*wrist).z-.5,0.,1.)
 var shoulder=to_view*((RIGHT if side=="r" else LEFT)+Vector3(0.,.05,-.3)*reach+elbow)
 var z=(shoulder-wrist).normalized()
 # The elbow can move. Keep the cuff close to the axis of the gripping
 # hand rather than forcing the entire shoulder offset into the wrist.
 var axis=(at.basis*(WRISTS[way][1]*flip)).normalized()
 if straight: z=axis
 else:
  var angle=axis.angle_to(z)
  if angle>WRIST_LIMIT: z=axis.slerp(z,WRIST_LIMIT/angle).normalized()
 var up=to_view.basis*(Vector3.UP if side=="r" else Vector3(.45,1.,.25))
 var x=up.cross(z).normalized()
 arms[side].transform=Transform3D(Basis(x,z.cross(x),z),wrist)
 if side=="l":
  # Strapped on so the plates face away from you, however the arm lies
  shell.visible=c.guard_active()
  var out=arms.l.transform.basis.inverse()*(to_view.basis*Vector3(-.25,.45,-1.))
  shell.rotation.z=atan2(-out.x,out.y)
 hand.set_instance_shader_parameter("wrist",joint)
 hand.set_instance_shader_parameter("leaves",WRISTS[way][1]*flip)
 hand.set_instance_shader_parameter("toward",at.basis.inverse()*z)
 bent[side]=rad_to_deg(axis.angle_to(z))

func shift(node,p,turn=Vector3.ZERO):
 node.position=p
 node.rotation=turn

# Where the beam leaves the cutter, in camera space, when it is cutting this
func nozzle(at):
 struck=at
 return TORCH+(at-TORCH).normalized()*.27

# Swings the block up and back down, from 0 at rest to 1 across the body
func brace(dt):
 guard=move_toward(guard,1. if c.blocking else 0.,dt*(4.8 if c.blocking else 4.))
 lift=smoothstep(0.,.58,guard)
 tip=smoothstep(.42,1.,guard)
 return smoothstep(0.,1.,guard)

# As the spear tips over, the right hand goes from the thrust to lying square across the shaft with the palm away. The two fists are separate
# models, so each leans toward the other until their wrists line up, and they trade places there.
func roll(up,across):
 var way="" if up<.5 else "_x"
 var turn=lerpf(deg_to_rad(THRUST),fposmod(atan2(across.y,across.x),TAU),up)
 var fist=grip(Vector3.ZERO,Vector3.FORWARD,Vector3.RIGHT.rotated(Vector3.BACK,turn))
 var lean=Quaternion(WRISTS[""][1].normalized(),WRISTS["_x"][1].normalized())
 fist.basis*=Basis(Quaternion.IDENTITY.slerp(lean,up) if up<.5 else Quaternion.IDENTITY.slerp(lean.inverse(),1.-up))
 return [fist,way]

func follow(dt):
 var g=c.g
 clock+=dt
 var i=0 if g.creatures.working else c.held
 var shown=c.models[i].visible
 if i!=was or not shown: raise=1.
 was=i
 raise=move_toward(raise,0.,dt*4.5)
 # Walking sways the hands, standing still they breathe
 var moved=0. if before==null else Vector2(g.pos.x-before.x,g.pos.z-before.z).length()
 before=g.pos
 if moved>1.: moved=0.
 stir=lerpf(stir,clampf(moved/maxf(dt,.001)/6.,0.,1.),minf(1.,dt*8.))
 gait+=moved*2.1
 c.view.position+=Vector3(cos(gait)*.012*stir,-absf(sin(gait))*.016*stir+sin(clock*1.6)*.0022-raise*raise*.34,0.)
 c.view.rotation+=Vector3(-raise*raise*.5,0.,cos(gait)*.012*stir)
 var m=c.models[i]
 var to=c.view.transform.affine_inverse()
 match i:
  0:
   # The torch points down its own beam
   better.visible=g.has_gear("cutter_mk2")
   var from=TORCH
   var aim=Vector3(.02,-.03,-3.2)
   if g.beam.visible:
    aim=struck
    from+=Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*.0012
   from+=c.view.position-Vector3(.33,-.3,-.52)
   var way=(aim-from).normalized()
   m.transform=to*Transform3D(Basis.looking_at(way,Vector3(.12,1.,0.)),from)
   hold("r",shown,m.transform*grip(Vector3(0,-.116,-.019),Vector3(0,.107,-.032),Vector3(.25,0.,1.)),"_x")
   # With a shell on the arm, that is what goes up in front of you
   var up=smoothstep(0.,1.,guard) if c.guard_active() else 0.
   var fist=grip(to*REST.lerp(Vector3(-.045,-.17,-.52),up),to.basis*Vector3(-.13,1.,.1),to.basis*Vector3(-1.,-.3,.45))
   hold("l",shown and up>0.,fist,"_x",false,to.basis*Vector3(-.02,.36,-.22)*up)
  1,c.ALLOY_SPEAR:
   shift(m,Vector3.ZERO)
   var across=to.basis*Vector3(.10,-1.,.25)
   var fist=roll(tip,across)
   hold("r",shown,fist[0],fist[1])
   # The off hand comes up from below the screen, already turned to catch the shaft as it tips over
   var catch=Basis(ACROSS)
   var off=grip(Vector3(0,0,-.50),Vector3.BACK,catch.inverse()*Vector3(-.10,-1.,.25))
   off.basis=to.basis*catch*off.basis
   off.origin=(to*REST).lerp(off.origin,tip)
   hold("l",shown and tip>.0,off,"_x")
  2:
   # Fork in the left hand, stone and pouch in the right. After a shot the right hand goes for another stone.
   var wait=c.cooldown/.9
   var draw=1.-smoothstep(.0,.32,wait)
   var fetch=smoothstep(.95,.62,wait)*smoothstep(.34,.55,wait)
   var snap=smoothstep(.80,1.,wait)
   # The prongs are the sight: level, with the crosshair midway between their tips, because that is where the stone goes
   m.transform=to*Transform3D(Basis.from_euler(Vector3(.16,-.06,-.043)),SIGHT+c.view.position-Vector3(.25,-.2,-.52+sin(c.swing*PI)*.18))
   hold("l",shown,m.transform*grip(Vector3(0,-.035,0),Vector3.UP,Vector3(-.12,0.,1.)),"_x",true)
   var slack=Vector3(.004,.105,.06)
   var back=slack.lerp(POUCH,draw)
   back=back.lerp(Vector3(.0,.19,-.09),snap)
   pouch.position=back
   pouch.basis=Basis.looking_at(((FORK[0]+FORK[1])*.5-back).normalized() if snap<.5 else Vector3(0,.2,-1),Vector3.UP)
   pebble.visible=wait<.34
   for k in 2:
    var tie=pouch.transform*Vector3((k*2-1)*.027,0,0)
    var d=FORK[k]-tie
    strands[k].transform=Transform3D(Basis.looking_at(d.normalized(),Vector3.UP).scaled_local(Vector3(1,1,d.length())),tie)
   # Thumb and forefinger pinch the pouch, with the hand trailing straight back from the fork
   # It lets go and stays back, then drops for the stone and comes up to the pouch
   var from=back if wait<.45 else POUCH
   var pull=(from-(FORK[0]+FORK[1])*.5).normalized()
   var fist=grip(m.transform*(from+pull*.076),m.transform.basis*-pull,to.basis*Vector3(-.62,.08,.6))
   fist.origin+=to.basis*(Vector3(.12,-.42,.16)*fetch+Vector3(.02,-.01,.03)*snap)
   # The pulling wrist stays straight too: turn the hand about the pouch until it lines up with the forearm
   var hook=fist*Vector3(0,0,-.068)
   var line=(fist.basis*WRISTS[""][1]).normalized()
   var elbow=to.basis*Vector3(.42,-.42,.80).normalized()
   var turn=Basis(Quaternion(line,elbow))
   fist=Transform3D(turn*fist.basis,hook+turn*(fist.origin-hook))
   hold("r",shown,fist,"",true)
  3:
   # The right elbow lifts as the blade comes down
   m.transform=Transform3D(Basis(Vector3.RIGHT,.10),Vector3(0,.0,-.04))
   hold("r",shown,m.transform*grip(Vector3(0,0,.10),Vector3.FORWARD,Vector3.RIGHT.rotated(Vector3.BACK,deg_to_rad(THRUST))),"",false,Vector3(.10,.10+.42*sin(c.swing*PI),0.))
   hold("l",shown,m.transform*grip(Vector3(0,0,-.36),Vector3.FORWARD,Vector3(-1.,-.25,0.)))
  c.HATCHET,c.MAUL:
   hold("r",shown,grip(Vector3.ZERO,Vector3.UP,to.basis*Vector3(.35,-.65,.86)),"_x")
   if i==c.MAUL:
    var lift=sin(PI*clampf((1.-c.swing)/.54,0.,1.))
    var hand=Vector3(0,.45-.155*lift,0)
    hold("l",shown,grip(hand,Vector3.UP,to.basis*Vector3(-.80,-.44,1.)),"_x")
   else:
    var up=guard if c.guard_active() else 0.
    var fist=grip(to*REST.lerp(Vector3(-.10,-.16,-.47),up),to.basis*Vector3(.12,1.,.1),to.basis*Vector3(-1.,-.25,.12))
    hold("l",shown and up>0.,fist,"_x")
  c.BOW:
   var ready=c.arrows()>0 and c.cooldown<.19 and not c.blocking
   var nock=forged.bend(c.tension,ready)
   hold("l",shown,grip(Vector3.ZERO,Vector3.UP,Vector3(-.22,0.,1.)),"_x")
   var pull=grip(nock+Vector3(.034,-.011,.068),Vector3(-.52,.05,-1.),Vector3(-.66,-.36,.33))
   pull.origin+=to.basis*Vector3(.17,-.36,.06)*smoothstep(.0,.21,c.cooldown)
   hold("r",shown and ready,pull)
 upper.hide()
 if g.rescue.stage==g.rescue.CARRYING and not arms.l.visible:
  support_legs(g.rescue.issa,to)

# The same left glove is used for both grips. Let it leave the knees when
# the player raises a shield, blocks with a spear or needs a two-handed tool.
func support_legs(actor,to):
 var facing=Basis(Vector3.UP,c.g.yaw)
 var knees=(actor.joint_world("LeftLeg")+actor.joint_world("RightLeg"))*.5
 var anchor=Transform3D(facing,knees)
 var local=c.view.global_transform.affine_inverse()*anchor
 var at=local*grip(Vector3(.176,.107,-.118),Vector3(.08,.97,.27),Vector3(-1.,-.24,-.18))
 hold("l",true,at,"_x",true)
 shell.hide()
 # The usual first-person sleeve extends off-screen. Bend it at the elbow
 # here so looking down doesn't reveal an open end.
 var wrist=arms.l.position
 var elbow=local*Vector3(-.197,.009,-.125)
 var shoulder=to*(c.g.cam.global_basis.inverse()*facing*Vector3(-.355,-.19,.02))
 sleeve(arms.l,wrist,elbow,local.basis*Vector3.UP)
 sleeve(upper,elbow,shoulder,local.basis*Vector3.LEFT)
 upper.show()

func sleeve(part_node,start,end,up):
 var z=(end-start).normalized()
 var x=up.cross(z).normalized()
 part_node.transform=Transform3D(Basis(x,z.cross(x),z*start.distance_to(end)/.88),start)
