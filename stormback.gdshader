shader_type spatial;
// The Stormback's own skin, painted by art/stormback.py: plum hide, ironstone plates, ivory claws, and blades of amber you can see into.
// Vertex colour: green is 1 on a blade, and there red is how near its edge a spot is and blue how far up it. Elsewhere red is hide and
// blue is plate or claw. Alpha is how open to the light. UV2.y is which blade: 1 to 12, front to back, left then right.
// The paint's alpha is how much light comes through a blade, or how far a blade's glow has run out into the hide round its root.
// Blue in relief is what hangs in the amber: veins and flaws, drawn a second time deeper down. Its other three hold roughness and slope.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
// How much of the sheet a metre of blade covers
uniform float sheet=.5;
// How much it is holding, 0 to 1: its blades glow by it, from the roots up
instance uniform float charge : instance_index(0)=.3;
// Where the arc is along its fan: 0 at the front pair, 5 at the last. Well below 0 when there is none
instance uniform float arc : instance_index(1)=-9.;
// Letting it all go: white for an instant
instance uniform float flash : instance_index(2)=0.;
// How many pairs of blades still burn, counted from the front. The rest are dead glass
instance uniform float pairs : instance_index(3)=6.;
varying vec3 kind;
varying float which;
void vertex(){
 kind=COLOR.rgb*2.;
 which=UV2.y;
}
void fragment(){
 float glass=step(.5,kind.g);
 vec4 c=texture(paint,UV);
 vec4 r=texture(relief,UV);
 float open=COLOR.a;
 vec3 tone=c.rgb;
 vec2 tilt=vec2(r.a,r.g);
 float rough=r.r;
 float through=0.;
 vec3 lit=vec3(0.);
 // Under a blue sky plum goes to violet, so the hide is warmed a little toward the painting
 float skin=(1.-glass)*step(.5,kind.r)*(1.-step(.5,kind.b));
 tone*=mix(vec3(1.),vec3(1.06,.98,.90),skin);
 if(glass>.5){
  float edge=kind.r;
  float up=kind.b;
  float pair=floor((which-.5)*.5);
  float live=clamp(pairs-pair,0.,1.);
  // Look past the surface: the same sheet again, slid the way your eye goes, a little way in and then further
  vec3 v=vec3(dot(VIEW,TANGENT),dot(VIEW,BINORMAL),dot(VIEW,NORMAL));
  vec2 go=-v.xy/max(v.z,.35)*sheet;
  vec4 far_=texture(paint,UV+go*.050);
  float near_flaw=texture(relief,UV+go*.016).b;
  float far_flaw=texture(relief,UV+go*.050+vec2(.007,.003)).b;
  tone=mix(tone,far_.rgb,.45);
  // Deep orange in the thick of it, honey and clear at the edges and the tip
  float thin=clamp(.85*smoothstep(.55,1.,edge)+.45*smoothstep(.72,1.,up),0.,1.);
  tone=mix(tone,vec3(.95,.52,.10),.45*thin);
  tone=max(mix(vec3(dot(tone,vec3(.3,.6,.1))),tone,1.25),vec3(0.));
  // A blade that has gone out is smoked glass: grey, and nothing comes through it
  tone=mix(mix(vec3(dot(tone,vec3(.3,.6,.1))),tone,.30)*vec3(.42,.40,.46),tone,live);
  through=c.a*mix(.72,1.,thin)*mix(.25,1.,live);
  float veins=near_flaw*.55+far_flaw*.85;
  // What it holds burns at the roots and climbs the veins
  float root=exp(-up*2.2);
  float core=1.-smoothstep(.30,.95,edge);
  lit=tone*(.10+charge)*(.08+.70*root+.30*core*(1.-up))*(.35+1.0*veins)*live;
  // The arc on its way down the fan: amber below, violet at the tips
  float hit=exp(-pow((pair-arc)/.62,2.));
  lit+=mix(vec3(1.,.66,.24),vec3(.60,.44,1.),smoothstep(.30,.95,up))*hit*(.55+1.8*veins+2.2*smoothstep(.72,1.,up)*edge)*live;
  lit+=vec3(.86,.80,1.)*flash*(1.2+2.*veins)*live;
 }
 // The glow of a root where it runs out into the hide
 float seep=c.a*(1.-glass);
 lit+=tone*seep*(.18+1.9*charge+3.*flash)*(.5+r.b)*clamp(pairs/6.,0.,1.);
 ALBEDO=tone*mix(.60,1.,smoothstep(.05,.6,open))*mix(1.,.62,through);
 BACKLIGHT=pow(tone,vec3(1.4))*through*1.1;
 EMISSION=lit;
 NORMAL_MAP=vec3(tilt,1.);
 ROUGHNESS=rough;
 SPECULAR=mix(.30,.62,max(glass,seep*.3));
 CLEARCOAT=.45*glass;
 CLEARCOAT_ROUGHNESS=.05;
 AO=mix(.22,1.,smoothstep(0.,.9,open));
 AO_LIGHT_AFFECT=.35;
 RIM=mix(.08,.12,glass);
 RIM_TINT=.5;
}
