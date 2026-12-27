shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// All grain measurements in metres. 0 log, 1 pole, 2 hewn beam (X),
// 3 upright board (Y), 4 split slab (X), 5 assembled loft, 6 hip (X), 7 hip (Z).
uniform int kind = 0;
uniform vec3 heart : source_color;
uniform float contrast = 1.0;
instance uniform vec2 wall_grain = vec2(0.);
instance uniform float timber_seed = 0.;
// Log course height and distances to opening, left corner and right corner.
instance uniform vec4 joinery = vec4(0.);
instance uniform vec3 shelter = vec3(0.);
instance uniform vec2 cut_limits = vec2(-1.,1.);
varying vec3 p;
varying vec3 n;
varying float seed;
varying vec2 uv_wood;

float hash(vec2 p0) {
	vec3 h = fract(p0.xyx * vec3(.1031,.1030,.0973));
	h += dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}

float noise2(vec2 q) {
	vec2 i=floor(q), f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

// The shader sees the same position on a tree across adjacent/reversed panels.
void vertex() {
	p = VERTEX * vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	n = NORMAL;
	seed = timber_seed;
	if (kind==0) {
		uv_wood=vec2(wall_grain.x-p.y*wall_grain.y,p.x+p.z*.12*wall_grain.y);
	} else if (kind==1) {
		uv_wood=vec2(p.y,p.x+p.z*.76);
	} else if (kind==2) {
		uv_wood=vec2(p.x,p.y+p.z*.74);
		if(wall_grain.y!=0.) uv_wood=vec2(wall_grain.x+p.x*wall_grain.y,p.y+p.z*.74*wall_grain.y);
	} else if (kind==3) {
		uv_wood=vec2(p.y,p.x+p.z*.7);
	} else if (kind==4 || kind==6) {
		uv_wood=vec2(p.x,p.z+p.y*.74);
	} else if (kind==7) {
		uv_wood=vec2(p.z,p.x+p.y*.74);
	} else if (kind==5) {
		uv_wood=UV.yx;
		seed=UV2.x;
	} else {
		uv_wood=p.xz;
	}
	// Shallow axe flats and slight changes in girth. The same cut follows
	// the continuous log through corners. Keep the bedding surfaces closed.
	if(kind==0 || kind==1) {
		vec2 section=vec2(p.x,p.z*(kind==0 ? wall_grain.y : 1.));
		float f=noise2(section*21.+seed+uv_wood.x*.41)-.5;
		float g=noise2(vec2(uv_wood.x,seed))-.5;
		VERTEX.xz*=1.+.085*f+.035*g;
		VERTEX.x=clamp(VERTEX.x,cut_limits.x,cut_limits.y);
	}
}

// A tapered split starts at the pith and fades out near the bark.
float check_line(vec2 d, float angle, float radius, float r, float jitter) {
	vec2 dir = vec2(cos(angle),sin(angle));
	float dist = abs(dot(d,vec2(-dir.y,dir.x))+jitter);
	return smoothstep(.004,.03,dot(d,dir))*(1.-smoothstep(.65*radius,radius,r))*(1.-smoothstep(.0005,.0035,dist));
}

vec2 cut(vec2 d,float k) {
	vec2 delta=d-.028*(vec2(hash(vec2(k,3.)),hash(vec2(k,1.)))-.5);
	float r=length(delta);
	float wobble=noise2(d*28.+k)-.5;
	float pores=noise2(d*314.+k);
	float phase=(r+.009*wobble+.002*pores)*510.;
	float rings=sin(phase)*.5+.5;
	float cracks=check_line(delta,k*5.,.16,r,.004*wobble)+check_line(delta,k*5.+2.33,.11,r,.003*wobble)
		+check_line(delta,k*5.-1.74,.086,r,.004*wobble);
	float tone=.86+.27*rings+.23*wobble+.28*(pores-.5)-.78*cracks-.33*(1.-smoothstep(.0,.025,r));
	return vec2(max(.08,tone),tone*.4);
}

vec2 split_wood(vec2 coord,float k) {
	// One possible knot per length of timber. Bend the fibres around it.
	float px=max(length(dFdx(coord)),length(dFdy(coord)));
	float fine=1.-smoothstep(.002,.019,px);
	float medium=1.-smoothstep(.009,.026,px);
	vec2 v=coord+vec2(hash(vec2(k,2.3))*11.,k*.53);
	float cell=floor(v.x/1.52);
	vec2 random=vec2(hash(vec2(cell,k)),hash(vec2(k,cell+13.)));
	vec2 d=vec2(v.x-1.52*(cell+.32+.36*random.x),coord.y-(random.y-.5)*.18);
	float scale=.74+.75*hash(vec2(cell-3.1,k));
	d.y+=.14*d.x*sin(k+cell);
	float burl=step(.39,hash(vec2(cell+8.,k)));
	float envelope=exp(-dot(d*vec2(5.7,13.),d*vec2(5.7,13.)))*burl;
	float wave=noise2(v*vec2(2.4,10.))-.5;
	wave+=.6*(noise2(v*vec2(1.2,4.))-.5);
	float grain=v.y+.028*wave+.006*(noise2(v*vec2(7.,23.))-.5)
		-sign(d.y)*.047*smoothstep(.0,.042,abs(d.y))*envelope;
	vec2 u=vec2(v.x,grain);
	float broad=noise2(u*vec2(1.8,26.));
	float curls=noise2(u*vec2(5.,67.));
	float rough=mix(.5,noise2(u*vec2(23.,227.)),fine);
	float pores=mix(.5,noise2(v*vec2(140.,440.)),fine);
	float growth=sin(grain*375.+broad*11.+rough*1.25)*.5*medium+.5;
	float cleft=smoothstep(.735,.906,noise2(u*vec2(2.7,106.)+17.)+.07*(rough-.5));
	float tone=.99+.56*(broad-.5)+.41*(curls-.5)+.39*(rough-.5)+.28*(pores-.5)+.16*(growth-.5);
	tone-=cleft*.56*medium;
	tone+=.27*(noise2(v*vec2(6.8,29.))-.5);
	// Broken longitudinal checks survive across mid-distance mip levels.
	float split=abs(grain*13.-floor(grain*13.)-.5);
	tone-=.47*(1.-smoothstep(.004,.053,split))*smoothstep(.45,.76,curls)*smoothstep(.34,.53,broad);
	float radius=length(d*vec2(.69,1.))/scale+.012*wave+.005*(pores-.5);
	float knot=(1.-smoothstep(.027,.047,radius))*burl;
	float eye=.11+.39*smoothstep(.004,.021,radius)+.18*sin(radius*555.)+.22*rough;
	tone=mix(tone,eye,knot);
	float height=.15*broad+.21*curls+.18*rough+.08*pores+.075*growth-.25*cleft*medium-.12*knot;
	return vec2(max(.075,tone),height);
}

void fragment() {
	float ao=1.;
	bool end=(kind==0 || kind==1) && abs(n.y)>.98;
	vec2 board=vec2(0.);
	if(end) {
		board=cut(p.xz,seed);
	} else {
		board=split_wood(uv_wood,seed);
	}
	if(kind==0 && !end) {
		float x=joinery.x-p.y;
		float y=joinery.y+p.x;
		// Pinched contact between adjacent logs, plus shade cast by the frame.
		ao*=1.-.63*smoothstep(.112,.215,abs(p.x));
		float jamb=abs(x)-abs(joinery.z);
		if(joinery.z>0.) {
			float dy=max(max(.89-y,y-2.145),0.);
			ao*=.39+.61*smoothstep(0.,.165,length(vec2(max(jamb-.11,0.),dy)));
		} else if(joinery.z<0.) {
			ao*=.37+.63*smoothstep(0.,.16,length(vec2(max(jamb-.13,0.),max(y-2.31,0.))));
		}
		float contact=min(1.+x+4.*(1.-shelter.x),1.-x+4.*(1.-shelter.y));
		ao*=.5+.5*smoothstep(.11,.31,contact);
		ao*=1.-joinery.w*(1.-smoothstep(0.,.68,y))*.35;
		if(shelter.z>0.) ao*=.38+.62*smoothstep(0.,.56,shelter.z-y);
	} else if(kind==1 && joinery.x>0. && !end) {
		// Shade the actual fitted ends and the underside of the header.
		if(joinery.w>0.) {
			float seat=p.y>0. ? joinery.y : joinery.z;
			float edge=joinery.x-abs(p.y)-seat*sqrt(max(0.,.0514-p.z*p.z));
			ao*=.54+.46*smoothstep(.0,.14,edge);
			ao*=.73+.27*smoothstep(-.21,.08,p.x);
		} else {
			ao*=.66+.34*smoothstep(0.,.22,joinery.x-abs(p.y));
		}
	} else if(kind==4) {
		ao*=.57+.43*smoothstep(.0,.117,abs(p.x-.096));
		ao*=.48+.52*smoothstep(.72,.99,abs(n.y));
	} else if(kind==5) {
		ao*=.68+.32*smoothstep(.015,.087,abs(abs(p.x)-.788)+abs(p.y-.25*round(p.y/.25)));
		ao*=.85+.15*smoothstep(.0,.085,abs(abs(p.x)-.34)+abs(p.y+.072));
	}
	float shift=.92+.16*hash(vec2(seed,3.));
	vec3 tint=heart*shift;
	if(end) tint=vec3(.242,.12,.064)*(1.+.36*(hash(vec2(seed,4.))-.5));
	float h=board.y;
	vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
	vec3 a=cross(dp2,NORMAL),b=cross(NORMAL,dp1);
	float det=dot(dp1,a);
	vec3 grad=(dFdx(h)*a+dFdy(h)*b)*sign(det)/max(abs(det),.0000001);
	float filter_width=max(length(dp1),length(dp2));
	float relief=mix(.0006,.0023,1.-smoothstep(.004,.024,filter_width));
	NORMAL=normalize(NORMAL-clamp(grad*relief,vec3(-.28),vec3(.28)));
	ALBEDO=tint*max(.07,1.+(board.x-1.)*contrast)*ao;
	ROUGHNESS=clamp(.99-.18*h,.82,1.);
	SPECULAR=.09;
	AO=ao;
	AO_LIGHT_AFFECT=.35;
}
