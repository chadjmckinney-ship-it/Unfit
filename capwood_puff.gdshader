shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
// A burst Cinderling's gold cloud: soft round wisps that swell, drift and thin out, with a few bright motes.
uniform float age=0.;
uniform float reach=2.;
uniform sampler2D depth_texture:hint_depth_texture,filter_nearest;
varying flat vec4 seed;
varying float far;
void vertex(){
 seed=INSTANCE_CUSTOM;
 bool mote=seed.w>.5;
 float swell=1.-pow(1.-min(1.,age*3.2),3.);
 vec3 way=normalize(seed.xyz*2.-1.+vec3(.001,.12,0.));
 float out_to=reach*(mote?.95:.62)*mix(.35,1.,fract(seed.x*7.3+seed.y*3.1));
 vec3 at=way*out_to*swell;
 at.y=at.y*.5+age*(mote?.5:.22)-(mote?0.:.15)+(mote?sin(TIME*2.+seed.z*40.)*.05:0.);
 at.xz+=vec2(sin(TIME*.5+seed.x*20.),cos(TIME*.43+seed.y*20.))*.12;
 float size=mote?mix(.014,.034,seed.z):reach*mix(.3,.62,seed.z)*(.4+.6*swell)*vec2(1.25,.8).x;
 float turn=seed.y*6.3+TIME*.12*(seed.x-.5);
 vec2 corner=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*VERTEX.xy*size;
 vec4 middle=MODELVIEW_MATRIX*vec4(at,1.);
 POSITION=PROJECTION_MATRIX*vec4(middle.xyz+vec3(corner,0.),1.);
 VERTEX=middle.xyz+vec3(corner,0.);
 far=-middle.z;
}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 bool mote=seed.w>.5;
 vec2 p=UV*2.-1.;
 float round_off=max(0.,1.-dot(p,p));
 float fade=smoothstep(0.,.03,age)*(1.-smoothstep(.62,1.,age));
 float a;
 if(mote) a=round_off*fade;
 else{
  // Torn wisps, not a ball
  float cloud=noise(UV*2.6+seed.xy*17.+TIME*.09)*.5+noise(UV*6.1-seed.yz*11.-TIME*.05)*.32+noise(UV*13.7+seed.xz*7.)*.18;
  a=round_off*smoothstep(.36,.78,cloud)*fade*mix(.46,.3,age);
 }
 float depth=textureLod(depth_texture,SCREEN_UV,0.).r;
 vec4 behind=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
 a*=clamp((-behind.z/behind.w-far+(mote?.05:.0))/(mote?.05:.45),0.,1.);
 // It costs you breath, not sight: thick from outside, thin once you are standing in it
 if(!mote) a*=mix(.1,1.,smoothstep(.6,4.4,far));
 ALBEDO=mote?vec3(1.5,.86,.2):mix(vec3(.42,.2,.035),vec3(.86,.47,.09),clamp(round_off*.6+a*1.1,0.,1.));
 ALPHA=a;
}
