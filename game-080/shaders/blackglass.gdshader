shader_type spatial;
render_mode cull_disabled;
void fragment(){
 float rim=min(min(UV.x,1.-UV.x)*3.5,min(UV.y,1.-UV.y));
 float frame=1.-smoothstep(.053,.074,rim);
 vec3 ray=reflect(-VIEW,NORMAL);
 float streak=1.-smoothstep(.015,.12,abs(ray.y-.28*ray.x-.14));
 float horizon=smoothstep(.43,.73,UV.y);
 vec3 glass=mix(vec3(.004,.006,.015),vec3(.029,.043,.079),horizon);
 ALBEDO=mix(glass,vec3(.022,.028,.042),frame);
 METALLIC=.48+.32*frame;
 ROUGHNESS=.15+.18*frame;
 float line=1.-smoothstep(.018,.043,abs(UV.y-.82));
 EMISSION=(1.-frame)*(vec3(.078,.108,.16)*streak+vec3(.43,.044,.013)*line+vec3(.006,.01,.022)*horizon);
}
