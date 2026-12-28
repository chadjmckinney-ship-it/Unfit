shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// Integrate the band of drifting spores only as far as the first solid
// surface. Reconstruct positions in metres so banks stay put as we turn.
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrain : repeat_disable, filter_linear;
uniform vec2 grid_origin;
uniform float grid_span;
uniform vec3 observer;
uniform vec3 sunlight;
uniform float clock;
uniform float amount;
uniform int slices;

void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}

float cloud(vec2 uv){
 return textureLod(grain,uv,1.).r;
}
void fragment(){
 float raw=textureLod(depth_texture,SCREEN_UV,0.).r;
 vec4 behind=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
 vec3 ray=behind.xyz/behind.w;
 float end=min(33.,length(ray));
 vec3 dir=mat3(INV_VIEW_MATRIX)*normalize(ray);
 vec3 eye=observer+CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
 if(end<=4.) discard;
 float jitter=.5+.19*(fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5);
 float ds=max(0.,end-4.)/float(slices);
 vec2 wind=vec2(1.04,1.37)*clock;
 vec3 accum=vec3(0.);
 float trans=1.;
 for(int i=0;i<slices;i++){
  float d=4.+(float(i)+jitter)*ds;
  vec3 p=eye+dir*d;
  float floor_y=textureLod(terrain,(p.xz-grid_origin)/grid_span+.5,0.).r;
  float h=p.y-floor_y;
  if(h<-.3 || h>14.) continue;
  // Fold a shallow layer in the wind. A second, finer eddy shears
  // across its crest. Bright powder gathers above the shadowed base.
  vec2 drift=p.xz-wind;
  vec2 axis=vec2(dot(drift,vec2(.61,.79)),dot(drift,vec2(-.79,.61)));
  float swell=cloud(axis*vec2(.007,.011));
  float curl=cloud(axis*vec2(.014,.019)+vec2(-.003*clock,h*.023));
  float crest=.69+(swell-.5)*4.54+(curl-.5)*1.73+1.01*sin(dot(axis,vec2(.46,.31))+3.2*swell);
  float y=h-crest;
  float fine=cloud(axis*vec2(.021,.035)+vec2(.006*clock,y*.063)+curl*.19);
  y+=(fine-.5)*1.12;
  float wisps=cloud(axis*vec2(.034,.045)+vec2(.013*clock,y*.093)+fine*.15);
  float body=exp(-y*y*1.52);
  float veil=exp(-y*y*.31);
  float rim=exp(-5.29*(y-.39)*(y-.39));
  float dust=(.118*body+.039*veil+.084*rim)*smoothstep(.23,.72,swell*.51+curl*.22+fine*.27)*(.35+1.08*wisps);
  // Project gaps in the canopy parallel to the directional light.
  vec2 opening=p.xz+sunlight.xz*(13.-h)/sunlight.y;
  float gap=cloud(opening*.0065);
  float shaft=smoothstep(.57,.82,gap)*(.32+.68*cloud(opening*.032));
  shaft*=.28+.72*smoothstep(1.,6.,h);
  float air=.007+shaft*.05;
  float fade=smoothstep(4.25,10.5,d)*(1.-smoothstep(24.,33.,d))*smoothstep(-.28,.32,h);
  // A low, slower layer slips between grass clumps and the buttresses.
  float low=.56+.28*sin(dot(p.xz,vec2(.69,.48))-clock*.76+curl*2.);
  float skim=.076*exp(-3.76*(h-low)*(h-low))*(.39+swell);
  float density=dust+air+skim;
  float a=1.-exp(-ds*density*fade*amount);
  vec3 bank=mix(vec3(.073,.028,.01),vec3(.78,.34,.059),
   (.16+.84*smoothstep(-.74,.65,y))*(.50+.5*fine));
  bank+=vec3(.88,.445,.086)*rim*wisps;
  vec3 beam=mix(vec3(.23,.118,.047),vec3(2.1,1.24,.4),shaft);
  vec3 mist=mix(vec3(.182,.081,.024),vec3(.75,.394,.081),fine);
  vec3 light=(bank*dust+beam*air+mist*skim)/density+vec3(.54,.25,.062)*shaft;
  accum+=trans*a*light;
  trans*=1.-a;
 }
 ALBEDO=accum/max(1.-trans,.0001);
 ALPHA=1.-trans;
}
