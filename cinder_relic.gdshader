shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
instance uniform float pressure=0.;
uniform float night=0.;
uniform float clock=0.;
varying vec3 loc;
varying vec3 facing;
void vertex(){
 loc=VERTEX;
 facing=NORMAL;
}
float sample_rock(vec3 p,vec3 weights){
 return dot(weights,vec3(texture(grit,p.yz).r,texture(grit,p.xz).r,texture(grit,p.xy).r));
}
void fragment(){
 vec3 w=pow(abs(facing),vec3(4.));
 w/=max(.001,dot(w,vec3(1.)));
 float patch=sample_rock(loc*.082,w);
 float rock=sample_rock(loc*.51,w);
 float fleck=sample_rock(loc*2.78,w);
 float edge=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
 float tag=UV2.x;
 float t=UV.y;
 float a=UV.x*6.283185;
 float shade=COLOR.r;
 vec3 base;
 vec3 glow=vec3(0.);
 float relief=rock*.7+fleck*.3;
 ROUGHNESS=.88;
 SPECULAR=.22;
 if(tag<6.5){
  float crack=smoothstep(.00,.038,abs(rock-.51))*smoothstep(.29,.56,patch);
  float stain=smoothstep(.26,.73,patch*.58+rock*.32+fleck*.1);
  base=mix(vec3(.29,.183,.104),vec3(.92,.81,.58),stain);
  base*=shade*(.57+.48*fleck+.25*crack);
  float moss=smoothstep(.55,.77,patch*.46+rock*.31+fleck*.23+facing.y*.29);
  base=mix(base,mix(vec3(.039,.049,.005),vec3(.23,.27,.036),rock)*shade,moss);
  base*=.42+.58*smoothstep(-.12,1.14,loc.y);
  relief+=crack*.17;
 }else if(tag<8.5){
  float furrow=.5+.5*cos(a*12.+t*.91);
  float pores=smoothstep(.65,.79,fleck);
  base=mix(vec3(.065,.011,.017),vec3(.56,.109,.027),rock*.6+furrow*.4)*shade*(.87+.47*fleck-.53*pores);
  float opening=smoothstep(1.06,1.55,t);
  float seam=pow(1.-furrow,4.);
  glow=vec3(1.,.27,.016)*(.03+pressure*(.075+seam*.73+opening*2.9)+opening*.29);
  glow*=.43+.88*rock+.31*fleck;
  glow+=base*.54;
 }else{
  base=vec3(.022,.16,.15);
  glow=vec3(.021,.79,1.04)*night*(.88+.58*sin(clock*1.6-t*2.+loc.x*.94));
 }
 vec3 tangent=cross(dFdy(VERTEX),NORMAL);
 vec3 bitangent=cross(NORMAL,dFdx(VERTEX));
 float det=dot(dFdx(VERTEX),tangent);
 vec3 bump=dFdx(relief)*tangent+dFdy(relief)*bitangent;
 NORMAL=normalize(NORMAL-sign(det)*.027*bump/max(.0000001,abs(det)));
 ALBEDO=base;
 EMISSION=glow;
}
