shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Both building sets share this atlas. Only layer 9 stores heat in the
// blue channel. Hull layers store wear, and UV2.y holds the local firelight.
uniform sampler2DArray skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float flash = .29;
varying float local_height;
void vertex(){
 local_height=VERTEX.y;
}
void fragment(){
 float layer=floor(UV2.x+.5);
 vec4 c=texture(skin,vec3(UV,layer));
 vec4 r=texture(relief,vec3(UV,layer));
 vec3 tone=c.rgb*COLOR.rgb*2.;
 float open=COLOR.a;
 float grime=1.-smoothstep(.1,.75,open);
 float metal=r.r;
 float rough=c.a;
 vec2 bump=vec2(r.a,r.g);
 if(layer==12. || layer==15.){
  // Flakes reveal dark primer under the two colours of rescue enamel.
  float nick=texture(relief,vec3(UV*3.36,15.)).b;
  float wear=.67*r.b+.33*nick+.032*grime;
  vec4 stock=texture(skin,vec3(UV*1.3,14.));
  float chip=smoothstep(.882,.916,wear);
  if(layer==12.){
   tone=mix(tone,vec3(.706,.465,.298),.56);
   tone*=.93+.32*stock.r+.12*nick;
   bump=mix(bump,vec2(.5),.53);
   rough=.69;
  }
  else tone*=vec3(1.12,1.44,1.37);
  tone=mix(tone,stock.rgb,chip*.77);
  tone*=1.+.17*smoothstep(.85,.884,wear)*(1.-chip);
  metal=.28*chip;
 }else if(layer==14.){
  tone=mix(tone,vec3(.215,.085,.028),smoothstep(.84,1.,r.b)*.71);
  rough=max(.62,rough);
 }else if(layer==11. && COLOR.b>COLOR.r){
  tone=mix(tone,vec3(.011,.044,.072),.72);
  // Fine scratches catch the sky along the dark pressure glass.
  tone+=vec3(.022,.046,.056)*smoothstep(.86,1.,texture(relief,vec3(UV*.34,15.)).b);
  tone+=vec3(.012,.021,.027)*smoothstep(.3,.72,open);
  rough=.28;
  bump=vec2(.5);
 }else if(layer==5.){
  tone*=vec3(.35,.378,.409);
  tone*=.8+.39*texture(relief,vec3(UV*1.6,14.)).b;
 }
 tone*=mix(vec3(1.),vec3(.44,.36,.32),grime);
 ALBEDO=tone;
 METALLIC=metal*(1.-.5*grime);
 ROUGHNESS=clamp(rough+.19*grime,.19,1.);
 SPECULAR=.36;
 NORMAL_MAP=vec3(bump,1.);
 AO=mix(.1,1.,smoothstep(.0,.95,open));
 AO_LIGHT_AFFECT=.48;
 float beat=.87+.08*sin(TIME*7.3)+.05*sin(TIME*12.7+1.3);
 EMISSION=tone*vec3(1.,.41,.105)*UV2.y*beat*3.2;
 if(layer==11. && local_height>2.68) EMISSION*=flash;
 if(layer==9.){
  float pulse=.62+.38*sin(TIME*1.7+UV.x*9.+UV.y*13.);
  EMISSION+=mix(vec3(1.,.13,.012),vec3(1.,.5,.1),smoothstep(.3,1.,r.b))*r.b*(2.6+1.6*pulse);
 }
}
