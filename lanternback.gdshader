shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// The Lanternback's own skin, painted by art/lanternback.py. Laid out as in beast_painted.gdshader, plus how much
// light comes through each spot in the paint's alpha: none on hide, most out at the rim of the fan.
// UV2.x is 1 where the hide comes off and 2 on what goes with it. UV2.y is 0, or on the hanging amber 1 plus how
// many metres below its rim that bit hangs. There the tangent points up.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fibre=.5;
// Where the amber is swinging to, metres for each metre it hangs
instance uniform vec3 swing=vec3(0.);
instance uniform float stripped=0.;
varying vec3 rest;
varying vec3 faced;
void vertex(){
 rest=CUSTOM0.xyz;
 faced=CUSTOM1.xyz*2.-1.;
 float hangs=max(UV2.y-1.,0.);
 if(hangs>0.){
  // The tangent was straight up when it was made, so it says how far the lobe above has tipped. Amber still hangs down
  vec3 up=normalize(vec3(0.,1.,0.)*mat3(MODEL_MATRIX));
  VERTEX+=(TANGENT-up)*hangs;
  TANGENT=normalize(vec3(1.,0.,0.)-NORMAL*NORMAL.x+vec3(0.,0.,.01));
  float own=rest.x*3.1+rest.z*4.7;
  VERTEX+=(swing+vec3(sin(TIME*1.5+own),0.,cos(TIME*1.23+own*1.4))*.07)*hangs;
 }
}
vec4 wrap(float kind,vec3 q,vec3 w){
 return texture(skins,vec3(q.zy,kind))*w.x+texture(skins,vec3(q.xz+.37,kind))*w.y+texture(skins,vec3(q.xy+.71,kind))*w.z;
}
void fragment(){
 if(stripped>.5 && UV2.x>1.4) discard;
 if(!FRONT_FACING) NORMAL=-NORMAL;
 float bare=stripped*smoothstep(.35,.65,UV2.x);
 vec4 r=texture(relief,UV);
 vec4 c=texture(paint,UV);
 float open=COLOR.a;
 float amber=step(.5,UV2.y)*step(.6,c.a);
 vec3 tone=c.rgb*COLOR.rgb*2.;
 vec2 tilt=vec2(r.a,r.g);
 float rough=r.r;
 float thin=c.a*(1.-bare);
 if(bare>0.){
  vec3 w=pow(abs(faced)+.001,vec3(5.));
  w/=w.x+w.y+w.z;
  vec4 m=wrap(2.,rest*fibre,w);
  float fat=smoothstep(.56,.8,wrap(0.,rest*fibre*.7+.4,w).a+.12*(m.b-.5));
  vec3 flesh=mix(vec3(.17,.022,.02),vec3(.4,.085,.062),smoothstep(.2,.85,m.b));
  tone=mix(tone,mix(flesh,vec3(.52,.33,.24),fat*.6),bare);
  tilt=mix(tilt,(m.xy-.5)*.7+.5,bare);
  rough=mix(rough,.5,bare);
 }
 // Daylight on the hide bleaches it, so it is laid on deeper and warmer than it was painted. The fan and the amber aren't
 float hide=1.-smoothstep(0.,.25,c.a);
 tone*=mix(vec3(1.),vec3(.86,.775,.68),hide*(1.-bare));
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 ALBEDO=tone*mix(.55,1.,smoothstep(.05,.6,open));
 BACKLIGHT=tone*thin*.75;
 // It holds a little of the day after dark: the amber most, then the rims, then the pearl
 vec3 glow=tone*r.b*(.85+.15*sin(TIME*.9+rest.z*2.))*(1.-bare);
 EMISSION=mix(glow*.95+tone*thin*.05,tone*(.62+.8*edge)+vec3(.10,.022,0.),amber);
 NORMAL_MAP=vec3(tilt,1.);
 ROUGHNESS=rough;
 SPECULAR=mix(mix(.45,.32,hide),.65,amber);
 AO=mix(mix(.15,1.,smoothstep(0.,.9,open)),1.,amber);
 AO_LIGHT_AFFECT=.35;
 RIM=.16*(1.-bare)*(1.-hide*.6);
 RIM_TINT=.6;
}
