shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float light_level=1.;
uniform int deck_count=0;
uniform vec4 decks[64];
uniform vec2 origin_offset;
uniform float reach=45.;
uniform vec4 bloom_state;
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
 if(bloom_state.x+bloom_state.y>0.){
  float gap=sin(local.x*1.29+local.y*.8+sin(local.y*2.))+cos(local.y*1.16-local.x*.48);
  VERTEX.y*=1.-.78*max(bloom_state.x,bloom_state.y)*smoothstep(.12,1.31,gap);
 }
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
 ALBEDO=COLOR.rgb*mix(vec3(1.),vec3(.32,.94,.89),bloom_state.y);
 BACKLIGHT=COLOR.rgb*.58;
 EMISSION=COLOR.rgb*(.038+.044*light_level)+vec3(.045,.83,.64)*afterglow*smoothstep(1.18,1.96,patch)*COLOR.g;
 float sheen=smoothstep(.7,1.98,patch)*bloom_state.x;
 EMISSION+=vec3(.005,.166,.18)*sheen*(.5+.5*UV.x)*COLOR.g;
 EMISSION+=vec3(.023,.143,.119)*bloom_state.y*COLOR.g*UV.x;
 EMISSION+=vec3(.68,.34,.06)*bloom_state.z*pow(UV.x,6.)*smoothstep(.28,1.,sin(meadow.x*28.+meadow.y*36.+bloom_state.w*2.));
 float sunshine=bloom_state.y*light_level;
 float glints=smoothstep(.52,1.69,patch+.34*sin(meadow.y*.97));
 ALBEDO*=mix(vec3(1.),vec3(.28,.42,.44),sunshine);
 BACKLIGHT*=1.-.64*sunshine;
 EMISSION*=1.-.57*sunshine;
 EMISSION+=vec3(.004,.196,.16)*sunshine*COLOR.g*UV.x;
 EMISSION+=vec3(.69,.52,.091)*pow(max(0.,UV.x),4.)*glints*sunshine*COLOR.g;
 float fern=smoothstep(.035,.14,COLOR.g-COLOR.b);
 EMISSION+=vec3(.35,.26,.055)*fern*sunshine*UV.x*UV.x;
 ROUGHNESS=.85;
}
