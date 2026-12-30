shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float night;

// The iris, pupil and glints travel together on each vertex-painted lens.
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.336;
 SPECULAR=.25;
 EMISSION=COLOR.rgb*(.14+.25*night);
}
