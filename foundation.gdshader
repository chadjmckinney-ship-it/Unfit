shader_type spatial;
render_mode cull_disabled;
#include "res://landing_relief.gdshaderinc"
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;

void fragment(){
 vec2 p=UV;
 float n=texture(strata,p*.43).r;
 float fleck=texture(strata,p*3.25).r;
 vec3 rock=surface_detail(p*.46+vec2(n*.008),VERTEX,NORMAL,.52);
 float lightness=dot(rock,vec3(.26,.64,.1));
 vec3 mineral=mix(vec3(lightness),rock,.43);
 ALBEDO=COLOR.rgb*(.35+mineral*2.75)*(.73+.32*n+.23*fleck);
 ROUGHNESS=.92;
 SPECULAR=.19;
}
