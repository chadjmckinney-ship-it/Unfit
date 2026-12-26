shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform int kind;
uniform float spores=0.;
uniform vec4 climate;
varying vec4 tone;

void vertex(){
 vec4 seed=INSTANCE_CUSTOM;
 vec3 center=MODEL_MATRIX[3].xyz;
 float t=climate.w;
 float light=climate.z;
 float wind=climate.y;
 float active=smoothstep(seed.x-.06,seed.x+.06,climate.x);
 float dist=length((center-CAMERA_POSITION_WORLD).xz);
 vec2 shape=VERTEX.xy;
 vec3 dx=INV_VIEW_MATRIX[0].xyz;
 vec3 dy=INV_VIEW_MATRIX[1].xyz;
 float age=fract(seed.y+t*(1.23+seed.z*.38));
 if(kind==0){
  float h=(1.-age)*11.;
  vec3 slope=vec3(-wind*.19,1.,.045*wind);
  center+=slope*(h+shape.y*(.23+seed.z*.28))+dx*shape.x*.022;
  tone=vec4(mix(vec3(.34,.54,.8),vec3(.73,.88,.99),light),.38*active*smoothstep(0.,.07,age)*smoothstep(0.,.35,h));
 }else if(kind==1){
  float life=min(age*5.,1.);
  center.y+=.026+.069*sin(life*3.14159);
  center+=(dx*shape.x+dy*shape.y*.28)*(.064+.14*life);
  tone=vec4(.68,.9,1.,active*(1.-life)*.62);
 }else if(kind==2){
  float beat=t*.8+seed.w*38.;
  center+=vec3(sin(beat)*.42,1.48+sin(beat*.63)*.36+seed.z*1.7,cos(beat*.72)*.35);
  center+=spores*vec3(.84*sin(t*.56+seed.x*2.),.46*sin(beat*.42),.52*cos(beat*.71));
  center+=(dx*shape.x+dy*shape.y)*(.038+.067*seed.z)*(1.-.35*spores);
  tone=vec4(mix(vec3(.19,1.9,1.44),vec3(2.3,1.34,.28),seed.y),active*(.54+.43*sin(beat*2.)));
  tone.rgb=mix(tone.rgb,vec3(3.4,1.82,.26),spores);
 }else{
  float u=fract(t*.32+seed.y);
  center+=vec3((u-.5)*wind*7.,.25+seed.z*1.6+.45*sin(u*6.28),.3*cos(t*3.+seed.w));
  float ang=t*4.+seed.z*36.;
  vec2 q=mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang)))*shape;
  center+=(dx*q.x*.11+dy*q.y*.042);
  tone=vec4(mix(vec3(.55,.12,.07),vec3(.1,.49,.36),seed.w)*(.19+.81*light),active*sin(u*3.14159));
 }
 tone.a*=smoothstep(.58,1.45,length(center-CAMERA_POSITION_WORLD))*(1.-smoothstep(kind<2?9.:4.,kind<2?13.:6.,dist));
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(center,1.);
}
void fragment(){
 vec2 q=2.*UV-1.;
 float mask=1.-smoothstep(.12,1.,dot(q,q));
 if(kind==1) mask=1.-smoothstep(.06,.29,abs(length(q)-.62));
 if(kind==2) mask*=mask;
 ALBEDO=tone.rgb;
 ALPHA=tone.a*mask;
}
