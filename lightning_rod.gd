extends RefCounted
# A lightning rod: a stone footing, an iron mast and a crown of prongs, with a strap to carry what it catches into the ground.
# The Stormback's bolt goes to the nearest one standing within reach of him, and not to you. See stormback.gd.
# Its cost is a stand-in. The Fired set will ask iron and tile for it once those exist.
const ID="lightning_rod"
# Where the bolt lands on it, above its foot
const CROWN=Vector3(0.,4.62,0.)

static func build(b,parent,ghost):
	b._pbox(parent,Vector3(0,.11,0),Vector3(.78,.22,.78),"stone_dark")
	b._pcyl(parent,Vector3(0,.36,0),.24,.31,.28,"stone_mid",8)
	b._pcyl(parent,Vector3(0,.55,0),.15,.17,.12,"alloy_dark",8)
	# The mast, in three lengths with a collar at each joint
	b._pcyl(parent,Vector3(0,1.25,0),.070,.085,1.30,"alloy_mid",8)
	b._pcyl(parent,Vector3(0,2.50,0),.056,.070,1.22,"alloy_mid",8)
	b._pcyl(parent,Vector3(0,3.62,0),.040,.056,1.04,"alloy_mid",8)
	for h in [1.90,3.11]: b._pcyl(parent,Vector3(0,h,0),.105,.105,.07,"alloy_dark",8)
	# Braces off the footing
	for i in 4:
		var out=Vector3(.33,0,0).rotated(Vector3.UP,PI*.25+i*PI*.5)
		b._prod(parent,out+Vector3.UP*.22,Vector3(out.x*.18,1.42,out.z*.18),.022,"alloy_dark")
		b._pbox(parent,out+Vector3.UP*.235,Vector3(.11,.03,.11),"alloy_dark",Vector3(0,PI*.25+i*PI*.5,0))
	# Glass standing it off the stone, so the charge takes the strap
	for i in 3: b._pcyl(parent,Vector3(0,.68+i*.085,0),.125-i*.012,.135-i*.012,.05,"glass_warm",10)
	# The crown: a spike and three prongs
	b._pcyl(parent,Vector3(0,4.14,0),.085,.085,.05,"brass",8)
	b._pcyl(parent,Vector3(0,4.38,0),.008,.036,.48,"brass",6)
	for i in 3:
		var out=Vector3(.26,0,0).rotated(Vector3.UP,.3+i*TAU/3.)
		b._prod(parent,Vector3(0,4.10,0),out+Vector3.UP*4.34,.016,"brass")
		b._pcyl(parent,out+Vector3.UP*4.42,.004,.016,.16,"brass",5)
	b._porb(parent,Vector3(0,4.19,0),Vector3.ONE*.13,"glow_amber")
	# The strap, down the mast and off to a stake
	b._prod(parent,Vector3(.09,4.05,0),Vector3(.11,.62,0),.012,"bronze")
	b._prod(parent,Vector3(.11,.62,0),Vector3(.58,.05,.10),.012,"bronze")
	b._pcyl(parent,Vector3(.58,.10,.10),.018,.030,.26,"alloy_dark",6)
