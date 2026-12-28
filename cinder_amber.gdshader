shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform vec2 feed;
uniform vec2 drip;
uniform float cycle;
uniform float clock;
uniform float night;
instance uniform float flowing=0.;
varying vec3 local;

void vertex(){
 local=VERTEX;
 if(UV2.x>2.5){
  // Grow a bead, release it, then let it fall under gravity. UV.y is the
  // local clearance to the actual terrain-conforming pool.
  float t=mod(clock,cycle);
  float air=sqrt(2.*UV.y/9.81);
  float release=cycle-air;
  float flight=max(t-release,0.);
  float growth=smoothstep(.0,release,t);
  VERTEX.y+=.12*(1.-growth)-4.905*flight*flight;
 }
}

float grain(vec2 p){return texture(grit,p).r;}
float ring_wave(float r,float phase){
 float d=r-phase*.52;
 return exp(-5.*abs(d))*sin(d*32.)*(1.-smoothstep(.42,1.64,phase));
}

void fragment(){
 float kind=UV2.x;
 vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 if(dot(n,eye)<0.) n=-n;
 vec2 p=local.xz;
 float daylight=1.-night*.82;
 float shine=0.;
 float fire=0.;
 float fleck=0.;
 vec3 base;
 if(kind<.5){
  float t=UV.y;
  float rim=smoothstep(.96,1.,t);
  vec2 warp=vec2(grain(p*.084),grain(p*.1+3.))-.5;
  float seam=grain(p*.175+warp*.032);
  float tint=grain(p*.057+warp*.018);
  vec2 a=p-feed,b=p-drip;
  float r=length(a),s=length(b);
  float flow=clock*.041;
  float wave=ring_wave(s,mod(clock,cycle));
  float curl=sin(r*38.-clock*5.)*exp(-r*2.6);
  vec2 ripple=a/max(.01,r)*curl+b/max(.01,s)*wave;
  vec2 bump=vec2(grain(p*.37+warp*.08+flow*.08),grain(p.yx*.31+warp*.09-flow*.09))-.5;
  n=normalize(n+vec3(bump.x,0.,bump.y)*.17+vec3(warp.x,0.,warp.y)*.24+
    vec3(ripple.x,0.,ripple.y)*flowing*.27);
  float depth=smoothstep(.21,.99,.72*tint+.23*seam+.16*t);
  base=mix(vec3(.088,.012,.0006),vec3(.54,.156,.001),depth);
  float vein=smoothstep(.62,.91,seam+.19*tint);
  float eddy=sin(t*37.+seam*5.+tint*4.)*.5+.5;
  fire=.067+.29*depth*depth+.068*vein*eddy+.17*rim;
  // The thin edge picks up soil and darkens at the point of contact.
  float contact=smoothstep(.975,1.,t);
  base*=1.-contact*.68;
  fire*=1.-contact*.69;
  fire+=flowing*(.21*abs(wave)+.23*abs(curl)+.85*exp(-r*7.5));
  fleck=smoothstep(.73,.84,grain(p*1.8))*(.5+seam);
  ROUGHNESS=.17;
 }else{
  bool solid=kind>1.5 && kind<2.5;
  vec2 q=local.xy+local.zy*vec2(.65,.24);
  float dust=grain(q*1.8);
  float bands=grain(q*vec2(1.,.25));
  float streak=sin(UV.x*18.85+bands*2.7+local.y*1.7+clock*1.9);
  float core=clamp((solid ? dust*.63+bands*.31 : .53+.13*streak+.27*bands)*COLOR.r,.0,1.);
  base=mix(vec3(.129,.012,.0004),vec3(.88,.258,.006),core);
  fire=(solid ? .105+.63*core*core : .12+.39*core)*(.75+dust*.52);
  if(solid){
   float fracture=abs(sin(31.*local.y+bands*8.+dust*1.2));
   fire+=.18*(1.-smoothstep(.02,.18,fracture));
   n=normalize(mix(n,normalize((INV_VIEW_MATRIX*vec4(normalize(cross(dFdy(VERTEX),dFdx(VERTEX))),0.)).xyz),.32));
  }
  fleck=smoothstep(.67,.84,dust);
  ROUGHNESS=solid ? .27 : .135;
 }
 // Reflected breaks between canopy silhouettes and a warmer, transmitted
 // edge. Avoid screen reads so resin can render in the opaque pass.
 vec3 ray=reflect(-eye,n);
 float grazing=pow(1.-clamp(abs(dot(n,eye)),0.,1.),3.);
 vec2 sky=ray.xz/(1.36+ray.y);
 float cover=grain(sky*.085+.71);
 float window=smoothstep(.59,.74,cover);
 float line=smoothstep(.71,.78,cover);
 shine=(.023+grazing*.15)*window+line*.117;
 if(kind<.5) shine+=flowing*.55*(1.-smoothstep(.011,.052,abs(length(p-feed)-.17)));
 else if(kind<1.5 || kind>2.5){
  float stripe=abs(dot(n,normalize(vec3(.73,.0,.65))));
  shine+=.66*smoothstep(.945,.998,stripe);
 }
 shine+=pow(max(0.,dot(ray,normalize(vec3(-.44,.61,.65)))),52.)*.54;
 vec3 amber=mix(vec3(1.,.20,.001),vec3(1.,.43,.008),clamp(fire+grazing,0.,1.));
 vec3 spark=mix(vec3(.47,.69,1.),vec3(1.,.68,.255),daylight);
 ALBEDO=base;
 NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
 EMISSION=amber*(fire+grazing*.32+fleck*.43)*(.57+.43*daylight)+spark*shine*(.38+1.65*daylight);
 SPECULAR=kind<.5 ? .25 : .36;
}
