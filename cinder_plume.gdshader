shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
instance uniform float age=0.;
varying float fade;
varying float grain;
void vertex(){
 vec4 seed=INSTANCE_CUSTOM;
 float t=age-seed.x*2.48;
 float f=clamp(t/1.52,0.,1.);
 float a=seed.y*6.283185+f*.54;
 grain=step(.15,seed.w);
 float spread=(.04+3.42*f)*sqrt(seed.z);
 vec3 p=vec3(cos(a)*spread,2.38*f-2.94*f*f+sin(a*3.+f)*f*.6,sin(a)*spread);
 vec4 centre=MODELVIEW_MATRIX*vec4(p,1.);
 float size=mix(.31+1.3*f,.018+.059*seed.w,grain);
 centre.xy+=VERTEX.xy*size;
 POSITION=PROJECTION_MATRIX*centre;
 fade=smoothstep(0.,.12,t)*(1.-smoothstep(.67,1.,f));
}
void fragment(){
 float r=length(UV-.5)*2.;
 float dust=pow(max(0.,1.-r*r),3.);
 ALBEDO=mix(vec3(1.,.4,.029),vec3(2.9,1.58,.16),grain);
 ALPHA=dust*fade*mix(.15,1.,grain);
}
