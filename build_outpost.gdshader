shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 base_col : source_color = vec3(0.76, 0.72, 0.64);
uniform vec3 dark_col : source_color = vec3(0.55, 0.51, 0.44);
uniform vec3 accent_col : source_color = vec3(0.58, 0.33, 0.22);
// 0 = weathered stucco/daub plaster, 1 = salvaged hull metal plate
uniform int mat_mode = 0;
uniform float rust_amount = 0.25;
uniform float bump_strength = 0.34;

// Cut roof triangles already have dimensions baked into the mesh.
instance uniform vec3 cut_size = vec3(0.0);
instance uniform float patina = 0.0;

varying vec3 v_local;
varying vec3 v_size;
varying vec3 v_norm_local;
varying float v_seed;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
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
		p = p * 2.05 + vec2(11.3, 6.7);
		a *= 0.5;
	}
	return v;
}

vec2 tri_uv(vec3 p, vec3 n) {
	vec3 an = abs(n);
	if (an.y >= an.x && an.y >= an.z) {
		return p.xz;
	} else if (an.x >= an.z) {
		return p.zy;
	}
	return p.xy;
}

vec2 tri_half_size(vec3 sz, vec3 n) {
	vec3 an = abs(n);
	if (an.y >= an.x && an.y >= an.z) {
		return sz.xz * 0.5;
	} else if (an.x >= an.z) {
		return sz.zy * 0.5;
	}
	return sz.xy * 0.5;
}

void vertex() {
	v_size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_local = VERTEX * v_size;
	if (cut_size.x > 0.0) {
		v_size = cut_size;
		v_local = VERTEX;
	}
	v_norm_local = normalize(NORMAL);
	vec3 wp = MODEL_MATRIX[3].xyz;
	v_seed = patina > 0.0 ? patina : fract(sin(dot(floor(wp * 20.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453) * 19.0;
}

void fragment() {
	vec2 uv = tri_uv(v_local, v_norm_local);
	vec2 hsz = max(tri_half_size(v_size, v_norm_local), vec2(0.02));
	float piece_shift = fract(v_seed * 0.43) * 0.10 - 0.05;
	float h = 0.5;

	if (mat_mode == 0) {
		// Broken lime wash with broad, overlapping trowel strokes and fine aggregate.
		vec2 p = uv + vec2(v_seed, v_seed * 0.71);
		float wash = fbm(p * 1.85);
		float stroke = fbm(vec2(p.x + p.y * 0.45, p.y * 2.8 + wash * 0.36) * 4.4);
		float fleck = vnoise(p * 92.0);
		float sand = vnoise(p * 205.0);
		float foot = uv.y + hsz.y;
		float edge = min(hsz.x - abs(uv.x) - 0.065, hsz.y - abs(uv.y));
		float shade = 1.0 - smoothstep(-0.03, 0.16, edge);
		float damp = 1.0 - smoothstep(0.0, 0.38, foot + wash * 0.18 - 0.09);
		float damage = fbm(p * 6.1) * 0.67 + wash * 0.23 + fleck * 0.10;
		damage += 0.095 * shade + 0.12 * damp;
		float chip = smoothstep(0.679, 0.755, damage);
		float dust = smoothstep(0.49, 0.77, damage);
		float lip = smoothstep(0.685, 0.711, damage) * (1.0 - chip);
		float lime = clamp(0.67 + (wash - 0.46) * 0.79 + (stroke - 0.47) * 0.61 + (fleck - 0.5) * 0.11, 0.0, 1.0);
		vec3 col = mix(dark_col, base_col, lime);
		col = mix(col, accent_col, dust * 0.31);
		col = mix(col, dark_col * (0.73 + 0.32 * fleck), chip * 0.83);
		col *= 1.0 - 0.29 * shade - 0.15 * damp + 0.07 * lip;
		ALBEDO = col * (1.0 + piece_shift);
		h = stroke * 0.55 + fleck * 0.19 + sand * 0.095 - chip * 0.35 + lip * 0.07;
		ROUGHNESS = 0.94 + 0.04 * fleck;
		SPECULAR = 0.08;
		METALLIC = 0.0;
	} else {
		// Salvaged ship-hull sheet metal: dusty weathered pewter/charcoal, downhill rust streaks & perimeter dome rivets
		float aniso = smoothstep(0.08, 0.20, rust_amount);
		float brush = fbm(vec2(uv.x * mix(10.0, 16.0, aniso) + v_seed, uv.y * mix(10.0, 5.0, aniso) + v_seed * 0.4));
		float scratch = vnoise(vec2(uv.x * 88.0, uv.y * 18.0 + v_seed * 2.3));
		float dent = fbm(uv * 3.4 + v_seed * 2.9);

		// Downhill rain-washed rust runoff streaks + mottled oxidation
		float ox_broad = fbm(uv * 2.4 + v_seed * 1.6);
		float ox_fine = fbm(uv * 12.5 + v_seed * 0.6);
		float streaks = fbm(vec2(uv.x * 10.5 + v_seed * 1.9, uv.y * 1.7 + v_seed * 0.4));
		float ox = ox_broad * 0.50 + streaks * (0.36 * aniso) + ox_fine * 0.14;

		float edge_x = hsz.x - abs(uv.x);
		float edge_y = hsz.y - abs(uv.y);
		float edge_d = min(edge_x, edge_y);
		float rim_shadow = 1.0 - smoothstep(0.0, 0.010, edge_d);
		float edge_hilite = smoothstep(0.007, 0.016, edge_d) * (1.0 - smoothstep(0.016, 0.032, edge_d));
		float edge_rust = 1.0 - smoothstep(0.0, 0.055, edge_d);

		// Procedural perimeter dome rivets along sheet edges (only on plates >= 22cm across)
		float rivet_dome = 0.0;
		float rivet_ao = 0.0;
		if (hsz.x > 0.11 && hsz.y > 0.11) {
			float inset = 0.038;
			float step_s = 0.17;
			float dx_line = abs(abs(uv.x) - (hsz.x - inset));
			float dy_line = abs(abs(uv.y) - (hsz.y - inset));
			float cy = fract((uv.y + hsz.y) / step_s) * step_s - step_s * 0.5;
			float cx = fract((uv.x + hsz.x) / step_s) * step_s - step_s * 0.5;
			float r1 = (abs(uv.y) < hsz.y - 0.024) ? length(vec2(dx_line, cy)) : 1.0;
			float r2 = (abs(uv.x) < hsz.x - 0.024) ? length(vec2(cx, dy_line)) : 1.0;
			float r_riv = min(r1, r2);
			rivet_dome = 1.0 - smoothstep(0.0045, 0.0105, r_riv);
			rivet_ao = smoothstep(0.0095, 0.014, r_riv) * (1.0 - smoothstep(0.014, 0.024, r_riv));
		}

		// Water tracks, chipped seams and exposed burnished edges on roof sheets.
		float sheet = step(0.10, rust_amount);
		float rain = fbm(uv * vec2(37.0, 2.2) + v_seed * 0.61);
		float stain = smoothstep(0.51, 0.83, rain + ox_fine * 0.08) * sheet;
		float scuff = smoothstep(0.76, 0.96, vnoise(uv * vec2(10.0, 185.0) + v_seed + dent * 7.0)) * sheet;
		ox += sheet * (0.09 * stain + 0.11 * edge_rust + 0.05 * scratch);
		float r_thresh = clamp(0.92 - rust_amount * 0.73, 0.14, 0.94);
		float rust_mask = smoothstep(r_thresh - 0.18, r_thresh + 0.16, ox + edge_rust * 0.14 + rivet_ao * 0.22);

		vec3 metal_col = mix(dark_col, base_col, clamp(0.42 + brush * 0.40 + (scratch - 0.5) * 0.16, 0.0, 1.0));
		metal_col *= (1.0 + piece_shift);
		metal_col += vec3(0.06) * edge_hilite * (1.0 - rust_mask * 0.6);
		vec3 rust_col = accent_col * (0.72 + ox_fine * 0.36);
		vec3 col = mix(metal_col, rust_col, rust_mask);

		col *= 1.0 - 0.23 * stain - 0.32 * rivet_ao;
		col *= 1.0 + sheet * (0.42 * (dent - 0.5) + 0.22 * (ox_fine - 0.5) - 0.048);
		col += (scuff * 0.024 + sheet * edge_hilite * 0.078) * (1.0 - rust_mask);
		col = mix(col, base_col * 1.10, rivet_dome * 0.72);
		col *= 1.0 - rim_shadow * 0.50;
		col *= 1.0 - 0.28 * sheet * (1.0 - smoothstep(0.0, 0.047, edge_d));

		h = clamp(dent * 0.30 + brush * 0.22 + scratch * 0.14 + rust_mask * ox_fine * 0.28 + rivet_dome * 0.58 - rivet_ao * 0.24 - rim_shadow * 0.38, 0.0, 1.0);
		ALBEDO = col;
		float metal_val = mix(0.54 - sheet * 0.18, 0.08, rust_mask);
		METALLIC = mix(metal_val, 0.78, rivet_dome);
		float rough_val = clamp(mix(0.52 + brush * 0.16, 0.86 + ox_fine * 0.10, rust_mask), 0.42, 0.96);
		ROUGHNESS = mix(rough_val + sheet * (0.045 - edge_hilite * 0.21), 0.36, rivet_dome);
		SPECULAR = mix(mix(0.46, 0.18, rust_mask), 0.62, rivet_dome);
	}

	// Screen-space procedural micro-bump (zero texture blur close up)
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhdx = dFdx(h);
	float dhdy = dFdy(h);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	if (abs(det) > 1e-6) {
		vec3 surf_grad = sign(det) * (dhdx * r1 + dhdy * r2) / max(abs(det), 1e-5);
		NORMAL = normalize(NORMAL - surf_grad * bump_strength * 0.015);
	}
}
