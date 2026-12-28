shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Old Mother Cap's skin, painted by art/mothercap.py. relief holds roughness, slope (green and alpha) and what glows (blue).
// The paint's alpha is how much light comes through. UV2.x: 0 bark, 1 the heart, 2 a cap, 3 the lids over the heart.
// On a cap UV2.y is which one, 1 for the great one, 2 her right, 3 her left, plus how far out from its middle a spot is.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
// Close bark, laid on by where each spot sits at rest, so her roots hold up when you stand against them
uniform sampler2D close : repeat_enable, filter_linear_mipmap_anisotropic;
// How alive each cap is: 1 burning, 0 dark and sagging
instance uniform vec3 caps=vec3(1.);
// How hard the gills burn on top of that, and the heart
instance uniform float flash=0.;
instance uniform float heart=1.;
// How far the lids stand open: shut, only a little of her light gets through them
instance uniform float lids=1.;
// How brightly she burns altogether: low in her sleep
instance uniform float lit=1.;
// Her warning before a limb strikes: how far out along it the light has run, on her right and her left
instance uniform vec2 tell=vec2(0.);
// Down to her last cap: the light burns up through the cracks in her bark, and reddens her gills from the middle out
instance uniform float mad=0.;
// Stripped of her bark for what it is worth, from the ground up: pale wood where the knife has been
instance uniform float bare=0.;
// Her heartbeat, counted in beats
instance uniform float throb=0.;
float thump(float t){
 float x=fract(t);
 return exp(-pow((x-.12)/.07,2.))+.6*exp(-pow((x-.36)/.09,2.));
}
varying vec3 rest;
varying vec3 faced;
varying float alive;
varying float out_;
void vertex(){
 rest=CUSTOM0.xyz;
 faced=CUSTOM1.xyz*2.-1.;
 alive=1.;
 out_=0.;
 if(UV2.x>1.5 && UV2.x<2.5){
  int n=int(floor(UV2.y+.001))-1;
  out_=clamp((UV2.y-float(n)-1.)/.9,0.,1.);
  alive=clamp(n==0 ? caps.x : (n==1 ? caps.y : caps.z),0.,1.);
  // Breathing at the edge, and a dead one hangs like wet cloth
  float wide=n==0 ? 1. : .45;
  float ring=atan(rest.x-(n==0 ? 0. : (n==1 ? .65 : -.65)),rest.z+(n==0 ? 0. : .29));
  VERTEX.y+=wide*out_*out_*(.012*sin(TIME*.9-out_*1.6+float(n)*1.9)+.006*sin(ring*3.+TIME*.6))*alive;
  VERTEX.y-=wide*(1.-alive)*out_*out_*out_*(.30+.10*sin(ring*5.+1.));
  // and its gills keep clear of the skin over them as it folds
  VERTEX.y-=.026*(1.-alive)*smoothstep(.15,-.25,faced.y)*smoothstep(.25,.7,out_);
 }
 if(IN_SHADOW_PASS && UV2.x>1.5) VERTEX-=NORMAL*.012;
}
void fragment(){
 float cap=step(1.5,UV2.x)*step(UV2.x,2.5);
 float core=step(.5,UV2.x)*step(UV2.x,1.5);
 vec4 c=texture(paint,UV);
 vec4 r=texture(relief,UV);
 if(!FRONT_FACING) NORMAL=-NORMAL;
 float gill=cap*smoothstep(.13,.35,c.a);
 float open=COLOR.a;
 vec3 tone=c.rgb*COLOR.rgb*2.;
 float near=(1.-smoothstep(3.,16.,length(VERTEX)))*(1.-cap)*(1.-core);
 if(near>0.){
  vec3 w=pow(abs(faced)+.001,vec3(4.));
  w/=w.x+w.y+w.z;
  vec3 q=rest*vec3(3.4,1.3,3.4);
  float d=texture(close,q.zy).r*w.x+texture(close,q.xz*vec2(1.,1.)).r*w.y+texture(close,q.xy).r*w.z;
  tone*=mix(1.,.62+.86*d,near);
  r.r=clamp(r.r+(.5-d)*.2*near,0.,1.);
 }
 if(bare>0. && UV2.x<.5){
  float ragged=texture(close,rest.xy*vec2(1.3,.35)+rest.z*.9).r;
  float off=smoothstep(.02,.10,bare*.62+.16*(ragged-.5)-rest.y+.10*sin(atan(rest.x,-rest.z)*5.+1.));
  // The hollow her heart sat in keeps its bark
  off*=smoothstep(1.0,1.16,length(vec2(length(rest.xz-vec2(0.,-.405))/.262,(rest.y-.50)/.47)));
  float grain=texture(close,vec2(atan(rest.x,-rest.z)*2.2,rest.y*.35)).r;
  // Long grain, with the ridges the bark grew over still showing
  float ridge=dot(tone,vec3(.33));
  vec3 wood=mix(vec3(.25,.125,.055),vec3(.66,.42,.22),clamp(grain*.75+ridge*1.3-.12,0.,1.))*(.72+1.1*min(ridge,.45));
  tone=mix(tone,wood,off*(.70+.30*smoothstep(.2,.5,ragged)));
 }
 // She lives in deep shade
 tone*=mix(1.25,1.32-.27*smoothstep(.13,.35,c.a),cap);
 float dark=cap*(1.-alive);
 tone=mix(tone,vec3(dot(tone,vec3(.33)))*vec3(.62,.54,.50),dark*.8);
 ALBEDO=tone*mix(.60,1.,smoothstep(.05,.6,open));
 BACKLIGHT=tone*gill*.35*alive;
 // Light runs outward along the gills when she breathes
 float wave=.80+.20*sin(TIME*.9-out_*4.);
 float burn=r.b*alive*lit*(wave+flash*(1.2+.6*sin(TIME*7.-out_*9.)));
 vec3 teal=mix(vec3(.0,.42,.38),vec3(.22,1.,.86),smoothstep(.30,.85,r.b))*burn*1.55;
 teal=mix(teal,vec3(1.,.30,.05)*smoothstep(.25,.8,r.b)*burn*1.7,cap*mad*smoothstep(.95,.25,out_));
 // It knocks in the chambers first and runs out along the roots: UV2.y is how far off a spot is
 float beat=.74+.62*thump(throb+64.-UV2.y*.42*core)*mix(.5,1.,core);
 // Plates: light leaks between them while they are shut, and shines on the inside of them once they turn (UV2.y 1)
 float slab=step(2.5,UV2.x);
 float leak=mix(mix(.85*(1.-lids)*(1.-lids),mix(.05,1.,lids),step(.5,UV2.y)),1.,1.-slab);
 // The hollow behind the plates goes dark with them
 float inside=step(UV2.x,.5)*mix(.10,1.,lids)+step(.5,UV2.x);
 vec3 amber=mix(mix(vec3(1.,.17,.004),vec3(1.,.21,.010),core),vec3(1.,.47,.060),r.b*mix(r.b,.92,core))*r.b*heart*beat*mix(1.,1.9,core)*leak*inside;
 // Light caught in the skin of the heart where you look along it
 // The veins stay dark and red against it
 amber*=mix(1.,smoothstep(.03,.13,r.b)*.95+.30,core);
 amber+=core*vec3(1.,.27,.04)*.10*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.2)*heart*beat;
 EMISSION=mix(amber,teal,cap)+tone*vec3(1.1,1.,.85)*.075;
 // Along a limb UV2.y runs from nothing at her side to 1 at the tip, below nothing on her left. The cracks fill with light
 if(UV2.x<.5 && abs(UV2.y)>.004){
  float m=abs(UV2.y);
  float go=UV2.y>0. ? tell.x : tell.y;
  float crack=smoothstep(.088,.036,dot(c.rgb,vec3(.3,.5,.2)));
  float lead=exp(-pow((m-go)/.07,2.));
  EMISSION+=vec3(1.,.27,.03)*smoothstep(.0,.06,m)*step(.001,go)*((crack*1.5+.035)*smoothstep(go+.03,go-.05,m)+(crack*2.2+.20)*lead)*smoothstep(0.,.10,go)*heart;
 }
 if(mad>0. && UV2.x<.5){
  // Only the deepest of them, hottest down the middle, and more in some places than others
  float deep=dot(c.rgb,vec3(.3,.5,.2));
  float close_=texture(close,rest.zy*vec2(2.3,.8)+rest.x*1.7).r;
  float seam=smoothstep(.070+.030*close_,.022,deep);
  float patch_=smoothstep(-.35,.75,sin(rest.x*5.1+rest.y*3.3)*sin(rest.z*4.7-rest.y*2.1)+.5*sin(rest.y*7.+rest.x*3.));
  float hot=seam*(.22+.78*patch_)*(.55+.75*thump(throb+64.-rest.y*.30))*mix(.30,1.,smoothstep(-.02,.24,rest.y));
  EMISSION+=mix(vec3(.80,.07,.006),vec3(1.,.40,.06),smoothstep(.35,.95,hot))*hot*mad*1.7;
 }
 NORMAL_MAP=vec3(r.a,r.g,1.);
 ROUGHNESS=r.r;
 SPECULAR=mix(.36,.25,gill);
 AO=mix(.12,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.4;
 RIM=.10;
 RIM_TINT=.6;
}
