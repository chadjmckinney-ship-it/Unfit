shader_type spatial;
render_mode unshaded, shadows_disabled;
// MARA's drawing on the slate: a spear head and shaft over a grid, with a scan line passing down it.
float seg(vec2 p,vec2 a,vec2 b){
 vec2 d=b-a;
 return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
void fragment(){
 vec2 p=(UV-.5)*vec2(1.51,-1.);
 vec2 g=abs(fract(p*10.+.5)-.5)/10.;
 float grid=1.-smoothstep(.001,.004,min(g.x,g.y));
 float w=.006;
 float d=1.;
 // The point, its socket and the shaft
 d=min(d,seg(p,vec2(.52,.10),vec2(.30,.19)));
 d=min(d,seg(p,vec2(.52,.10),vec2(.30,.01)));
 d=min(d,seg(p,vec2(.30,.19),vec2(.17,.13)));
 d=min(d,seg(p,vec2(.30,.01),vec2(.17,.07)));
 d=min(d,seg(p,vec2(.17,.13),vec2(-.58,.13)));
 d=min(d,seg(p,vec2(.17,.07),vec2(-.58,.07)));
 d=min(d,seg(p,vec2(-.58,.13),vec2(-.58,.07)));
 d=min(d,seg(p,vec2(.05,.13),vec2(.05,.07)));
 d=min(d,seg(p,vec2(.0,.13),vec2(.0,.07)));
 // Its measure below, and three lines of notes
 d=min(d,seg(p,vec2(-.58,-.06),vec2(.52,-.06)));
 d=min(d,seg(p,vec2(-.58,-.03),vec2(-.58,-.09)));
 d=min(d,seg(p,vec2(.52,-.03),vec2(.52,-.09)));
 float notes=0.;
 for(int i=0;i<3;i++){
  float y=-.19-float(i)*.08;
  float len=.55-.17*float(i);
  float on=step(.32,fract(p.x*9.+float(i)*.37));
  notes+=on*step(-.58,p.x)*step(p.x,-.58+len)*(1.-smoothstep(.009,.014,abs(p.y-y)));
 }
 float line=1.-smoothstep(w*.5,w*1.5,d);
 float glow=exp(-d*26.)*.35;
 float scan=exp(-pow((fract(TIME*.13)-.5)*1.3+p.y,2.)*900.)*.16;
 vec3 ink=vec3(.30,.93,1.);
 ALBEDO=vec3(.006,.040,.055)+ink*(line*1.15+glow+grid*.10+notes*.65+scan);
}
