shader_type spatial;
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
 ALBEDO=tint.rgb;
 EMISSION=tint.rgb*glow*(1.+wet*.58);
 ROUGHNESS=.84-wet*.45;
}
