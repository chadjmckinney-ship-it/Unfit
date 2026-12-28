shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
// Stormglass: turquoise glass grown by lightning, cut and fired into panes. UV runs across each pane.
// UV2.y of 1 or more marks lantern glass, lit from inside.
uniform float shine=.07;
float hash(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5453); }
float soft(vec2 p){
 vec2 i=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
varying vec3 at;
void vertex(){ at=VERTEX; }
void fragment(){
 float lamp=step(1.,UV2.y);
 vec2 own=floor(NODE_POSITION_WORLD.xz);
 vec2 pour=vec2(at.x+at.z,at.y);
 mat2 turn=mat2(vec2(.80,.60),vec2(-.60,.80));
 // Thick and thin, as it cooled: long swells, then the fine ripple you see light through
 float swell=soft(turn*pour*vec2(3.1,4.6)+own);
 float ripple=soft(turn*pour*vec2(9.,15.)+own+11.)*.6+soft(turn*turn*pour*27.+own+3.)*.4;
 float seed=smoothstep(.86,.97,soft(pour*61.+own))*.8; // bubbles caught in it
 float depth=clamp(.62*swell+.38*ripple,0.,1.);
 vec3 thin=vec3(.24,.74,.68);
 vec3 thick=vec3(.01,.24,.29);
 vec3 tint=mix(thick,thin,depth);
 tint=mix(tint,vec3(.62,.90,.86),seed*.7);
 vec2 rim=min(UV,1.-UV);
 float edge=1.-smoothstep(.0,.10,min(rim.x,rim.y));
 ALBEDO=mix(tint*(1.-.35*edge),vec3(.95,.52,.16),lamp);
 ALPHA=mix(.66+.20*(1.-depth)+.10*edge,.80,lamp);
 ROUGHNESS=mix(.10+.16*ripple,.35,lamp);
 SPECULAR=.55;
 METALLIC=0.;
 NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(ripple-.5,soft(turn*pour*11.+own+31.)-.5,0.,0.)).xyz*.10);
 // It holds the light and gives it back blue-green
 float face=pow(clamp(dot(NORMAL,VIEW),0.,1.),1.5);
 vec3 held=tint*(shine+.30*depth*depth)*(.75+.25*face);
 vec3 flame=mix(vec3(1.,.30,.04),vec3(1.,.68,.28),face)*(.35+1.2*face);
 EMISSION=mix(held,flame,lamp);
}
