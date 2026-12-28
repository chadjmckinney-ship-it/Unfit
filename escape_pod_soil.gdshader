shader_type spatial;
// Earth the crash turned over: the ground's own soil, darker and damp from underneath
#include "res://landing_relief.gdshaderinc"
varying vec3 at;
void vertex(){at=VERTEX;}
void fragment(){
 vec3 soil=surface_detail((at.xz+at.y*vec2(.83,-.71))*.62,VERTEX,NORMAL,.6);
 float value=dot(soil,vec3(.299,.587,.114));
 ALBEDO=mix(soil,vec3(value),.62)*vec3(1.02,.82,.68)*COLOR.rgb*1.2;
 ROUGHNESS=.86;
 SPECULAR=.3;
}
