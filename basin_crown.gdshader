shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color;
uniform float glow;
uniform float gust;
uniform float wet;
void vertex(){
 vec3 pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float sway=.22*gust*(1.+sin(pt.x*.21+pt.z*.18+TIME*1.89));
 VERTEX+=(vec4(sway,0.,0.,0.)*MODEL_MATRIX).xyz/max(.32,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
}
void fragment(){
 float rib=abs(UV.y-.5);
 float veins=pow(abs(cos(43.*(UV.x-rib*.49))),13.);
 float stripe=1.-smoothstep(.008,.047,rib);
 float lip=smoothstep(.41,.5,rib);
 float tip=step(.25,glow);
 vec3 skin=mix(tint.rgb,vec3(.055,.53,.46),UV.x*(1.-tip)*.93);
 ALBEDO=skin*(.79+.21*veins)+vec3(.12,.31,.17)*stripe;
 EMISSION=skin*(glow+(.22*veins+.39*stripe+.54*lip)*(1.-tip))*(1.+wet*.58);
 BACKLIGHT=skin*.35;
 ROUGHNESS=.84-wet*.45;
}
