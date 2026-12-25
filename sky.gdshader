shader_type sky;
uniform float day = 1.0;
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 i=floor(p), f=fract(p);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
float fb(vec2 p){
 return n(p)*.53+n(p*2.1)*.27+n(p*4.4)*.13+n(p*8.8)*.07;
}
void sky(){
 vec3 d=EYEDIR;
 float h=max(d.y,0.);
 vec3 horizon=mix(vec3(.085,.12,.24),vec3(1.28,.73,.50),day);
 vec3 zenith=mix(vec3(.005,.009,.05),vec3(.034,.24,.46),day);
 vec3 col=mix(horizon,zenith,1.0-exp(-h*4.0));
 vec2 p=d.xy*460.0;
 col+=smoothstep(.995,1.,hash(floor(p)))*(1.-smoothstep(.04,.25,length(fract(p)-.5)))*(.85-.78*day);
 vec3 axis=normalize(vec3(.30,.39,-1.));
 vec3 u=normalize(cross(axis,vec3(0,1,0)));
 vec3 v=cross(u,axis);
 vec2 a=vec2(dot(u,d),dot(v,d))/.22;
 a=mat2(vec2(.935,-.355),vec2(.355,.935))*a;
 float r=length(a);
 float rr=length(a*vec2(1.,6.));
 if(dot(axis,d)>0.){
  if(r<1.){
    float z=sqrt(1.-r*r);
    float lat=a.y+.13*z+.04*fb(a*6.);
    float bands=fb(vec2(lat*19.,2.))*.75+n(vec2(lat*68.,2.))*.25;
    vec3 tint=mix(vec3(.34,.15,.28),vec3(1.4,.76,.46),bands);
    float lit=smoothstep(-.25,.75,dot(vec3(a,z),normalize(vec3(-.85,.55,.2))));
    col=mix(col,tint*(.33+lit*.95)+vec3(.27,.35,.46)*pow(1.-z,2.),.93-.29*day);
  }
  if(rr>1.24 && rr<2.34 && (r>1. || a.y<0.)){
    float dust=(.2+.45*n(vec2(rr*96.,1.))+.25*n(vec2(rr*14.,.7)))*smoothstep(2.34,2.12,rr);
    if(abs(rr-1.79)>.033) col=mix(col,vec3(1.5,1.05,.73),dust*.84);
  }
 }
 float moon=length(d-normalize(vec3(-.27,.29,-1.)));
 col+=vec3(.95,.76,.50)*(1.-smoothstep(.044,.046,moon));
 vec3 sun=normalize(vec3(-.75,.25,-1.));
 float sd=length(d-sun);
 col+=day*vec3(1.,.66,.33)*(.10/(sd+.035)+2.*(1.-smoothstep(.052,.055,sd)));
 vec2 cloud=d.xz/(h+.035)*1.8;
 float w=fb(cloud*vec2(.6,1.7));
 col=mix(col,horizon*1.1,smoothstep(.51,.83,w)*.52*exp(-h*2.8));
 COLOR=col;
}
