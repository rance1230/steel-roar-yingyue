shader_type spatial;
varying vec3 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = vec2(p.x + p.z, p.y) * vec2(2.8, 2.15);
	vec2 grid = fract(uv);
	vec2 aa = clamp(fwidth(uv) * 0.85, vec2(0.02), vec2(0.32));
	float id = fract(sin(dot(floor(uv), vec2(14.12, 33.57))) * 957.3);

	float wx = smoothstep(0.18 - aa.x, 0.22 + aa.x, grid.x) * (1.0 - smoothstep(0.84 - aa.x, 0.88 + aa.x, grid.x));
	float wy = smoothstep(0.24 - aa.y, 0.29 + aa.y, grid.y) * (1.0 - smoothstep(0.82 - aa.y, 0.87 + aa.y, grid.y));
	float pane = wx * wy;

	float h_grad = smoothstep(-0.5, 11.0, p.y);
	vec3 wall = mix(vec3(0.30, 0.37, 0.44), vec3(0.46, 0.53, 0.59), smoothstep(0.68, 0.80, fract(uv.x * 0.15)));
	float lit = smoothstep(0.76, 0.96, id) * 0.08;
	vec3 glass = mix(vec3(0.18, 0.30, 0.42), vec3(0.34, 0.52, 0.66), clamp(h_grad * 0.72 + id * 0.28, 0.0, 1.0)) + vec3(0.10, 0.12, 0.13) * lit;

	vec3 facade = mix(wall, glass, pane * 0.68) * mix(0.72, 1.04, h_grad);
	float mist = 1.0 - smoothstep(-1.0, 5.8, p.y);
	vec3 mist_color = vec3(0.50, 0.66, 0.78);

	ALBEDO = mix(facade, mist_color, mist * 0.52);
	ROUGHNESS = mix(mix(0.68, 0.28, pane * 0.68), 0.85, mist * 0.45);
	METALLIC = mix(0.06, 0.28, pane * 0.5) * (1.0 - mist * 0.5);
}
