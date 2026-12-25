shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform bool coastal=false;
varying vec2 local;
float swell(vec2 p) {
 vec2 i=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 vec4 q=dot(i,vec2(17.,79.))+vec4(0.,17.,79.,96.);
 vec4 h=fract(sin(q)*43758.5);
 return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
void vertex(){
 local=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
 vec2 p=local;
 float grain=fract(sin(dot(floor(p*5.),vec2(32.75,29.387)))*4792.);
 float moss=sin(p.x*.4+p.y*.27+sin(p.x*.62))*sin(p.y*.48+cos(p.x*.21));
 ALBEDO=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(1.85))*(.91+.12*moss+.16*grain);
 float water=smoothstep(.18,.91,1.-COLOR.a);
 if (water>0.) {
  float drift=sin(dot(p,vec2(.34,.27))+TIME*.37)+.6*sin(dot(p,vec2(-.19,.53))-TIME*.42);
  float ripple=sin(dot(p,vec2(.63,2.34))+drift*3.+TIME*.9);
  float glint=smoothstep(.7,1.,ripple)*smoothstep(.35,1.4,drift);
  if (coastal) {
   float chop=swell(p*vec2(.29,.56)+vec2(.08,-.27)*TIME);
   float wave=swell(p*.115+vec2(.05,.08)*TIME);
   drift=(chop+wave-1.)*1.55;
   glint=smoothstep(.73,.98,sin(p.y*3.8+wave*14.+chop*9.+TIME))*smoothstep(.53,.93,chop);
  }
  ALBEDO=mix(ALBEDO,vec3(.018,.24,.36)+vec3(.018,.042,.055)*drift+vec3(.17,.24,.22)*glint,water);
  ALBEDO+=vec3(.22,.33,.31)*water*(1.-water)*2.;
 }
 ROUGHNESS=mix(1.,.24,water);
}
