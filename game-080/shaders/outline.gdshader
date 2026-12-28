shader_type spatial;
render_mode cull_front,unshaded;
void vertex(){VERTEX+=NORMAL*.009;}
void fragment(){ALBEDO=vec3(.045,.10,.15);}
