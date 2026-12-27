shader_type spatial;
varying vec3 local;
void vertex(){ local=VERTEX; }
float grain(vec3 p){
 vec3 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 vec4 n=dot(i,vec3(1.,57.,113.))+vec4(0.,57.,113.,170.);
 vec4 a=mix(fract(sin(n)*43758.54),fract(sin(n+1.)*43758.54),f.x);
 return mix(mix(a.x,a.y,f.y),mix(a.z,a.w,f.y),f.z);
}
void fragment(){
 float chips=grain(local*17.)*.61+grain(local*72.)*.39;
 float fold=grain(local*3.8)*.69+chips*.34;
 float vein=abs(fract(dot(local,vec3(-.94,2.6,.58))+fold)-.5);
 float seam=1.-smoothstep(.075,.155,vein);
 vec3 slate=mix(vec3(.034,.021,.035),vec3(.235,.18,.18),chips*chips);
 vec3 rust=mix(vec3(.37,.055,.015),vec3(.99,.52,.15),smoothstep(.35,.78,chips));
 ALBEDO=mix(slate,rust,seam);
 METALLIC=.09+seam*.29;
 ROUGHNESS=.89-seam*.39;
}
