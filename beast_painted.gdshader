shader_type spatial;
// An animal in a skin of its own, painted by art/painted.py.
// paint is its colour. relief holds roughness, slope (green and alpha) and what glows (blue).
// Vertex colour is a tint at half strength, alpha how open to the light. UV2.x is 1 where the hide
// comes off and 2 on scales and spines, which go with it; UV2.y is the tame mark. On the Strider it
// says which cell of light a spot belongs to instead, and lit is how many of the four still burn.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform float skinned=0.;
uniform float fibre=.5;
// 1 on the relay, a machine painted the same way: blue in relief is bare metal there
uniform float machine=0.;
// Muscle for the butchered animal, from art/skins.py, laid on by where each point sits at rest
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float blaze=0.;
// The dye on one you have been feeding: half as wide as this, from this far forward to that far back, and only above
// this. In the units it was sculpted in, down the middle of its face
uniform vec4 stripe=vec4(0.);
instance uniform float lit=0.;
instance uniform float flare=0.;
varying vec3 rest;
varying vec3 faced;
void vertex(){
 rest=CUSTOM0.xyz;
 faced=CUSTOM1.xyz*2.-1.;
}
float dyed(){
 if(stripe.x<=0. || blaze<=0.) return 0.;
 float wide=stripe.x*(1.+.22*sin(rest.z*17.)+.14*sin(rest.z*41.));
 return blaze*(1.-smoothstep(wide*.72,wide,abs(rest.x)))*smoothstep(stripe.y,stripe.y+.14,rest.z)*(1.-smoothstep(stripe.z-.14,stripe.z,rest.z))*smoothstep(stripe.w-.1,stripe.w,rest.y)*smoothstep(-.05,.25,faced.y);
}
vec4 wrap(float kind,vec3 q,vec3 w){
 vec2 across=kind<.5 ? vec2(1.,0.) : vec2(.77,.64);
 vec2 along=vec2(-across.y,across.x);
 return texture(skins,vec3(dot(q.yz,across),dot(q.yz,along),kind))*w.x+texture(skins,vec3(q.xz+.37,kind))*w.y+texture(skins,vec3(q.xy+.71,kind))*w.z;
}
void fragment(){
 if (skinned>.5 && UV2.x>1.4) discard;
 float bare=skinned*smoothstep(.35,.65,UV2.x);
 vec4 r=texture(relief,UV);
 vec3 tone=texture(paint,UV).rgb*COLOR.rgb*2.;
 float open=COLOR.a;
 tone=mix(tone,vec3(.05,.42,.5)*(.4+1.4*dot(tone,vec3(.33))),max(blaze*UV2.y,dyed())*.85);
 vec2 tilt=vec2(r.a,r.g);
 float rough=r.r;
 if (bare>0.){
  // Under the hide: dark muscle in long strands, with pale fat and sinew over it in patches
  vec3 w=pow(abs(faced)+.001,vec3(5.));
  w/=w.x+w.y+w.z;
  vec4 m=wrap(2.,rest*fibre,w);
  float fat=smoothstep(.56,.8,wrap(0.,rest*fibre*.7+.4,w).a+.12*(m.b-.5));
  vec3 flesh=mix(vec3(.17,.022,.02),vec3(.4,.085,.062),smoothstep(.2,.85,m.b));
  tone=mix(tone,mix(flesh,vec3(.52,.33,.24),fat*.6),bare);
  tilt=mix(tilt,(m.xy-.5)*.7+.5,bare);
  rough=mix(rough,.5,bare);
 }
 ALBEDO=tone*mix(.55,1.,smoothstep(.05,.6,open));
 METALLIC=machine*r.b;
 float burn=(1.-machine)*r.b*clamp(lit-UV2.y+1.,0.,1.)*(1.-bare);
 EMISSION=mix(vec3(.75,.24,.02),vec3(1.,.66,.24),burn)*burn*burn*3.2*(.88+.12*sin(TIME*1.7+UV2.y*1.9));
 // In the last stand only the remaining shoulder cells pulse.
 EMISSION+=vec3(1.,.24,.028)*flare*r.b*step(.5,UV2.y)*step(UV2.y,1.5)*(4.8+3.2*sin(TIME*9.));
 NORMAL_MAP=vec3(tilt,1.);
 ROUGHNESS=rough;
 SPECULAR=.4;
 AO=mix(.15,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.35;
 RIM=.12*(1.-bare);
 RIM_TINT=.6;
}
