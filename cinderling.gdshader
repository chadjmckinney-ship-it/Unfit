shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// The Cinderling's own skin, painted by art/cinderling.py. Laid out as in beast_painted.gdshader, plus how much
// light comes through each spot in the paint's alpha: none on hide, next to nothing where the frill is torn right through.
// UV2.x is 1 where the hide comes off and 2 on the frill, which goes with it. UV2.y is 0, or on the frill 1 plus
// how far out from the neck that bit is, 0 to 1.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fibre=.5;
// 1 when it is worked up: the embers burn brighter and the frill shivers. Below 0 they are going out
instance uniform float heat=0.;
instance uniform float stripped=0.;
varying vec3 rest;
varying vec3 faced;
void vertex(){
 rest=CUSTOM0.xyz;
 faced=CUSTOM1.xyz*2.-1.;
 float far=max(UV2.y-1.,0.);
 if(far>0.){
  float turn=atan(rest.x,rest.y-1.12);
  float wave=sin(turn*5.+TIME*2.1+rest.z)*.35+sin(turn*11.-TIME*3.)*.2+max(heat,0.)*sin(turn*7.+TIME*31.)*.45;
  VERTEX.z+=wave*far*far*.009;
  // Each side of the sheet casts its shadow from just behind itself, or it speckles
  if(IN_SHADOW_PASS) VERTEX-=NORMAL*.006;
 }
}
vec4 wrap(float kind,vec3 q,vec3 w){
 return texture(skins,vec3(q.zy,kind))*w.x+texture(skins,vec3(q.xz+.37,kind))*w.y+texture(skins,vec3(q.xy+.71,kind))*w.z;
}
void fragment(){
 if(stripped>.5 && UV2.x>1.4) discard;
 float frill=step(.5,UV2.y);
 vec4 c=texture(paint,UV);
 if(frill>.5 && c.a<.13) discard;
 if(!FRONT_FACING) NORMAL=-NORMAL;
 float bare=stripped*smoothstep(.35,.65,UV2.x);
 vec4 r=texture(relief,UV);
 float open=COLOR.a;
 vec3 tone=c.rgb*COLOR.rgb*2.;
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
 // It lives in deep shade, where charcoal goes to a black hole, so the hide is laid on paler than it was painted
 tone*=mix(1.55,1.,max(frill,bare));
 ALBEDO=tone*mix(.66,1.,smoothstep(.05,.6,open));
 BACKLIGHT=tone*c.a*frill;
 // Embers breathe slowly, each patch in its own time, and flare up when it does
 float breath=.78+.22*sin(TIME*1.7+rest.z*5.+rest.y*3.);
 vec3 fire=mix(vec3(1.,.12,.006),vec3(1.,.34,.030),r.b)*r.b*breath*max(.52+.75*heat,0.)*(1.-frill)+tone*r.b*frill*max(.45+.85*heat,0.)+tone*(.09+.07*frill);
 EMISSION=fire*(1.-bare);
 NORMAL_MAP=vec3(tilt,1.);
 ROUGHNESS=rough;
 SPECULAR=mix(.38,.26,frill);
 AO=mix(.15,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.35;
 RIM=.14*(1.-bare);
 RIM_TINT=.6;
}
