shader_type spatial;
render_mode diffuse_toon,specular_toon;
void fragment(){ALBEDO=COLOR.rgb;ROUGHNESS=.58;METALLIC=.10;RIM=.28;RIM_TINT=.55;}
