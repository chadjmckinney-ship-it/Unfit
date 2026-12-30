extends RefCounted
# The weapons of the Capwood, and the iron ones of the Glass Flats.
# Local +Y points from the lower grip to the business end on every tool.
const PARTS=preload("res://models/cinder_weapons.res")
const IRON=preload("res://models/iron_weapons.res")
const Arms=preload("res://arms.gd")
const TIP=Vector3(0,.627,.158)
const LENGTH=.846

# Where the string is held at this much of the draw, and which way the arrow lies on the bow
static func nocked(power): return Vector3(.033,.093,TIP.z+.48*power)
static func aim(): return Vector3(.017,.038,-1).normalized()

static func mount(parent,id):
 var o=MeshInstance3D.new()
 var parts=PARTS.get_meta("parts")
 o.mesh=parts[id] if parts.has(id) else IRON.get_meta("parts")[id]
 for i in o.mesh.get_surface_count():
  o.set_surface_override_material(i,Arms.look(int(o.mesh.surface_get_name(i))))
 parent.add_child(o)
 return o

var limbs=[]
var strings=[]
var arrows={}

func setup(c):
 for i in [c.ALLOY_SPEAR,c.IRON_SPEAR]: mount(c.models[i],c.WEAPONS[i].id).basis=Basis(Vector3.RIGHT,-PI*.5)*Basis(Vector3.UP,1.29)
 for i in c.HELVES+c.MAULS: mount(c.models[i],c.WEAPONS[i].id)
 c.thrower.mount(c.models[c.BOLT_THROWER])
 c.Thorn.mount(c.models[c.THORN])
 var bow=c.models[c.BOW]
 mount(bow,"bow_grip")
 for side in [-1,1]:
  var arm=mount(bow,"limb")
  arm.position.y=side*.119
  limbs.append(arm)
  strings.append(c.arms.part(bow,"strand"))
 for id in c.Gear.ARROWS: arrows[id]=mount(bow,id)
 bend(0.,false)

func bend(power,loaded,id="arrow"):
 var nock=nocked(power)
 for i in 2:
  var arm=limbs[i]
  arm.basis=Basis(Vector3.BACK,PI if i==0 else 0.)*Basis(Vector3.RIGHT,.235*power)
  var d=arm.transform*TIP-nock
  strings[i].transform=Transform3D(Basis.looking_at(d.normalized(),Vector3.UP).scaled_local(Vector3(.49,.49,d.length())),nock)
 var direction=aim()
 for key in arrows: arrows[key].visible=loaded and key==id
 arrows[id].transform=Transform3D(Basis.looking_at(direction)*Basis(Vector3.RIGHT,-PI*.5),nock+direction*LENGTH)
 return nock
