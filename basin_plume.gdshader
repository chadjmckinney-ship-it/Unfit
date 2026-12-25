shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform bool flame;
uniform float gust;
uniform float rain;
uniform float sunlight=1.;
varying float age;
varying float salt;
void vertex(){
 salt=INSTANCE_CUSTOM.y;
 age=fract(TIME*(flame?1.18:.146)+INSTANCE_CUSTOM.x);
 vec3 center=MODEL_MATRIX[3].xyz;
 float q=age*age;
 float phi=salt*58.+age*3.;
 if(flame){
  center.y+=age*(1.1+.66*salt);
  center.x+=q*gust*.57+.11*sin(phi);
 }else{
  center+=vec3(q*(2.7+gust*5.)+.43*age*sin(phi),age*9.7,-q*4.1+age*.49*cos(phi));
 }
 vec2 size=flame?vec2(.74,1.3)*(1.-age*.59):vec2(1.35+age*3.8);
 vec3 p=center+INV_VIEW_MATRIX[0].xyz*VERTEX.x*size.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y*size.y;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
 vec2 p=UV-.5;
 vec2 offset=vec2(salt*3.,salt+TIME*.07);
 float turbulence=texture(strata,p*.25+offset).r;
 float curl=texture(strata,p*.57+offset+vec2(.0,TIME*.1)).r;
 float fuzz=texture(strata,p*1.48+offset).r;
 float plume=.9-2.4*length(p)+.82*(turbulence-.5)+.58*(curl-.5)+.32*(fuzz-.5);
 float fade=smoothstep(.0,.14,age)*(1.-smoothstep(.49,1.,age));
 if(flame){
  float core=clamp(plume+.34-.79*age,0.,1.);
  ALBEDO=mix(vec3(1.88,.11,.004),vec3(3.6,2.1,.36),core*core);
  ALPHA=smoothstep(.0,.43,plume)*fade*(.93-.34*rain);
 }else{
  ALBEDO=mix(vec3(.032,.027,.035),vec3(.24,.235,.25),.43*age+.36*(1.-curl)+.18*(1.-plume))*(.11+.89*sunlight);
  ALPHA=smoothstep(.0,.79,plume)*fade*.63;
 }
}
