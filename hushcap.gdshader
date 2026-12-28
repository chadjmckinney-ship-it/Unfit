shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// The Hushcap's own skin, painted by art/hushcap.py. Laid out as in beast_painted.gdshader, plus how much light
// comes through each spot in the paint's alpha: none on bark, about half in the gills, next to nothing where they are torn away.
// UV2.x is 2 on the cap, which goes when it is cut off, and 3 on the roots it grows as a stump. UV2.y is 0, or on the
// cap 1 plus how far out from the crown that bit is.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
// How brightly the resin burns: 0 once it is dead or broken out, more than 1 when it means it
instance uniform float lit=1.;
instance uniform float stripped=0.;
varying vec3 rest;
void vertex(){
 rest=CUSTOM0.xyz;
 float far=max(UV2.y-1.,0.);
 if(far>.6 && UV2.x>1.5) VERTEX.y+=sin(TIME*1.3+rest.x*4.+rest.z*3.)*.006*(far-.6);
 // Each side of the cap casts its shadow from just behind itself, or it speckles
 if(IN_SHADOW_PASS && far>0.) VERTEX-=NORMAL*.008;
}
void fragment(){
 float cap=step(1.5,UV2.x)*step(UV2.x,2.5);
 if(stripped>.5 && cap>.5) discard;
 vec4 c=texture(paint,UV);
 float gill=step(1.75,UV2.x)*step(UV2.x,2.5)*smoothstep(.2,.45,c.a);
 if(UV2.y>1.98 && c.a<.2 && c.a>.004) discard;
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec4 r=texture(relief,UV);
 float open=COLOR.a;
 // It lives in deep shade, so the bark is laid on paler than it was painted
 vec3 tone=c.rgb*COLOR.rgb*2.*mix(1.35,1.1,gill);
 ALBEDO=tone*mix(.62,1.,smoothstep(.05,.6,open));
 BACKLIGHT=tone*gill*.40;
 float breath=.86+.14*sin(TIME*1.25+rest.y*2.);
 vec3 resin=mix(vec3(1.,.26,.015),vec3(1.,.55,.09),r.b)*r.b*.95*breath*max(lit,0.);
 EMISSION=mix(resin,tone*r.b*.30,gill)+tone*.05;
 NORMAL_MAP=vec3(r.a,r.g,1.);
 ROUGHNESS=r.r;
 SPECULAR=mix(.40,.25,gill);
 AO=mix(.12,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.4;
 RIM=.12;
 RIM_TINT=.6;
}
