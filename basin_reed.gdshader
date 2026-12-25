shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform bool mineral;
void fragment(){
 float h=UV.y;
 float s=abs(2.*UV.x-1.);
 float grain=texture(strata,UV*vec2(1.6,.63)).r;
 float fracture=texture(strata,UV*vec2(.6,1.7)+grain*.058).r;
 float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
 float rib=1.-smoothstep(.0,.07,s);
 float vein=.5+.5*cos(56.*h-11.*s+3.*grain);
 float energy=smoothstep(.59,.99,h)*(.32+.68*fracture);
 vec3 tint=mix(vec3(.004,.068,.074),vec3(.016,.43,.234),h);
 tint=mix(tint,vec3(.45,.86,.23),smoothstep(.72,1.,h));
 float net=clamp(rib+smoothstep(.95,1.,s)+.33*pow(vein,4.),0.,1.);
 if(mineral){
  tint=mix(vec3(.012,.066,.157),vec3(.038,.68,.93),h);
  net=.16*vein+smoothstep(.61,.78,fracture)+.58*rim;
 }
 ALBEDO=tint*(.44+.62*grain+.55*fracture)+vec3(.17,.24,.13)*net;
 ROUGHNESS=.25+grain*.24;
 BACKLIGHT=tint*.58;
 EMISSION=(tint+vec3(.14,.28,.13))*(energy*1.68+net*.32+rim*.37);
}
