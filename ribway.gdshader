shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D mineral: repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 face;

void vertex(){
 local=VERTEX;
 face=NORMAL;
}
float stone(vec3 p,vec3 w){
 return dot(w,vec3(texture(mineral,p.yz).r,texture(mineral,p.xz).r,texture(mineral,p.xy).r));
}
void fragment(){
 vec3 n=normalize(face);
 vec3 w=pow(abs(n),vec3(4.));
 w/=max(.001,dot(w,vec3(1.)));
 vec3 p=local;
 float wash=stone(p*.046,w);
 float pit=stone(p*.29,w);
 float grain=stone(p*2.7,w);
 float fiber=stone(p*vec3(.38,.117,.39)+wash*.063,w);
 float pores=smoothstep(.596,.76,pit*.47+grain*.38+fiber*.15);
 float hairline=(1.-smoothstep(.0,.027,abs(pit-.48)))*smoothstep(.51,.67,wash);
 float saltline=p.y+.038*pit+.055*grain+.13*wash;
 float lip=1.-smoothstep(.01,.094,abs(saltline-1.44));
 float rust=1.-smoothstep(.12,1.55,p.y+1.45*(wash-.5)+.7*(fiber-.5)+.5*(grain-.5));
 float flakes=smoothstep(.49,.76,pit*.59+grain*.41);
 vec3 chalk=mix(vec3(.46,.268,.146),vec3(.91,.785,.572),smoothstep(.26,.72,.53*wash+.32*fiber+.15*grain));
 chalk*=.72+.46*fiber+.21*(grain-.5);
 vec3 ochre=mix(vec3(.108,.024,.01),vec3(.53,.156,.033),smoothstep(.34,.7,fiber*.61+pit*.39));
 vec3 color=mix(chalk,ochre,rust);
 color=mix(color,vec3(.85,.74,.62),flakes*(rust*.52+.17)+lip*(.32+.42*flakes));
 color*=1.-.77*pores-.13*hairline;
 color*=.37+.63*smoothstep(-.11,.82,p.y);
 float cavity=0.;
 for(int i=0;i<3;i++){
  vec3 eye=i==0?vec3(1.62,2.33,-25.85):(i==1?vec3(1.76,3.58,-23.17):vec3(1.62,4.64,-20.67));
  vec3 v=vec3(abs(p.x),p.yz)-eye;
  float depth=-dot(v.xy,vec2(.674,.738));
  cavity=max(cavity,(1.-smoothstep(1.51,2.18,length(v)))*smoothstep(-.08,.77,depth));
 }
 color*=1.-.90*cavity;
 ALBEDO=color;
 ROUGHNESS=.82+.14*grain;
 SPECULAR=.19;
 float relief=.013*fiber+.012*pit+.003*grain-.012*pores-.002*hairline+.006*lip;
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 normal=FRONT_FACING?NORMAL:-NORMAL;
 vec3 tx=cross(dy,normal),ty=cross(normal,dx);
 float det=dot(dx,tx);
 NORMAL=normalize(abs(det)*normal-sign(det)*(dFdx(relief)*tx+dFdy(relief)*ty));
}
