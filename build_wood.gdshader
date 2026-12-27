shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 base_col : source_color = vec3(0.36, 0.25, 0.25);
uniform vec3 dark_col : source_color = vec3(0.18, 0.12, 0.13);
uniform vec3 light_col : source_color = vec3(0.52, 0.39, 0.35);
// 0 = cylindrical peeled log (along local Y), 1 = roof board (along local Z),
// 2 = auto-longest-axis plank/beam, 3 = cut log end-grain growth rings
uniform int axis_mode = 0;
uniform bool furniture_uv = false;
instance uniform vec2 wall_grain = vec2(0.0);
uniform float bump_strength = 0.30;

varying vec3 v_local;
varying vec3 v_size;
varying float v_seed;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(13.1, 7.7);
		a *= 0.5;
	}
	return v;
}

vec2 wood_uv(vec3 p, vec3 sz) {
	if (axis_mode == 0) {
		// Seamless lengthwise log coordinates: continuous across 0 and +/-PI with uniform arc length
		float rad = max(0.05, length(p.xz));
		float ang = atan(p.z, p.x);
		float u = sqrt(ang * ang + 0.002) * rad;
		return vec2(u, p.y);
	} else if (axis_mode == 1) {
		return vec2(p.x + p.y * 0.5, p.z);
	} else if (axis_mode == 2) {
		if (sz.x >= sz.y && sz.x >= sz.z) {
			return vec2(p.y + p.z * 0.7, p.x);
		} else if (sz.z >= sz.y && sz.z >= sz.x) {
			return vec2(p.x + p.y * 0.7, p.z);
		}
		return vec2(p.x + p.z * 0.7, p.y);
	}
	return p.xz;
}

// Returns x = grain tone [0..1], y = crack mask [0..1], z = micro-height [0..1]
vec3 wood_eval(vec3 p, vec3 sz, float seed) {
	if (axis_mode == 3) {
		// Cut log end-grain: concentric annual rings + pith + radial seasoning checks
		vec2 d = p.xz;
		float r = length(d);
		float ang = atan(d.y, d.x);
		float warp = (fbm(d * 18.0 + seed * 3.1) - 0.5) * 0.014;
		float rings = sin((r + warp) * 195.0) * 0.5 + 0.5;
		rings = smoothstep(0.18, 0.85, rings);
		float heart = smoothstep(0.02, 0.11, r);
		// Radial drying cracks
		float rad_n = vnoise(vec2(ang * 7.0 + seed, r * 14.0));
		float crack = smoothstep(0.84, 0.95, rad_n) * smoothstep(0.015, 0.06, r) * (1.0 - smoothstep(0.09, 0.12, r));
		float pore = fbm(d * 85.0 + seed) * 0.22;
		float tone = clamp(mix(0.32, 0.85, heart) * (0.72 + rings * 0.28) - crack * 0.55 + (pore - 0.11), 0.0, 1.0);
		float h = clamp(rings * 0.55 + pore - crack * 0.85, 0.0, 1.0);
		return vec3(tone, crack, h);
	}
	vec2 uv = furniture_uv ? p.xy : wood_uv(p, sz);
	// Low-frequency cathedral wood-grain growth bands
	float w1 = fbm(vec2(uv.x * 8.5 + seed * 1.7, uv.y * 1.15 + seed * 0.6));
	float rings = sin((uv.x * 26.0 + w1 * 5.2 + seed * 3.0)) * 0.5 + 0.5;
	rings = smoothstep(0.15, 0.88, rings);
	// Fine razor-sharp wood fiber strands (visible 2 inches away)
	float fiber = fbm(vec2(uv.x * 68.0 + w1 * 2.0, uv.y * 4.2 + seed * 2.3));
	float micro = vnoise(vec2(uv.x * 165.0, uv.y * 16.0 + seed * 5.0));
	// Occasional thin longitudinal seasoning checks / cracks
	float check_n = vnoise(vec2(uv.x * 34.0 + w1 * 1.4, uv.y * 1.6 + seed * 4.1));
	float crack = smoothstep(0.905, 0.975, check_n);
	float tone = clamp(rings * 0.34 + fiber * 0.46 + micro * 0.20 - crack * 0.52, 0.0, 1.0);
	float h = clamp(rings * 0.28 + fiber * 0.48 + micro * 0.24 - crack * 0.78, 0.0, 1.0);
	return vec3(tone, crack, h);
}

void vertex() {
	v_size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_local = VERTEX * v_size;
	vec3 wp = MODEL_MATRIX[3].xyz;
	v_seed = fract(sin(dot(floor(wp * 20.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453) * 19.0;
	// Sample one run of grain across collinear wall modules, even when
	// a neighboring panel is reversed or split into two half walls.
	if (wall_grain.y != 0.0) {
		if (axis_mode == 0) {
			v_local.y = wall_grain.x - v_local.y * wall_grain.y;
		} else {
			v_local.x = wall_grain.x + v_local.x * wall_grain.y;
			v_local.z *= wall_grain.y;
			v_size.x = 2.0;
		}
		v_seed = hash21(vec2(floor(wp.y * 4.0), 19.0)) * 19.0;
	}
	// Assembled furniture has board-local coordinates and a stable seed per part.
	if (furniture_uv) {
		v_local = vec3(UV * vec2(1.55, 1.2), 0.0);
		v_seed = UV2.x;
	}
}

void fragment() {
	vec3 w = wood_eval(v_local, v_size, v_seed);
	// Per-piece natural warm/dark variation so adjacent logs & boards feel hand-picked
	float piece_shift = fract(v_seed * 0.37) * 0.18 - 0.09;
	vec3 col = mix(dark_col, base_col, smoothstep(0.08, 0.55, w.x));
	col = mix(col, light_col, smoothstep(0.55, 0.94, w.x) * 0.65);
	col *= (1.0 + piece_shift);
	col *= (1.0 - w.y * 0.48);

	// Crisp screen-space bump from infinite-res procedural wood height (zero texture blur)
	float h = w.z;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhdx = dFdx(h);
	float dhdy = dFdy(h);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	if (abs(det) > 1e-6) {
		vec3 surf_grad = sign(det) * (dhdx * r1 + dhdy * r2) / max(abs(det), 1e-5);
		NORMAL = normalize(NORMAL - surf_grad * bump_strength * 0.012);
	}

	ALBEDO = col;
	// Matte unfinished timber: high roughness + low specular kills plastic sheen completely
	ROUGHNESS = clamp(0.86 + (1.0 - w.z) * 0.11 + w.y * 0.06, 0.85, 0.98);
	SPECULAR = 0.13;
	METALLIC = 0.0;
}
