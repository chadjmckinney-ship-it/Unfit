shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float light_level=1.;
uniform int deck_count=0;
uniform vec4 decks[64];
uniform float reach=45.;
uniform float gust=0.;
uniform float afterglow=0.;
varying vec2 meadow;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 // The physics origin shifts in multiples of 512 m.
 vec2 local=root.xz-round(root.xz/512.)*512.;
 for(int i=0;i<deck_count;i++){
  vec2 d=local-decks[i].xy;
  if(dot(d,d)<2.16){VERTEX.y-=2.;break;}
 }
 meadow=local;
 float f=smoothstep(reach*.68,reach,distance(root,CAMERA_POSITION_WORLD));
 VERTEX.y-=f*1.14;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float wave=sin(p.z*1.7+p.x+TIME*1.85);
 vec3 lean=vec3(.064*wave+.085+gust*(.16+.074*sin(p.z*.61-TIME*3.)),0.,.032*wave);
 VERTEX+=UV.x*(vec4(lean,0.)*MODEL_MATRIX).xyz;
 COLOR.rgb*=.86+.23*sin(dot(local,vec2(.53,.37)));
}
void fragment(){
 float patch=sin(meadow.x*.71+sin(meadow.y*.5))+cos(meadow.y*.79+meadow.x*.23);
 ALBEDO=COLOR.rgb;
 BACKLIGHT=COLOR.rgb*.58;
 EMISSION=COLOR.rgb*(.038+.044*light_level)+vec3(.045,.83,.64)*afterglow*smoothstep(1.18,1.96,patch)*COLOR.g;
 ROUGHNESS=.85;
}
