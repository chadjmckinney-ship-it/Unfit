shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Red marks light standing up out of a ring; the rest is glass round a crystal.
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;

void fragment(){
 float ray=texture(strata,vec2(UV.x*3.,TIME*.02)).r;
 float up=smoothstep(.45,.75,ray)*pow(clamp(1.-UV.y,0.,1.),2.2)*.3;
 float facing=abs(dot(NORMAL,VIEW));
 float glass=.02+.42*pow(clamp(1.-facing,0.,1.),3.)+.12*smoothstep(.46,.5,fract(UV.x*6.+.5))*smoothstep(.62,.58,fract(UV.x*6.+.5));
 ALBEDO=mix(vec3(.22,.8,.95)*glass,vec3(.08,.75,.95)*up,COLOR.r);
}
