shader_type spatial;
render_mode cull_disabled;
uniform float wet=0.;
varying vec3 wp;
void vertex(){
 wp=VERTEX;
}
void fragment(){
 vec2 p=wp.xz;
 float ripple=sin(p.x*.75+p.y*.56+sin(p.x*.4)*2.)*sin(p.y*.86+cos(p.x*.26));
 float grain=fract(sin(dot(floor(p*5.),vec2(32.75,29.387)))*4792.);
 float blend=smoothstep(54.,76.,max(abs(p.x),abs(p.y)));
 vec3 ground=clamp(COLOR.rgb,vec3(0.),vec3(1.));
 ALBEDO=mix(ground,pow(ground,vec3(1.85)),blend)*(.91+.14*ripple+.15*grain);
 ALBEDO*=1.-wet*.28;
 ROUGHNESS=1.-wet*(.54+.18*grain);
}
