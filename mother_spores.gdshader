shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

// Time, local cover, inhalation, surviving caps.
uniform vec4 breath;
varying vec4 pollen;
void vertex(){
 vec4 seed=INSTANCE_CUSTOM;
 float t=breath.x;
 float phase=fract(t*(.072+seed.y*.06)+seed.w);
 float a=6.283185*seed.x+.36*sin(t*.38+seed.w*21.)+phase*.68;
 float r=(2.+20.*sqrt(seed.y))*(.74+.26*phase);
 float height=1.25+seed.z*seed.z*12.+phase*3.4+.65*sin(a*4.+t);
 float draw=breath.z*(.65+.30*seed.w);
 vec3 offset=vec3(cos(a)*r,height,sin(a)*r);
 offset=mix(offset,vec3(0.,2.4,0.),draw);
 vec3 p=MODEL_MATRIX[3].xyz+offset;
 float distance_to_eye=length(p-CAMERA_POSITION_WORLD);
 float size=(.045+seed.w*.095)*smoothstep(.8,3.,distance_to_eye);
 p+=(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y)*size;
 float life=smoothstep(0.,.18,phase)*(1.-smoothstep(.77,1.,phase));
 float shimmer=.62+.38*sin(3.*t+seed.x*73.);
 float fade=life*shimmer*breath.y*(1.-.72*breath.z)*(.48+.52*breath.w);
 pollen=vec4(mix(vec3(3.7,1.66,.30),vec3(.22,1.54,1.42),step(.77,seed.z)),fade);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float d=dot(q,q);
 ALBEDO=pollen.rgb;
 ALPHA=pollen.a*(.73*exp(-d*12.)+.27*exp(-d*3.8));
}
