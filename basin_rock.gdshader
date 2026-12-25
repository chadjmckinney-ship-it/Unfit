shader_type spatial;
render_mode cull_disabled;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
#include "res://landing_relief.gdshaderinc"
uniform float wet;
varying vec3 pt;
varying float up;
void vertex(){
 pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 up=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
 vec2 p=pt.xz+vec2(.63,-.76)*pt.y;
 float band=texture(strata,vec2(p.x+p.y,pt.y*4.+.35*pt.x)*.12).r;
 float n=texture(strata,p*.54).r;
 float grain=texture(strata,p*2.34).r;
 float crack=1.-smoothstep(.0,.04,abs(band+.095*n-.42));
 vec3 stone=mix(vec3(.027,.029,.049),vec3(.256,.187,.149),smoothstep(.21,.93,.42*n+.58*band));
 vec3 basalt=surface_detail(p*.56+vec2(.055*band,-.13*pt.y),VERTEX,NORMAL,.91);
 float lichen=smoothstep(.41,.81,up)*smoothstep(.52,.76,grain*.36+n*.67);
 stone=mix(stone,basalt*vec3(1.52,1.39,1.33),.81);
 stone=mix(stone,vec3(.21,.201,.083),lichen*.62);
 ALBEDO=stone*(.58+.82*grain-.32*crack)*(.78+.39*max(0.,up))*(1.-wet*.33);
 ROUGHNESS=.89-.54*wet;
}
