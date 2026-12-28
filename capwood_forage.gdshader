shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
varying vec3 local;
uniform vec4 bloom_state;
varying float phase;
void vertex(){
 local=VERTEX;
 phase=MODEL_MATRIX[0].x*9.;
 if(UV2.x>10.5 && UV2.x<11.5) VERTEX.y+=.029*sin(TIME*1.7+VERTEX.x*7.+VERTEX.z*4.);
}
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
 vec2 f=fract(p),i=floor(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
            mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
 float kind=UV2.x;
 float a=UV.x*6.2831853;
 float t=UV.y;
 vec2 q=local.xz+local.y*vec2(.44,.89);
 float mottling=noise2(q*18.);
 float dust=noise2(q*114.);
 float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.);
 float streak=.5+.5*cos(12.*a+1.7*mottling+t*9.);
 vec3 pigment;
 vec3 glow=vec3(0.);
 if(kind>11.5){
  float vein=.5+.5*sin(a*28.+mottling*2.);
  float lip=1.-smoothstep(.01,.105,abs(t-.605));
  float stem=smoothstep(.04,.36,t);
  float pulse=.84+.16*sin(bloom_state.w*1.23+local.y*3.+phase);
  pigment=mix(vec3(.012,.049,.031),vec3(.035,.38,.41),stem*(.37+.59*vein));
  glow=(vec3(.016,.64,.55)*(.19+.53*vein+.46*rim)+vec3(.25,1.,1.26)*lip)*stem;
  glow*=pulse*(.39+.94*bloom_state.x)*(.69+.52*mottling);
 }else if(kind<6.5){
  float fiber=.32*streak+.54*noise2(vec2(UV.x*30.,t*4.))+.14*dust;
  pigment=mix(vec3(.27,.103,.052),vec3(.97,.84,.60),fiber);
  pigment*=.49+.68*smoothstep(.0,.24,local.y);
  glow=vec3(.95,.59,.31)*(.06+.23*rim)*smoothstep(.06,.48,local.y);
 }else if(kind<7.5){
  pigment=mix(vec3(.04,.023,.119),vec3(.36,.78,.74),smoothstep(.0,.62,local.y)*(.7+.3*streak));
  glow=vec3(.035,.45,.43)*(.26+rim)*smoothstep(.0,.6,local.y);
 }else if(kind<8.5){
  float gills=.6+.4*sin(a*38.+mottling*2.);
  float lip=1.-smoothstep(.27,.51,t);
  float spots=smoothstep(.79,.94,noise2(vec2(UV.x*46.,t*13.)))*smoothstep(.45,.58,t);
  pigment=mix(vec3(.022,.028,.16),vec3(.03,.58,.58),mottling*.44+lip*.56);
  glow=vec3(.09,1.,.89)*(lip*(.61+.63*gills)+spots*1.9+rim*.38)
      +vec3(.018,.06,.38)*(.53+.54*mottling);
 }else if(kind<9.5){
  float rib=pow(.5+.5*cos(a*6.),3.);
  float pores=smoothstep(.72,.95,noise2(q*29.));
  float opening=smoothstep(.79,.88,t);
  pigment=mix(vec3(.43,.045,.006),vec3(1.,.62,.041),.34*rib+.46*t+.20*mottling);
  pigment*=1.-.72*pores;
  glow=vec3(1.,.41,.013)*(.17*rim+.26*rib+opening*1.2+.10*mottling);
 }else if(kind<10.5){
  pigment=mix(vec3(.035,.009,.038),vec3(.34,.043,.072),streak*.39+mottling*.61);
 }else{
  pigment=vec3(1.,.64,.082);
  glow=vec3(1.7,.91,.055);
 }
 ALBEDO=pigment*(.73+.22*mottling+.24*dust);
 if(kind>6.5 && kind<8.5){
  float pulse=.76+.24*sin(bloom_state.w*1.32+phase+local.y*3.);
  glow+=bloom_state.x*pulse*(glow*.78+vec3(.017,.64,.69)*smoothstep(.16,.64,local.y)*(.22+rim+streak*.28));
 }
 float daylight=bloom_state.y*(1.-bloom_state.x);
 if(kind>6.5 && kind<8.5){
  ALBEDO=mix(ALBEDO,vec3(.12,.34,.23)*(.48+.68*mottling),daylight*.85);
  glow=mix(glow,vec3(.18,.41,.26)*(.10+rim+.17*streak),daylight*.78);
 }
 EMISSION=glow;
 ROUGHNESS=.79;
 SPECULAR=.22;
}
