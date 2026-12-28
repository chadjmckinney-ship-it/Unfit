shader_type spatial;
// Where the Stormback's bolt, or his foot, is coming down. A flat plate two units across. It fills inward until it lands.
// Violet where it is coming for you. Pale blue where a rod is going to take it.
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,blend_add;
uniform float fill=0.;
uniform float safe=0.;
void vertex(){
	vec4 v=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	v.xyz*=.987;
	POSITION=PROJECTION_MATRIX*v;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float r=length(q);
	float a=atan(q.y,q.x)/6.2832;
	float edge=smoothstep(.88,.93,r)*(1.-smoothstep(.97,1.,r));
	float dash=.68+.32*step(.5,fract(a*14.+TIME*.6));
	// A second ring closes on the middle. When it gets there, so does the bolt
	float in_=exp(-pow((r-(1.-fill))/.04,2.));
	float haze=smoothstep(.3,1.,r)*(1.-smoothstep(.97,1.,r));
	// Forks running in from the rim, jumping about
	float beat=floor(TIME*17.);
	float spoke=step(.965,fract(sin(floor(a*40.)*12.9898+beat*7.31)*43758.5453))*smoothstep(1.-fill,1.,r)*(1.-smoothstep(.93,1.,r));
	vec3 tone=mix(vec3(.72,.46,1.),vec3(.50,.90,1.),safe);
	ALBEDO=tone*(edge*dash*.9+in_*(.3+.7*fill)+haze*(.02+.06*fill)+spoke*.5*(1.-safe));
	ALPHA=smoothstep(0.,.08,fill)*step(r,1.);
}
