shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,depth_test_disabled,fog_disabled;
uniform sampler2D frame_tex:hint_screen_texture,repeat_disable,filter_linear;
uniform sampler2D scene_depth:hint_depth_texture,repeat_disable,filter_nearest;
uniform vec4 wind;
void vertex(){ POSITION=vec4(VERTEX.xy,1.,1.); }
void fragment(){
 vec2 p=SCREEN_UV;
 float depth=texture(scene_depth,p).r;
 vec4 point=INV_PROJECTION_MATRIX*vec4(p*2.-1.,depth,1.);
 float d=-point.z/max(point.w,.00001);
 vec3 dir=normalize(mat3(INV_VIEW_MATRIX)*point.xyz);
 float az=atan(dir.x,dir.z);
 float shimmer=(sin(az*216.+TIME*3.+dir.y*119.)*.47+sin(dir.y*761.+TIME*4.+sin(az*98.-TIME*2.))* .53);
 float air=smoothstep(28.,155.,d)*(1.-smoothstep(.03,.18,abs(dir.y)));
 float drift=.5+.5*sin(az*16.+TIME*.43+sin(dir.y*117.+az*5.-TIME*.65));
 float ribbon=pow(max(0.,sin(dir.y*222.+sin(az*4.+TIME*.45)*2.+sin(az*12.+TIME*.5))),7.);
 vec3 color=texture(frame_tex,p+vec2(.00028,.0029)*shimmer*air*wind.w).rgb;
 float sand=(.011+.19*wind.y)*drift*(.46+.54*ribbon)*smoothstep(7.,52.,d)*(1.-smoothstep(.0,.15,abs(dir.y+.04)));
 ALBEDO=mix(color,vec3(.84,.365,.133)*(.22+.78*wind.z),sand*wind.x);
 ALPHA=1.;
}
