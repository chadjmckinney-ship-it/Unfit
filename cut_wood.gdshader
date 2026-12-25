shader_type spatial;
varying vec2 cross_section;
void vertex() {
 cross_section = VERTEX.xz;
}
void fragment() {
 vec2 p=cross_section;
 float angle=atan(p.y,p.x+.00001);
 float r=length(p)+.005*sin(angle*5.)+.003*cos(angle*8.);
 float grain=sin(r*216.+sin(angle*3.)*.36);
 float ring=smoothstep(.46,.96,grain);
 float checks=smoothstep(.994,1.,cos(angle*3.+.18*sin(r*98.)))*smoothstep(.095,.23,r);
 vec3 heart=mix(vec3(.41,.126,.049),vec3(.95,.57,.24),smoothstep(.02,.22,r));
 ALBEDO=heart*(1.-ring*.36-checks*.51);
 EMISSION=ALBEDO*.105;
 ROUGHNESS=.79;
}
