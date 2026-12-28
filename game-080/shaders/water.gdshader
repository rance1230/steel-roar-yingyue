shader_type spatial;
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += sin(p.x * 0.67 + TIME) * 0.06 + cos(p.y * 0.87 + TIME * 1.2) * 0.06;
}

void fragment() {
	float t = TIME * 0.73;
	float detail = 1.0 - smoothstep(0.18, 0.55, length(fwidth(p)));

	// Layer 1: rotated harbor swells with analytic derivatives.
	vec2 k1 = vec2(1.15, 0.35);
	vec2 k2 = vec2(-0.78, 1.42);
	vec2 k3 = vec2(1.85, -1.65);
	float ph1 = dot(p, k1) + t * 1.15;
	float ph2 = dot(p, k2) - t * 0.92;
	float ph3 = dot(p, k3) + t * 1.45;
	float h1 = sin(ph1) * 0.40 + sin(ph2) * 0.34 + sin(ph3) * 0.26;
	vec2 g1 = cos(ph1) * 0.40 * k1 + cos(ph2) * 0.34 * k2 + cos(ph3) * 0.26 * k3;

	// Layer 2: rotated cross-chop capillary ripples faded at horizon distance.
	vec2 k4 = vec2(3.40, 2.15);
	vec2 k5 = vec2(-2.75, 4.10);
	vec2 k6 = vec2(5.10, -3.20);
	float ph4 = dot(p, k4) + t * 1.95;
	float ph5 = dot(p, k5) - t * 2.25;
	float ph6 = dot(p, k6) + t * 2.65;
	float h2 = sin(ph4) * 0.42 + sin(ph5) * 0.34 + sin(ph6) * 0.24;
	vec2 g2 = (cos(ph4) * 0.42 * k4 + cos(ph5) * 0.34 * k5 + cos(ph6) * 0.24 * k6) * detail;

	vec2 normal_xy = clamp(g1 * 0.095 + g2 * 0.032, vec2(-0.32), vec2(0.32));
	float nx = normal_xy.x;
	float ny = normal_xy.y;

	float fres = pow(max(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.0001), 3.2);
	float swell_tint = clamp(0.5 + 0.26 * h1 + 0.14 * h2 * detail, 0.0, 1.0);
	vec3 deep_col = vec3(0.015, 0.10, 0.19);
	vec3 sky_slate = vec3(0.14, 0.34, 0.46);
	vec3 water_col = mix(deep_col, sky_slate, clamp(fres * 0.85 + swell_tint * 0.18, 0.0, 1.0));

	float crest = h1 * 0.62 + h2 * 0.38 * detail;
	float foam = smoothstep(0.68, 0.92, crest);

	float edge_dist = max(abs(p.x) - 36.0, abs(p.y) - 27.0);
	float shore_ripple = sin(p.x * 0.72 + p.y * 0.48 + t * 1.55) * 0.20 + h2 * 0.22;
	float quay_foam = (1.0 - smoothstep(0.0, 1.65, max(edge_dist + shore_ripple, 0.0))) * step(-0.5, edge_dist);
	float foam_mask = clamp(foam * 0.52 + quay_foam * 0.60, 0.0, 0.80);

	vec3 n_ws = normalize(vec3(-nx * 1.8, 1.0, -ny * 1.8));
	vec3 view_ws = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 half_ws = normalize(normalize(vec3(0.45, 0.62, 0.64)) + view_ws);
	float glint = pow(max(dot(n_ws, half_ws), 0.0001), 96.0) * 0.42 * detail;

	ALBEDO = mix(water_col, vec3(0.72, 0.82, 0.87), foam_mask) + vec3(0.95, 0.90, 0.78) * glint;
	ROUGHNESS = 0.22;
	METALLIC = 0.16;
	NORMAL_MAP = vec3(0.5 + nx, 0.5 + ny, 1.0);
}
