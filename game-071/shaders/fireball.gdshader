shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled;
uniform float age;
uniform sampler2D smoke:filter_linear_mipmap;
uniform sampler2D flame:filter_linear_mipmap;
varying flat float fade;
void vertex(){
 fade=1.-smoothstep(.56,1.,age);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
}
void fragment(){
 vec2 uv=UV-.5;
 float r=length(uv);
 // R is the original mask, G its quarter turn at exactly the same resolution.
 vec2 masks=texture(smoke,UV).rg;
 float s=masks.r;
 float f=texture(flame,UV+vec2(0.,age*.093)).r;
 float l=masks.g;
 float hot=clamp(.72+.29*f+.27*l-age*1.28-r*.85,0.,1.);
 vec3 ash=mix(vec3(.02,.022,.034),vec3(.25,.21,.18),s*l);
 ALBEDO=ash;
 // Both fire weights are exactly zero at and below .24. Retain the full
 // ash, flame alpha and soft edge even on the last frame.
 if(hot>.24){
  vec3 fire=mix(vec3(.774,.076,.013),vec3(1.,.61,.116),smoothstep(.37,.76,hot));
  ALBEDO=mix(ash,fire,smoothstep(.24,.51,hot));
  ALBEDO+=vec3(.076,.265,.481)*smoothstep(.654,.964,hot);
 }
 ALPHA=min(1.,max(s,l*.64)+f*(1.-age))*fade*(1.-smoothstep(.36,.5,r));
}
