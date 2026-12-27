shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// One material for the whole kitchen. UV2 picks the surface and carries the firelight baked on it;
// vertex colour is its tone (half scale) and vertex alpha how open to the light it is.
uniform sampler2DArray skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray relief : repeat_enable, filter_linear_mipmap_anisotropic;
varying flat float beat;

void vertex(){
 vec3 at=MODEL_MATRIX[3].xyz;
 float t=TIME+fract(at.x*.37+at.z*.71)*40.;
 beat=.86+.08*sin(t*7.3)+.05*sin(t*12.7+1.3)+.05*sin(t*3.1);
}

void fragment(){
 float layer=floor(UV2.x+.5);
 vec4 c=texture(skin,vec3(UV,layer));
 vec4 r=texture(relief,vec3(UV,layer));
 float open=COLOR.a;
 vec3 tone=c.rgb*COLOR.rgb*2.;
 // Dust and soot settle where little light gets in
 float grime=1.-smoothstep(.12,.72,open);
 tone*=mix(vec3(1.),vec3(.52,.44,.38),grime);
 ALBEDO=tone;
 METALLIC=r.r*(1.-.5*grime);
 ROUGHNESS=clamp(c.a+.18*grime,.12,1.);
 SPECULAR=.42;
 NORMAL_MAP=vec3(r.a,r.g,1.);
 NORMAL_MAP_DEPTH=1.;
 AO=mix(.10,1.,smoothstep(.0,.95,open));
 AO_LIGHT_AFFECT=.42;
 // Copper mirrors the dim warm room it hangs in more than the sky outside
 if(layer>3.5&&layer<4.5) RADIANCE=vec4(.105,.062,.036,.68);
 vec3 heat=mix(vec3(1.,.13,.012),vec3(1.,.50,.10),smoothstep(.3,1.,r.b))*r.b;
 float pulse=.62+.38*sin(TIME*1.7+UV.x*9.+UV.y*13.);
 EMISSION=tone*vec3(1.,.43,.115)*UV2.y*beat*3.2+heat*(2.6+1.6*pulse);
}
