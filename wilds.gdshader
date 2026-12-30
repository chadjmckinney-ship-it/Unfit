shader_type spatial;
render_mode cull_disabled;
#include "res://landing_relief.gdshaderinc"
uniform vec2 origin_offset;
// Only the streamed Lantern tile and its sculpted drift opt into this blend.
instance uniform vec3 lantern_drift = vec3(0.0);
uniform vec4 bloom_state;
uniform vec4 steps[12];
uniform sampler2D hyphae : repeat_enable, filter_linear_mipmap;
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
#include "res://flats_ground.gdshaderinc"
void vertex(){
 actual=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 local=(MODEL_MATRIX*vec4(VERTEX,1.)).xz+origin_offset;
}
void fragment(){
 vec2 p=local;
 float grain=fract(sin(dot(floor(p*5.),vec2(32.75,29.387)))*4792.);
 float moss=sin(p.x*.4+p.y*.27+sin(p.x*.62))*sin(p.y*.48+cos(p.x*.21));
 ALBEDO=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(1.85))*(.91+.12*moss+.16*grain);
 vec2 field=UV2;
 float woodland=UV.x*smoothstep(430.,452.,max(abs(p.x),abs(p.y)));
 if(lantern_drift.z>0.){
  vec2 d=(p-lantern_drift.xy-vec2(.45,-.2))*vec2(.83,1.13);
  float edge=length(d)+1.4*(swell(p*.61)-.5)+.52*(swell(p*2.8)-.5);
  float dust=lantern_drift.z>1.5?1.:1.-smoothstep(4.95,8.4,edge);
  woodland*=1.-dust;
  field=mix(field,vec2(1.,0.),dust);
 }
 float garden=UV.y;
 if(woodland>0.01){
  vec2 sample_at=mat2(vec2(.34,.12),vec2(-.12,.34))*p;
  vec3 soil=surface_detail(sample_at,VERTEX,NORMAL,.72*(1.-smoothstep(10.,42.,length(VERTEX))));
  float patch=swell(p*.17)+.23*swell(p*1.1);
  vec3 humus=mix(vec3(.054,.025,.019),vec3(.017,.093,.078),smoothstep(.39,.88,patch+garden*.24));
  vec3 land=humus*(.21+dot(soil,vec3(2.52,1.97,1.6))+.51*grain);
  ALBEDO=mix(ALBEDO,land,woodland);
 }
 float shore=1.-COLOR.a;
 float irregular=swell(p*.47)*.6+swell(p*1.55)*.22+swell(p*.136)*.42-.62;
 float water=smoothstep(.22,.84,shore+woodland*irregular*min(1.,shore*4.));
 if(woodland>.01 && water>.01){
  float foam=smoothstep(.22,.56,water)*(1.-smoothstep(.52,.75,water));
  ALBEDO+=vec3(.085,.15,.12)*foam;
 }
 if (water>0.) {
  float drift=sin(dot(p,vec2(.34,.27))+TIME*.37)+.6*sin(dot(p,vec2(-.19,.53))-TIME*.42);
  float ripple=sin(dot(p,vec2(.63,2.34))+drift*3.+TIME*.9);
  vec2 fine=vec2(swell(p*vec2(.79,3.3)+TIME*vec2(.27,-.65)),swell(p*vec2(2.8,1.7)-TIME*vec2(.48,.28)))-.5;
  float glint=smoothstep(.7,1.,ripple)*smoothstep(.35,1.4,drift);
  if (coastal) {
   float chop=swell(p*vec2(.29,.56)+vec2(.08,-.27)*TIME);
   float wave=swell(p*.115+vec2(.05,.08)*TIME);
   drift=(chop+wave-1.)*1.55;
   glint=smoothstep(.73,.98,sin(p.y*3.8+wave*14.+chop*9.+TIME))*smoothstep(.53,.93,chop);
  }
  ALBEDO=mix(ALBEDO,vec3(.018,.24,.36)+vec3(.018,.042,.055)*drift+vec3(.17,.24,.22)*glint,water);
  ALBEDO+=vec3(.22,.33,.31)*water*(1.-water)*2.*(1.-woodland);
  if(woodland>.01){
   float fresnel=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),3.);
   float light=clamp(fresnel+.28*fine.x+.19*fine.y,0.,1.);
   vec3 reflection=mix(vec3(.011,.087,.106),vec3(.19,.29,.41),light);
   ALBEDO=mix(ALBEDO,reflection+vec3(.021,.052,.06)*drift+vec3(.46,.61,.64)*glint,woodland*water);
   vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
   NORMAL=normalize(mix(NORMAL,up,water*woodland)+water*woodland*vec3(.047*ripple+.20*fine.x,.034*drift+.14*fine.y,0.));
  }
 }
 if(woodland>.01 && water<.88 && length(VERTEX)<34. && bloom_state.x+bloom_state.z>.01){
  vec2 warp=texture(hyphae,p*.023).rr+vec2(swell(p*.59),swell(p*.78+20.));
  vec2 at=p*.073+warp*.065;
  float cell=texture(hyphae,at).r;
  float fiber=texture(hyphae,at*2.67).r;
  float strand=abs(cell-.51+.11*(fiber-.5));
  float branch=abs(fiber-.46);
  float threads=exp(-1100.*strand*strand)+.43*exp(-740.*branch*branch);
  float mats=smoothstep(.46,.82,texture(hyphae,p*.034).r+garden*.12);
  float wake=0.;
  for(int i=0;i<12;i++){
   float age=bloom_state.w-steps[i].z;
   if(steps[i].w>0. && age>=0. && age<2.6){
    float d=distance(p,steps[i].xy);
    wake=max(wake,(1.-smoothstep(.15,2.6,age))*(1.-smoothstep(.28,.68+age*.66,d)));
   }
  }
  float pulse=.74+.26*sin(bloom_state.w*1.17+cell*8.+dot(p,vec2(.6,.33)));
  vec3 light=vec3(.005,.83,1.04)*(threads+.051)*bloom_state.x*(mats*pulse*1.12+wake*2.7);
  light+=vec3(1.,.58,.08)*bloom_state.z*smoothstep(.72,.95,grain)*pulse*.61;
  EMISSION=light*woodland*(1.-water)*(1.-smoothstep(12.,34.,length(VERTEX)));
 }
 ROUGHNESS=mix(1.,.24,water);
 SPECULAR=.5;
 if(field.x>.015 && water<.45){
  salt_ground(p,field,length(VERTEX),mat3(INV_VIEW_MATRIX)*(-VIEW),mat3(VIEW_MATRIX),SCREEN_UV,SPECULAR,ALBEDO,NORMAL,ROUGHNESS,EMISSION);
 }
}
