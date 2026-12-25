shader_type spatial;
render_mode cull_disabled;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
#include "res://landing_relief.gdshaderinc"
uniform float wet;
uniform vec2 origin_offset;
varying vec3 face;
varying vec3 pt;
varying float up;
void vertex(){
 pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 pt.xz+=origin_offset;
 face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 up=face.y;
}
void fragment(){
 vec2 p=pt.xz+vec2(.63,-.76)*pt.y;
 float band=texture(strata,vec2(p.x+p.y,pt.y*4.+.35*pt.x)*.12).r;
 float n=texture(strata,p*.54).r;
 float grain=texture(strata,p*2.34).r;
 float crack=1.-smoothstep(.0,.04,abs(band+.095*n-.42));
 vec3 stone=mix(vec3(.027,.029,.049),vec3(.256,.187,.149),smoothstep(.21,.93,.42*n+.58*band));
 vec3 weight=pow(abs(face),vec3(5.));
 weight/=max(.001,dot(weight,vec3(1.)));
 vec3 tex=pt*.34+vec3(.063*band,.052*n,.11*grain);
 vec3 basalt=surface_detail(tex.zy,VERTEX,NORMAL,weight.x*.65)*weight.x;
 basalt+=surface_detail(tex.xz,VERTEX,NORMAL,weight.y*.65)*weight.y;
 basalt+=surface_detail(tex.xy,VERTEX,NORMAL,weight.z*.65)*weight.z;
 float seam=pt.y*.91+.113*pt.z+.073*pt.x+.57*band+.19*n;
 float ledge=1.-smoothstep(.006,.055+fwidth(seam),abs(fract(seam)-.5));
 basalt*=1.-.43*ledge;
 basalt+=vec3(.054,.036,.013)*smoothstep(.53,.89,band)*smoothstep(.51,.73,n);
 float lichen=smoothstep(.41,.81,up)*smoothstep(.52,.76,grain*.36+n*.67);
 stone=mix(stone,basalt*vec3(1.25,1.25,1.38),.81);
 stone=mix(stone,vec3(.21,.201,.083),lichen*.62);
 ALBEDO=stone*(.58+.82*grain-.32*crack)*(.78+.39*max(0.,up))*(1.-wet*.33);
 ROUGHNESS=.89-.54*wet;
}
