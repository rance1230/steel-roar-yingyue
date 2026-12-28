shader_type spatial;
render_mode unshaded;

uniform vec3 core_color : source_color = vec3(0.95, 0.99, 1.0);
uniform vec3 rim_color : source_color = vec3(0.0, 0.72, 0.96);
uniform float power = 1.25;

// Local -Z points along flight. Profile 0 preserves the legacy projectile.
uniform float profile = 0.0;
varying float forward_z;
void vertex() {
 forward_z = -VERTEX.z / 0.068;
 if (profile > 0.5) {
  VERTEX.xy *= mix(0.28, 1.12, smoothstep(-1.0, 0.42, forward_z));
 }
}
void fragment() {
	float center = pow(max(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.0001), 1.65);
	vec3 col = mix(rim_color * 1.15, core_color * power, center);
	if (profile > 0.5) {
  vec3 dye = profile < 1.5 ? vec3(0.01,0.84,1.0) : (profile < 2.5 ? vec3(1.0,0.12,0.025) : vec3(0.16,1.0,0.43));
  float head = smoothstep(0.12,0.55,forward_z);
  vec3 tip = profile > 1.5 && profile < 2.5 ? vec3(1.0,0.68,0.14) : vec3(0.91,1.0,1.0);
  col = mix(dye, tip, head);
  col *= mix(0.25,1.12,smoothstep(0.015,0.36,center));
 }
 ALBEDO = col;
}
