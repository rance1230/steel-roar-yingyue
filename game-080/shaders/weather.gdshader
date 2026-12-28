shader_type spatial;
render_mode unshaded;
uniform bool snow;
void vertex(){
 float h=MODEL_MATRIX[3].y;
 VERTEX.y+=mod(h-TIME*(snow?1.5:13.),10.)-h;
 VERTEX.x+=snow?sin(TIME+h):.13*VERTEX.y;
}
void fragment(){ALBEDO=snow?vec3(.94,.98,1.):vec3(.37,.55,.66);}
