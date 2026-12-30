shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec3 shade=vec3(.21,.115,.088);
uniform vec3 lit=vec3(.86,.57,.32);
// On ground as smooth as the salt you can see where each puff is cut off, so there it thins out instead
uniform float soft=0.;
uniform sampler2D depth_ : hint_depth_texture, filter_nearest, repeat_disable;
varying vec4 puff;
void vertex(){
 puff=INSTANCE_CUSTOM;
 float size=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*size,INV_VIEW_MATRIX[1]*size,INV_VIEW_MATRIX[2]*size,MODEL_MATRIX[3]);
}
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 f=fract(p),i=floor(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
 vec2 p=UV-.5;
 vec2 q=p*5.+vec2(puff.y,puff.x*.67);
 float billow=.55*noise(q)+.3*noise(q*2.4)+.15*noise(q*5.8);
 float edge=length(p)+(.55-billow)*.35;
 ALBEDO=mix(shade,lit,billow)*puff.w;
 ALPHA=(1.-smoothstep(.05,.45,edge))*(1.-puff.x)*puff.z*smoothstep(.2,1.4,-VERTEX.z);
 if(soft>0.){
  vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(depth_,SCREEN_UV).r,1.);
  ALPHA*=smoothstep(0.,soft,-v.z/v.w+VERTEX.z);
 }
}
