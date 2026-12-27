shader_type spatial;
uniform bool end_grain=false;
varying vec3 point;
void vertex(){ point=VERTEX; }
float hash(vec2 q){return fract(sin(dot(q,vec2(16.73,47.14)))*12875.11);}
float grain(vec2 q){
 vec2 i=floor(q), f=fract(q);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
 float a=atan(point.z,point.x+.00001);
 if(end_grain){
  vec2 p=point.xz;
  float r=length(p);
  float fiber=grain(p*vec2(18.,112.));
  float rings=sin(118.*r+sin(a*7.)+.52*sin(a*13.)+1.6*grain(p*13.));
  vec3 wood=mix(vec3(.28,.027,.019),vec3(.88,.32,.084),.35+.36*grain(p*4.)+.24*rings);
  float crack=smoothstep(.992,1.,cos(5.*a+.17*sin(r*20.)))*smoothstep(.12,.34,r);
  ALBEDO=wood*(.63+.49*fiber)*(1.-.8*crack);
 }else{
  vec2 uv=vec2(a+.06*sin(5.*point.y+3.*a),point.y);
  float flake=grain(uv*vec2(17.,2.3));
  float fine=grain(uv*vec2(66.,13.));
  float vein=smoothstep(.73,.88,flake*.68+fine*.32);
  ALBEDO=mix(vec3(.018,.009,.02),vec3(.20,.041,.024),flake*flake)*(.45+fine)+vec3(.48,.12,.009)*vein;
 }
 ROUGHNESS=.86;
 SPECULAR=.21;
}
