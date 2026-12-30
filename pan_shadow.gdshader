shader_type spatial;
// A flying animal's shadow on the mirrored salt. The salt makes its own light, so the sun's own shadows don't show on it.
// Drawn over whatever is already there, inside a box round the place where the shadow lands.
render_mode unshaded, blend_mul, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D depth_ : hint_depth_texture, filter_nearest, repeat_disable;
// Its bones as rods: one end and how thick, then the other
uniform vec4 from_[14];
uniform vec4 to_[14];
uniform int rods=0;
uniform vec3 sun=vec3(0.,1.,0.);
uniform vec3 middle;
uniform float soft=.2;
uniform float strength=0.;
void fragment(){
 float z=texture(depth_,SCREEN_UV).r;
 vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 vec3 p=(INV_VIEW_MATRIX*vec4(v.xyz/v.w,1.)).xyz;
 vec3 box=abs((inverse(MODEL_MATRIX)*vec4(p,1.)).xyz);
 float dark=0.;
 // Nothing on the sunny side of it, and not itself
 if(max(box.x,max(box.y,box.z))<.5 && dot(p-middle,sun)<-.45){
  vec3 x=normalize(cross(sun,vec3(0.,1.,0.)));
  vec3 y=cross(x,sun);
  vec2 q=vec2(dot(p,x),dot(p,y));
  float least=99.;
  for(int i=0;i<rods;i++){
   vec2 a=vec2(dot(from_[i].xyz,x),dot(from_[i].xyz,y));
   vec2 b=vec2(dot(to_[i].xyz,x),dot(to_[i].xyz,y))-a;
   float t=clamp(dot(q-a,b)/max(dot(b,b),.0001),0.,1.);
   least=min(least,length(q-a-b*t)-mix(from_[i].w,to_[i].w,t));
  }
  dark=(1.-smoothstep(-soft*.7,soft,least))*strength;
 }
 ALBEDO=mix(vec3(1.),vec3(.16,.23,.34),dark);
}
