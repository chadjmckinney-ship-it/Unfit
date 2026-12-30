shader_type sky;
uniform vec3 flats;
uniform float day = 1.0;
uniform float veil = 0.;
uniform vec4 weather = vec4(0.0);
uniform float basin = 1.;
uniform float clock = 0.;
uniform float front_seed = 0.;
uniform float bolt_angle = 0.;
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
 float clear=basin*smoothstep(.54,.98,day);
 horizon=mix(horizon,vec3(.94,1.18,1.42),clear*.85);
 zenith=mix(zenith,vec3(.036,.174,.48),clear);
 vec3 col=mix(horizon,zenith,1.0-exp(-h*(4.0+clear*2.6)));
 vec2 p=d.xy*460.0;
 col+=smoothstep(.995,1.,hash(floor(p)))*(1.-smoothstep(.04,.25,length(fract(p)-.5)))*(.85-.78*day);
 vec3 before_rings=col;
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
    vec3 tint=mix(vec3(.34,.15,.28),vec3(1.56,.82,.46),bands);
    float lit=smoothstep(-.25,.75,dot(vec3(a,z),normalize(vec3(-.85,.55,.2))));
    col=mix(col,tint*(.33+lit*.95)+vec3(.42,.43,.49)*pow(1.-z,2.),.93-.21*day);
  }
  if(rr>1.24 && rr<2.34 && (r>1. || a.y<0.)){
    float dust=(.2+.45*n(vec2(rr*96.,1.))+.25*n(vec2(rr*14.,.7)))*smoothstep(2.34,2.12,rr);
    if(abs(rr-1.79)>.033) col=mix(col,vec3(1.5,1.05,.73),dust*.84);
  }
 }
 vec3 rings=col-before_rings;
 float moon=length(d-normalize(vec3(-.27,.29,-1.)));
 col+=vec3(.95,.76,.50)*(1.-smoothstep(.044,.046,moon));
 vec3 sun=normalize(vec3(-.75,.25,-1.));
 float sd=length(d-sun);
 col+=day*vec3(1.,.66,.33)*((.1-.057*clear)/(sd+.035)+2.*(1.-smoothstep(.052,.055,sd)));
 vec2 cloud=d.xz/(h+.035)*1.8;
 // Polar curtains hang behind the cloud deck.
 if(weather.z>.001 && h>0.){
  vec2 band=d.xz/(h+.21);
  float wave=band.y+.34*sin(2.2*band.x+clock*.11)+.17*sin(4.9*band.x-clock*.16);
  float edge=abs(wave+.92)-.55;
  float rays=fb(vec2(band.x*24.+clock*.47,wave*.7));
  vec3 glow=mix(vec3(.05,.94,.63),vec3(.52,.18,.93),smoothstep(-.04,.44,edge));
  col+=weather.z*glow*(.19+rays*rays)*smoothstep(-.11,.03,edge)*exp(-max(edge,0.)*4.)*smoothstep(.04,.24,h);
 }
 if(weather.w>.001 && h>.03){
  for(int j=0;j<3;j++){
   float t=clock*.37+float(j)*4.37;
   vec2 origin=vec2(hash(vec2(floor(t),front_seed)),hash(vec2(floor(t),float(j))))*3.-1.5;
   float age=fract(t);
   vec2 path=d.xz/(h+.12)-origin-vec2(2.3,-1.1)*age;
   float along=dot(path,normalize(vec2(-2.3,1.1)));
   float across=abs(dot(path,normalize(vec2(1.1,2.3))));
   col+=vec3(1.3,1.75,2.)*weather.w*exp(-across*350.-abs(along)*10.)*smoothstep(-.02,0.,along)*sin(age*3.14159);
  }
 }
 vec2 drift=vec2(-.018,.005)*clock+vec2(front_seed,0.);
 float w=fb(cloud*vec2(.62,1.48)+drift);
 float thick=fb(cloud*.74+drift*.72+vec2(1.7,w*.37));
 float wisps=fb(cloud*5.4+drift+vec2(1.5,w));
 float cover=smoothstep(.47-weather.x*.59+.02*clear,.85-weather.x*.52-.04*clear,mix(w*.48+thick*.52,w*.33+thick*.33+wisps*.34,clear));
 vec3 silver=mix(vec3(.052,.087,.17),mix(vec3(1.24,1.13,1.05),vec3(1.42,1.38,1.35),clear),day);
 vec3 base=mix(vec3(.012,.021,.056),vec3(.21,.32,.42),day);
 vec3 vapor=mix(silver,base,clamp(thick*.72+weather.x*.68-.26,0.,1.));
 vapor+=vec3(1.,.63,.33)*day*exp(-sd*5.)*(1.-thick)*1.7;
 col=mix(col,vapor,cover*(.65+.35*weather.x)*smoothstep(-.1,.15,d.y));
 col=mix(col,base,weather.x*.48)*(1.-.36*weather.x);
 if(weather.y>.001){
  vec2 axis2=vec2(sin(bolt_angle),cos(bolt_angle));
  float angle=dot(normalize(d.xz+vec2(.0001)),axis2);
  float side=dot(d.xz,vec2(-axis2.y,axis2.x));
  float jag=.036*(n(vec2(h*62.,bolt_angle))-.5)+.07*(n(vec2(h*18.,1.))-.5);
  float bolt=abs(side+.26*h+jag);
  float light=exp(-bolt*390.)*smoothstep(.65,.98,angle)*(1.-smoothstep(.23,.43,h));
  col+=vec3(.63,.8,1.)*weather.y*(.24+pow(max(angle,0.),9.)+light*4.);
 }
 // The scattering front rolls overhead, then closes the remaining
 // gaps above the horizon. Use the existing sky noise on every preset.
 if(veil>0.){
  float billow=thick*.72+wisps*.28;
  float front=smoothstep(.0,.62,veil*1.43-.68+.46*h+.26*(billow-.5));
  float shadow=mix(veil,front,.65);
  vec3 rim=mix(vec3(.019,.047,.078),vec3(.043,.133,.141),billow);
  vec3 spores=mix(rim,vec3(.004,.009,.026),smoothstep(.0,.74,h)*(.62+.38*w));
  spores+=vec3(.075,.038,.011)*smoothstep(.48,.82,billow)*(1.-h);
  col=mix(col,spores,shadow);
 }
 if(flats.x>.001){
  vec3 clear_sky=mix(vec3(1.33,.79,.53),vec3(.038,.196,.59),1.-exp(-h*9.));
  clear_sky=mix(col,max(vec3(.0),mix(clear_sky,col,.13)+rings*.73),day);
  // The sun the salt throws back at you, where the light really comes from
  if(!AT_CUBEMAP_PASS && LIGHT0_ENABLED){
   float off=length(d-LIGHT0_DIRECTION);
   clear_sky+=day*(vec3(7.,6.3,5.2)*(1.-smoothstep(.046,.060,off))+vec3(1.,.8,.54)*(.042/(off+.05)+.36*exp(-off*5.)));
  }
  float front=flats.y;
  float mass=clamp(fb(cloud*.42+drift*.33)*1.45+thick*.37+w*.27-.48,0.,1.);
  float shelf=smoothstep(.015,.088,h+.058*(mass-.5));
  vec3 dark=mix(vec3(.006,.006,.021),vec3(.123,.102,.215),mass*mass);
  dark+=.04*pow(wisps,3.)+flats.z*vec3(.028,.021,.061);
  dark*=.22+1.14*fb(cloud*.49+drift*.6);
  vec3 under=mix(vec3(.48,.22,.17),vec3(1.74,.71,.29),w)*(.2+.8*day);
  vec3 storm_sky=mix(under,dark*(.37+.63*day),shelf);
  col=mix(col,mix(clear_sky,storm_sky,front),flats.x);
 }
 COLOR=col;
}
