uniform sampler2D terrain : filter_linear_mipmap, repeat_disable;
uniform sampler2D wear_lut : filter_linear, repeat_disable;
uniform float lane_gain = 1.0;
uniform float hangar_polish = 0.0;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 a) {
	return fract(52.982 * fract(dot(a, vec2(0.06711, 0.00583))));
}

float vnoise(vec2 x) {
	vec2 f = fract(x);
	vec2 w = f * f * (3.0 - 2.0 * f);
	return textureLod(wear_lut, (floor(x) + 80.5 + w) * (1.0 / 160.0), 0.0).r;
}

void fragment() {
	vec2 step_size = fwidth(p);
	float step2 = dot(step_size,step_size);
	float r = length(p);
	float r_aa = max(0.008, fwidth(r));
	float lane = abs(abs(p.x) - 6.5);
	float lane_aa = max(0.012, fwidth(lane));
	vec2 map_uv = vec2(0.93969 * p.x - 0.342 * p.y, 0.342 * p.x + 0.93969 * p.y) / 9.5;
	vec3 paint_normal=texture(relief, map_uv).rgb;
	vec4 trail = texture(terrain, p * (1.0 / 96.0) + 0.5);
	float macro_wear = trail.a;
	vec2 uv = p / 2.6;
	vec2 d = abs(fract(uv) - 0.5);
	float fw = max(0.001, max(fwidth(uv.x), fwidth(uv.y)) * 0.48);
	// Seam coverage is continuous. Only evaluate fasteners inside their full AA bounds.
	// Keep the derivative calculations outside the non-uniform region.
	float outer = max(d.x, d.y);
	float seam = smoothstep(0.495 - fw, 0.495 + fw, outer);
	float rivet = 0.0;
	// A rivet needs both coordinates in range. A seam only needs one.
	if (fw < 0.045 && min(d.x, d.y) >= 0.44 - fw && outer <= 0.468 + fw) {
		float rivet_fade = 1.0 - smoothstep(0.015, 0.045, fw);
		rivet = (1.0 - smoothstep(0.009, 0.014 + fw, length(d - 0.454))) * rivet_fade;
	}

	float grit = 0.5;
	if (step2 < .00040) {
		float footprint = sqrt(step2);
		grit = mix(hash(floor(p * 120.0)), 0.5, smoothstep(0.007, 0.02, footprint));
	}

	vec3 base = mix(vec3(0.072, 0.120, 0.158), vec3(0.148, 0.214, 0.262), 0.24 + hash(floor(uv)) * 0.34 + (macro_wear - 0.5) * 0.14);
	base *= 0.90 + macro_wear * 0.14 + (grit - 0.5) * 0.06 - 0.38 * seam - 0.48 * rivet;

	// Both the stripe and the broken markings are zero outside this band.
	if (lane <= max(0.19, 0.055 + lane_aa)) {
		float stripe = 1.0 - smoothstep(0.04 - lane_aa, 0.055 + lane_aa, lane);
		float dash = step(0.56, fract(p.y * 0.54)) * step(0.05, lane) * step(lane, 0.19);
		// Only the strip markings need this noise layer.
		if (max(stripe, dash) > 0.0) {
			float paint_wear = smoothstep(0.22, 0.78, vnoise(p * 1.9 + vec2(3.7, -1.4)) * 0.65 + grit * 0.35);
			float hazard_mask = lane_gain * max(stripe, dash) * (0.58 + 0.30 * paint_wear);
			vec3 hazard_col = vec3(0.74, 0.46, 0.09) * (0.90 + 0.16 * macro_wear);
			base = mix(base, hazard_col, hazard_mask);
		}
	}

	// Include the entire tick range and the full antialiased rim.
	if (abs(r - 3.52) <= 0.040 + r_aa * 0.5 || (r >= 3.61 && r <= 3.75)) {
		float ring = 1.0 - smoothstep(0.022 - r_aa * 0.5, 0.040 + r_aa * 0.5, abs(r - 3.52));
		if (r >= 3.61 && r <= 3.75) {
			float ticks = step(0.55, fract(atan(p.y, p.x) * 10.185916));
			ring = max(ring, ticks * (1.0 - smoothstep(0.0, 0.015, abs(r - 3.68) - 0.055)));
		}
		base = mix(base, vec3(0.58, 0.71, 0.75), ring * 0.66);
	}

	float deck_rough = clamp(0.60 + (macro_wear - 0.5) * 0.32 + grit * 0.10 - 0.08 * trail.g, 0.39, 0.81);
	base *= (1.0 - 0.45 * trail.r) * (1.0 - 0.43 * trail.b) * (0.95 + 0.12 * trail.a);
	AO = 1.0 - 0.40 * trail.r;

	ALBEDO = base;
	NORMAL_MAP = paint_normal;
	NORMAL_MAP_DEPTH = 0.42;
	ROUGHNESS = deck_rough;
	METALLIC = 0.14;
#ifdef POLISHED_STAND
	if (r < 4.5) {
		float pad = (1.0 - smoothstep(3.3, 4.5, r)) * 1.0;
		float contact_ao = 1.0 - 1.0 * (1.0 - smoothstep(0.45, 1.75, r)) * 0.38;
		ALBEDO = base * contact_ao;
		NORMAL_MAP_DEPTH = mix(0.28, 0.14, pad);
		ROUGHNESS = mix(deck_rough, 0.38 + (macro_wear - 0.5) * 0.08, pad);
		METALLIC = mix(0.14, 0.20, pad);
	}
#endif
}
