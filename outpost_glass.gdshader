shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
// Old window panes and lantern glass. UV runs across each pane, UV2.y is how brightly it is lit from behind.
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
 vec2 rim=min(UV,1.-UV);
 float lamp=step(1.,UV2.y);
 // Each window is poured a little differently
 vec2 own=floor(NODE_POSITION_WORLD.xz);
 vec2 pour=vec2(at.x+at.z,at.y);
 mat2 turn=mat2(vec2(.80,.60),vec2(-.60,.80)); // turned so the pattern never lines up with the frame
 float ripple=soft(turn*pour*vec2(5.,8.)+own)*.62+soft(turn*turn*pour*13.+own+17.)*.38;
 float dirt=soft(UV*5.+own)*.6+soft(UV*19.)*.4;
 float soot=1.-smoothstep(.0,.30,min(rim.x,rim.y)+.10*(dirt-.5));
 float film=clamp(.58+.22*dirt+.42*soot,0.,1.);
 vec3 amber=mix(vec3(.26,.095,.020),vec3(.045,.022,.011),clamp(soot*.85+dirt*.35,0.,1.));
 ALBEDO=mix(amber,vec3(.9,.45,.12),lamp);
 ALPHA=mix(film,.72,lamp);
 ROUGHNESS=.30+.30*dirt*(.4+soot);
 SPECULAR=.35;
 METALLIC=0.;
 NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(ripple-.5,soft(turn*pour*7.+own+31.)-.5,0.,0.)).xyz*.03);
 // Firelight pools low in a window and stands in the middle of a lantern
 vec2 from=(UV-vec2(.5,.72))*vec2(1.,.8);
 float pool=exp(-dot(from,from)*5.)*(.55+.9*ripple);
 float core=exp(-pow((UV.y-.60)*3.6,2.));
 float face=pow(clamp(dot(NORMAL,VIEW),0.,1.),2.2);
 vec3 window=mix(vec3(1.,.26,.035),vec3(1.,.46,.11),pool)*(.10+pool)*(1.-.85*soot)*UV2.y*1.5;
 vec3 flame=mix(vec3(1.,.28,.035),vec3(1.,.66,.26),core*face)*(.16+1.15*core*face);
 EMISSION=mix(window,flame,lamp);
}
