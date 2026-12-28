shader_type spatial;
// Ground split open by a very large foot. UV.x is how far from the foot, UV.y goes -1 to 1 across the split.
render_mode cull_disabled,depth_draw_never,shadows_disabled;
uniform float reach=0.;
uniform float hot=1.;
uniform float left=1.;
void vertex(){
	// A hair nearer to you than the turf it lies on, or it flickers
	vec4 v=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	v.xyz*=.988;
	POSITION=PROJECTION_MATRIX*v;
}
void fragment(){
	float side=abs(UV.y);
	float core=1.-smoothstep(.0,.62,side);
	float near=1.-smoothstep(.4,2.8,UV.x);
	ALBEDO=mix(vec3(.055,.040,.032),vec3(.012,.008,.007),core);
	ROUGHNESS=.95;
	EMISSION=vec3(1.,.27,.015)*core*core*core*hot*(.25+.75*near)*1.25;
	ALPHA=(1.-smoothstep(.55,1.,side))*(1.-smoothstep(reach-.25,reach,UV.x))*left*.94;
}
