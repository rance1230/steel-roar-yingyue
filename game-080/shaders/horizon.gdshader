shader_type sky;
uniform vec3 zenith_color : source_color = vec3(0.11, 0.41, 0.78);
uniform vec3 horizon_color : source_color = vec3(0.64, 0.86, 0.99);
uniform vec3 ground_color : source_color = vec3(0.24, 0.33, 0.40);
uniform vec3 cloud_color : source_color = vec3(1.06, 1.08, 1.10);
uniform vec3 cloud_shadow_color : source_color = vec3(0.66, 0.77, 0.88);
uniform vec3 sun_dir = vec3(0.45, 0.62, 0.64);
uniform vec3 sun_color : source_color = vec3(1.15, 0.99, 0.80);
uniform float sun_glow_strength = 0.28;
uniform float cloud_density = 0.56;

float value(vec2 p) {
	return fract(52.982 * fract(dot(p, vec2(0.06711, 0.00583))));
}

float clouds(vec2 p) {
	vec2 i = floor(p);
	vec2 a = fract(p);
	a = a * a * (3.0 - 2.0 * a);
	return mix(
		mix(value(i), value(i + vec2(1.0, 0.0)), a.x),
		mix(value(i + vec2(0.0, 1.0)), value(i + vec2(1.0, 1.0)), a.x),
		a.y
	);
}

float layer(vec2 p) {
	return 0.66 * clouds(p) + 0.34 * clouds(mat2(vec2(2.13, 1.26), vec2(-1.26, 2.13)) * p + vec2(8.23, 4.71));
}

void sky() {
	vec3 ray = normalize(EYEDIR);
	float h = max(0.0, ray.y);
	vec3 sun = normalize(sun_dir);
	vec3 air;
	if (ray.y < 0.0) {
		air = mix(horizon_color, ground_color, smoothstep(0.0, 0.36, -ray.y));
	} else {
		float sky_grad = 1.0 - exp(-h * 4.2 * mix(0.24, 1.0, smoothstep(0.0, 0.18, h)));
		air = mix(horizon_color, zenith_color, sky_grad);
		// The horizon fade is exactly zero up to this elevation.
		float cover = 0.0;
		if (h > 0.025) {
			vec2 p = ray.xz / (h + 0.09) * vec2(1.52, 2.09);
			float body = layer(p);
			cover = smoothstep(0.78 - 0.52 * cloud_density, 1.04 - 0.52 * cloud_density, body) * smoothstep(0.025, 0.18, h);
			if (cover > 0.0) {
				float slope = body - layer(p + sun.xz * 0.235);
				float facing = clamp(0.49 + 2.4 * slope + 0.17 * dot(ray, sun), 0.0, 1.0);
				vec3 cloud_col = mix(cloud_shadow_color, cloud_color * 0.96, facing);
				air = mix(air, cloud_col, cover * 0.86);
			}
		}
		float alignment = max(dot(ray, sun), 0.0001);
		float halo = pow(alignment, 18.0) * sun_glow_strength * 0.82;
		float disc = 0.19 * smoothstep(0.99925, 0.99988, alignment);
		air += sun_color * (halo + disc) * (1.0 - 0.72 * cover) * smoothstep(0.0, 0.075, h);
	}
	COLOR = air;
}
