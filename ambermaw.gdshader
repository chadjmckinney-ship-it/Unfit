shader_type spatial;
render_mode cull_disabled;
// The Ambermaw's own skin, painted by art/ambermaw.py. Laid out as in beast_painted.gdshader, plus one more
// picture in the paint's alpha: on hide, where resin has kept the daylight off; on resin, how much breaking
// each bit takes before it goes.
// UV2.x is 1 where the hide comes off and 2 on what goes with it. UV2.y is 0 on hide and horn, 1 on resin,
// 3 on what hangs wet from its lip, and between 1 and 2 on a string that goes when the resin above it does.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fibre=.5;
// How much of the sheet one metre of animal takes up
uniform float metre=.12;
instance uniform float cracked=0.;
instance uniform float stripped=0.;
instance uniform float blaze=0.;
// The dye on one you have been feeding: half as wide as this, from this far forward to that far back, and only above
// this. In the units it was sculpted in, down the middle of its face
uniform vec4 stripe=vec4(0.);
varying vec3 rest;
varying vec3 faced;
void vertex(){
 rest=CUSTOM0.xyz;
 faced=CUSTOM1.xyz*2.-1.;
 // What is left of broken resin settles onto the hide. On resin the tint says how far off it that spot stands
 if(UV2.y>.5 && UV2.y<2.5 && cracked>.01) VERTEX-=normalize(vec3(rest.x,max(rest.y-.86,.12),0.))*min(COLOR.r*.5,.11)*.72*cracked;
}
float dyed(){
 if(stripe.x<=0. || blaze<=0.) return 0.;
 float wide=stripe.x*(1.+.22*sin(rest.z*17.)+.14*sin(rest.z*41.));
 return blaze*(1.-smoothstep(wide*.72,wide,abs(rest.x)))*smoothstep(stripe.y,stripe.y+.14,rest.z)*(1.-smoothstep(stripe.z-.14,stripe.z,rest.z))*smoothstep(stripe.w-.1,stripe.w,rest.y)*smoothstep(-.05,.25,faced.y);
}
vec4 wrap(float kind,vec3 q,vec3 w){
 return texture(skins,vec3(q.zy,kind))*w.x+texture(skins,vec3(q.xz+.37,kind))*w.y+texture(skins,vec3(q.xy+.71,kind))*w.z;
}
void fragment(){
 if(stripped>.5 && UV2.x>1.4) discard;
 float bare=stripped*smoothstep(.35,.65,UV2.x);
 vec4 r=texture(relief,UV);
 vec4 c=texture(paint,UV);
 float open=COLOR.a;
 float amber=step(.5,UV2.y);
 vec3 tone=c.rgb*mix(COLOR.rgb*2.,vec3(1.),amber);
 vec2 tilt=vec2(r.a,r.g);
 float rough=r.r;
 float shine=.4;
 float edge=0.;
 float broken=smoothstep(0.,.12,cracked);
 EMISSION=vec3(0.);
 if(amber>.5){
  float hold=UV2.y>2.5 ? 1. : (UV2.y>1.01 ? (UV2.y-1.02)/.9 : c.a);
  float hit=cracked*.70;
  if(hold<hit) discard;
  if(!FRONT_FACING) NORMAL=-NORMAL;
  // You see into it: what is inside sits below the surface, deeper where the resin is thick
  float thin=r.b;
  vec3 look=vec3(dot(VIEW,TANGENT),dot(VIEW,BINORMAL),max(dot(VIEW,NORMAL),.32));
  float deep=.030*(1.-smoothstep(.15,.75,thin))*step(UV2.y,1.005);
  vec2 below=UV-look.xy/look.z*deep*metre;
  vec3 inside=texture(paint,below).rgb;
  float lamp=texture(relief,below).b;
  tone=mix(tone,inside,.85);
  float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
  // Broken resin goes out, and turns to cloudy glass with a pale chalky lip at every break
  edge=(1.-smoothstep(hit+.01,hit+.075,hold))*broken*step(UV2.y,1.005);
  float dull=broken*.80*step(UV2.y,2.);
  vec3 glow=mix(vec3(.85,.20,.010),vec3(1.,.50,.075),lamp)*lamp*(.22+.62*lamp)+tone*vec3(1.05,.80,.55)*(.42+.30*rim);
  tone=mix(tone*vec3(.62,.50,.42),tone*vec3(.50,.52,.60)+vec3(.045,.032,.022),dull);
  tone=mix(tone,vec3(.90,.70,.44),edge);
  EMISSION=mix(glow,tone*.06,max(dull,edge));
  BACKLIGHT=vec3(.42,.15,.02)*(.2+.8*thin)*(1.-dull);
  rough=mix(rough,.55,max(dull*.7,edge));
  shine=.62;
  // Dye goes on over the resin, and comes off with it
  float dye=dyed()*step(UV2.y,1.005)*.88;
  tone=mix(tone,vec3(.03,.34,.42)*(.55+.9*thin),dye);
  EMISSION*=1.-.92*dye;
  BACKLIGHT*=1.-dye;
  rough=mix(rough,.6,dye);
 }else{
  tone=mix(tone,vec3(.05,.42,.5)*(.4+1.4*dot(tone,vec3(.33))),dyed()*.85);
  // Skin the resin was sitting on: raw, damp and pink until it grows a new coat
  float raw=smoothstep(.3,.7,c.a)*broken*(1.-bare);
  if(raw>0. || bare>0.){
   vec3 w=pow(abs(faced)+.001,vec3(5.));
   w/=w.x+w.y+w.z;
   vec4 m=wrap(2.,rest*fibre,w);
   vec4 s=wrap(0.,rest*1.7,w);
   float fat=smoothstep(.56,.8,wrap(0.,rest*fibre*.7+.4,w).a+.12*(m.b-.5));
   vec3 pink=mix(vec3(.30,.065,.055),vec3(.72,.34,.26),smoothstep(.15,.85,s.b*.6+s.a*.4))*(.55+2.6*dot(tone,vec3(.33)));
   tone=mix(tone,pink,raw);
   rough=mix(rough,.36,raw);
   EMISSION+=pink*vec3(.16,.10,.09)*raw;
   vec3 flesh=mix(vec3(.17,.022,.02),vec3(.4,.085,.062),smoothstep(.2,.85,m.b));
   tone=mix(tone,mix(flesh,vec3(.52,.33,.24),fat*.6),bare);
   tilt=mix(tilt,(m.xy-.5)*.7+.5,bare);
   rough=mix(rough,.5,bare);
  }
  EMISSION+=tone*r.b*.9*(1.-bare);
 }
 ALBEDO=tone*mix(.55,1.,smoothstep(.05,.6,open));
 NORMAL_MAP=vec3(tilt,1.);
 ROUGHNESS=rough;
 SPECULAR=shine;
 AO=mix(mix(.15,1.,smoothstep(0.,.9,open)),1.,amber*.4);
 AO_LIGHT_AFFECT=.35;
 RIM=.12*(1.-bare);
 RIM_TINT=.6;
}
