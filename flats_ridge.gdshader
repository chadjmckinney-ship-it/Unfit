shader_type spatial;
render_mode cull_back, specular_disabled;

// Only reflect the copper relief. Fade into the sky through the distant haze.
varying vec2 survey;
void vertex(){survey=VERTEX.xz;}
void fragment(){
 vec3 n=NORMAL*mat3(VIEW_MATRIX);
 float lee=smoothstep(-.17,.24,n.x*.67-n.z*.74);
 float band=.5+.5*sin(dot(survey,vec2(.16,.27))+sin(survey.x*.72));
 vec3 sand=mix(vec3(.52,.153,.054),vec3(.19,.039,.023),lee)*(.72+.35*band);
 ALBEDO=mix(vec3(.27,.126,.07),sand,smoothstep(0.,1.3,UV2.x));
 ROUGHNESS=1.;
 ALPHA=.82*smoothstep(.03,.49,UV2.x)*(1.-smoothstep(.36,.57,UV2.y))*(1.-smoothstep(38.,166.,length(VERTEX)));
}
