shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
#include "res://cinder_release.gdshaderinc"
uniform vec4 caps[12];
uniform vec4 branches[12];
uniform vec4 weather;
uniform vec3 observer;
uniform float calm;
varying vec4 pollen;

void vertex(){
 vec4 seed=INSTANCE_CUSTOM;
 float t=weather.w;
 float night=weather.x;
 float phase=fract(seed.z+t*(.16+.05*seed.w));
 vec3 offset;
 float strength;
 vec3 gold=vec3(3.8,1.65,.24);
 vec3 color=gold;
 if(INSTANCE_ID%2==0){
  int index=(INSTANCE_ID/2)%12;
  vec4 cap=caps[index];
  if(night<.5 && branches[index].w>0. && seed.y<.78) cap=branches[index];
  float a=floor(seed.x*3.)*2.094+sin(cap.x)*2.+.15*seed.w;
  vec3 dir=vec3(cos(a),0.,sin(a));
  vec3 wind=vec3(6.,-6.,2.);
  vec3 eddy=vec3(sin(t+seed.x*61.),sin(phase*5.+a+t*.61),cos(t*.42+seed.x*44.));
  offset=cap.xyz-observer+cap.w*(dir*(2.5+seed.y*3.2)+wind*phase+eddy*(.13+phase*1.23));
  if(night<.5){
   offset=release_point(cap,floor(seed.x*3.),phase)-observer;
   offset+=cap.w*(eddy*(.07+phase*.58)+dir*(seed.y-.5)*.56);
   color=vec3(6.,2.87,.46);
  }
  strength=weather.z*1.48*step(.1,cap.w)*smoothstep(0.,.12,phase)*(1.-smoothstep(.54,1.,phase));
 }else{
  float drift=t*(.8+seed.w*.81);
  offset.xz=mod(seed.xy*38.+vec2(drift,drift*.31)-observer.xz+19.,38.)-19.;
  offset.y=.32+seed.z*seed.z*10.+.55*sin(seed.y*23.+t*.91);
  offset+=vec3(.6*sin(seed.w*61.+t),.43*sin(seed.x*32.+t*.52),.42*cos(t*.95+seed.z*65.));
  strength=max(weather.y,calm*.88);
  if(night>.1) color=mix(gold,seed.w<.2?vec3(1.2,.4,3.8):vec3(.14,2.5,3.2),night*step(seed.w,.71));
 }
 float d=length(offset);
 float size=mix(.041,.104,seed.w)*mix(1.25,.78,weather.z);
 if(night<.5) size*=INSTANCE_ID%2==0?.82:.32;
 float fade=smoothstep(1.,2.85,d)*(1.-smoothstep(12.,19.,d));
 float beat=.59+.41*sin(t*(1.+seed.w)+seed.z*198.);
 pollen=vec4(color,fade*strength*beat);
 vec3 p=MODEL_MATRIX[3].xyz+offset;
 p+=(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y)*size;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float d=dot(q,q);
 ALBEDO=pollen.rgb;
 ALPHA=pollen.a*(.82*exp(-d*16.)+.18*exp(-d*3.5));
}
