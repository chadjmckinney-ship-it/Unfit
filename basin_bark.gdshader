shader_type spatial;
render_mode cull_disabled;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
#include "res://landing_relief.gdshaderinc"
uniform float wet;
instance uniform float cut_y = -100.;
varying float height;
void vertex(){height=VERTEX.y;}
void fragment(){
 if(height<cut_y) discard;
 vec2 q=UV;
 float swell=texture(strata,q*vec2(.42,.042)).r;
 float drift=.38*sin(q.y*2.3+5.*q.x)+swell;
 float furrow=texture(strata,vec2(1.8*q.x+.06*drift,q.y*.08)).r;
 float lines=texture(strata,vec2(5.2*q.x+.14*drift,q.y*.18)).r;
 float grain=texture(strata,q*vec2(9.,.73)).r;
 float ridges=.44*furrow+.27*lines+.14*grain+.15*swell;
 vec3 bark=mix(vec3(.024,.01,.02),vec3(.265,.139,.094),smoothstep(.23,.81,ridges));
 vec2 uv=vec2(2.*q.x+.075*drift,-.52*q.y);
 vec3 wood=surface_detail(uv,VERTEX,NORMAL,.85);
 float moss=(1.-smoothstep(.08,.79,height))*smoothstep(.52,.75,furrow+.32*grain);
 vec3 tint=mix(vec3(1.18,1.21,1.34),vec3(.81,2.36,1.39),moss);
 ALBEDO=(wood*tint*(.35+1.34*ridges)+bark*.25)*COLOR.rgb*(1.-wet*.32);
 EMISSION=ALBEDO*.066;
 ROUGHNESS=.92-wet*.46;
}
