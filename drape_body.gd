extends "res://capwood_beast.gd"
# How the Drape lies against the underside of a cap, comes down off it, closes on you and flops about on the ground.
# Everything in here is in sculpted metres, and the game shows it one and a half times that. drape.gd says what it is doing.

# How far each of its eight edges is bent up, in radians, to lie along the cap it hangs from
var lay=[0.,0.,0.,0.,0.,0.,0.,0.]
# 0 to 1: against the cap, coming down with its edges up, flat on the ground, and how hard it is working at something
var hung:=1.
var spread:=0.
var down:=0.
var fuss:=0.
var held:=1.
var opened:=0.
var laid:=0.
var stir:=0.
# How long its threads hang, 1 for all the way
var line:=1.
var beat:=0.

func pose(dt,_pace=0.,open=0.,_look=Vector3.ZERO,dead=false):
 if not dead: breath+=dt*2.2
 beat+=dt*lerpf(3.,15.,stir)
 jaw=lerpf(jaw,open,1.-exp(-dt*15.))
 var k=1.-exp(-dt*11.)
 shown=lerpf(shown,clampf(display,0.,1.),1.-exp(-dt*16.))
 held=lerpf(held,hung,k)
 opened=lerpf(opened,spread,k)
 laid=lerpf(laid,down,k)
 stir=lerpf(stir,0. if dead else fuss,1.-exp(-dt*7.))
 # Hanging, it barely breathes. That and its threads are all there is to see
 var calm=.012*sin(breath*.6)*held
 for i in 8:
  var a=TAU*i/8.
  var up=lay[i]*held+calm
  up+=opened*(.46+.10*sin(beat*1.7+i*2.4))
  up+=laid*(.05+.02*sin(2.*a))+laid*stir*(.52*maxf(0.,sin(beat+a*1.5))+.14*sin(beat*1.7+i))
  up-=shown*(1.38+.13*sin(2.*a)+.10*stir*sin(beat*1.3+i*1.9))
  bones.set_bone_pose_rotation(index["rim%d"%i],Quaternion(Vector3(-sin(a),0.,cos(a)),up))
 # Dead still, whatever the wind is doing
 var hang_=line*(1.-shown*.72)*(1.-laid*.93)
 for i in 16:
  var j=index["thread%d"%i]
  var parent=bones.get_bone_pose_rotation(bones.get_bone_parent(j))
  bones.set_bone_pose_rotation(j,parent.inverse().slerp(Quaternion(),shown*.47))
  bones.set_bone_pose_scale(j,Vector3(1.,maxf(.04,hang_),1.))
 # Closed on you, your eyes are where its mouth would be
 var tuck=1.-.94*smoothstep(.45,.8,shown)
 bones.set_bone_pose_scale(index.head,Vector3(1.+.19*jaw,1.+.29*jaw,1.+.19*jaw)*tuck)
