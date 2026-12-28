shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
#include "res://cinder_release.gdshaderinc"
uniform vec4 caps[12];
uniform vec4 branches[12];
uniform vec4 weather;
uniform vec3 observer;
varying vec4 tint;
varying vec4 seed;
varying float plume;
varying float eye_z;

void vertex(){
 seed=INSTANCE_CUSTOM;
 float t=weather.w;
 float night=weather.x;
 vec3 offset;
 vec2 size;
 vec3 across=INV_VIEW_MATRIX[1].xyz;
 float strength=weather.y;
 vec3 color=mix(vec3(1.23,.62,.14),mix(vec3(.017,.62,1.05),vec3(.35,.142,.74),step(.79,seed.w)),night);
 plume=0.;
 if(night<.5){
  int index=INSTANCE_ID%12;
  float sector=float(INSTANCE_ID/12);
  vec4 cap=caps[index];
  if(sector<3. && branches[index].w>0.) cap=branches[index];
  else if(sector>=3. && branches[index].w==0.) cap.w=0.;
  sector=mod(sector,3.);
  float age=UV.x;
  offset=release_point(cap,sector,age)-observer;
  vec3 tangent=release_point(cap,sector,age+.01)-release_point(cap,sector,age-.01);
  vec3 side=cross(tangent,INV_VIEW_MATRIX[2].xyz);
  across=side/max(.00001,length(side));
  float spread=.32+age*2.16;
  offset.y+=cap.w*age*.32*sin(7.*age+cap.z+t*.94);
  size=vec2(0.,spread*cap.w);
  strength=weather.z*(.66+.23*sin(cap.x+sector*5.+t*1.42));
  color=vec3(4.27,2.31,.28);
  plume=2.;
 }else if(INSTANCE_ID%3==0){
  int index=(INSTANCE_ID/3)%12;
  vec4 cap=caps[index];
  // Stable gill angle when two stems exchange distance order.
  float a=sin(cap.x)*2.+float(INSTANCE_ID/36)*2.094+.14*sin(t*.37+cap.z);
  vec3 direction=vec3(cos(a),0.,sin(a));
  offset=cap.xyz-observer+cap.w*(direction*4.2+vec3(2.35,-3.3,.79));
  size=vec2(6.8,8.8)*cap.w;
  strength=weather.z*(.72+.21*sin(seed.x*35.+t*1.49));
  color=vec3(1.65,.67,.088);
  plume=1.;
 }else{
  // Wind wraps in world space, with the edges outside the visible radius.
  offset.xz=mod(seed.xy*66.+vec2(t*1.76,t*.56)-observer.xz+33.,66.)-33.;
  offset.y=.45+seed.z*seed.z*9.5+.68*sin(t*.62+seed.w*47.);
  size=vec2(17.+seed.w*10.,4.+5.*seed.x);
 }
 float d=length(offset);
 float fade=mix(smoothstep(6.,13.,d),smoothstep(2.,6.,d),min(1.,plume))*(1.-smoothstep(20.,32.,d));
 tint=vec4(color,strength*fade);
 if(strength*fade<.0001) size=vec2(0.);
 vec3 point=MODEL_MATRIX[3].xyz+offset;
 point+=(INV_VIEW_MATRIX[0].xyz*VERTEX.x)*size.x+across*VERTEX.y*size.y;
 vec4 view=VIEW_MATRIX*vec4(point,1.);
 eye_z=-view.z;
 POSITION=PROJECTION_MATRIX*view;
}
void fragment(){
 vec2 q=UV*2.-1.;
 float t=weather.w;
 vec2 uv=q*vec2(.34,.24)+seed.xy;
 vec2 flow=vec2(-.065,.018);
 if(plume>.5){
  q.x+=q.y*(.25+.46*seed.z);
  flow=vec2(.021,-.071);
 }
 float raw=textureLod(depth_texture,SCREEN_UV,0.).r;
 vec4 pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
 float gap=-pos.z/pos.w-eye_z;
 ALBEDO=tint.rgb;
 if(plume<1.5){
  float n=texture(grain,uv+flow*t).r;
  float b=texture(grain,uv*vec2(1.9,3.8)+flow*t*1.78+n*.21).r;
  float dust=texture(grain,uv*11.+flow*t*3.1).r;
  float trail=q.y+.34*sin(q.x*3.4+seed.w*13.-t*.7)+.82*(n-.5);
  float ribbon=exp(-trail*trail*22.)+.28*exp(-trail*trail*2.);
  if(plume>.5) ribbon=exp(-q.x*q.x*(9.+6.*q.y));
  float falloff=pow(max(0.,1.-dot(q,q)*.76),2.);
  float flecks=texture(grain,uv*39.+flow*t*7.).r;
  float vapor=falloff*ribbon*smoothstep(.18,.87,.4*n+.44*b+.16*dust)*(.28+dust+flecks*flecks);
  ALPHA=tint.a*vapor*smoothstep(0.,2.,gap)*mix(.39,.82,plume);
 }else{
  vec2 wind_uv=vec2(UV.x*.63-.118*t,UV.y*.093)+seed.zw;
  float swirls=texture(grain,wind_uv).r;
  float specks=texture(grain,wind_uv*vec2(9.,8.)+swirls*.17).r;
  float line=(UV.y-.5)*2.+(swirls-.5)*.43;
  float stream=exp(-line*line*7.)+.61*exp(-pow(abs(line-.34)*9.,2.));
  float fade=smoothstep(.01,.09,UV.x)*(1.-smoothstep(.27,.94,UV.x));
  ALPHA=tint.a*fade*stream*swirls*(.065+specks*specks*1.13)*smoothstep(0.,.28,gap);
 }
}
