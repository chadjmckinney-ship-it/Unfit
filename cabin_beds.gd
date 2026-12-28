extends RefCounted

# Retain the original placement / save anchor, extending toward local +Z.
# The headboard remains against the same wall, including on rotated beds.
const WIDTH=1.15
const LENGTH=2.54
const HEIGHT_SCALE=1.13
const CENTER=Vector3(0,0,.34)

static func fit(instance,id):
	var bounds=instance.mesh.get_aabb()
	var scale_by=Vector3(WIDTH/bounds.size.x,HEIGHT_SCALE,LENGTH/bounds.size.z)
	instance.scale=scale_by
	instance.position=CENTER-Vector3(bounds.get_center().x,0,bounds.get_center().z)*scale_by
	instance.name="FrontierBed" if id=="bed" else "OutpostBed"

static func clearance(id):
	return Vector3(WIDTH,1.19 if id=="outpost_bed" else .99,LENGTH)

# Use the cabin furniture batcher so placements and ghosts share the mesh.
func build(f,outpost):
	preload("res://bedding.gd").new().dress(f,outpost)
	var beam="walnut" if outpost else "heart"
	var rail="plank" if outpost else "oak"
	var cap="trim" if outpost else "honey"
	var lift=.022 if outpost else 0.
	for side in [-1.,1.]:
		var x=side*.388
		f._board(beam,Vector3(x,.235+lift,0),Vector3(.089,.159,1.698),.012)
		f._board(cap,Vector3(x,.308+lift,0),Vector3(.105,.037,1.702),.009)
		if outpost:
			f._board("warm",Vector3(x,.173,0),Vector3(.099,.031,1.68),.005)
		for end in [-1.,1.]:
			var z=end*(.859 if outpost else .85)
			var h=(1.024 if outpost else .847) if end<0 else (.557 if outpost else .446)
			f._board(beam,Vector3(x,h*.5,z),Vector3(.104,h,.104),.014,Vector3.ZERO,.92)
			f._board(cap,Vector3(x,h+.01,z),Vector3(.113,.034,.113),.01)
			if outpost:
				for y in [.06,.246,h-.05]:
					f._board("band",Vector3(x,y,z),Vector3(.112,.087,.112),.005)
					f._pin("rivet",Vector3(x,y,z),Vector3(x,y,z+end*.064),.013)
					f._pin("rivet",Vector3(x,y,z),Vector3(x+side*.064,y,z),.013)
				for y in [.113,h-.102]:
					f._board("stud",Vector3(x,y,z),Vector3(.109,.015,.108),.004)
			else:
				f._lashing(Vector3(x,.23,z),.05)
				f._pin("peg",Vector3(x,.303,z),Vector3(x,.303,z+end*.066),.016)
				f._pin("peg",Vector3(x,.151,z),Vector3(x+side*.063,.151,z),.014)
				if end<0: f._lashing(Vector3(x,h-.072,z),.05)
		f._board(rail,Vector3(0,.24+lift,.855*side),Vector3(.721,.165,.077),.011)
	# The shallow slats sit inside the rail rebates.
	for i in 9:
		f._board(rail,Vector3(0,.234+lift,(i-4)*.18),Vector3(.75,.034,.127),.005)
	if outpost:
		for side in [-1.,1.]:
			var z=side*.867
			f._board("plank",Vector3(0,.372,z),Vector3(.721,.164,.084),.009)
			f._board("trim",Vector3(0,.465,z),Vector3(.736,.043,.093),.008)
			f._board("walnut",Vector3(0,.376,z+side*.041),Vector3(.63,.081,.016),.006)
			for x in [-.28,.28]:
				f._pin("rivet",Vector3(x,.375,z),Vector3(x,.375,z+side*.056),.014)
		f._board("walnut",Vector3(0,.711,-.889),Vector3(.737,.493,.047),.01)
		f._board("suede",Vector3(0,.739,-.848),Vector3(.671,.38,.061),.026)
		for line in [0,1,2]:
			for j in 4-line%2:
				var p=Vector3((j-1.5+line%2*.5)*.17,.624+.115*line,-.815)
				f._pin("stud",p+Vector3.FORWARD*.01,p+Vector3.BACK*.006,.012)
		f._board("trim",Vector3(0,.966,-.86),Vector3(.735,.08,.108),.012)
		f._board("stud",Vector3(0,.918,-.812),Vector3(.702,.014,.015),.003)
		for side in [-1.,1.]:
			f._board("band",Vector3(.308*side,.943,-.802),Vector3(.055,.118,.015),.005)
			f._pin("rivet",Vector3(.308*side,.965,-.805),Vector3(.308*side,.965,-.784),.011)
	else:
		for i in 3:
			f._board(["heart","oak","honey"][i],Vector3(0,.438+i*.147,-.867),Vector3(.739,.138,.065),.014,Vector3(.01*i,0,.009*(i-1)))
			for side in [-1.,1.]:
				f._pin("peg",Vector3(.309*side,.438+.147*i,-.854),Vector3(.309*side,.438+.147*i,-.824),.014)
		f._board("heart",Vector3(0,.824,-.866),Vector3(.733,.05,.082),.013)
		f._board("honey",Vector3(0,.332,.859),Vector3(.71,.041,.084),.009)
