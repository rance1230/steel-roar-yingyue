shader_type spatial;
render_mode unshaded;
// Same ballistic path and radius as the CPU integrator. Game time freezes on pause.
uniform vec3 motion = vec3(0.0, 0.052, 0.0);
uniform vec3 ember : source_color;
void vertex(){
 VERTEX = VERTEX * motion.y + INSTANCE_CUSTOM.xyz * motion.x;
 VERTEX.y += motion.z;
}
void fragment(){
 ALBEDO = COLOR.rgb*.822;
 EMISSION = ember * (.395+.173*clamp(motion.y*16.,0.,1.));
}
