shader_type spatial;
render_mode cull_back;
// Vertex red is how far up the crystal, green the middle of a face, alpha its edges.
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
varying flat vec3 facet;

void vertex(){ facet=NORMAL; }
void fragment(){
 float tone=fract(sin(dot(floor(facet*19.),vec3(12.99,78.23,37.72)))*4375.5);
 float cloud=texture(strata,UV*.8).r;
 float fine=texture(strata,UV*2.6+.4).r;
 float facing=clamp(dot(NORMAL,VIEW),0.,1.);
 // Light held inside: strongest low down and through the middle of a face
 float heart=smoothstep(.0,1.,COLOR.g)*.55+.45*(1.-COLOR.r);
 vec3 c=mix(vec3(.004,.13,.24),vec3(.015,.47,.66),clamp(.2+.5*tone+.8*(cloud-.5)+.35*heart*facing,0.,1.));
 c=mix(c,vec3(.13,.78,.97),smoothstep(.55,1.15,heart*(.55+.45*facing)+.6*(fine-.4)+.25*tone));
 // Milky skin where a face turns away or catches the sky
 c=mix(c,vec3(.45,.86,.95),clamp(pow(1.-facing,2.4)*.34+max(facet.y,0.)*tone*.22,0.,.4));
 c=mix(c,vec3(.55,.96,1.),COLOR.a*.34);
 ALBEDO=c*.4;
 EMISSION=c*(.75+.45*heart);
 ROUGHNESS=.1;
 SPECULAR=.8;
}
