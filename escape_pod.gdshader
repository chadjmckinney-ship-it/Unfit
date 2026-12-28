shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The escape pods, painted by art/escape_pod_skin.py. UV2.x says what a spot is: 0 paint and metal, 1 window glass,
// 2 a lamp over the hatch, 3 the beacon, 4 a lit canister inside. Vertex colour is tint at half scale, its alpha how
// open the spot is to the light.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2D harm : filter_linear_mipmap_anisotropic;
uniform sampler2D number : filter_linear_mipmap_anisotropic;
uniform vec4 number_at;
// 1 on the pod that crashed: soot, mud, bared metal and smears of somebody's orange
uniform float wrecked=0.;
uniform vec3 band : source_color=vec3(.761,.286,.165);
uniform vec3 glow : source_color=vec3(1.,.56,.12);
// The beacon over a shelter that still has power turns; a dying one stutters
uniform float lit=1.;
varying flat float beat;
void vertex(){
 float t=TIME;
 beat=mix(.35+.65*pow(.5+.5*sin(t*2.4),3.),step(.35,fract(t*.71))*step(.18,fract(t*2.13))*(.75+.25*sin(t*31.)),wrecked);
}
void fragment(){
 float kind=floor(UV2.x+.5);
 vec4 c=texture(paint,UV);
 vec4 r=texture(relief,UV);
 float open=COLOR.a;
 vec3 tone=c.rgb;
 float rough=c.a;
 float metal=r.r;
 // The band can wear another colour; its wear stays
 tone=mix(tone,tone*band/vec3(.539,.0666,.0232),r.b);
 vec2 n=(UV-number_at.xy)/number_at.zw;
 if(n.x>0.&&n.x<1.&&n.y>0.&&n.y<1.){
  vec3 ink=texture(number,n).rgb;
  float worn=(1.-smoothstep(.1,.4,metal))*smoothstep(.02,.13,c.g);
  tone=mix(tone,vec3(.028,.027,.027),ink.r*.90*worn);
  tone=mix(tone,mix(vec3(.10,.045,.035),vec3(.42,.055,.03),step(.5,ink.b)),ink.g*.92*worn);
 }
 vec4 h=texture(harm,UV)*wrecked;
 tone=mix(tone,vec3(.012,.011,.011),h.r*.93);
 tone=mix(tone,band*vec3(.86,.8,.8),h.a*.85);
 tone=mix(tone,vec3(.30,.28,.26),h.b*.8);
 tone=mix(tone,vec3(.105,.058,.034)*(.75+.6*c.g),h.g*.82);
 rough=mix(rough,.93,max(h.r,h.g)*.9);
 metal=mix(metal*(1.-max(h.r,h.g)),.8,h.b*.7);
 tone*=COLOR.rgb*2.;
 // Dust settles where little light gets in
 float grime=1.-smoothstep(.15,.75,open);
 tone*=mix(vec3(1.),vec3(.50,.42,.35),grime);
 NORMAL_MAP=vec3(r.a,r.g,1.);
 AO=mix(.08,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.45;
 SPECULAR=.45;
 EMISSION=vec3(0.);
 if(kind>3.5){
  tone=glow*.4; EMISSION=glow*2.2; rough=.3; metal=0.;
 }else if(kind>2.5){
  tone=glow*.5; EMISSION=glow*(.5+5.5*beat*lit); rough=.25; metal=0.;
 }else if(kind>1.5){
  float rim=clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.);
  EMISSION=mix(glow*vec3(1.1,.36,.1),vec3(1.,.44,.045)*3.2,smoothstep(.35,.95,rim))*mix(1.,.55+.45*step(.12,fract(TIME*.43)),wrecked); tone=vec3(.10,.05,.01); rough=.2; metal=0.;
 }else if(kind>.5){
  tone=vec3(.010,.032,.042)*(1.+.8*c.g); rough=.09; metal=0.; SPECULAR=.75; NORMAL_MAP=vec3(.5,.5,1.);
 }
 ALBEDO=tone;
 ROUGHNESS=clamp(rough+.12*grime,.08,1.);
 METALLIC=metal*(1.-.4*grime);
}
