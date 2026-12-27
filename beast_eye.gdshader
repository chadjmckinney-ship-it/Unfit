shader_type spatial;
// An eyeball. The iris looks along -Z of the ball it is put on.
uniform vec3 iris : source_color=vec3(.1,.45,.6);
uniform vec3 inner : source_color=vec3(.5,.8,.8);
// Half width and half height of the pupil, on a ball one unit in radius
uniform vec2 pupil=vec2(.4,.12);
uniform float wide=.98;
uniform float glow=.12;
varying vec3 way;
void vertex(){ way=normalize(VERTEX); }
float hash(float n){ return fract(sin(n*12.9898)*43758.5453); }
float rough_line(float a){ float i=floor(a); float t=fract(a); t=t*t*(3.-2.*t); return mix(hash(i),hash(i+1.),t); }
void fragment(){
 vec3 d=normalize(way);
 float out_=acos(clamp(-d.z,-1.,1.))/wide;
 float turn=atan(d.y,d.x);
 // Threads of the iris run out from the pupil. Sampled on both sides of the join so it can't be seen
 float thread=mix(rough_line(turn*17.+40.),rough_line(turn*41.+150.),.5)*step(-3.1,turn)+.5*step(turn,-3.1);
 vec3 tone=mix(inner,iris,smoothstep(.25,.8,out_+.25*(thread-.5)))*(.55+.8*thread);
 tone*=1.-.85*smoothstep(.80,.97,out_);
 tone=mix(tone,vec3(.018,.012,.011),smoothstep(.95,1.02,out_));
 vec2 q=abs(d.xy)-(pupil-min(pupil.x,pupil.y));
 float hole=length(max(q,0.))-min(pupil.x,pupil.y);
 float dark=1.-smoothstep(-.012,.02,hole);
 tone=mix(tone,vec3(.004),step(d.z,0.)*dark);
 ALBEDO=tone;
 EMISSION=tone*glow;
 // Dry and dark round the edge, where the lids shade it, or the rim catches the sky
 float inside=(1.-smoothstep(.72,1.02,out_))*smoothstep(.25,.7,dot(NORMAL,VIEW));
 ROUGHNESS=mix(.8,.09,inside);
 SPECULAR=.6*inside;
 CLEARCOAT=.5*inside;
 CLEARCOAT_ROUGHNESS=.04;
}
