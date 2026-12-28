shader_type spatial;
render_mode unshaded,depth_draw_never;
void fragment(){
 vec2 p=UV*2.-1.;
 float d=dot(p,p);
 // Wide sky occlusion and a short, offset umbra directly under the chassis.
 vec2 local=(p+vec2(.0,.033))*vec2(1.03,1.24);
 float core=1.-smoothstep(.025,.419,dot(local,local));
 float skirt=1.-smoothstep(.013,.99,d);
 ALBEDO=mix(vec3(.036,.057,.078),vec3(.008,.012,.021),core);
 ALPHA=.37*skirt+.296*core;
}
