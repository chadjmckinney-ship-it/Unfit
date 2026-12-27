shader_type spatial;
render_mode cull_disabled;
uniform bool talking=false;
uniform float health=1.;

float line(vec2 p,vec2 a,vec2 b) {
 vec2 d=b-a;
 return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
void fragment(){
 vec2 p=UV;
 vec3 ice=vec3(.11,.96,.89);
 vec3 gold=vec3(1.,.32,.05);
 vec2 q=(p-vec2(.5,.257))*vec2(1.,.99);
 // Four engraved strokesets form the link's MARA wordmark.
 float dist=1.;
 for(int i=0;i<4;++i){
  vec2 v=q-vec2((float(i)-1.5)*.205,0.);
  vec2 a=vec2(-.067,.08), b=vec2(-.067,-.08), c=vec2(.067,-.08), d=vec2(.067,.08);
  if(i==0){
   dist=min(dist,min(line(v,a,b),line(v,c,d)));
   dist=min(dist,min(line(v,b,vec2(.0,.014)),line(v,c,vec2(.0,.014))));
  }else if(i==2){
   dist=min(dist,min(line(v,a,b),line(v,b,c)));
   dist=min(dist,min(line(v,c,vec2(.067,0.)),line(v,vec2(-.067,0.),vec2(.067,0.))));
   dist=min(dist,line(v,vec2(-.016,0.),d));
  }else{
   dist=min(dist,min(line(v,a,vec2(0.,-.08)),line(v,d,vec2(0.,-.08))));
   dist=min(dist,line(v,vec2(-.044,.032),vec2(.044,.032)));
  }
 }
 float aa=clamp(fwidth(p.x)*.56,.003,.053);
 float label=1.-smoothstep(.015-aa,.015+aa,dist);
 float n=floor((p.x-.115)/.07);
 float pulse=talking ? .5+.5*sin(TIME*11.+n*1.63) : .10;
 float h=.026+(.08+.078*pulse)*exp(-.12*(n-5.)*(n-5.))*(.6+.4*sin(n*1.75+TIME*2.));
 float wave=(1.-smoothstep(.019-aa,.019+aa,abs(p.x-.15-n*.07)))*(1.-smoothstep(h-aa,h+aa,abs(p.y-.558)))*step(0.,n)*step(n,10.);
 float bar=(1.-smoothstep(.02-aa,.02+aa,abs(p.y-.813)))*step(.12,p.x)*step(p.x,.88);
 ALBEDO=vec3(.006,.022,.026);
 ROUGHNESS=.29;
 EMISSION=(ice*(label+wave*.82)+bar*mix(gold,ice,step(.3,health))*mix(.13,1.,step(p.x,.12+.76*health)))*1.35;
}
