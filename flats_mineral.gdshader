shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 air = vec4(1.,0.,0.,0.);
uniform vec3 strike;
uniform bool under_glass=false;
instance uniform vec3 dune_plane = vec3(0.);
varying vec3 v;
varying vec3 center;
float h(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);
}
void vertex(){
 v=VERTEX;
 center=MODEL_MATRIX[3].xyz;
}
void fragment(){
 if(under_glass && v.y<dot(dune_plane.xy,v.xz)-.035) discard;
 float k=UV.x;
 vec2 p=vec2(v.x+.67*v.z,v.y+.42*v.z);
 float coarse=n(p*3.2);
 float medium=n(p*12.+coarse*.64);
 float fine=n(p*52.);
 float grain=h(floor(p*272.));
 float rock=.37*coarse+.35*medium+.19*fine+.09*grain;
 vec3 normal=FRONT_FACING?NORMAL:-NORMAL;
 NORMAL=normal;
 ROUGHNESS=.91;
 ALBEDO=mix(vec3(.018,.014,.022),vec3(.15,.088,.061),smoothstep(.22,.79,rock));
 float layer=sin((p.y-.32*p.x)*12.+6.*coarse+2.7*medium);
 if(k>8.5){
  vec3 eye=normalize((mat3(INV_VIEW_MATRIX)*VIEW)*mat3(MODEL_MATRIX));
  vec2 q=vec2(v.x, v.y-.36*v.x+.085*sin(4.2*v.x+v.z*2.));
  float facing=clamp(abs(dot(normal,VIEW)),0.,1.);
  float rim=pow(1.-facing,3.);
  float strata=n(q*vec2(2.3,8.)+.46*coarse);
  vec2 behind=q-.16*eye.xy+.052*vec2(medium,strata);
  float depth=n(behind*vec2(2.4,6.)+.24*coarse);
  float sheets=n(behind*vec2(6.,32.)+.52*depth);
  float band=n(q*vec2(8.,73.)+strata*3.);
  float split=abs(n(q*vec2(3.4,5.)+vec2(.13*strata,.11*medium))-.46);
  float strand=1.-smoothstep(.002,.027,split);
  float edge=1.-smoothstep(.002,.044,abs(strata-.52));
  float flake=smoothstep(.72,.93,sheets*.6+grain*.4);
  float energy=smoothstep(.17,.87,.49*strata+.33*depth+.18*sheets);
  vec3 tint=mix(vec3(.001,.019,.043),vec3(.002,.31,.32),energy);
  tint=mix(tint,vec3(.006,.62,.47),smoothstep(.51,.86,depth)*.63);
  tint*=.42+.58*band+.32*medium;
  tint+=vec3(.21,.32,.18)*smoothstep(.69,.96,.49*band+.2*medium+.31*sheets);
  float hairline=1.-smoothstep(.001,.028,abs(n(q*vec2(10.,15.)+.26*strata)-.54));
  float glint=.104*strand+.122*edge+.26*rim+.61*flake+.18*hairline*smoothstep(.37,.91,depth);
  tint+=vec3(.51,.92,.73)*glint;
  tint*=.66+.34*(1.-smoothstep(.55,.88,abs(v.y-.76)*1.13+.15*v.x*v.x));
  float flash=air.z*(1.-smoothstep(1.,3.,length(strike-center)));
  ALBEDO=tint*.66;
  EMISSION=tint*(.24+air.x*.16)+vec3(.012,.53,.5)*pow(energy,3.)*.32+vec3(.24,.92,1.)*(strand+edge+.1)*(flash*1.51+.39*air.w);
  ROUGHNESS=.28+.15*medium;
  SPECULAR=.18;
  METALLIC=.025;
 }else if(k>7.5){
  vec2 q=vec2(v.x-.58*v.z,v.y+.19*v.z);
  float basalt=n(q*2.5)*.43+n(q*11.2+.47*medium)*.28+fine*.16+.13*grain;
  float plane=v.y-.31*v.x+.41*v.z;
  float grainline=n(vec2(dot(v.xz,vec2(4.,-2.)),plane*32.+coarse*4.+medium));
  float split=abs(n(vec2(v.x+v.z*.42,plane)*3.+medium*.17)-.53);
  float oxid=smoothstep(.58,.82,.25*grainline+.38*basalt+.37*coarse);
  float speck=n(q*89.+grainline*2.);
  float fissure=1.-smoothstep(.002,.035,split);
  vec3 charcoal=mix(vec3(.008,.009,.016),vec3(.094,.096,.125),smoothstep(.29,.79,basalt));
  vec3 rust=vec3(.24,.067,.023)*(.29+.96*grainline);
  vec3 up=mat3(INV_VIEW_MATRIX)*normal;
  float sand=smoothstep(.48,.95,up.y)*(1.-smoothstep(-.08,.28,v.y+.21*(medium-.46)));
  ALBEDO=mix(mix(charcoal,rust,oxid),vec3(.46,.126,.039),sand*.67);
  ALBEDO*=(.53+.26*grainline+.36*grain+.34*speck)*(1.-.54*fissure);
  ALBEDO+=vec3(.19,.06,.014)*smoothstep(.67,.81,grainline*.27+speck*.26+medium*.47);
  float bump=.005*medium+.002*speck-.003*fissure+.009*coarse;
  vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
  vec3 g1=cross(dp2,normal),g2=cross(normal,dp1);
  float det=dot(dp1,g1);
  NORMAL=normalize(abs(det)*normal-sign(det)*(dFdx(bump)*g1+dFdy(bump)*g2));
  // Contact follows the slope of the dune at the foot of this instance.
  float above=v.y-dot(dune_plane.xy,v.xz);
  float low=1.-smoothstep(.002,.21,above+.23*(medium-.5)+.26*(coarse-.5));
  float feather=low*(.52+.48*smoothstep(-.38,.80,up.y));
  vec3 silt=mix(vec3(.085,.021,.013),vec3(.30,.061,.025),.63*coarse+.37*fine);
  silt=mix(silt,vec3(.43,.32,.25),dune_plane.z*.57);
  ALBEDO=mix(ALBEDO,silt*(.55+.66*grain+.19*medium),feather*.84);
  NORMAL=normalize(mix(NORMAL,mat3(VIEW_MATRIX)*vec3(0.,1.,0.),feather*.68));
  ROUGHNESS=.87+.11*low;
 }else if(k>6.5){
  ALBEDO=mix(vec3(.24,.064,.009),vec3(1.,.62,.18),clamp(v.y*2.,0.,1.));
 }else if(k>5.5){
  float rust=smoothstep(.06,.4,layer+rock*.67);
  ALBEDO=mix(ALBEDO,vec3(.36,.082,.017)*(.35+1.56*rock),rust);
  METALLIC=.43;
  ROUGHNESS=.53;
 }else if(k>4.5){
  ALBEDO=vec3(.56,.122,.043)*(.29+rock+layer*.14);
 }else if(k>2.5){
  float seam=step(3.5,k);
  float x=v.x-.112*pow(max(0.,v.y-1.45),2.)+.69*v.z+.14*sin(v.y*2.+v.z*4.);
  vec2 flow=mix(vec2(x,v.y*.28),vec2(v.y-.18*v.x,v.x*.3),seam);
  float f=n(flow*4.+medium*.24);
  float striation=n(flow*vec2(42.,8.)+.32*medium+f*2.);
  float milk=pow(max(0.,1.-abs(striation-.62)),19.)*.122+pow(f,4.)*.27;
  float edge=pow(1.-clamp(abs(dot(normal,VIEW)),0.,1.),2.8);
  float glow=air.z*(1.-smoothstep(1.,3.,length(strike-center)));
  float veins=pow(1.-abs(n(p*6.+f*2.)-.5),32.);
  vec3 tint=mix(vec3(.002,.039,.044),vec3(.008,.31,.29),smoothstep(.21,.91,.63*f+.37*striation)+seam*.16);
  tint=mix(tint,vec3(.58,.99,.93),clamp(milk+edge*.47+veins*.082,0.,1.));
  if(seam>.5 && k<4.5 && v.y>.1){
   float flow2=n(vec2(v.x*.91,v.y*2.23-v.x*.72)+f*.38);
   float fracture=abs(flow2-.45);
   float line=1.-smoothstep(.0,.035,fracture);
   tint=mix(tint,vec3(.002,.135,.155),.27+.29*flow2);
   float sheets=n(vec2(v.x*1.5,5.*v.y-1.95*v.x)+.46*flow2);
   tint*=.41+.72*flow2;
   tint+=vec3(.012,.15,.14)*smoothstep(.56,.88,sheets);
   tint+=vec3(.09,.16,.13)*(1.-smoothstep(.0,.032,abs(sheets-.56)));
   tint+=vec3(.09,.34,.31)*(line*.44+veins*.19);
  }
  ALBEDO=tint;
  EMISSION=tint*(.13+air.x*.13+seam*.23+edge*.4)+vec3(.21,.92,1.)*(glow*(.16+veins*1.24)+air.w*veins*.49);
  ROUGHNESS=.16+.18*medium;
  SPECULAR=seam>.5?.27:.54;
  METALLIC=.13;
  RIM=.18;
  RIM_TINT=.32;
 }else if(k>1.5){
  ALBEDO=mix(vec3(.41,.23,.14),vec3(1.,.96,.79),smoothstep(.2,.66,rock));
 }else{
  ALBEDO+=vec3(.13,.034,.012)*smoothstep(.53,.93,layer*.19+rock);
 }
}
