// World-space ripple from the last ground strike, including origin shifts.
uniform vec4 hoof_wave=vec4(0.);
vec2 footfall(vec2 at){
 if(hoof_wave.w<=0.) return vec2(0.);
 vec2 delta=at-hoof_wave.xy;
 float d=length(delta);
 float t=hoof_wave.z-d*.032;
 float shake=sin(clamp(t,0.,.76)*20.)*(1.-smoothstep(.0,.76,t));
 return delta/max(d,.1)*shake*hoof_wave.w*(1.-smoothstep(3.,17.,d));
}
