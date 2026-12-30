shader_type spatial;
// The Sicklefin's own skin, painted by art/sicklefin.py: rust-red hide, and a sail of glass with things hanging inside it.
// Vertex colour: green is 1 on the sail, red 1 on hide, alpha how open to the light. The paint's alpha is how much light
// comes through. Blue in relief is what hangs in the glass: threads and bubbles, drawn a second time deeper down.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fibre=.5;
// How much of the sheet a metre of sail covers
uniform float sheet=.39;
uniform vec3 sand : source_color=vec3(.52,.295,.18);
// Sand still lying on it after it comes up, 0 to 1
instance uniform float dusty : instance_index(1)=0.;
instance uniform float stripped : instance_index(0)=0.;
varying vec3 rest;
varying vec3 faced;
varying vec2 kind;
void vertex(){
 rest=CUSTOM0.xyz;
 faced=CUSTOM1.xyz*2.-1.;
 kind=COLOR.rg*2.;
}
vec4 wrap(float layer,vec3 q,vec3 w){
 return texture(skins,vec3(q.zy,layer))*w.x+texture(skins,vec3(q.xz+.37,layer))*w.y+texture(skins,vec3(q.xy+.71,layer))*w.z;
}
void fragment(){
 if(stripped>.5 && UV2.x>1.4) discard;
 float glass=step(.5,kind.y);
 float bare=stripped*smoothstep(.35,.65,UV2.x);
 vec4 c=texture(paint,UV);
 vec4 r=texture(relief,UV);
 float open=COLOR.a;
 vec3 tone=c.rgb;
 vec2 tilt=vec2(r.a,r.g);
 float rough=r.r;
 float through=c.a*glass;
 // The game's sun is a warm one and turns rust to orange, so the red is held back toward the painting
 float red=smoothstep(.62,.40,c.g/max(c.r,.01))*(1.-glass);
 tone*=mix(vec3(1.),vec3(.93,.83,.96),red);
 vec3 lit=vec3(0.);
 vec3 w=pow(abs(faced)+.001,vec3(5.));
 w/=w.x+w.y+w.z;
 if(glass>.5){
  // Look past the surface: the same sheet again, slid the way your eye goes, a little way in and then further
  vec3 v=vec3(dot(VIEW,TANGENT),dot(VIEW,BINORMAL),dot(VIEW,NORMAL));
  vec2 go=-v.xy/max(v.z,.35)*sheet;
  vec4 far_=texture(paint,UV+go*.060);
  float near_flaw=texture(relief,UV+go*.018).b;
  float far_flaw=texture(relief,UV+go*.060+vec2(.011,.007)).b;
  tone=mix(tone,far_.rgb,.42);
  tone=mix(tone,vec3(.80,.86,.64),near_flaw*.10+far_flaw*.16);
  lit=tone*(.10+.10*far_flaw);
 }
 if(bare>0.){
  vec4 m=wrap(2.,rest*fibre,w);
  float fat=smoothstep(.56,.8,wrap(0.,rest*fibre*.7+.4,w).a+.12*(m.b-.5));
  vec3 flesh=mix(vec3(.17,.022,.02),vec3(.4,.085,.062),smoothstep(.2,.85,m.b));
  tone=mix(tone,mix(flesh,vec3(.52,.33,.24),fat*.6),bare);
  tilt=mix(tilt,(m.xy-.5)*.7+.5,bare);
  rough=mix(rough,.5,bare);
 }
 // The glow of the glass where it runs down into the hide
 float seep=c.a*(1.-glass)*(1.-bare);
 lit+=tone*seep*(.10+.35*r.b);
 if(dusty>0.){
  float up=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y;
  float grain=wrap(0.,rest*.55,w).a*.6+wrap(0.,rest*2.3+.3,w).a*.4;
  float lie=smoothstep(1.02-dusty*.95,1.22-dusty*.95,grain*.55+up*.42+.18*(1.-open))*(1.-glass*.8);
  tone=mix(tone,sand*(.75+.5*grain),lie*.92);
  rough=mix(rough,.95,lie);
  tilt=mix(tilt,vec2(.5),lie*.6);
  lit*=1.-lie;
  through*=1.-lie;
 }
 ALBEDO=tone*mix(.58,1.,smoothstep(.05,.6,open))*mix(1.,.66,through);
 BACKLIGHT=pow(tone,vec3(1.5))*through*1.05;
 EMISSION=lit;
 NORMAL_MAP=vec3(tilt,1.);
 ROUGHNESS=rough;
 SPECULAR=mix(.24,.62,max(glass,seep*.3));
 CLEARCOAT=.6*glass*step(.001,through);
 CLEARCOAT_ROUGHNESS=.06;
 AO=mix(.2,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.35;
 RIM=mix(.10,.30,glass)*(1.-bare);
 RIM_TINT=.55;
}
