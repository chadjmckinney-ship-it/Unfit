shader_type spatial;
// The Glarewing's own skin, painted by art/glarewing.py: slate leather, thin pink skin between the fingers, and mirrors under
// each wing. Vertex colour: green is 1 on the skin of the wing, red 1 on hide, alpha how open to the light. The paint's alpha
// is how much light comes through, blue in relief is how much of a mirror it is, and UV2.y how freely a spot ripples.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fibre=.42;
// The sun lying in the glass plates below it: which way that is from here, its colour, and how strong, 0 over plain ground
uniform vec3 below=vec3(.4,-.7,.5);
uniform vec3 blaze : source_color=vec3(1.,.90,.74);
uniform float dazzle=0.;
instance uniform float stripped : instance_index(0)=0.;
// How hard the air shakes the loose skin, in metres, and its own clock so two of them never ripple together
instance uniform float flutter : instance_index(1)=0.;
instance uniform float clock : instance_index(2)=0.;
varying vec3 rest;
varying vec3 faced;
varying float sheet;
void vertex(){
 rest=CUSTOM0.xyz;
 faced=CUSTOM1.xyz*2.-1.;
 sheet=step(.25,COLOR.g)*step(COLOR.r,.25);
 vec3 at=rest*fibre;
 // Runs back from the arm to the edge, quicker than you can follow
 float wave=sin(at.z*15.-clock*31.+abs(at.x)*5.)+.6*sin(at.z*9.-clock*19.+abs(at.x)*13.+sign(at.x));
 VERTEX+=NORMAL*sign(faced.y)*wave*UV2.y*flutter*sheet;
}
vec4 wrap(float layer,vec3 q,vec3 w){
 return texture(skins,vec3(q.zy,layer))*w.x+texture(skins,vec3(q.xz+.37,layer))*w.y+texture(skins,vec3(q.xy+.71,layer))*w.z;
}
void fragment(){
 if(stripped>.5 && UV2.x>1.4) discard;
 float skin=step(.5,sheet);
 float bare=stripped*smoothstep(.35,.65,UV2.x);
 vec4 c=texture(paint,UV);
 vec4 r=texture(relief,UV);
 float open=COLOR.a;
 vec3 tone=c.rgb;
 // A warm sun turns slate to brown, so the hide leans back toward violet, and the mirrors toward silver
 tone*=mix(vec3(.85,.89,1.06),vec3(.80,.90,1.06),r.b*skin);
 vec2 tilt=vec2(r.a,r.g);
 float rough=r.r;
 float mirror=r.b*skin*(1.-bare);
 float through=c.a*skin;
 if(bare>0.){
  vec3 w=pow(abs(faced)+.001,vec3(5.));
  w/=w.x+w.y+w.z;
  vec4 m=wrap(2.,rest*fibre,w);
  float fat=smoothstep(.56,.8,wrap(0.,rest*fibre*.7+.4,w).a+.12*(m.b-.5));
  vec3 flesh=mix(vec3(.17,.022,.02),vec3(.4,.085,.062),smoothstep(.2,.85,m.b));
  tone=mix(tone,mix(flesh,vec3(.52,.33,.24),fat*.6),bare);
  tilt=mix(tilt,(m.xy-.5)*.7+.5,bare);
  rough=mix(rough,.5,bare);
  through=mix(through,.4*skin,bare);
 }
 ALBEDO=tone*mix(vec3(.62),vec3(1.),smoothstep(.05,.6,open));
 NORMAL_MAP=vec3(tilt,1.);
 METALLIC=mirror*.72;
 ROUGHNESS=rough;
 SPECULAR=mix(.36,.6,mirror);
 // Mirrors under a wing face the ground, which would leave them black: they give back a little of what the plates throw up
 vec3 lit=tone*mirror*(.07+.09*open)+tone*through*.05;
 if(dazzle>0.){
  // Each scale throws the sun back only when it is turned just so, which is what makes it flash as it banks
  vec3 N=normalize(NORMAL+(TANGENT*(tilt.x*2.-1.)+BINORMAL*(tilt.y*2.-1.))*1.);
  vec3 L=normalize((VIEW_MATRIX*vec4(below,0.)).xyz);
  float k=max(dot(N,normalize(L+VIEW)),0.);
  float soft=max(dot(N,L),0.)*open;
  lit+=dazzle*(tone*soft*mix(blaze*.20,vec3(.34),mirror)+blaze*mirror*(pow(k,45.)*.70+pow(k,360.)*7.));
 }
 EMISSION=lit;
 BACKLIGHT=tone*vec3(.90,.82,.84)*through*smoothstep(.15,.6,open);
 AO=mix(.35,1.,smoothstep(0.,.8,open));
 AO_LIGHT_AFFECT=.25;
 RIM=.16*(1.-bare)*(1.-mirror);
 RIM_TINT=.6;
}
