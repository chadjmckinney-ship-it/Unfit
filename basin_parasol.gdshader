shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform float wet;
#include "res://strider_wave.gdshaderinc"
void vertex(){
 vec2 shake=footfall(MODEL_MATRIX[3].xz);
 VERTEX.y+=.11*(shake.x+shake.y)*smoothstep(.1,1.,UV.y);
}
void fragment(){
 float t=UV.y;
 float a=UV.x*6.283185;
 vec2 p=vec2(cos(a),sin(a))*t;
 float flesh=texture(strata,p*.47).r;
 float ripple=.21*sin(a*6.+t*4.)+.16*flesh+.18*t;
 float ray=a*8.+ripple*3.;
 float rib=abs(sin(ray));
 float branch=abs(sin(3.*ray+1.35*sin(t*5.+ray)+flesh*.58));
 float lace=abs(sin(17.*ray+8.*sin(t*11.+2.*ray)+t*120.));
 float vein=(1.-smoothstep(.027,.158+min(.14,fwidth(rib)*.5),rib))*.94+(1.-smoothstep(.02,.21,branch))*.27;
 float edge=smoothstep(.955,1.,t);
 float skin=texture(strata,p*2.2).r;
 float folds=.5+.5*cos(ray*4.+t*1.2+flesh);
 float detail=flesh*.46+skin*.24+rib*.12+lace*.08+.18*folds;
 NORMAL=normalize(NORMAL-vec3(dFdx(detail),dFdy(detail),0.)*.55);
 vec3 tissue=mix(vec3(.098,.004,.024),vec3(.71,.043,.071),smoothstep(.26,.88,detail));
 float glow=vein*(.097+pow(1.-t,2.)*1.95)+.13*edge;
 vec3 gold=vec3(1.,.302,.044);
 ALBEDO=mix(tissue,gold,min(.87,glow))*COLOR.rgb;
 ROUGHNESS=.64-wet*.33;
 BACKLIGHT=tissue*.78;
 EMISSION=tissue*.09+gold*glow*.89;
 if(UV2.x>.5){
  ALBEDO=vec3(.38,.092,.051);
  float light=smoothstep(.28,.94,UV2.y);
  float rim=pow(1.-abs(dot(VIEW,NORMAL)),1.6);
  ALBEDO*=.14+.45*light;
  EMISSION=mix(vec3(.009,.003,.002),vec3(2.3,.94,.125),light*(1.-rim*.85));
 }
}
