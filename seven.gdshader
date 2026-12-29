shader_type spatial;
// The eyeball is a still shell. The iris slides across it, the lids shade it.
uniform sampler2D eye : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 gaze;
uniform float night;

void fragment(){
 vec3 paint=texture(eye,UV-vec2(gaze.x,-gaze.y)).rgb*COLOR.rgb;
 vec2 p=(UV-vec2(gaze.x,-gaze.y)-.5)*48.;
 float glint=1.-smoothstep(.75,1.25,length(p-vec2(-2.3,-2.5)));
 glint+=.45*(1.-smoothstep(.35,.7,length(p-vec2(2.1,1.9))));
 ALBEDO=paint;
 ROUGHNESS=.42;
 SPECULAR=.18;
 EMISSION=paint*(.07+.1*night)+vec3(.8,.76,.7)*glint*COLOR.r;
}
