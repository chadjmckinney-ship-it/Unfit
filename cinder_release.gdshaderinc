// Match gill spray and individual grains along the same wind-bent path.
vec3 release_point(vec4 cap,float sector,float phase){
 float angle=sector*2.094+sin(cap.x)*2.+.075;
 vec3 dir=vec3(cos(angle),0.,sin(angle));
 vec3 drift=vec3(4.2*phase,-.24-7.8*phase*phase,6.1*phase);
 return cap.xyz+cap.w*(dir*(3.99+phase*2.3)+drift);
}
