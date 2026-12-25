shader_type spatial;
render_mode cull_disabled;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform vec4 base : source_color;
#include "res://landing_relief.gdshaderinc"
uniform float wet;
uniform float metal;
varying vec3 coord;
varying vec3 facing;
varying vec3 world_n;
void vertex(){
 facing=NORMAL;
 world_n=abs(MODEL_NORMAL_MATRIX*NORMAL);
 coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 uv=world_n.y>max(world_n.x,world_n.z) ? coord.xz :
  (world_n.x>world_n.z ? coord.zy : coord.xy);
 vec3 alloy=surface_detail(uv*.73+.022*texture(strata,uv*.25).rg,VERTEX,NORMAL,.46);
 float coating=dot(alloy,vec3(.3,.59,.11));
 float fleck=texture(strata,uv*2.6).r;
 float grime=texture(strata,uv*.36).r;
 float stains=texture(strata,coord.xz*.22+coord.y*.027).r;
 float scratch=texture(strata,vec2(uv.x*.31,uv.y*5.)).r;
 float chip=smoothstep(.66,.78,fleck*.56+scratch*.32+grime*.28);
 float rim=1.-max(max(abs(facing.x),abs(facing.y)),abs(facing.z));
 float worn=smoothstep(.025,.16,rim)*smoothstep(.46,.63,fleck);
 vec3 paint=base.rgb*(.52+.48*grime+.34*fleck-.2*stains);
 paint=mix(paint,vec3(.17,.18,.185),chip*.72+worn*.23);
 float soot=1.-smoothstep(.51,1.79,distance(coord,vec3(-4.15,2.5,-5.4))+grime*.94-.4);
 paint*=clamp(.25+alloy*1.57,vec3(.26),vec3(1.42));
 paint=mix(paint,alloy*.48,(1.-smoothstep(.07,.26,coating))*.74);
 ALBEDO=paint*(1.-.84*soot)*(1.-.16*wet);
 METALLIC=clamp(metal+.33*chip+.15*worn,0.,.92);
 ROUGHNESS=clamp(.28+.32*grime+.13*scratch-.16*wet+.33*soot,.2,.94);
}
