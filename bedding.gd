extends RefCounted

const CLOTH=preload("res://bedding.gdshader")
var kit
var dressed=false

func fabric(key,color,thread,kind):
	if kit.finishes.has(key): return
	var mat=ShaderMaterial.new()
	mat.shader=CLOTH
	mat.set_shader_parameter("dye",Color(color))
	mat.set_shader_parameter("thread",Color(thread))
	mat.set_shader_parameter("weave",kind)
	kit.finishes[key]=mat

# Each point is shared across the adjacent panels, including the vertical
# drops. Calculate normals here so the piping can use the very same path.
func patch(key,nx,nz,point,uv_scale,uv_offset=Vector2.ZERO):
	var pts=PackedVector3Array()
	var uv=PackedVector2Array()
	var stride=nx+1
	for j in nz+1:
		for i in nx+1:
			var t=Vector2(float(i)/nx,float(j)/nz)
			pts.append(point.call(t.x,t.y))
			uv.append(t*uv_scale+uv_offset)
	var normals=PackedVector3Array()
	for j in nz+1:
		for i in nx+1:
			var k=j*stride+i
			var dx=pts[k+int(i<nx)]-pts[k-int(i>0)]
			var dz=pts[k+stride*int(j<nz)]-pts[k-stride*int(j>0)]
			normals.append(dz.cross(dx).normalized())
	var st=kit._surface(key)
	for j in nz:
		for i in nx:
			var start=j*stride+i
			for offset in [0,1,stride,1,stride+1,stride]:
				var k=start+offset
				st.set_normal(normals[k])
				st.set_uv(uv[k])
				st.add_vertex(pts[k])

# A continuous cord instead of overlapping dowels for seams on the upholstery.
func piping(key,path,radius):
	var st=kit._surface(key)
	var last=[]
	for i in path.size():
		var p=path[i]
		var tangent=path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]
		tangent=tangent.normalized()
		var axis=tangent.cross(Vector3.UP)
		if axis.length_squared()<.03: axis=tangent.cross(Vector3.RIGHT)
		axis=axis.normalized()
		var ring=[]
		for j in 6:
			var n=axis.rotated(tangent,j*TAU/6.)
			ring.append([p+n*radius,n])
		if i:
			for j in 6:
				var next=(j+1)%6
				for v in [last[j],ring[j],last[next],last[next],ring[j],ring[next]]:
					st.set_normal(v[1])
					st.set_uv(Vector2(v[0].x,v[0].z))
					st.set_uv2(Vector2.ZERO)
					st.add_vertex(v[0])
		last=ring

func pillow(center,width,depth,thick,angle,case_key,seam_key):
	var pose=Transform3D(Basis.from_euler(angle),center)
	var skin=func(u,v,side):
		var x=2.*u-1.
		var z=2.*v-1.
		var inside=maxf(0.,(1.-x*x)*(1.-z*z))
		var fullness=pow(inside,.48)
		var crease=.004*sin(23.*x+z*5.)*z*z+.003*sin(22.*z+3.*x)*x*x
		var height=side*(thick*fullness+.004)+crease-.017*inside*inside
		return pose*Vector3(x*width*(.49+.025*z*z),height,z*depth*(.49+.025*x*x))
	for side in [-1.,1.]:
		patch(case_key,24,12,skin.bind(side),Vector2(width,depth))
	var edge=[]
	for segment in 4:
		for j in 16:
			var t=j/16.
			var uv=[Vector2(t,0),Vector2(1,t),Vector2(1.-t,1),Vector2(0,1.-t)][segment]
			edge.append(skin.call(uv.x,uv.y,1.)-pose.basis.y*.004)
	edge.append(edge[0])
	piping(seam_key,edge,.005)

# Distance along the fabric measured from its centre. Above the roll the
# cloth lies flat. Beyond the roll it falls down the side of the mattress.
func drape(d,flat,r):
	var angle=clampf((absf(d)-flat)/r,0.,PI*.5)
	return Vector2(signf(d)*(minf(absf(d),flat)+r*sin(angle)),r*(1.-cos(angle))+maxf(0.,absf(d)-flat-PI*.5*r))

func cover(u,v):
	var x=(u-.5)*1.126
	var z=v*1.45
	var top=-.462+.019*sin(6.7*x+.9)
	var side=drape(x,.365,.077)
	var end=drape(z,.742-top,.08)
	var hang=side.y
	var drop=end.y
	var edge=smoothstep(.35,.56,absf(x))
	var at_foot=smoothstep(1.12,1.44,z)
	var px=side.x+signf(x)*edge*(.004*sin(19.*z+x)+.002*sin(36.*z+3.*x))
	var pz=top+end.x+at_foot*.004*cos(x*29.)
	var y=.493 if dressed else .477
	y-=maxf(hang,drop)+.28*minf(hang,drop)
	y+=.016*cos(4.*x)+.005*sin(10.*z+7.*x)+.004*sin(25.*x-4.*z)
	y+=edge*(.015*sin(9.*z+6.*x)+.021*sin(14.*z+4.*x))
	if dressed:
		var s=absf(sin(PI*(x+z)/.24)*sin(PI*(x-z)/.24))
		y+=.031*pow(s,.58)*(1.-.75*edge)
	else:
		y+=.01*sin(19.*z+7.*x)+.006*cos(12.*x+7.*z)
	# Keep the hem outside the mattress and above the foot rail.
	var lip=.365 if dressed else .342
	y=maxf(y,lip+.015+edge*.013*sin(14.*z+3.*x))
	return Vector3(px,y,pz)

func throw_hide(u,v):
	var x=.565*(2.*u-1.)
	var z=v*1.13
	var ragged=.016*sin(x*45.)+.008*cos(x*94.)+.018*sin(12.*x)
	var lobe=.042*sin(z*12.+signf(x))+.018*sin(27.*z+x)+.008*cos(z*65.)
	var p=cover(.5+x*(1.+lobe*1.9)/1.214,(z+.118+ragged+.076*x)/1.45)
	var fold=.022*exp(-pow((z-.24+.13*x)/.07,2.))+.015*exp(-pow((z-.85-.21*x)/.05,2.))
	p.y+=.029+fold+.006*sin(17.*x+18.*z)+.003*cos(41.*x-13.*z)
	p.x+=signf(x)*smoothstep(.34,.47,absf(x))*.007
	return p

func dress(furniture,upgraded):
	kit=furniture
	dressed=upgraded
	fabric("ticking","c4a77b","573824",4)
	fabric("flax","c1aa87","84684d",0)
	fabric("felt","9b4932","ecc38a",5)
	fabric("buff","462718","b57644",1)
	fabric("ocean","17424a","edbc71",2)
	fabric("suede","623b31","e9b76c",3)
	fabric("saffron","b56632","f9d99a",5)
	fabric("ivory","d4bd98","e4b677",0)
	var mattress_y=.367 if dressed else .345
	kit._board("ticking",Vector3(0,mattress_y,-.024),Vector3(.842,.211,1.65),.084)
	for level in [-.061,.061]:
		var edge=[]
		for j in 57:
			var angle=j*TAU/56.
			var x=cos(angle)
			var z=sin(angle)
			edge.append(Vector3(.416*signf(x)*pow(absf(x),.115),mattress_y+level,-.024+.82*signf(z)*pow(absf(z),.088)))
		piping("cord",edge,.005)
	patch("ocean" if dressed else "felt",56,74,cover,Vector2(1.214,1.45),Vector2(-.607,0))
	for u in [0.,1.]:
		var edge=[]
		for j in 61: edge.append(cover(u,j/60.))
		piping("cord" if dressed else "hide",edge,.007)
	for v in [0.,1.]:
		var edge=[]
		for j in 57: edge.append(cover(j/56.,v))
		piping("cord",edge,.007)
	# A doubled cuff along the top. Roll the surface up and pinch at the two ends.
	var cuff=func(u,v):
		var p=cover(u,v*.071)
		p.y+=.022+.022*sin(PI*v)
		p.z-=.045-.011*sin(13.*u)
		p.x+=signf(u-.5)*smoothstep(.29,.5,absf(u-.5))*.005
		return p
	patch("ivory" if dressed else "flax",44,8,cuff,Vector2(1.21,.103))
	var trim=[]
	for j in 49: trim.append(cuff.call(j/48.,1.))
	piping("cord" if dressed else "hide",trim,.006)
	if dressed:
		pillow(Vector3(0,.628,-.65),.725,.391,.105,Vector3(.53,-.025,0),"ivory","cord")
		pillow(Vector3(.018,.652,-.474),.485,.216,.078,Vector3(.98,.06,.017),"saffron","cord")
	else:
		pillow(Vector3(-.014,.54,-.638),.694,.362,.101,Vector3(.19,.063,-.022),"flax","hide")
		patch("buff",36,42,throw_hide,Vector2(1.13,1.13),Vector2(-.565,0))
		for v in [0.,1.]:
			var edge=[]
			for j in 37: edge.append(throw_hide(j/36.,v))
			piping("hide",edge,.007)
