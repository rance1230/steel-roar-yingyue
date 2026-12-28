shader_type spatial;
render_mode unshaded, blend_mix, depth_prepass_alpha, cull_back, fog_disabled, shadows_disabled;
uniform vec4 joints[36];
uniform float opacity = .1;
varying float height;
void vertex(){
 int b=int(UV.x+.5);
 vec4 v=vec4(VERTEX,1.0);
 VERTEX=vec3(dot(joints[b],v),dot(joints[b+1],v),dot(joints[b+2],v));
 height=VERTEX.y;
}
void fragment(){
 ALBEDO=mix(vec3(.015,.16,.46),vec3(.12,.73,.92),smoothstep(.18,1.85,height));
 ALBEDO+=vec3(.22,.24,.25)*pow(1.-max(0.,dot(NORMAL,VIEW)),2.0);
 ALPHA=opacity*(.81+.19*sin(height*102.));
}
