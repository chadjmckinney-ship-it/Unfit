shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_schlick_ggx;
// UV2.x is 0 for glass and 1 for juice
void fragment(){
 float juice=step(.5,UV2.x);
 float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),2.2);
 ALBEDO=mix(vec3(.58,.68,.64),vec3(.36,.092,.003),juice);
 EMISSION=vec3(.13,.036,.001)*juice;
 ROUGHNESS=.06;
 SPECULAR=.55;
 ALPHA=mix(.02+.30*rim,.90,juice);
}
