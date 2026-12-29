// Local variation is in survey coordinates, never camera coordinates.
uniform vec4 flats_air=vec4(1.,0.,0.,0.);
uniform vec4 glass_feet[8];
uniform vec3 flash_tip;
uniform float ripple_angle;
varying vec3 actual;
float salt_hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
vec3 plates(vec2 p){
 vec2 cell=floor(p), f=fract(p);
 float a=10., b=10., seed=0.;
 for(int j=-1;j<=1;j++){
  for(int i=-1;i<=1;i++){
   vec2 k=vec2(float(i),float(j));
   vec2 offset=vec2(salt_hash(cell+k),salt_hash(cell+k+89.));
   vec2 d=k+.11+.78*offset-f;
   float r=dot(d,d);
   if(r<a){b=a;a=r;seed=offset.x;}
   else b=min(b,r);
  }
 }
 return vec3(sqrt(b)-sqrt(a),seed,sqrt(a));
}
void salt_ground(vec2 p,vec2 field,float dist,vec3 ray,mat3 view,inout vec3 col,inout vec3 norm,inout float rough,inout vec3 light){
 float noon=flats_air.x;
 float storm=flats_air.y;
 float fl=flats_air.z;
 float close=1.-smoothstep(12.,66.,dist);
 float grit=salt_hash(floor(mod(p,32.)*151.));
 float fine=swell(mod(p,128.)*24.);
 float band=swell(p*.083);
 float dune=swell(p*.53);
 float salt=field.y+.145*(band-.5)+.09*(dune-.5);
 float pan=smoothstep(.34,.59,salt);
 float sand=dot(p,vec2(sin(ripple_angle),cos(ripple_angle)));
 float r=sand*25.+swell(p*.37)*7.+swell(p*1.6)*1.6+sin(p.x*1.8+p.y*.27)*1.61;
 float crest=sin(r+.58*cos(r));
 float curl=cos(r+.58*cos(r))*(1.-.58*sin(r));
 float ripple=close*(1.-smoothstep(.52,.96,dune))*(1.-smoothstep(.44,1.46,fwidth(r)));
 vec3 copper=mix(vec3(.26,.041,.013),vec3(.85,.246,.073),.63*band+.37*dune);
 copper*=.74+.33*fine+.33*(grit-.5)*close+.14*crest*ripple;
 float dust=smoothstep(.46,.9,swell(p*vec2(.034,.31)+vec2(TIME*-.56,.1))*swell(p*.067+vec2(-TIME*.1,0.))+.08);
 copper+=vec3(1.,.64,.32)*dust*(.23+.31*storm);
 vec3 slope=norm*view;
 float lee=smoothstep(-.17,.24,slope.x*.67-slope.z*.74);
 copper=mix(copper,copper*vec3(.47,.39,.56)+vec3(.018,.012,.028),lee*.88);
 vec3 color=copper;
 vec3 waver=view*vec3(.071*curl*ripple,.0,.22*curl*ripple+.08*(fine-.5)*close);
 norm=normalize(norm+waver*field.x*(1.-pan));
 if(pan>.001){
  vec3 cell=plates(p*.254+(swell(p*7.)-.5)*.009+(swell(p*.85)-.5)*.039);
  float s=cell.y;
  float lip=.064+.12*(1.-smoothstep(.56,.77,salt));
  float gap=cell.x+.042*(fine-.5)+.029*(grit-.5)+.058*(dune-.5);
  float aa=.003+min(.04,fwidth(cell.x)*.53);
  float face=smoothstep(lip-aa,lip+aa,gap);
  float crust=smoothstep(.002,lip*.82,gap);
  vec3 clay=mix(copper*.48,vec3(1.,.88,.71)*(.55+1.75*fine+.63*grit),crust);
  vec3 tilting=vec3(.058*(s-.5),0.,.074*(fract(s*34.)-.5));
  vec3 normal=normalize(vec3(0,1,0)+tilting);
  vec3 sky=reflect(ray,normal);
  vec2 proj=sky.xz/(.12+max(.0,sky.y));
  float clouds=swell(proj*3.+TIME*.009)*.67+swell(proj*9.1+TIME*.014)*.33;
  float fres=pow(1.-clamp(sky.y,0.,1.),3.);
  vec3 reflected=mix(vec3(.15,.41,.62),vec3(.98,.69,.46),fres);
  reflected=mix(reflected,mix(vec3(.014,.019,.042),vec3(.33,.31,.43),clouds*clouds),storm);
  float scratches=pow(1.-abs(sin((p.x+.71*p.y)*16.+dune*2.)),35.)*close*smoothstep(.5,.7,band);
  float cracks=1.-smoothstep(.0,.022,plates(p*1.75).x);
  float rim=(1.-smoothstep(lip,lip*2.6,gap));
  vec3 plate=mix(vec3(.019,.045,.06),vec3(.13,.24,.29),s)*(.75+.38*dune);
  plate+=vec3(.68,.8,.87)*(rim*.14+scratches*.5+cracks*.21*close);
  color=mix(clay,plate,face);
  color=mix(copper,color,pan);
  float mask=pan*face*field.x;
  rough=mix(rough,.145+.13*s+.26*rim,mask);
  vec3 salt_edge=view*vec3((grit-.5)*.97,.2,(fine-.5)*1.35);
  norm=normalize(mix(norm+salt_edge*close*pan*(1.-face),view*normal,mask*.94));
  reflected+=vec3(.89,.39,.135)*(1.-smoothstep(.0,.27,sky.y))*storm;
  light+=mask*reflected*(.11+.89*noon)*(.25+.65*s);
  for(int j=0;j<8;j++){
   vec4 pillar=glass_feet[j];
   if(pillar.w<.01)continue;
   vec2 offset=pillar.xy-p;
   float height=sky.y*length(offset)/max(.1,length(sky.xz))+actual.y-pillar.z;
   float width=abs(offset.x*sky.z-offset.y*sky.x);
   float echo=step(0.,dot(offset,sky.xz))*(1.-smoothstep(0.,1.7*pillar.w,width))*(1.-smoothstep(1.5,5.1,height/pillar.w));
   light=mix(light,vec3(.006,.07,.064),echo*mask*.8);
  }
  if(fl>.005){
   vec3 d=flash_tip-actual;
   float side=d.x*sky.z-d.z*sky.x;
   float elev=sky.y*length(d.xz)/max(.1,length(sky.xz))-d.y;
   float trace=side+.077*sin(elev*9.)+.37*sin(elev*1.3);
   float bounce=exp(-abs(trace)*20.)+.1*exp(-abs(trace)*2.8);
   light+=vec3(.77,.62,1.)*fl*mask*bounce*4.*smoothstep(-1.,.3,elev)*step(.0,dot(d.xz,sky.xz));
  }
 }
 if(dist<48.){
  float caustic=0.;
  float apron=0.;
  for(int i=0;i<8;i++){
   vec4 foot=glass_feet[i];
   if(foot.w<=.01) continue;
   vec2 diff=(p-foot.xy)/foot.w;
   float falloff=length(diff)+.65*(dune-.5)+.41*(fine-.5);
   apron=max(apron,1.-smoothstep(1.8,4.25,falloff));
   vec2 spot=vec2(dot(diff,vec2(.67,-.74)),dot(diff,vec2(.74,.67)));
   float halo=exp(-pow(abs(spot.x-2.45)*.35,2.)-spot.y*spot.y*.8);
   caustic=max(caustic,halo);
  }
  float scatter=smoothstep(.52,.83,fine*.43+grit*.37+dune*.2);
  color=mix(color,vec3(.09,.035,.021)*(.51+fine),apron*(.36+.61*scatter)*(1.-smoothstep(32.,47.,dist))*(1.-pan));
  float net=pow(1.-abs(sin(swell(p*vec2(.81,1.67))*7.+r*.088)),8.);
  light+=vec3(.018,.9,.78)*caustic*(.19+net*.97+fine*.23)*(.13+noon*.87)*(1.-.65*storm)*field.x;
  color=mix(color,vec3(.037,.16,.17),caustic*.85);
 }
 col=mix(col,color,smoothstep(.02,.89,field.x));
}
