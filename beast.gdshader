shader_type spatial;
#include "res://landing_relief.gdshaderinc"
// Vertex colour carries the paint (square-rooted, so darks stay smooth) and shading in alpha.
// UV.x is 1 where the hide comes off, 2 on hair and spines, which go with it. UV.y is the tame mark.
// CUSTOM0 is the point on the resting animal, in texture repeats, and what it is made of:
// 0 hide, 1 horn and bone, 2 short coat, 3 stone, 4 slate in its own colours. CUSTOM1 is which way it faced, and light nearby.
uniform float skinned=0.;
// How fine the muscle fibre is, against the skin's own texture
uniform float fibre=.5;
// Art/skins.py: red and green are tilt, blue height, alpha broad patches
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
// The relay is painted metal, not rock
uniform float metal=0.;
instance uniform float blaze=0.;
// How many of the Strider's six lights are on
instance uniform float lit=0.;
varying vec3 rest;
varying vec3 faced;
varying float made;
varying float halo;
void vertex(){
 rest=CUSTOM0.xyz;
 made=CUSTOM0.w;
 faced=CUSTOM1.xyz*2.-1.;
 halo=CUSTOM1.a;
}
// Reads one texture from three sides. Hair and grain run back and down along the flanks.
vec4 wrap(float kind,vec3 q,vec3 w,out vec3 tilt){
 vec2 across=kind<.5 ? vec2(1.,0.) : vec2(.77,.64);
 vec2 along=vec2(-across.y,across.x);
 vec4 a=texture(skins,vec3(dot(q.yz,across),dot(q.yz,along),kind));
 vec4 b=texture(skins,vec3(q.xz+.37,kind));
 vec4 c=texture(skins,vec3(q.xy+.71,kind));
 vec2 s=a.xy*2.-1.;
 tilt=w.x*vec3(0.,s.x*across+s.y*along);
 s=b.xy*2.-1.;
 tilt+=w.y*vec3(s.x,0.,s.y);
 s=c.xy*2.-1.;
 tilt+=w.z*vec3(s,0.);
 return a*w.x+b*w.y+c*w.z;
}
vec3 rock(vec2 uv,float w,inout vec2 tilt){
 vec2 m=mod(uv,2.)-1.;
 vec2 p=1.-abs(m);
 vec2 s=texture(relief_map,p).rg*2.-1.;
 tilt=vec2(s.x,-s.y)*sign(m)*w;
 return texture(albedo_map,p).rgb*w;
}
void fragment(){
 vec3 paint=COLOR.rgb*COLOR.rgb;
 if (skinned>.5 && UV.x>1.4) discard;
 float bare=skinned*min(UV.x,1.);
 vec3 w=pow(abs(faced)+.001,vec3(5.));
 w/=w.x+w.y+w.z;
 float kind=floor(made+.5);
 vec3 tilt;
 float rough;
 // Anything green is moss, whatever it grows on
 float moss=smoothstep(.012,.05,paint.g-max(paint.r,paint.b*.93));
 if (kind>2.5){
  vec2 x,y,z;
  vec3 q=rest*mix(1.,.6,metal);
  vec3 stone=rock(q.zy,w.x,x)+rock(q.xz,w.y,y)+rock(q.xy,w.z,z);
  tilt=vec3(y.x+z.x,x.y+z.y,x.x+y.y)*mix(.8,.3,metal);
  float dark=dot(stone,vec3(.3,.5,.2));
  vec3 slab=(stone*vec3(2.1,1.9,1.82)+vec3(.022,.019,.018))*(.6+2.2*dot(paint,vec3(.33)));
  if (kind>3.5) slab=paint*(.42+5.2*dark);
  paint=mix(mix(slab,paint*(.5+4.5*dark),moss),paint*stone*1.65,metal);
  rough=mix(.9,.6,metal);
 } else {
  vec3 broad;
  vec4 s=wrap(kind,rest,w,tilt);
  vec4 b=wrap(kind,rest*.31+.17,w,broad);
  float high=s.b*2.-1.;
  float patchy=b.a*2.-1.;
  if (kind<.5){
   tilt=tilt*.95+broad*.75;
   float deep=smoothstep(.1,-.75,high)*.7+smoothstep(.1,-.75,b.b*2.-1.)*.45;
   paint*=1.+.15*high+.3*patchy;
   // Dirt settles in the creases, and dust dries pale on the high ground between them
   paint=mix(paint,paint*vec3(.5,.45,.43),min(deep,.8));
   paint=mix(paint,vec3(.3,.25,.19)*COLOR.a,smoothstep(-.1,.8,patchy+.5*high)*.3);
   rough=.8+.12*deep-.1*max(high,0.);
  } else if (kind<1.5){
   tilt=tilt*.6+broad*.35;
   paint*=1.+.22*high+.14*(b.b*2.-1.)+.16*patchy;
   rough=.62-.1*high;
  } else {
   tilt=tilt*.42;
   paint*=1.+.2*high+.17*patchy;
   rough=.88;
  }
 }
 // Moss dulled to match the grass, in clumps
 float dull=dot(paint,vec3(.3,.55,.15));
 paint=mix(paint,mix(vec3(dull),paint,.62)*vec3(1.12,1.,.86),moss);
 paint=mix(paint,vec3(.05,.42,.5)*COLOR.a,blaze*UV.y);
 // Under the hide: dark muscle in long strands, with pale fat and sinew over it in patches
 vec3 flesh=vec3(0.);
 if (bare>0.){
  vec3 pull;
  vec4 m=wrap(2.,rest*fibre,w,pull);
  vec3 lie;
  float fat=smoothstep(.56,.8,wrap(0.,rest*fibre*.7+.4,w,lie).a+.12*(m.b-.5));
  flesh=mix(vec3(.17,.022,.02),vec3(.4,.085,.062),smoothstep(.2,.85,m.b));
  flesh=mix(flesh,vec3(.52,.33,.24),fat*.6)*COLOR.a;
  tilt=mix(tilt,pull*.75+lie*.2,bare);
 }
 // Tip the surface by those slopes, measured on screen so it holds while the body bends
 vec3 px=dFdx(VERTEX), py=dFdy(VERTEX), qx=dFdx(rest), qy=dFdy(rest);
 float size=sqrt((dot(px,px)+dot(py,py))/max(dot(qx,qx)+dot(qy,qy),1e-12));
 vec3 r1=cross(py,NORMAL), r2=cross(NORMAL,px);
 float area=dot(px,r1);
 vec3 lean=sign(area)*(dot(tilt,qx)*r1+dot(tilt,qy)*r2)*size;
 NORMAL=normalize(abs(area)*NORMAL-lean);
 ALBEDO=mix(max(paint,vec3(0.)),flesh,bare);
 ROUGHNESS=mix(rough,.5,bare);
 SPECULAR=.35;
 RIM=.22*(1.-step(2.5,kind))*(1.-.7*bare);
 RIM_TINT=.6;
 // Light spilling out of the pits onto the skin, one pit at a time; .8 repeats to the metre
 float which=floor((rest.z/.8+.8)/.42+.5);
 EMISSION=vec3(.03,.42,.56)*halo*halo*.8*step(which,lit-.5)*(1.-bare);
}
