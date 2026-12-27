shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D portrait : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

uniform float night;
// Iris positions: large left, large right, small left, small right.
uniform vec2 gaze[4];
uniform vec4 midline;
varying flat int which;

void vertex(){
 which=(UV2.y>.5?2:0)+(dot(VERTEX,midline.xyz)<midline.w?1:0);
}

// UV2.x selects a material. Head UVs refer to the first 1024 pixels of the turnaround.
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 float kind=UV2.x;
 vec3 paint=COLOR.rgb*COLOR.rgb;
 ROUGHNESS=.73;
 SPECULAR=.3;
 RIM=.19;
 RIM_TINT=.65;
 if(kind>8.5){
  // A dark, tapered wet margin follows the moving eyelids.
  float upper=1.-UV2.y;
  float lidWidth=.082+upper*.19+.043*UV.y;
  float rim=1.-smoothstep(.017,lidWidth,UV.x);
  vec2 lidPx=vec2(326.+32.*UV.y,146.+55.*UV.x);
  vec3 skinTexture=texture(portrait,lidPx/vec2(1024.,887.)).rgb;
  paint=mix(paint,skinTexture,.33)*(.91+.12*cos(12.*UV.x));
  paint*=1.-.52*upper*exp(-pow(abs(UV.x-.61)*17.,2.));
  paint=mix(paint,vec3(.007,.003,.002),rim);
  EMISSION=paint*.063;
  RIM=.12;
  ROUGHNESS=.49;
 }else if(kind>7.5){
  vec2 p=UV*.84-gaze[which];
  p.x*=1.02;
  float d=length(p);
  float angle=atan(p.y,p.x);
  float fibre=.18*cos(49.*angle+12.*d)+.14*cos(83.*angle-8.*d)+.09*sin(28.*angle+8.*d);
  vec3 iris=mix(vec3(.23,.054,.008),vec3(.805,.272,.021),smoothstep(.38,.88,d)+fibre);
  iris*=.54+.44*p.y;
  iris=mix(iris,vec3(.023,.008,.005),smoothstep(.85,1.025,d));
  paint=mix(iris,vec3(.19,.141,.121),smoothstep(1.02,1.11,d));
  paint=mix(vec3(.009,.004,.003),paint,smoothstep(.416,.47,d));
  // The lids cast this, so it stays put when the iris moves.
  vec2 lit=UV*.84;
  lit.x*=1.02;
  float edge=abs(lit.y+.28*abs(lit.x)-.09);
  float shadow=1.-.78*smoothstep(.41,.94,edge);
  shadow*=1.-.76*smoothstep(.08,.85,-lit.y);
  paint*=shadow;
  float glint=1.-smoothstep(.082,.123,length(p-vec2(-.21,-.29)));
  glint+=.7*(1.-smoothstep(.036,.069,length(p-vec2(-.03,-.38))));
  ROUGHNESS=.27;
  SPECULAR=.31;
  EMISSION=paint*(.23+night*.29)+vec3(1.4,1.27,1.1)*glint;
 }else if(kind>6.5){
  // Padded channels with seam shadows, light piping and irregular worn yarns.
  vec2 st=vec2(UV.x*7.58,UV.y*14.085+.145*cos(UV.x*9.52));
  vec2 seam=abs(fract(st+.5)-.5);
  vec2 line=1.-smoothstep(vec2(.006),vec2(.063)+fwidth(st)*.35,seam);
  paint*=1.09-.34*max(line.x,line.y);
  float thread=1.-smoothstep(.002,.015,abs(seam.y-.05));
  paint+=vec3(.03,.026,.021)*thread*smoothstep(-.2,.0,sin(628.*UV.x));
  ROUGHNESS=.88;
 }else if(kind>4.5){
  vec2 px=UV*1024.;
  vec2 scale=vec2(1024.,887.);
  vec3 detail=texture(portrait,px/scale).rgb;
  if(kind<5.5){
   vec2 sample_px=vec2(327.,183.)+vec2(32.,34.)*cos(.052*px+.52*sin(px.yx*.124));
   vec3 scales=texture(portrait,sample_px/scale).rgb;
   float grain=fract(52.982*fract(dot(floor(px*2.),vec2(.06711056,.00583715))));
   float speckle=texture(portrait,(vec2(323.,192.)+33.*sin(px*.037))/scale).r;
   paint=mix(paint,scales*vec3(.93,1.04,1.02),.31)*(.81+.18*grain+.51*speckle);
   detail*=vec3(1.11,1.19,1.17);
   float gold=smoothstep(.046,.16,detail.r-detail.b)*smoothstep(.15,.31,detail.r);
   gold*=1.-smoothstep(430.,468.,px.y);
   EMISSION=UV2.y*(.08*detail+vec3(.69,.38,.08)*night*gold);
   ROUGHNESS=.61;
  }else{
   detail*=.86;
   EMISSION=detail*(.077+.18*night)*UV2.y;
   RIM=.32;
  }
  paint=mix(paint,detail,UV2.y);
 }else if(kind>3.5){
  EMISSION=paint*1.8;
 }else if(kind>2.5){
  METALLIC=.58;
  ROUGHNESS=.4;
 }else if(kind>.5){
  vec2 f=UV*vec2(150.,200.);
  vec2 aa=1.-smoothstep(vec2(.16),vec2(.52),fwidth(f));
  paint*=1.+dot(cos(f*6.28318)*aa,vec2(.029));
  ROUGHNESS=kind>1.5?.53:.87;
 }else{
  ROUGHNESS=.6;
 }
 if((kind>6.5 && kind<7.5) || (kind>.5 && kind<3.5)){
  // Speckled fibre grain in UV space remains attached to the animated garment.
  vec2 yarn=UV*vec2(440.,530.);
  float grain=fract(52.982*fract(dot(floor(yarn),vec2(.06711056,.00583715))));
  paint*=(1.+(grain-.5)*.29*(1.-smoothstep(.45,2.1,length(fwidth(yarn)))));
  EMISSION=paint*.045;
 }
 ALBEDO=paint;
}
