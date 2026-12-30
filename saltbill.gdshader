shader_type spatial;
// The Saltbill's own skin, painted by art/saltbill.py: ivory hide with a maroon saddle, black horn, and a crest of quills.
// Vertex colour: green is 1 on the quills, red 1 on hide, alpha how open to the light. UV2.y on a quill is how far its spot
// swings when the crest goes up. relief holds roughness and slope (green and alpha), like every painted animal.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fibre=.5;
instance uniform float stripped : instance_index(0)=0.;
// How far the crest is up, 0 to 1
instance uniform float crest : instance_index(1)=0.;
varying vec3 rest;
varying vec3 faced;
varying float quill;
void vertex(){
 rest=CUSTOM0.xyz;
 faced=CUSTOM1.xyz*2.-1.;
 quill=step(.25,COLOR.g);
 VERTEX+=vec3(rest.x*.5,.50,-.72)*UV2.y*quill*crest;
}
vec4 wrap(float layer,vec3 q,vec3 w){
 return texture(skins,vec3(q.zy,layer))*w.x+texture(skins,vec3(q.xz+.37,layer))*w.y+texture(skins,vec3(q.xy+.71,layer))*w.z;
}
void fragment(){
 if(stripped>.5 && UV2.x>1.4) discard;
 float bare=stripped*smoothstep(.35,.65,UV2.x);
 vec4 r=texture(relief,UV);
 vec3 tone=texture(paint,UV).rgb;
 float open=COLOR.a;
 // The game's sun is warm enough to turn maroon to rust, and strong enough to burn ivory white, so both give a little back
 tone*=mix(vec3(.80,.64,.82),vec3(.82,.765,.725),smoothstep(.22,.50,tone.g/max(tone.r,.001)));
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
 ALBEDO=tone*mix(vec3(.86,.78,.72),vec3(1.),smoothstep(.05,.6,open));
 NORMAL_MAP=vec3(tilt,1.);
 ROUGHNESS=rough;
 SPECULAR=.36;
 // Quills are thin enough for light to come through
 BACKLIGHT=tone*.8*quill;
 AO=mix(.45,1.,smoothstep(0.,.8,open));
 AO_LIGHT_AFFECT=.25;
 RIM=.10*(1.-bare);
 RIM_TINT=.6;
}
