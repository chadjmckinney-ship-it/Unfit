shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// The Living Filter and loose heart amber, painted by art/living_filter.py. relief holds roughness, slope (green and alpha)
// and what glows (blue). The paint's alpha is how much light comes through.
// UV2.x: 0 root, 1 amber, 2 a cap, 3 iron. On a cap UV2.y is how far out from its own middle a spot is.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
// 1 breathing for a sealed room, 0 waiting for one
instance uniform float alive=1.;
varying float cap;
varying float amber;
varying float iron;
void vertex(){
 iron=step(2.5,UV2.x);
 cap=step(1.5,UV2.x)*(1.-iron);
 amber=step(.5,UV2.x)*step(UV2.x,1.5);
 float out_=UV2.y;
 // A slow breath: the edges of the caps lift and settle
 VERTEX.y+=cap*out_*out_*.0085*sin(TIME*1.15-out_*1.3+VERTEX.x*2.)*alive;
 if(IN_SHADOW_PASS && cap>.5) VERTEX-=NORMAL*.004;
}
void fragment(){
 vec4 c=texture(paint,UV);
 vec4 r=texture(relief,UV);
 if(!FRONT_FACING) NORMAL=-NORMAL;
 float open=COLOR.a;
 vec3 tone=c.rgb*COLOR.rgb*2.;
 ALBEDO=tone*mix(.60,1.,smoothstep(.05,.6,open));
 BACKLIGHT=tone*c.a*.32;
 float breath=.86+.14*sin(TIME*1.15);
 float wave=.82+.18*sin(TIME*1.15-UV2.y*4.);
 vec3 teal=mix(vec3(.0,.42,.38),vec3(.22,1.,.86),smoothstep(.30,.85,r.b))*r.b*wave*mix(.22,1.25,alive);
 vec3 fire=mix(vec3(1.,.17,.004),mix(vec3(1.,.24,.012),vec3(1.,.50,.075),r.b*r.b),amber)*r.b*breath*mix(.40,1.55,alive)*mix(.8,1.,amber);
 EMISSION=mix(fire,teal,cap)*(1.-iron);
 NORMAL_MAP=vec3(r.a,r.g,1.);
 ROUGHNESS=r.r;
 METALLIC=iron*.62;
 SPECULAR=mix(.36,.55,max(iron,amber));
 AO=mix(.12,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.4;
 RIM=.08*(1.-iron);
 RIM_TINT=.6;
}
