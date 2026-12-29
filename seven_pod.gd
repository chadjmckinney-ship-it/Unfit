extends Node3D
# What the rescue adds to Seven's Lantern (seven_lantern.gd): how the lamp burns, her furnace and the note.
# Where she stands, and where her little furnace is, from the foot of the pod. The hatch faces +Z.
const STAND=Vector2(-1.2,2.95)
const FURNACE=Vector2(-1.86,3.42)
const LAMP=Vector3(.564,3.36,0.)
enum { FAILING, OUT, BRIGHT }
var state=-1
var glow=[]
var bulb
var halo=MeshInstance3D.new()
var shine=StandardMaterial3D.new()
var shaft=MeshInstance3D.new()
var ray
var note=Label3D.new()
var coals
var ember
var furnace=Vector3.ZERO
var clock=0.

func build(w,lantern,ground):
 kiln_and_tools(w,ground)
 dress(w,lantern)

func kiln_and_tools(w,ground):
 furnace=Vector3(FURNACE.x,ground.call(FURNACE),FURNACE.y)
 var kiln=w.group(self,furnace)
 kiln.rotation.y=.95
 # A clay furnace she built from what the Flats gave her: courses of dried brick, a mouth, a draught hole
 for row in 4:
  var wide=.33-.022*row
  for i in 10:
   if row in [1,2] and i==0: continue
   var brick=w.group(kiln,Vector3.ZERO)
   brick.rotation.y=(i+.5*(row%2))*TAU/10.
   var clay=w.box(brick,Vector3(0,.07+row*.115,wide-.03),Vector3(wide*.6,.105,.1),["8a4c33","9b5a3d","7c432e"][(i*3+row)%3])
   clay.rotation=Vector3(-.1,sin(i*2.3+row)*.06,sin(i*1.7+row*2.)*.04)
 w.taper(kiln,Vector3.UP*.52,.16,.27,.12,"80462f",0.,14)
 w.taper(kiln,Vector3.UP*.6,.12,.15,.08,"4a2b22",0.,14)
 w.taper(kiln,Vector3.UP*.25,.2,.24,.4,"241815",0.,12)
 ember=w.box(kiln,Vector3(0,.23,.2),Vector3(.2,.2,.03),"ff7a26",3.)
 w.rod(kiln,Vector3(.42,.02,.1),Vector3(.2,.66,.12),.014,"42505a")
 for i in 5: w.taper(kiln,Vector3(-.62+.11*i,.03,.3+.09*sin(i*2.)),.008,.034,.1+.03*(i%3),"4fb7a8",.15,5).rotation=Vector3(1.3,i*1.1,.2)
 var drum=CylinderShape3D.new()
 drum.radius=.28
 drum.height=.6
 var body=StaticBody3D.new()
 add_child(body)
 preload("res://surface_collision.gd").attach(body,drum).position=furnace+Vector3.UP*.28

func dress(w,lantern):
 # Only the glass on top. The strips by the hatch keep their own light.
 var hull=lantern.model.get_node("LanternHull-col")
 for i in hull.mesh.get_surface_count():
  if hull.mesh.surface_get_material(i).resource_name!="Beacon": continue
  var mat=hull.mesh.surface_get_material(i).duplicate()
  hull.set_surface_override_material(i,mat)
  glow.append([mat,mat.emission_energy_multiplier])
 bulb=lantern.beacon
 var fade=GradientTexture2D.new()
 fade.fill=GradientTexture2D.FILL_RADIAL
 fade.fill_from=Vector2(.5,.5)
 fade.fill_to=Vector2(.5,0.)
 fade.gradient=Gradient.new()
 fade.gradient.set_color(0,Color.WHITE)
 fade.gradient.set_color(1,Color(1,1,1,0))
 fade.gradient.add_point(.12,Color(1,1,1,.42))
 fade.gradient.add_point(.4,Color(1,1,1,.09))
 shine.albedo_texture=fade
 shine.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shine.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 shine.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 shine.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 shine.billboard_keep_scale=true
 shine.disable_fog=true
 halo.mesh=QuadMesh.new()
 halo.material_override=shine
 halo.position=LAMP
 halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(halo)
 # A faint shaft over it, so the light shows above the dunes at night
 ray=shine.duplicate()
 ray.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
 shaft.mesh=QuadMesh.new()
 shaft.mesh.size=Vector2(1.5,110.)
 shaft.material_override=ray
 shaft.position=LAMP
 shaft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(shaft)
 coals=w.lamp(self,furnace+Vector3.UP*.75,"ff8a3c",0.,4.)
 note.text="GONE WITH THE HUMAN\nLAMP IS FOR YOU.  SEVEN"
 note.font_size=40
 note.pixel_size=.0016
 note.modulate=Color("2b2724")
 note.outline_size=0
 note.shaded=true
 note.double_sided=false
 note.visible=false
 var out=Vector3(.036,.212,.977).normalized()
 var along=Vector3(1.,-.09,0.).slide(out).normalized()
 note.transform=Transform3D(Basis(along,out.cross(along),out),Vector3(.15,.915,1.534)+out*.008)
 add_child(note)
 tick(0.,FAILING,false,null)

# next: which lamp. firing: the furnace is lit.
func tick(dt,next,firing,g):
 clock+=dt
 state=next
 var day=g.day if g else 1.
 var far=g.pos.distance_to(global_position-g.global_position) if g else 10.
 var power=1.
 if state==FAILING: power=.34+.2*sin(clock*2.1)+(.22 if sin(clock*13.)*sin(clock*3.7)>.35 else 0.)
 elif state==OUT: power=0.
 for part in glow: part[0].emission_energy_multiplier=part[1]*power*(1.5 if state==BRIGHT else .55)
 bulb.light_energy=power*(3.2 if state==BRIGHT else 1.2)
 bulb.omni_range=17. if state==BRIGHT else 6.
 halo.scale=Vector3.ONE*(maxf(5.,far*.05) if state==BRIGHT else 1.3)
 halo.visible=state!=OUT
 shine.albedo_color=Color(1.,.62,.27)*(power*lerpf(1.25,.25,day) if state==BRIGHT else power*.35)
 shaft.visible=state==BRIGHT and day<.6
 shaft.scale.x=maxf(1.,far*.018)
 ray.albedo_color=Color(1.,.6,.25)*lerpf(.4,1.1,clampf(far/150.,0.,1.))*(1.-day)
 coals.light_energy=(1.3+.35*sin(clock*17.)) if firing else 0.
 ember.visible=firing
 note.visible=state==BRIGHT and far<30.
