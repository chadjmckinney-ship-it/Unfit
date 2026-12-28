shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float age;
uniform vec4 center;
uniform vec4 strips[48];
uniform float rim_heights[48];
varying vec4 glow;
varying float cloud;

void vertex(){
 vec4 s=INSTANCE_CUSTOM;
 int sector=INSTANCE_ID/64;
 vec4 heights=strips[sector];
 float angle=6.283185*s.x;
 vec2 axis=vec2(cos(angle),sin(angle));
 float t=max(0.,age-.045*s.z);
 float part=mod(float(INSTANCE_ID),64.);
 float rim_height=rim_heights[sector];
 // Golden dust rolls over the ground, bright flecks fly above the front,
 // and a separate ballistic spray erupts from the puncture itself.
 cloud=1.-step(5.,part);
 bool jet=part>21.5;
 float radius;
 float h;
 float size;
 float opacity;
 vec3 rgb;
 if(jet){
  radius=.12+(1.2+6.*s.y)*t;
  h=.16+t*(3.+7.8*s.z-9.8*t);
  size=.042+.102*s.w;
  opacity=.7*(1.-smoothstep(.34,.99,t))*smoothstep(.0,.38,h);
  rgb=mix(vec3(3.4,.56,.025),vec3(6.,3.35,.45),s.w);
 }else{
  float u=clamp(t/(.67+.19*s.z),0.,1.);
  radius=.24+7.65*(1.-pow(1.-u,1.45))*(.83+.17*s.y);
  float loft=sin(u*3.14159);
  h=.16+loft*(.18+.84*s.w*s.w)+s.z*.18;
  size=mix(.045+.11*s.z,.95+.95*s.w,cloud);
  opacity=(1.-smoothstep(.37,.91,u))*(.5+.5*s.w);
  rgb=mix(vec3(3.6,.97,.09),vec3(4.,3.1,.54),s.y);
  if(cloud>.5){
   opacity*=.083;
   rgb=vec3(1.95,.57,.08);
  }
 }
 float r=clamp(radius*.5,0.,3.999);
 int band=int(floor(r));
 float ground=mix(band==0?0.:heights[max(band-1,0)],heights[band],fract(r));
 vec3 pos=MODEL_MATRIX[3].xyz+vec3(axis.x*radius,ground+h,axis.y*radius);
 float stretch=jet?1.+1.5*(1.-smoothstep(.0,.32,t)):1.-cloud*.55;
 // Two currents of light run in opposite directions from the nearest rim.
 // Sparkle in place as the front travels, then let the raised spores settle.
 if(part>=32.){
  float heading=atan(-center.z,-center.x);
  float arc=abs(mod(angle-heading+3.141593,6.283185)-3.141593);
  float since=age-.14-.32*arc-.12*s.z;
  float u=clamp(since,0.,1.);
  float ripple=sin(5.*angle+3.*u)+.48*sin(11.*angle-4.*u);
  float lift=sin(u*3.14159);
  float swirl=.072*u*(.6+s.y);
  vec2 along=vec2(cos(angle+swirl),sin(angle+swirl));
  float rim=center.w+.34*ripple+(s.w-.5)*1.35;
  vec3 base=MODEL_MATRIX[3].xyz+center.xyz;
  pos=base+vec3(along.x*rim,rim_height+.38+1.17*s.z+lift*(.54+1.3*s.y)+.28*ripple,along.y*rim);
  float warm=1.-smoothstep(.05,.56,u);
  float haze=step(57.,part);
  rgb=mix(vec3(.13,2.25,1.8),vec3(4.8,1.92,.22),warm);
  size=mix(.085+.18*s.y,1.3+1.1*s.w,haze);
  opacity=smoothstep(0.,.085,since)*(1.-smoothstep(.22,.98,since))*(.44+.56*s.w);
  opacity*=mix(1.,.083,haze)*smoothstep(.9,3.3,length(pos-CAMERA_POSITION_WORLD));
  cloud=haze;
  stretch=mix(1.,.64,haze);
 }
 float dist=length(pos-CAMERA_POSITION_WORLD);
 pos+=(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y*stretch)*size;
 glow=vec4(rgb,opacity*smoothstep(.45,1.8,dist));
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float r2=dot(q,q);
 float alpha=exp(-r2*4.5);
 if(cloud<.5) alpha=.8*exp(-r2*14.)+.2*alpha;
 ALBEDO=glow.rgb;
 ALPHA=glow.a*alpha;
}
