uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief_map : repeat_enable, filter_linear_mipmap_anisotropic;

// Mirror the edges of the painted swatch. Derive the local tangent frame
// from this projection so generated meshes need no imported tangents.
vec3 surface_detail(vec2 uv, vec3 pos, inout vec3 n, float strength) {
 vec2 p=1.-abs(mod(uv,2.)-1.);
 vec2 u=dFdx(p), v=dFdy(p);
 vec3 dx=cross(dFdy(pos),n), dy=cross(n,dFdx(pos));
 vec3 x=dx*u.x+dy*v.x, y=dx*u.y+dy*v.y;
 vec2 bump=texture(relief_map,p).rg*2.-1.;
 float scale=inversesqrt(max(1.e-12,max(dot(x,x),dot(y,y))));
 n=normalize(n+(x*bump.x-y*bump.y)*scale*strength);
 return texture(albedo_map,p).rgb;
}
