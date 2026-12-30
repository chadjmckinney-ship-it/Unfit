shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// The Weatherjack's own skin, painted by art/weatherjack.py: hide on its body, and ears you can see the sun through.
// Vertex colour: red is how long the fur is there, green is 1 on the ears, alpha how open to the light.
// The paint's alpha is how much light comes through. Blue in relief is what glows. The coat itself is weatherjack_fur.gdshader.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fibre=.5;
// Static in the air, 0 to 1: it runs along the veins of its ears before a strike
instance uniform float charge : instance_index(1)=0.;
instance uniform float stripped : instance_index(0)=0.;
// A stripe down the back of the one that is yours
instance uniform float blaze : instance_index(2)=0.;
varying vec3 rest;
varying vec3 faced;
varying float ear;
void vertex(){
 rest=CUSTOM0.xyz;
 faced=CUSTOM1.xyz*2.-1.;
 ear=COLOR.g*2.;
 // The sheet casts its shadow from just behind itself, or it speckles
 if(ear>.5 && IN_SHADOW_PASS) VERTEX-=NORMAL*.002;
}
vec4 wrap(float kind,vec3 q,vec3 w){
 return texture(skins,vec3(q.zy,kind))*w.x+texture(skins,vec3(q.xz+.37,kind))*w.y+texture(skins,vec3(q.xy+.71,kind))*w.z;
}
void fragment(){
 if(stripped>.5 && UV2.x>1.4) discard;
 float glass=step(.5,ear);
 float bare=stripped*smoothstep(.35,.65,UV2.x);
 vec4 c=texture(paint,UV);
 vec4 r=texture(relief,UV);
 float open=COLOR.a;
 vec3 tone=c.rgb;
 vec2 tilt=vec2(r.a,r.g);
 float rough=r.r;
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
 tone=mix(tone,vec3(.05,.42,.5)*(.4+1.4*dot(tone,vec3(.33))),blaze*.85*(1.-glass)*(1.-smoothstep(.013,.022,abs(rest.x)))*smoothstep(-.05,.3,faced.y+.7*faced.z));
 // Under a coat the skin is in its own shade
 float coat=smoothstep(.12,.60,COLOR.r*2.)*(1.-stripped);
 ALBEDO=tone*mix(1.,.62,coat)*mix(.60,1.,smoothstep(.05,.6,open));
 // Glass gives back less light than it lets through
 ALBEDO*=mix(1.,.58,glass*c.a);
 // The deeper it goes through, the stronger the colour: full sun behind an ear must light it, not bleach it
 BACKLIGHT=pow(tone,vec3(1.8))*c.a*glass*.80;
 float run=.5+.5*sin(rest.z*9.+rest.y*7.-TIME*17.);
 EMISSION=tone*glass*(.05+.10*r.b)+vec3(.55,.95,1.)*r.b*r.b*glass*charge*(.10+1.1*run*run*run);
 NORMAL_MAP=vec3(tilt,1.);
 ROUGHNESS=rough;
 SPECULAR=mix(.36,.55,glass);
 CLEARCOAT=.5*glass*c.a;
 CLEARCOAT_ROUGHNESS=.16;
 AO=mix(.2,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.3;
 RIM=mix(.18,.05,glass);
 RIM_TINT=.7;
}
