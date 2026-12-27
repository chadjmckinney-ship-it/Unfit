shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float light_level=1.;
uniform int deck_count=0;
uniform vec4 decks[64];
uniform vec2 origin_offset;
uniform float reach=45.;
uniform float gust=0.;
uniform float afterglow=0.;
varying vec2 meadow;
#include "res://strider_wave.gdshaderinc"
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 vec2 local=root.xz+origin_offset;
 // A tuft can bend over the paving even with its root outside the wall.
 float clearance=1.14+.55*length(MODEL_MATRIX[0].xyz);
 for(int i=0;i<deck_count;i++){
  vec2 d=local-decks[i].xy;
  vec2 axis=decks[i].zw;
  vec2 deck=abs(vec2(dot(d,vec2(axis.x,-axis.y)),dot(d,axis.yx)));
  if(max(deck.x,deck.y)<clearance){VERTEX.y-=2.;break;}
 }
 meadow=local;
 float f=smoothstep(reach*.68,reach,distance(root,CAMERA_POSITION_WORLD));
 VERTEX.y-=f*1.9;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float wave=sin(local.y*1.7+local.x+TIME*1.85);
 vec3 lean=vec3(.064*wave+.085+gust*(.16+.074*sin(local.y*.61-TIME*3.)),0.,.032*wave);
 lean.xz+=.64*footfall(root.xz);
 VERTEX+=UV.x*(vec4(lean,0.)*MODEL_MATRIX).xyz;
 float warmth=smoothstep(43.,96.,length(local))*smoothstep(-.65,.78,sin(.13*local.x)+cos(.086*local.y));
 COLOR.rgb*=mix(vec3(1.),vec3(1.66,1.07,.6),warmth);
 COLOR.rgb*=.86+.23*sin(dot(local,vec2(.53,.37)));
}
void fragment(){
 float patch=sin(meadow.x*.71+sin(meadow.y*.5))+cos(meadow.y*.79+meadow.x*.23);
 ALBEDO=COLOR.rgb;
 BACKLIGHT=COLOR.rgb*.58;
 EMISSION=COLOR.rgb*(.038+.044*light_level)+vec3(.045,.83,.64)*afterglow*smoothstep(1.18,1.96,patch)*COLOR.g;
 ROUGHNESS=.85;
}
