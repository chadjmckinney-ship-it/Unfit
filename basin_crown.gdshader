shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform float glow;
uniform float gust;
uniform float wet;
varying float variety;
varying float drop;

#include "res://strider_wave.gdshaderinc"
void vertex(){
 vec3 center=MODEL_MATRIX[3].xyz;
 float t=glow>.25?clamp(-VERTEX.y+.22,0.,1.):smoothstep(.22,1.,UV.x);
 float sway=t*(.025+.23*gust)*sin(TIME*1.84+center.x*.21+center.z*.18);
 sway+=t*.47*dot(footfall(center.xz),vec2(.76,.66));
 VERTEX.x+=sway/max(.35,length(MODEL_MATRIX[0].xyz));
 VERTEX.y+=sway*.32;
 variety=clamp(.5+.38*sin(center.x*.19+center.z*.11)+.12*cos(center.y*1.36),0.,1.);
 drop=smoothstep(.63,.94,-VERTEX.y);
}

void fragment(){
 float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
 if(glow>.25){
  ALBEDO=mix(vec3(.04,.019,.015),tint.rgb,drop);
  EMISSION=vec3(2.45,.94,.119)*glow*drop*(1.32-rim);
  ROUGHNESS=.4;
 }else{
  float t=UV.x;
  float s=abs(UV.y*2.-1.);
  float grain=texture(strata,UV*vec2(1.28,1.65)).r;
  float fine=texture(strata,UV*vec2(3.1,4.8)).r;
  float rib=1.-smoothstep(.005,.052,s);
  float phase=6.28318*(t*10.-2.25*s+.54*s*s+.19*grain+.093*sin(t*22.));
  float veins=pow(.5+.5*cos(phase),12.)*(1.-smoothstep(.4,3.4,fwidth(phase)));
  float lace=pow(.5+.5*cos(phase*3.+grain*5.),6.)*(1.-smoothstep(.15,1.15,fwidth(phase)));
  float lip=smoothstep(.92,1.,s);
  float relief=.11*cos(phase)+.42*grain+.19*fine+.13*veins;
  NORMAL=normalize(NORMAL-.48*vec3(dFdx(relief),dFdy(relief),0.));
  vec3 edge=mix(vec3(.035,.39,.28),vec3(.14,.46,.69),variety);
  vec3 skin=mix(tint.rgb*.33,edge,smoothstep(.07,1.12,t+.29*s));
  float light=.46*rib+.24*veins+.068*lace+.28*lip;
  ALBEDO=skin*(.32+1.1*relief)+vec3(.24,.45,.28)*light;
  EMISSION=vec3(.12,.77,.68)*light*(.32+.28*wet)+skin*.056;
  BACKLIGHT=skin*.57;
  ROUGHNESS=.71-wet*.43;
 }
}
