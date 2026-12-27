shader_type spatial;
render_mode cull_disabled;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
varying vec3 stone;
void vertex(){ stone=VERTEX; }
void fragment(){
 vec2 p=vec2(stone.x+.55*stone.z,stone.y+.18*stone.x-.36*stone.z);
 float folds=texture(strata,p*.78).r;
 float dust=texture(strata,p*4.2).r;
 float pores=texture(strata,p*12.).r;
 float crust=smoothstep(.44,.79,folds*.65+dust*.35);
 float band=abs(fract(p.y*2.6+.53*folds+.17*dust)-.5);
 float seam=(1.-smoothstep(.0,.056+min(.04,fwidth(band)),band))*smoothstep(.42,.74,folds);
 vec3 rock=mix(vec3(.017,.014,.027),vec3(.098,.096,.132),crust);
 rock*=.51+.69*pores+.27*sin(stone.y*80.+folds*26.);
 ALBEDO=mix(rock,vec3(.43,.226,.114),seam*.73);
 ROUGHNESS=.62+pores*.26;
 SPECULAR=.26;
}
