shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://landing_relief.gdshaderinc"

uniform bool cinderwood=false;

float hash(vec2 p) {
 vec3 t=fract(p.xyx*vec3(.1031,.11369,.13787));
 t+=dot(t,t.yzx+19.19);
 return fract((t.x+t.y)*t.z);
}

float noise2(vec2 p) {
 vec2 i=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
            mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}

void fragment(){
 float seed=UV2.x;
 float tone=fract(seed*.917);
 vec3 wood;
 if(UV2.y>.5){
  vec2 p=UV;
  vec2 q=p-.15*vec2(sin(4.*seed),cos(3.*seed));
  q.y*=.92+.16*fract(seed*.37);
  float r=length(q);
  float edge=length(p);
  float wav=noise2(p*4.+seed)-.5;
  float fleck=noise2(p*55.+seed);
  float growth=(r+.042*wav+.02*sin(13.*r+seed))*(10.+fract(seed*.24)*7.);
  float rings=smoothstep(.55,.96,sin(growth*6.283))*(1.-smoothstep(.13,.55,fwidth(growth)));
  float cut=noise2(vec2(p.x*9.,(p.y+.33*p.x)*98.)+seed);
  float sap=smoothstep(.53,.85,r+wav*.16);
  wood=mix(vec3(.39,.155,.064),vec3(.76,.453,.218),sap*.69+.31*tone);
  wood*=.86+.17*cut+.19*fleck-.24*rings+.15*wav;
  // Radial checks widen towards the edge of a drying cut.
  int splits=int(fract(seed*.31)*3.45);
  for(int i=0;i<splits;i++){
   float a=seed*4.+float(i)*2.11+sin(seed+float(i));
   vec2 d=vec2(cos(a),sin(a));
   float along=dot(q,d);
   float across=dot(q,vec2(-d.y,d.x))+.058*wav+.012*sin(along*27.+seed)+.005*sin(along*69.);
   float start=.16+.58*fract(seed*3.13+float(i)*.29);
   float width=.002+.011*smoothstep(start,1.,along);
   float crack=(1.-smoothstep(width,width+max(.006,fwidth(across)),abs(across)))*smoothstep(start,start+.12,along);
   wood*=1.-.87*crack;
  }
  float rim=smoothstep(.851,.892,edge+.059*wav+.055*fleck);
  wood=mix(wood,vec3(.083,.037,.022)*(.57+fleck),rim);
  wood*=1.-.32*smoothstep(.73,1.,edge);
 }else{
  // Bend the grain around an occasional branch scar. Use the same painted
  // bark swatch as Landfall, with dry ridges and patches of exposed sapwood.
  vec2 p=UV;
  vec2 knot=(p-vec2(.12+.74*fract(seed*.78),.14+.72*fract(seed*.34)))*vec2(17.,12.);
  float d=length(knot);
  p.x+=.035*knot.x*exp(-d*d*.62)+.009*sin(p.y*8.+seed);
  vec2 uv=p*(UV2.y<-.5 ? vec2(1.04,2.69) : vec2(1.55,1.21))+seed;
  vec3 bark=surface_detail(uv,VERTEX,NORMAL,.87);
  float flake=noise2(vec2(p.x*32.,p.y*8.)+seed);
  float fine=noise2(p*vec2(97.,18.)+seed);
  float furrow=smoothstep(.35,.7,flake*.68+fine*.32);
  float grey=dot(bark,vec3(.32,.56,.12));
  wood=mix(bark,grey*vec3(1.32,.86,.67),.66)*(.65+.45*furrow+.26*tone);
  float peel=smoothstep(.74,.85,noise2(p*vec2(12.,4.)+seed)*.72+flake*.21+fine*.14);
  wood=mix(wood,vec3(.38,.177,.08)*(.48+.56*fine),peel*.8);
  if(fract(seed*.61)>.31){
   float scar=1.-smoothstep(.55,1.,d+.27*(fine-.5));
   wood=mix(wood,vec3(.18,.079,.033)*(.68+.28*cos(18.*d)+.22*fine)*smoothstep(.04,.36,d),scar);
  }
 }
 if(cinderwood){
  if(UV2.y>.5){
   float r=length(UV);
   wood*=mix(vec3(1.24,.42,.32),vec3(1.17,.84,.45),smoothstep(.54,.85,r));
  }else{
   float ridge=noise2(UV*vec2(24.,3.)+seed);
   wood=wood*vec3(.91,.34,.65)+vec3(.16,.029,.009)*smoothstep(.63,.83,ridge);
  }
 }
 ALBEDO=wood;
 ROUGHNESS=.92;
 SPECULAR=.19;
}
