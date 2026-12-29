shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://landing_relief.gdshaderinc"
// Baked in the undeformed animal so the grain and the fracture lines follow the bones.
varying vec4 tissue;
instance uniform float cracked = 0.;
instance uniform float stripped = 0.;
// The Basin animals' skin: red and green are tilt, blue height, alpha broad patches
uniform sampler2DArray skins : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 faced;
void vertex(){
 tissue=CUSTOM0;
 faced=CUSTOM1.xyz*2.-1.;
 if(cracked>.01 && abs(tissue.w-8.)<.5) VERTEX-=NORMAL*.05*cracked;
}
// One skin from three sides
vec4 hide(vec3 q,vec3 w,out vec3 tilt){
 vec4 a=texture(skins,vec3(q.zy,0.));
 vec4 b=texture(skins,vec3(q.xz+.37,0.));
 vec4 c=texture(skins,vec3(q.xy+.71,0.));
 tilt=w.x*vec3(0.,a.y*2.-1.,a.x*2.-1.)+w.y*vec3(b.x*2.-1.,0.,b.y*2.-1.)+w.z*vec3(c.xy*2.-1.,0.);
 return a*w.x+b*w.y+c*w.z;
}
vec3 plank(vec2 uv,float w,inout vec2 tilt){
 vec2 m=mod(uv,2.)-1.;
 vec2 p=1.-abs(m);
 vec2 s=texture(relief_map,p).rg*2.-1.;
 tilt=vec2(s.x,-s.y)*sign(m)*w;
 return texture(albedo_map,p).rgb*w;
}
vec3 wood(vec3 q,vec3 w,out vec3 tilt){
 vec2 x,y,z;
 vec3 c=plank(q.zy,w.x,x)+plank(q.xz,w.y,y)+plank(q.xy,w.z,z);
 tilt=vec3(y.x+z.x,x.y+z.y,x.x+y.y);
 return c;
}
vec3 hash3(vec3 p){
 p=fract(p*vec3(.1031,.103,.0973));
 p+=dot(p,p.yxz+33.33);
 return fract((p.xxy+p.yxx)*p.zyx);
}
// Resin breaks into shards. x: how far to the next shard, y: this one's luck, z: the next one's
vec3 shard(vec3 q){
 vec3 at=floor(q), f=q-at;
 float one=9., two=9., mine=0., next=0.;
 for(int i=-1;i<=1;i++) for(int j=-1;j<=1;j++) for(int k=-1;k<=1;k++){
  vec3 o=vec3(float(i),float(j),float(k));
  vec3 h=hash3(at+o+17.);
  float d=length(o+h*.86+.07-f);
  float luck=fract(h.x*7.3+h.y*3.1+h.z*5.7);
  if(d<one){two=one;next=mine;one=d;mine=luck;}
  else if(d<two){two=d;next=luck;}
 }
 return vec3(two-one,mine,next);
}
// Tip the surface by slopes measured on the resting animal, so detail bends with the body
vec3 tip(vec3 n,vec3 pos,vec3 q,vec3 tilt){
 vec3 px=dFdx(pos), py=dFdy(pos), qx=dFdx(q), qy=dFdy(q);
 float size=sqrt((dot(px,px)+dot(py,py))/max(dot(qx,qx)+dot(qy,qy),1e-12));
 vec3 r1=cross(py,n), r2=cross(n,px);
 float area=dot(px,r1);
 return normalize(abs(area)*n-sign(area)*(dot(tilt,qx)*r1+dot(tilt,qy)*r2)*size);
}

void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 float mat=floor(tissue.w+.5);
 vec3 q=tissue.xyz;
 vec3 base=COLOR.rgb*COLOR.rgb;
 vec3 sides=pow(abs(faced)+.001,vec3(5.));
 sides/=sides.x+sides.y+sides.z;
 // Broken resin falls away in shards, and the drips with it
 if(mat==13.){
  if(cracked>.15) discard;
  mat=8.;
 }
 vec3 bit=vec3(1.);
 if(cracked>.01 && (mat==8. || mat==12.)){
  bit=shard(q*vec3(3.1,3.5,2.7));
  if(bit.y<cracked*.52) discard;
 }
 float t=COLOR.a;
 float a=atan(UV.y,UV.x+.000001);
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
 vec2 p=vec2(q.x+q.z*.57,q.y+.42*q.z-.15*q.x);
 if(mat==8.) p=vec2(q.z+.51*q.x,q.y-.39*q.x);
 float size=mat==10.?4.1:1.2;
 p*=size;
 vec2 v=p*vec2(1.4,.72);
 vec3 grain=texture(albedo_map,v).rgb;
 float wave=clamp((grain.r+grain.g+grain.b)*1.25,0.,1.);
 float ruffle=.5+.5*sin(p.x*98.+p.y*33.+wave*10.+1.5*sin(43.*p.y));
 float gloss=.54;
 vec3 glow=vec3(0.);
 if(mat==3.){
  // The Drape's own gills, coloured like the underside of the caps it hides against
  float rib=a*51.+t*4.+2.*sin(8.*a+3.*t)+wave*2.4;
  float fade=1.-smoothstep(.4,2.8,fwidth(rib));
  float fold=mix(.34,pow(.5+.5*sin(rib),2.2)*.82+.18*(.5+.5*sin(rib*2.06+6.*sin(a*5.))),fade);
  float vein=.52+.30*sin(a*4.+t*2.)+.16*sin(a*11.+wave*3.);
  base=mix(vec3(.073,.004,.008),vec3(.67,.067,.009),fold)*(.62+.6*wave);
  glow=vec3(1.30,.185,.010)*(.05+fold*.62)*(.35+.75*vein)*(.55+.55*t);
  BACKLIGHT=base*.17;
  gloss=.66;
 }else if(mat==4. || mat==11.){
  float stripe=a*93.+t*3.+2.*sin(8.*a+3.*t)+wave*2.;
  float fade=1.-smoothstep(.3,2.8,fwidth(stripe));
  float lines=.5+.5*sin(stripe);
  float gill=mix(.48,.21+.78*lines*lines+.15*cos(stripe*2.03),fade);
  if((mat==4. && t>.802) || mat==11.){
   base*=.51+.39*wave+.14*ruffle;
   gloss=.38;
   if(mat==11.){
    // The Drape's back: wet crimson, scattered with pale warts that thin out toward the middle
    vec2 cell=q.xz*17.+2.*vec2(wave,1.-wave);
    vec2 id=floor(cell);
    vec3 luck=hash3(vec3(id,3.));
    float spot=length(fract(cell)-.25-.5*luck.xy);
    float wart=(1.-smoothstep(.10+.16*luck.z,.16+.18*luck.z,spot))*step(.42,fract(luck.x*7.+luck.y*13.))*smoothstep(.12,.34,length(q.xz));
    base*=1.9;
    base=mix(base,vec3(.80,.66,.55),wart*.9);
    gloss=mix(.30,.7,wart);
   }
  }else{
   base*=.6+.67*gill;
   glow=base*(.049+.29*gill);
   if(mat==4.) glow+=vec3(.03,.29,.4)*smoothstep(.59,.79,t)*(.4+.7*gill);
   else glow+=vec3(.46,.069,.004)*gill*gill;
   BACKLIGHT=base*.23;
  }
 }else if(mat==7.){
  glow=base*vec3(.78,.38,.13)*(.47+1.2*rim)+vec3(.11,.014,.001);
  gloss=.12;
 }else if(mat==8.){
  // Whole amber holds the light like a lantern. Broken amber goes out, and turns to cloudy glass.
  float fleck=texture(albedo_map,p*3.).r;
  float edge=.47*rim+.65*smoothstep(.7,.94,t);
  float vein=sin(q.z*13.+q.x*21.+wave*9.+sin(13.*q.y));
  base*=vec3(.49,.36,.22)*(.47+.87*wave+.25*vein);
  base+=vec3(.39,.076,.002)*edge;
  glow=vec3(.99,.3,.025)*(edge*edge+.1+.2*wave+.09*vein+fleck*.14);
  gloss=.18+.14*wave;
  float hurt=smoothstep(.0,.25,cracked);
  if(hurt>0.){
   float line=1.-smoothstep(.02,.05+.03*wave,bit.x);
   // The lip next to a gap is thick, pale and rough
   float lip=(1.-smoothstep(.08,.2,bit.x))*step(bit.z,cracked*.52);
   vec3 dull=mix(base*vec3(.8,.85,.95),vec3(.34,.23,.13)*(.5+.8*wave),.45);
   base=mix(base,dull,hurt);
   base=mix(base,vec3(.92,.72,.46),max(line,lip)*hurt);
   glow=mix(glow,vec3(.3,.13,.03)*max(line,lip)*.35,hurt);
   gloss=mix(gloss,.62,hurt);
  }
  BACKLIGHT=vec3(.12,.027,.001);
 }else if(mat==12.){
  gloss=.19;
  glow=base*.16;
 }else if(mat==6.){
  gloss=.1;
  glow=base*.45;
 }else if(mat==5.){
  gloss=.28;
  base*=.78+.63*wave+.09*ruffle;
 }else{
  vec3 lean;
  if(mat==2.){
   // Bark: the forest's own, wrapped round the limbs
   vec3 x;
   vec3 bark=wood(q*.95,sides,lean);
   float deep=dot(bark,vec3(.3,.5,.2));
   vec4 s=hide(q*1.6,sides,x);
   base=base*(.62+5.2*deep)*(1.+.35*(s.a*2.-1.));
   NORMAL=tip(NORMAL,VERTEX,q*.95,lean*.95+x*.35);
   gloss=.8;
   // What the resin was covering has never seen daylight
   if(cracked>.01){
    float back=smoothstep(1.0,1.1,q.y+.03*sin(q.z*17.)+.02*sin(q.z*41.+q.x*23.));
    vec3 raw=mix(vec3(.46,.12,.1),vec3(.86,.45,.36),s.b)*(.55+.6*s.a);
    base=mix(base,raw,back*smoothstep(0.,.1,cracked));
    glow=raw*vec3(.3,.2,.17)*back*smoothstep(0.,.1,cracked);
    gloss=mix(gloss,.35,back);
   }
  }else if(mat==10.){
   // Charred: black plates with the embers showing in the splits
   vec4 s=hide(q*8.,sides,lean);
   vec3 x;
   float live=smoothstep(.42,.78,hide(q*2.7+.3,sides,x).a);
   float split=smoothstep(.4,.16,s.b)*live;
   base*=1.15+1.1*s.b+.5*s.a;
   NORMAL=tip(NORMAL,VERTEX,q*8.,lean*1.1);
   glow=vec3(1.,.17,.012)*split*split*.95;
   gloss=.74;
  }else{
   vec3 broad;
   vec4 s=hide(q*2.3,sides,lean);
   vec4 b=hide(q*.8+.2,sides,broad);
   float high=s.b*2.-1.;
   base*=1.+.16*high+.34*(b.a*2.-1.);
   NORMAL=tip(NORMAL,VERTEX,q*2.3,lean*.6+broad*.35);
   gloss=mat==1.?.42-.1*high:.7;
   if(mat==1.) BACKLIGHT=base*.085;
  }
 }
 ALBEDO=mix(base,vec3(.23,.04,.039)*(.45+wave),stripped);
 ROUGHNESS=gloss;
 SPECULAR=.43;
 EMISSION=glow*(1.-stripped);
 RIM=.2;
 RIM_TINT=.58;
}
