shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://landing_relief.gdshaderinc"
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform vec4 bloom_state;
uniform float daylight=1.;
varying float variation;
uniform float cut_y=-100.;
varying float local_y;

void vertex(){
 local_y=VERTEX.y;
 variation=fract(dot(MODEL_MATRIX[0].xyz,vec3(.37,.43,.62)));
 if(UV2.x>3.5 && UV2.x<6.5){
  VERTEX.x+=.04*max(VERTEX.y,0.)*sin(TIME*1.17+variation*6.283);
 }
 // Strands and their beads hang from the caps and swing in the wind, further the lower they go
 if(fract(UV2.x)>.1){
  float drop=COLOR.g*8.;
  float me=COLOR.b*6.283+variation*19.;
  float gust=(.62+.38*sin(TIME*.31+variation*6.283))*(1.+1.3*min(1.,bloom_state.x+bloom_state.y));
  VERTEX.xz+=drop*gust*vec2(.075*sin(TIME*1.35+me),.05*sin(TIME*1.03+me*1.7));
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
 if(type>6.5){
  vec2 uv=vec2(a*3.,t*.44);
  float fib=texture(strata,uv).r;
  float hair=texture(strata,uv*vec2(5.,2.)).r;
  float ridge=.5+.5*sin(a*15.+t*3.+fib*6.);
  float value_cut=clamp(.36*ridge+.42*fib+.33*hair,0.,1.);
  base=mix(vec3(.078,.018,.006),vec3(.73,.36,.135),value_cut);
  light=base*.31;
  ROUGHNESS=.93;
 }else if(type<.5){
  vec2 p=vec2(UV.x*2.1+.053*sin(t*1.6+a*3.),t*.24);
  vec3 bark=surface_detail(p,VERTEX,NORMAL,.84*near);
  float ripple=texture(strata,p*vec2(2.4,.48)).r;
  float flutes=sin(a*14.+ripple*11.+t*.48)*.5+.5;
  vec3 wood=mix(vec3(.052,.023,.034),vec3(.255,.107,.076),flutes);
  wood=mix(wood,mix(vec3(.23,.092,.129),vec3(.65,.442,.43),flutes),garden);
  float cracks=smoothstep(.25,.79,texture(strata,p*vec2(4.,1.12)).r);
  base=wood*(.31+dot(bark,vec3(2.6,2.4,2.2))+ripple*.48)*(.61+.73*cracks);
  base=mix(base,vec3(.076,.105,.031)*(.45+cracks),smoothstep(.61,.86,ripple)*(1.-smoothstep(1.4,4.,t)));
  if(near>0. && bloom_state.x+bloom_state.y>.01){
   float sap=abs(sin(a*4.+variation*32.+sin(t*2.)*.33+ripple*1.24));
   float seam=(1.-smoothstep(.018,.11,sap))*smoothstep(.19,.57,cracks+.19*ripple);
   float flow=.5+.5*sin(t*1.3+variation*42.+a*3.+bloom_state.w*.37);
   light+=vec3(2.55,.67,.028)*near*seam*flow*flow*max(bloom_state.x,bloom_state.y);
   float rim=pow(1.-abs(clamp(dot(NORMAL,VIEW),-1.,1.)),3.);
   light+=base*(vec3(.16,.22,.49)+vec3(.39,.83,1.4)*rim)*bloom_state.x;
   light+=base*vec3(.14,.052,.039)*bloom_state.y;
  }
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
   float pulse=.83+.17*sin(bloom_state.w*.74+variation*47.+t*3.);
   vec3 amber=vec3(1.41,.27,.014)*(.036+1.32*gill*gill)*(.52+veins);
   vec3 jewel=mix(vec3(.42,.085,.9),vec3(.025,1.1,1.43),smoothstep(.27,.93,t));
   amber*=mix(.39,1.08,near)*(.58+.7*tissue);
   light+=mix(amber,jewel*(.06+.65*gill+edge*.62),garden)*pulse*(bloom_state.x+bloom_state.y*.48);
   light+=vec3(1.6,.53,.036)*bloom_state.x*edge*gill*(1.-garden);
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
 float day_storm=bloom_state.y*daylight;
 if(type<.5){
  base*=1.-.42*day_storm;
  light*=1.-.33*day_storm;
 }else if(type<1.7){
  float rays=pow(.5+.5*sin(a*202.+t*6.+sin(a*7.+t*4.)*6.),3.);
  light*=mix(vec3(1.),vec3(.51,.37,.12)*(.32+1.38*rays),day_storm);
  base*=1.-.57*day_storm;
 }
 ALBEDO=base*value;
 EMISSION=light*value;
}
