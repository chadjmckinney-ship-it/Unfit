shader_type spatial;
// A pod off Old Mother Cap: a leathery puffball, warted on top and puckered shut underneath, splitting along the seams
// with what is packed inside it
varying vec3 spot;
varying float bump;
vec3 hash(vec3 p){
	p=fract(p*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yxz+33.33);
	return fract((p.xxy+p.yxx)*p.zyx);
}
// How near the closest middle is, and how much nearer than the next
vec2 cell(vec3 p){
	vec3 i=floor(p),f=fract(p);
	float a=9.,b=9.;
	for(int x=-1;x<2;x++) for(int y=-1;y<2;y++) for(int z=-1;z<2;z++){
		vec3 g=vec3(float(x),float(y),float(z));
		float d=length(g+hash(i+g)-f);
		if(d<a){ b=a; a=d; } else if(d<b) b=d;
	}
	return vec2(a,b-a);
}
void vertex(){
	vec3 n=normalize(VERTEX);
	float a=atan(n.x,n.z);
	float under=smoothstep(.1,-1.,n.y);
	bump=.030*sin(a*3.+n.y*4.)+.020*sin(n.x*9.+n.z*7.)-.055*under*(.5+.5*sin(a*11.));
	VERTEX*=1.+bump*2.2;
	VERTEX.y*=mix(1.,1.22,step(VERTEX.y,0.));
	spot=VERTEX;
}
void fragment(){
	vec3 n=normalize(spot);
	// Splits that wander, some wide and some hardly there
	vec3 bent=spot+.055*vec3(sin(spot.y*19.+spot.z*7.),sin(spot.z*17.+spot.x*9.),sin(spot.x*21.+spot.y*8.));
	vec2 big=cell(bent*3.5+3.);
	float weak=smoothstep(-.5,.7,sin(spot.x*7.+1.)*sin(spot.y*6.+2.)+.6*sin(spot.z*8.+spot.y*3.));
	vec2 wart=cell(spot*15.+7.);
	float top=smoothstep(-.2,.8,n.y);
	float knob=smoothstep(.42,.12,wart.x)*top;
	float seam=smoothstep(.015+.055*weak,.0,big.y);
	float fray=smoothstep(.22,.0,big.y);
	vec3 skin=mix(vec3(.17,.095,.055),vec3(.55,.41,.27),clamp(.18+.55*top+.55*knob-.3*fray,0.,1.));
	ALBEDO=skin*mix(.45,1.,smoothstep(.0,.30,big.y))*(.8+.4*wart.x);
	ROUGHNESS=.72;
	SPECULAR=.3;
	float beat=.78+.22*sin(TIME*11.+spot.x*4.);
	EMISSION=mix(vec3(1.,.20,.012),vec3(1.,.58,.14),seam)*(seam*(.6+1.7*weak)+.16*fray*weak+.035)*beat;
}
