shader_type spatial;
// Hands and tools up close. Vertex colour is paint times shading (square-rooted).
// UV.x runs along the piece; UV.y and UV2.x run across it, blended by UV2.y. On cords UV.y goes round.
#include "res://landing_relief.gdshaderinc"
uniform int kind; // 0 wood, 1 stone, 2 painted alloy, 3 cloth and rubber, 4 cord, 5 light
uniform vec2 grain=vec2(1.);
uniform float relief=.5;
uniform float mean=.3;
uniform float glow=1.8;
// Wrists: past this point the mesh turns smoothly to face the forearm
instance uniform vec3 wrist=vec3(0.);
instance uniform vec3 leaves=vec3(0.);
instance uniform vec3 toward=vec3(0.);
vec3 turn(vec3 v,vec3 k,float a){ return v*cos(a)+cross(k,v)*sin(a)+k*dot(k,v)*(1.-cos(a)); }
void vertex(){
 vec3 k=cross(leaves,toward);
 float s=length(k);
 if (s>.001) {
  vec3 p=VERTEX-wrist;
  float a=atan(s,dot(leaves,toward))*smoothstep(-.040,.034,dot(p,leaves));
  VERTEX=wrist+turn(p,k/s,a);
  NORMAL=turn(NORMAL,k/s,a);
 }
}
void fragment(){
 vec3 paint=COLOR.rgb*COLOR.rgb;
 ROUGHNESS=.85;
 SPECULAR=.35;
 if (kind<=2) {
  vec3 n=normalize(NORMAL), m=n;
  vec3 at=VERTEX;
  vec3 a=surface_detail(vec2(UV.y,UV.x)*grain,at,n,relief);
  vec3 b=surface_detail(vec2(UV2.x,UV.x)*grain+.37,at,m,relief);
  float w=smoothstep(.3,.7,1.-UV2.y);
  vec3 tex=mix(a,b,w);
  NORMAL=normalize(mix(n,m,w));
  float l=dot(tex,vec3(.3,.59,.11));
  if (kind==0) {
   ALBEDO=paint*mix(vec3(l),tex,.3)/mean;
   ROUGHNESS=.74;
  } else if (kind==1) {
   ALBEDO=paint*mix(vec3(l),tex,.8)/mean;
   ROUGHNESS=.5;
   SPECULAR=.55;
  } else {
   float worn=1.-smoothstep(.12,.42,l);
   ALBEDO=mix(paint*tex/mean,vec3(.19,.185,.18),worn*.8);
   METALLIC=mix(.32,.85,worn);
   ROUGHNESS=mix(.42,.34,worn)+.2*(1.-l);
  }
 } else if (kind==3) {
  float weave=sin(UV.x*2600.)*sin((UV.y+UV2.x)*2600.);
  float fade=1.-smoothstep(.0002,.0009,fwidth(UV.x));
  // Pebbled weave, so close cloth never reads as plastic
  float lump=sin(UV.x*910.+2.*sin(UV.y*700.))*sin(UV.y*830.+2.*sin(UV2.x*760.));
  vec3 n=normalize(NORMAL), m=n, at=VERTEX;
  // Scuffed and creased like worn hide
  float side=smoothstep(.3,.7,1.-UV2.y);
  vec3 scuff=surface_detail(vec2(UV.y,UV.x)*grain,at,n,relief);
  scuff=mix(scuff,surface_detail(vec2(UV2.x,UV.x)*grain+.37,at,m,relief),side*step(.0001,UV2.y));
  NORMAL=normalize(mix(n,m,side*step(.0001,UV2.y)));
  float l=clamp(dot(scuff,vec3(.3,.59,.11))/mean,.35,2.2);
  ALBEDO=paint*(1.+.14*weave*fade+.10*lump*fade)*mix(1.,l,.42);
  ROUGHNESS=.88;
  RIM=.18;
  RIM_TINT=.5;
 } else if (kind==4) {
  float twist=sin(UV.y*12.5664+UV.x*620.);
  ALBEDO=paint*(.72+.34*twist);
  ROUGHNESS=.92;
 } else {
  ALBEDO=paint;
  EMISSION=paint*glow;
  ROUGHNESS=.3;
 }
}
