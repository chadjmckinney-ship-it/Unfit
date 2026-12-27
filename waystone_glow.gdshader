shader_type spatial;
// Light in a cut groove: nearly white where you look straight at it, deep cyan where it thins out.
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;

void fragment(){
 float n=texture(strata,UV*.7+vec2(TIME*.012,0.)).r;
 ALBEDO=vec3(.01,.1,.12);
 EMISSION=mix(vec3(.0,.42,.6),vec3(.05,.78,.95),smoothstep(.36,.64,n))*1.25;
 ROUGHNESS=.4;
}
