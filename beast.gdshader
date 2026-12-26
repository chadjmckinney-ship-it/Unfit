shader_type spatial;
// Vertex colour carries the paint (square-rooted, so darks stay smooth) and shading in alpha.
// UV.x is 1 where the hide comes off, 2 on hair and spines, which go with it. UV.y is the tame mark.
uniform float skinned=0.;
// Muscle fibre: strands a metre, and how strongly they show. Bigger animals want coarser, fainter ones.
uniform float fibre=70.;
uniform float streak=1.;
instance uniform float blaze=0.;
varying vec3 at;
void vertex(){ at=VERTEX; }
void fragment(){
 vec3 paint=COLOR.rgb*COLOR.rgb;
 float grain=(sin(at.z*fibre+.9*sin(at.y*fibre*.44))*.5+.5)*streak;
 vec3 flesh=mix(vec3(.46,.105,.09),vec3(.55,.18,.145),grain*grain)*COLOR.a;
 if (skinned>.5 && UV.x>1.4) discard;
 float bare=skinned*min(UV.x,1.);
 paint=mix(paint,vec3(.05,.42,.5)*COLOR.a,blaze*UV.y);
 ALBEDO=mix(paint,flesh,bare);
 ROUGHNESS=mix(.82,.42,bare);
 SPECULAR=.35;
 RIM=.22;
 RIM_TINT=.6;
}
