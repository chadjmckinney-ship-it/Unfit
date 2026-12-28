extends Node
# Camera-relative tool anchors. Titan's skin and digit poses live in titan_arm.gd.
const Titan=preload("res://titan_arm.gd")
const PARTS=preload("res://models/arms.res")
const SHADER=preload("res://gear.gdshader")
const Surfaces=preload("res://landing_surfaces.gd")
# Material settings, by the numbers art/arms.py uses: texture, repeats across and along, relief, average brightness
const LOOKS=[[Surfaces.BARK,Vector2(7.,1.9),.55,.115],[Surfaces.BASALT,Vector2(3.4,3.4),.5,.135],[Surfaces.PAINT,Vector2(2.7,2.7),.35,.6],[Surfaces.BASALT,Vector2(11.,11.),.6,.135],null,null]
# Shoulders, in camera space
const RIGHT=Vector3(.36,-.60,.10)
const LEFT=Vector3(-.32,-.60,.06)
# Both spear models point down -Z. Keep the hands 70 cm apart on the wraps.
const REAR_GRIP=Vector3(0,0,.20)
const FRONT_GRIP=Vector3(0,0,-.50)
# Raise vertically before turning across both shoulders.
const UPRIGHT=Quaternion(.70710678,0.,0.,.70710678)
# A shallow angle leaves 69.5 cm across the 68 cm shoulder line.
static var ACROSS=(Basis(Vector3.UP,-.12)*Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)).get_rotation_quaternion()
const REST=Vector3(-.20,-.66,-.58)
const TORCH=Vector3(.225,-.175,-.44)
const FORK=[Vector3(-.062055,.174,.002),Vector3(.06501,.18,.002)]
const POUCH=Vector3(.100,.085,.19)
# Where the sling is held, in camera space
const SIGHT=Vector3(-.0085,-.200,-.60)
static var looks=[]
var c
var forged
var arms={}
var band=preload("res://mara_band.gd").new()
var supporting=false
var fork
var pouch
var pebble
var strands=[]
var bent={}
var better
const Guards=preload("res://models/cinder_shields.res")
var shell
var guard_paint=ShaderMaterial.new()
var current_guard=""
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

func show_guard(id):
 if current_guard==id: return
 current_guard=id
 if id=="shell_guard":
  shell.mesh=preload("res://models/shell_guard.res")
  shell.material_override=preload("res://beast.gd").coat("shell_guard",false)
 else:
  shell.mesh=Guards.get_meta(id)
  shell.material_override=guard_paint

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
  arms[s]=Titan.new(s)
  c.view.add_child(arms[s])
 c.view.add_child(band)
 shell=MeshInstance3D.new()
 guard_paint.shader=preload("res://cinder_armor.gdshader")
 c.view.add_child(shell)
 # Broaden the cutter housing and lengthen its handle. Keep the nozzle
 # at the same depth so the beam still meets the muzzle.
 var cutter=part(c.models[0],"cutter")
 better=part(c.models[0],"cutter_mk2")
 for tool in [cutter,better]: tool.scale=Vector3(1.32,1.47,1.)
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
 return Transform3D(Basis(y.cross(z),y,z),at)

# Both hands on a haft keep their elbows tucked down by the ribs. As a blow
# lands the shoulders come over the hands instead.
const TUCK=Vector3(0.,-.45,.1)
const OVER=Vector3(0.,.5,.1)
# How far a wrist hinges on a heavy haft. The hands stay locked, so the wrists do the work.
const HINGE=deg_to_rad(50.)
# A hand locked on a haft like a bat: palms facing each other across it, thumbs toward
# the head, knuckles in line with the striking face. It never turns round the handle.
# The haft lies diagonally across the palm, and further as the wrists let go into a blow.
func haft_grip(at,blow):
 var fist=grip(at,Vector3.UP,Vector3.BACK)
 fist.basis=fist.basis.rotated(fist.basis.x,lerpf(Titan.WRAPS.haft[1],Titan.WRAPS.haft_blow[1],blow))
 return fist

# One hand on a helve, the way a hand holds one with the wrist straight: seen from above
# it runs straight out along the forearm, knuckles in line with the edge. Only carried,
# it hangs about square to the forearm. Set for a blow, its head sits 30 degrees above
# the forearm's line, toward the thumb.
func helve_grip(blow):
 var fist=grip(Vector3.ZERO,Vector3.UP,Vector3.BACK)
 fist.basis=fist.basis.rotated(fist.basis.x,lerpf(Titan.WRAPS.helve[1],Titan.WRAPS.helve_blow[1],blow))
 return fist

# Where a helve sits when the arm leads and it follows: given the elbow, which way the
# forearm runs from it and which way the edge faces, all as the camera sees them.
func led(elbow,along,edge,blow):
 var arm=arms.r
 var fist=helve_grip(blow).basis
 # The forearm and the edge as the weapon holds them, then as the view should
 var a=(fist*arm.axis).normalized()
 var b=(Vector3.FORWARD-a*Vector3.FORWARD.dot(a)).normalized()
 var d=-along.normalized()
 var e=(edge-d*edge.dot(d)).normalized()
 var turn=Basis(d,e,d.cross(e))*Basis(a,b,a.cross(b)).inverse()
 var wrist=elbow+along.normalized()*arm.rest[1].length()
 return Transform3D(turn,wrist-turn*(fist*arm.poses.helve.offset))

func hold(side,on,at=Transform3D(),key="shaft",straight=false,elbow=Vector3.ZERO,release=0.,give=Titan.LIMIT,blow=0.):
 var arm=arms[side]
 arm.visible=on
 if side=="l":
  band.visible=on
  shell.visible=on and c.guard_active() and not supporting
 if not on: return
 var to_view=c.view.transform.affine_inverse()
 var reach=clampf(-(c.view.transform*at.origin).z-.5,0.,1.)
 var shoulder=to_view*((RIGHT if side=="r" else LEFT)+Vector3(0.,.05,-.3)*reach+elbow)
 # Guide the elbow out and back in camera space, independently of the
 # hand and shoulder. Issa's supporting arm follows her body as we look around.
 var guide=to_view.basis*Vector3(-.16 if side=="l" else .12,0.,.075)
 if side=="l" and supporting: guide=Vector3.ZERO
 arm.hold(at,key,shoulder,straight,release,guide,lift,give,blow)
 bent[side]=arm.wrist_angle
 if side=="l":
  # Clock the screen toward the wearer. Leave room beyond the link for the guard.
  var frame=arm.wrist_frame
  var up=frame.basis.inverse()*(to_view.basis*Vector3(.18,1.,.5))
  band.transform=frame*Transform3D(Basis(Vector3.BACK,atan2(-up.x,up.y)),Vector3.ZERO)
  band.update_link(c.g)
  if shell.visible:
   show_guard(c.shield_id())
   var out=frame.basis.inverse()*(to_view.basis*Vector3(-.25,.45,-1.))
   var turn=Basis(Vector3.BACK,atan2(-out.x,out.y))
   if current_guard=="shell_guard":
    shell.transform=frame*Transform3D(turn.scaled_local(Vector3(1.98,1.98,.79)),Vector3(0,0,.087))
   else:
    shell.transform=frame*Transform3D(turn,turn*Vector3(0,.122,.074))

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

# Keep the shaft on the palm as the spear turns into a block.
func spear_grip(up,across,at=REAR_GRIP):
 # Keep the palm on the right face of the shaft until the guard rises.
 var turn=lerpf(1.68,.90,lift)
 turn=lerp_angle(turn,atan2(across.y,across.x),up)
 var fist=grip(at,Vector3.FORWARD,Vector3.RIGHT.rotated(Vector3.BACK,turn))
 # Let the shaft run diagonally across the palm so the elbow trails the grip.
 fist.basis=fist.basis.rotated(fist.basis.x,.68*(1.-lift))
 return fist

func follow(dt):
 var g=c.g
 supporting=false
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
   hold("r",shown,m.transform*grip(Vector3(0,-.154,-.022),Vector3(0,.157,-.032),Vector3(.24,0.,1.)),"trigger")
   # With a shell on the arm, that is what goes up in front of you
   var up=smoothstep(0.,1.,guard) if c.guard_active() else 0.
   var fist=grip(to*REST.lerp(Vector3(-.045,-.17,-.52),up),to.basis*Vector3(-.13,1.,.1),to.basis*Vector3(-1.,-.3,.45))
   hold("l",shown and up>0.,fist,"guard",false,to.basis*Vector3(-.02,.36,-.22)*up)
  1,c.ALLOY_SPEAR:
   var across=to.basis*Vector3(.10,-1.,.25)
   var fist=spear_grip(tip,across)
   hold("r",shown,m.transform*fist,"spear")
   # The off hand comes up from below the screen, already turned to catch the shaft as it tips over
   var catch=Basis(ACROSS)
   var off=grip(m.transform*FRONT_GRIP,Vector3.BACK,catch.inverse()*Vector3(-.10,-1.,.25))
   off.basis=to.basis*catch*off.basis
   off.origin=(to*REST).lerp(off.origin,tip)
   hold("l",shown and tip>.0,off,"narrow",false,Vector3.ZERO,(1.-tip)*.65)
  2:
   # Fork in the left hand, stone and pouch in the right. After a shot the right hand goes for another stone.
   var wait=c.cooldown/.9
   var draw=1.-smoothstep(.0,.32,wait)
   var fetch=smoothstep(.95,.62,wait)*smoothstep(.34,.55,wait)
   var snap=smoothstep(.80,1.,wait)
   # The prongs are the sight: level, with the crosshair midway between their tips, because that is where the stone goes
   m.transform=to*Transform3D(Basis.from_euler(Vector3(.16,-.06,-.043)),SIGHT+c.view.position-Vector3(.25,-.2,-.52+sin(c.swing*PI)*.18))
   hold("l",shown,m.transform*grip(Vector3(0,-.022,0),Vector3.UP,Vector3(-.20,0.,1.)),"narrow",true)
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
   var at=m.transform*from+to.basis*(Vector3(.12,-.42,.16)*fetch+Vector3(.02,-.01,.03)*snap)
   var fist=grip(at,to.basis*Vector3(.12,1.,.16),to.basis*Vector3(.49,-.35,.85))
   hold("r",shown,fist,"pouch",true,Vector3.ZERO,clampf(fetch+snap,0.,1.)*.63)
  3:
   # The right elbow lifts as the blade comes down
   m.transform=Transform3D(Basis(Vector3.RIGHT,.10),Vector3(0,.0,-.04))
   # The rear hand holds the pole as it holds a spear
   hold("r",shown,m.transform*spear_grip(0.,Vector3.ZERO,Vector3(0,0,.10)),"spear",false,Vector3(.10,.10+.42*sin(c.swing*PI),0.))
   # The front hand carries the pole from underneath, thumb toward the blade.
   # The pole lies a little diagonally across the palm and the elbow tucks in
   # to the ribs, which keeps the elbow below the view.
   var fist=grip(Vector3(0,0,-.36),Vector3.FORWARD,Vector3(-.90,-.43,0.))
   fist.basis=fist.basis.rotated(fist.basis.x,Titan.SLANT)
   hold("l",shown,m.transform*fist,"carry",false,Vector3(.25,-.40,0.))
  c.HATCHET,c.MAUL:
   if i==c.MAUL:
    # Right hand under the head, left hand on the end of the handle, both locked on it.
    # The hands stay well apart. The right one slides a little way down as the maul comes down.
    hold("r",shown,haft_grip(Vector3(0,.45-.12*c.chop,0),c.chop),"haft",false,TUCK.lerp(OVER,c.chop),0.,HINGE,c.chop)
    hold("l",shown,haft_grip(Vector3.ZERO,c.chop),"haft",false,TUCK.lerp(OVER,c.chop),0.,HINGE,c.chop)
   else:
    # The arm leads the hatchet, so the wrist stays straight
    hold("r",shown,helve_grip(c.cocked),"helve",true,Vector3.ZERO,0.,Titan.LIMIT,c.cocked)
    var up=guard if c.guard_active() else 0.
    var fist=grip(to*REST.lerp(Vector3(-.10,-.16,-.47),up),to.basis*Vector3(.12,1.,.1),to.basis*Vector3(-1.,-.25,.12))
    hold("l",shown and up>0.,fist,"guard")
  c.THORN:
   # Both hands on the cord, thumbs toward the blade
   hold("r",shown,grip(Vector3.ZERO,Vector3.UP,to.basis*Vector3(.35,-.65,.86)),"wide")
   hold("l",shown,grip(Vector3(0,.44-.13*sin(PI*clampf((1.-c.swing)/.54,0.,1.)),0),Vector3.UP,to.basis*Vector3(-.42,-.95,.75)),"wide")
  c.BOW:
   var ready=c.arrows()>0 and c.cooldown<.19 and not c.blocking
   var nock=forged.bend(c.tension,ready,g.inventory.arrow_type())
   hold("l",shown,grip(Vector3.ZERO,Vector3.UP,Vector3(-.22,0.,1.)),"shaft")
   var pull=grip(nock,to.basis*Vector3(.09,1.,.13),to.basis*Vector3(.65,-.56,.63))
   pull.origin+=to.basis*Vector3(.17,-.36,.06)*smoothstep(.0,.21,c.cooldown)
   hold("r",shown and ready,pull,"string")
 if shown and g.rescue.stage==g.rescue.CARRYING and not arms.l.visible:
  support_legs(g.rescue.issa,to)

# The off hand leaves Issa's knees for a block or a two-handed tool.
func support_legs(actor,to):
 var facing=Basis(Vector3.UP,c.g.yaw)
 var knees=(actor.joint_world("LeftLeg")+actor.joint_world("RightLeg"))*.5
 var anchor=Transform3D(facing,knees)
 var local=c.view.global_transform.affine_inverse()*anchor
 var at=local*grip(Vector3(.10,.064,-.052),Vector3(.08,.97,.27),Vector3(-1.,-.06,.11))
 supporting=true
 var shoulder=to*(c.g.cam.global_basis.inverse()*facing*Vector3(-.355,-.19,.02))
 hold("l",true,at,"support",false,shoulder-to*LEFT)
