shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
uniform float light_level=1.;
uniform int deck_count=0;
uniform vec4 decks[64];
uniform float reach;
uniform vec2 origin_offset;
uniform float gust=0.;
uniform float afterglow=0.;
varying vec2 meadow;
#include "res://strider_wave.gdshaderinc"
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 p.xz+=origin_offset;
 for(int i=0;i<deck_count;i++){
  vec2 d=p.xz-decks[i].xy;
  if(dot(d,d)<2.4){VERTEX.y-=1.5;break;}
 }
 float sway=sin(p.z*.7+p.x*.3+TIME*1.65);
 meadow=p.xz;
 vec3 lean=vec3(gust*(.32+.15*sin(p.z*.63-TIME*3.)),0.,0.);
 lean.xz+=.57*footfall(root.xz);
 VERTEX+=max(0.,VERTEX.y)*((vec4(lean,0.)*MODEL_MATRIX).xyz+vec3(.24*sway,0.,0.));
 float dist=distance(root,CAMERA_POSITION_WORLD);
 float scale=smoothstep(.54*reach,.95*reach,dist)*(1.-smoothstep(1.52*reach,2.15*reach,dist));
 VERTEX.y-=1.18*(1.-scale);
 float warmth=smoothstep(-.65,.78,sin(.13*p.x)+cos(.086*p.z));
 COLOR.rgb*=mix(vec3(.75,.76,.94),vec3(1.15,.84,.53),warmth);
}
void fragment(){
 ALBEDO=COLOR.rgb;
 BACKLIGHT=COLOR.rgb*.48;
 EMISSION=COLOR.rgb*(.04+.07*light_level);

 float patch=sin(meadow.x*.71+sin(meadow.y*.5))+cos(meadow.y*.79+meadow.x*.23);
 EMISSION+=vec3(.045,.83,.64)*afterglow*smoothstep(1.18,1.96,patch)*COLOR.g;
}
