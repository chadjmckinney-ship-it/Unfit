shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The Kiln and the Brick Forge, from the kitchen's stack of surfaces. UV2 picks the surface and carries the firelight baked on it;
// vertex colour is its tone (half scale) and vertex alpha how open to the light it is.
uniform sampler2DArray skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray relief : repeat_enable, filter_linear_mipmap_anisotropic;
// 0 cold, 1 burning
instance uniform float heat : hint_range(0.,1.)=0.;
// The Kiln has a firing chamber behind its mouth. The Brick Forge, which shares this, has an open fire
uniform bool chamber=true;
const float COAL=9.;
varying flat float beat;
varying vec3 spot;

void vertex(){
 spot=VERTEX;
 vec3 at=MODEL_MATRIX[3].xyz;
 float t=TIME+fract(at.x*.37+at.z*.71)*40.;
 beat=.88+.07*sin(t*6.1)+.04*sin(t*11.3+1.3)+.04*sin(t*2.7);
}

void fragment(){
 float layer=floor(UV2.x+.5);
 vec4 c=texture(skin,vec3(UV,layer));
 vec4 r=texture(relief,vec3(UV,layer));
 float open=COLOR.a;
 vec3 tone=c.rgb*COLOR.rgb*2.;
 float grime=1.-smoothstep(.10,.70,open);
 tone*=mix(vec3(1.),vec3(.50,.43,.38),grime);
 ALBEDO=tone;
 METALLIC=r.r*(1.-.5*grime);
 ROUGHNESS=clamp(c.a+.15*grime,.12,1.);
 SPECULAR=.36;
 NORMAL_MAP=vec3(r.a,r.g,1.);
 NORMAL_MAP_DEPTH=1.;
 AO=mix(.10,1.,smoothstep(.0,.95,open));
 AO_LIGHT_AFFECT=.42;
 vec3 glow=vec3(0.);
 if(abs(layer-COAL)<.5){
  float pulse=.62+.38*sin(TIME*1.7+UV.x*9.+UV.y*13.);
  glow=mix(vec3(1.,.13,.012),vec3(1.,.50,.10),smoothstep(.3,1.,r.b))*r.b*(1.7+1.1*pulse);
 }
 // The firing chamber: red at the mouth, orange and then near white at the back
 vec2 span=vec2(spot.x+.38,max(spot.y-.80,0.));
 if(chamber&&length(span)<.285&&spot.y>.60&&spot.z>-.52&&spot.z<.80){
  float deep=smoothstep(.74,.12,spot.z);
  glow+=(.25+tone)*mix(vec3(.9,.10,.012),vec3(1.,.47,.12),deep)*deep*beat*2.3;
 }
 EMISSION=heat*(tone*vec3(1.,.43,.115)*UV2.y*beat*3.2+glow);
}
