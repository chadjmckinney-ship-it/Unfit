shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float light_level = 1.0;
uniform int deck_count = 0;
uniform vec4 decks[64];
uniform float gust=0.;
uniform float afterglow=0.;
varying vec2 meadow;
void vertex(){
	for(int i = 0; i < 64; i++){
		if(i >= deck_count) break;
		vec2 d = VERTEX.xz - decks[i].xy;
		float h = decks[i].z;
		vec2 loc = mat2(vec2(cos(h), sin(h)), vec2(-sin(h), cos(h))) * d;
		if(max(abs(loc.x), abs(loc.y)) < decks[i].w){
			VERTEX.y -= 1.0;
			break;
		}
	}
	meadow=VERTEX.xz;
 float tip=smoothstep(.18,.53,COLOR.g);
 VERTEX.x+=tip*(.038*sin(VERTEX.z*1.4+VERTEX.x+TIME*1.8)+gust*(.15+.08*sin(VERTEX.z*.56-TIME*3.)));
}
void fragment(){
	ALBEDO = COLOR.rgb * mix(vec3(0.035, 0.075, 0.24), vec3(0.46, 0.67, 0.65), light_level);

 float patch=sin(meadow.x*.71+sin(meadow.y*.5))+cos(meadow.y*.79+meadow.x*.23);
 ALBEDO+=vec3(.045,.83,.64)*afterglow*smoothstep(1.18,1.96,patch)*COLOR.g;
}
