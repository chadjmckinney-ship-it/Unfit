shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float light_level=1.;
uniform int deck_count=0;
uniform vec4 decks[64];
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 for(int i=0;i<deck_count;i++){
  vec2 d=p.xz-decks[i].xy;
  if(dot(d,d)<2.4){VERTEX.y-=1.5;break;}
 }
 float sway=sin(p.z*.7+p.x*.3+TIME*1.65);
 VERTEX.x+=max(0.,VERTEX.y)*.24*sway;
 VERTEX.y-=smoothstep(65.,93.,distance(p,CAMERA_POSITION_WORLD))*1.2;
 COLOR.rgb=mix(COLOR.rgb,COLOR.rbg,smoothstep(80.,230.,p.z)*.73);
 if(p.x>100.) COLOR.rgb*=vec3(1.75,.83,.57);
}
void fragment(){
 ALBEDO=COLOR.rgb*mix(vec3(.04,.09,.23),vec3(.47,.71,.66),light_level);
}
