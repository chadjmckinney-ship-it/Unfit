shader_type spatial;
render_mode cull_disabled;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://landing_relief.gdshaderinc"
uniform float wet;
varying vec3 wp;
vec3 sample_grain(vec2 p){
 return vec3(texture(strata,p).r,texture(strata,p.yx+vec2(.51,.21)).r,texture(strata,p*1.87).r);
}
void vertex(){wp=VERTEX;}
void fragment(){
 vec2 p=wp.xz;
 // Three scales of the same seamless relief keep detail across chunk borders.
 vec3 broad=sample_grain(p*.033);
 vec3 sand=sample_grain(p*.31+broad.rg*.083);
 vec3 grit=sample_grain(vec2(p.x-p.y,p.x+p.y)*1.27);
 float inner=1.-smoothstep(45.,78.,max(abs(p.x),abs(p.y)));
 float wood=UV2.x;
 float rock=UV2.y;
 float track=p.x+.4*p.y-1.4*sin(.38*p.y);
 float edge=abs(track)+(broad.r-.5)*2.5+(sand.r-.5)*1.7+(grit.r-.5)*.48;
 float trail=(1.-smoothstep(.56,2.5,edge))*(1.-smoothstep(8.,21.,length(p)));
 float rut=abs(abs(track+.12*(sand.r-.5))-.86);
 float groove=(1.-smoothstep(.015,.095,rut))*trail;
 vec3 turf=mix(vec3(.024,.082,.092),vec3(.092,.235,.19),smoothstep(.21,.73,broad.r+.23*(sand.r-.5)));
 turf=mix(turf,vec3(.14,.107,.13),smoothstep(2.7,6.,wp.y+broad.r*1.9));
 vec3 earth=mix(vec3(.089,.051,.042),vec3(.39,.247,.162),sand.r*.7+broad.g*.3);
 vec3 land=mix(pow(COLOR.rgb,vec3(2.05))*(.52+.75*broad.r),turf,inner);
 land=mix(land,earth,max(trail,UV.x));
 float gravel=smoothstep(.56,.78,sand.b)*smoothstep(.34,.59,grit.r);
 float relief=.42*sand.g+.22*grit.g+.22*grit.b+.22*gravel-.11*groove;
 land=mix(land,vec3(.19,.163,.166),gravel);
 land*=clamp(.29+.76*relief+.38*sand.r+.31*grit.r-.21*groove,.35,1.42);
 float scorch=length((p-vec2(-5.6,-4.4))*vec2(.78,1.));
 land*=mix(.38,1.,smoothstep(1.5,5.,scorch+sand.r*1.3));
 float near_detail=1.-smoothstep(7.,28.,length(VERTEX));
 vec2 soil_uv=mat2(vec2(.36,.12),vec2(-.12,.36))*p+.11*broad.rg+.035*sand.gb;
 vec3 soil=surface_detail(soil_uv,VERTEX,NORMAL,.66*near_detail);
 float value=dot(soil,vec3(.299,.587,.114));
 float erosion=smoothstep(.48,.8,sand.g+.18*(grit.g-.5)+.17*groove);
 vec3 loam=mix(soil,vec3(value),.51)*vec3(1.73,1.65,1.52);
 vec3 moss=land*clamp(.22+value*5.,.23,1.87);
 float scree=smoothstep(.31,.86,rock+.41*(sand.r-.5)+.27*(broad.r-.5));
 vec3 shale=mix(vec3(.075,.074,.095),vec3(.31,.258,.187),sand.g)*(.35+4.8*value);
 vec3 litter=mix(loam,vec3(.083,.106,.061)*(.28+value*4.6),wood*.78);
 float bare=clamp(erosion*(.61+.32*wood)+.19*rock,0.,1.);
 vec3 mixed=mix(moss,litter*(.64+.65*broad.g-.38*groove),max(max(trail,UV.x),bare));
 land=mix(land,mix(mixed,shale,scree),.88);
 land*=mix(.5,1.,smoothstep(1.,4.8,scorch+grit.g));
 ALBEDO=clamp(land,vec3(.0),vec3(1.))*(1.-wet*.31);
 ROUGHNESS=clamp(.96-wet*(.52+.18*sand.r)-.12*gravel,.17,1.);
}
