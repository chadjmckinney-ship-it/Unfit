shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_schlick_ggx;
// One layer of the Weatherjack's coat. The body is drawn again a few times, each a little further out, keeping only
// the hairs that reach that far. up says how far out this layer is, 0 to 1.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D strands : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float up=.5;
// Metres of fur at its longest, and how many times the strands repeat across the sheet
uniform float reach=.015;
uniform float fine=30.;
instance uniform float stripped : instance_index(0)=0.;
instance uniform float charge : instance_index(1)=0.;
instance uniform float blaze : instance_index(2)=0.;
varying float left;
varying float dye;
void vertex(){
 float thick=COLOR.r*2.;
 // UV2.y is which way it is combed, as a turn from the skin's own grain
 vec3 comb=TANGENT*cos(UV2.y)+BINORMAL*sin(UV2.y);
 // Static lifts it off the skin
 float lean=mix(1.05,.25,charge);
 vec3 way=normalize(NORMAL+comb*lean*(.45+.75*up));
 VERTEX+=way*thick*reach*up;
 left=thick;
 vec3 faced=CUSTOM1.xyz*2.-1.;
 dye=blaze*.85*(1.-smoothstep(.013,.022,abs(CUSTOM0.x)))*smoothstep(-.05,.3,faced.y+.7*faced.z);
 // Fur casts no shadow of its own, and hide that has been taken off has none
 if(IN_SHADOW_PASS || stripped>.5) VERTEX=vec3(0.);
}
void fragment(){
 if(left<.03) discard;
 vec4 s=texture(strands,UV*fine);
 float lock=texture(strands,UV*fine*.21+.3).g;
 // Hairs taper to a point, and gather in locks
 float tall=s.r*(.62+.62*lock);
 // It thins out before it stops
 if(tall*smoothstep(.02,.16,left+.10*(s.b-.5))<up) discard;
 vec3 tone=texture(paint,UV).rgb;
 tone=mix(tone,vec3(.05,.42,.5)*(.4+1.4*dot(tone,vec3(.33))),dye);
 // Deep fur is dark at the roots. Where it is short there are no depths to be dark
 ALBEDO=tone*mix(mix(1.,.62,smoothstep(.08,.55,left)),mix(1.,1.12,smoothstep(.08,.55,left)),up)*(.88+.24*s.b);
 ROUGHNESS=.82;
 SPECULAR=.22;
 AO=mix(.35,1.,up)*mix(.3,1.,smoothstep(0.,.9,COLOR.a));
 AO_LIGHT_AFFECT=.35;
 RIM=.34;
 RIM_TINT=.75;
 BACKLIGHT=tone*.22*up;
}
