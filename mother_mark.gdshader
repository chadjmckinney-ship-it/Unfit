shader_type spatial;
// Where one of Old Mother Cap's pods is coming down. UV.x is how far out from the middle. It fills inward as it falls.
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,blend_add;
uniform float fill=0.;
void vertex(){
	vec4 v=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	v.xyz*=.987;
	POSITION=PROJECTION_MATRIX*v;
}
void fragment(){
	float r=UV.x;
	float edge=smoothstep(.90,.95,r)*(1.-smoothstep(.985,1.,r));
	float dash=.72+.28*step(.5,fract(UV.y*13.+TIME*.5));
	// A second ring closes on the middle. When it gets there, so does the pod
	float in_=exp(-pow((r-(1.-fill))/.035,2.));
	float haze=smoothstep(.35,1.,r)*(1.-smoothstep(.985,1.,r));
	ALBEDO=vec3(1.,.48,.07)*(edge*dash*.80+in_*(.25+.55*fill)+haze*(.015+.035*fill));
	ALPHA=smoothstep(0.,.10,fill);
}
