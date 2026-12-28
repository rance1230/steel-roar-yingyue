shader_type spatial;
uniform float travel;
const float reach=.73;
const float radius=.153;
const float turn=3.14159265*radius;
const float loop_size=2.*(reach+turn);
void vertex(){
 float s=mod(float(INSTANCE_ID)*loop_size/24.-travel,loop_size);
 float a=clamp((s-reach)/radius,0.,3.14159265)+clamp((s-2.*reach-turn)/radius,0.,3.14159265);
 float z=clamp(s,0.,reach)-clamp(s-reach-turn,0.,reach)-reach*.5;
 mat2 roll=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
 VERTEX.yz=roll*(VERTEX.yz+vec2(-radius,0.))+vec2(-.191,z-.002);
 NORMAL.yz=roll*NORMAL.yz;
}
void fragment(){
 float aa_x=max(fwidth(UV.x),0.015);
 float aa_y=max(fwidth(UV.y*2.0),0.02);
 float cleat=smoothstep(0.73-aa_x,0.73+aa_x,UV.x);
 float uy=fract(UV.y*2.0);
 float lug=smoothstep(0.14,0.14+aa_y,uy)*(1.0-smoothstep(0.76-aa_y,0.76,uy));
 float edge_lip=smoothstep(0.78,0.92,UV.x)*(1.0-smoothstep(0.94,1.0,UV.x));
 float slope_y=(smoothstep(0.10,0.20,uy)*(1.0-smoothstep(0.20,0.30,uy)))-(smoothstep(0.68,0.78,uy)*(1.0-smoothstep(0.78,0.88,uy)));
 float slope_x=(smoothstep(0.69,0.74,UV.x)*(1.0-smoothstep(0.74,0.79,UV.x)))-(smoothstep(0.92,0.96,UV.x)*(1.0-smoothstep(0.96,1.0,UV.x)));
 float fade=1.0-smoothstep(0.25,0.75,max(fwidth(UV.x),fwidth(UV.y*2.0)));
 float ribs=fract(UV.y*6.+.9*abs(UV.x-.42));
 float sipe=(1.-smoothstep(.023,.079,abs(ribs-.5)))*fade*(1.-cleat);
 float stud=1.-smoothstep(.018,.048,length(vec2(UV.x-.863,uy-.47)));
 vec3 rubber_col=mix(vec3(0.085,0.092,0.105),vec3(0.115,0.125,0.140),lug);
 vec3 cleat_col=mix(vec3(0.19,0.22,0.26),vec3(0.24,0.28,0.33),edge_lip)*mix(0.88,1.0,lug);
 ALBEDO=mix(rubber_col*(1.-.23*sipe),cleat_col+vec3(.092,.108,.127)*stud*fade,cleat);
 EMISSION=vec3(.015,.022,.031)*(.31+edge_lip+.4*lug);
 ROUGHNESS=mix(mix(.86,.765,lug),.449-.135*edge_lip-.056*stud*fade,cleat);
 METALLIC=mix(0.12,0.62,cleat);
 vec3 n_map=normalize(vec3(slope_x*0.48*fade,slope_y*.52*(1.-.55*cleat)*fade+(.5-ribs)*3.*sipe,1.0));
 NORMAL_MAP=n_map*0.5+0.5;
 NORMAL_MAP_DEPTH=0.75;
}
