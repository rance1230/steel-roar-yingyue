shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_opaque, shadows_disabled;
// The camera looks through two thin rectangles behind the fully opaque HUD.
// Each inner vertex carries a 1 in Z. The viewport projection can change mid-cut.
uniform float inset = 0.0;
void vertex() {
    POSITION = vec4(VERTEX.x, VERTEX.y * (1.0 - VERTEX.z * inset), 0.995, 1.0);
}
void fragment() {
    ALBEDO = vec3(0.0392,0.1216,0.1922);
}
