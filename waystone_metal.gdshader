shader_type spatial;
// Vertex colour is the metal, alpha how exposed it is: eased edges rub bright, hollows hold grime.
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
// How much rust has got into the iron
instance uniform float rust=.38;

void fragment(){
 float n=texture(strata,UV*.83).r;
 float fine=texture(strata,UV*3.1+.37).r;
 vec3 metal=COLOR.rgb;
 float copper=smoothstep(.02,.12,metal.r-metal.b);
 float brass=smoothstep(.06,.1,metal.r-metal.b)*smoothstep(.44,.52,metal.g/max(metal.r,.001));
 vec3 c=metal*(.55+.62*n+.3*fine);
 // Rust in soft patches on iron, verdigris on bronze
 float patch=smoothstep(.5,.68,n*.8+fine*.24);
 c=mix(c,mix(vec3(.12,.052,.026),vec3(.075,.17,.135),copper),patch*mix(rust,.42-.27*brass,copper));
 float rub=smoothstep(.55,1.,COLOR.a)*smoothstep(.25,.62,fine);
 c=mix(c,mix(vec3(.24,.245,.25),vec3(.5,.29,.15),copper),rub*.6);
 // Sound steel shows the scuffs that rust would hide
 float sound=(1.-copper)*clamp(1.-rust/.3,0.,1.);
 float scuff=smoothstep(.55,.74,texture(strata,UV*vec2(.23,2.6)+.11).r)*smoothstep(.45,.62,texture(strata,UV*.6+.7).r);
 c=mix(c,vec3(.15,.158,.17),scuff*sound*.32);
 // Brass rubs up yellow where bronze rubs up red
 c=mix(c,vec3(.42,.29,.14),rub*brass*.6);
 ALBEDO=c;
 METALLIC=mix(.45,.65,rub)+.15*sound;
 ROUGHNESS=clamp(.68-.2*sound-.22*rub+.16*patch-.1*fine,.32,.9);
 SPECULAR=.45;
}
