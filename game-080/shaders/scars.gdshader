shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform sampler2D soot : filter_linear_mipmap, repeat_disable;
uniform float battle_time=0.;
varying vec2 weight;
void vertex(){
    float age=battle_time-INSTANCE_CUSTOM.r;
    float fade=1.-smoothstep(6.9,12.,age);
    float reveal=smoothstep(0.,.149,age);
    weight=vec2(fade*reveal*INSTANCE_CUSTOM.g,INSTANCE_CUSTOM.b);
    // Collapse expired markings while newer occupied slots remain visible.
    if(age>=12.) VERTEX=vec3(0.);
}
void fragment(){
    vec4 mark=texture(soot,UV);
    vec2 offset=UV-.5;
    float edge=1.-smoothstep(.174,.247,dot(offset,offset));
    ALBEDO=mix(vec3(.044,.034,.028),vec3(.09,.112,.129),weight.y)+.042*mark.r;
    ALPHA=weight.x*edge*mark.a;
}
