// Local variation is in survey coordinates, never camera coordinates.
uniform vec4 flats_air=vec4(1.,0.,0.,0.);
uniform vec4 glass_feet[8];
uniform sampler2D pan_mirror : source_color, filter_linear, repeat_disable;
uniform bool has_mirror=false;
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
void salt_ground(vec2 p,vec2 field,float dist,vec3 ray,mat3 view,vec2 screen,inout float spec,inout vec3 col,inout vec3 norm,inout float rough,inout vec3 light){
 float noon=flats_air.x;
 float storm=flats_air.y;
 float fl=flats_air.z;
 float close=1.-smoothstep(12.,66.,dist);
 float grit=salt_hash(floor(mod(p,32.)*151.));
 float fine=swell(mod(p,128.)*24.);
 float band=swell(p*.083);
 float dune=swell(p*.53);
 float salt=field.y+.145*(band-.5)+.09*(dune-.5);
 float pan=smoothstep(.43,.55,salt+.048*(fine-.5)+.022*(grit-.5));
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
  // Broad connected sheets with occasional eroded channels. The scratches,
  // fracture paths and windblown deposits all stay anchored in survey space.
  vec2 bend=vec2(swell(p*.38),swell(p*.41+15.))-.5;
  vec3 cell=plates(p*.093+bend*.043+(swell(p*2.6)-.5)*.008);
  float gap=cell.x;
  float px=clamp(.62*fwidth(gap)+.00033,.0006,.08);
  float washed=smoothstep(.52,.84,.67*band+.33*dune);
  float trench=.0008+washed*washed*.036+.051*(1.-smoothstep(.5,.78,salt));
  float chip=(fine-.5)*.0022*close+(dune-.5)*.002;
  float grit_line=swell(mod(p,128.)*6.4);
  float grit_edge=grit_line*.46+fine*.36+grit*.18;
  float vein=smoothstep(.39,.68,.4*band+.38*dune+.22*grit_line);
  float bank=1.-smoothstep(.49,.65,salt+.035*(grit_edge-.5));
  float broken=smoothstep(.22,.59,.28*fine+.49*dune+.23*band);
  trench*=.32+broken*.7;
  trench+=.004*vein;
  float edge=gap-trench-chip;
  float face=1.-(1.-smoothstep(-px,px,edge))*min(1.,(trench+.0016)/px);
  float weight=pan*smoothstep(.02,.89,field.x);
  float mask=weight*face;
  float frost=(1.-smoothstep(.0,.003+px,abs(edge)))*min(1.,.0035/px);
  float facet=vein*(.48+.42*grit_line+.31*washed);
  // The broken face varies along the fracture. Chips sit inside the old
  // terrain profile, with no change to the walkable or mineable surface.
  float chips=0.;
  float split=0.;
  float close_edge=(1.-smoothstep(5.,16.,dist))*(1.-smoothstep(.057,.12,gap));
  if(close_edge>.001){
   vec3 shard=plates(p*vec2(22.4,17.6)+bend*.29);
   chips=smoothstep(.14,.31,shard.x)*smoothstep(.57,.74,shard.y)*close_edge;
   split=(shard.y-.5)*close_edge;
  }
  float cut=.001+.010*facet+.023*washed;
  cut*=1.+.37*split+.48*(grit_line-.5);
  float shelf=1.-smoothstep(cut*.39-px,cut+px,edge);
  float strand=(1.-smoothstep(.0,.00065+px,abs(edge-cut)))*min(1.,.0011/px);
  strand*=.34+.62*grit_line+.51*split;
  float shards=smoothstep(.58,.82,grit_edge)*close*(1.-smoothstep(.0,.037,gap));
  float glint=pow(max(.0,1.-abs(sin((gap+fine*.001)*532.))),4.);
  float fracture=0.;
  if(dist<19.){
   float spur=plates(p*.67+bend*.19+vec2(grit_line*.009)).x;
   float aa=.001+.58*fwidth(spur);
   fracture=(1.-smoothstep(.0,.003+aa,spur))*min(1.,.0035/aa);
   fracture*=smoothstep(.37,.68,.53*dune+.47*grit_line)*(1.-smoothstep(6.,19.,dist));
  }
  float scatter=grit*.23+fine*.31+dune*.27+.19*grit_line;
  float wall=shelf*min(1.,.12+facet+.48*washed);
  float splinters=chips*smoothstep(.26,.65,grit_line)*smoothstep(.18,.68,facet);
  splinters*=1.-smoothstep(.0,.012,abs(edge)-cut);
  vec3 sediment=mix(copper*.61,vec3(.74,.52,.36)*(.4+.73*fine),smoothstep(.51,.77,scatter));
  vec3 bevel=mix(vec3(.001,.021,.03),vec3(.003,.21,.195),scatter*scatter);
  vec3 glass=mix(vec3(.001,.006,.012),bevel,max(shelf,bank)*(.45+facet*.42));
  vec3 shard_tint=mix(vec3(.002,.051,.072),vec3(.014,.22,.205),smoothstep(.33,.89,grit_line*.78+.37*split+.23*fine));
  glass=mix(glass,shard_tint,wall*(.38+.54*chips));
  sediment*=.94+.36*split-.47*(1.-smoothstep(.0,cut*1.44,abs(edge)));
  vec3 pane=mix(sediment,glass,face);
  pane=mix(pane,sediment,shards*.63);
  pane=mix(pane,shard_tint,splinters*.74);
  pane+=vec3(1.,.89,.68)*frost*(.025+.34*scatter)*broken;
  color=mix(copper,pane,pan);
  rough=mix(rough,.17+.32*shelf,mask);
  spec=mix(spec,.0,mask);
  norm=normalize(mix(norm,view*vec3(0.,1.,0.),mask));
  float up=clamp(-ray.y,.0,1.);
  vec3 reflected=mix(vec3(.79,.52,.39),vec3(.048,.21,.39),smoothstep(0.,.44,up))*(.08+.92*noon);
  if(has_mirror){
   vec2 uv=vec2(screen.x,1.-screen.y);
   uv+=vec2(cell.y-.5,fract(cell.y*17.)-.5)*.00095;
   uv+=bend*(.0009+.012*shelf*washed)*close;
   reflected=texture(pan_mirror,uv).rgb*4.;
   // Light scatters through the top of the glass around a real strike.
   if(fl>.045 && storm>.3){
    float arc=smoothstep(.55,2.8,reflected.b)*smoothstep(.17,.68,reflected.r);
    reflected+=vec3(1.68,1.05,5.3)*arc;
   }
  }
  float depth=smoothstep(.014,.49,up);
  vec3 tint=mix(vec3(.88,.98,1.),vec3(.078,.47,.48),depth*(1.-.74*storm));
  reflected*=mix(tint,vec3(.41,.78,.91),.28*(1.-storm)*noon)*(.84+.096*dune+.038*cell.y);
  float core=depth*(1.-storm*.75);
  float fleck=smoothstep(.72,.87,grit_edge)*close;
  float wisps=swell(p*vec2(.94,3.5)+dune*2.)*.63+grit_line*.37;
  reflected*=1.-core*(.11+.52*smoothstep(.25,.99,up)+.11*wisps);
  reflected+=vec3(.001,.032,.027)*core*(.03+noon)*(.19+wisps*.68+fleck*1.49);
  float scratch=pow(1.-abs(sin((p.x+.71*p.y)*16.+dune*2.)),35.)*close*smoothstep(.54,.8,band);
  float sky_light=.1+.9*noon*(1.-.66*storm)+fl*.51;
  light+=mask*(reflected*(1.-.84*max(shelf*min(1.,.34+facet),bank))*(1.-shards*.68)*(1.-splinters*.87)+vec3(.42,.83,.92)*sky_light*(strand*(.16+.46*facet)*(1.-.84*splinters)+scratch*.031+fracture*(.12+facet*.16)+shelf*(.04+.12*glint)*facet+shards*.21));
  light+=weight*vec3(1.,.84,.64)*frost*sky_light*.14*broken;
  light+=weight*sky_light*vec3(.04,.37,.4)*(splinters*(.09+.19*grit)+wall*chips*.15);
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
  caustic*=1.-.965*pan;
  float net=pow(1.-abs(sin(swell(p*vec2(.81,1.67))*7.+r*.088)),8.);
  light+=vec3(.018,.9,.78)*caustic*(.19+net*.97+fine*.23)*(.13+noon*.87)*(1.-.65*storm)*field.x;
  color=mix(color,vec3(.037,.16,.17),caustic*.85);
 }
 col=mix(col,color,smoothstep(.02,.89,field.x));
}
