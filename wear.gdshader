shader_type spatial;
render_mode cull_disabled;
// Clothes and armour painted from their concept sheets (art/wear/tailor.py). The relief is stored in the figure's own
// axes, because he stands in one pose.
uniform sampler2D paint:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D relief:filter_linear_mipmap_anisotropic;
uniform float metal=0.;
uniform float shine=.28;
uniform float glow=0.;
// Trousers end here when a tall boot is worn over them
uniform float hem=-9.;
varying float up;
void vertex(){ up=VERTEX.y; }
void fragment(){
 if(up<hem) discard;
 vec4 c=texture(paint,UV);
 vec4 r=texture(relief,UV);
 vec3 n=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(r.xyz*2.-1.,0.)).xyz);
 vec3 g=normalize(NORMAL);
 // Where the relief and the shape disagree (thin edges), the shape wins
 n=normalize(mix(g,n,smoothstep(.15,.5,dot(n,g))));
 NORMAL=FRONT_FACING?n:g;
 ALBEDO=c.rgb;
 ROUGHNESS=c.a;
 METALLIC=metal;
 SPECULAR=shine;
 EMISSION=c.rgb*r.a*glow;
}
