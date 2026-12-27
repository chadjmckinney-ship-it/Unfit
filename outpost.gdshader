shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The Outpost walls and roofs share the kitchen's stack of surfaces. UV2 picks the surface and says how
// worn each spot is; vertex colour is its tone (half scale) and vertex alpha how open to the light it is.
uniform sampler2DArray skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray relief : repeat_enable, filter_linear_mipmap_anisotropic;
const float PLASTER=12.;
const float CLAY=13.;
const float HULL=14.;
const float PAINT=15.;

void fragment(){
 float layer=floor(UV2.x+.5);
 vec4 c=texture(skin,vec3(UV,layer));
 vec4 r=texture(relief,vec3(UV,layer));
 vec3 tint=COLOR.rgb*2.;
 vec3 tone=c.rgb*tint;
 float open=COLOR.a;
 float rough=c.a;
 float metal=r.r;
 vec2 slope=vec2(r.a,r.g);
 if(layer>PLASTER-.5&&layer<PAINT+.5&&layer!=CLAY){
  // The wear map bares what lies beneath, a ragged edge at a time
  float bare=r.b-1.+UV2.y;
  float under=smoothstep(-.006,.022,bare);
  float lip=smoothstep(-.055,-.004,bare)*(1.-under);
  if(layer<PLASTER+.5){
   vec4 clay=texture(skin,vec3(UV*1.7,CLAY));
   vec4 pressed=texture(relief,vec3(UV*1.7,CLAY));
   float deep=smoothstep(.02,.10,bare);
   tone=mix(tone*(1.+.16*lip),clay.rgb*mix(.42,1.05,deep),under);
   rough=mix(rough,clay.a,under);
   slope=mix(slope,vec2(pressed.a,pressed.g),under);
  }else if(layer<HULL+.5){
   under=smoothstep(-.09,.13,bare);
   vec3 rust=mix(vec3(.085,.042,.026),vec3(.235,.110,.056),c.g*2.3);
   tone=mix(tone,rust*tint.g*.8,under*.74);
   rough=mix(rough,.95,under);
   metal*=1.-under;
   lip=0.;
  }else{
   vec4 steel=texture(skin,vec3(UV+.31,HULL));
   tone=mix(tone*(1.+.30*lip),steel.rgb*.92,under);
   rough=mix(rough,steel.a,under);
   metal=mix(metal,.35,under);
  }
  // Light catches the broken edge
  vec2 e=vec2(.0032,0.);
  vec2 g=vec2(texture(relief,vec3(UV+e.xy,layer)).b-r.b,texture(relief,vec3(UV+e.yx,layer)).b-r.b);
  float edge=under*(1.-smoothstep(.02,.075,bare))+lip*.5;
  slope+=vec2(g.x,-g.y)*edge*(layer<PLASTER+.5?1.5:.6);
 }
 // Dust settles where little light gets in
 float grime=1.-smoothstep(.10,.70,open);
 tone*=mix(vec3(1.),vec3(.50,.43,.38),grime);
 ALBEDO=tone;
 METALLIC=metal*(1.-.5*grime);
 ROUGHNESS=clamp(rough+.15*grime,.12,1.);
 SPECULAR=.36;
 NORMAL_MAP=vec3(clamp(slope,0.,1.),1.);
 NORMAL_MAP_DEPTH=1.;
 AO=mix(.10,1.,smoothstep(.0,.95,open));
 AO_LIGHT_AFFECT=.42;
}
