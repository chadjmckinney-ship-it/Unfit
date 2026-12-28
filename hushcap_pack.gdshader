shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// The pack made from two Hushcap crowns, painted by art/hushcap_pack.py on the same kind of sheet as its owner.
// UV2.x says what a spot is: 0 bark or leather, 1 gills, 2 brass, 3 resin. UV2.y is 0, or which of the four sets of
// shoulder straps it belongs to: over a shirt, a hide vest, a Scout vest or an Amberguard plate.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform float fit=0.;
void vertex(){
 // Straps for something else you might be wearing fold away to nothing
 if(UV2.y>.5 && abs(UV2.y-fit)>.5) VERTEX=vec3(0.,1.3,-.3);
}
void fragment(){
 vec4 c=texture(paint,UV);
 float gill=step(.5,UV2.x)*step(UV2.x,1.5);
 float brass=step(1.5,UV2.x)*step(UV2.x,2.5);
 float amber=step(2.5,UV2.x);
 if(gill>.5 && c.a<.2) discard;
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec4 r=texture(relief,UV);
 float open=COLOR.a;
 vec3 tone=c.rgb*COLOR.rgb*2.;
 ALBEDO=tone*mix(.55,1.,smoothstep(.05,.6,open));
 BACKLIGHT=tone*gill*.4;
 EMISSION=tone*r.b*(gill*.35+amber*1.1);
 NORMAL_MAP=vec3(r.a,r.g,1.);
 ROUGHNESS=r.r;
 METALLIC=brass*.75;
 SPECULAR=mix(.22,.6,max(amber,brass));
 AO=mix(.15,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.4;
}
