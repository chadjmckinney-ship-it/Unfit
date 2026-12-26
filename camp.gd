extends Node3D
var world
var power
var glow
var ghost
var stage=0
var angle=0.
const COST=[[2,0,0],[2,0,0],[0,4,0],[0,0,2]]
const PART=["Foundation","Hull ribs","Woven canopy","Beacon"]

func setup(basin):
 world=basin
 ghost=world.group(self,Vector3.ZERO)
 for side in [-1,1]:
  world.box(ghost,Vector3(side*2,.18,0),Vector3(.065,.055,4.1),"71fdeb",1.)
  world.box(ghost,Vector3(0,.18,side*2),Vector3(4.1,.055,.065),"71fdeb",1.)
  for other in [-1,1]:
   world.box(ghost,Vector3(side*2,.7,other*2),Vector3(.06,1.2,.06),"71fdeb",1.)
 ghost.visible=false

func valid(p):
 if p.length()>32 or not world.clear_at(p,3.0): return false
 for r in world.nodes:
  if not r.taken and r.root.position.distance_to(p)<3.1: return false
 for i in 8:
  var corner=p+Vector3(2.78,0,0).rotated(Vector3.UP,i*PI/4.)
  if abs(world.height(corner.x,corner.z)-p.y)>.34: return false
 return true

func place_preview(p,dir):
 var site=world.ground(p.x+dir.x*3.65,p.z+dir.z*3.65)
 position=site
 rotation.y=atan2(-dir.x,-dir.z)
 var ok=valid(site)
 ghost.visible=true
 for o in ghost.get_children():
  o.material_override=world.paint("63ffee" if ok else "ff674d",1.4)
 return ok

func inside(p):
 var v=to_local(p)
 return stage>=3 and abs(v.x)<1.95 and abs(v.z)<1.95

func add_part():
 ghost.visible=false
 match stage:
  0:
   for mat in world.grass:
    mat.set_shader_parameter("deck",Vector2(position.x,position.z))
    mat.set_shader_parameter("heading",rotation.y)
   for j in 8:
    world.box(self,Vector3(0,.13,-1.75+j*.5),Vector3(4.1,.18,.48),"647581" if j%2 else "82929b")
   for side in [-1,1]:
    world.box(self,Vector3(2.*side,.16,0),Vector3(.12,.15,4.15),"f17e37")
    for j in [-1,1]:
     world.box(self,Vector3(1.88*side,-.35,j*1.88),Vector3(.28,.94,.28),"223047")
  1:
   for z in [-1.91,1.91]:
    for i in [-1,1]:
     var a=Vector3(i*1.91,.17,z)
     var b=Vector3(i*1.91,2.6,z)
     world.rod(self,a,b,.13,"283749")
     world.rod(self,b,Vector3(0,3.65,z),.12,"dce1cf")
     world.rod(self,a+Vector3.UP*.25,a+Vector3.UP*.6,.14,"ff753f")
     var post=CylinderShape3D.new()
     post.radius=.14
     post.height=b.y-a.y
     var pose=world.global_transform.affine_inverse()*global_transform
     pose.origin=pose*((a+b)*.5)
     world.register_block(pose.origin,.15,post,pose)
   for side in [-1,1]:
    world.box(self,Vector3(1.91*side,2.6,0),Vector3(.18,.22,4.),"ced4bd")
   world.rod(self,Vector3(0,3.66,-2.1),Vector3(0,3.66,2.1),.13,"384153")
  2:
   for side in [-1,1]:
    for j in 7:
     var panel=world.box(self,Vector3(side*1.05,3.1,-1.92+j*.64),Vector3(2.45,.11,.655),"e27b39" if j%2 else "f1a14f")
     panel.rotation.z=-side*.50
    for y in [.57,2.25]:
     world.box(self,Vector3(side*1.92,y,0),Vector3(.1,.69,3.8),"33596a")
    world.box(self,Vector3(side*1.92,1.93,0),Vector3(.14,.05,3.8),"ffe6a1",1.4)
   world.box(self,Vector3(0,1.39,-1.93),Vector3(3.78,2.4,.11),"466473")
   world.box(self,Vector3(0,1.4,-1.84),Vector3(3.62,.18,.11),"dd773a")
  3:
   world.box(self,Vector3(0,.65,-1.52),Vector3(1.56,.93,.62),"222e3f")
   for i in 6:
    world.box(self,Vector3(-.61+i*.24,.7,-1.19),Vector3(.14,.55,.04),"54ffee",1.75)
   world.rod(self,Vector3(0,1.,-1.6),Vector3(0,5.4,-1.6),.054,"ccd9da")
   glow=world.orb(self,Vector3(0,5.5,-1.6),Vector3(.31,.31,.31),"62ffeb",3.)
   power=world.lamp(self,Vector3(0,2.32,0),"ffb363",5,8)
   world.lamp(self,Vector3(0,5.5,-1.6),"64ffff",2.,4)
 stage+=1

func can_move(p):
 if stage<3: return true
 var v=to_local(p)
 if abs(v.z)<2.07 and abs(abs(v.x)-1.91)<.28: return false
 if abs(v.x)<2.16 and abs(v.z+1.93)<.25: return false
 if stage==4 and abs(v.x)<1. and v.z<-1. and v.z>-2.: return false
 return true

func floor_height(p):
 var v=to_local(p)
 if stage>0 and abs(v.x)<2.08 and abs(v.z)<2.08: return max(position.y+.22,p.y)
 return p.y

