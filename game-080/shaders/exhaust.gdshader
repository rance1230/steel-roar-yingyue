shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 ion : source_color = vec3(.1,.72,1.);
void fragment() {
    float u=UV.y;
    float facing=clamp(dot(NORMAL,VIEW),0.,1.);
    float core=smoothstep(.02,.96,facing);
    float vein=.5+.5*cos(UV.x*37.6991+1.7*u);
    float envelope=(1.-smoothstep(.44,1.,u))*smoothstep(.09,.23,u);
    float shock=.52+.48*cos(29.*u+.31*sin(TIME*36.));
    float heat=(.62+.38*shock)*(.89+.11*vein);
    float white=core*(1.-smoothstep(.26,.73,u));
    ALBEDO=mix(ion*1.29,vec3(1.16,1.32,1.37),white);
    ALPHA=envelope*heat*(.28+.54*core);
    if(UV.x>4.5){
        float width=1.-smoothstep(.0,1.,abs(UV.x-6.));
        ALBEDO=mix(ion*1.4,vec3(.74,1.08,1.24),width*envelope*.69);
        ALPHA=envelope*width*(.245+.32*heat);
    }else if(UV.x>2.){
        float center=1.-smoothstep(.05,.99,UV.x-3.);
        ALBEDO=mix(ion*1.63,vec3(1.),center);
        ALPHA=.17+.83*center;
    }
}
