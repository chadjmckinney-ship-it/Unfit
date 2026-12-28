shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// UV is cloth space in metres, continuous over the folds and rolled hems.
uniform vec3 dye : source_color;
uniform vec3 thread : source_color;
uniform int weave;
float hash21(vec2 p) {
	vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float grain(vec2 q) {
	vec2 a=floor(q), b=fract(q);
	b=b*b*(3.-2.*b);
	return mix(mix(hash21(a),hash21(a+vec2(1,0)),b.x),mix(hash21(a+vec2(0,1)),hash21(a+vec2(1)),b.x),b.y);
}
float stripe(float d,float w,float aa) {
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment() {
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec2 p=UV;
	float aa=max(.0005,length(fwidth(p))*.47);
	float fine=1.-smoothstep(.001,.005,aa);
	float fleck=grain(p*382.)-.5;
	float cloud=grain(p*8.)*.48+grain(p*28.)*.32+grain(p*122.)*.2;
	float warp=sin(p.x*1460.)*cos(p.y*1310.)*fine;
	vec3 cloth=dye*(.77+.42*cloud+.13*warp+.21*fleck);
	if (weave==1) {
		// A shingled nap, dark down the spine, with warmer guard hairs.
		vec2 hair=vec2(p.x+.007*sin(12.*p.y+6.*p.x)+.003*grain(p*16.),p.y);
		float fur=grain(hair*vec2(460.,31.))*.54+grain(hair*vec2(185.,9.))*.29+grain(hair*vec2(870.,66.))*.17;
		float flank=smoothstep(.04,.49,abs(p.x)+.078*sin(p.y*13.)+.08*cloud);
		cloth=mix(dye,thread,clamp(.52*flank+.48*cloud+.56*fur-.36,0.,1.))*(.28+1.19*fur+.32*fleck);
		cloth*=.74+.26*flank;
	} else if (weave==2 || weave==3) {
		vec2 grid=vec2(p.x+p.y,p.x-p.y)/.24;
		vec2 dist=abs(fract(grid+.5)-.5);
		float d=min(dist.x,dist.y)*.17;
		float stitch=step(.32,fract(p.x*145.+.5));
		cloth*=.68+.32*smoothstep(0.,.012,d);
		cloth=mix(cloth,thread,.32*stripe(d,.00095,aa)*stitch);
		float hem=min(abs(p.y-.145),abs(p.y-1.096));
		float wave=abs(fract(p.x*10.)-.5)*.049;
		if (weave==2) {
			float border=max(stripe(hem-.036,.003,aa),stripe(hem-.048,.0012,aa));
			border=max(border,stripe(hem-wave,.003,aa));
			cloth=mix(cloth,thread,border*.93);
		}
	} else if (weave==4) {
		float edge=abs(p.y-.065);
		float stitches=stripe(edge,.002,aa)*step(.3,fract(p.x*58.));
		cloth=mix(cloth,thread,stitches);
	} else if (weave==5) {
		float edge=abs(p.y-.103);
		float line=max(stripe(edge-.027,.003,aa),stripe(edge-.019,.001,aa));
		line=max(line,stripe(edge-abs(fract(p.x*13.)-.5)*.028,.002,aa));
		cloth=mix(cloth,thread,line);
	}
	ALBEDO=cloth;
	ROUGHNESS=.95;
	SPECULAR=.14;
}
