shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://landing_relief.gdshaderinc"
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform float daylight=1.;
varying float variation;
uniform float cut_y=-100.;
varying float local_y;

void vertex(){
 local_y=VERTEX.y;
 variation=fract(dot(MODEL_MATRIX[0].xyz,vec3(.37,.43,.62)));
 if(UV2.x>3.5){
  VERTEX.x+=.04*max(VERTEX.y,0.)*sin(TIME*1.17+variation*6.283);
 }
}

void fragment(){
 if(local_y<cut_y) discard;
 float garden=UV2.y;
 float type=UV2.x;
 float t=UV.y;
 float a=UV.x*6.283185;
 float value=COLOR.r*(.84+.32*variation);
 float near=1.-smoothstep(16.,63.,length(VERTEX));
 vec3 light=vec3(0.);
 vec3 base;
 ROUGHNESS=.72;
 if(type<.5){
  vec2 p=vec2(UV.x*2.1+.053*sin(t*1.6+a*3.),t*.24);
  vec3 bark=surface_detail(p,VERTEX,NORMAL,.84*near);
  float ripple=texture(strata,p*vec2(2.4,.48)).r;
  float flutes=sin(a*14.+ripple*11.+t*.48)*.5+.5;
  vec3 wood=mix(vec3(.052,.023,.034),vec3(.255,.107,.076),flutes);
  wood=mix(wood,mix(vec3(.23,.092,.129),vec3(.65,.442,.43),flutes),garden);
  float cracks=smoothstep(.25,.79,texture(strata,p*vec2(4.,1.12)).r);
  base=wood*(.31+dot(bark,vec3(2.6,2.4,2.2))+ripple*.48)*(.61+.73*cracks);
  base=mix(base,vec3(.076,.105,.031)*(.45+cracks),smoothstep(.61,.86,ripple)*(1.-smoothstep(1.4,4.,t)));
 }else if(type>2.5 && type<3.5){
  float edge=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),2.);
  base=vec3(.88,.296,.021);
  light=vec3(1.75,.47,.023)*(.52+1.1*edge)+vec3(.53,.35,.061)*smoothstep(.93,1.,abs(NORMAL.y));
  ROUGHNESS=.14;
 }else{
  vec2 q=vec2(cos(a),sin(a))*t;
  float tissue=texture(strata,q*1.18).r;
  float grain=texture(strata,q*4.).r;
  float rib=a*101.+3.*sin(7.*a+t*3.)+t*5.+tissue*1.6+sin(a*22.-t*5.);
  float striation=sin(a*57.+tissue*6.+t*3.)*.24+sin(a*17.-t*2.)*.19;
  float f=clamp(1.-fwidth(rib)*.22,0.,1.);
  float fold=.5+.5*sin(rib);
  float filament=.5+.5*sin(rib*2.06+6.*sin(a*5.)+tissue*4.);
  float gill=mix(.28,pow(fold,2.6)*.84+.18*filament,f)*(.91+.6*striation);
  float edge=smoothstep(.88,1.,t);
  if(type<1.7 || (type>3.5 && type<4.5)){
   vec3 ember=mix(vec3(.073,.003,.008),vec3(.67,.059,.007),gill);
   vec3 pearl=mix(vec3(.065,.024,.066),vec3(.49,.238,.32),gill);
   if(type>3.5) pearl=mix(vec3(.016,.21,.25),vec3(.234,.85,.85),gill);
   base=mix(ember,pearl,garden);
   light=mix(vec3(1.43,.18,.008)*(.068+gill*.92),vec3(.046,.026,.063)+vec3(.077,.51,.61)*edge,garden);
   if(type>3.5) light+=mix(vec3(.68,.45,.072),vec3(.02,.35,.37),smoothstep(.17,.76,t));
   float veins=.49+.34*sin(a*4.+t*2.+variation*13.)+.15*sin(a*11.+grain*3.);
   light*=(.11+.89*daylight)*(.11+1.08*tissue*tissue+1.09*veins)*(.45+.62*t);
   if(type<1.7) light*=mix(vec3(1.,.29,.24),vec3(1.),max(garden,veins));
   BACKLIGHT=base*.17;
  }else{
   base=mix(vec3(.43,.012,.018),vec3(.242,.018,.064),garden);
   if(type>4.5) base=vec3(.56,.17,.31);
   base*=.29+1.33*tissue+.37*grain+.13*gill;
   light=base*(.14+.23*edge);
   ROUGHNESS=.46;
  }
  base*=.49+.65*grain+.23*tissue;
 }
 ALBEDO=base*value;
 EMISSION=light*value;
}
