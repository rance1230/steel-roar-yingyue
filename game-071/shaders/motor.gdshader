shader_type spatial;
uniform vec3 outer_color : source_color;
uniform vec3 core_color : source_color;
void fragment(){
 vec3 paint = mix(outer_color,core_color,COLOR.r);
 ALBEDO = paint;
 EMISSION = paint * 2.5;
 ROUGHNESS = .65;
}
