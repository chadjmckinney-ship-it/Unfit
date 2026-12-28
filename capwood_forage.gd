extends "res://capwood_mesh.gd"
# Reuse the Capwood's swept stems. These meshes share one material and
# are batched by species so the number of draw calls stays small.
const ITEMS=["mycelium_fiber","glowcap","spore_powder"]
const REGROW_DAYS={"glowcap":2,"spore_powder":3,"mycelium_fiber":3}
const YIELD={"mycelium_fiber":3,"glowcap":2,"spore_powder":2}
const COLOR={"mycelium_fiber":"ffe1bc","glowcap":"63fff0","spore_powder":"ffcf50"}
const VERB={"mycelium_fiber":"Pull","glowcap":"Pick","spore_powder":"Collect"}
const ROOT=6
const STEM=7
const BLUE=8
const POD=9
const HUSK=10
const POLLEN=11

func build(id,paint):
 start(false,false,0)
 match id:
  "mycelium_fiber": roots()
  "glowcap": glowcaps()
  "spore_powder": bulbs()
 var mesh=finish()
 mesh.surface_set_material(0,paint)
 return mesh

# The pack shows the stripped strands coiled and tied for transport.
func bundle(paint):
 start(false,false,0)
 for i in 15:
  var a=i*2.4
  var path=[]
  var widths=[]
  var len_y=.65+.12*sin(2.71*i)
  for k in 9:
   var t=k/4.-1.
   var radius=(.11+.15*t*t)*(.8+.34*sin(i*1.8))
   path.append(Vector3.UP*(len_y*t)+radial(a+t*.63)*radius+Vector3.RIGHT*.068*sin(t*3.6+i*.22))
   widths.append(.012 if k in [0,8] else .041)
  limb(path,widths,6,ROOT,true)
 for i in 4:
  var ring_path=[]
  var sizes=[]
  for k in 17:
   var a=k*TAU/16.
   ring_path.append(radial(a)*.226+Vector3.UP*((i-1.5)*.045+.028*sin(a+i*.28)))
   sizes.append(.029)
  limb(ring_path,sizes,6,HUSK)
 var mesh=finish()
 mesh.surface_set_material(0,paint)
 return mesh

func roots():
 # Exposed cords fork out from a twisting central bundle.
 for i in 9:
  var d=radial(i*2.4)
  var side=d.cross(Vector3.UP)
  var h=.32+.19*(.5+.5*sin(i*4.))
  var end=d*(.53+.27*absf(cos(i*4.)))
  var bend=end*.55+side*(.18*sin(i*1.7))+Vector3.UP*h*.40
  limb([-d*.21-Vector3.UP*.16,-d*.15+side*.09+Vector3.UP*h*.73,
   side*.12+Vector3.UP*h,d*.21+Vector3.UP*h*.87,bend,end*.85-side*.066+Vector3.UP*.04,end-Vector3.UP*.14],
   [.049,.067,.058,.049,.038,.024,.008],7,ROOT,true)
  for sign_x in [-1.,1.]:
   var fork=side*sign_x
   limb([bend,bend+d*.071+fork*.086,end*.83+fork*.17+Vector3.UP*.052,end+fork*.23-Vector3.UP*.11],
    [.026,.021,.012,.003],5,ROOT,true)
  if i%2==0:
   var tip=d*.26+side*.12+Vector3.UP*(h+.085)
   limb([bend,tip-d*.045-Vector3.UP*.12,tip,tip+d*.07+side*.085-Vector3.UP*.038],[.022,.016,.009,.002],5,ROOT,true)

func glowcaps():
 for i in 5:
  var d=radial(2.4*i)
  var r=[.36,.235,.265,.21,.175][i]
  var p=d*(.045 if i==0 else .43)+Vector3.UP*[.9,.57,.51,.43,.34][i]
  limb([d*.14-Vector3.UP*.15,p*.31-d*.11,p*.72-d*.038,p-Vector3.UP*.04,p],
   [.086,.071,.039,.059,.08],8,STEM)
  # Luminous gills curl under a dark, spotted bell.
  var profile=[[.1,-.18],[.66,-.23],[1.,-.29],[1.02,-.21],[.91,.08],[.68,.36],[.32,.54],[.001,.58]]
  var n=24
  for k in profile.size():
   if k<profile.size()-1: ring(n)
   for j in n+1:
    var u=float(j)/n
    var radial_size=profile[k][0]
    var pt=rim(radial_size,TAU*u,i)
    pt.y+=profile[k][1]+pt.x*.18
    vertex(p+r*pt,u,float(k)/7.,BLUE,.96)

func bulbs():
 for i in 4:
  var d=radial(2.4*i)
  var r=[.27,.215,.185,.14][i]
  var p=d*(.064 if i==0 else .394)+Vector3.UP*[.82,.54,.44,.38][i]
  limb([d*.13-Vector3.UP*.15,p*.38,p-Vector3.UP*r*.7,p],[.093,.075,.13,.08],8,HUSK)
  var offsets=[-1.,-.77,-.17,.36,.79,1.,.93]
  var widths=[.2,.66,1.,.94,.59,.42,.002]
  var n=24
  for k in offsets.size():
   if k<offsets.size()-1: ring(n)
   for j in n+1:
    var u=float(j)/n
    var a=u*TAU
    var v=radial(a)*widths[k]*(1.+.085*cos(6.*a))
    v.y=offsets[k]+.065*sin(3.*a)*widths[k]
    vertex(p+r*v,u,float(k)/6.,POD,1.)
  for j in 6:
   var ray=radial(TAU*j/6.)
   var foot=p-Vector3.UP*r*1.22
   limb([foot,p+(ray*.9-Vector3.UP*.62)*r,p+ray*r*1.1,p+(ray*1.06+Vector3.UP*(.47+.18*sin(j*2.)))*r],
    [r*.23,r*.216,r*.106,.003],5,HUSK)
  for j in 7:
   var grain=p+(radial(j*2.4)*(.15+.035*j)+Vector3.UP*(.98+.28*absf(sin(j*7.))))*r
   limb([grain-Vector3.UP*r*.098,grain,grain+Vector3.UP*r*.098],[.002,.086*r,.002],5,POLLEN)
