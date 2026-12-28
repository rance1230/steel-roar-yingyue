shader_type spatial;
render_mode specular_schlick_ggx;

uniform float stripe_gain = 1.0;
uniform float scene_dark_scale = 1.0;
uniform vec3 scene_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float base_roughness = 0.68;
uniform float base_metallic = 0.06;
uniform float corrugation = 0.0;

varying vec3 world_p;
varying vec3 world_n;
varying vec3 pigment;

void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	pigment = COLOR.rgb * (COLOR.a < 0.75 ? stripe_gain : 1.0);
	if (!OUTPUT_IS_SRGB) {
		vec3 safe_p = max(pigment, vec3(0.0));
		pigment = mix(safe_p / 12.92, pow((safe_p + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), safe_p));
	}
}

float hash(vec2 a) {
	return fract(52.982 * fract(dot(a, vec2(0.06711, 0.00583))));
}

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec3 n = normalize(world_n);
	vec3 w = n * n;

	float ground_ao = mix(0.72, 1.0, smoothstep(0.0, 0.58, max(world_p.y, 0.0)));
	// Skip projections only where their weight is zero.
	float detail_fade = 1.0 - smoothstep(0.035, 0.14, length(fwidth(world_p)));
	vec3 mc = world_p * 7.5;
	float macro = 0.0;
	float micro = 0.0;
	if (w.x > 0.0) {
		macro += w.x * vnoise(world_p.yz * 0.65);
		if (detail_fade > 0.0) micro += w.x * vnoise(mc.yz);
	}
	if (w.y > 0.0) {
		macro += w.y * vnoise(world_p.xz * 0.65);
		if (detail_fade > 0.0) micro += w.y * vnoise(mc.xz);
	}
	if (w.z > 0.0) {
		macro += w.z * vnoise(world_p.xy * 0.65);
		if (detail_fade > 0.0) micro += w.z * vnoise(mc.xy);
	}
	micro = (micro - 0.5) * detail_fade;

	float top_weather = smoothstep(0.55, 0.92, n.y);
	float vert = clamp(1.0 - abs(n.y), 0.0, 1.0);
	float rib_fade = 1.0 - smoothstep(0.05, 0.16, length(fwidth(world_p.xz)));
	float rib = 0.0;
	if (corrugation != 0.0) rib = (w.x * sin(world_p.z * 14.5) + w.z * sin(world_p.x * 14.5)) * vert * corrugation * rib_fade;

	float micro_shade = clamp(0.95 + (macro - 0.5) * 0.08 + micro * 0.035 + top_weather * 0.045 + rib * 0.10, 0.80, 1.12);

	ALBEDO = clamp(pigment * scene_dark_scale * scene_tint * ground_ao * micro_shade, vec3(0.015), vec3(0.92));
	ROUGHNESS = clamp(base_roughness + (macro - 0.5) * 0.16 - 0.05 * smoothstep(0.5, 1.0, n.y) + rib * 0.04, 0.32, 0.94);
	METALLIC = base_metallic;
}
