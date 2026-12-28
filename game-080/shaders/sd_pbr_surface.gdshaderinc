uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D orm_tex : filter_linear_mipmap;
#ifdef HEAVY_STAND
const bool ace = false;
const float pearl_cut = 0.185;
#define DARK_ARMOR_FILL false
#else
uniform bool ace = false;
uniform float pearl_cut = 0.0;
#define DARK_ARMOR_FILL (combat_rim >= 0.70)
#endif
uniform float eye_mask = -1.0;
uniform vec3 ground_bounce = vec3(0.0);
uniform float impact = 0.0;
uniform float hangar_rim = 0.0;
uniform float combat_rim = 0.0;
uniform vec3 rim_tint : source_color = vec3(0.76, 0.90, 1.0);

varying vec3 object_p;

void vertex() {
	object_p = VERTEX;
}

void fragment() {
	// Sample textures unconditionally before branches so derivatives stay defined on GLES3/Vulkan.
	vec3 c = texture(albedo_tex, UV).rgb;
	vec3 n_map = texture(normal_tex, UV).rgb;
	vec4 orm = texture(orm_tex, UV);

	float ao = clamp(orm.r, 0.25, 1.0);
	float rough = clamp(orm.g, 0.14, 0.88);
	float metal = clamp(orm.b, 0.0, 1.0);
	float mask = orm.a;
	bool lit = mask > 0.88;
	float coat_w = lit ? 0.0 : clamp(mask / 0.80, 0.0, 1.0);

	NORMAL_MAP = n_map;
	NORMAL_MAP_DEPTH = lit ? 0.0 : 0.85;

	if (ace && !lit) {
		float luma = dot(c, vec3(0.299, 0.587, 0.114));
		float sat = max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b);
		float pearl = smoothstep(0.36, 0.70, luma) * (1.0 - smoothstep(0.14, 0.30, sat));
		c = mix(c, vec3(0.66, 0.045, 0.032) * mix(0.72, 1.08, clamp(luma, 0.0, 1.0)), pearl);
		if (c.b > c.r * 1.45 && c.b > 0.08) {
			c = mix(c, vec3(0.065, 0.056, 0.086), 0.85);
		}
	}

	// Keep the light enamel gradation of all three studio hulls. Compress only
	// near-neutral highlights, keeping dark labels, optics and ace red intact.
	if (pearl_cut > 0.0 && !lit && !ace) {
		float shoulder = smoothstep(0.31, 0.76, min(c.r,min(c.g,c.b)));
		c *= 1.0 - pearl_cut * shoulder;
	}
	// P3A-1 anti-ACES R/G zero-clipping floor on non-lit armor pigment.
	if (!lit) {
		c = max(c, vec3(0.055, 0.062, 0.076));
	}

	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = 1.0 - ndv;
	edge = edge * edge * edge;
	float gloss = 1.0 - smoothstep(0.26, 0.62, rough);
	float band = smoothstep(0.22, 0.82, NORMAL.y + 0.27 * NORMAL.x);
	vec3 ray = reflect(-VIEW, NORMAL);
	float strip = 1.0 - smoothstep(0.015, 0.115, abs(ray.y + 0.18 * ray.x - 0.42));
	float coat = gloss * (band * band * (0.028 + 0.046 * coat_w) + strip * strip * (0.055 + 0.105 * metal) * (0.58 + edge));
	vec3 bounce = vec3(0.052, 0.086, 0.132) * smoothstep(0.30, 0.80, -ray.y) * metal;

	vec3 hemi = vec3(0.062, 0.072, 0.092) * (0.45 + 0.55 * clamp(NORMAL.y, -0.5, 1.0));
	// Only night and lava use the high-rim presets (0.72 and 0.74).
	if (DARK_ARMOR_FILL) {
		hemi *= (1.0 + 0.45 * combat_rim);
		// Only lift the red toe of night-lit, back-facing H plates.
		if (!ace && rim_tint.b > rim_tint.r) {
			hemi.r += 0.038 * (1.0 - smoothstep(0.08, 0.28, c.r));
		}
	}
	float flat_face = smoothstep(0.20, 0.92, ndv);
	vec3 view_fill = (DARK_ARMOR_FILL)
		? vec3(0.052, 0.058, 0.068) * mix(0.60, 1.0, ao) * flat_face * (0.65 + 0.35 * (1.0 - metal))
		: vec3(0.0);

	vec3 rim_dir = normalize(vec3(-0.68, 0.48, 0.55));
	float rim_fres = pow(max(1.0 - ndv, 0.0001), 2.15);
	float rim_mask = smoothstep(-0.25, 0.72, dot(NORMAL, rim_dir));
	vec3 studio_rim = rim_tint * rim_fres * rim_mask * (0.52 * hangar_rim + 0.44 * combat_rim);

	ALBEDO = c * mix(0.84, 1.0, ao);
	AO = lit ? 1.0 : mix(0.45, 1.0, ao);
	AO_LIGHT_AFFECT = 0.22;
	METALLIC = metal;
	ROUGHNESS = clamp(rough - 0.03 * band * coat_w, 0.14, 0.88);
	EMISSION = vec3(0.14, 0.28, 0.43) * edge * (0.24 + 0.28 * gloss)
		+ vec3(0.73, 0.87, 1.0) * coat
		+ ground_bounce * smoothstep(0.0, 0.95, 0.28 - (INV_VIEW_MATRIX * vec4(NORMAL,0.0)).y) * (1.0 - smoothstep(0.3,1.75,object_p.y)) * ao
		+ bounce + hemi + view_fill + studio_rim
		+ c * 0.082 + vec3(0.9, 0.35, 0.08) * impact;

	if (lit && object_p.y < eye_mask) {
		ALBEDO = vec3(0.003, 0.005, 0.012);
		EMISSION = vec3(0.0);
	} else if (lit) {
		ALBEDO = ace ? vec3(0.55, 0.10, 0.01) : vec3(0.01, 0.30, 0.42);
		float lens = pow(max(ndv, 0.0001), 1.8);
		EMISSION = ace
			? mix(vec3(1.15, 0.16, 0.01), vec3(1.55, 0.46, 0.04), lens)
			: mix(vec3(0.0, 0.62, 0.96), vec3(0.18, 0.92, 1.12), lens);
	}
}
