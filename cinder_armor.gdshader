shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){
 local=VERTEX;
}
float fleck(vec3 p){
 p=fract(p*vec3(.1031,.103,.0973));
 p+=dot(p,p.yxz+33.33);
 return fract((p.x+p.y)*p.z);
}
float grain(vec3 p){
 vec3 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 vec3 d=vec3(1.,0.,0.);
 return mix(mix(mix(fleck(i),fleck(i+d.xyy),f.x),mix(fleck(i+d.yxy),fleck(i+d.xxy),f.x),f.y),
            mix(mix(fleck(i+d.yyx),fleck(i+d.xyx),f.x),mix(fleck(i+d.yxx),fleck(i+1.),f.x),f.y),f.z);
}
void fragment(){
 vec3 n=normalize(NORMAL);
 if(dot(n,VIEW)<0.) n=-n;
 float mottling=grain(local*29.)*.43+grain(local*95.)*.36+grain(local*215.)*.21;
 float pores=grain(local*370.);
 float flecks=smoothstep(.77,.92,pores);
 float metal=smoothstep(.65,.82,COLOR.a);
 float resin=step(.28,COLOR.a)-metal;
 vec3 pigment=pow(COLOR.rgb,vec3(2.15));
 float veins=grain(local*vec3(39.,160.,38.)+mottling*3.);
 float fiber=grain(local*vec3(370.,40.,320.));
 float cap=step(COLOR.g*1.65,COLOR.r)*(1.-metal);
 float worn=smoothstep(.71,.89,veins*.35+pores*.65);
 vec3 tint=mix(pigment,pigment*vec3(.82,1.03,1.26),cap*.78);
 ALBEDO=tint*(.34+mottling*1.08+.30*mix(fiber,veins,cap))+
       vec3(.028,.014,.008)*(flecks+worn)+resin*.027;
 float grazing=pow(1.-max(0.,dot(n,VIEW)),3.);
 ALBEDO+=vec3(.045,.029,.018)*grazing*(1.-metal);
 ROUGHNESS=.78-.3*metal-.32*resin+.16*(pores-.5);
 METALLIC=.68*metal;
 SPECULAR=.34;
 NORMAL=normalize(n+vec3(dFdx(pores),dFdy(pores),0.)*.14);
 if(COLOR.b>.92 && COLOR.g>.93) EMISSION=ALBEDO*1.2;
}
