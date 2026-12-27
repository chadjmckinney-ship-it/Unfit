shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying flat float seed;
float hash(vec2 p){ p=fract(p*vec2(127.1,311.7)); p+=dot(p,p+34.53); return fract(p.x*p.y); }
float noise(vec2 p){
 vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
 // Turns to face you, but always stands upright
 vec3 at=MODEL_MATRIX[3].xyz;
 vec3 to=CAMERA_POSITION_WORLD-at;
 to.y=0.;
 vec3 z=normalize(to+vec3(.0001,0.,0.));
 vec3 x=normalize(cross(vec3(0,1,0),z));
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(x,0),vec4(0,1,0,0),vec4(z,0),vec4(at,1));
 seed=fract(at.x*1.37+at.z*2.71+at.y*3.1)*50.;
}
void fragment(){
 float x=UV.x*2.-1.;
 float y=1.-UV.y;
 float t=TIME*1.15+seed;
 float sway=noise(vec2(x*1.3+seed,y*1.6-t*1.5))-.5;
 float fine=noise(vec2(x*4.2-seed,y*3.4-t*3.1))-.5;
 float u=x+sway*.75*y+fine*.22*y;
 // Separate tongues that rise and fall on their own
 float tongue=noise(vec2(u*2.7+seed*1.7,t*.55))*.62+noise(vec2(u*6.1-seed,t*1.25))*.38;
 float reach=(.18+1.12*tongue)*(1.-pow(abs(u),2.4));
 float f=reach-y+fine*.16;
 float a=smoothstep(.0,.16,f)*smoothstep(1.,.72,abs(x))*smoothstep(0.,.05,y);
 float core=smoothstep(.10,.58,f);
 vec3 c=mix(vec3(1.,.16,.012),vec3(1.,.46,.055),smoothstep(.02,.26,f));
 c=mix(c,vec3(1.,.80,.34),core);
 ALBEDO=c*(1.25+1.25*core);
 ALPHA=clamp(a*(.55+.45*core),0.,1.);
}
